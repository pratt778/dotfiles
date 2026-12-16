return {
  -- The plugin moved from akinsho/ to the nvim-flutter org (same plugin, current home)
  'nvim-flutter/flutter-tools.nvim',
  name = 'flutter-tools.nvim',
  lazy = false,
  dependencies = {
    'nvim-lua/plenary.nvim',
    'stevearc/dressing.nvim',
    'mfussenegger/nvim-dap',
  },
  config = function()
    require('prat.configs.flutter_compat').setup()

    local capabilities = vim.lsp.protocol.make_client_capabilities()
    local ok_cmp, cmp_lsp = pcall(require, 'cmp_nvim_lsp')
    if ok_cmp then
      capabilities = vim.tbl_deep_extend('force', capabilities, cmp_lsp.default_capabilities())
    end

    -- Noisy Android system lines hidden from the Flutter log, so my own
    -- prints and errors stand out (idea from ArinFaraj/nvim-config)
    local noisy_log_lines = {
      'D/TrafficStats',
      'D/ViewRootImplExtImpl',
      'D/VRI',
      'W/VRI',
      'EGL_emulation',
      'W/WindowOnBackDispatcher',
      'I/TransportRuntime',
      'W/ViewRootImpl',
      'D/InputMethodManager',
      'V/AutofillManager',
      'I/SurfaceControl',
      'Attempt to remove non-JNI',
      'D/ProfileInstaller',
      'I/ImeTracker',
      'D/InsetsController',
    }

    require('flutter-tools').setup {
      ui = { border = 'rounded' },
      decorations = {
        -- Device + app version, shown in the statusline (see mini.lua)
        statusline = { device = true, app_version = true },
      },
      -- Lines that show the widget tree next to the code (like VS Code's guides)
      widget_guides = { enabled = true },
      -- "// Column" labels after closing brackets of long widgets
      closing_tags = { enabled = true, prefix = '// ', highlight = 'Comment' },
      lsp = {
        capabilities = capabilities,
        settings = {
          showTodos = true,
          completeFunctionCalls = true,
          renameFilesWithClasses = 'prompt', -- rename the file when I rename its class
          updateImportsOnRename = true, -- fix imports when a file is moved/renamed
          enableSnippets = true,
        },
      },
      debugger = {
        enabled = true,
        -- VS Code behaviour: pause on UNCAUGHT exceptions (a runtime error in
        -- my code), not on every exception Flutter catches internally.
        exception_breakpoints = { 'Unhandled' },
        -- Only step through / stop in MY code, never in the Flutter SDK or
        -- pub packages. So when it pauses, it shows my file and line.
        -- Run list = every Dart "launch" entry in .vscode/launch.json (your
        -- flavors: dev / staging / prod …) + the default "lib/main.dart".
        -- Re-read on every run, so edits to launch.json apply right away.
        -- With more than one entry, a picker asks which one to run.
        register_configurations = function(paths)
          local configs = {}
          local root = vim.fn.getcwd()
          local launch_json = root .. '/.vscode/launch.json'
          if vim.fn.filereadable(launch_json) == 1 then
            local ok, list = pcall(require('dap.ext.vscode').getconfigs, launch_json)
            if not ok then
              vim.notify('Could not read .vscode/launch.json:\n' .. tostring(list), vim.log.levels.ERROR, { title = 'Flutter' })
              list = {}
            end
            local function from_root(p)
              if type(p) ~= 'string' or p == '' or p:sub(1, 1) == '/' or p:find('${', 1, true) then
                return p
              end
              return '${workspaceFolder}/' .. p
            end
            for _, c in ipairs(list) do
              if c.type == 'dart' and c.request == 'launch' then
                c = vim.deepcopy(c)
                c.program = from_root(c.program)
                c.cwd = from_root(c.cwd) or '${workspaceFolder}'
                c.args = c.args or {}
                -- VS Code-only fields turned into real `flutter run` flags
                c.toolArgs = c.toolArgs or {}
                if c.flutterMode == 'profile' or c.flutterMode == 'release' then
                  table.insert(c.toolArgs, '--' .. c.flutterMode)
                end
                if c.deviceId and c.deviceId ~= '' then
                  vim.list_extend(c.toolArgs, { '-d', c.deviceId })
                end
                c.flutterMode, c.deviceId = nil, nil
                c.preLaunchTask, c.postDebugTask = nil, nil -- VS Code tasks don't exist here
                if c.debugSdkLibraries == nil then
                  c.debugSdkLibraries = false
                end
                if c.debugExternalPackageLibraries == nil then
                  c.debugExternalPackageLibraries = false
                end
                c.dartSdkPath, c.flutterSdkPath = paths.dart_sdk, paths.flutter_sdk
                c._from_launch_json = true
                table.insert(configs, c)
              end
            end
          end
          -- Default entry only when launch.json has none (flavor projects
          -- have no lib/main.dart, so it would fail there)
          local has_launch = #configs > 0
          vim.list_extend(configs, {
            not has_launch and {
              type = 'dart',
              request = 'launch',
              name = 'Flutter: launch (my code only)',
              dartSdkPath = paths.dart_sdk,
              flutterSdkPath = paths.flutter_sdk,
              program = '${workspaceFolder}/lib/main.dart',
              cwd = '${workspaceFolder}',
              debugSdkLibraries = false,
              debugExternalPackageLibraries = false,
            },
            {
              type = 'dart',
              request = 'attach',
              name = 'Flutter: attach to running app',
              dartSdkPath = paths.dart_sdk,
              flutterSdkPath = paths.flutter_sdk,
              cwd = '${workspaceFolder}',
              debugSdkLibraries = false,
              debugExternalPackageLibraries = false,
            },
          })
          configs = vim.tbl_filter(function(c)
            return c ~= false
          end, configs)
          require('dap').configurations.dart = configs
        end,
      },
      dev_log = {
        enabled = true,
        filter = function(line)
          for _, noisy in ipairs(noisy_log_lines) do
            if line:find(noisy, 1, true) then
              return false
            end
          end
          return true
        end,
        notify_errors = false, -- if there is an error whilst running then notify the user
        open_cmd = 'botright split', -- full-width at the bottom (height is restored)
        -- Don't steal the cursor from your code when the console first opens
        -- (like VS Code). Jump into it with Space f d or the mouse.
        focus_on_open = false,
      },
    }
    -- Helper for terminal commands
    local function run_flutter_cmd(cmd, title)
      return function()
        require('snacks').terminal.toggle(cmd, { title = title })
      end
    end

    -- ── Flutter app state (exact) ─────────────────────────────────────────
    -- Every run goes through Flutter's debug adapter (debugger.enabled), and
    -- the state comes ONLY from the events it sends, never from guessing log
    -- text or from which menu item was clicked:
    --   building    launch started (Gradle / Xcode / compiling)  progressStart 'launch'
    --   running     Flutter reports the app is up               flutter.appStarted
    --   paused      stopped at breakpoint / error / step / pause stopped → continued
    --   reloading   hot reload in progress                       progressStart 'hotReload'
    --   restarting  hot restart in progress                      progressStart 'hotRestart'
    --   failed      session ended before the app ever started   terminated (not started)
    --   stopped     no app                                       terminated / session gone
    -- <leader>fs shows the full details (step, device, mode, time).
    local flutter_state = { status = 'stopped', since = os.time(), last_event = '—' }
    _G._flutter_state = flutter_state -- exposed for debugging / <leader>fs

    local LABEL = {
      building = '⏳ building…',
      running = '🟢 running',
      paused = '⏸ paused',
      reloading = '⚡ reloading…',
      restarting = '🔄 restarting…',
      failed = '❌ failed',
      stopped = '',
    }

    local function notify(msg, level)
      vim.notify(msg, level or vim.log.levels.INFO, { title = 'Flutter' })
    end

    local function set_flutter_state(status, event)
      if event then
        flutter_state.last_event = event
      end
      if flutter_state.status == status then
        return
      end
      flutter_state.status = status
      flutter_state.since = os.time()
      vim.cmd 'redrawstatus'
    end

    _G.FlutterAppStatus = function()
      local s = flutter_state.status
      local label = LABEL[s] or ''
      if s == 'paused' and flutter_state.pause_reason then
        label = label .. ' (' .. flutter_state.pause_reason .. ')'
      end
      -- Show which launch.json entry (flavor) is running
      if label ~= '' and flutter_state.config_name and s ~= 'failed' then
        label = label .. ' · ' .. flutter_state.config_name:sub(1, 24)
      end
      return label
    end

    -- Menu items just run the command; the state follows the real events.
    local function flutter_cmd_with_status(cmd)
      return function()
        vim.cmd(cmd)
      end
    end

    -- F5 / Alt+p: continue if a session is paused, otherwise start the app
    -- through flutter-tools (dev log + launch.json picker + this state).
    _G.PratFlutterDebug = function()
      local dap = require 'dap'
      if dap.session() then
        return dap.continue()
      end
      if vim.fn.filereadable(vim.fn.getcwd() .. '/pubspec.yaml') == 1 then
        return vim.cmd 'FlutterRun'
      end
      dap.continue()
    end

    local ok_dap, dap = pcall(require, 'dap')
    if ok_dap then
      local K = 'prat_flutter_state'
      local L = dap.listeners
      local function is_dart(session)
        return session and session.config and session.config.type == 'dart'
      end
      local function back_from_pause()
        flutter_state.pause_reason = nil
        set_flutter_state(flutter_state.started and 'running' or 'building', 'resumed')
      end
      local function ended(event)
        if flutter_state.status == 'stopped' or flutter_state.status == 'failed' then
          return
        end
        if flutter_state.started then
          set_flutter_state('stopped', event)
          notify '🛑 App stopped'
        else
          set_flutter_state('failed', event)
          local code = flutter_state.exit_code and (' (exit code ' .. flutter_state.exit_code .. ')') or ''
          notify('❌ The app never started' .. code .. '.\nBuild or launch error: read the Flutter log.', vim.log.levels.ERROR)
        end
      end

      -- A run is about to start (FlutterRun, F5, launch.json entry)
      L.on_config[K] = function(config)
        if config.type == 'dart' and config.request == 'launch' then
          flutter_state.started = false
          flutter_state.exit_code = nil
          flutter_state.pause_reason = nil
          flutter_state.detail = 'starting flutter…'
          flutter_state.device, flutter_state.mode = nil, nil
          flutter_state.config_name = config._from_launch_json and config.name or nil
          flutter_state.t0 = vim.uv.hrtime()
          set_flutter_state('building', 'run: ' .. (config.name or 'flutter'))
          notify('⏳ Building ' .. (config.name or 'app') .. '…')
        elseif config.type == 'dart' and config.request == 'attach' then
          flutter_state.started = false
          flutter_state.config_name = nil
          flutter_state.t0 = vim.uv.hrtime()
          set_flutter_state('building', 'attach')
        end
        return config
      end

      -- Progress: the exact build step, hot reload and hot restart
      L.after['event_progressStart'][K] = function(session, body)
        if not is_dart(session) or not body then
          return
        end
        local id = tostring(body.progressId or '')
        if id:find('hotRestart', 1, true) then
          flutter_state.op = { name = 'Hot restart', t0 = vim.uv.hrtime() }
          set_flutter_state('restarting', 'hot restart')
        elseif id:find('hotReload', 1, true) then
          flutter_state.op = { name = 'Hot reload', t0 = vim.uv.hrtime() }
          set_flutter_state('reloading', 'hot reload')
        elseif body.message then
          flutter_state.detail = body.message
        end
      end
      L.after['event_progressUpdate'][K] = function(session, body)
        if is_dart(session) and body and body.message and flutter_state.status == 'building' then
          flutter_state.detail = body.message -- e.g. "Running Gradle task 'assembleDebug'..."
        end
      end
      L.after['event_progressEnd'][K] = function(session, body)
        if not is_dart(session) or not flutter_state.op then
          return
        end
        local op = flutter_state.op
        flutter_state.op = nil
        local ms = math.floor((vim.uv.hrtime() - op.t0) / 1e6)
        -- A reload that hit a breakpoint stays paused
        if flutter_state.status ~= 'paused' then
          set_flutter_state('running', op.name:lower() .. ' done')
        else
          flutter_state.last_event = op.name:lower() .. ' done (still paused)'
        end
        local failed = body and body.message and body.message:lower():find('fail')
        if failed then
          notify('⚠ ' .. op.name .. ' failed: ' .. body.message, vim.log.levels.WARN)
        else
          notify(('%s done in %.1f s'):format(op.name == 'Hot reload' and '⚡ Hot reload' or '🔄 Hot restart', ms / 1000))
        end
      end
      -- A reload/restart request that errors (e.g. compile error)
      for _, req in ipairs { 'hotReload', 'hotRestart' } do
        L.after[req][K] = function(session, err)
          if is_dart(session) and err then
            flutter_state.op = nil
            set_flutter_state(flutter_state.started and 'running' or 'building', req .. ' error')
            notify('⚠ ' .. req .. ' failed: ' .. tostring(err.message or err), vim.log.levels.WARN)
          end
        end
      end

      -- Device + mode Flutter picked
      L.after['event_flutter.appStart'][K] = function(session, body)
        if is_dart(session) and body then
          flutter_state.device = body.deviceId
          flutter_state.mode = body.mode
          flutter_state.detail = 'installing and starting on ' .. tostring(body.deviceId)
        end
      end
      -- The app is really up
      L.after['event_flutter.appStarted'][K] = function(session)
        if not is_dart(session) then
          return
        end
        flutter_state.started = true
        flutter_state.detail = nil
        if flutter_state.status ~= 'paused' then
          set_flutter_state('running', 'app started')
        end
        local secs = flutter_state.t0 and (vim.uv.hrtime() - flutter_state.t0) / 1e9 or 0
        notify(('🟢 App running (started in %.0f s)'):format(secs))
      end

      -- Paused / resumed
      L.after['event_stopped'][K] = function(session, body)
        if not is_dart(session) or not body or body.reason == 'entry' then
          return
        end
        flutter_state.pause_reason = body.reason -- breakpoint | exception | step | pause
        set_flutter_state('paused', 'paused: ' .. tostring(body.reason))
      end
      L.after['event_continued'][K] = function(session)
        if is_dart(session) and flutter_state.status == 'paused' then
          back_from_pause()
        end
      end
      for _, req in ipairs { 'continue', 'next', 'stepIn', 'stepOut' } do
        L.after[req][K] = function(session, err)
          if is_dart(session) and not err and flutter_state.status == 'paused' then
            back_from_pause()
          end
        end
      end

      -- Ended: stopped normally, or failed before the app ever started
      L.after['event_exited'][K] = function(session, body)
        if is_dart(session) and body then
          flutter_state.exit_code = body.exitCode
        end
      end
      L.after['event_terminated'][K] = function(session)
        if is_dart(session) then
          ended 'session ended'
        end
      end
      -- Safety net: the debug adapter died without a "terminated" event
      L.on_session[K] = function(old, new)
        if is_dart(old) and new == nil then
          vim.schedule(function()
            if not dap.session() then
              ended 'debug adapter closed'
            end
          end)
        end
      end
    end
    -- ── end app state ─────────────────────────────────────────────────────

    local uv = vim.uv or vim.loop

    -- ── Flutter Log Jump-to-File & Error Highlighting ──────────────────────
    local function open_flutter_log_file()
      local line = vim.api.nvim_get_current_line()
      local file_path, line_nr, col_nr

      -- 1. package:<app_name>/<path>.dart:<line>:<col>
      local pkg_path, l1, c1 = line:match('package:[%w_%-]+/([^:%s%)]+%.dart):(%d+):?(%d*)')
      if pkg_path then
        file_path = 'lib/' .. pkg_path
        line_nr = tonumber(l1)
        col_nr = tonumber(c1)
      end

      -- 2. lib/...dart:line:col or relative path
      if not file_path then
        local p2, l2, c2 = line:match('([%w_%-./\\]+%.dart):(%d+):?(%d*)')
        if p2 then
          file_path = p2
          line_nr = tonumber(l2)
          col_nr = tonumber(c2)
        end
      end

      -- 3. (file.dart:line)
      if not file_path then
        local p3, l3 = line:match('%(([%w_%-./\\]+%.dart):(%d+)%)')
        if p3 then
          file_path = p3
          line_nr = tonumber(l3)
        end
      end

      if not file_path then
        local ok = pcall(vim.cmd, 'normal! gF')
        if not ok then
          vim.notify('No file reference found on this line', vim.log.levels.WARN)
        end
        return
      end

      -- Resolve real file path on disk
      local full_path = file_path
      if vim.fn.filereadable(full_path) ~= 1 then
        full_path = vim.fn.getcwd() .. '/' .. file_path
      end
      if vim.fn.filereadable(full_path) ~= 1 then
        local basename = vim.fs.basename(file_path)
        local found = vim.fn.glob(vim.fn.getcwd() .. '/**/' .. basename, true, true)
        if #found > 0 then
          full_path = found[1]
        end
      end

      if vim.fn.filereadable(full_path) ~= 1 then
        vim.notify('Could not find file: ' .. file_path, vim.log.levels.WARN)
        return
      end

      -- Find a window that is not the log window to open the file in
      local log_win = vim.api.nvim_get_current_win()
      local target_win = nil
      for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if w ~= log_win then
          local b = vim.api.nvim_win_get_buf(w)
          local name = vim.api.nvim_buf_get_name(b)
          if not name:find('__FLUTTER_DEV_LOG__') and vim.bo[b].filetype ~= 'neo-tree' then
            target_win = w
            break
          end
        end
      end

      if target_win and vim.api.nvim_win_is_valid(target_win) then
        vim.api.nvim_set_current_win(target_win)
      else
        vim.cmd 'wincmd k'
      end

      vim.cmd.edit(vim.fn.fnameescape(full_path))
      if line_nr then
        pcall(vim.api.nvim_win_set_cursor, 0, { line_nr, math.max(0, (col_nr or 1) - 1) })
        vim.cmd 'normal! zz'
      end
      vim.notify('Jumped to ' .. vim.fs.basename(full_path) .. ':' .. (line_nr or 1), vim.log.levels.INFO)
    end

    local function setup_flutter_log_buffer(buf)
      if not buf or not vim.api.nvim_buf_is_valid(buf) or vim.b[buf]._flutter_log_setup then
        return
      end
      vim.b[buf]._flutter_log_setup = true

      -- Keymaps: Enter, gd, or double-click to jump to the file and line number
      vim.keymap.set('n', '<CR>', open_flutter_log_file, { buffer = buf, silent = true, desc = 'Jump to file and line' })
      vim.keymap.set('n', 'gd', open_flutter_log_file, { buffer = buf, silent = true, desc = 'Jump to file and line' })
      vim.keymap.set('n', '<2-LeftMouse>', open_flutter_log_file, { buffer = buf, silent = true, desc = 'Jump to file and line' })
      vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = buf, silent = true, desc = 'Close log window' })

      -- Red & colored syntax highlighting for Flutter errors
      vim.api.nvim_buf_call(buf, function()
        pcall(vim.cmd, [[
          syntax match FlutterErrorLine /^.*EXCEPTION.*$/
          syntax match FlutterErrorLine /^.*Error:.*$/
          syntax match FlutterErrorLine /^.*Exception:.*$/
          syntax match FlutterErrorLine /^.*assertion was thrown.*$/
          syntax match FlutterErrorBanner /^═.*$/
          syntax match FlutterStackTrace /#\d\+.*$/
          syntax match FlutterPackageLink /package:[a-zA-Z0-9_/]\+\.dart:\d\+\(:\d\+\)\?/

          highlight default link FlutterErrorLine DiagnosticError
          highlight default link FlutterErrorBanner DiagnosticError
          highlight default link FlutterStackTrace DiagnosticWarn
          highlight default link FlutterPackageLink Underlined
        ]])
      end)
    end

    -- ── Debug Console (the Flutter log window) ────────────────────────────
    -- All app output (print, debugPrint, logs, errors) lands here. Inside it:
    --   /  ?  n  N   search (normal Vim search)     s   live fuzzy search
    --   f            filter: list only matching lines (Enter jumps there)
    --   ]e  [e       next / previous error           G   jump to newest
    --   Enter / gd   open the file:line under cursor c   clear
    --   +  -  =      taller / shorter / reset        m   maximise / restore
    --   q            close (Space f d opens it again)
    -- Height is remembered between sessions. Drag the edge with the mouse too.
    local LOG_HEIGHT_FILE = vim.fn.stdpath 'state' .. '/flutter_log_height.txt'
    local DEFAULT_LOG_HEIGHT = 15
    local function saved_log_height()
      local ok, lines = pcall(vim.fn.readfile, LOG_HEIGHT_FILE)
      local h = ok and tonumber(lines[1]) or nil
      return (h and h >= 5) and h or DEFAULT_LOG_HEIGHT
    end
    -- `:resize` works on 0.12 and 0.13 (nvim_win_set_height is deprecated in 0.13)
    local function set_win_height(win, h)
      vim.api.nvim_win_call(win, function()
        vim.cmd('resize ' .. h)
      end)
    end
    local function is_log_buf(buf)
      return vim.api.nvim_buf_get_name(buf):find('__FLUTTER_DEV_LOG__', 1, true) ~= nil
    end

    _G.PratLogWinbar = function()
      local state = _G.FlutterAppStatus and _G.FlutterAppStatus() or ''
      if state == '' then
        state = '🛑 stopped'
      end
      return '%#Title# DEBUG CONSOLE %* ' .. state .. '%=%#Comment#/ search · s fuzzy · f filter · ]e error · c clear · +/- size · m max · q close %*'
    end

    -- Whole-line match, so ]e moves to the next error LINE (the start of each
    -- error block), never to a second match inside the same line.
    local ERROR_PATTERN = [[\v^(.*(EXCEPTION CAUGHT|Exception:|Error:)|\s*E/)]]

    local function filter_log(buf)
      vim.ui.input({ prompt = 'Show only lines containing: ' }, function(text)
        if not text or text == '' then
          return
        end
        local items, needle = {}, text:lower()
        for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
          if line:lower():find(needle, 1, true) then
            table.insert(items, { bufnr = buf, lnum = i, text = line })
          end
        end
        if #items == 0 then
          return vim.notify('No log lines contain "' .. text .. '"', vim.log.levels.WARN)
        end
        vim.fn.setloclist(0, {}, ' ', { title = 'Log lines with "' .. text .. '"', items = items })
        vim.cmd 'lopen'
      end)
    end

    local function setup_debug_console(buf)
      setup_flutter_log_buffer(buf) -- Enter/gd jump, q close, error colours
      if vim.b[buf]._prat_console then
        return
      end
      vim.b[buf]._prat_console = true
      local function map(lhs, fn, desc)
        vim.keymap.set('n', lhs, fn, { buffer = buf, silent = true, nowait = true, desc = 'Console: ' .. desc })
      end
      local function resize(cmd)
        return function()
          vim.cmd(cmd)
          pcall(vim.fn.writefile, { tostring(vim.api.nvim_win_get_height(0)) }, LOG_HEIGHT_FILE)
        end
      end
      map('+', resize 'resize +5', 'taller')
      map('-', resize 'resize -5', 'shorter')
      map('=', resize('resize ' .. DEFAULT_LOG_HEIGHT), 'reset height')
      map('m', function()
        local w = vim.api.nvim_get_current_win()
        if vim.w[w].prat_max_from then
          set_win_height(w, vim.w[w].prat_max_from)
          vim.w[w].prat_max_from = nil
        else
          vim.w[w].prat_max_from = vim.api.nvim_win_get_height(w)
          set_win_height(w, math.floor(vim.o.lines * 0.8))
        end
      end, 'maximise / restore')
      map('s', function()
        require('telescope.builtin').current_buffer_fuzzy_find { previewer = false, prompt_title = 'Search the console' }
      end, 'live fuzzy search')
      map('f', function()
        filter_log(buf)
      end, 'filter lines')
      map(']e', function()
        if vim.fn.search(ERROR_PATTERN, 'W') == 0 then
          vim.notify('No more errors below', vim.log.levels.INFO)
        end
      end, 'next error')
      map('[e', function()
        if vim.fn.search(ERROR_PATTERN, 'bW') == 0 then
          vim.notify('No more errors above', vim.log.levels.INFO)
        end
      end, 'previous error')
      map('c', '<cmd>FlutterLogClear<CR>', 'clear')
    end

    local function style_console_window(buf)
      local win = vim.fn.bufwinid(buf)
      if win == -1 or vim.api.nvim_win_get_config(win).relative ~= '' then
        return
      end
      local wo = vim.wo[win]
      wo.number, wo.relativenumber, wo.signcolumn = false, false, 'no'
      wo.wrap, wo.linebreak, wo.cursorline = true, true, true
      wo.winfixheight = true
      wo.winbar = '%{%v:lua.PratLogWinbar()%}'
      if not vim.w[win].prat_sized then
        vim.w[win].prat_sized = true
        set_win_height(win, saved_log_height())
      end
    end

    vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWinEnter' }, {
      group = vim.api.nvim_create_augroup('prat-debug-console', { clear = true }),
      pattern = '*__FLUTTER_DEV_LOG__*',
      callback = function(ev)
        setup_debug_console(ev.buf)
        vim.schedule(function()
          style_console_window(ev.buf)
        end)
      end,
    })
    -- Remember the height when you drag the edge with the mouse
    vim.api.nvim_create_autocmd('WinResized', {
      group = 'prat-debug-console',
      callback = function()
        for _, win in ipairs(vim.v.event.windows or {}) do
          if vim.api.nvim_win_is_valid(win) and is_log_buf(vim.api.nvim_win_get_buf(win)) and not vim.w[win].prat_max_from then
            pcall(vim.fn.writefile, { tostring(vim.api.nvim_win_get_height(win)) }, LOG_HEIGHT_FILE)
          end
        end
      end,
    })
    -- ── end Debug Console ─────────────────────────────────────────────────


    -- ── Flutter BLoC Widget Wrapping ──────────────────────────────────────
    local function find_matching_paren(lines, start_line, start_col)
      local depth = 0
      local in_sq = false
      local in_dq = false
      local in_comm = false

      for l = start_line, #lines do
        local line = lines[l]
        local c_start = (l == start_line) and start_col or 1
        local i = c_start
        while i <= #line do
          local ch = line:sub(i, i)
          local nch = line:sub(i + 1, i + 1)

          if in_comm then
            if ch == '*' and nch == '/' then
              in_comm = false
              i = i + 1
            end
          elseif in_sq then
            if ch == '\\' then
              i = i + 1
            elseif ch == "'" then
              in_sq = false
            end
          elseif in_dq then
            if ch == '\\' then
              i = i + 1
            elseif ch == '"' then
              in_dq = false
            end
          else
            if ch == '/' and nch == '/' then
              break
            elseif ch == '/' and nch == '*' then
              in_comm = true
              i = i + 1
            elseif ch == "'" then
              in_sq = true
            elseif ch == '"' then
              in_dq = true
            elseif ch == '(' then
              depth = depth + 1
            elseif ch == ')' then
              depth = depth - 1
              if depth == 0 then
                return l, i
              end
            end
          end
          i = i + 1
        end
      end
      return nil, nil
    end

    local function find_widgets_on_line(line)
      local widgets = {}
      local idx = 1
      while idx <= #line do
        local s, e, name = line:find('([A-Z][%w_]*)', idx)
        if not s then
          break
        end

        local pos = e + 1
        if line:sub(pos, pos) == '<' then
          local depth = 1
          local p = pos + 1
          while p <= #line and depth > 0 do
            local c = line:sub(p, p)
            if c == '<' then
              depth = depth + 1
            elseif c == '>' then
              depth = depth - 1
            end
            p = p + 1
          end
          if depth == 0 then
            pos = p
          end
        end

        if line:sub(pos, pos) == '.' then
          local ns, ne, subname = line:find('^%.([%a_][%w_]*)', pos)
          if ns then
            pos = pos + #subname + 1
          end
        end

        local after_ws = line:sub(pos):match('^%s*') or ''
        pos = pos + #after_ws

        if line:sub(pos, pos) == '(' then
          local widget_start = s
          local pre = line:sub(1, s - 1)
          local const_match = pre:match('(const%s+)$')
          if const_match then
            widget_start = s - #const_match
          end
          table.insert(widgets, {
            name = name,
            start_col = widget_start,
            name_col = s,
            open_paren_col = pos,
          })
        end
        idx = e + 1
      end
      return widgets
    end

    local function parse_constructor_args(inner)
      local args = {}
      local pdepth, bdepth, cdepth = 0, 0, 0
      local in_sq, in_dq, in_comm = false, false, false
      local cur_start = 1
      local i = 1
      while i <= #inner do
        local ch = inner:sub(i, i)
        local nch = inner:sub(i + 1, i + 1)
        if in_comm then
          if ch == '*' and nch == '/' then
            in_comm = false
            i = i + 1
          end
        elseif in_sq then
          if ch == '\\' then
            i = i + 1
          elseif ch == "'" then
            in_sq = false
          end
        elseif in_dq then
          if ch == '\\' then
            i = i + 1
          elseif ch == '"' then
            in_dq = false
          end
        else
          if ch == '/' and nch == '/' then
            local next_nl = inner:find('\n', i)
            if next_nl then
              i = next_nl
            else
              break
            end
          elseif ch == '/' and nch == '*' then
            in_comm = true
            i = i + 1
          elseif ch == "'" then
            in_sq = true
          elseif ch == '"' then
            in_dq = true
          elseif ch == '(' then
            pdepth = pdepth + 1
          elseif ch == ')' then
            pdepth = pdepth - 1
          elseif ch == '[' then
            bdepth = bdepth + 1
          elseif ch == ']' then
            bdepth = bdepth - 1
          elseif ch == '{' then
            cdepth = cdepth + 1
          elseif ch == '}' then
            cdepth = cdepth - 1
          elseif ch == ',' and pdepth == 0 and bdepth == 0 and cdepth == 0 then
            local arg = inner:sub(cur_start, i - 1)
            if vim.trim(arg) ~= '' then
              table.insert(args, vim.trim(arg))
            end
            cur_start = i + 1
          end
        end
        i = i + 1
      end
      local last_arg = inner:sub(cur_start)
      if vim.trim(last_arg) ~= '' then
        table.insert(args, vim.trim(last_arg))
      end
      return args
    end

    local function get_head(str, name)
      local s, e, base = str:find('^(' .. name .. '[%w_.]*)')
      if not s then
        return nil, nil
      end
      local pos = e + 1
      if str:sub(pos, pos) == '<' then
        local depth = 1
        local p = pos + 1
        while p <= #str and depth > 0 do
          local c = str:sub(p, p)
          if c == '<' then
            depth = depth + 1
          elseif c == '>' then
            depth = depth - 1
          end
          p = p + 1
        end
        if depth == 0 then
          pos = p
        end
      end
      local after = str:sub(pos):match('^%s*') or ''
      pos = pos + #after
      if str:sub(pos, pos) == '(' then
        return str:sub(1, pos - 1):gsub('%s*$', ''), pos
      end
      return nil, nil
    end

    local function convert_to_multi(w, single_name, multi_name, list_prop, item_template)
      local trimmed = vim.trim(w)
      local head_name, open_pos = get_head(trimmed, single_name)
      if not head_name then
        return nil
      end

      local close_pos = #trimmed
      while close_pos > open_pos and trimmed:sub(close_pos, close_pos) ~= ')' do
        close_pos = close_pos - 1
      end

      local inner = trimmed:sub(open_pos + 1, close_pos - 1)
      local args = parse_constructor_args(inner)

      local non_child_args = {}
      local child_expr = nil

      for _, arg in ipairs(args) do
        local c_match = arg:match('^child%s*:%s*(.*)$')
        if c_match then
          child_expr = c_match
        else
          table.insert(non_child_args, arg)
        end
      end

      if not child_expr then
        return nil
      end

      local first_item_args = table.concat(non_child_args, ',\n    ')
      if #first_item_args > 0 then
        first_item_args = '    ' .. first_item_args .. ','
      end

      return string.format(
        '%s(\n  %s: [\n    %s(\n%s\n    ),\n    %s,\n  ],\n  child: %s,\n)',
        multi_name,
        list_prop,
        head_name,
        first_item_args,
        item_template,
        child_expr
      )
    end

    local function get_widget_range_at(lines, cur_line, cur_col)
      -- 1. Check current line
      local ws = find_widgets_on_line(lines[cur_line] or '')
      if #ws > 0 then
        local target = nil
        for _, w in ipairs(ws) do
          local el, ec = find_matching_paren(lines, cur_line, w.open_paren_col)
          if el then
            w.end_line = el
            w.end_col = ec
            if cur_line == el then
              if cur_col >= w.start_col and cur_col <= ec then
                target = w
                break
              end
            else
              if cur_col >= w.start_col then
                target = w
                break
              end
            end
          end
        end
        if not target and ws[1].end_line then
          target = ws[1]
        end
        if target then
          return cur_line, target.start_col, target.end_line, target.end_col
        end
      end

      -- 2. Search upward for enclosing widget
      for l = cur_line - 1, math.max(1, cur_line - 50), -1 do
        local uws = find_widgets_on_line(lines[l] or '')
        for i = #uws, 1, -1 do
          local w = uws[i]
          local el, ec = find_matching_paren(lines, l, w.open_paren_col)
          if el and (el > cur_line or (el == cur_line and ec >= cur_col)) then
            return l, w.start_col, el, ec
          end
        end
      end

      return nil
    end

    local function adjust_range_and_text(buf, srow, scol, erow, ecol)
      local lines = vim.api.nvim_buf_get_text(buf, srow, scol, erow, ecol, {})
      local text = table.concat(lines, '\n')

      -- Strip leading label (e.g. "child: ", "builder: ")
      local ws_and_label = text:match('^(%s*[%a_][%w_]*%s*:%s*)')
      if ws_and_label then
        local num_newlines = 0
        local last_nl_pos = 0
        for nl in ws_and_label:gmatch('\n()') do
          num_newlines = num_newlines + 1
          last_nl_pos = nl - 1
        end
        if num_newlines > 0 then
          srow = srow + num_newlines
          scol = #ws_and_label - last_nl_pos
        else
          scol = scol + #ws_and_label
        end
        text = text:sub(#ws_and_label + 1)
      else
        local ws = text:match('^(%s+)')
        if ws then
          scol = scol + #ws
          text = text:sub(#ws + 1)
        end
      end

      -- Strip trailing commas/semicolons/whitespace
      local trailing = text:match('([,;%s]+)$')
      if trailing then
        ecol = ecol - #trailing
        text = text:sub(1, #text - #trailing)
      end

      return srow, scol, erow, ecol, text
    end

    local bloc_templates = {
      {
        name = 'BlocProvider',
        desc = 'Wrap with BlocProvider (single Bloc instance)',
        wrap = function(w)
          return string.format('BlocProvider(\n  create: (context) => SubjectBloc(),\n  child: %s,\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'MultiBlocProvider',
        desc = 'Wrap with MultiBlocProvider (or convert BlocProvider -> MultiBlocProvider)',
        wrap = function(w)
          local converted = convert_to_multi(
            w,
            'BlocProvider',
            'MultiBlocProvider',
            'providers',
            'BlocProvider(\n      create: (context) => SubjectBloc(),\n    )'
          )
          if converted then
            return converted
          end
          return string.format('MultiBlocProvider(\n  providers: [\n    BlocProvider(\n      create: (context) => SubjectBloc(),\n    ),\n  ],\n  child: %s,\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'BlocBuilder',
        desc = 'Wrap with BlocBuilder (rebuilds UI on state change)',
        wrap = function(w)
          return string.format('BlocBuilder<SubjectBloc, SubjectState>(\n  builder: (context, state) {\n    return %s;\n  },\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'BlocConsumer',
        desc = 'Wrap with BlocConsumer (builder + listener combined)',
        wrap = function(w)
          return string.format('BlocConsumer<SubjectBloc, SubjectState>(\n  listener: (context, state) {\n    // TODO: implement listener\n  },\n  builder: (context, state) {\n    return %s;\n  },\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'BlocListener',
        desc = 'Wrap with BlocListener (listens for side-effects: SnackBar, nav)',
        wrap = function(w)
          return string.format('BlocListener<SubjectBloc, SubjectState>(\n  listener: (context, state) {\n    // TODO: implement listener\n  },\n  child: %s,\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'MultiBlocListener',
        desc = 'Wrap with MultiBlocListener (or convert BlocListener -> MultiBlocListener)',
        wrap = function(w)
          local converted = convert_to_multi(
            w,
            'BlocListener',
            'MultiBlocListener',
            'listeners',
            'BlocListener<SubjectBloc, SubjectState>(\n      listener: (context, state) {\n        // TODO: implement listener\n      },\n    )'
          )
          if converted then
            return converted
          end
          return string.format('MultiBlocListener(\n  listeners: [\n    BlocListener<SubjectBloc, SubjectState>(\n      listener: (context, state) {\n        // TODO: implement listener\n      },\n    ),\n  ],\n  child: %s,\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'BlocSelector',
        desc = 'Wrap with BlocSelector (rebuilds only when selected state changes)',
        wrap = function(w)
          return string.format('BlocSelector<SubjectBloc, SubjectState, SelectedState>(\n  selector: (state) {\n    return state.property;\n  },\n  builder: (context, state) {\n    return %s;\n  },\n)', w)
        end,
        word = 'SubjectBloc',
      },
      {
        name = 'RepositoryProvider',
        desc = 'Wrap with RepositoryProvider (dependency injection)',
        wrap = function(w)
          return string.format('RepositoryProvider(\n  create: (context) => SubjectRepository(),\n  child: %s,\n)', w)
        end,
        word = 'SubjectRepository',
      },
      {
        name = 'MultiRepositoryProvider',
        desc = 'Wrap with MultiRepositoryProvider (or convert RepositoryProvider -> MultiRepositoryProvider)',
        wrap = function(w)
          local converted = convert_to_multi(
            w,
            'RepositoryProvider',
            'MultiRepositoryProvider',
            'providers',
            'RepositoryProvider(\n      create: (context) => SubjectRepository(),\n    )'
          )
          if converted then
            return converted
          end
          return string.format('MultiRepositoryProvider(\n  providers: [\n    RepositoryProvider(\n      create: (context) => SubjectRepository(),\n    ),\n  ],\n  child: %s,\n)', w)
        end,
        word = 'SubjectRepository',
      },
    }

    local function wrap_with_bloc(template_idx, ctx)
      local srow, scol, erow, ecol, widget_text

      if ctx and ctx.mode then
        -- Visual mode was used
        local s_r = ctx.srow
        local s_c = ctx.scol
        local e_r = ctx.erow
        local e_c = ctx.ecol
        if ctx.mode == 'V' then
          s_c = 0
          local last_line = vim.api.nvim_buf_get_lines(0, e_r, e_r + 1, false)[1] or ''
          e_c = #last_line
        end
        srow, scol, erow, ecol, widget_text = adjust_range_and_text(0, s_r, s_c, e_r, e_c)
      else
        local cur = (ctx and ctx.cur_line) and { ctx.cur_line, ctx.cur_col } or vim.api.nvim_win_get_cursor(0)
        local cur_line = cur[1]
        local cur_col = cur[2]
        if not (ctx and ctx.cur_col) then
          cur_col = cur_col + 1
        end

        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        local sl, sc, el, ec = get_widget_range_at(lines, cur_line, cur_col)
        if sl then
          srow = sl - 1
          scol = sc - 1
          erow = el - 1
          ecol = ec
          local raw_lines = vim.api.nvim_buf_get_text(0, srow, scol, erow, ecol, {})
          widget_text = table.concat(raw_lines, '\n')
        else
          vim.notify('No Flutter widget found under cursor to wrap', vim.log.levels.WARN)
          return
        end
      end

      if not widget_text or vim.trim(widget_text) == '' then
        vim.notify('No widget found under cursor to wrap', vim.log.levels.WARN)
        return
      end

      local item = bloc_templates[template_idx]
      local wrapped = item.wrap(widget_text)
      local wrapped_lines = vim.split(wrapped, '\n')

      vim.api.nvim_buf_set_text(0, srow, scol, erow, ecol, wrapped_lines)
      local end_line = srow + #wrapped_lines
      vim.cmd(string.format('silent! normal! %dG=%dG', srow + 1, end_line))
      vim.fn.search(item.word, 'c', srow + 1)
      vim.notify('Wrapped with ' .. item.name .. '! Rename ' .. item.word .. ' (ciw).', vim.log.levels.INFO)
    end

    local function bloc_wrap_picker(ctx)
      local items = {}
      for i, t in ipairs(bloc_templates) do
        table.insert(items, string.format('%d. %s — %s', i, t.name, t.desc))
      end
      vim.ui.select(items, { prompt = 'Select BLoC Wrap Action:' }, function(choice, idx)
        if choice and idx then
          wrap_with_bloc(idx, ctx)
        end
      end)
    end

    -- Unified Flutter Telescope Picker
    local custom_flutter_picker = function()
      local pickers = require 'telescope.pickers'
      local finders = require 'telescope.finders'
      local conf = require('telescope.config').values
      local actions = require 'telescope.actions'
      local action_state = require 'telescope.actions.state'
      local themes = require 'telescope.themes'

      local commands = {
        { '▶  Run App', flutter_cmd_with_status('FlutterRun', 'building', 'flutter run') },
        { '⚙  Run with Config (launch.json)', function() require('dap').continue() end },
        { '🔄 Hot Restart', flutter_cmd_with_status('FlutterRestart', 'building', 'hot restart') },
        { '⚡ Hot Reload', flutter_cmd_with_status('FlutterReload', 'building', 'hot reload') },
        { '🧱 Wrap with BLoC...', bloc_wrap_picker },
        { '📥 Pub Get', 'FlutterPubGet' },
        { '⬆  Pub Upgrade', 'FlutterPubUpgrade' },
        { '🧹 Clean Project', run_flutter_cmd('flutter clean', 'Flutter Clean') },
        { '✨ Clean & Pub Get', run_flutter_cmd('flutter clean && flutter pub get', 'Clean & Pub Get') },
        { '🏗  Build Runner', run_flutter_cmd('dart run build_runner build --delete-conflicting-outputs', 'Build Runner') },
        { '🛠  Dart Fix Apply', run_flutter_cmd('dart fix --apply', 'Dart Fix') },
        { '🔍 Analyze Code', run_flutter_cmd('flutter analyze', 'Flutter Analyze') },
        { '🧪 Run All Tests', run_flutter_cmd('flutter test', 'Flutter Test') },
        { '🧪 Test Summary Panel', function() require('neotest').summary.toggle() end },
        { '📊 Test Coverage', run_flutter_cmd('flutter test --coverage', 'Flutter Test Coverage') },
        { '🌍 Generate l10n', run_flutter_cmd('flutter gen-l10n', 'Flutter gen-l10n') },
        { '👀 Build Runner (watch)', run_flutter_cmd('dart run build_runner watch --delete-conflicting-outputs', 'Build Runner Watch') },
        { '📱 Select Device', 'FlutterDevices' },
        { '🎮 Emulators', 'FlutterEmulators' },
        { '📋 Toggle Logs', 'FlutterLogToggle' },
        { '🌐 DevTools (Browser)', 'FlutterDevTools' },
        { '🌲 Widget Tree / Outline', 'FlutterOutlineToggle' },
        { '🎨 Toggle Visual Debug', 'FlutterVisualDebug' },
        { '🛑 Quit App', flutter_cmd_with_status('FlutterQuit', 'stopped', 'flutter quit') },
      }

      pickers
        .new(themes.get_dropdown {}, {
          prompt_title = 'Flutter Tools',
          finder = finders.new_table {
            results = commands,
            entry_maker = function(entry)
              return {
                value = entry,
                display = entry[1],
                ordinal = entry[1],
              }
            end,
          },
          sorter = conf.generic_sorter {},
          attach_mappings = function(prompt_bufnr, map)
            actions.select_default:replace(function()
              actions.close(prompt_bufnr)
              local selection = action_state.get_selected_entry()
              local cmd = selection.value[2]
              if type(cmd) == 'string' then
                vim.cmd(cmd)
              else
                cmd()
              end
            end)
            return true
          end,
        })
        :find()
    end


    vim.keymap.set('n', '<leader>fl', custom_flutter_picker, { desc = 'flutter tools' })
    vim.keymap.set('n', '<leader>fd', '<cmd>FlutterLogToggle<CR>', { desc = 'Flutter: Debug Console (logs) open/close' })
    vim.keymap.set('n', '<leader>fo', '<cmd>FlutterOutlineToggle<CR>', { desc = 'Flutter: Widget tree outline' })
    vim.keymap.set('n', '<leader>fw', '<cmd>FlutterDevTools<CR>', { desc = 'Flutter: DevTools & Inspector' })
    vim.keymap.set('n', '<leader>fv', '<cmd>FlutterVisualDebug<CR>', { desc = 'Flutter: Visual debug guidelines' })
    vim.keymap.set('v', '<leader>cb', function()
      vim.cmd('normal! \27')
      local spos = vim.fn.getpos("'<")
      local epos = vim.fn.getpos("'>")
      local ctx = {
        srow = spos[2] - 1,
        scol = spos[3] - 1,
        erow = epos[2] - 1,
        ecol = epos[3],
        mode = vim.fn.visualmode(),
      }
      bloc_wrap_picker(ctx)
    end, { desc = 'Flutter: Wrap with BLoC' })

    vim.keymap.set('n', '<leader>cb', function()
      local cur = vim.api.nvim_win_get_cursor(0)
      bloc_wrap_picker({ cur_line = cur[1], cur_col = cur[2] + 1 })
    end, { desc = 'Flutter: Wrap with BLoC' })

    -- Save + Hot Reload: <Alt+o> (writes the file, then reloads the running app)
    local function save_and_hot_reload()
      if vim.bo.modified and vim.api.nvim_buf_get_name(0) ~= '' then
        vim.cmd 'silent write'
      end
      if vim.bo.filetype == 'dart' then
        vim.cmd 'FlutterReload'
      else
        vim.notify('Hot reload only works in a .dart file with the app running', vim.log.levels.WARN)
      end
    end
    vim.keymap.set({ 'n', 'i' }, '<A-o>', function()
      save_and_hot_reload()
    end, { desc = 'Flutter: Save + Hot Reload' })

    -- Hot Restart: <Alt+e> (recompiles and restarts the app)
    vim.keymap.set({ 'n', 'i' }, '<A-e>', function()
      vim.cmd 'FlutterRestart'
    end, { desc = 'Flutter: Hot Restart' })

    -- Run with debugger (Alt+p): starts/continues the debug session
    vim.keymap.set({ 'n', 'i' }, '<A-p>', function()
      _G.PratFlutterDebug()
    end, { desc = 'Flutter: Run with Debugger (picks launch.json entry)' })

    -- Detailed status: is the app building, running, or stopped?
    vim.keymap.set('n', '<leader>fs', function()
      local st = flutter_state
      local secs = os.time() - st.since
      local dur = secs >= 60 and ('%dm%ds'):format(math.floor(secs / 60), secs % 60) or (secs .. 's')
      local lines = {
        ('App: %s'):format((LABEL[st.status] ~= '' and LABEL[st.status] or '🛑 stopped')),
        ('In this state for: %s'):format(dur),
        ('Last event: %s'):format(st.last_event),
      }
      if st.config_name then
        table.insert(lines, 'launch.json entry: ' .. st.config_name)
      end
      if st.device then
        table.insert(lines, ('Device: %s · mode: %s'):format(st.device, st.mode or '?'))
      end
      if st.status == 'building' and st.detail then
        table.insert(lines, 'Step: ' .. st.detail)
      end
      if st.pause_reason then
        table.insert(lines, 'Paused because: ' .. st.pause_reason .. '  (F5 continue)')
      end
      if st.exit_code then
        table.insert(lines, 'Exit code: ' .. tostring(st.exit_code))
      end
      vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO, { title = 'Flutter Status' })
    end, { desc = 'Flutter: show app status' })
  end,
}
