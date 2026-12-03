return {
  {
    "nvim-treesitter/nvim-treesitter",
    init = function()
      vim.treesitter.language.register("starlark", "tiltfile")
    end,
    opts = {
      -- blade: Laravel templates (replaces the archived vim-blade; Neovim detects the filetype itself)
      ensure_installed = { "graphql", "ledger", "starlark", "dart", "proto", "blade" },
    },
  },
}
