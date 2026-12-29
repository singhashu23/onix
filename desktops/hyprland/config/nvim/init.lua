-- Neovim setup in the style of NvChad. Start here:
--   lua/options.lua   editor settings
--   lua/mappings.lua  keys (Space is the leader; press it and wait for a menu)
--   lua/lsp.lua       language servers and diagnostics
--   lua/plugins/      one file per group of plugins
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("options")

-- Install the plugin manager on first start
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    error("Could not download lazy.nvim:\n" .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  install = { colorscheme = { "catppuccin" } },
  change_detection = { notify = false },
  rocks = { enabled = false },
  ui = { border = "rounded" },
})

require("lsp")
require("mappings")
