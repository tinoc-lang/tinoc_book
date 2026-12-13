#!/usr/bin/env python3
"""Convert canonical chapters/*.md into pdf/generated/*.typ for Typst 0.15+ builds."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "chapters"
OUT_DIR = ROOT / "pdf" / "generated"


def strip_frontmatter(text: str) -> tuple[dict[str, str], str]:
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


def escape_typst_inline(text: str) -> str:
    # Protect inline code spans first so **bold** and [links](...) work cleanly.
    code_spans: list[str] = []

    def hold_code(m: re.Match) -> str:
        idx = len(code_spans)
        code_spans.append(m.group(0))
        return f"\x00CODE{idx}\x00"

    protected = re.sub(r"`[^`]+`", hold_code, text)

    # Convert internal chapter links [Chapter 8](./08-foo.md) -> *Chapter 8* in print PDF.
    protected = re.sub(r"\[([^\]]+)\]\(\./[a-z0-9-]+\.md\)", r"**\1**", protected)
    # Convert external links [Text](https://...) -> #link("https://...")[Text]
    ext_links: list[str] = []

    def hold_link(m: re.Match) -> str:
        idx = len(ext_links)
        label = m.group(1)
        url = m.group(2)
        ext_links.append(f'#link("{url}")[{label}]')
        return f"\x00LINK{idx}\x00"

    protected = re.sub(r"\[([^\]]+)\]\((https?://[^)]+)\)", hold_link, protected)

    protected = protected.replace("\\", "\\\\")
    protected = protected.replace("#", "\\#").replace("$", "\\$").replace("@", "\\@")
    protected = protected.replace("<", "\\<").replace(">", "\\>")
    protected = re.sub(r"\*\*([^*]+)\*\*", r"*\1*", protected)

    for idx, link_expr in enumerate(ext_links):
        protected = protected.replace(f"\x00LINK{idx}\x00", link_expr)
    for idx, span in enumerate(code_spans):
        protected = protected.replace(f"\x00CODE{idx}\x00", span)
    return protected


def md_to_typst(md_text: str, title: str) -> str:
    lines = md_text.splitlines()
    out: list[str] = [
        '#import "../template.typ": note, pro-tip, watch-out, try-it',
        "",
        f"= {escape_typst_inline(title)}",
        "",
    ]
    i = 0
    n = len(lines)

    while i < n:
        line = lines[i]

        if line.startswith("# "):
            i += 1
            continue

        m_call = re.match(r"^:::(note|pro-tip|watch-out|try-it)\s*$", line)
        if m_call:
            kind = m_call.group(1)
            body_lines = []
            i += 1
            while i < n and lines[i].strip() != ":::":
                body_lines.append(lines[i])
                i += 1
            i += 1
            rendered = []
            for bl in body_lines:
                if bl.startswith("### "):
                    rendered.append(f"*{escape_typst_inline(bl[4:])}*")
                elif bl.startswith("- "):
                    rendered.append(f"- {escape_typst_inline(bl[2:])}")
                elif re.match(r"^\d+\.\s+", bl):
                    rendered.append(re.sub(r"^(\d+)\.\s+", r"+ ", escape_typst_inline(bl)))
                else:
                    rendered.append(escape_typst_inline(bl))
            out.append(f"#{kind}[")
            out.extend(rendered)
            out.append("]")
            out.append("")
            continue

        if line.startswith("```"):
            lang = line[3:].strip().split()[0] if len(line) > 3 else ""
            code_lines = []
            i += 1
            while i < n and not lines[i].startswith("```"):
                code_lines.append(lines[i])
                i += 1
            i += 1
            out.append(f"```{lang}")
            out.extend(code_lines)
            out.append("```")
            out.append("")
            continue

        if line.startswith("|") and i + 1 < n and lines[i + 1].startswith("|"):
            rows = []
            while i < n and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                rows.append(cells)
                i += 1
            if len(rows) >= 2:
                header = rows[0]
                body = rows[2:]
                cols = len(header)
                out.append(f"#table(columns: {cols},")
                for cell in header:
                    out.append(f"  [{escape_typst_inline(cell)}],")
                for row in body:
                    for cell in row:
                        out.append(f"  [{escape_typst_inline(cell)}],")
                out.append(")")
                out.append("")
            continue

        if line.startswith("### "):
            out.append(f"=== {escape_typst_inline(line[4:])}")
            out.append("")
            i += 1
            continue
        if line.startswith("## "):
            out.append(f"== {escape_typst_inline(line[3:])}")
            out.append("")
            i += 1
            continue

        if line.startswith("- "):
            out.append(f"- {escape_typst_inline(line[2:])}")
            i += 1
            continue
        if re.match(r"^\d+\.\s+", line):
            out.append("+ " + escape_typst_inline(re.sub(r"^\d+\.\s+", "", line)))
            i += 1
            continue

        if line.strip() == "":
            out.append("")
        else:
            out.append(escape_typst_inline(line))
        i += 1

    return "\n".join(out) + "\n"


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in OUT_DIR.glob("*.typ"):
        old.unlink()

    count = 0
    for md_file in sorted(SRC_DIR.glob("*.md")):
        raw = md_file.read_text(encoding="utf-8")
        meta, body = strip_frontmatter(raw)
        title = meta.get("title", md_file.stem)
        typ = md_to_typst(body, title)
        (OUT_DIR / f"{md_file.stem}.typ").write_text(typ, encoding="utf-8")
        count += 1
    print(f"Generated {count} Typst chapter(s) in {OUT_DIR.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
