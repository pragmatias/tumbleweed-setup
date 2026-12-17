-- Options générales (pas de valeur par défaut recopiée).
local o = vim.opt

o.number = true
o.relativenumber = true
o.mouse = 'a'                 -- souris utilisable partout
o.clipboard = 'unnamedplus'   -- presse-papiers système (WSLg / KDE)
o.undofile = true
o.ignorecase = true
o.smartcase = true
o.signcolumn = 'yes'
o.termguicolors = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 6
o.updatetime = 250
o.timeoutlen = 400            -- délai du panneau des touches (mini.clue)
o.confirm = true              -- demande avant de quitter un fichier modifié
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.wrap = false
o.completeopt = { 'menuone', 'noselect', 'popup' }
o.laststatus = 3              -- une seule barre d'état
