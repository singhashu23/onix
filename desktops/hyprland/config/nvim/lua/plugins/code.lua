-- Neovim already ships parsers for lua, markdown, vim and c
local parsers = { "rust", "toml", "bash", "fish", "json", "qmljs" }

return {
  {
    "nvim-treesitter/nvim-treesitter", -- precise syntax colours
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      -- building a parser needs the tree-sitter command
      if vim.fn.executable("tree-sitter") == 1 then
        require("nvim-treesitter").install(parsers)
      end
      vim.api.nvim_create_autocmd("FileType", {
        desc = "Use tree-sitter colours when a parser is installed",
        callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
      })
    end,
  },
  {
    "saghen/blink.cmp", -- completion menu
    version = "1.*", -- releases come with a ready-built matcher
    lazy = false,
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      -- Enter accepts, Tab / Shift-Tab move, Ctrl-Space opens
      keymap = {
        preset = "enter",
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },
      completion = {
        list = { selection = { preselect = false } },
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
      },
      signature = { enabled = true },
      sources = { default = { "lsp", "path", "snippets", "buffer" } },
    },
  },
}
