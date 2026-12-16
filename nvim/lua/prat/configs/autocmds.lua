-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

-- Disable netrw: directories are handled below (restore session + tree).
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
-- Neovim 0.13+ has its own built-in folder viewer (nvim.dir). With `nvim .` it
-- drew the folder in the MAIN window while neo-tree showed it in the sidebar.
-- Turn it off: the sidebar is the only file tree.
vim.g.loaded_nvim_dir_plugin = true

-- ── Mode Indicator: different cursor colors & shapes per mode ──────────
-- Normal mode: block cursor (green)
-- Insert mode: vertical bar cursor (orange)
vim.api.nvim_set_hl(0, 'Cursor', { fg = '#000000', bg = '#00ff00' })   -- Normal: black text on green
vim.api.nvim_set_hl(0, 'CursorInsert', { fg = '#000000', bg = '#ff9900' }) -- Insert: black text on orange

-- `nvim .` or `nvim` (no file args) = pick up where you left off: restore the
-- last session (your previous file opens) and show the project tree as a sidebar.
vim.api.nvim_create_autocmd('VimEnter', {
  desc = 'nvim or nvim <dir>: restore this project session and show tree',
  group = vim.api.nvim_create_augroup('prat-dir-restore-session', { clear = true }),
  callback = function()
    local is_dir = false
    local dir = vim.api.nvim_buf_get_name(0)
    if dir ~= '' and vim.fn.isdirectory(dir) == 1 then
      is_dir = true
      vim.cmd.cd(vim.fn.fnameescape(dir))
    end

    -- If a specific file was passed (e.g. `nvim main.dart`), do not hijack with session
    if not is_dir and vim.fn.argc() > 0 then
      return
    end

    vim.defer_fn(function()
      -- persistence.nvim auto-loads on VimEnter (load_on_startup = true).
      -- Call it explicitly as a fallback to ensure session is restored.
      local ok = pcall(function()
        require('persistence').load()
      end)

      -- A session saved while the tree was open brings back a DEAD tree window
      -- (named "neo-tree filesystem" but empty). Close it so a real one opens below.
      for _, w in ipairs(vim.api.nvim_list_wins()) do
        local b = vim.api.nvim_win_get_buf(w)
        if vim.api.nvim_buf_get_name(b):find('neo%-tree') and vim.bo[b].filetype ~= 'neo-tree' then
          if #vim.api.nvim_list_wins() > 1 then
            pcall(vim.api.nvim_win_close, w, true)
          end
          pcall(vim.api.nvim_buf_delete, b, { force = true })
        end
      end

      -- Clean up duplicate neo-tree windows (keep one on the left)
      local tree_wins = {}
      for _, w in ipairs(vim.api.nvim_list_wins()) do
        local b = vim.api.nvim_win_get_buf(w)
        if vim.api.nvim_buf_get_name(b):find('neo%-tree') or vim.bo[b].filetype == 'neo-tree' then
          table.insert(tree_wins, w)
        end
      end
      for i, w in ipairs(tree_wins) do
        if i > 1 and vim.api.nvim_win_is_valid(w) then
          pcall(vim.api.nvim_win_close, w, true)
        end
      end
      -- Open neo-tree sidebar on the left if none exists
      local has_tree = false
      for _, w in ipairs(vim.api.nvim_list_wins()) do
        local b = vim.api.nvim_win_get_buf(w)
        if vim.api.nvim_buf_get_name(b):find('neo%-tree') or vim.bo[b].filetype == 'neo-tree' then
          has_tree = true
          break
        end
      end
      if not has_tree then
        pcall(function()
          require('neo-tree.command').execute {
            action = 'show',
            source = 'filesystem',
            position = 'left',
            dir = vim.fn.getcwd(),
          }
        end)
      end
      -- A folder buffer left in the main window (from `nvim .` or an old
      -- session) is replaced by an empty buffer; folders belong in the sidebar.
      for _, w in ipairs(vim.api.nvim_list_wins()) do
        local b = vim.api.nvim_win_get_buf(w)
        local n = vim.api.nvim_buf_get_name(b)
        if vim.bo[b].filetype ~= 'neo-tree' and n ~= '' and vim.fn.isdirectory(n) == 1 then
          vim.api.nvim_win_call(w, function()
            vim.cmd 'enew'
          end)
          pcall(vim.api.nvim_buf_delete, b, { force = true })
        end
      end
      -- Remove any other folder buffers an old session restored (lib/, lib/features/...)
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        local n = vim.api.nvim_buf_get_name(b)
        if vim.bo[b].filetype ~= 'neo-tree' and n ~= '' and vim.fn.isdirectory(n) == 1 and vim.fn.bufwinid(b) == -1 then
          pcall(vim.api.nvim_buf_delete, b, { force = true })
        end
      end

      -- Ensure focus is on a real file window (not neo-tree, not empty)
      vim.defer_fn(function()
        local cur = vim.api.nvim_buf_get_name(0)
        if cur == '' or cur:find('neo%-tree') then
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            local b = vim.api.nvim_win_get_buf(w)
            local n = vim.api.nvim_buf_get_name(b)
            if n ~= '' and vim.bo[b].buftype == '' and not n:find('neo%-tree') then
              vim.api.nvim_set_current_win(w)
              break
            end
          end
        end
      end, 200)

      -- Close stray [No Name] split windows (never touch neo-tree windows)
      vim.defer_fn(function()
        local stray = {}
        for _, w in ipairs(vim.api.nvim_list_wins()) do
          if w ~= vim.api.nvim_get_current_win() then
            local b = vim.api.nvim_win_get_buf(w)
            local name = vim.api.nvim_buf_get_name(b)
            if
              name == ''
              and vim.bo[b].buftype == ''
              and vim.bo[b].filetype ~= 'neo-tree'
              and not name:find('neo%-tree')
            then
              table.insert(stray, w)
            end
          end
        end
        for _, w in ipairs(stray) do
          if vim.api.nvim_win_is_valid(w) and #vim.api.nvim_list_wins() > 1 then
            pcall(vim.api.nvim_win_close, w, true)
          end
        end
      end, 300)
    end, 10)
  end,
})

