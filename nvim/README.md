# Neovim config

My Neovim setup: VS Code-style keys, built mainly for Flutter/Dart, with Rust and Lua support. Based on [kickstart.nvim](README_OLD.md).

- **All keys:** [CHEATSHEET.md](CHEATSHEET.md), or press `Space ?` inside Neovim.
- **Leader key:** `Space`

## Requirements

| Tool | Why |
|---|---|
| Neovim **0.13** | The config is tested on 0.13. Older versions show deprecation errors |
| `git`, `make`, a C compiler | Plugin installs and telescope-fzf-native |
| `tree-sitter` CLI | nvim-treesitter (main branch) builds parsers with it |
| `ripgrep` (`rg`), `fd` | Project search and file finding |
| A Nerd Font | Icons (e.g. FiraCode Nerd Font) |
| Flutter SDK | Flutter/Dart features |
| `lazygit` | Optional: `Space l g` |

macOS: `brew install neovim tree-sitter-cli ripgrep fd lazygit`

## Install

```sh
git clone -b mint_ssd https://github.com/pratt778/dotfiles.git
ln -s "$PWD/dotfiles/nvim" ~/.config/nvim
nvim   # lazy.nvim installs every plugin on the first start
```

Then run `:checkhealth` once and fix anything marked ERROR that you need.

## What is in it

### Editor
- **lazy.nvim:** plugin manager. Versions are pinned in `lazy-lock.json`.
- **tokyonight:** colour scheme.
- **snacks.nvim:** dashboard, notifications, indent guides, smooth scroll, terminal, LazyGit.
- **bufferline:** tabs for open files. **mini.statusline:** status bar (also shows the Flutter app state).
- **neo-tree:** file sidebar. **mini.files:** popup file explorer.
- **telescope:** find files, text, buffers.
- **flash.nvim:** jump anywhere on screen with `s`.
- **which-key:** shows the next possible keys after `Space`.
- **persistence.nvim:** restores open files per project.
- **satellite.nvim:** scrollbar with error, warning and git markers.

### Code
- **nvim-lspconfig + mason:** language servers (Dart comes from flutter-tools, plus Lua, Rust, Python, TypeScript).
- **nvim-cmp + LuaSnip + friendly-snippets:** autocomplete and snippets (own Bloc/Riverpod snippets in `snippets/dart.json`).
- **nvim-treesitter:** syntax highlighting and indentation.
- **conform.nvim:** format on save. **nvim-lint:** linting.
- **tiny-inline-diagnostic:** VS Code Error Lens-style inline errors. **trouble.nvim:** problems panel.
- **mini.ai, mini.surround, nvim-autopairs, todo-comments, nvim-highlight-colors.**

### Flutter and debugging
- **flutter-tools.nvim:** run, hot reload/restart, devices, logs, outline, DevTools.
- **nvim-dap + nvim-dap-ui + nvim-dap-virtual-text:** debugger with VS Code keys (`F5`, `F9`, `F10`, `F11`).
- Custom additions (in `lua/prat/plugin/plugins/flutter-tools.lua`):
  - reads `.vscode/launch.json`, including flavors, `--dart-define`, mode and device;
  - shows the real app state from the debugger (building, running, reloading, paused, failed, stopped);
  - a debug console with search, filter, error jumps and a remembered height.

### Git and tests
- **gitsigns:** changed lines, stage/undo hunks, blame.
- **diffview:** diffs, file history, merge conflicts. LazyGit through snacks.
- **neotest + neotest-dart:** run and debug Flutter tests.

## Layout

```
init.lua                    loads lua/prat (or lua/vs_config inside the VS Code Neovim extension)
lua/prat/configs/           options, keymaps, autocommands
lua/prat/plugin/plugins/    one file per plugin or feature
lua/kickstart/              pieces kept from kickstart.nvim (neo-tree, health)
snippets/                   own snippets
CHEATSHEET.md               every key
```

## Updating

After updating Neovim itself, update the plugins too. Plugins that reach into Neovim's internals can break on a new version:

```
:Lazy update
:checkhealth vim.deprecated
```

Commit the new `lazy-lock.json` once everything works.

## Checks

Run the config-level regression tests with:

```sh
nvim --headless -u NONE -i NONE -l tests/run.lua
```

This checks Lua syntax and the statusline, Telescope, and Flutter compatibility paths without opening the UI.

With the plugins installed, verify the actual `Space Space` picker preview and the `gd`/`gr`/`gi` request encodings with:

```sh
nvim --headless -u init.lua -i NONE -l tests/telescope_integration.lua
```

## Known issues

- Flutter commands (`:FlutterRun` and the `Space f l` menu) exist only after a `.dart` file has been opened.
- On macOS, `Alt` keys need the terminal to send Option as Alt: VS Code `"terminal.integrated.macOptionIsMeta": true`, kitty `macos_option_as_alt yes`.
- flutter-tools still calls the deprecated `vim.uri_from_bufnr` (a warning only, until Neovim 0.15).
- The debugger has been tested end to end with a macOS desktop app, not yet with an Android phone.
