#!/usr/bin/env sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"

if command -v python3 >/dev/null 2>&1; then
  PY_BIN="python3"
elif command -v python >/dev/null 2>&1; then
  PY_BIN="python"
else
  printf '%s\n' "Error: python3 not found. Install it (e.g. 'pkg install python' on Termux)." >&2
  exit 1
fi

if [ ! -f "$ROOT_DIR/pdf/fonts/SourceSerif4-Variable.ttf" ] \
  || [ ! -f "$ROOT_DIR/pdf/fonts/Archivo-Variable.ttf" ] \
  || [ ! -f "$ROOT_DIR/pdf/fonts/MartianMono-Variable.ttf" ]; then
  printf '%s\n' "Fonts not found in pdf/fonts/. Fetching them now..."
  sh "$ROOT_DIR/scripts/fetch_fonts.sh"
fi

"$PY_BIN" "$ROOT_DIR/scripts/md_to_typst.py"

if ! command -v typst >/dev/null 2>&1; then
  printf '%s\n' "Error: typst not found. Install Typst 0.15+ (https://typst.app or 'pkg install typst' on Termux)." >&2
  exit 1
fi

typst compile \
  --root "$ROOT_DIR" \
  --font-path "$ROOT_DIR/pdf/fonts" \
  "$ROOT_DIR/pdf/book.typ" \
  "$ROOT_DIR/pdf/tinoc-book.pdf"

printf '%s\n' "Built: $ROOT_DIR/pdf/tinoc-book.pdf"
