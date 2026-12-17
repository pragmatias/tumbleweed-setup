-- Plugins via vim.pack (natif Neovim). Mise à jour : :lua vim.pack.update()
vim.pack.add({
  'https://github.com/catppuccin/nvim',
  'https://github.com/ibhagwan/fzf-lua',
  'https://github.com/echasnovski/mini.nvim',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/lewis6991/gitsigns.nvim',
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/scalameta/nvim-metals',
  'https://github.com/mfussenegger/nvim-dap',
  'https://github.com/igorlfs/nvim-dap-view',
  'https://github.com/mfussenegger/nvim-dap-python',
  'https://github.com/folke/sidekick.nvim',
})

-- Thème
require('catppuccin').setup({ flavour = 'mocha' })
vim.cmd.colorscheme('catppuccin')

-- Recherche de fichiers et de texte
require('fzf-lua').setup({ 'default-title' })

-- Icônes, barre d'état, explorateur, paires, panneau des touches, indentation
require('mini.icons').setup()
require('mini.statusline').setup()
require('mini.pairs').setup()
require('mini.indentscope').setup({ symbol = '│' })
require('mini.files').setup()
local clue = require('mini.clue')
clue.setup({
  triggers = {
    { mode = 'n', keys = '<Leader>' }, { mode = 'x', keys = '<Leader>' },
    { mode = 'n', keys = 'g' }, { mode = 'n', keys = '[' }, { mode = 'n', keys = ']' },
  },
  clues = { clue.gen_clues.g(), clue.gen_clues.builtin_completion(), clue.gen_clues.windows() },
  window = { delay = 300 },
})

-- Syntaxe (branche main : il faut installer les analyseurs explicitement)
local ts = require('nvim-treesitter')
ts.install({ 'python', 'markdown', 'markdown_inline', 'bash', 'yaml', 'json', 'lua',
  'terraform', 'sql', 'scala', 'typescript', 'tsx', 'html', 'css', 'vim', 'vimdoc', 'git_rebase', 'gitcommit' })
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- Serveurs LSP et débogueurs installés par Mason
require('mason').setup()

-- Git : signes dans la marge et blocs (raccourcis dans keymaps.lua)
require('gitsigns').setup({ signs_staged_enable = true })
