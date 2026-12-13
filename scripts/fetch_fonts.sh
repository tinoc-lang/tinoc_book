#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FONT_DIR="$ROOT_DIR/pdf/fonts"
mkdir -p "$FONT_DIR"

echo "Downloading Newsreader, Bricolage Grotesque, and Cascadia Code (SIL OFL)..."

curl -fsSL "https://github.com/google/fonts/raw/main/ofl/newsreader/Newsreader%5Bopsz%2Cwght%5D.ttf" \
  -o "$FONT_DIR/Newsreader-Variable.ttf"
curl -fsSL "https://github.com/google/fonts/raw/main/ofl/newsreader/Newsreader-Italic%5Bopsz%2Cwght%5D.ttf" \
  -o "$FONT_DIR/Newsreader-Italic-Variable.ttf"
curl -fsSL "https://github.com/google/fonts/raw/main/ofl/bricolagegrotesque/BricolageGrotesque%5Bopsz%2Cwdth%2Cwght%5D.ttf" \
  -o "$FONT_DIR/BricolageGrotesque-Variable.ttf"
curl -fsSL "https://github.com/google/fonts/raw/main/ofl/cascadiacode/CascadiaCode%5Bwght%5D.ttf" \
  -o "$FONT_DIR/CascadiaCode-Variable.ttf"

echo "Fonts downloaded into pdf/fonts/"
