// The Tinoc Programming Book — Typst 0.15+ Sister Print Theme
// Fonts: Source Serif 4 (body) + Archivo (display/headings) + Martian Mono (code/UI)
// Palette: Pine-Jade (#145C42) on crisp paper with Swiss 0.5pt/1pt rules and ISO B5 geometry.

#let body-font = "Source Serif 4"
#let heading-font = "Archivo"
#let code-font = "Martian Mono"

#let tinoc-tokens(media: "screen") = (
  accent:       if media == "print" { rgb("#0F4733") } else { rgb("#145C42") },
  accent-tint:  if media == "print" { rgb("#F2F6F4") } else { rgb("#EDF6F2") },
  ink:          rgb("#0D0E0D"),
  muted:        if media == "print" { rgb("#454B48") } else { rgb("#525855") },
  rule:         if media == "print" { rgb("#C4CBC7") } else { rgb("#D8DFDB") },
  code-bg:      if media == "print" { rgb("#F6F8F7") } else { rgb("#F5F7F6") },
  code-head-bg: if media == "print" { rgb("#EAEFED") } else { rgb("#EAF0ED") },
  term-bg:      if media == "print" { rgb("#F2F5F3") } else { rgb("#0D0E0D") },
  term-fg:      if media == "print" { rgb("#0D0E0D") } else { rgb("#EDF2EF") },
  warn:         rgb("#B45309"),
  warn-bg:      rgb("#FEF8EC"),
  err:          rgb("#9A3412"),
  note-col:     rgb("#334155"),
  note-bg:      rgb("#F4F6F8"),
  radius:       1.5pt,
)

#let default-tokens = tinoc-tokens(media: "screen")

