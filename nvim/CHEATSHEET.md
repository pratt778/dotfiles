# Neovim Cheatsheet

Keyboard-first Neovim setup with VS Code-style keys, built for Flutter/Dart (and Rust).

- **Open this inside Neovim:** `Space ?` (`q` closes it, `/` searches, `s` fuzzy-searches, `gO` lists the sections)
- **Leader key** = `Space`. "`Space f l`" means: press Space, then f, then l.
- **Leave insert mode:** `Esc` or type `;;` quickly
- Keys were checked against the live config on Neovim 0.13 (December 2026).

## Contents

1. [Daily essentials](#1-daily-essentials)
2. [Editing and clipboard](#2-editing-and-clipboard)
3. [Moving and scrolling](#3-moving-and-scrolling)
4. [Search and replace](#4-search-and-replace)
5. [Files, tabs and the sidebar](#5-files-tabs-and-the-sidebar)
6. [Code navigation (LSP)](#6-code-navigation-lsp)
7. [Errors and warnings](#7-errors-and-warnings)
8. [Autocomplete](#8-autocomplete)
9. [Flutter: run, reload, logs](#9-flutter-run-reload-logs)
10. [Debugging and breakpoints](#10-debugging-and-breakpoints)
11. [Terminal and tools](#11-terminal-and-tools)
12. [Git](#12-git)
13. [Tests](#13-tests)
14. [Rust](#14-rust)
15. [Mouse](#15-mouse)
16. [Common problems](#16-common-problems)

---

## 1. Daily essentials

| Key | Does |
|---|---|
| `Ctrl+s` | Save |
| `Ctrl+o` | Open a file by name (VS Code `Ctrl+P`) |
| `Ctrl+f` | Find in this file (`n` next, `N` previous) |
| `Space s g` | Search text in the whole project (VS Code `Ctrl+Shift+F`) |
| `gd` / `F12` | Go to definition |
| `gr` / `Shift+F12` | Find every place this is used |
| `Ctrl+t` / `Alt+Left` | Jump back |
| `\` | Show / hide the file sidebar |
| `Shift+L` / `Shift+H` | Next / previous open file |
| `Ctrl+j` | Open / close the terminal |
| `F5` | Run the app / continue debugging |
| `Alt+o` | Save + hot reload |
| `Space ?` | This cheatsheet |

---

## 2. Editing and clipboard

| Key | Mode | Does |
|---|---|---|
| `Ctrl+s` | any | Save |
| `Ctrl+z` | any | Undo |
| `Ctrl+r` / `Ctrl+Shift+z` | any | Redo |
| `Ctrl+a` | any | Select all |
| `Ctrl+c` | normal / visual | Copy the line / selection to the system clipboard |
| `Ctrl+x` | any | Cut the line / selection |
| `Ctrl+v` | any | Paste from the system clipboard |
| `Ctrl+Backspace` | insert | Delete the word before the cursor |
| `gcc` | normal | Comment / uncomment the line |
| `gc` | visual | Comment / uncomment the selected lines |
| `V` | normal | Select the whole line |

Copying an error message: `Ctrl+c` does not copy Neovim's own messages, it closes them. Type `:messages`, then select with the mouse and press `Cmd+C`.

---

## 3. Moving and scrolling

| Key | Does |
|---|---|
| `Shift+Down` / `Shift+Up` | Move 5 lines at a time (hold it) |
| `Ctrl+d` / `Ctrl+u` | Half a page down / up (cursor stays centred) |
| `Ctrl+b` | One page up |
| `}` / `{` | Next / previous blank line (about one block of code) |
| `gg` / `G` | Top / bottom of the file |
| `:150` then `Enter` | Go to line 150 |
| `20j` / `20k` | 20 lines down / up (any number works) |
| `zz` | Put the current line in the middle of the screen |
| `f` + letter | Jump to that letter on the current line (`fd` = next "d") |
| `s` + letters | Flash jump: type a few letters, then the label shown, to jump anywhere on screen |

`Ctrl+f` (search) and `Ctrl+e` (file explorer) are remapped, so they do not scroll here.

Holding `j` feels slow? Raise the key repeat speed in the OS keyboard settings.

---

## 4. Search and replace

### In this file

| Key | Does |
|---|---|
| `Ctrl+f` | Find (`n` next, `N` previous) |
| `Space /` | Fuzzy search the lines of this file |
| `*` | Search the word under the cursor |
| `Ctrl+h` / `Space r p` | Replace, one match at a time (`y` yes, `n` skip, `a` all, `q` stop) |
| `Ctrl+Shift+h` / `Space r a` | Replace all in this file |
| select lines, then `Ctrl+h` | Replace only inside the selection |

### In the whole project

| Key | Does |
|---|---|
| `Ctrl+o` / `Space s f` | Open a file by name |
| `Ctrl+Shift+o` / `Space s .` | Recent files |
| `Space Space` | Open files (buffers) |
| `Space s g` | Search text in all files |
| `Space s w` | Search the word under the cursor in all files |
| `Space p r` | Replace in all files (VS Code `Ctrl+Shift+H`): type the search, then the replacement; asks to save at the end |

---

## 5. Files, tabs and the sidebar

### Switching files

| Key | Does |
|---|---|
| `Shift+L` / `Shift+H` | Next / previous open file (the tabs at the top) |
| `]b` / `[b` | Same |
| `Space Space` | Pick an open file by name |
| `Backspace` / `Space Tab` / `Space a` | Flip between the last two files |
| `Space b d` | Close this file |
| `Space b r` / `Space b l` | Close the files to the right / left |
| `Space b p` | Pin this tab |

`Ctrl+Tab` does not work inside VS Code's terminal or kitty: they keep that key for their own tabs.

### Sidebar (Neo-tree)

| Key | Where | Does |
|---|---|---|
| `\` | anywhere | Show / hide the sidebar (cursor stays in the code) |
| `Space e e` | anywhere | Move the cursor into the sidebar |
| `Ctrl+l` / `Ctrl+w h` | anywhere | Move to the window on the right / left (`Ctrl+h` is Replace here) |
| `Enter` / `l` | sidebar | Open the file / expand the folder |
| `h` | sidebar | Collapse the folder |
| `Backspace` | sidebar | Go up one folder |
| `H` | sidebar | Show / hide dotfiles |
| `/` | sidebar | Filter files by name |
| `a` | sidebar | New file (`models/user.dart` also creates the folder). End with `/` for a folder |
| `r` / `d` | sidebar | Rename / delete (asks first) |
| `+` / `-` / `=` | sidebar | Wider / narrower / default width (or drag the edge) |
| `q` / `Esc` | sidebar | Close it |

| Key | Does |
|---|---|
| `Ctrl+n` | New file: the path is pre-filled with the current folder (`lib/` in Flutter, `src/` in Rust) |
| `Ctrl+e` | Small popup file explorer (mini.files) |

### Saving, quitting and sessions

| Key | Does |
|---|---|
| `Space q q` / `Space q a` | Save everything and quit |
| `Space q !` | Quit without saving |
| `:wa` / `:wqa` / `:qa!` | Save all / save all and quit / quit without saving |
| `Space q s` | Restore this project's session (open files and layout) |
| `Space q l` | Restore the last session |
| `Space q d` | Do not save the session this time |

---

## 6. Code navigation (LSP)

| Key | Does |
|---|---|
| `gd` / `F12` | Go to the definition |
| `gr` / `Shift+F12` | **Where is this used?** Every place it is used |
| `gi` / `gI` / `Ctrl+F12` | Implementations (only for abstract classes and interfaces) |
| `gD` | Go to the declaration |
| `Ctrl+t` / `Alt+Left` | Jump back |
| `Alt+Right` | Jump forward |
| `K` | Docs popup: type, parameters, comments |
| `F2` / `Space r n` | Rename everywhere |
| `Ctrl+.` / `Space c a` | Quick fix / code actions (imports, wrap widget, extract) |
| `Space t h` | Show / hide inlay hints (inferred types) |
| `Space f t` | Format the file |

`gd` on the definition line itself does nothing visible: you are already there. Use `gr` to see the uses.

---

## 7. Errors and warnings

| Key | Does |
|---|---|
| `F8` / `Shift+F8` | Next / previous problem (a popup shows the message) |
| `]e` / `[e` | Next / previous error only |
| `]d` / `[d` | Next / previous problem (any level) |
| `Space x x` | Problems panel for the whole project (VS Code Problems tab). `Enter` jumps; `Space x x` again closes it |
| `Space t e` | Turn the inline error text on / off |

- Errors are shown on their own line, and long Dart errors wrap.
- The broken word itself is white, bold and underlined in red. Warnings get a yellow underline.
- The scrollbar on the right marks errors (red), warnings (yellow) and git changes.
- The sidebar and the tabs show error / warning counts.
- Errors update while you type.

---

## 8. Autocomplete

| Key | Does |
|---|---|
| `Tab` | Accept the suggestion / jump to the next snippet field |
| `Shift+Tab` | Previous suggestion / previous snippet field |
| `Ctrl+j` / `Ctrl+k` | Next / previous suggestion |
| `Ctrl+Space` | Show suggestions |
| `Enter` | New line (never accepts a suggestion by accident) |

Snippets (type the word, then `Tab`): `stless`, `stful`, `cubit`, `bloc`, `blocevent`, `blocstate`, `blocprovider`, `blocbuilder`, `bloclistener`, `blocconsumer`, `bloctest`, `read`, `watch`, `notifier`, `asyncnotifier`, `consumer`.

---

## 9. Flutter: run, reload, logs

**Open any `.dart` file first.** The Flutter commands only exist after one is open; otherwise `Space f l` -> Run App fails with "Not an editor command: FlutterRun".

### Running

| Key | Does |
|---|---|
| `F5` / `Alt+p` | Run the app (or continue if paused) |
| `Alt+o` | Save + hot reload |
| `Alt+e` | Hot restart |
| `Space f l` | Flutter menu: run, devices, emulators, pub get, clean, build_runner, tests, l10n, quit |
| `Space f s` | Full status: state, time, build step, device, mode, exit code |

- **launch.json:** `F5` reads `.vscode/launch.json`. With several entries (flavors) a picker asks which one. Flavor, `--dart-define`, profile/release mode and device all come from that file. `preLaunchTask` is not supported: run that command yourself first.
- **Status bar:** shows the real state from Flutter's debugger: building, running, reloading, restarting, paused (and why), failed, or nothing (stopped). The launch.json entry name is shown next to it.
- **Alt keys on macOS:** if `Alt+o` types `ø`, the terminal sends Option as a character. In VS Code set `"terminal.integrated.macOptionIsMeta": true`; in kitty set `macos_option_as_alt yes`.

### Debug console (app logs)

`Space f d` (or `Space d c`) opens / closes it at the bottom. All `print`, `debugPrint` and errors appear here. It opens by itself when the app runs, without taking the cursor.

| Key (inside the console) | Does |
|---|---|
| `/` then `n` / `N` | Search |
| `s` | Fuzzy search; `Enter` jumps |
| `f` | Show only lines containing a word |
| `]e` / `[e` | Next / previous error |
| `Enter` / `gd` / double-click | Open the file:line on that log line |
| `G` | Newest line |
| `c` | Clear |
| `+` / `-` / `=` | Taller / shorter / default (the height is remembered) |
| `m` | Maximise / restore |
| `q` | Close |

### More Flutter keys

| Key | Does |
|---|---|
| `Space f o` | Widget tree outline |
| `Space f w` | DevTools and widget inspector in the browser |
| `Space f v` | Visual debug lines (paint baselines and padding) |
| `Ctrl+.` / `Space c a` | Wrap with Padding / Center / Column, extract widget |
| `Space c b` | Wrap with a Bloc widget (BlocProvider, BlocBuilder, MultiBlocProvider...) |

Always on: widget guide lines, `// Column` closing labels, device and app version in the status bar, Android system noise hidden from the logs.

### A normal day

1. `nvim .` in the project folder, then open a `.dart` file (`Ctrl+o`).
2. Pick a device: `Space f l` -> Select Device.
3. Run: `F5`. The status bar shows building, then running.
4. Edit, then `Alt+o` to hot reload; `Alt+e` after state or `initState` changes.
5. Logs: `Space f d`. Breakpoints: `F9` (next section).
6. Stop: `Shift+F5`, or `Space f l` -> Quit App.

---

## 10. Debugging and breakpoints

Same keys as VS Code:

| Key | Does |
|---|---|
| `F9` / `Space b` | Add / remove a breakpoint on this line |
| `Space B` | Conditional breakpoint (e.g. `index == 5`) |
| `F5` | Start / continue |
| `F10` | Step over |
| `F11` | Step into |
| `Shift+F11` | Step out |
| `Shift+F5` / `Space d x` | Stop |
| `Ctrl+Shift+F5` | Restart |
| `F7` | Show / hide the panel on the right (variables, watches, call stack, breakpoints) |
| `Space d e` | Show the value under the cursor |
| `Space d C` | Run to the cursor line |
| `Space d r` | REPL: evaluate expressions while paused |
| `Space d B` | Remove all breakpoints |

Signs next to the line numbers:

| Sign | Means |
|---|---|
| `●` | Breakpoint |
| `◆` | Conditional breakpoint |
| `○` | Rejected: the line has no code (blank, comment, lone `}`) |
| `▶` + highlighted line | Paused here |

- **Stepping only works while paused.** "No stopped threads, cannot move" means the app is running, not paused. Use the app until it reaches the breakpoint first.
- **Uncaught errors pause the app** on the line in your own code (never inside Flutter or package code), and a popup says what went wrong. `F5` continues.
- While paused, variable values show greyed out next to the code.
- `F1` (step into) and `F3` (step out) also work. `F2` is rename in code files, not step over.

---

## 11. Terminal and tools

| Key | Does |
|---|---|
| `Ctrl+j` / ``Ctrl+` `` / `Space t t` | Open / close the popup terminal |
| `Esc Esc` | Terminal -> normal mode (to scroll or copy) |
| `exit` | Close the shell |
| `Space l g` | LazyGit (`q` quits) |
| `Space n h` | Notification history |
| `Space n d` | Hide notifications |
| `Space g g` / `Space g l` / `Space g r` | Gemini CLI: new / resume latest / pick a session |
| `Space t i` / `Space t A` | Indent guides / animations on or off |

---

## 12. Git

| Key | Does |
|---|---|
| `Space l g` | LazyGit: stage, commit, branches, push, stash (`?` lists its keys) |
| `Space G l` | Graph of all branches and commits |
| `Space G d` | Side-by-side diff of your changes (`Space G c` closes) |
| `Space G h` | History of this file |
| `Space G H` | History of the project |
| `]c` / `[c` | Next / previous changed block |
| `Space h p` / `Space h b` | Preview the change / blame the line |
| `Space h s` / `Space h r` | Stage / undo the change |

Merge conflict: `Space G d` shows a 3-way view (yours, theirs, result).

---

## 13. Tests

| Key | Does |
|---|---|
| `Space T n` | Run the test under the cursor |
| `Space T f` | Run the tests in this file |
| `Space T a` | Run all tests |
| `Space T l` | Run the last test again |
| `Space T d` | Debug the test under the cursor (breakpoints work) |
| `Space T s` | Test panel (pass / fail for every test) |
| `Space T o` | Output of the test under the cursor |
| `]t` / `[t` | Next / previous failed test |

---

## 14. Rust

Uses `rust-analyzer` (with `clippy` checks), `rustfmt` on save and `codelldb` for debugging. The navigation, rename, code action and debug keys above work the same.

1. `nvim .` in the crate folder.
2. `Ctrl+n` creates a module (pre-fills `src/`).
3. `Ctrl+s` saves and formats; clippy warnings appear inline.
4. `Ctrl+.` on a warning applies the fix.
5. `Ctrl+j` opens a terminal for `cargo run` / `cargo test`.
6. `F9` sets breakpoints, `F5` debugs.

---

## 15. Mouse

| Action | Does |
|---|---|
| `Ctrl+click` | Go to definition |
| Click / drag | Move the cursor / select |
| Wheel | Scroll |
| Drag a window edge | Resize the sidebar or the console |

---

## 16. Common problems

| Problem | Cause | Fix |
|---|---|---|
| `Space f l` -> Run App: "Not an editor command: FlutterRun" | No `.dart` file opened yet | Open any `.dart` file, then try again |
| `Alt+o` / `Alt+e` do nothing or type `ø` | Terminal sends Option as a character (macOS) | VS Code: `"terminal.integrated.macOptionIsMeta": true`. kitty: `macos_option_as_alt yes` |
| `F10`: "No stopped threads, cannot move" | The app is not paused | Wait until a breakpoint is hit (`▶` shows), then step |
| Red Lua error after updating Neovim | A plugin uses something the new Neovim changed | `:Lazy update`, then restart. Still broken: `:checkhealth` |
| An error message closes before you can copy it | `Ctrl+c` cancels; it does not copy | `:messages`, then select with the mouse and `Cmd+C` |
| `B` asks "Breakpoint condition:" | Plain `B` is mapped to a conditional breakpoint | `Esc` to cancel |
| A split window at the bottom you do not want | Usually the debug console or Trouble | Go into it (`Ctrl+j` or click) and press `q`; console: `Space f d`; Trouble: `Space x x`; `:only` closes all others |
| Swap file warning when opening a file | Neovim was closed abruptly | Press `d` to delete the old swap file |
| Terminal stuck in typing mode | It is in terminal mode | `Esc Esc`, then `:q` |
| Hot reload does nothing | App not running, or the cursor is not in a `.dart` file | Check the status bar says running |
| Flutter build eats RAM | Gradle daemons | `cd android && ./gradlew --stop` |
| `nvim .` opens odd extra windows | Old session layout | Close them, then quit once with `Space q q` |

### Font size

Neovim uses the terminal's font:

- **VS Code:** `Cmd +` / `Cmd -` / `Cmd 0` zooms the window. For the terminal only, set `terminal.integrated.fontSize`.
- **kitty:** `Cmd +` / `Cmd -` / `Cmd 0` (Linux: `Ctrl+Shift+=` / `Ctrl+Shift+-`).
