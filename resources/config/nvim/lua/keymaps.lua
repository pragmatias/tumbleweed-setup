-- Raccourcis. Espace affiche le panneau des touches possibles (mini.clue).
local map = vim.keymap.set
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Déplacements : Ctrl-hjkl passe d'une fenêtre à l'autre (et d'un panneau tmux au bord)
map('n', '<C-h>', '<C-w>h', { desc = 'Fenêtre gauche' })
map('n', '<C-j>', '<C-w>j', { desc = 'Fenêtre bas' })
map('n', '<C-k>', '<C-w>k', { desc = 'Fenêtre haut' })
map('n', '<C-l>', '<C-w>l', { desc = 'Fenêtre droite' })
map('n', '<C-Left>', '<cmd>vertical resize -2<cr>', { desc = 'Réduire la largeur' })
map('n', '<C-Right>', '<cmd>vertical resize +2<cr>', { desc = 'Élargir la largeur' })
map('n', '<C-Up>', '<cmd>resize +2<cr>', { desc = 'Agrandir la hauteur' })
map('n', '<C-Down>', '<cmd>resize -2<cr>', { desc = 'Réduire la hauteur' })

-- Fichiers, recherche (fzf-lua)
map('n', '<Leader>ff', '<cmd>FzfLua files<cr>', { desc = 'Chercher un fichier' })
map('n', '<Leader>fg', '<cmd>FzfLua live_grep<cr>', { desc = 'Chercher dans le texte' })
map('n', '<Leader>fb', '<cmd>FzfLua buffers<cr>', { desc = 'Buffers ouverts' })
map('n', '<Leader>fr', '<cmd>FzfLua oldfiles<cr>', { desc = 'Fichiers récents' })
map('n', '<Leader>fk', '<cmd>FzfLua keymaps<cr>', { desc = 'Tous les raccourcis' })
map('n', '<Leader>fh', '<cmd>FzfLua help_tags<cr>', { desc = 'Aide Neovim' })
map('n', '<Leader>e', '<cmd>lua MiniFiles.open()<cr>', { desc = 'Explorateur de fichiers' })

-- Fichiers et buffers
map('n', '<Leader>w', '<cmd>write<cr>', { desc = 'Enregistrer' })
map('n', '<Leader>q', '<cmd>confirm quit<cr>', { desc = 'Quitter' })
map('n', '<Leader>bd', '<cmd>bdelete<cr>', { desc = 'Fermer le buffer' })
map('n', '<Leader>bn', '<cmd>bnext<cr>', { desc = 'Buffer suivant' })
map('n', '<Leader>bp', '<cmd>bprevious<cr>', { desc = 'Buffer précédent' })
map('n', '<Leader>v', '<cmd>vsplit<cr>', { desc = 'Découper à droite' })
map('n', '<Leader>s', '<cmd>split<cr>', { desc = 'Découper en bas' })
map('n', '<Leader>?', '<cmd>FzfLua help_tags<cr>', { desc = 'Aide : chercher' })

-- Recherche : l'aide reste en tête, Échap efface la surbrillance
map('n', '<Esc>', '<cmd>nohlsearch<cr>', { desc = 'Effacer la surbrillance' })

-- Diagnostics : [d et ]d (et non [c, qui sert à Vim pour les blocs git)
map('n', '[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = 'Diagnostic précédent' })
map('n', ']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = 'Diagnostic suivant' })
map('n', '<Leader>xd', '<cmd>FzfLua diagnostics_document<cr>', { desc = 'Diagnostics du fichier' })
map('n', '<Leader>xx', '<cmd>FzfLua diagnostics_workspace<cr>', { desc = 'Diagnostics du projet' })
