return {
  {
    "uga-rosa/ccc.nvim",
    keys = {
      {
        "<leader>cp",
        "<Cmd>CccPick<CR>",
        desc = "Color Picker",
        mode = { "v", "n" },
      },
    },
    opts = function()
      local ccc = require("ccc")
      local flutterHex = require("utils.flutter-hex")

      return {
        highlighter = {
          auto_enable = false,
          lsp = true,
        },
        outputs = {
          ccc.output.hex,
          ccc.output.hex_short,
          ccc.output.css_rgb,
          ccc.output.css_hsl,
          flutterHex,
        },
      }
    end,
  },

  -- Colour highlighting: Neovim's built-in LSP document colour (on by default in 0.12)
  -- is exact (rgb(), hsl(), named colours, Tailwind's real config) and skips comments.
  -- mini.hipatterns (LazyVim util.mini-hipatterns extra) only pattern-matches hex, so
  -- keep it just for buffers whose language server can't report colours (Lua, JSON...).
  {
    "nvim-mini/mini.hipatterns",
    opts = {
      -- Guesses from Tailwind's default palette; the Tailwind LSP reports the real colours.
      tailwind = { enabled = false },
    },
    init = function()
      local function lsp_colors(buf)
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
          if client:supports_method("textDocument/documentColor", buf) then
            return true
          end
        end
        return false
      end

      local function sync(buf)
        if not vim.api.nvim_buf_is_valid(buf) then
          return
        end
        local off = lsp_colors(buf)
        if off == (vim.b[buf].minihipatterns_disable == true) then
          return
        end
        vim.b[buf].minihipatterns_disable = off or nil
        if _G.MiniHipatterns then
          if off then
            MiniHipatterns.disable(buf)
          else
            MiniHipatterns.enable(buf)
          end
        end
      end

      vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
        group = vim.api.nvim_create_augroup("user_lsp_colors", { clear = true }),
        callback = function(ev)
          -- Detach fires before the client leaves the list; some servers (Tailwind)
          -- also register the colour capability a moment after attaching.
          vim.schedule(function()
            sync(ev.buf)
          end)
          vim.defer_fn(function()
            sync(ev.buf)
          end, 1500)
        end,
        desc = "Use LSP colours instead of mini.hipatterns when available",
      })
    end,
  },
}
