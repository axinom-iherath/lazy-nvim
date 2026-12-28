-- JS/TS symbols: tsc (like vtsls) reports `const fn = () => {}` as a Variable, and LazyVim's
-- kind filter hides Variables, so arrow-function handlers were missing from
-- <leader>ss (and from Aerial once its LSP backend took over). Aerial's Tree-sitter
-- backend reports them as Functions and is ready before the server, so it goes first for
-- these filetypes, and <leader>ss opens Aerial in buffers where tsc is attached.
local ts_first = { "treesitter", "lsp" }

return {
  {
    "stevearc/aerial.nvim",
    opts = function(_, opts)
      opts.autojump = true
      opts.link_tree_to_folds = false
      opts.close_on_select = true
      opts.close_automatic_events = { "unfocus", "switch_buffer" }
      opts.layout = vim.tbl_deep_extend("force", opts.layout or {}, { max_width = { 200, 0.5 } })
      -- Replaced (not merged): LazyVim sets a plain list, Aerial wants a per-filetype map here.
      opts.backends = {
        ["_"] = { "lsp", "treesitter", "markdown", "man" },
        javascript = ts_first,
        javascriptreact = ts_first,
        typescript = ts_first,
        typescriptreact = ts_first,
      }
    end,
    -- <leader>cs (Aerial sidebar toggle) comes from the LazyVim aerial extra
    keys = {
      {
        "<leader>sA",
        function()
          require("aerial").snacks_picker()
        end,
        desc = "Aerial Symbols (Finder)",
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        tsc = {
          keys = {
            {
              "<leader>ss",
              function()
                require("aerial").snacks_picker()
              end,
              desc = "Goto Symbol (Aerial)",
            },
          },
        },
      },
    },
  },
}
