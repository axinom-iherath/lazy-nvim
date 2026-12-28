-- Snacks.words highlights the references a language server reports, and nothing
-- without one. mini.cursorword fills that gap by underlining the same word (plain
-- text match) in files and codediff's past revisions that have no such server.
local function use_fallback(buf)
  if #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentHighlight" }) > 0 then
    return false
  end
  -- Skip special buffers (pickers, file trees, terminals...) except codediff's
  return vim.bo[buf].buftype == "" or vim.startswith(vim.api.nvim_buf_get_name(buf), "codediff://")
end

return {
  {
    "nvim-mini/mini.cursorword",
    event = "VeryLazy",
    opts = { delay = 200 }, -- same as Snacks.words
    init = function()
      -- Registered before the plugin's own autocmds, so its off switch is up to
      -- date each time it decides whether to highlight.
      vim.api.nvim_create_autocmd({ "CursorMoved", "ModeChanged" }, {
        group = vim.api.nvim_create_augroup("user_cursorword_fallback", { clear = true }),
        callback = function(ev)
          vim.b[ev.buf].minicursorword_disable = not use_fallback(ev.buf)
        end,
        desc = "Use mini.cursorword only without LSP reference highlights",
      })
    end,
  },
}
