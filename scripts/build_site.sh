#!/usr/bin/env sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
python3 "$ROOT_DIR/scripts/sync_site.py"

if ! command -v zola >/dev/null 2>&1; then
  printf '%s\n' "Error: 'zola' not found in PATH." >&2
  printf '%s\n' "Install on Termux:  pkg install zola" >&2
  printf '%s\n' "Install on macOS:   brew install zola" >&2
  printf '%s\n' "Install on Linux:   https://www.getzola.org/documentation/getting-started/installation/" >&2
  exit 1
fi

cd "$ROOT_DIR/site"
exec zola build "$@"
