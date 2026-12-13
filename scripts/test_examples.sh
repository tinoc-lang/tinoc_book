#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TINOC_BIN="${TINOC_BIN:-tinoc}"
EXTRA_ARGS=()

if [[ -n "${TINOC_STD:-}" ]]; then
  EXTRA_ARGS+=("-std=${TINOC_STD}")
fi

if ! command -v "$TINOC_BIN" >/dev/null 2>&1 && [[ ! -x "$TINOC_BIN" ]]; then
  echo "Error: tinoc binary not found ('$TINOC_BIN'). Set TINOC_BIN=/path/to/tinoc" >&2
  exit 1
fi

echo "Testing Tinoc book examples with: $("$TINOC_BIN" --version)"

passed=0
failed=0

while IFS= read -r -d '' file; do
  rel="${file#"$ROOT_DIR"/}"
  base="$(basename "$file")"

  # Files prefixed with fail_ are intentional compile-error demos ("broken code before the fix").
  if [[ "$base" == fail_* ]]; then
    if "$TINOC_BIN" check "${EXTRA_ARGS[@]}" "$file" >/dev/null 2>&1; then
      echo "FAIL (expected error, but compiled): $rel"
      failed=$((failed + 1))
    else
      echo "PASS (expected compile error): $rel"
      passed=$((passed + 1))
    fi
    continue
  fi

  if "$TINOC_BIN" run "${EXTRA_ARGS[@]}" "$file" >/dev/null 2>&1; then
    echo "PASS: $rel"
    passed=$((passed + 1))
  else
    echo "FAIL: $rel"
    "$TINOC_BIN" run "${EXTRA_ARGS[@]}" "$file" || true
    failed=$((failed + 1))
  fi
done < <(find "$ROOT_DIR/code" -type f -name '*.tnc' -print0 | sort -z)

echo ""
echo "Summary: $passed passed, $failed failed"
[[ "$failed" -eq 0 ]]
