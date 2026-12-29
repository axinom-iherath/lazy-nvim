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
  {
    -- keeps the enclosing function/component header visible (<leader>ut toggles it)
    "nvim-treesitter/nvim-treesitter-context",
    opts = {
      -- one line per scope, so a multi-line signature doesn't fill the whole header
      multiline_threshold = 1,
      -- LazyVim's 3 drops the component name in nested JSX
      max_lines = 5,
    },
  },
}
