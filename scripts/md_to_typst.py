#!/usr/bin/env python3
"""Convert canonical chapters/*.md into pdf/generated/*.typ for Typst 0.15+ builds."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "chapters"
OUT_DIR = ROOT / "pdf" / "generated"

LISTING_RE = re.compile(r"^\*\*Listing\s+[^*]+\*\*\s*$")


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


def split_md_table_row(line: str) -> list[str]:
    """Split a GFM table row on unescaped `|` outside inline code spans."""
    s = line.strip()
    if s.startswith("|"):
        s = s[1:]
    if s.endswith("|") and not s.endswith("\\|"):
        s = s[:-1]

    cells: list[str] = []
    buf: list[str] = []
    in_code = False
    i = 0
    n = len(s)
    while i < n:
        ch = s[i]
        if ch == "\\" and i + 1 < n and s[i + 1] == "|":
            buf.append("|")
            i += 2
            continue
        if ch == "`":
            in_code = not in_code
            buf.append(ch)
            i += 1
            continue
        if ch == "|" and not in_code:
            cells.append("".join(buf).strip())
            buf = []
            i += 1
            continue
        buf.append(ch)
        i += 1
    cells.append("".join(buf).strip())
    return cells


def escape_typst_inline(text: str) -> str:
    # 1. Protect inline code spans first so markdown transforms never touch code.
    code_spans: list[str] = []

    def hold_code(m: re.Match) -> str:
        idx = len(code_spans)
        code_spans.append(m.group(0))
        return f"\x00CODE{idx}\x00"

    protected = re.sub(r"`[^`]+`", hold_code, text)

    # 2. Convert internal chapter links [Chapter 8](./08-foo.md) -> **Chapter 8** in print PDF.
    protected = re.sub(r"\*\*\[([^\]]+)\]\(\./[a-z0-9-]+\.md\)\*\*", r"**\1**", protected)
    protected = re.sub(r"\[([^\]]+)\]\(\./[a-z0-9-]+\.md\)", r"**\1**", protected)

    # 3. Protect external links [Text](https://...) -> #link("https://...")[Text]
    ext_links: list[str] = []

    def hold_link(m: re.Match) -> str:
        idx = len(ext_links)
        label = m.group(1)
        url = m.group(2)
        ext_links.append(f'#link("{url}")[{label}]')
        return f"\x00LINK{idx}\x00"

    protected = re.sub(r"\[([^\]]+)\]\((https?://[^)]+)\)", hold_link, protected)

    # 4. Escape Typst special characters (including literal underscores in snake_case prose)
    protected = protected.replace("\\", "\\\\")
    protected = protected.replace("#", "\\#").replace("$", "\\$").replace("@", "\\@")
    protected = protected.replace("<", "\\<").replace(">", "\\>")
    protected = protected.replace("_", "\\_")

    # 5. Convert Markdown **bold** -> Typst *bold* and *italic* -> Typst _italic_
    #    Protect bold spans first so single-* italic pass does not touch them.
    bold_spans: list[str] = []

    def hold_bold(m: re.Match) -> str:
        idx = len(bold_spans)
        bold_spans.append(f"*{m.group(1)}*")
        return f"\x00BOLD{idx}\x00"

    def hold_bold_italic(m: re.Match) -> str:
        idx = len(bold_spans)
        bold_spans.append(f"*_{m.group(1)}_*")
        return f"\x00BOLD{idx}\x00"

    protected = re.sub(r"\*\*\*([^*\n]+)\*\*\*", hold_bold_italic, protected)
    protected = re.sub(r"\*\*([^*]+)\*\*", hold_bold, protected)
    protected = re.sub(r"(?<!\*)\*([^*\n]+)\*(?!\*)", r"_\1_", protected)

    for idx, b in enumerate(bold_spans):
        protected = protected.replace(f"\x00BOLD{idx}\x00", b)
    for idx, link_expr in enumerate(ext_links):
        protected = protected.replace(f"\x00LINK{idx}\x00", link_expr)
    for idx, span in enumerate(code_spans):
        protected = protected.replace(f"\x00CODE{idx}\x00", span)
    return protected


def typst_string(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def emit_numbered_run(items: list[tuple[int, str]], out: list[str]) -> None:
    """Emit a contiguous numbered list, preserving start number > 1 in Typst."""
    if not items:
        return
    start_num = items[0][0]
    if start_num == 1:
        for _, text in items:
            out.append(f"+ {escape_typst_inline(text)}")
    else:
        out.append(f"#enum(start: {start_num},")
        for _, text in items:
            out.append(f"  [{escape_typst_inline(text)}],")
        out.append(")")


def md_to_typst(md_text: str, title: str) -> str:
    lines = md_text.splitlines()
    out: list[str] = [
        '#import "../template.typ": code-box, note, pro-tip, watch-out, try-it',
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

        if re.match(r"^\s*---\s*$", line):
            out.append("#line(length: 100%, stroke: 0.5pt + luma(215))")
            out.append("")
            i += 1
            continue

        # Bind **Listing X.Y: ...** directly onto the following fenced code block
        if LISTING_RE.match(line.strip()):
            look = i + 1
            while look < n and lines[look].strip() == "":
                look += 1
            if look < n and lines[look].startswith("```"):
                caption_raw = line.strip()[2:-2].strip()
                caption_clean = caption_raw.replace("`", "")
                lang = lines[look][3:].strip().split()[0] if len(lines[look]) > 3 else ""
                code_lines: list[str] = []
                i = look + 1
                while i < n and not lines[i].startswith("```"):
                    code_lines.append(lines[i])
                    i += 1
                i += 1
                out.append(
                    f"#code-box(title: {typst_string(caption_clean)}, lang: {typst_string(lang)})["
                )
                out.append(f"```{lang}")
                out.extend(code_lines)
                out.append("```")
                out.append("]")
                out.append("")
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
            rendered: list[str] = []
            j = 0
            bn = len(body_lines)
            while j < bn:
                bl = body_lines[j]
                if bl.startswith("### "):
                    rendered.append(f"*{escape_typst_inline(bl[4:])}*")
                    j += 1
                elif bl.startswith("- "):
                    rendered.append(f"- {escape_typst_inline(bl[2:])}")
                    j += 1
                elif re.match(r"^(\d+)\.\s+", bl):
                    run: list[tuple[int, str]] = []
                    while j < bn:
                        m_num = re.match(r"^(\d+)\.\s+(.*)$", body_lines[j])
                        if not m_num:
                            break
                        run.append((int(m_num.group(1)), m_num.group(2)))
                        j += 1
                    emit_numbered_run(run, rendered)
                else:
                    rendered.append(escape_typst_inline(bl))
                    j += 1
            out.append(f"#{kind}[")
            out.extend(rendered)
            out.append("]")
            out.append("")
            continue

        # Graceful fallback if any Markdown blockquote (> ...) appears
        if line.startswith("> "):
            bq_lines = []
            while i < n and lines[i].startswith("> "):
                bq_lines.append(lines[i][2:])
                i += 1
            joined = " ".join(bq_lines)
            m_bq = re.match(r"^\*\*(Note|Tip|Pro Tip|Watch Out):\*\*\s*(.*)$", joined)
            if m_bq:
                kind = {
                    "Note": "note",
                    "Tip": "pro-tip",
                    "Pro Tip": "pro-tip",
                    "Watch Out": "watch-out",
                }[m_bq.group(1)]
                out.append(f"#{kind}[")
                out.append(escape_typst_inline(m_bq.group(2)))
                out.append("]")
            else:
                out.append("#quote(block: true)[")
                out.append(escape_typst_inline(joined))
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
                rows.append(split_md_table_row(lines[i]))
                i += 1
            if len(rows) >= 2:
                header = rows[0]
                body = rows[2:]
                cols = len(header)
                out.append(f"#table(columns: {cols},")
                out.append("  table.header(")
                for cell in header:
                    out.append(f"    [{escape_typst_inline(cell)}],")
                out.append("  ),")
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
        if re.match(r"^(\d+)\.\s+", line):
            run = []
            while i < n:
                m_num = re.match(r"^(\d+)\.\s+(.*)$", lines[i])
                if not m_num:
                    break
                run.append((int(m_num.group(1)), m_num.group(2)))
                i += 1
            emit_numbered_run(run, out)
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
