#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 "$ROOT_DIR/scripts/md_to_typst.py"

if ! command -v typst >/dev/null 2>&1; then
  echo "Error: typst not found. Install Typst 0.15+ (https://typst.app) and retry." >&2
  exit 1
fi

typst compile \
  --root "$ROOT_DIR" \
  --font-path "$ROOT_DIR/pdf/fonts" \
  "$ROOT_DIR/pdf/book.typ" \
  "$ROOT_DIR/pdf/tinoc-book.pdf"

echo "Built: pdf/tinoc-book.pdf"
