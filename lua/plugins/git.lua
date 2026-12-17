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

-- Step through the current branch's commits (oldest first) that aren't on the
-- default branch (origin/HEAD, e.g. origin/master). A branch with no commits of
-- its own yet shows its uncommitted changes instead.
local function codediff_branch_history()
  local function git(dir, args)
    local res = vim.system(vim.list_extend({ "git", "-C", dir }, args), { text = true }):wait()
    return res.code == 0 and vim.trim(res.stdout) or nil
  end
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
  if count == 0 then
    if (git(root, { "status", "--porcelain" }) or "") ~= "" then
      Snacks.notify(("No commits that aren't on `%s`, showing uncommitted changes"):format(base), { title = "CodeDiff" })
      vim.cmd("CodeDiff")
    else
      Snacks.notify(("No commits that aren't on `%s` and no uncommitted changes"):format(base), { title = "CodeDiff" })
    end
    return
  end
  Snacks.notify(("%d commit%s since `%s`"):format(count, count == 1 and "" or "s", base), { title = "CodeDiff" })
  vim.cmd({ cmd = "CodeDiff", args = { "history", base .. "..HEAD", "--reverse" } })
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
    },
    opts = {
      explorer = {
        view_mode = "tree",
      },
    },
  },
}
