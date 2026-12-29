-- Highlights and jumps (%) between matching pairs using Tree-sitter: brackets,
-- if/else/end, function/end, HTML/JSX tags... Replaces the built-in matchparen
-- and matchit (both stay disabled in config/lazy.lua).
-- Not lazy-loaded on purpose: the README advises against it, and it loads
-- very little at startup.
return {
  {
    "andymass/vim-matchup",
    opts = {
      matchparen = {
        -- show the matching line in a popup when the match is off screen
        -- (full width, so it cleanly covers a treesitter-context line at the top)
        offscreen = { method = "popup", fullwidth = true },
        -- highlight after a short pause instead of on every cursor move
        deferred = 1,
      },
    },
  },
}
