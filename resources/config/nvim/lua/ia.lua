-- Claude Code et opencode dans un panneau à droite (sidekick.nvim).
-- Rien n'est envoyé sans que tu valides dans l'outil (Entrée).
require('sidekick').setup({
  nes = { enabled = false },   -- pas de suggestions automatiques
})

local cli = require('sidekick.cli')
local map = vim.keymap.set
map('n', '<Leader>ii', function() cli.toggle() end, { desc = 'IA : ouvrir ou masquer' })
map('n', '<Leader>ic', function() cli.toggle({ name = 'claude' }) end, { desc = 'IA : Claude Code' })
map('n', '<Leader>io', function() cli.toggle({ name = 'opencode' }) end, { desc = 'IA : opencode' })
map({ 'n', 'x' }, '<Leader>ie', function() cli.send({ msg = '{selection}' }) end, { desc = 'IA : envoyer la sélection' })
map('n', '<Leader>id', function() cli.send({ msg = 'Corrige les erreurs signalées dans {file}' }) end, { desc = 'IA : envoyer les erreurs' })
map('n', '<Leader>ip', function() cli.prompt() end, { desc = 'IA : demandes prêtes' })
map('t', '<C-h>', '<C-\\><C-n><C-w>h', { desc = 'Revenir au code' })
