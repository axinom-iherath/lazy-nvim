-- Inline diagnostics: wraps long messages instead of cutting them off. Replaces
-- Neovim's virtual text, which is turned off everywhere below so nothing shows twice.
return {
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "VeryLazy",
    priority = 1000,
    opts = {
      -- the Lazy window shows its own diagnostics as virtual text
      disabled_ft = { "lazy" },
      options = {
        -- show every line's diagnostics, not only the cursor line's
        multilines = { enabled = true, always_show = true },
        show_source = { enabled = true, if_many = true },
        -- also cover files that only have a linter and no language server
        overwrite_events = { "LspAttach", "DiagnosticChanged" },
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = { diagnostics = { virtual_text = false } },
  },
  {
    "nvim-neotest/neotest",
    opts = function()
      -- LazyVim's neotest config turns virtual text on for its own namespace
      vim.schedule(function()
        vim.diagnostic.config({ virtual_text = false }, vim.api.nvim_create_namespace("neotest"))
      end)
    end,
  },
}
