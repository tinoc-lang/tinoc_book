#!/usr/bin/env python3
"""Sync canonical chapters/*.md into site/content/chapters/*.md for Zola."""

from pathlib import Path
import re
import shutil

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "chapters"
DST_DIR = ROOT / "site" / "content" / "chapters"
GRAMMAR_SRC = ROOT / "grammars" / "tinoc.tmLanguage.json"
GRAMMAR_DST = ROOT / "site" / "syntaxes" / "tinoc.tmLanguage.json"

PART_LABELS = {
    1: "Part I · Getting Started & First Programs",
    2: "Part II · Control Flow & Procedures",
    3: "Part III · Compound Data & Text",
    4: "Part IV · Pointers, Safety & Error Handling",
    5: "Part V · Generics, Comptime & Allocators",
    6: "Part VI · Projects, Stdlib, Tooling & C Interop",
    7: "Part VII · Real Projects & Roadmap",
    8: "Appendices · Complete Tinoc Reference",
}


def split_frontmatter(text: str) -> tuple[dict[str, str], str]:
    meta: dict[str, str] = {}
    if not text.startswith("---\n"):
        return meta, text
    end = text.find("\n---\n", 4)
    if end == -1:
        return meta, text
    for line in text[4:end].splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            meta[k.strip()] = v.strip().strip('"').strip("'")
    return meta, text[end + 5 :].lstrip("\n")


def compute_weight_and_part(stem: str, meta: dict[str, str]) -> tuple[int, int]:
    m_num = re.match(r"^(\d+)-", stem)
    if m_num:
        ch = int(m_num.group(1))
        part = int(meta["part"]) if "part" in meta and meta["part"].isdigit() else ((ch - 1) // 5 + 1)
        return ch, part
    m_app = re.match(r"^appendix-([a-z])-", stem)
    if m_app:
        idx = ord(m_app.group(1)) - ord("a") + 1
        return 100 + idx, 8
    return 999, 8


def short_sidebar_label(stem: str, title: str) -> str:
    m_ch = re.match(r"^Chapter\s+(\d+):\s*(.+)$", title)
    if m_ch:
        return f"{int(m_ch.group(1)):02d}. {m_ch.group(2)}"
    m_app = re.match(r"^Appendix\s+([A-Z]):\s*(.+)$", title)
    if m_app:
        return f"Appendix {m_app.group(1)}: {m_app.group(2)}"
    return title


def toml_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


def convert_callouts_for_zola(body: str) -> str:
    titles = {
        "note": "Note",
        "pro-tip": "Pro Tip",
        "watch-out": "Watch Out",
        "try-it": "Try It Yourself",
    }
    lines = body.splitlines()
    out: list[str] = []
    i = 0
    n = len(lines)
    in_fence = False

    while i < n:
        line = lines[i]
        if line.startswith("```"):
            in_fence = not in_fence
            out.append(line)
            i += 1
            continue
        if not in_fence:
            m = re.match(r"^:::(note|pro-tip|watch-out|try-it)\s*$", line)
            if m:
                kind = m.group(1)
                title = titles[kind]
                out.append(f'<aside class="callout callout-{kind}">')
                out.append(f'<div class="callout-title">{title}</div>')
                out.append('<div class="callout-body">')
                out.append("")
                i += 1
                while i < n and lines[i].strip() != ":::":
                    out.append(lines[i])
                    i += 1
                out.append("")
                out.append("</div>")
                out.append("</aside>")
                i += 1
                continue
        out.append(line)
        i += 1
    return "\n".join(out) + "\n"


def convert_links_for_zola(body: str) -> str:
    # Convert [Chapter 8](./08-procedures-and-scope.md) -> [Chapter 8](/chapters/08-procedures-and-scope/)
    return re.sub(r"\]\(\./([a-z0-9-]+)\.md\)", r"](/chapters/\1/)", body)


def main() -> None:
    DST_DIR.mkdir(parents=True, exist_ok=True)
    GRAMMAR_DST.parent.mkdir(parents=True, exist_ok=True)
    if GRAMMAR_SRC.exists():
        shutil.copy2(GRAMMAR_SRC, GRAMMAR_DST)

    # Remove stale synced chapter files (keep _index.md!)
    for old in DST_DIR.glob("*.md"):
        if old.name == "_index.md":
            continue
        old.unlink()

    count = 0
    for md_file in sorted(SRC_DIR.glob("*.md")):
        raw = md_file.read_text(encoding="utf-8")
        meta, body = split_frontmatter(raw)
        title = meta.get("title", md_file.stem)
        desc = meta.get("description", "")
        weight, part = compute_weight_and_part(md_file.stem, meta)
        part_label = PART_LABELS.get(part, "The Tinoc Programming Book")
        short_label = short_sidebar_label(md_file.stem, title)

        converted = convert_callouts_for_zola(body)
        converted = convert_links_for_zola(converted)

        frontmatter = "\n".join([
            "+++",
            f'title = "{toml_escape(title)}"',
            f'description = "{toml_escape(desc)}"',
            f"weight = {weight}",
            "",
            "[extra]",
            f"part = {part}",
            f'part_label = "{toml_escape(part_label)}"',
            f'short_label = "{toml_escape(short_label)}"',
            "+++",
            "",
        ])

        (DST_DIR / md_file.name).write_text(frontmatter + "{% raw %}\n" + converted + "{% endraw %}\n", encoding="utf-8")
        count += 1

    print(f"Synced {count} chapter(s) to {DST_DIR.relative_to(ROOT)} (Zola)")


if __name__ == "__main__":
    main()
