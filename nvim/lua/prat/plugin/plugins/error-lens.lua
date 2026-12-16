-- Error Lens for Neovim: the error/warning message shown right on the line,
-- coloured by severity, wrapping long messages instead of cutting them off.
-- (virtual_text stays false in options.lua; this plugin replaces it.)
--
-- The broken WORD itself (e.g. a missing `MenuCubit`) gets a plain red
-- underline + white bold text. A curly underline (the default) doesn't show
-- in VS Code's terminal, so the word looked unmarked.
--
-- Jump between problems (VS Code F8):
--   F8 / Shift+F8   next / previous problem, with its message in a popup
--   ]e / [e         next / previous ERROR only (skips warnings)
--   ]d / [d         next / previous diagnostic (Neovim default)
--   <leader>xx      list of all problems in the project (Trouble)
local function set_diagnostic_word_colors()
  -- Errors: white bold word, red underline
  vim.api.nvim_set_hl(0, 'DiagnosticUnderlineError', { underline = true, sp = '#f14c4c', fg = '#ffffff', bold = true })
  -- Warnings / info / hints: keep the word's colour, coloured underline only
  vim.api.nvim_set_hl(0, 'DiagnosticUnderlineWarn', { underline = true, sp = '#cca700' })
  vim.api.nvim_set_hl(0, 'DiagnosticUnderlineInfo', { underline = true, sp = '#3794ff' })
  vim.api.nvim_set_hl(0, 'DiagnosticUnderlineHint', { underline = true, sp = '#9a9a9a' })
end

-- After jumping, show the message in a popup (`float = true` is deprecated
-- since 0.12; `on_jump` is the replacement)
local function show_popup(diagnostic, bufnr)
  if diagnostic then
    vim.diagnostic.open_float { bufnr = bufnr, scope = 'cursor', focus = false }
  end
end

local function jump(count, severity)
  vim.diagnostic.jump { count = count, severity = severity, on_jump = show_popup }
end

return {
  'rachartier/tiny-inline-diagnostic.nvim',
  event = 'LspAttach',
  priority = 1000,
  init = function()
    set_diagnostic_word_colors()
    -- Re-apply after any colorscheme change (themes reset these groups)
    vim.api.nvim_create_autocmd('ColorScheme', {
      group = vim.api.nvim_create_augroup('prat-diagnostic-colors', { clear = true }),
      callback = set_diagnostic_word_colors,
    })

    local map = vim.keymap.set
    map('n', '<F8>', function() jump(1) end, { desc = 'Next problem (VS Code F8)' })
    map('n', '<S-F8>', function() jump(-1) end, { desc = 'Previous problem (VS Code Shift+F8)' })
    map('n', '<F20>', function() jump(-1) end, { desc = 'Previous problem (Shift+F8)' })
    map('n', ']e', function() jump(1, vim.diagnostic.severity.ERROR) end, { desc = 'Next error' })
    map('n', '[e', function() jump(-1, vim.diagnostic.severity.ERROR) end, { desc = 'Previous error' })
  end,
  config = function()
    require('tiny-inline-diagnostic').setup {
      preset = 'modern',
      options = {
        show_source = { enabled = true, if_many = true },
        -- Long Dart errors wrap onto the next lines instead of being cut off
        overflow = { mode = 'wrap' },
        -- Show every diagnostic on the line, not just the one under the cursor
        multilines = { enabled = true, always_show = true },
        show_all_diags_on_cursorline = true,
      },
    }
    -- Toggle it off/on if it ever gets in the way
    vim.keymap.set('n', '<leader>te', function()
      require('tiny-inline-diagnostic').toggle()
    end, { desc = '[T]oggle inline [E]rrors (Error Lens)' })
  end,
}
