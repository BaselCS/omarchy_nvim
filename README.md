# ⚡ Omarchy Neovim (Flutter, Python & Full-Stack)

Full-featured **LazyVim-based Neovim** environment tailored for **Flutter/Dart, Python/AI-ML, Jupyter Notebooks, and Full-Stack Development** on **Omarchy** — featuring live theme hot-reload, transparent UI, VS Code-parity Flutter tooling, `uv`-powered Python workflows, and seamless remote clipboard support.

---

## ✨ Highlights

- **Flutter & Dart Suite:** Hot reload/restart, Tap-to-Inspect widget jumping, DevTools WebView launcher, floating Dev Log, live `pub.dev` package picker, inline Material/Cupertino icon & image previews, and auto-`const` / `dart fix` on save.
- **Python & AI/ML (`uv` + `basedpyright` + `ruff`):** Auto-detected `.venv`, heavy ML directory exclusions (`datasets`, `data`, `runs`), inlay hints, live PyPI package search & install via `uv add`, and floating terminal runner.
- **Jupyter Notebooks (`.ipynb`):** `pyworks.nvim` + `molten-nvim` + `image.nvim` (Kitty/Ghostty protocol) for inline plot and image rendering.
- **Smart Completion & Multi-Cursor:** `blink.cmp` with `<CR>` accept, constructor auto-brackets, signature help, and `vim-visual-multi` compatibility.
- **Omarchy Integration:** Live theme hot-reloading, transparent editor & Lualine backgrounds, and Wayland/tmux/SSH/Herdr clipboard sync (`OmarchyRemoteClipboard`).

---

## 🎯 Flutter Development Keybindings (`<leader>F`)

| Shortcut | Description | Action / Details |
|---|---|---|
| `<leader>Fs` | **Flutter Run (Start)** | Launches app on connected device/emulator (`<F5>` also works) |
| `<leader>Fr` | **Hot Reload** | Instantly reloads UI state |
| `<leader>FR` | **Hot Restart** | Full app state restart |
| `<leader>Fq` | **Flutter Quit** | Stops running debug session |
| `<leader>Fd` | **Select Device** | Switch target (Android Emulator, Linux Desktop, Phone) |
| `<leader>Fe` | **Emulators** | List and launch Android AVDs |
| `<leader>Fi` | **Tap-to-Inspect Mode** | Toggle on-device inspect: **Tap any widget on phone to jump to code** |
| `<leader>Fo` | **Widget Tree Outline** | Opens interactive sidebar widget hierarchy |
| `<leader>Fv` | **Open DevTools (WebView)** | Launches Flutter DevTools in Chromium/Chrome/Brave/Zen or PyWebView |
| `<leader>Fl` | **Toggle Dev Log (Float)** | Opens floating console logs (`q`/`<Esc>` to close, `c` to clear) |
| `<leader>Fp` | **Flutter Pub Get** | Fetch dependencies |
| `<leader>FP` | **Flutter Pub Upgrade** | Upgrade dependencies |
| `<leader>Fa` | **Search & Add Package** | Live fuzzy-search `pub.dev` and install dependency |
| `<leader>FA` | **Search & Add Dev Package** | Live fuzzy-search `pub.dev` and install dev dependency |
| `<leader>Ff` | **Dart Fix (File)** | Auto-add `const` and fix lints in current file |
| `<leader>FF` | **Dart Fix (Project)** | Auto-fix all lints across entire project |
| `<leader>Fw` | **Quick Widget Actions** | Wrap with `Widget`, `Column`, `Row`, `Padding`, `Center`, or Remove Widget |

---

## 🐍 Python, `uv` & Jupyter Notebooks

### LSP & Tooling
- **`basedpyright`**: Auto-detects project `.venv/bin/python`, enables library type analysis (for `cv2`, `ultralytics`, etc.), inlay hints, and excludes `node_modules`, `__pycache__`, `.venv`, `datasets`, `data`, and `runs`.
- **`ruff`**: Fast linting and formatting (hover delegated to `basedpyright`).

### Python Keybindings
| Shortcut | Description | Action / Details |
|---|---|---|
| `<leader>rp` | **Run Python File** | Saves and runs current `.py` file in a centered floating terminal |
| `<leader>xa` / `<leader>pa` | **PyPI: Add Dependency** | Live-search top PyPI packages with metadata preview and run `uv add` |
| `<leader>xA` / `<leader>pA` | **PyPI: Add Dev Dependency** | Live-search PyPI and run `uv add --dev` |
| `<leader>x*` | **`uv.nvim` Commands** | Run file/selection/function, manage venvs, `uv sync` |
| `<leader>jp` | **Activate Pyworks** | Enable `pyworks.nvim` & `molten-nvim` keymaps in `.ipynb` notebooks |

