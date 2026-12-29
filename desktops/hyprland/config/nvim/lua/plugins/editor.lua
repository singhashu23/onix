return {
  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeFocus" },
    opts = {
      view = { width = 30 },
      update_focused_file = { enable = true },
      renderer = { root_folder_label = false, highlight_git = "name", indent_markers = { enable = true } },
    },
  },
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {
      defaults = {
        prompt_prefix = " \u{f002}  ",
        selection_caret = "\u{f0da} ",
        sorting_strategy = "ascending",
        layout_config = { horizontal = { prompt_position = "top", preview_width = 0.55 } },
        file_ignore_patterns = { "^target/", "^%.git/" },
      },
    },
  },
  { "lewis6991/gitsigns.nvim", event = { "BufReadPre", "BufNewFile" }, opts = {} },
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
}
