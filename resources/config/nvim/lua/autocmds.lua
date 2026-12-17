-- Comportements automatiques.
local group = vim.api.nvim_create_augroup('perso', { clear = true })

-- Surligne brièvement ce qui vient d'être copié
vim.api.nvim_create_autocmd('TextYankPost', {
  group = group,
  callback = function() vim.hl.on_yank() end,
})

-- Recharge un fichier modifié hors de nvim (ex. par Claude Code ou opencode)
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold' }, {
  group = group,
  command = 'silent! checktime',
})
vim.api.nvim_create_autocmd('FileChangedShellPost', {
  group = group,
  callback = function() vim.notify('Fichier rechargé : modifié hors de nvim', vim.log.levels.WARN) end,
})

-- Retour à la dernière position dans le fichier
vim.api.nvim_create_autocmd('BufReadPost', {
  group = group,
  callback = function(ev)
    local last = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if last[1] > 0 and last[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, last)
    end
  end,
})
