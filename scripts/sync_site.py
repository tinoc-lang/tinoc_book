#!/usr/bin/env python3
"""Sync canonical chapters/*.md into site/src/content/docs/chapters/*.md for Astro Starlight."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "chapters"
DST_DIR = ROOT / "site" / "src" / "content" / "docs" / "chapters"


def convert_callouts_for_starlight(text: str) -> str:
    mapping = {
        "note": "note",
        "pro-tip": "tip[Pro Tip]",
        "watch-out": "caution[Watch Out]",
        "try-it": "note[Try It Yourself]",
    }

    def repl(match: re.Match) -> str:
        kind = match.group(1)
        return f":::{mapping.get(kind, kind)}"

    return re.sub(r"^:::(note|pro-tip|watch-out|try-it)\b", repl, text, flags=re.MULTILINE)


def convert_links_for_starlight(text: str) -> str:
    # Convert [Chapter 8](./08-procedures-and-scope.md) -> [Chapter 8](/chapters/08-procedures-and-scope/)
    return re.sub(r"\]\(\./([a-z0-9-]+)\.md\)", r"](/chapters/\1/)", text)


def main() -> None:
    DST_DIR.mkdir(parents=True, exist_ok=True)
    # Remove stale synced files so renamed/deleted chapters do not linger.
    for old in DST_DIR.glob("*.md"):
        old.unlink()

    count = 0
    for md_file in sorted(SRC_DIR.glob("*.md")):
        content = md_file.read_text(encoding="utf-8")
        converted = convert_callouts_for_starlight(content)
        converted = convert_links_for_starlight(converted)
        out_path = DST_DIR / md_file.name
        out_path.write_text(converted, encoding="utf-8")
        count += 1
    print(f"Synced {count} chapter(s) to {DST_DIR.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
