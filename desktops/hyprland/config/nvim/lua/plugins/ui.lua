return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    config = function()
      require("catppuccin").setup({ flavour = "mocha" })
      vim.cmd.colorscheme("catppuccin")
    end,
  },
  { "nvim-tree/nvim-web-devicons", lazy = true },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        component_separators = "",
        section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" },
        disabled_filetypes = { statusline = { "snacks_dashboard" } },
      },
      sections = {
        lualine_a = { { "mode", icon = "\u{e62b}" } },
        lualine_b = { { "filetype", icon_only = true, padding = { left = 1, right = 0 } }, "filename" },
        lualine_c = { "branch", "diff" },
        lualine_x = { "diagnostics", "lsp_status" },
        lualine_y = { { function() return vim.fn.fnamemodify(vim.fn.getcwd(), ":t") end, icon = "󰉋" } },
        lualine_z = { "location" },
      },
    },
  },
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    opts = {
      options = {
        diagnostics = "nvim_lsp",
        always_show_bufferline = false,
        close_command = function(n) Snacks.bufdelete(n) end,
        offsets = { { filetype = "NvimTree", text = "Files", separator = true } },
      },
    },
  },
  {
    "folke/snacks.nvim",
    lazy = false,
    priority = 900,
    opts = {
      indent = { animate = { enabled = false } },
      input = {},
      notifier = {},
      dashboard = {
        preset = {
          header = [[
███╗   ██╗██╗   ██╗██╗███╗   ███╗
████╗  ██║██║   ██║██║████╗ ████║
██╔██╗ ██║██║   ██║██║██╔████╔██║
██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝]],
          keys = {
            { icon = "󰈞 ", key = "f", desc = "Find file", action = ":Telescope find_files" },
            { icon = "󰋚 ", key = "o", desc = "Recent files", action = ":Telescope oldfiles" },
            { icon = "󰈬 ", key = "w", desc = "Find text", action = ":Telescope live_grep" },
            { icon = "󰌌 ", key = "c", desc = "Cheatsheet", action = ":Telescope keymaps" },
            { icon = "󰒓 ", key = "s", desc = "Settings", action = ":edit $MYVIMRC" },
            { icon = "󰒲 ", key = "l", desc = "Plugins", action = ":Lazy" },
            { icon = "󰗼 ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
      },
    },
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "helix",
      spec = {
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>r", group = "rust / rename" },
        { "<leader>c", group = "code / cheatsheet" },
        { "<leader>t", group = "theme / toggles" },
      },
    },
  },
}
