# TheClauder

<img width="1919" height="1031" alt="image" src="https://github.com/user-attachments/assets/f80a2c28-ab05-4fdb-a40c-071cdcccdafb" />


**TheClauder 1.0.4** is a desktop companion for [Claude Code](https://docs.anthropic.com/en/docs/claude-code/overview)
that runs on **Windows, macOS and Linux**. It brings working-folder shortcuts, chat history, multiple terminal
tabs and `CLAUDE.md` management together in one window.

Created by [Manuel Tonello](https://txnello.com). The application is free to download and use. If you find it
useful, you can make a voluntary donation on [Ko-fi](https://ko-fi.com/txnello); payment is never required.

Everything stays on your computer: no cloud, no database, no telemetry.

## Features

- Save, switch between and reorder (▲ / ▼ or `Alt+↑` / `Alt+↓`) Claude Code working folders.
- Browse, resume, rename and delete the chats found in Claude Code's local history.
- Keep multiple Claude Code terminal sessions open in tabs, with a right-click menu to close one, the others, the tabs to the right or all of them.
- Create, import and manage `CLAUDE.md` files: reusable library, import from another folder, block builder, and `/init`.
- English or Italian, dark or light theme, selectable data folder.

## Requirements

- [Node.js](https://nodejs.org) 20 or newer (it includes `npm`).
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code/overview) installed and available as the `claude` command.
- No administrator rights and no C++ build tools are needed: the terminal engine
  ([`@lydell/node-pty`](https://www.npmjs.com/package/@lydell/node-pty)) ships prebuilt binaries for
  Windows, macOS and Linux (x64 and arm64).

## Install and run

Get the project (download the ZIP or `git clone`) and keep its folder together: the launchers use it in place.

### Windows

1. Install Node.js (LTS) and Claude Code.
2. Double-click `TheClauder.cmd`. On the first start it runs `npm install` by itself.

For a desktop shortcut: right-click `TheClauder.cmd` > Send to > Desktop (create shortcut), then change its
icon to `TheClauder-logo.ico`.

### macOS

1. Install Node.js (from [nodejs.org](https://nodejs.org) or `brew install node`) and Claude Code.
2. Open Terminal and run:

```bash
chmod +x TheClauder.sh     # once
./TheClauder.sh            # installs dependencies on the first start, then opens the app
```

To start it like a normal app, open **Automator > New > Application > Run Shell Script**, enter
`/full/path/to/TheClauder.sh`, and save it in `/Applications`. Running from source needs no signing;
Gatekeeper only matters for the installers built with `npm run dist:mac`.

### Linux

1. Install Node.js 20+ (package manager, [NodeSource](https://github.com/nodesource/distributions) or `nvm`) and Claude Code.
2. Run:

```bash
chmod +x TheClauder.sh     # once
./TheClauder.sh
```

To add it to the application menu, create `~/.local/share/applications/theclauder.desktop` (adjust the paths):

```ini
[Desktop Entry]
Type=Application
Name=TheClauder
Comment=Your command deck for Claude Code
Exec=/full/path/to/TheClauder.sh
Icon=/full/path/to/TheClauder-logo.png
Terminal=false
Categories=Development;
```

If Electron stops at start with a message about `chrome-sandbox` or a sandbox error (common on Ubuntu 24.04 and
other systems that restrict user namespaces), start it with `./TheClauder.sh --no-sandbox`, or add `--no-sandbox`
at the end of the `Exec=` line. A desktop environment is required (GTK 3 and the usual NSS/X11 libraries are
present on normal desktop installs).

### Any system, from a terminal

```bash
npm install        # once: downloads Electron and the terminal engine
npm start
```

## Build an installer (optional)

```bash
npm run dist:win     # NSIS installer + portable .exe   (run it on Windows)
npm run dist:mac     # .dmg + .zip                      (run it on macOS)
npm run dist:linux   # AppImage + .deb                  (run it on Linux)
```

The output goes to `dist/`. Each target must be built on its own operating system. An unsigned macOS app needs
right-click > Open the first time (or signing and notarization).

## Where the data is

| What | Where |
|---|---|
| Settings, paths, theme, language | `settings.json` in the data folder |
| `CLAUDE.md` library | `claudemd/` in the data folder |
| Chat history | Claude Code's own `~/.claude/projects` (the app only reads it, and renames or deletes a chat when you ask) |

The default data folder is the app's user-data folder (`%APPDATA%\TheClauder` on Windows,
`~/Library/Application Support/TheClauder` on macOS, `~/.config/TheClauder` on Linux). Use **Change folder** in
the app to point it somewhere else, for example a OneDrive or Dropbox folder to share your paths between
computers. The pointer to the chosen folder is stored in `datalocation.json` next to the default data folder.

The `settings.json` format is the same as the earlier Windows-only (PowerShell) edition, so both can share a data folder.

## In the terminal

- Each tab runs only Claude Code. When Claude exits (for example you type `exit`) the tab shows "(ended)":
  close it with the x and open the chat again from the history.
- The x (or a middle click) closes a tab immediately, without asking, and terminates Claude if it is still running.
  Right click on a tab for **Close**, **Close other tabs**, **Close tabs to the right** and **Close all tabs**.
- `Shift+Enter` inserts a new line in the prompt.
- `Ctrl+C` (`Cmd+C` on macOS) copies the selection when there is one, otherwise it is sent to Claude.
- `Ctrl+V` / `Cmd+V` pastes the text clipboard (if the clipboard holds an image, the key goes to Claude Code, which pastes it).
- Right click in the terminal shows no menu: it copies the selection if there is one, otherwise it pastes.
- If selecting text overwrites your clipboard, turn off "Copy on select" with `/config` in Claude Code.

## Fullscreen mode (`/tui fullscreen`)

By default Claude Code draws on the normal screen. In this mode, when the prompt shrinks (for example you write
10 lines and then delete them) the input box moves up and leaves empty space below it, and clicking in the text
does not move the cursor: only the arrow keys do. This comes from Claude Code's classic renderer, not from
TheClauder.

Claude Code has a fullscreen renderer (a research preview) that keeps the prompt anchored at the bottom and lets
you click to place the cursor. To turn it on, type this in any chat:

```
/tui fullscreen
```

The setting is saved and Claude Code restarts. `/tui default` goes back to the classic renderer and `/tui` alone
shows the active one. You can also start it for a single session with the environment variable
`CLAUDE_CODE_NO_FLICKER=1`. Trade-offs to know about:

- Text selection is handled by Claude Code, not by the terminal: hold `Shift` while dragging for the native
  selection, or use `Ctrl+C` / right click to copy. `CLAUDE_CODE_DISABLE_MOUSE=1` turns the mouse handling off.
- The conversation lives on the alternate screen, so the terminal's own scrollback does not hold it: use `Ctrl+O`
  (transcript mode) to search or review it.
- There is no "select all" in the prompt: `Ctrl+A` goes to the start of the line. To clear the input use `Ctrl+U`
  (to the start of the line), `Ctrl+K` (to the end) or press `Esc` twice.

See Claude Code's [fullscreen rendering documentation](https://code.claude.com/docs/en/fullscreen) for details.

## Troubleshooting

- **"The 'claude' command was not found"**: install Claude Code and make sure `claude` runs in a terminal. On macOS and
  Linux the app looks for it through your login shell, so the `PATH` of your shell profile is used.
- **A tab shows "Unable to start the process"**: the message includes the arguments and folder used; check that the
  folder exists and is readable.
- **Self test**: `npm run selftest` starts the app with a temporary data folder, opens a terminal, switches theme
  and language, and writes a log and screenshots to `<temp>/tc_selftest`.

## Project layout

| Path | Purpose |
|---|---|
| `main.js` | Main process: settings, chat history, pseudo-terminals, `CLAUDE.md` files, native dialogs |
| `preload.js` | The only bridge between the window and the main process |
| `renderer/` | The user interface (HTML, CSS, JavaScript) and the bundled xterm.js in `renderer/vendor/` |
| `claudemd/blocks/` | Building blocks for the `CLAUDE.md` builder, in English and Italian |
| `TheClauder.cmd`, `TheClauder.sh` | Launchers for Windows and for macOS / Linux |

## License

TheClauder's original code is publicly available under the custom terms in [LICENSE](LICENSE). It may be used
without charge, but it may not be resold. This is a source-available license, not an OSI-approved open-source
license. Donations are voluntary and do not affect access or usage rights.

Third-party components are not relicensed by the project license and remain subject to their own terms:
[Electron](https://www.electronjs.org/) (MIT), [xterm.js](https://xtermjs.org/) (MIT, bundled in `renderer/vendor/`;
its notice is in `xterm.css`) and [node-pty](https://github.com/microsoft/node-pty) through
[`@lydell/node-pty`](https://github.com/lydell/node-pty) (MIT).

See [CHANGELOG.md](CHANGELOG.md) for the release history.
