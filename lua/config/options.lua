require("config.remote_clipboard").setup()
-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Use basedpyright instead of pyright
vim.g.lazyvim_python_lsp = "basedpyright"

-- Enable autoformat on save
vim.g.autoformat = true

-- Avoid E325 swap prompt crashing Lua callbacks like neo-tree
vim.opt.shortmess:append("A")
