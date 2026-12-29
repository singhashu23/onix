local function map(mode, keys, action, desc)
  vim.keymap.set(mode, keys, action, { desc = desc, silent = true })
end

-- General
map("i", "jk", "<Esc>", "Leave insert mode")
vim.keymap.set("n", ";", ":", { desc = "Command line" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search highlight")
map({ "n", "i" }, "<C-s>", "<cmd>write<cr>", "Save file")
map("n", "<C-c>", "<cmd>%y+<cr>", "Copy whole file")
map("n", "<leader>n", "<cmd>set number! relativenumber!<cr>", "Toggle line numbers")
vim.keymap.set("n", "<leader>/", "gcc", { remap = true, desc = "Toggle comment" })
vim.keymap.set("x", "<leader>/", "gc", { remap = true, desc = "Toggle comment" })

-- Splits
map("n", "<C-h>", "<C-w>h", "Go to left split")
map("n", "<C-j>", "<C-w>j", "Go to split below")
map("n", "<C-k>", "<C-w>k", "Go to split above")
map("n", "<C-l>", "<C-w>l", "Go to right split")

-- Buffers (the tabs along the top)
map("n", "<Tab>", "<cmd>BufferLineCycleNext<cr>", "Next buffer")
map("n", "<S-Tab>", "<cmd>BufferLineCyclePrev<cr>", "Previous buffer")
map("n", "<leader>b", "<cmd>enew<cr>", "New buffer")
map("n", "<leader>x", function() Snacks.bufdelete() end, "Close buffer")

-- File tree
map("n", "<C-n>", "<cmd>NvimTreeToggle<cr>", "Toggle file tree")
map("n", "<leader>e", "<cmd>NvimTreeFocus<cr>", "Focus file tree")

-- Find
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", "Find files")
map("n", "<leader>fa", "<cmd>Telescope find_files hidden=true no_ignore=true<cr>", "Find all files")
map("n", "<leader>fw", "<cmd>Telescope live_grep<cr>", "Find text in project")
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", "Find open buffers")
map("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>", "Find recent files")
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", "Find help")
map("n", "<leader>fz", "<cmd>Telescope current_buffer_fuzzy_find<cr>", "Find in this file")
map("n", "<leader>ch", "<cmd>Telescope keymaps<cr>", "Cheatsheet: search all keys")
map("n", "<leader>th", "<cmd>Telescope colorscheme enable_preview=true<cr>", "Try themes")

-- Git
map("n", "<leader>gg", function() Snacks.lazygit() end, "Open lazygit")
map("n", "<leader>gt", "<cmd>Telescope git_status<cr>", "Changed files")
map("n", "<leader>gb", "<cmd>Gitsigns blame_line<cr>", "Who changed this line")
map("n", "<leader>gp", "<cmd>Gitsigns preview_hunk<cr>", "Preview change")

-- Terminals. The same key hides them again.
local function term(position, count)
  return function()
    Snacks.terminal.toggle(nil, { count = count, win = { position = position } })
  end
end
map({ "n", "t" }, "<A-i>", term("float", 1), "Floating terminal")
map({ "n", "t" }, "<A-h>", term("bottom", 2), "Terminal below")
map({ "n", "t" }, "<A-v>", term("right", 3), "Terminal on the right")
map("t", "<C-x>", "<C-\\><C-n>", "Leave terminal mode")

-- Rust: run cargo in the project the current file belongs to
local function cargo(args)
  return function()
    local root = vim.fs.root(0, "Cargo.toml")
    if not root then
      return vim.notify("No Cargo.toml found above this file", vim.log.levels.WARN)
    end
    vim.cmd("silent! wall")
    Snacks.terminal.open("cargo " .. args, {
      cwd = root,
      auto_close = false,
      win = { position = "bottom" },
    })
  end
end
map("n", "<leader>rr", cargo("run"), "Cargo run")
map("n", "<leader>rt", cargo("test"), "Cargo test")
map("n", "<leader>rc", cargo("clippy"), "Cargo clippy (advice)")
