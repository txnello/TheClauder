# Changelog

All notable changes to TheClauder are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [1.0.4] - 2026-12-16

### Fixed
- Copy and paste in the terminal work again. They are now handled explicitly by the app instead of relying on
  default browser behavior: `Ctrl+V` (`Cmd+V` on macOS, also with Shift) pastes the text clipboard once; if the
  clipboard holds no text (for example an image) the key goes to Claude Code, which reads the clipboard itself.
- Right click in the terminal copies the selection when there is one, otherwise it pastes.
- Source files restored to LF line endings (1.0.3 had accidentally committed CRLF in some renderer files).

### Documentation
- README: new section on Claude Code's fullscreen renderer (`/tui fullscreen`), which keeps the prompt anchored
  at the bottom and lets you click to place the cursor, and its trade-offs.

## [1.0.3] - 2026-12-16

### Added
- Reorder the saved paths: the ▲ / ▼ buttons next to the "PATHS" label (or `Alt+Up` / `Alt+Down` on the
  path list) move the selected path up or down. The order is saved in `settings.json`.
- Right click on a terminal tab opens a menu: **Close**, **Close other tabs**, **Close tabs to the right**
  and **Close all tabs**.

### Changed
- Closing a tab (x button, middle click or the new menu) no longer asks for confirmation. If Claude is still
  running in that tab, its process is terminated immediately.

## [1.0.2] - 2026-12-03

First release of the cross-platform edition: TheClauder is rebuilt on Electron and now runs on
**Windows, macOS and Linux**, with the same look and features as the earlier Windows-only edition.

### Added
- Electron application (main process, secure preload bridge, renderer) with terminal tabs based on
  xterm.js and `@lydell/node-pty` (prebuilt binaries: no compiler and no administrator rights needed).
- Launchers: `TheClauder.cmd` (Windows) and `TheClauder.sh` (macOS / Linux), with automatic
  `npm install` on the first start.
- Installer targets through `electron-builder`: NSIS and portable (Windows), dmg and zip (macOS),
  AppImage and deb (Linux).
- Self test (`npm run selftest`): opens a terminal, switches theme and language, and writes a log and screenshots.
- Resizable sidebar.

### Changed
- Each tab runs only Claude Code (`cmd.exe /c claude` on Windows, the login shell with `-c` on macOS/Linux).
  When Claude exits (for example the user types `exit`) the tab ends instead of dropping into a bare shell.
- Yes/No confirmation dialogs show **Yes** on the left and **No** on the right.
- Dialogs are drawn inside the window; the folder picker and the title bar are native.
- The "Administrator" badge is removed: the application does not need elevated privileges.
- The terminal size is applied with a timer instead of an animation frame, so tabs also start correctly
  when the window is in the background.

### Fixed
- Long path names and chat titles no longer break out of the sidebar; buttons stay inside the column.
- The terminal no longer depends on how `cmd.exe` is searched in `PATH` (absolute path to the command interpreter),
  and a start failure now reports the arguments and folder that were used.

### Carried over from the earlier edition
- Right click shows no native menu; copy/paste on right click is handled by Claude Code.
- `Shift+Enter` inserts a new line in the prompt instead of sending the message.
- The terminal cursor is a thin bar instead of a block.
- Typing, deleting or pasting clears the visual selection.
- Clipboard writes requested by the application (OSC 52) are forwarded to the system clipboard.
- The `settings.json` format is unchanged, so the same data folder can be shared with the earlier edition.

## Earlier editions (Windows only, PowerShell + WPF)

- **1.0.1**: terminal fixes listed above (right click menu, `Shift+Enter`, cursor, selection, OSC 52).
- **1.0.0**: first release: working-folder shortcuts, chat history, terminal tabs, `CLAUDE.md` library,
  English / Italian, dark / light theme.
