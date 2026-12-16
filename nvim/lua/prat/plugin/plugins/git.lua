-- Git, VS Code style. <leader>g is taken by Gemini, so git lives under <leader>G.
--   <leader>lg  lazygit (stage, commit, branches, push; already existed)
--   <leader>Gl  git graph (all branches, like VS Code's Git Graph extension)
--   <leader>Gd  diff of all my changes, side by side (like VS Code's Source Control)
--   <leader>Gh  history of the current file
--   <leader>GH  history of the whole project
--   <leader>Gc  close the diff view
-- Line-level actions (stage/reset/blame a hunk) stay on <leader>h* (gitsigns.lua).
return {
  'sindrets/diffview.nvim',
  cmd = { 'DiffviewOpen', 'DiffviewClose', 'DiffviewFileHistory' },
  keys = {
    { '<leader>Gl', function() Snacks.lazygit.log() end, desc = 'Git graph / log (all branches)' },
    { '<leader>Gd', '<cmd>DiffviewOpen<cr>', desc = 'Git: diff of my changes' },
    { '<leader>Gh', '<cmd>DiffviewFileHistory %<cr>', desc = 'Git: history of this file' },
    { '<leader>GH', '<cmd>DiffviewFileHistory<cr>', desc = 'Git: history of the project' },
    { '<leader>Gc', '<cmd>DiffviewClose<cr>', desc = 'Git: close diff view' },
  },
  opts = {
    enhanced_diff_hl = true,
    view = { merge_tool = { layout = 'diff3_mixed' } }, -- 3-way view for merge conflicts
  },
}
