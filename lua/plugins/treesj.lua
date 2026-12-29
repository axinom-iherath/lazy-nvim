-- Split a block (object, array, arguments, JSX...) over several lines, or join it back.
return {
  {
    "Wansmer/treesj",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    cmd = { "TSJToggle", "TSJSplit", "TSJJoin" },
    keys = {
      { "<leader>cj", "<Cmd>TSJToggle<CR>", desc = "Split/Join Block" },
    },
    opts = {
      -- the defaults (<space>m, <space>j, <space>s) sit on the leader key
      use_default_keymaps = false,
    },
  },
}
