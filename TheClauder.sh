#!/usr/bin/env bash
# TheClauder (Electron) launcher for macOS and Linux. No administrator rights needed.
# Usage: ./TheClauder.sh   (once: chmod +x TheClauder.sh)
set -e
APP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$APP"

# GUI launchers (Automator, .desktop files) do not load your shell profile: pick up the usual Node.js locations
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin"
[ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh" >/dev/null 2>&1

if [ ! -d node_modules/electron ]; then
  if ! command -v npm >/dev/null 2>&1; then
    echo "Node.js (npm) not found. Install Node.js 20+ and run this script again." >&2
    exit 1
  fi
  echo "First start: installing dependencies, please wait..."
  npm install
fi

# Run Electron in the background so the terminal is free (and can be closed)
nohup node_modules/.bin/electron "$APP" "$@" >/dev/null 2>&1 &
