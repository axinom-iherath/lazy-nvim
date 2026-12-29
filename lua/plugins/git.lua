-- Pick one or two commits from the git log (<Tab> to mark) and open them in
-- CodeDiff: two commits are diffed older -> newer, one commit is diffed
-- against the working tree.
local function codediff_pick_commits()
  Snacks.picker.git_log({
    title = "CodeDiff: pick two commits (<Tab> to mark)",
    confirm = function(picker, item)
      local selected = picker:selected({ fallback = true })
      picker:close()
      if #selected == 0 then
        return
      end
      if #selected == 1 then
        vim.cmd("CodeDiff " .. selected[1].commit)
        return
      end
      if #selected > 2 then
        Snacks.notify.warn("CodeDiff: more than two commits marked, using the first two")
      end
      local a, b = selected[1].commit, selected[2].commit
      local cwd = selected[1].cwd
      -- Put the ancestor first, whichever order the commits were marked in.
      local a_is_older = vim.system({ "git", "merge-base", "--is-ancestor", a, b }, { cwd = cwd }):wait().code == 0
      local old, new = a, b
      if not a_is_older then
        old, new = b, a
      end
      vim.cmd("CodeDiff " .. old .. " " .. new)
    end,
  })
end

local function git(dir, args)
  local res = vim.system(vim.list_extend({ "git", "-C", dir }, args), { text = true }):wait()
  return res.code == 0 and vim.trim(res.stdout) or nil
end

-- The current branch's repo, its default branch (origin/HEAD, e.g.
-- origin/master), how many commits HEAD has that it doesn't, and whether there
-- are uncommitted changes. Notifies and returns nil when there's nothing to use.
local function branch_info()
  -- Same repo CodeDiff uses: the current file's, else cwd's.
  local file = vim.api.nvim_buf_get_name(0)
  local dir = file ~= "" and vim.uv.fs_stat(file) and vim.fs.dirname(file) or vim.fn.getcwd()
  local root = git(dir, { "rev-parse", "--show-toplevel" }) or git(vim.fn.getcwd(), { "rev-parse", "--show-toplevel" })
  if not root then
    Snacks.notify.warn("Not in a git repository", { title = "CodeDiff" })
    return
  end
  -- origin/HEAD isn't always set (`git remote set-head origin -a` sets it).
  local base = git(root, { "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD" })
  for _, ref in ipairs({ "origin/main", "origin/master", "main", "master" }) do
    base = base or (git(root, { "rev-parse", "--verify", "-q", ref }) and ref)
  end
  if not base then
    Snacks.notify.warn("Couldn't find the default branch", { title = "CodeDiff" })
    return
  end
  local count = tonumber(git(root, { "rev-list", "--count", base .. "..HEAD" }) or "0")
  local dirty = (git(root, { "status", "--porcelain" }) or "") ~= ""
  if count == 0 and not dirty then
    Snacks.notify(("No commits that aren't on `%s` and no uncommitted changes"):format(base), { title = "CodeDiff" })
    return
  end
  return { base = base, count = count, dirty = dirty }
end

local function plural(n)
  return ("%d commit%s"):format(n, n == 1 and "" or "s")
end

-- Step through the current branch's commits (oldest first) that aren't on the
-- default branch. A branch with no commits of its own yet shows its uncommitted
-- changes instead. Past revisions are read-only copies without LSP.
local function codediff_branch_history()
  local info = branch_info()
  if not info then
    return
  elseif info.count == 0 then
    Snacks.notify(("No commits that aren't on `%s`, showing uncommitted changes"):format(info.base), { title = "CodeDiff" })
    vim.cmd("CodeDiff")
    return
  end
  Snacks.notify(("%s since `%s`"):format(plural(info.count), info.base), { title = "CodeDiff" })
  vim.cmd({ cmd = "CodeDiff", args = { "history", info.base .. "..HEAD", "--reverse" } })
end

-- Review everything the current branch changes (its commits plus uncommitted
-- edits) file by file against where it forked from the default branch. The
-- right-hand pane is the real working-tree file, so LSP works there.
local function codediff_branch_review()
  local info = branch_info()
  if not info then
    return
  end
  local what = info.count > 0 and (plural(info.count) .. (info.dirty and " + uncommitted changes" or ""))
    or "uncommitted changes"
  Snacks.notify(("Reviewing %s since `%s`"):format(what, info.base), { title = "CodeDiff" })
  vim.cmd({ cmd = "CodeDiff", args = { info.base .. "..." } })
end

-- Show the full message, author, dates and changed files of the commit under
-- the cursor in CodeDiff's history list (on a file, the commit it's listed
-- under). CodeDiff has no option for this, so it reads the list's internal tree.
local function codediff_commit_details()
  local panel = require("codediff.ui.lifecycle").get_panel(vim.api.nvim_get_current_tabpage())
  local node = panel and panel.view and panel.view.tree and panel.view.tree:get_node()
  local data = node and node.data or {}
  local hash = data.hash or data.commit_hash
  if not hash then
    return Snacks.notify.warn("No commit under the cursor", { title = "CodeDiff" })
  end
  local dir = data.git_root or panel.view.data.git_root
  local width = math.min(100, vim.o.columns - 4)
  local text = git(dir, { "show", "--no-color", "--stat=" .. width, "--format=fuller", hash })
  if not text then
    return Snacks.notify.error("Couldn't read commit " .. hash, { title = "CodeDiff" })
  end
  local lines = vim.split(text, "\n")
  Snacks.win({
    title = " Commit " .. hash:sub(1, 10) .. " ",
    title_pos = "center",
    border = "rounded",
    text = lines,
    ft = "git",
    width = width,
    height = math.min(#lines, math.floor(vim.o.lines * 0.8)),
    wo = { wrap = true, linebreak = true },
    keys = { q = "close", ["<Esc>"] = "close" },
  })
end

return {
  -- { "akinsho/git-conflict.nvim", version = "*", config = true },
  -- { "ruifm/gitlinker.nvim", dependencies = { "nvim-lua/plenary.nvim" }, config = true },
  {
    "esmuellert/codediff.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    cmd = "CodeDiff",
    -- branch = "next",
    keys = {
      { "<leader>gvo", "<Cmd>CodeDiff<CR>", desc = "CodeDiff Open/Toggle" },
      { "<leader>gvh", "<Cmd>CodeDiff history<CR>", desc = "CodeDiff History" },
      { "<leader>gvc", "<Cmd>CodeDiff history %<CR>", desc = "CodeDiff Current File History" },
      { "<leader>gvc", ":CodeDiff history<CR>", mode = "x", desc = "CodeDiff Selection History" },
      { "<leader>gvd", codediff_pick_commits, desc = "CodeDiff Pick Two Commits" },
      { "<leader>gvb", codediff_branch_history, desc = "CodeDiff Branch History" },
      { "<leader>gvr", codediff_branch_review, desc = "CodeDiff Review Branch" },
    },
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_codediff_history", { clear = true }),
        pattern = "codediff-history",
        callback = function(ev)
          vim.keymap.set("n", "K", codediff_commit_details, { buffer = ev.buf, desc = "Show commit details" })
        end,
      })
    end,
    opts = {
      explorer = {
        view_mode = "tree",
      },
    },
  },
}
