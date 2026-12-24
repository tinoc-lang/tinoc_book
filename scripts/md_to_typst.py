#!/usr/bin/env python3
"""Convert canonical chapters/*.md into pdf/generated/*.typ for Typst 0.15+ builds."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "chapters"
OUT_DIR = ROOT / "pdf" / "generated"

LISTING_RE = re.compile(r"^\*\*Listing\s+[^*]+\*\*\s*$")
LEAD_TERM_RE = re.compile(
    r"^\*\*(Exact\s+terminal\s+output|Terminal\s+output|Expected\s+output|Output|Compiler\s+error|Example\s+output|Error\s+output):?\*\*:?\s*$",
    re.I,
)
WEB_NAV_RE = re.compile(r"^\[Previous:[^\]]+\]\([^)]+\)\s*\|\s*\[Next:[^\]]+\]\([^)]+\)\s*$")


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


def chapter_label_for_stem(stem: str) -> str | None:
    m_ch = re.match(r"^(\d+)-", stem)
    if m_ch:
        return f"ch-{int(m_ch.group(1)):02d}"
    m_app = re.match(r"^appendix-([a-z])-", stem)
    if m_app:
        return f"app-{m_app.group(1)}"
    return None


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


def add_code_break_points(code_span: str) -> str:
    """Allow long unbreakable dotted/slashed inline code spans inside tables to wrap cleanly."""
    if len(code_span) < 18:
        return code_span
    inner = code_span[1:-1]
    # Insert zero-width space after '.', '/', or '|' when surrounded by non-space
    inner = re.sub(r"([./|])(?=[A-Za-z0-9_<])", "\\1\u200b", inner)
    return f"`{inner}`"


def escape_typst_inline(text: str, in_table: bool = False) -> str:
    # 1. Protect inline code spans first so markdown transforms never touch code.
    code_spans: list[str] = []

    def hold_code(m: re.Match) -> str:
        idx = len(code_spans)
        span = m.group(0)
        if in_table:
            span = add_code_break_points(span)
        code_spans.append(span)
        return f"\x00CODE{idx}\x00"

    protected = re.sub(r"`[^`]+`", hold_code, text)

    # 2. Convert internal chapter links [Chapter 8](./08-foo.md) -> clickable Typst PDF links!
    int_links: list[str] = []

    def hold_internal_link(m: re.Match) -> str:
        bold = m.group(1) == "**"
        label = m.group(2)
        target_stem = m.group(3)
        lbl = chapter_label_for_stem(target_stem)
        idx = len(int_links)
        if lbl:
            inner = f"*{label}*" if bold else label
            int_links.append(f"#link(<{lbl}>)[{inner}]")
        else:
            int_links.append(f"*{label}*" if bold else label)
        return f"\x00ILINK{idx}\x00"

    protected = re.sub(
        r"(\*\*|)\[([^\]]+)\]\(\./([a-z0-9-]+)\.md(?:#[^)]*)?\)\1",
        hold_internal_link,
        protected,
    )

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
    for idx, link_expr in enumerate(int_links):
        protected = protected.replace(f"\x00ILINK{idx}\x00", link_expr)
    for idx, link_expr in enumerate(ext_links):
        protected = protected.replace(f"\x00LINK{idx}\x00", link_expr)
    for idx, span in enumerate(code_spans):
        protected = protected.replace(f"\x00CODE{idx}\x00", span)
    return protected


def typst_string(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def wrap_long_output_lines(code_lines: list[str], max_len: int = 86) -> list[str]:
    """Soft-wrap overly long unbreakable output lines (e.g. compact JSON) so they never overflow ISO B5 margins."""
    out: list[str] = []
    for ln in code_lines:
        if len(ln) <= max_len or " " in ln.strip()[:max_len]:
            out.append(ln)
            continue
        # Hard-wrap compact unspaced tokens cleanly at commas/braces/brackets or max_len
        cur = ln
        while len(cur) > max_len:
            cut = cur.rfind(",", 40, max_len)
            if cut == -1:
                cut = cur.rfind("}", 40, max_len)
            if cut == -1:
                cut = cur.rfind("/", 40, max_len)
            if cut == -1:
                cut = max_len - 1
            out.append(cur[: cut + 1])
            cur = "  " + cur[cut + 1 :]
        out.append(cur)
    return out


def compute_table_columns(header: list[str], body: list[list[str]]) -> str:
    """Compute proportional fractional column widths based on content length."""
    cols = len(header)
    if cols <= 1:
        return str(cols)
    weights: list[float] = []
    for c in range(cols):
        lens = [len(re.sub(r"[`*]", "", header[c]))]
        for row in body:
            if c < len(row):
                lens.append(len(re.sub(r"[`*]", "", row[c])))
        # Blend max and average length so short label columns stay tight
        avg_l = sum(lens) / max(1, len(lens))
        max_l = max(lens)
        w = max(8.0, min(60.0, 0.45 * avg_l + 0.55 * max_l))
        weights.append(round(w, 1))
    total = sum(weights)
    fracs = [f"{round(w / total * cols, 2)}fr" for w in weights]
    return "(" + ", ".join(fracs) + ")"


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


def md_to_typst(md_text: str, title: str, stem: str) -> str:
    lbl = chapter_label_for_stem(stem)
    lbl_suffix = f" <{lbl}>" if lbl else ""
    lines = md_text.splitlines()
    out: list[str] = [
        '#import "../template.typ": code-box, terminal-box, note, pro-tip, watch-out, try-it',
        "",
        f"= {escape_typst_inline(title)}{lbl_suffix}",
        "",
    ]
    i = 0
    n = len(lines)

    while i < n:
        line = lines[i]

        if line.startswith("# "):
            i += 1
            continue

        # Strip web-only Previous/Next navigation lines from print PDF
        if WEB_NAV_RE.match(line.strip()):
            i += 1
            continue

        if re.match(r"^\s*---\s*$", line):
            out.append("#line(length: 100%, stroke: 0.45pt + rgb(\"#C4CBC7\"))")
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
                brk = "true" if len(code_lines) > 28 else "false"
                out.append(
                    f"#code-box(title: {typst_string(caption_clean)}, lang: {typst_string(lang)}, breakable: {brk})["
                )
                out.append(f"```{lang}")
                out.extend(code_lines)
                out.append("```")
                out.append("]")
                out.append("")
                continue

        # Bind **Compiler error:** / **Exact terminal output:** directly onto following code block
        m_term = LEAD_TERM_RE.match(line.strip())
        if m_term:
            look = i + 1
            while look < n and lines[look].strip() == "":
                look += 1
            if look < n and lines[look].startswith("```"):
                label_txt = m_term.group(1).strip()
                is_err = "error" in label_txt.lower()
                lang = lines[look][3:].strip().split()[0] if len(lines[look]) > 3 else ""
                code_lines = []
                i = look + 1
                while i < n and not lines[i].startswith("```"):
                    code_lines.append(lines[i])
                    i += 1
                i += 1
                code_lines = wrap_long_output_lines(code_lines, max_len=86)
                brk = "true" if len(code_lines) > 26 else "false"
                out.append(
                    f"#terminal-box(title: {typst_string(label_txt)}, is-error: {'true' if is_err else 'false'}, breakable: {brk})["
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
            if lang in ("text", "plain", "plaintext", "output", ""):
                code_lines = wrap_long_output_lines(code_lines, max_len=86)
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
                col_spec = compute_table_columns(header, body)
                keep_together = len(body) <= 10
                if keep_together:
                    out.append("#block(breakable: false, width: 100%)[")
                out.append(f"#table(columns: {col_spec},")
                out.append("  table.header(")
                for cell in header:
                    out.append(f"    [{escape_typst_inline(cell, in_table=True)}],")
                out.append("  ),")
                for row in body:
                    for cell in row:
                        out.append(f"  [{escape_typst_inline(cell, in_table=True)}],")
                out.append(")")
                if keep_together:
                    out.append("]")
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
        typ = md_to_typst(body, title, md_file.stem)
        (OUT_DIR / f"{md_file.stem}.typ").write_text(typ, encoding="utf-8")
        count += 1
    print(f"Generated {count} Typst chapter(s) in {OUT_DIR.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
