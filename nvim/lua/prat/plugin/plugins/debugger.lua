-- debug.lua
--
-- Shows how to use the DAP plugin to debug your code.
--
-- Primarily focused on configuring the debugger for Go, but can
-- be extended to other languages as well. That's why it's called
-- kickstart.nvim and not kitchen-sink.nvim ;)

return {
  -- NOTE: Yes, you can install new plugins here!
  'mfussenegger/nvim-dap',
  -- NOTE: And you can specify dependencies as well
  dependencies = {
    -- Creates a beautiful debugger UI
    'rcarriga/nvim-dap-ui',

    -- Required dependency for nvim-dap-ui
    'nvim-neotest/nvim-nio',

    -- Installs the debug adapters for you
    'williamboman/mason.nvim',
    'jay-babu/mason-nvim-dap.nvim',

    -- Shows variable values inline next to the code while paused (like VS Code)
    'theHamsta/nvim-dap-virtual-text',

    -- Add your own debuggers here
    -- 'leoluz/nvim-dap-go',
  },
  keys = {
    -- Basic debugging keymaps, feel free to change to your liking!
    {
      '<F5>',
      function()
        -- Flutter project with no session: run through flutter-tools (dev log,
        -- launch.json flavor picker, app state). Otherwise normal continue.
        if _G.PratFlutterDebug then
          return _G.PratFlutterDebug()
        end
        if vim.fn.filereadable(vim.fn.getcwd() .. '/pubspec.yaml') == 1 and not require('dap').session() then
          require('lazy').load { plugins = { 'flutter-tools.nvim' } }
          return vim.cmd 'FlutterRun'
        end
        require('dap').continue()
      end,
      desc = 'Debug: Start/Continue (Flutter: pick launch.json entry)',
    },
    {
      '<F1>',
      function()
        require('dap').step_into()
      end,
      desc = 'Debug: Step Into',
    },
    {
      '<F2>',
      function()
        require('dap').step_over()
      end,
      desc = 'Debug: Step Over',
    },
    {
      '<F3>',
      function()
        require('dap').step_out()
      end,
      desc = 'Debug: Step Out',
    },
    {
      '<leader>b',
      function()
        require('dap').toggle_breakpoint()
      end,
      desc = 'Debug: Toggle Breakpoint',
    },
    {
      '<leader>db',
      function()
        require('dap').toggle_breakpoint()
      end,
      desc = 'Debug: Toggle Breakpoint',
    },
    {
      '<leader>B',
      function()
        require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ')
      end,
      desc = 'Debug: Set Breakpoint',
    },
    {
      'B',
      function()
        require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ')
      end,
      desc = 'Debug: Set Breakpoint (B key)',
    },
    -- ── VS Code debug keys (the F1/F2/F3 keys above still work too) ──
    -- Shift+F keys arrive as <F13>-<F24> in some terminals, so both are mapped.
    { '<F9>', function() require('dap').toggle_breakpoint() end, desc = 'Debug: Toggle Breakpoint (VS Code F9)' },
    { '<F10>', function() require('dap').step_over() end, desc = 'Debug: Step Over (VS Code F10)' },
    { '<F11>', function() require('dap').step_into() end, desc = 'Debug: Step Into (VS Code F11)' },
    { '<S-F11>', function() require('dap').step_out() end, desc = 'Debug: Step Out (VS Code Shift+F11)' },
    { '<F23>', function() require('dap').step_out() end, desc = 'Debug: Step Out (Shift+F11)' },
    { '<S-F5>', function() require('dap').terminate() end, desc = 'Debug: Stop (VS Code Shift+F5)' },
    { '<F17>', function() require('dap').terminate() end, desc = 'Debug: Stop (Shift+F5)' },
    { '<C-S-F5>', function() require('dap').restart() end, desc = 'Debug: Restart (VS Code Ctrl+Shift+F5)' },
    { '<leader>dx', function() require('dap').terminate() end, desc = 'Debug: Stop' },
    { '<leader>dC', function() require('dap').run_to_cursor() end, desc = 'Debug: Run to Cursor' },
    { '<leader>dB', function() require('dap').clear_breakpoints() end, desc = 'Debug: Clear all Breakpoints' },
    { '<leader>de', function() require('dapui').eval(nil, { enter = true }) end, desc = 'Debug: Evaluate value under cursor', mode = { 'n', 'v' } },
    -- Toggle to see last session result. Without this, you can't see session output in case of unhandled exception.
    {
      '<F7>',
      function()
        require('dapui').toggle()
      end,
      desc = 'Debug: Toggle panel (variables, watches, stack)',
    },
    {
      '<leader>dc',
      function()
        vim.cmd 'FlutterLogToggle'
      end,
      desc = 'Debug: [C]onsole (Flutter logs)',
    },
    {
      '<leader>dr',
      function()
        require('dapui').float_element 'repl'
      end,
      desc = 'Debug: Floating [R]EPL',
    },
  },
  config = function()
    local dap = require 'dap'
    local dapui = require 'dapui'

    require('mason-nvim-dap').setup {
      -- Makes a best effort to setup the various debuggers with
      -- reasonable debug configurations
      automatic_installation = true,

      -- You can provide additional configuration to the handlers,
      -- see mason-nvim-dap README for more information
      handlers = {},

      -- You'll need to check that you have the required things installed
      -- online, please don't ask me how to install them :)
      ensure_installed = {
        -- Update this to ensure that you have the debuggers for the langs you want
        'delve',
        'codelldb',
      },
    }

    -- Dap UI setup
    -- For more information, see |:help nvim-dap-ui|
    dapui.setup {
      -- Right-hand panel (variables, watches, call stack, breakpoints).
      -- App output is in the Debug Console at the bottom (Space f d), so this
      -- panel never covers it. <F7> toggles the panel.
      layouts = {
        {
          elements = {
            { id = 'scopes', size = 0.40 },
            { id = 'watches', size = 0.20 },
            { id = 'stacks', size = 0.25 },
            { id = 'breakpoints', size = 0.15 },
          },
          size = 45,
          position = 'right',
        },
      },
      -- Set icons to characters that are more likely to work in every terminal.
      --    Feel free to remove or use ones that you like more! :)
      --    Don't feel like these are good choices.
      icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
      controls = {
        enabled = false,
        icons = {
          pause = '⏸',
          play = '▶',
          step_into = '⏎',
          step_over = '⏭',
          step_out = '⏮',
          step_back = 'b',
          run_last = '▶▶',
          terminate = '⏹',
          disconnect = '⏏',
        },
      },
    }

    -- VS Code-style breakpoint icons: red dot, yellow arrow + highlighted line where it stopped
    vim.api.nvim_set_hl(0, 'DapBreak', { fg = '#e51400' })
    vim.api.nvim_set_hl(0, 'DapStop', { fg = '#ffcc00' })
    vim.api.nvim_set_hl(0, 'DapStoppedLine', { bg = '#3b3a1e' })
    local breakpoint_icons = { Breakpoint = '●', BreakpointCondition = '◆', BreakpointRejected = '○', LogPoint = '◉', Stopped = '▶' }
    for type, icon in pairs(breakpoint_icons) do
      local tp = 'Dap' .. type
      local hl = (type == 'Stopped') and 'DapStop' or 'DapBreak'
      vim.fn.sign_define(tp, { text = icon, texthl = hl, numhl = hl, linehl = (type == 'Stopped') and 'DapStoppedLine' or '' })
    end

    -- Variable values inline while paused
    require('nvim-dap-virtual-text').setup { commented = true }

    -- When the app PAUSES ON AN ERROR (uncaught exception): nvim-dap jumps to my
    -- file and line; here the debug panel opens and says what went wrong.
    dap.listeners.after.event_stopped['prat_exception'] = function(_, body)
      if body and body.reason == 'exception' then
        dapui.open()
        local text = body.text or body.description or 'Uncaught exception'
        vim.notify('Paused on error: ' .. text .. '\nF5 continue · F10 step · F7 hide panel', vim.log.levels.ERROR, { title = 'Debugger' })
      end
    end

    -- Do NOT auto-open the DAP UI on every run — that was eating half the
    -- screen with empty DAP windows. Press <F7> to toggle it on demand.
    -- dap.listeners.after.event_initialized['dapui_config'] = dapui.open
    -- dap.listeners.before.event_terminated['dapui_config'] = dapui.close
    -- dap.listeners.before.event_exited['dapui_config'] = dapui.close

    -- -- Install golang specific config
    -- require('dap-go').setup {
    --   delve = {
    --     -- On Windows delve must be run attached or it crashes.
    --     -- See https://github.com/leoluz/nvim-dap-go/blob/main/README.md#configuring
    --     detached = vim.fn.has 'win32' == 0,
    --   },
    -- }
    -- Rust debugging configuration
    dap.configurations.rust = dap.configurations.rust or {
      {
        name = 'Launch Rust binary',
        type = 'codelldb',
        request = 'launch',
        program = function()
          return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/target/debug/', 'file')
        end,
        cwd = '${workspaceFolder}',
        stopOnEntry = false,
      },
    }
  end,
}
