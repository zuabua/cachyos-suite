-- LazyVim owns the broad editor defaults. These are the few intentional Cozy
-- preferences that differ from upstream.
vim.opt.wrap = false
vim.opt.smoothscroll = true
vim.opt.scrolloff = 6
vim.opt.sidescrolloff = 6
vim.opt.cursorline = true
vim.opt.termguicolors = true

vim.g.lazyvim_picker = "snacks"
vim.g.lazyvim_cmp = "blink.cmp"
vim.g.lazyvim_python_lsp = "basedpyright"
vim.g.lazyvim_python_ruff = "ruff"

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = "yes"
-- A permanent column band interrupts the otherwise quiet editing surface.
-- LSP/formatter limits still enforce project-specific line length where used.
vim.opt.colorcolumn = ""
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.undofile = true