---

## ✍️ Completion, AI & Diagnostics

| Shortcut | Description | Action / Details |
|---|---|---|
| `<CR>` / `<Tab>` | **Accept / Navigate** | `blink.cmp` Enter-to-accept, `<Tab>`/`<C-j>` next, `<S-Tab>`/`<C-k>` prev + signature |
| `<leader>ac` | **Toggle Copilot** | Enable or disable GitHub Copilot |
| `<leader>us` | **Toggle Harper-LS** | Start/stop on-demand English grammar & spell checker (`markdown`, `gitcommit`, `python`, `dart`) |
| `<leader>uv` | **Toggle Inline Diagnostics** | Show or hide `virtual_text` diagnostic messages |
| `Ctrl-n` (VM) | **Multi-Cursor** | `vim-visual-multi` with automatic `blink.cmp` keymap restoration on exit |

---

## 🖼️ Icons, Colors & Image Previews

| Shortcut | Description | Action |
|---|---|---|
| `<leader>uI` | **Toggle Icons & Images** | Turn on/off Gutter and Inline Material/Cupertino Icons & Image thumbnails |
| `<leader>uC` | **Toggle Color Highlights** | Toggle inline color swatches (`#hex`, `Colors.blue`) |
| `<leader>Fv` | **Floating Image View** | Preview `.png`, `.jpg`, `.svg`, `.webp` in rounded popup (from `flutter-icons.lua`) |

---

## 🚨 Runtime Errors & Problem Detection

| Trigger | Description | Behavior |
|---|---|---|
| **App Exception / Crash** | **Floating Error Modal** | Pops up automatically on red screen/crashes with stack trace & hint. Press `<Enter>` to jump to failing line. |
| **Cursor on Error Line** | **Problem Details Popup** | Pausing cursor on any syntax/type error automatically shows rounded description box. |
| **`K` / `<leader>cd`** | **Manual Problem Hover** | Inspect error explanation under cursor. |
| **`]d` / `[d`** | **Next / Prev Problem** | Jump between diagnostics in file. |
| **`<leader>xx`** | **Project Diagnostics** | Full searchable list of all errors in project via Trouble. |
| **`<leader>xX`** | **Buffer Diagnostics** | All errors in current buffer. |

---

## 🛠️ Code Editing & LSP Navigation

| Shortcut | Description |
|---|---|
| `gd` | **Go to Definition** |
| `gr` | **Go to References** |
| `gI` | **Go to Implementation** |
| `<leader>ca` | **Code Action / Quick Fix** |
| `<leader>cr` | **Rename Symbol** (Project-wide) |
| `<leader>cf` | **Format Document** |
| `:w` (Save) | **Autoformat & Auto-Const** (Formats on save and fixes Dart `const` keywords) |

---

## 🐞 DAP Debugger Controls

| Key | Action |
|---|---|
| `<F5>` | Start / Continue Debugging |
| `<F10>` | Step Over |
| `<F11>` | Step Into |
| `<F12>` | Step Out |
| `<leader>db` | Toggle Breakpoint on line |
| `<leader>du` | Toggle DAP UI (Scopes, Call Stack, Watches, Breakpoints — manual toggle, no auto-open) |
| `<leader>dr` | Open DAP REPL Console |

---

## 🎨 UI, Transparency & Remote Clipboard

- **Transparent UI:** `plugin/after/transparency.lua` and `lua/plugins/lualine-transparent.lua` keep editor, floats, Neo-tree, Notify, and Lualine backgrounds transparent to match the terminal.
- **Omarchy Theme Hot-Reload:** Automatically syncs Neovim colorschemes with Omarchy system themes.
- **Remote Clipboard (`OmarchyRemoteClipboard`):** Automatically bridges Wayland (`wl-copy`/`wl-paste`), `tmux` buffers, `herdr`, and SSH OSC 52 without blocking on unanswered OSC 52 read queries.

---

## 📁 General LazyVim Navigation

| Shortcut | Description |
|---|---|
| `<leader><space>` | Find Files (Fuzzy search) |
| `<leader>/` | Grep (Search across project text) |
| `<leader>e` | File Explorer (Neo-tree) |
| `<leader>bd` | Close Buffer |
| `<leader>qq` | Quit Neovim |
