# TheClauder

<img width="1919" height="1031" alt="image" src="https://github.com/user-attachments/assets/f80a2c28-ab05-4fdb-a40c-071cdcccdafb" />


**TheClauder 1.0.1** is a Windows desktop companion for Claude Code. It brings
working-folder shortcuts, chat history, multiple terminal tabs, and `CLAUDE.md`
management together in one WPF application.

Created by [Manuel Tonello](https://txnello.com). The application is free to
download and use. If you find it useful, you can make a voluntary donation on
[Ko-fi](https://ko-fi.com/txnello); payment is never required.

## Features

- Save and switch between Claude Code working folders.
- Browse and resume chats found in Claude Code's local project history.
- Keep multiple Claude Code terminal sessions open in tabs.
- Create, import, and manage `CLAUDE.md` files and reusable instruction blocks.
- Choose English or Italian and switch between dark and light themes.

## Requirements

- Windows with Windows PowerShell and WPF.
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code/overview) installed and available as the `claude` command in `PATH`.
- The Microsoft Edge WebView2 Runtime.
- Administrator privileges when launching the application.

The WebView2 SDK assemblies and terminal assets are included in the repository.

## Getting started

1. Download or clone the repository and keep its folders together.
2. Double-click `TheClauder.cmd` and approve the Windows UAC prompt.
3. Add a working folder with **New**, then select it to browse its Claude Code chats.

You can also start the application from an elevated PowerShell window:

```powershell
powershell -STA -ExecutionPolicy Bypass -File .\TheClauder.ps1
```

The application stores its settings, including working-folder paths, in
`settings.json`. An optional `datalocation.json` can point to a separate data
folder. These per-user files and the Windows shortcut are excluded by
`.gitignore`; do not commit them.

## License

TheClauder's original code is publicly available under the custom terms in
[LICENSE](LICENSE). It may be used without charge, but it may not be resold.
This is a source-available license, not an OSI-approved open-source license.
Donations are voluntary and do not affect access or usage rights.

Third-party components, including xterm.js and the Microsoft WebView2
assemblies, are not relicensed by the project license and remain subject to
their respective copyright notices and license or redistribution terms. The
xterm.js notice is included in `assets/xterm.css`.