#let tinoc-book(
  title: "The Tinoc Programming Book",
  subtitle: "A Hands-On Guide to Tinoc (beta-v1.0-p1)",
  author: "The Tinoc Contributors",
  version: "beta-v1.0-p1",
  media: "screen",
  body,
) = {
  let t = tinoc-tokens(media: media)

  set document(title: title, author: author)

  // ISO B5 (176 x 250 mm): 136 mm text width fits ~84 chars of code cleanly
  set page(
    paper: "iso-b5",
    margin: (inside: 22mm, outside: 18mm, top: 21mm, bottom: 21mm),
    header-ascent: 35%,
    footer-descent: 35%,
    header: context {
      let pg = here().page()
      let ch-on-page = query(heading.where(level: 1)).any(h => h.location().page() == pg)
      if pg > 2 and not ch-on-page {
        let prev = query(selector(heading.where(level: 1)).before(here()))
        let ch-title = if prev.len() > 0 { prev.last().body } else { title }
        set text(font: heading-font, size: 7.4pt, fill: t.muted, tracking: 0.06em)
        if calc.even(pg) {
          grid(
            columns: (auto, 1fr),
            column-gutter: 8pt,
            align: (left, left),
            strong(text(fill: t.ink)[#counter(page).display()]),
            upper(title),
          )
        } else {
          grid(
            columns: (1fr, auto),
            column-gutter: 8pt,
            align: (right, right),
            upper(ch-title),
            strong(text(fill: t.ink)[#counter(page).display()]),
          )
        }
        v(-0.42em)
        line(length: 100%, stroke: 0.45pt + t.rule)
      }
    },
    footer: context {
      let pg = here().page()
      let ch-on-page = query(heading.where(level: 1)).any(h => h.location().page() == pg)
      if pg > 1 and ch-on-page {
        set text(font: heading-font, size: 8pt, fill: t.muted)
        align(center)[#counter(page).display()]
      }
    },
  )

  set text(
    font: body-font,
    size: 10pt,
    fill: t.ink,
    lang: "en",
  )

  set par(leading: 0.68em, justify: false, spacing: 0.92em)

  // Custom Tinoc syntax highlighting + Martian Mono
  set raw(syntaxes: "/grammars/tinoc.sublime-syntax")

  show raw.where(block: false): box.with(
    fill: t.code-bg,
    inset: (x: 2.5pt, y: 0.8pt),
    outset: (y: 1.5pt),
    radius: t.radius,
  )

  show raw.where(block: false): set text(
    font: code-font,
    size: 0.80em,
  )

  // Standalone fenced code blocks (when not wrapped in code-box)
  show raw.where(block: true): it => {
    set text(
      font: code-font,
      size: 7.5pt,
    )
    set par(leading: 0.54em)
    block(
      width: 100%,
      fill: t.code-bg,
      stroke: 0.6pt + t.rule,
      inset: (x: 8.5pt, y: 7pt),
      radius: t.radius,
      breakable: true,
      above: 0.75em,
      below: 0.85em,
      it,
    )
  }

  // Chapter openers: parse "Chapter N: Title" or "Appendix X: Title" or "N. Title"
  show heading.where(level: 1): it => {
    pagebreak(to: if media == "print" { "odd" } else { none }, weak: true)
    let raw-text = if it.body.has("text") { it.body.text } else { "" }
    let m-ch = raw-text.match(regex("^Chapter\\s+([0-9]+):\\s*(.+)$"))
    let m-app = raw-text.match(regex("^Appendix\\s+([A-Z]):\\s*(.+)$"))
    let m-num = raw-text.match(regex("^([0-9]+|[A-Z])\\.\\s*(.+)$"))
    v(0.7cm)
    block(sticky: true, width: 100%)[
      #if m-ch != none [
        #text(font: code-font, size: 7.5pt, weight: "bold", fill: t.accent, tracking: 0.1em)[■ CHAPTER]
        #v(0.1em)
        #text(font: heading-font, size: 38pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-ch.captures.at(0)]
        #v(0.15em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.35em)
        #text(font: heading-font, size: 20pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-ch.captures.at(1)]
      ] else if m-app != none [
        #text(font: code-font, size: 7.5pt, weight: "bold", fill: t.accent, tracking: 0.1em)[■ APPENDIX]
        #v(0.1em)
        #text(font: heading-font, size: 36pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-app.captures.at(0)]
        #v(0.15em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.35em)
        #text(font: heading-font, size: 20pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-app.captures.at(1)]
      ] else if m-num != none [
        #text(font: heading-font, size: 38pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-num.captures.at(0)]
        #v(0.15em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.35em)
        #text(font: heading-font, size: 20pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-num.captures.at(1)]
      ] else [
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.35em)
        #text(font: heading-font, size: 20pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#it.body]
      ]
    ]
    v(0.55cm)
  }

  // Level-2 headings with crisp Swiss hairline divider (Bun docs DNA)
  show heading.where(level: 2): it => {
    v(1.05em)
    block(sticky: true, width: 100%)[
      #set text(font: heading-font, size: 13pt, weight: "bold", fill: t.ink, tracking: -0.015em)
      #it.body
      #v(-0.25em)
      #line(length: 100%, stroke: 0.45pt + t.rule)
    ]
    v(0.25em)
  }

  show heading.where(level: 3): it => {
    v(0.75em)
    block(sticky: true)[
      #set text(font: heading-font, size: 10.6pt, weight: "bold", fill: t.accent, tracking: -0.01em)
      #it.body
    ]
    v(0.15em)
  }

  // Booktabs tables (horizontal rules only, breakable across pages)
  set table(
    stroke: (x, y) => (
      top: if y == 0 { 1.1pt + t.ink } else if y == 1 { 0.6pt + t.ink } else { none },
      bottom: 0.45pt + t.rule,
    ),
    inset: (x: 6pt, y: 4.5pt),
  )
  show table: set text(size: 8.8pt)
  show table: set par(leading: 0.54em)
  show table.cell.where(y: 0): set text(font: heading-font, weight: "bold", size: 8.3pt, tracking: 0.02em)

  // Swiss Grid Cover Page
  page(header: none, footer: none)[
    #line(length: 100%, stroke: 4pt + t.accent)
    #v(1.6cm)
    #text(font: code-font, size: 8.2pt, weight: "bold", fill: t.accent, tracking: 0.08em)[
      ■ TINOC EDITION · #upper(version)
    ]
    #v(0.6cm)
    #text(font: heading-font, size: 32pt, weight: "bold", fill: t.ink, tracking: -0.03em)[#title]
    #v(0.5cm)
    #text(font: body-font, size: 12.5pt, style: "italic", fill: t.muted)[#subtitle]
    #v(1fr)
    #line(length: 100%, stroke: 1pt + t.ink)
    #v(0.45cm)
    #grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 12pt,
      [
        #text(font: code-font, size: 6.8pt, fill: t.muted)[AUTHOR] \
        #text(font: heading-font, size: 9.2pt, weight: "bold", fill: t.ink)[#author]
      ],
      [
        #text(font: code-font, size: 6.8pt, fill: t.muted)[COMPILER] \
        #text(font: heading-font, size: 9.2pt, weight: "bold", fill: t.ink)[tinoc #version]
      ],
      [
        #text(font: code-font, size: 6.8pt, fill: t.muted)[SCOPE] \
        #text(font: heading-font, size: 9.2pt, weight: "bold", fill: t.ink)[43 Chapters · 4 Appendices]
      ],
    )
    #v(0.5cm)
  ]

  // Table of contents
  outline(title: "Contents", depth: 2, indent: 1.2em)

  body
}

// Swiss Part divider page (left-aligned, oversized Pine-Jade numeral)
#let part-page(number, title, subtitle) = {
  let t = default-tokens
  pagebreak(weak: true)
  page(header: none, footer: none)[
    #v(2.6cm)
    #text(font: code-font, size: 8.5pt, weight: "bold", fill: t.accent, tracking: 0.12em)[
      ■ PART
    ]
    #v(0.2cm)
    #text(font: heading-font, size: 60pt, weight: "bold", fill: t.accent, tracking: -0.04em)[
      #number
    ]
    #v(0.35cm)
    #line(length: 100%, stroke: 1.5pt + t.ink)
    #v(0.55cm)
    #text(font: heading-font, size: 22pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#title]
    #v(0.35cm)
    #text(font: body-font, size: 10.5pt, style: "italic", fill: t.muted)[#subtitle]
    #v(1fr)
  ]
}

