-- Raccourcis git dans nvim (gitsigns) et lazygit dans un terminal flottant.
local map = vim.keymap.set
local gs = require('gitsigns')

map('n', ']c', function() gs.nav_hunk('next') end, { desc = 'Bloc git suivant' })
map('n', '[c', function() gs.nav_hunk('prev') end, { desc = 'Bloc git précédent' })
map('n', '<Leader>gp', gs.preview_hunk, { desc = 'Aperçu du bloc' })
map('n', '<Leader>gs', gs.stage_hunk, { desc = 'Préparer le bloc' })
map('n', '<Leader>gr', gs.reset_hunk, { desc = 'Annuler le bloc' })
map('n', '<Leader>gl', gs.blame_line, { desc = 'Auteur de la ligne' })
map('n', '<Leader>gd', gs.diffthis, { desc = 'Différences du fichier' })

-- lazygit dans une fenêtre flottante
local function lazygit()
  local buf = vim.api.nvim_create_buf(false, true)
  local w, h = math.floor(vim.o.columns * 0.9), math.floor(vim.o.lines * 0.9)
  vim.api.nvim_open_win(buf, true, {
    relative = 'editor', width = w, height = h,
    row = math.floor((vim.o.lines - h) / 2), col = math.floor((vim.o.columns - w) / 2),
    border = 'rounded',
  })
  vim.fn.termopen('lazygit', { on_exit = function() vim.api.nvim_buf_delete(buf, { force = true }) end })
  vim.cmd.startinsert()
end
map('n', '<Leader>gg', lazygit, { desc = 'lazygit' })
