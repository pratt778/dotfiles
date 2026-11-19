return {
  -- Main LSP Configuration
  'neovim/nvim-lspconfig',
  event = { 'BufReadPre', 'BufNewFile' },
  dependencies = {
    -- Automatically install LSPs and related tools to stdpath for Neovim
    -- Mason must be loaded before its dependents so we need to set it up here.
    -- NOTE: `opts = {}` is the same as calling `require('mason').setup({})`
    {
      'williamboman/mason.nvim',
      cmd = 'Mason',
      keys = { { '<leader>cm', '<cmd>Mason<cr>', desc = 'Mason' } },
      build = ':MasonUpdate',
      opts = {},
    },
    {
      'williamboman/mason-lspconfig.nvim',
      event = { 'BufReadPre', 'BufNewFile' },
    },
    {
      'WhoIsSethDaniel/mason-tool-installer.nvim',
      event = { 'BufReadPre', 'BufNewFile' },
    },

    -- Useful status updates for LSP.
    -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
    {
      'j-hui/fidget.nvim',
      event = 'LspAttach',
      opts = {},
    },

    -- Allows extra capabilities provided by nvim-cmp
    {
      'hrsh7th/cmp-nvim-lsp',
      lazy = true,
    },
  },
  config = function()
    -- LSP (Language Server Protocol) provides features like:
    -- - Go to definition
    -- - Find references
    -- - Autocompletion
    -- - Symbol Search
    -- See `:help lsp-vs-treesitter` for more information

    --  This function gets run when an LSP attaches to a particular buffer.
    --    That is to say, every time a new file is opened that is associated with
    --    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
    --    function will be executed to configure the current buffer
    vim.api.nvim_create_autocmd('LspAttach', {
      group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
      callback = function(event)
        -- NOTE: Remember that Lua is a real programming language, and as such it is possible
        -- to define small helper and utility functions so you don't have to repeat yourself.
        --
        -- In this case, we create a function that lets us more easily define mappings specific
        -- for LSP related items. It sets the mode, buffer and description for us each time.
        local map = function(keys, func, desc, mode)
          mode = mode or 'n'
          vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
        end

        -- Jump to the definition of the word under your cursor.
        --  This is where a variable was first declared, or where a function is defined, etc.
        --  To jump back, press <C-t>.
        map('gd', function()
          require('telescope.builtin').lsp_definitions()
        end, '[G]oto [D]efinition')

        -- Find references for the word under your cursor.
        map('gr', function()
          require('telescope.builtin').lsp_references()
        end, '[G]oto [R]eferences')

        -- Jump to the implementation of the word under your cursor.
        --  Useful when your language has ways of declaring types without an actual implementation.
        local function goto_implementation()
          local ok, telescope = pcall(require, 'telescope.builtin')
          if ok and telescope.lsp_implementations then
            telescope.lsp_implementations { reuse_win = true }
          else
            vim.lsp.buf.implementation()
          end
        end
        map('gi', goto_implementation, '[G]oto [I]mplementation')
        map('gI', goto_implementation, '[G]oto [I]mplementation')

        -- Jump to the type of the word under your cursor.
        --  Useful when you're not sure what type a variable is and you want to see
        --  the definition of its *type*, not where it was *defined*.
        map('<leader>D', function()
          require('telescope.builtin').lsp_type_definitions()
        end, 'Type [D]efinition')

        -- Fuzzy find all the symbols in your current document.
        --  Symbols are things like variables, functions, types, etc.
        map('<leader>ds', function()
          require('telescope.builtin').lsp_document_symbols()
        end, '[D]ocument [S]ymbols')

        -- Fuzzy find all the symbols in your current workspace.
        --  Similar to document symbols, except searches over your entire project.
        map('<leader>ws', function()
          require('telescope.builtin').lsp_dynamic_workspace_symbols()
        end, '[W]orkspace [S]ymbols')

        -- Rename the variable under your cursor.
        --  Most Language Servers support renaming across files, etc.
        map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
        -- VSCode-style rename (F2)
        map('<F2>', vim.lsp.buf.rename, 'Rename (VSCode F2)')

        -- VSCode-style navigation
        map('<F12>', function()
          require('telescope.builtin').lsp_definitions()
        end, 'Go to Definition (VSCode F12)')
        map('<S-F12>', function()
          require('telescope.builtin').lsp_references()
        end, 'Find References (VSCode Shift+F12)')
        map('<C-F12>', goto_implementation, 'Go to Implementation (VSCode Ctrl+F12)')

        -- VSCode-style Quick Fix (Ctrl+.)
        map('<C-.>', vim.lsp.buf.code_action, 'Quick Fix (VSCode Ctrl+.)', { 'n', 'x' })

        -- Execute a code action, usually your cursor needs to be on top of an error
        -- or a suggestion from your LSP for this to activate.
        map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

        -- WARN: This is not Goto Definition, this is Goto Declaration.
        --  For example, in C this would take you to the header.
        map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

        -- Hover documentation (VSCode-style hover on symbol) with toggle + auto-dismiss
        local hover_win_id = nil

        local function close_hover()
          if hover_win_id and vim.api.nvim_win_is_valid(hover_win_id) then
            vim.api.nvim_win_close(hover_win_id, true)
          end
          hover_win_id = nil
        end

        local function find_hover_win()
          for _, win in ipairs(vim.api.nvim_list_wins()) do
            local config = vim.api.nvim_win_get_config(win)
            if config.relative ~= '' then
              return win
            end
          end
          return nil
        end

        map('K', function()
          -- Toggle: close if already open
          if hover_win_id and vim.api.nvim_win_is_valid(hover_win_id) then
            close_hover()
            return
          end
          -- Close any existing hover window
          local existing = find_hover_win()
          if existing then
            close_hover()
            return
          end
          -- Open hover with error handling (first-time LSP may not be ready)
          local ok, err = pcall(vim.lsp.buf.hover)
          if not ok then
            vim.notify('LSP hover not ready yet. Press K again.', vim.log.levels.WARN)
            return
          end
          -- Track the newly opened hover window
          vim.defer_fn(function()
            local win = find_hover_win()
            if win then hover_win_id = win end
          end, 30)
        end, 'Hover Documentation (toggle)')

        -- Auto-dismiss hover when you move the cursor (press j / k / h / l in Normal mode)
        vim.api.nvim_create_autocmd('CursorMoved', {
          group = vim.api.nvim_create_augroup('prat-hover-dismiss', { clear = true }),
          callback = function()
            close_hover()
          end,
        })

        -- The following two autocommands are used to highlight references of the
        -- word under your cursor when your cursor rests there for a little while.
        --    See `:help CursorHold` for information about when this is executed
        --
        -- When you move your cursor, the highlights will be cleared (the second autocommand).
        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight) then
          local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
          vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
            buffer = event.buf,
            group = highlight_augroup,
            callback = vim.lsp.buf.document_highlight,
          })

          vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
            buffer = event.buf,
            group = highlight_augroup,
            callback = vim.lsp.buf.clear_references,
          })

          vim.api.nvim_create_autocmd('LspDetach', {
            group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
            callback = function(event2)
              vim.lsp.buf.clear_references()
              vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
            end,
          })
        end

        -- The following code creates a keymap to toggle inlay hints in your
        -- code, if the language server you are using supports them (great for Rust/Dart)
        if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
          map('<leader>th', function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }, { bufnr = event.buf })
          end, '[T]oggle Inlay [H]ints')
        end
      end,
    })

    -- Change diagnostic symbols in the sign column (gutter)
    -- if vim.g.have_nerd_font then
    --   local signs = { ERROR = '', WARN = '', INFO = '', HINT = '' }
    --   local diagnostic_signs = {}
    --   for type, icon in pairs(signs) do
    --     diagnostic_signs[vim.diagnostic.severity[type]] = icon
    --   end
    --   vim.diagnostic.config { signs = { text = diagnostic_signs } }
    -- end

    -- LSP servers and clients are able to communicate to each other what features they support.
    --  By default, Neovim doesn't support everything that is in the LSP specification.
    --  When you add nvim-cmp, luasnip, etc. Neovim now has *more* capabilities.
    --  So, we create new capabilities with nvim cmp, and then broadcast that to the servers.
    local capabilities = vim.lsp.protocol.make_client_capabilities()
    capabilities = vim.tbl_deep_extend('force', capabilities, require('cmp_nvim_lsp').default_capabilities())

    -- Enable the following language servers
    --  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
    --
    --  Add any additional override configuration in the following tables. Available keys are:
    --  - cmd (table): Override the default command used to start the server
    --  - filetypes (table): Override the default list of associated filetypes for the server
    --  - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
    --  - settings (table): Override the default settings passed when initializing the server.
    --        For example, to see the options for `lua_ls`, you could go to: https://luals.github.io/wiki/settings/
    local servers = {
      -- clangd = {},
      -- gopls = {},
      pyright = {
        settings = {
          python = {
            analysis = {
              autoSearchPaths = true,
              useLibraryCodeForTypes = true,
              diagnosticMode = 'workspace',
            },
          },
        },
      },
      rust_analyzer = {
        settings = {
          ['rust-analyzer'] = {
            checkOnSave = {
              command = 'clippy',
            },
            cargo = {
              allFeatures = true,
            },
            procMacro = {
              enable = true,
            },
          },
        },
      },
      -- ... etc. See `:help lspconfig-all` for a list of all the pre-configured LSPs
      --
      -- Some languages (like typescript) have entire language plugins that can be useful:
      --    https://github.com/pmizio/typescript-tools.nvim
      --
      -- But for many setups, the LSP (`ts_ls`) will work just fine
      -- ts_ls = {},
      --
      lua_ls = {
        -- cmd = { ... },
        -- filetypes = { ... },
        -- capabilities = {},
        settings = {
          Lua = {
            completion = {
              callSnippet = 'Replace',
            },
            -- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
            -- diagnostics = { disable = { 'missing-fields' } },
          },
        },
      },
    }

    -- Ensure the servers and tools above are installed
    --
    -- To check the current status of installed tools and/or manually install
    -- other tools, you can run
    --    :Mason
    --
    -- You can press `g?` for help in this menu.
    --
    -- `mason` had to be setup earlier: to configure its options see the
    -- `dependencies` table for `nvim-lspconfig` above.
    --
    -- You can add other tools here that you want Mason to install
    -- for you, so that they are available from within Neovim.
    local ensure_installed = vim.tbl_keys(servers or {})
    vim.list_extend(ensure_installed, {
      'stylua', -- Used to format Lua code
      'eslint_d',
      'prettierd',
      'isort',
      'black',
    })

    -- Defer mason setup to avoid blocking startup
    vim.defer_fn(function()
      require('mason-tool-installer').setup { ensure_installed = ensure_installed }
    end, 100)

    require('mason-lspconfig').setup {
      automatic_installation = true,
      ensure_installed = {
        'lua_ls',
        'ts_ls',
        'rust_analyzer',
      },

      handlers = {
        function(server_name)
          local server = servers[server_name] or {}
          -- This handles overriding only values explicitly passed
          -- by the server configuration above. Useful when disabling
          -- certain features of an LSP (for example, turning off formatting for ts_ls)
          server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
          require('lspconfig')[server_name].setup(server)
        end,
      },
    }
  end,
}