// Attached code-listing block: keeps listing title + code together with a crisp header strip
#let code-box(title: none, lang: none, body) = {
  let t = default-tokens
  show raw.where(block: true): it => {
    set text(font: code-font, size: 7.5pt)
    set par(leading: 0.54em)
    it
  }
  block(
    width: 100%,
    stroke: 0.6pt + t.rule,
    radius: t.radius,
    breakable: true,
    above: 0.75em,
    below: 0.85em,
  )[
    #if title != none or lang != none [
      #block(
        width: 100%,
        fill: t.code-head-bg,
        stroke: (bottom: 0.5pt + t.rule),
        inset: (x: 8.5pt, y: 3.8pt),
        sticky: true,
      )[
        #grid(
          columns: (1fr, auto),
          column-gutter: 8pt,
          align: (left, right),
          text(font: code-font, size: 7pt, fill: t.ink)[#title],
          text(font: code-font, size: 6.5pt, weight: "bold", fill: t.accent, tracking: 0.08em)[#if lang != none and lang != "" { upper(lang) }],
        )
      ]
    ]
    #block(
      width: 100%,
      fill: t.code-bg,
      inset: (x: 8.5pt, y: 6.5pt),
      body,
    )
  ]
}

// Grayscale-safe sharp Swiss callout boxes
#let callout(label, border-col, bg-col, breakable: true, body) = {
  let t = default-tokens
  block(
    width: 100%,
    fill: bg-col,
    stroke: (left: 2.5pt + border-col, top: 0.45pt + t.rule, right: 0.45pt + t.rule, bottom: 0.45pt + t.rule),
    inset: (x: 9pt, y: 7.5pt),
    radius: 0pt,
    breakable: breakable,
    above: 0.8em,
    below: 0.9em,
  )[
    #text(font: code-font, size: 7.4pt, weight: "bold", fill: border-col, tracking: 0.08em)[#label]
    #v(0.25em)
    #body
  ]
}

#let note(body) = callout("■ NOTE", rgb("#334155"), rgb("#F4F6F8"), body)
#let pro-tip(body) = callout("◆ PRO TIP", rgb("#145C42"), rgb("#EDF6F2"), body)
#let watch-out(body) = callout("▲ WATCH OUT", rgb("#B45309"), rgb("#FEF8EC"), body)
#let try-it(body) = callout("▸ TRY IT YOURSELF", rgb("#0F4733"), rgb("#EDF6F2"), breakable: true, body)
