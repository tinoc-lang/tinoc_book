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
    8: "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling",
    9: "Appendices · Complete Tinoc Reference",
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
        return 100 + idx, 9
    return 999, 9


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
        "note": '<svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span>',
        "pro-tip": '<svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span>',
        "watch-out": '<svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span>',
        "try-it": '<svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span>',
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
    return re.sub(r"\]\(\./([a-z0-9-]+)\.md(#[^)]+)?\)", r"](/chapters/\1/\2)", body)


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
