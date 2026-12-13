#!/usr/bin/env sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TINOC_BIN="${TINOC_BIN:-tinoc}"
TINOC_STD="${TINOC_STD:-}"

if ! command -v "$TINOC_BIN" >/dev/null 2>&1 && [ ! -x "$TINOC_BIN" ]; then
  printf '%s\n' "Error: tinoc binary not found ('$TINOC_BIN'). Set TINOC_BIN=/path/to/tinoc" >&2
  exit 1
fi

printf 'Testing Tinoc book examples with: %s\n' "$("$TINOC_BIN" --version)"

passed=0
failed=0

run_tinoc() {
  subcmd="$1"
  target="$2"
  if [ -n "$TINOC_STD" ]; then
    "$TINOC_BIN" "$subcmd" "-std=$TINOC_STD" "$target" </dev/null
  else
    "$TINOC_BIN" "$subcmd" "$target" </dev/null
  fi
}

# Collect .tnc files in sorted order (POSIX-safe; filenames contain no newlines)
for file in $(find "$ROOT_DIR/code" -type f -name '*.tnc' | sort); do
  rel="${file#"$ROOT_DIR"/}"
  base="$(basename -- "$file")"

  case "$base" in
    mod_*)
      if run_tinoc check "$file" >/dev/null 2>&1; then
        printf 'PASS (library module check): %s\n' "$rel"
        passed=$((passed + 1))
      else
        printf 'FAIL (library module check): %s\n' "$rel"
        run_tinoc check "$file" || true
        failed=$((failed + 1))
      fi
      ;;
    fail_*)
      if run_tinoc check "$file" >/dev/null 2>&1; then
        printf 'FAIL (expected error, but compiled): %s\n' "$rel"
        failed=$((failed + 1))
      else
        printf 'PASS (expected compile error): %s\n' "$rel"
        passed=$((passed + 1))
      fi
      ;;
    *)
      if run_tinoc run "$file" >/dev/null 2>&1; then
        printf 'PASS: %s\n' "$rel"
        passed=$((passed + 1))
      else
        printf 'FAIL: %s\n' "$rel"
        run_tinoc run "$file" || true
        failed=$((failed + 1))
      fi
      ;;
  esac
done

printf '\nSummary: %d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