-- Flash the text you copy (yank) and, on Neovim 0.13+, the text you paste.
--  Try it with `yap` in normal mode. See `:help vim.hl.hl_op()`
--  (0.13 replaced vim.hl.on_yank with vim.hl.hl_op; the fallback keeps 0.12 working)
local flash_group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true })
local flash = vim.hl.hl_op or vim.hl.on_yank
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = flash_group,
  callback = function()
    flash()
  end,
})
if vim.hl.hl_op then
  pcall(vim.api.nvim_create_autocmd, 'TextPutPost', {
    desc = 'Highlight pasted text',
    group = flash_group,
    callback = function()
      vim.hl.hl_op()
    end,
  })
end

-- Close Trouble panel with <Esc> when focused inside it
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'Trouble',
  callback = function()
    vim.keymap.set('n', '<Esc>', '<cmd>close<cr>', { buffer = true, desc = 'Close Trouble' })
  end,
})

-- ── Mode Indicator: cursor shape changes between Insert and Normal ────
-- When you press ;; to exit Insert, cursor becomes a block.
-- When you enter Insert (i, a, o, etc.), cursor becomes a vertical bar.
-- This gives you an instant visual cue of which mode you are in.
vim.api.nvim_create_autocmd('InsertEnter', {
  group = vim.api.nvim_create_augroup('prat-mode-indicator', { clear = true }),
  callback = function()
    vim.opt.guicursor = 'i:ver25-CursorInsert,n-v-c:block-Cursor'
  end,
})

vim.api.nvim_create_autocmd('InsertLeave', {
  group = vim.api.nvim_create_augroup('prat-mode-indicator', { clear = true }),
  callback = function()
    vim.opt.guicursor = 'n-v-c:block-Cursor,i:ver25-CursorInsert'
  end,
})

-- Close Neo-tree cleanly on exit before saving sessions so it is never serialized into session files
vim.api.nvim_create_autocmd('VimLeavePre', {
  desc = 'Save session and close Neo-tree on exit',
  group = vim.api.nvim_create_augroup('prat-neotree-session-clean', { clear = true }),
  callback = function()
    -- Close neo-tree FIRST so it isn't saved into the session file
    pcall(function()
      require('neo-tree.command').execute { action = 'close' }
    end)
    -- Save the current session so all open tabs & cursor positions are preserved
    pcall(function()
      require('persistence').save()
    end)
    -- Save Flutter log window height so it persists across restarts
    pcall(function()
      local flutter_log_state_file = vim.fn.stdpath('state') .. '/flutter_log_height.txt'
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        local name = vim.api.nvim_buf_get_name(buf)
        if name:find('flutter') or name:find('FlutterLog') then
          vim.fn.writefile({tostring(vim.api.nvim_win_get_height(win))}, flutter_log_state_file)
          break
        end
      end
    end)
  end,
})

-- Safely cleanup dead or crashed DAP debug sessions so ExitPre never throws "cannot resume dead coroutine"
vim.api.nvim_create_autocmd('ExitPre', {
  desc = 'Safely cleanup dead DAP sessions on exit',
  group = vim.api.nvim_create_augroup('prat-dap-clean-exit', { clear = true }),
  callback = function()
    local ok, dap = pcall(require, 'dap')
    if ok and dap and dap.sessions then
      for _, s in pairs(dap.sessions()) do
        if s and (s.closed or not s.client or (s.coro and coroutine.status(s.coro) == 'dead')) then
          pcall(function()
            s:close()
          end)
        end
      end
    end
  end,
})

-- Continuous crash / power-cut proof session saving:
-- Automatically updates the session file on disk when saving files, when app loses focus,
-- or periodically every 2 minutes so unexpected power loss never loses your session.
local function trigger_session_save()
  local ok, persistence = pcall(require, 'persistence')
  if not ok or not persistence then
    return
  end
  local real_files = vim.tbl_filter(function(b)
    if not vim.api.nvim_buf_is_valid(b) or not vim.bo[b].buflisted or vim.bo[b].buftype ~= '' then
      return false
    end
    local name = vim.api.nvim_buf_get_name(b)
    return name ~= '' and vim.fn.filereadable(name) == 1 and not name:find('neo%-tree')
  end, vim.api.nvim_list_bufs())

  if #real_files > 0 then
    pcall(persistence.save)
  end
end

vim.api.nvim_create_autocmd({ 'BufWritePost', 'FocusLost' }, {
  desc = 'Continuously auto-save session on file save or app blur',
  group = vim.api.nvim_create_augroup('prat-auto-save-session', { clear = true }),
  callback = function()
    trigger_session_save()
  end,
})

local session_timer = vim.uv.new_timer()
if session_timer then
  session_timer:start(120000, 120000, vim.schedule_wrap(trigger_session_save))
end
