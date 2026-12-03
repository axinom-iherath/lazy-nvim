-- Pin the LSP references of the symbol under the cursor, so they stay highlighted
-- while you scroll or move away. Snacks.words only shows references while the
-- cursor is on one, and clears them on every move; pins live in their own namespace,
-- so Snacks never touches them.
--
-- toggle(): on a pinned reference -> unpin; anywhere else -> pin the symbol under
-- the cursor (replacing the previous pin in this buffer).
local M = {}

local ns = vim.api.nvim_create_namespace("user_pinned_references")

-- Default look: like a search match, so pins stand out from Snacks.words' live highlight.
-- Override with vim.api.nvim_set_hl(0, "LspReferencePinned", {...}) if you prefer.
local function set_hl()
  vim.api.nvim_set_hl(0, "LspReferencePinned", { link = "Search", default = true })
end
set_hl()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("user_pinned_references", { clear = true }),
  callback = set_hl,
})

local function pinned_at_cursor(buf)
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  row = row - 1
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, ns, { row, 0 }, { row, -1 }, { details = true })) do
    if col >= m[3] and col < (m[4].end_col or m[3] + 1) then
      return true
    end
  end
  return false
end

function M.clear(buf)
  vim.api.nvim_buf_clear_namespace(buf or 0, ns, 0, -1)
end

function M.pin()
  local buf = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentHighlight" })[1]
  if not client then
    return vim.notify("No LSP with document highlights in this buffer", vim.log.levels.WARN)
  end
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  client:request("textDocument/documentHighlight", params, function(err, result)
    if err or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    if not result or vim.tbl_isempty(result) then
      return vim.notify("No references to pin here", vim.log.levels.INFO)
    end
    M.clear(buf)
    for _, ref in ipairs(result) do
      local s, e = ref.range.start, ref.range["end"]
      local s_line = vim.api.nvim_buf_get_lines(buf, s.line, s.line + 1, false)[1] or ""
      local e_line = vim.api.nvim_buf_get_lines(buf, e.line, e.line + 1, false)[1] or ""
      pcall(vim.api.nvim_buf_set_extmark, buf, ns, s.line, vim.str_byteindex(s_line, client.offset_encoding, s.character, false), {
        end_row = e.line,
        end_col = vim.str_byteindex(e_line, client.offset_encoding, e.character, false),
        hl_group = "LspReferencePinned",
        priority = 150, -- above Snacks.words' reference highlight
      })
    end
    vim.notify(("Pinned %d reference%s"):format(#result, #result == 1 and "" or "s"))
  end, buf)
end

function M.toggle()
  local buf = vim.api.nvim_get_current_buf()
  if pinned_at_cursor(buf) then
    M.clear(buf)
    vim.notify("Unpinned references")
  else
    M.pin()
  end
end

return M
