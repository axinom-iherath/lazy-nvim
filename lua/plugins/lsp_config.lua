-- LazyVim's ]] / [[ / <a-n> / <a-p> (Snacks.words reference jumps) are only mapped when
-- `Snacks.words.is_enabled()` is true, but LazyVim checks the *current* buffer instead
-- of the one the LSP is attaching to. A file the server attaches to while another
-- buffer is focused (picker, codediff explorer, oil...) never got the mapping, so ]]
-- fell back to Vim's built-in section motion (jump to end of file). Same keys, but
-- checking the right buffer.
local function reference_key(lhs, count, cycle, desc)
  return {
    lhs,
    function()
      Snacks.words.jump(count * vim.v.count1, cycle)
    end,
    has = "documentHighlight",
    desc = desc,
    enabled = function(buf)
      return Snacks.words.is_enabled({ buf = buf })
    end,
  }
end

-- Formatting comes from conform (prettier / oxfmt), not the TypeScript servers.
local function disable_formatting(server)
  Snacks.util.lsp.on({ name = server }, function(_, client)
    client.server_capabilities.documentFormattingProvider = false
    client.server_capabilities.documentRangeFormattingProvider = false
  end)
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      diagnostics = {
        float = {
          border = "rounded",
        },
      },
      inlay_hints = {
        exclude = { "typescript", "typescriptreact", "vue", "dart" },
      },
      servers = {
        ["*"] = {
          keys = {
            reference_key("]]", 1, false, "Next Reference"),
            reference_key("[[", -1, false, "Prev Reference"),
            reference_key("<a-n>", 1, true, "Next Reference"),
            reference_key("<a-p>", -1, true, "Prev Reference"),
          },
        },
        cssls = {},
        cssmodules_ls = {},
        yamlls = {
          settings = {
            yaml = {
              format = {
                enable = false,
              },
              customTags = {
                "!Base64 scalar",
                "!Cidr scalar",
                "!And sequence",
                "!Equals sequence",
                "!If sequence",
                "!Not sequence",
                "!Or sequence",
                "!Condition scalar",
                "!FindInMap sequence",
                "!GetAtt sequence",
                "!GetAZs scalar",
                "!ImportValue scalar",
                "!Join sequence",
                "!Select sequence",
                "!Split sequence",
                "!Sub scalar",
                "!Transform mapping",
                "!Ref scalar",
              },
            },
          },
        },
        jsonls = {
          settings = {
            json = {
              format = {
                enable = false,
              },
            },
          },
        },
        graphql = {},
        dartls = {
          enabled = false,
        },
        html = {},
        tailwindcss = {
          settings = {
            tailwindCSS = {
              classFunctions = {
                "tv",
              },
            },
          },
        },
        tilt_ls = {},
        buf_ls = {},
        -- Disabled explicitly: Mason starts any installed server that isn't.
        harper_ls = {
          enabled = false,
        },
        cspell_ls = {},
        -- Only for Vue files: tsc can't load the Vue TypeScript plugin.
        vtsls = {
          enabled = true,
        },
      },
      setup = {
        tsc = disable_formatting,
        vtsls = disable_formatting,
      },
    },
  },
}
