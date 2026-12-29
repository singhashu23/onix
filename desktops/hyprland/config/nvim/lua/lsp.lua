-- Language servers give completion, errors as you type and go-to-definition.
vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", ".git" },
  settings = {
    ["rust-analyzer"] = {
      check = { command = "clippy" }, -- clippy also explains better ways to write things
    },
  },
})

if vim.fn.executable("rust-analyzer") == 1 then
  vim.lsp.enable("rust_analyzer")
end

vim.diagnostic.config({
  virtual_text = { prefix = "●" },
  severity_sort = true,
  float = { source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "󰅙",
      [vim.diagnostic.severity.WARN] = "\u{f071}",
      [vim.diagnostic.severity.INFO] = "󰋼",
      [vim.diagnostic.severity.HINT] = "󰌵",
    },
  },
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local function map(mode, keys, action, desc)
      vim.keymap.set(mode, keys, action, { buffer = ev.buf, desc = desc })
    end
    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "K", vim.lsp.buf.hover, "Show documentation")
    map("n", "<leader>ra", vim.lsp.buf.rename, "Rename")
    map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code actions (quick fixes)")
    map("n", "<leader>fm", function() vim.lsp.buf.format() end, "Format file")
    map("n", "<leader>d", vim.diagnostic.open_float, "Show full error")
    map("n", "<leader>ds", vim.diagnostic.setloclist, "List errors")
    map("n", "<leader>ti", function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
    end, "Toggle type hints")
  end,
})
vim.lsp.inlay_hint.enable(true) -- show the types Rust works out for you

vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.rs",
  desc = "Format Rust on save",
  callback = function(ev)
    if #vim.lsp.get_clients({ bufnr = ev.buf, name = "rust_analyzer" }) > 0 then
      vim.lsp.buf.format({ bufnr = ev.buf, name = "rust_analyzer", timeout_ms = 2000 })
    end
  end,
})
