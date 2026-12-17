-- Serveurs LSP, complétion et diagnostics natifs. Les serveurs sont installés par Mason.
local servers = {
  'pyright', 'ruff', 'bashls', 'lua_ls', 'jsonls', 'yamlls',
  'marksman', 'terraformls', 'ts_ls', 'html', 'cssls',
}
vim.lsp.enable(servers)

vim.diagnostic.config({
  severity_sort = true,
  float = { border = 'rounded' },
  virtual_text = { source = 'if_many' },
})

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('perso-lsp', { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    local buf = ev.buf
    local function map(keys, fn, desc)
      vim.keymap.set('n', keys, fn, { buffer = buf, desc = desc })
    end

    -- Complétion automatique native
    if client and client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })
    end

    map('gd', vim.lsp.buf.definition, 'Aller à la définition')
    map('gr', '<cmd>FzfLua lsp_references<cr>', 'Références')
    map('gi', '<cmd>FzfLua lsp_implementations<cr>', 'Implémentations')
    map('K', vim.lsp.buf.hover, 'Documentation')
    map('<Leader>lr', vim.lsp.buf.rename, 'Renommer')
    map('<Leader>la', vim.lsp.buf.code_action, 'Actions possibles')
    map('<Leader>lf', function() vim.lsp.buf.format({ async = true }) end, 'Formater')
    map('<Leader>ls', '<cmd>FzfLua lsp_document_symbols<cr>', 'Symboles du fichier')
  end,
})
