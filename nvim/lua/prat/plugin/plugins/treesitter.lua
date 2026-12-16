-- Treesitter: understands code structure for colours, indentation, folds.
--
-- Uses the `main` branch (the maintained one, built for Neovim 0.12+).
-- The old `master` branch is frozen and breaks on Neovim 0.13
-- (e.g. Telescope preview error: "attempt to call method 'range'").
--
-- Needs the `tree-sitter` CLI to build parsers:
--   macOS: brew install tree-sitter-cli
--   Linux: npm install -g tree-sitter-cli   (or your distro's package)
return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  lazy = false, -- the main branch does not support lazy-loading
  build = ':TSUpdate',
  config = function()
    local ts = require 'nvim-treesitter'

    -- Parsers installed up front (others install automatically when needed)
    ts.install { 'bash', 'c', 'diff', 'html', 'lua', 'luadoc', 'markdown', 'markdown_inline', 'query', 'vim', 'vimdoc', 'dart', 'rust', 'toml', 'yaml', 'json' }

    -- No indentation from treesitter for these (same as before)
    local no_ts_indent = { ruby = true }

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('prat-treesitter', { clear = true }),
      callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match)
        if not lang then
          return
        end
        -- Highlighting + treesitter indentation when the parser is there
        if pcall(vim.treesitter.start, ev.buf, lang) then
          if not no_ts_indent[ev.match] then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
          return
        end
        -- Like the old `auto_install = true`: install a missing parser once
        if vim.tbl_contains(ts.get_available(), lang) then
          ts.install(lang):await(function()
            if vim.api.nvim_buf_is_valid(ev.buf) then
              pcall(vim.treesitter.start, ev.buf, lang)
            end
          end)
        end
      end,
    })
  end,
}
