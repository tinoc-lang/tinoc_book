#!/usr/bin/env sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
FONT_DIR="$ROOT_DIR/pdf/fonts"
mkdir -p "$FONT_DIR"

download() {
  url="$1"
  dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$url" -o "$dest"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$dest" "$url"
  else
    printf '%s\n' "Error: neither curl nor wget is installed." >&2
    printf '%s\n' "Install curl (e.g. 'pkg install curl' on Termux or 'sudo apt install curl')." >&2
    exit 1
  fi
}

printf '%s\n' "Downloading Source Serif 4, Archivo, and Martian Mono (SIL OFL)..."

download \
  "https://github.com/google/fonts/raw/main/ofl/sourceserif4/SourceSerif4%5Bopsz%2Cwght%5D.ttf" \
  "$FONT_DIR/SourceSerif4-Variable.ttf"

download \
  "https://github.com/google/fonts/raw/main/ofl/sourceserif4/SourceSerif4-Italic%5Bopsz%2Cwght%5D.ttf" \
  "$FONT_DIR/SourceSerif4-Italic-Variable.ttf"

download \
  "https://github.com/google/fonts/raw/main/ofl/archivo/Archivo%5Bwdth%2Cwght%5D.ttf" \
  "$FONT_DIR/Archivo-Variable.ttf"

download \
  "https://github.com/google/fonts/raw/main/ofl/archivo/Archivo-Italic%5Bwdth%2Cwght%5D.ttf" \
  "$FONT_DIR/Archivo-Italic-Variable.ttf"

download \
  "https://github.com/google/fonts/raw/main/ofl/martianmono/MartianMono%5Bwdth%2Cwght%5D.ttf" \
  "$FONT_DIR/MartianMono-Variable.ttf"

printf '%s\n' "Fonts downloaded into $FONT_DIR"
