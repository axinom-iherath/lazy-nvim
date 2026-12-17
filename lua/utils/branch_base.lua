-- Find the branch the current branch was forked from: the local or remote
-- branch whose fork point with HEAD is nearest (fewest commits on HEAD since
-- it). Ties go to the repo's default branch (origin/HEAD), then local branches.
local M = {}

local function git(root, args)
  local res = vim.system(vim.list_extend({ "git", "-C", root }, args), { text = true }):wait()
  if res.code ~= 0 then
    return nil
  end
  return vim.trim(res.stdout)
end

--- Git root the same way CodeDiff picks it: the current file's repo, else cwd's.
---@return string?
function M.root()
  local file = vim.api.nvim_buf_get_name(0)
  local dirs = {}
  if file ~= "" and vim.uv.fs_stat(file) then
    dirs[#dirs + 1] = vim.fs.dirname(file)
  end
  dirs[#dirs + 1] = vim.fn.getcwd()
  for _, dir in ipairs(dirs) do
    local root = git(dir, { "rev-parse", "--show-toplevel" })
    if root and root ~= "" then
      return root
    end
  end
end

---@param root string
---@return string? base, integer? count, string? err
function M.find(root)
  local current = git(root, { "branch", "--show-current" }) or ""
  local upstream = current ~= "" and git(root, { "rev-parse", "--abbrev-ref", "@{upstream}" }) or nil
  local default = git(root, { "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD" })
  local default_local = default and default:gsub("^[^/]+/", "")

  -- On the default branch itself, only unpushed commits make sense.
  if current ~= "" and current == default_local then
    local ahead = upstream and tonumber(git(root, { "rev-list", "--count", upstream .. "..HEAD" }) or "0") or 0
    if upstream and ahead > 0 then
      return upstream, ahead
    end
    return nil, nil, ("On the default branch `%s` with nothing unpushed"):format(current)
  end

  local out = git(root, {
    "for-each-ref",
    "--format=%(refname)%09%(refname:short)%09%(symref)%09%(ahead-behind:HEAD)",
    "refs/heads",
    "refs/remotes",
  })
  if not out then
    return nil, nil, "git for-each-ref failed (needs git 2.41+)"
  end

  local skip = { [current] = true }
  if upstream then
    skip[upstream] = true
  end
  for remote in (git(root, { "remote" }) or ""):gmatch("%S+") do
    skip[remote .. "/" .. current] = true
  end

  local function rank(c)
    return (c.name == default or c.name == default_local) and 0 or c.is_local and 1 or 2
  end

  local best
  for line in out:gmatch("[^\n]+") do
    local ref, name, symref, ahead, behind = line:match("^(%S+)\t(%S+)\t(%S*)\t(%d+) (%d+)$")
    -- behind = commits on HEAD that the branch doesn't have; 0 means the
    -- branch already contains HEAD, so it can't be where HEAD forked from.
    if ref and symref == "" and not skip[name] and tonumber(behind) > 0 then
      local c = { name = name, behind = tonumber(behind), ahead = tonumber(ahead), is_local = ref:find("^refs/heads/") ~= nil }
      if
        not best
        or c.behind < best.behind
        or (c.behind == best.behind and (rank(c) < rank(best) or (rank(c) == rank(best) and c.ahead < best.ahead)))
      then
        best = c
      end
    end
  end

  if not best then
    return nil, nil, "Couldn't find a branch that the current branch forked from"
  end
  return best.name, best.behind
end

return M
