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

-- Step through the current branch's commits (oldest first) since the branch
-- it forked from, detected automatically (see lua/utils/branch_base.lua).
local function codediff_branch_history()
  local branch_base = require("utils.branch_base")
  local root = branch_base.root()
  if not root then
    Snacks.notify.warn("Not in a git repository", { title = "CodeDiff" })
    return
  end
  local base, count, err = branch_base.find(root)
  if not base then
    Snacks.notify.warn(err, { title = "CodeDiff" })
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
      { "<leader>gvb", codediff_branch_history, desc = "CodeDiff Branch History (since fork point)" },
    },
    opts = {
      explorer = {
        view_mode = "tree",
      },
    },
  },
}
