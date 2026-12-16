local script = debug.getinfo(1, 'S').source:sub(2)
local nvim_root = vim.fn.fnamemodify(script, ':h:h')

vim.cmd.edit(vim.fn.fnameescape(nvim_root .. '/init.lua'))
vim.cmd.edit(vim.fn.fnameescape(nvim_root .. '/lua/prat/plugin/plugins/telescope.lua'))

vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Space><Space>', true, false, true), 'xt', false)
assert(vim.wait(2000, function()
  return vim.bo.filetype == 'TelescopePrompt'
end, 20), 'Space Space did not open the Telescope buffers picker')

vim.wait(500)
local messages = vim.fn.execute('messages')
assert(not messages:find('ft_to_lang', 1, true), 'Telescope called the removed nvim-treesitter ft_to_lang API')
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'xt', false)
assert(vim.wait(1000, function()
  return vim.bo.filetype == 'lua'
end, 20), 'Could not return to the source buffer after closing Telescope')

local buf = vim.api.nvim_get_current_buf()
local lsp_autocmds = vim.api.nvim_get_autocmds({ event = 'LspAttach', group = 'kickstart-lsp-attach' })
assert(#lsp_autocmds > 0, 'LSP keymap autocmd was not registered')
local original_get_clients = vim.lsp.get_clients
local original_get_client_by_id = vim.lsp.get_client_by_id
local original_buf_request_all = vim.lsp.buf_request_all
local requests = {}
local fake_client = {
  offset_encoding = 'utf-16',
  supports_method = function() return true end,
  is_stopped = function() return true end,
}
vim.lsp.get_clients = function() return { fake_client } end
vim.lsp.get_client_by_id = function() return fake_client end
vim.lsp.buf_request_all = function(request_buf, method, params, callback)
  local resolved = type(params) == 'function' and params(fake_client, request_buf) or params
  assert(type(resolved.position.character) == 'number', method .. ' produced no LSP cursor position')
  requests[method] = resolved
  callback({})
end
lsp_autocmds[1].callback({ buf = buf, data = { client_id = 1 } })

for _, key in ipairs({ 'gd', 'gr', 'gi' }) do
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), 'xt', false)
end

vim.lsp.get_clients = original_get_clients
vim.lsp.get_client_by_id = original_get_client_by_id
vim.lsp.buf_request_all = original_buf_request_all
assert(requests['textDocument/definition'], 'gd did not issue a definition request')
assert(requests['textDocument/references'], 'gr did not issue a references request')
assert(requests['textDocument/implementation'], 'gi did not issue an implementation request')
messages = vim.fn.execute('messages')
assert(not messages:find('position_encoding: expected string, got nil', 1, true), 'LSP mapping passed a nil position encoding')
print('Telescope Space Space preview integration passed')
print('LSP gd/gr/gi position encoding integration passed')
vim.cmd 'qa!'
