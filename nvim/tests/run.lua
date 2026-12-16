local script = debug.getinfo(1, 'S').source:sub(2)
local nvim_root = vim.fn.fnamemodify(script, ':h:h')
vim.opt.runtimepath:prepend(nvim_root)
package.path = nvim_root .. '/lua/?.lua;' .. nvim_root .. '/lua/?/init.lua;' .. package.path

local function check(condition, message)
  assert(condition, message)
end

local function test_lua_syntax()
  local files = vim.fn.glob(nvim_root .. '/**/*.lua', false, true)
  check(#files > 0, 'No Neovim Lua files found')
  for _, file in ipairs(files) do
    local chunk, err = loadfile(file)
    check(chunk ~= nil, file .. ': ' .. tostring(err))
  end
end

local function test_flutter_compat()
  local original_echo = vim.api.nvim_echo
  local original_set_lines = vim.api.nvim_buf_set_lines
  local echo_opts, writes = nil, 0
  vim.api.nvim_echo = function(_, _, opts)
    echo_opts = opts
    return 42
  end
  vim.api.nvim_buf_set_lines = function()
    writes = writes + 1
    if writes == 1 then
      error("Buffer is not 'modifiable'", 0)
    end
    return 17
  end

  require('prat.configs.flutter_compat').setup()
  check(vim.api.nvim_echo({}, false, { kind = 'progress', title = 'Flutter' }) == 42, 'progress echo return value')
  check(echo_opts.source == 'flutter-tools', 'progress echo receives a source')
  local explicit_opts = { kind = 'progress', source = 'custom' }
  vim.api.nvim_echo({}, false, explicit_opts)
  check(echo_opts == explicit_opts, 'explicit progress source is preserved')
  local plain_opts = { kind = 'echo' }
  vim.api.nvim_echo({}, false, plain_opts)
  check(echo_opts == plain_opts, 'non-progress echo options pass through')

  local log_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(log_buf, '__FLUTTER_DEV_LOG__')
  vim.bo[log_buf].modifiable = false
  vim.bo[log_buf].readonly = true
  check(vim.api.nvim_buf_set_lines(log_buf, 0, -1, false, { 'line' }) == 17, 'Flutter log write retries')
  check(writes == 2, 'Flutter log write retries exactly once')
  check(not vim.bo[log_buf].modifiable, 'Flutter log is read-only after retry')
  check(vim.bo[log_buf].readonly, 'Flutter log readonly state is restored')
  local after_retry = writes
  vim.api.nvim_buf_set_lines(log_buf, 0, -1, false, { 'next line' })
  check(writes == after_retry + 1, 'successful Flutter log writes are not retried')

  local regular_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(regular_buf, 'ordinary-buffer')
  local before = writes
  vim.api.nvim_buf_set_lines(regular_buf, 0, -1, false, { 'line' })
  check(writes == before + 1, 'non-log writes pass through without retry')

  vim.api.nvim_buf_delete(log_buf, { force = true })
  vim.api.nvim_buf_delete(regular_buf, { force = true })
  vim.api.nvim_echo = original_echo
  vim.api.nvim_buf_set_lines = original_set_lines
end

local function test_telescope_config()
  local setup_opts
  local telescope = { setup = function(opts) setup_opts = opts end, load_extension = function() end }
  package.loaded['telescope'] = telescope
  package.loaded['telescope.actions'] = {
    move_selection_previous = function() end,
    move_selection_next = function() end,
  }
  package.loaded['telescope.themes'] = { get_dropdown = function() return {} end }

  local spec = require('prat.plugin.plugins.telescope')
  check(spec.branch == nil and spec.version == '*', 'Telescope is not forced onto the incompatible 0.1.x branch')
  spec.config()
  check(setup_opts.defaults.preview.treesitter == true, 'Telescope previews use Neovim Tree-sitter highlighting')
end

local function test_statusline_devices()
  package.loaded['mini.statusline'] = { setup = function() end }
  local specs = require('prat.plugin.plugins.mini')
  local statusline_spec
  for _, spec in ipairs(specs) do
    if spec[1] == 'echasnovski/mini.statusline' then
      statusline_spec = spec
      break
    end
  end
  check(statusline_spec ~= nil, 'mini.statusline plugin spec exists')
  statusline_spec.config()

  _G.FlutterAppStatus = function() return '🟢 running' end
  local function render(device)
    vim.g.flutter_tools_decorations = { device = device, app_version = '1.2' }
    return require('mini.statusline').section_location()
  end

  local named = render({ name = 'Pixel', id = 'pixel-id' })
  check(named:find('📱 Pixel', 1, true) ~= nil, 'statusline shows device name')
  check(named:find('pixel-id', 1, true) == nil, 'statusline prefers device name over id')
  check(render({ name = '', id = 'pixel-id' }):find('📱 pixel-id', 1, true) ~= nil, 'statusline falls back to id')
  check(render('Legacy Device'):find('📱 Legacy Device', 1, true) ~= nil, 'statusline supports string device')
  check(render({}):find('📱', 1, true) == nil, 'statusline skips empty device table')
  vim.g.flutter_tools_decorations = nil
  check(require('mini.statusline').section_location():find('1.2', 1, true) == nil, 'missing decorations are safe')
end

test_lua_syntax()
test_flutter_compat()
test_telescope_config()
test_statusline_devices()
print('Neovim config tests passed')
