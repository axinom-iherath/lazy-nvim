-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- vim.keymap.set("x", "Y", [["+y]])

vim.keymap.set(
  "n",
  "<leader>cb",
  [[:set expandtab<cr>:center 80<cr>0<esc>vlc/*<esc>A<esc>40A<space><esc>d80<bar>vhc*/<esc>O/*<space><esc>74A-<esc>a<space>*/<esc>yyjp:set expandtab!<cr>]],
  { silent = true }
)

vim.keymap.set(
  "n",
  "<leader>cB",
  [[:set expandtab<cr>:center 80<cr>hhv0r-vllc/*<space><esc>A<space><esc>40A-<esc>d80<bar>vhh<space>c*/<esc>:set expandtab!<cr>]],
  { silent = true }
)

vim.keymap.set("n", "<leader>cL", "<cmd>LspRestart<cr>", { silent = true })

-- Copy the current file's absolute path (:CopyPath is defined in autocmds.lua)
vim.keymap.set("n", "<leader>fP", "<cmd>CopyPath<cr>", { desc = "Copy File Path" })

-- Location of the visual selection, with columns when it's characterwise:
--   v: file.lua:12:5-9 or file.lua:12:5-20:3     V, <C-v>: file.lua:12-20
local function selection_location(path)
  local s, e = vim.fn.getpos("v"), vim.fn.getpos(".")
  if s[2] > e[2] or (s[2] == e[2] and s[3] > e[3]) then
    s, e = e, s
  end
  local sl, el = s[2], e[2]
  if vim.fn.mode() ~= "v" then
    return sl == el and ("%s:%d"):format(path, sl) or ("%s:%d-%d"):format(path, sl, el)
  end
  -- After `$` the column is past the end of the line.
  local sc = math.max(1, math.min(s[3], #vim.fn.getline(sl)))
  local ec = math.max(1, math.min(e[3], #vim.fn.getline(el)))
  if sl ~= el then
    return ("%s:%d:%d-%d:%d"):format(path, sl, sc, el, ec)
  end
  return sc == ec and ("%s:%d:%d"):format(path, sl, sc) or ("%s:%d:%d-%d"):format(path, sl, sc, ec)
end

-- Copy the code location to the clipboard, e.g. to paste into a prompt:
--   normal: /abs/path/file.lua:12:5     visual: see selection_location()
vim.keymap.set({ "n", "x" }, "<leader>fy", function()
  local path = vim.fn.expand("%:p")
  if path == "" then
    return vim.notify("Buffer has no file", vim.log.levels.WARN)
  end
  local loc
  if vim.fn.mode():match("[vV\22]") then
    loc = selection_location(path)
    vim.cmd("normal! \27") -- leave visual mode
  else
    loc = ("%s:%d:%d"):format(path, vim.fn.line("."), vim.fn.col("."))
  end
  vim.fn.setreg("+", loc)
  vim.notify("Copied " .. loc)
end, { desc = "Copy File Location" })

-- Copy the selection with its location, as a fenced code block:
--   /abs/path/file.scss:40-45 (location as in <leader>fy)
--   ```scss
--   <selected text>
--   ```
-- Unlike <leader>fy, this includes the text itself, so unsaved edits come along.
vim.keymap.set("x", "<leader>fY", function()
  local path = vim.fn.expand("%:p")
  if path == "" then
    path = "[No Name]"
  end
  local loc = selection_location(path)
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  vim.cmd("normal! \27") -- leave visual mode
  local text = table.concat(lines, "\n")
  -- Use a fence longer than any run of backticks in the text, so it can't close early.
  local longest = 2
  for run in text:gmatch("`+") do
    longest = math.max(longest, #run)
  end
  local fence = string.rep("`", longest + 1)
  vim.fn.setreg("+", ("%s\n%s%s\n%s\n%s\n"):format(loc, fence, vim.bo.filetype, text, fence))
  vim.notify(("Copied %s with %d line%s"):format(loc, #lines, #lines == 1 and "" or "s"))
end, { desc = "Copy Selection with Location" })

-- Look up the word under the cursor (or the selection) on DevDocs, scoped to the
-- buffer's language, e.g. `::view-transition-group` in SCSS -> "css view-transition-group".
-- <leader>K is LazyVim's Keywordprg, so this lives in the search group instead.
local devdocs_scope = {
  css = "css",
  scss = "css",
  less = "css",
  html = "html",
  javascript = "javascript",
  javascriptreact = "react",
  typescript = "typescript",
  typescriptreact = "react",
  lua = "lua",
  go = "go",
  python = "python",
  rust = "rust",
  dart = "dart",
  sh = "bash",
  bash = "bash",
}
vim.keymap.set({ "n", "x" }, "<leader>sK", function()
  local query
  if vim.fn.mode():match("[vV\22]") then
    query = table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), " ")
    vim.cmd("normal! \27") -- leave visual mode
  elseif devdocs_scope[vim.bo.filetype] == "css" then
    -- Hyphens are part of CSS names (view-transition-group, animation-duration).
    local isk = vim.bo.iskeyword
    vim.bo.iskeyword = isk .. ",-"
    query = vim.fn.expand("<cword>")
    vim.bo.iskeyword = isk
  else
    query = vim.fn.expand("<cword>")
  end
  query = vim.trim(query)
  if query == "" then
    return vim.notify("Nothing to look up", vim.log.levels.WARN)
  end
  local scope = devdocs_scope[vim.bo.filetype]
  if scope then
    query = scope .. " " .. query
  end
  vim.ui.open("https://devdocs.io/#q=" .. vim.uri_encode(query))
end, { desc = "Search DevDocs" })

-- Floating terminal on <c-\> (was toggleterm). Same terminal as LazyVim's <c-/>:
-- opens/focuses the root-dir terminal, hides it when already in it. 2<c-\> opens a second one.
-- <C-\><C-n> still leaves terminal mode, since Neovim handles that pair itself.
vim.keymap.set({ "n", "t" }, [[<c-\>]], function()
  Snacks.terminal.focus(nil, { cwd = LazyVim.root() })
end, { desc = "Terminal (Root Dir)" })

-- Pin the LSP references of the symbol under the cursor so they stay highlighted
-- while scrolling (Snacks.words clears its highlight as soon as the cursor moves off).
-- Press again on a pinned reference to unpin. See lua/utils/pin_references.lua.
vim.keymap.set("n", "<leader>cH", function()
  require("utils.pin_references").toggle()
end, { desc = "Pin/Unpin References" })
