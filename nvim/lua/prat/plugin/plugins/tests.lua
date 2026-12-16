-- Test Explorer (like VS Code's Testing panel): run a test, a file or all
-- tests, see ✓/✗ next to each test and the failure output.
-- Idea from ArinFaraj/nvim-config (neotest + neotest-dart).
--   <leader>Tn  run the nearest test        <leader>Tf  run this file
--   <leader>Ta  run all tests               <leader>Tl  run the last test again
--   <leader>Td  debug the nearest test      <leader>Ts  test panel (summary)
--   <leader>To  output of the test          <leader>TO  output panel
--   ]t / [t     next / previous failed test
return {
  'nvim-neotest/neotest',
  dependencies = {
    'nvim-neotest/nvim-nio',
    'nvim-lua/plenary.nvim',
    'nvim-treesitter/nvim-treesitter',
    'sidlatau/neotest-dart',
  },
  keys = {
    { '<leader>Tn', function() require('neotest').run.run() end, desc = 'Test: run nearest' },
    { '<leader>Tf', function() require('neotest').run.run(vim.fn.expand '%') end, desc = 'Test: run file' },
    { '<leader>Ta', function() require('neotest').run.run(vim.uv.cwd()) end, desc = 'Test: run all' },
    { '<leader>Tl', function() require('neotest').run.run_last() end, desc = 'Test: run last' },
    { '<leader>Td', function() require('neotest').run.run { strategy = 'dap' } end, desc = 'Test: debug nearest' },
    { '<leader>Ts', function() require('neotest').summary.toggle() end, desc = 'Test: summary panel' },
    { '<leader>To', function() require('neotest').output.open { enter = true, auto_close = true } end, desc = 'Test: output' },
    { '<leader>TO', function() require('neotest').output_panel.toggle() end, desc = 'Test: output panel' },
    { '<leader>TS', function() require('neotest').run.stop() end, desc = 'Test: stop' },
    { ']t', function() require('neotest').jump.next { status = 'failed' } end, desc = 'Next failed test' },
    { '[t', function() require('neotest').jump.prev { status = 'failed' } end, desc = 'Previous failed test' },
  },
  config = function()
    require('neotest').setup {
      adapters = {
        require 'neotest-dart' {
          command = 'flutter', -- 'dart' for pure Dart packages
          use_lsp = true, -- understands test names built with variables
        },
      },
      status = { virtual_text = true }, -- ✓ / ✗ next to each test
      output = { open_on_run = false },
      quickfix = { open = false },
    }
  end,
}
