vim.g.mapleader = " "
vim.g.maplocalleader = ","

local opt = vim.opt

vim.o.sessionoptions = "buffers,curdir,localoptions,globals"

-- Prevent LSP from overwriting treesitter color settings (semantic tokens)
vim.hl.priorities.semantic_tokens = 95

-- line numbers
opt.relativenumber = false -- show relative line numbers
opt.number = true          -- shows absolute line number on cursor line (when relative number is on)

-- tabs & indentation
opt.tabstop = 2       -- 2 spaces for tabs (prettier default)
opt.shiftwidth = 2    -- 2 spaces for indent width
opt.expandtab = true  -- expand tab to spaces
opt.autoindent = true -- copy indent from current line when starting new one

-- search settings
opt.ignorecase = true -- ignore case when searching
opt.smartcase = true  -- if you include mixed case in your search, assumes you want case-sensitive

-- cursor line
opt.cursorline = true -- highlight the current cursor line

-- appearance
-- turn on termguicolors for nightfly colorscheme to work
-- (have to use iterm2 or any other true color terminal)
opt.termguicolors = true
--opt.background = "dark" -- colorschemes that can be light or dark will be made dark
opt.signcolumn = "yes" -- show sign column so that text doesn't shift

-- backspace
opt.backspace = "indent,eol,start" -- allow backspace on indent, end of line or insert mode start position

-- clipboard
opt.clipboard:append("unnamedplus") -- use system clipboard as default register

-- split windows
opt.splitright = true -- split vertical window to the right
opt.splitbelow = true -- split horizontal window to the bottom

-- turn off swapfile, keep persistent undo instead
opt.swapfile = false
opt.undofile = true

opt.updatetime = 250
opt.inccommand = "split" -- live preview of :s substitutions

opt.scrolloff = 999 -- Cursor stays at the center
opt.cmdheight = 0   --Hide commnadline

opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldtext = ""
opt.foldlevel = 99
opt.foldcolumn = "0"
opt.wrap = true

vim.diagnostic.config({
  virtual_text = false, -- tiny-inline-diagnostic renders inline diagnostics
})
