return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    -- enabled = false,
    opts = {
      flavour = "latte",
      -- flavour = "mocha",
      transparent_background = true,
      float = {
        transparent = true,
      },
      -- Catppuccin defaults this to true, which scans every installed plugin on each
      -- startup (~14ms). The integrations are listed explicitly below instead.
      auto_integrations = false,
      -- Integrations for installed plugins that neither catppuccin's defaults nor
      -- LazyVim's catppuccin spec enable. LazyVim already covers aerial, blink, flash,
      -- gitsigns, grug-far, mason, mini, neotest, noice, snacks, trouble, which-key...
      integrations = {
        dap = true,
        dap_ui = true,
        harpoon = true,
        neogit = true,
        octo = true,
        render_markdown = true,
      },
      custom_highlights = function(colors)
        return {
          -- The default cursor line is nearly the background color
          CursorLine = { bg = colors.crust },
          -- transparent_background removes the treesitter-context header's background, so
          -- it blends into the code. Give it back, with an underline that's visible.
          TreesitterContext = { bg = colors.mantle },
          TreesitterContextLineNumber = { bg = colors.mantle },
          TreesitterContextBottom = { sp = colors.surface2, style = { "underline" } },
        }
      end,
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-nvim",
    },
  },
}
