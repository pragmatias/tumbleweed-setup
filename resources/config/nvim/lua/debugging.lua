-- Débogage (DAP) : Python via debugpy, Scala via Metals. Chargé à la demande.
local dap = require('dap')
local view = require('dap-view')
view.setup()

-- Python : debugpy installé par Mason
local debugpy = vim.fn.stdpath('data') .. '/mason/packages/debugpy/venv/bin/python'
if vim.fn.filereadable(debugpy) == 1 then
  require('dap-python').setup(debugpy)
end

local map = vim.keymap.set
map('n', '<Leader>db', dap.toggle_breakpoint, { desc = 'Point d\'arrêt' })
map('n', '<Leader>dc', dap.continue, { desc = 'Continuer' })
map('n', '<Leader>di', dap.step_into, { desc = 'Entrer dans' })
map('n', '<Leader>do', dap.step_over, { desc = 'Passer par-dessus' })
map('n', '<Leader>dO', dap.step_out, { desc = 'Sortir de' })
map('n', '<Leader>dv', view.toggle, { desc = 'Panneau de débogage' })
map('n', '<Leader>dq', dap.terminate, { desc = 'Arrêter le débogage' })

-- Scala : Metals, à l'ouverture d'un fichier Scala ou sbt
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'scala', 'sbt' },
  group = vim.api.nvim_create_augroup('perso-metals', { clear = true }),
  callback = function()
    local metals = require('metals')
    local cfg = metals.bare_config()
    cfg.init_options.statusBarProvider = 'off'
    metals.initialize_or_attach(cfg)
  end,
})
