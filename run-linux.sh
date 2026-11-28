#!/usr/bin/env bash
# Build (if needed) and launch Fribbels E7 Optimizer on Linux.
#
# Requirements: Node 16-20 (webpack 4 / Electron 16 do not work with newer Node),
# yarn, and Java 8+ (64-bit) in PATH.
# Usage: ./run-linux.sh [--rebuild] [electron args...]
set -euo pipefail
cd "$(dirname "$0")"

# Use nvm's Node 20 if available and the active Node is too new.
if [ -s "$HOME/.nvm/nvm.sh" ]; then
  # shellcheck disable=SC1091
  . "$HOME/.nvm/nvm.sh"
  nvm use 20 >/dev/null 2>&1 || true
fi

command -v java >/dev/null || { echo "Java 8+ (64-bit) is required." >&2; exit 1; }

REBUILD=0
if [ "${1:-}" = "--rebuild" ]; then REBUILD=1; shift; fi

if [ ! -d node_modules ] || [ ! -d app/node_modules ]; then
  command -v yarn >/dev/null || { echo "yarn is required (npm i -g yarn)." >&2; exit 1; }
  yarn install --ignore-scripts --frozen-lockfile
  (cd app && yarn install --ignore-scripts --frozen-lockfile)
  node node_modules/electron/install.js
  REBUILD=1
fi

if [ "$REBUILD" = 1 ] || [ ! -f app/main.prod.js ]; then
  # webpack 4 uses md4, which OpenSSL 3 (Node >= 17) disables by default.
  # Only set it for the build: Electron rejects it in NODE_OPTIONS.
  NODE_OPTIONS="${NODE_OPTIONS:-} --openssl-legacy-provider" yarn build
fi

unset NODE_OPTIONS
NODE_ENV=production exec node_modules/.bin/electron ./app/main.prod.js "$@"
