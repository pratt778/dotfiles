-- Scrollbar with problem markers (like VS Code's right-hand ruler):
-- red/yellow marks show where errors and warnings are in the whole file,
-- plus git changes and search matches. Drag the bar with the mouse to scroll.
-- To jump straight to a problem: F8 / Shift+F8 (see error-lens.lua).
return {
  'lewis6991/satellite.nvim',
  event = 'VeryLazy',
  opts = {
    current_only = false,
    winblend = 30,
    excluded_filetypes = { 'neo-tree', 'dashboard', 'snacks_dashboard', 'TelescopePrompt', 'lazy', 'mason' },
    handlers = {
      cursor = { enable = false },
      search = { enable = true },
      diagnostic = { enable = true, signs = { '-', '=', '≡' }, min_severity = vim.diagnostic.severity.WARN },
      gitsigns = { enable = true },
      marks = { enable = false },
    },
  },
}
