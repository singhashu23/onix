-- nvim-tree replaces the built-in file browser
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = "yes"
o.termguicolors = true
o.showmode = false          -- the statusline shows it
o.laststatus = 3            -- one statusline for all splits
o.scrolloff = 8
o.wrap = false
o.winborder = "rounded"
o.fillchars = { eob = " " }

o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true

o.ignorecase = true
o.smartcase = true          -- a capital letter makes the search exact
o.splitright = true
o.splitbelow = true

o.mouse = "a"
o.clipboard = "unnamedplus" -- share the system clipboard
o.undofile = true           -- undo survives closing the file
o.updatetime = 250
o.timeoutlen = 400

vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Flash copied text",
  callback = function() vim.hl.on_yank() end,
})
