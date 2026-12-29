-- Better quickfix/location list windows (<leader>xq, <leader>xl): syntax
-- highlighting, context lines, and editing the list then :w to change the files.
return {
  {
    "stevearc/quicker.nvim",
    ft = "qf",
    opts = {
      keys = {
        {
          ">",
          function()
            require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
          end,
          desc = "Expand Context",
        },
        {
          "<",
          function()
            require("quicker").collapse()
          end,
          desc = "Collapse Context",
        },
      },
    },
  },
}
