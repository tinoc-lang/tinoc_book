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
  term-bg:      if media == "print" { rgb("#F2F5F3") } else { rgb("#111614") },
  term-fg:      if media == "print" { rgb("#0D0E0D") } else { rgb("#EDF2EF") },
  term-head-bg: if media == "print" { rgb("#E3E9E6") } else { rgb("#1B221F") },
  warn:         rgb("#B45309"),
  warn-bg:      rgb("#FEF8EC"),
  err:          rgb("#9A3412"),
  err-bg:       rgb("#FDF3F0"),
  note-col:     rgb("#334155"),
  note-bg:      rgb("#F4F6F8"),
  radius:       1.5pt,
)

#let default-tokens = tinoc-tokens(media: "screen")
#let active-tokens = state("tinoc-tokens", default-tokens)
#let in-code-box = state("in-code-box", false)
#let in-toc = state("in-toc", false)
#let in-front-matter = state("in-front-matter", false)

// Recursively flatten any Typst content node to plain text for regex heading parsing
#let plain-text(it) = {
  if type(it) == str {
    it
  } else if type(it) == content {
    if it.has("text") {
      it.text
    } else if it.has("children") {
      it.children.map(plain-text).join("")
    } else if it.has("body") {
      plain-text(it.body)
    } else if it.func() == [ ].func() {
      " "
    } else if it.func() == [a b].children.at(1).func() {
      " "
    } else {
      ""
    }
  } else {
    ""
  }
}

#let tinoc-book(
  title: "The Tinoc Programming Book",
  subtitle: "A Hands-On Guide to Tinoc (beta-v1.0-p1)",
  author: "The Tinoc Contributors",
  version: "beta-v1.0-p1",
  media: "screen",
  body,
) = {
  let t = tinoc-tokens(media: media)
  active-tokens.update(t)

  set document(
    title: title,
    author: author,
    keywords: ("Tinoc", "systems programming", "compiler", "C11", "libtcc", "programming book"),
  )

  // ISO B5 (176 x 250 mm): 136 mm text width fits ~92 chars of 6.8pt Martian Mono cleanly
  set page(
    paper: "iso-b5",
    margin: (inside: 21mm, outside: 17mm, top: 20mm, bottom: 20mm),
    header-ascent: 35%,
    footer-descent: 35%,
    header: context {
      let pg = here().page()
      let fm = in-front-matter.get()
      let ch-on-page = query(heading.where(level: 1)).any(h => h.location().page() == pg)
      if not fm and pg > 1 and not ch-on-page {
        let prev = query(selector(heading.where(level: 1)).before(here()))
        let raw-title = if prev.len() > 0 { plain-text(prev.last().body) } else { title }
        // Truncate overly long running headers cleanly
        let short-title = if raw-title.len() > 46 {
          raw-title.slice(0, 44) + "…"
        } else {
          raw-title
        }
        set text(font: heading-font, size: 7.2pt, fill: t.muted, tracking: 0.055em)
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
            upper(short-title),
            strong(text(fill: t.ink)[#counter(page).display()]),
          )
        }
        v(-0.42em)
        line(length: 100%, stroke: 0.45pt + t.rule)
      }
    },
    footer: context {
      let pg = here().page()
      let fm = in-front-matter.get()
      let ch-on-page = query(heading.where(level: 1)).any(h => h.location().page() == pg)
      if fm {
        set text(font: heading-font, size: 7.8pt, fill: t.muted)
        align(center)[#counter(page).display("i")]
      } else if ch-on-page {
        set text(font: heading-font, size: 7.8pt, fill: t.muted)
        align(center)[#counter(page).display("1")]
      }
    },
  )

  set text(
    font: body-font,
    size: 9.8pt,
    fill: t.ink,
    lang: "en",
  )

  set par(leading: 0.65em, justify: false, spacing: 0.88em)

  // Keep compound token "I/O" together so it never splits mid-slash
  show "I/O": box

  // Custom Tinoc syntax highlighting + Martian Mono
  set raw(syntaxes: "/grammars/tinoc.sublime-syntax")

  // Inline code pills (suppressed inside TOC to keep contents clean)
  show raw.where(block: false): it => context {
    if in-toc.get() {
      set text(font: body-font, size: 0.94em)
      it
    } else {
      box(
        fill: t.code-bg,
        inset: (x: 1.8pt, y: 0.5pt),
        outset: (y: 1.1pt),
        radius: t.radius,
      )[
        #set text(font: code-font, size: 0.76em)
        #it
      ]
    }
  }

  // Standalone fenced code blocks (skips outer box when already inside #code-box or #terminal-box)
  show raw.where(block: true): it => context {
    set text(
      font: code-font,
      size: 6.75pt,
    )
    set par(leading: 0.52em)
    if in-code-box.get() {
      it
    } else {
      let line-count = it.text.split("\n").len()
      block(
        width: 100%,
        fill: t.code-bg,
        stroke: 0.55pt + t.rule,
        inset: (x: 7.5pt, y: 6pt),
        radius: t.radius,
        breakable: line-count > 22,
        above: 0.65em,
        below: 0.75em,
        it,
      )
    }
  }

  // Chapter & Appendix openers: recursively flatten content so multi-word headings always match
  show heading.where(level: 1): it => {
    pagebreak(to: if media == "print" { "odd" } else { none }, weak: true)
    let flat = plain-text(it.body).trim()
    let m-ch = flat.match(regex("^Chapter\\s+([0-9]+):\\s*(.+)$"))
    let m-app = flat.match(regex("^Appendix\\s+([A-Z]):\\s*(.+)$"))
    let m-num = flat.match(regex("^([0-9]+|[A-Z])\\.\\s*(.+)$"))
    v(0.55cm)
    block(sticky: true, width: 100%)[
      #if m-ch != none [
        #text(font: code-font, size: 7.2pt, weight: "bold", fill: t.accent, tracking: 0.1em)[■ CHAPTER]
        #v(0.08em)
        #text(font: heading-font, size: 36pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-ch.captures.at(0)]
        #v(0.12em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.32em)
        #text(font: heading-font, size: 19pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-ch.captures.at(1)]
      ] else if m-app != none [
        #text(font: code-font, size: 7.2pt, weight: "bold", fill: t.accent, tracking: 0.1em)[■ APPENDIX]
        #v(0.08em)
        #text(font: heading-font, size: 34pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-app.captures.at(0)]
        #v(0.12em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.32em)
        #text(font: heading-font, size: 19pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-app.captures.at(1)]
      ] else if m-num != none [
        #text(font: heading-font, size: 36pt, weight: "bold", fill: t.accent, tracking: -0.04em)[#m-num.captures.at(0)]
        #v(0.12em)
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.32em)
        #text(font: heading-font, size: 19pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#m-num.captures.at(1)]
      ] else [
        #line(length: 100%, stroke: 1.1pt + t.ink)
        #v(0.32em)
        #text(font: heading-font, size: 19pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#it.body]
      ]
    ]
    v(0.45cm)
  }

  // Level-2 headings with crisp Swiss hairline divider
  show heading.where(level: 2): it => {
    v(0.95em)
    block(sticky: true, width: 100%)[
      #set text(font: heading-font, size: 12.6pt, weight: "bold", fill: t.ink, tracking: -0.015em)
      #it.body
      #v(-0.26em)
      #line(length: 100%, stroke: 0.45pt + t.rule)
    ]
    v(0.22em)
  }

  show heading.where(level: 3): it => {
    v(0.7em)
    block(sticky: true)[
      #set text(font: heading-font, size: 10.2pt, weight: "bold", fill: t.accent, tracking: -0.01em)
      #it.body
    ]
    v(0.12em)
  }

  // Booktabs tables (horizontal rules only, tighter inline code so wide tables never overflow)
  set table(
    stroke: (x, y) => (
      top: if y == 0 { 1.1pt + t.ink } else if y == 1 { 0.6pt + t.ink } else { none },
      bottom: 0.45pt + t.rule,
    ),
    inset: (x: 5pt, y: 4pt),
  )
  show table: it => {
    set text(size: 8.1pt)
    set par(leading: 0.5em)
    show raw.where(block: false): r => box(
      fill: t.code-bg,
      inset: (x: 1.2pt, y: 0.3pt),
      outset: (y: 0.8pt),
      radius: 1pt,
    )[
      #set text(font: code-font, size: 0.72em)
      #r
    ]
    it
  }
  show table.cell.where(y: 0): set text(font: heading-font, weight: "bold", size: 7.9pt, tracking: 0.02em)

  // Swiss Grid Cover Page (balanced title + subtle geometric Pine-Jade motif)
  page(header: none, footer: none)[
    #line(length: 100%, stroke: 4pt + t.accent)
    #v(1.4cm)
    #grid(
      columns: (1fr, auto),
      align: (left + horizon, right + horizon),
      text(font: code-font, size: 8pt, weight: "bold", fill: t.accent, tracking: 0.09em)[
        ■ TINOC EDITION · #upper(version)
      ],
      box(
        width: 14pt,
        height: 14pt,
        fill: t.accent,
        radius: 1.5pt,
      ),
    )
    #v(0.85cm)
    #text(font: heading-font, size: 31pt, weight: "bold", fill: t.ink, tracking: -0.03em, )[
      #set par(leading: 0.55em)
      The Tinoc \
      Programming Book
    ]
    #v(0.55cm)
    #text(font: body-font, size: 12pt, style: "italic", fill: t.muted)[#subtitle]
    #v(1.6cm)
    // Subtle geometric Swiss dot/bar motif
    #grid(
      columns: (28pt, 28pt, 28pt, 28pt, 1fr),
      column-gutter: 6pt,
      rect(width: 100%, height: 4pt, fill: t.accent),
      rect(width: 100%, height: 4pt, fill: t.accent.lighten(35%)),
      rect(width: 100%, height: 4pt, fill: t.accent.lighten(60%)),
      rect(width: 100%, height: 4pt, fill: t.rule),
      [],
    )
    #v(1fr)
    #line(length: 100%, stroke: 1pt + t.ink)
    #v(0.45cm)
    #grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 12pt,
      [
        #text(font: code-font, size: 6.6pt, fill: t.muted)[AUTHOR] \
        #text(font: heading-font, size: 9pt, weight: "bold", fill: t.ink)[#author]
      ],
      [
        #text(font: code-font, size: 6.6pt, fill: t.muted)[COMPILER] \
        #text(font: heading-font, size: 9pt, weight: "bold", fill: t.ink)[tinoc #version]
      ],
      [
        #text(font: code-font, size: 6.6pt, fill: t.muted)[SCOPE] \
        #text(font: heading-font, size: 9pt, weight: "bold", fill: t.ink)[43 Chapters · 4 Appendices]
      ],
    )
    #v(0.5cm)
  ]

  // Front matter uses Roman numerals (i, ii, iii...)
  in-front-matter.update(true)
  counter(page).update(1)

  // Inside Title & Copyright / Edition Page
  page(header: none)[
    #v(2.8cm)
    #text(font: heading-font, size: 22pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#title]
    #v(0.35em)
    #text(font: body-font, size: 11pt, style: "italic", fill: t.muted)[#subtitle]
    #v(1.2cm)
    #line(length: 40%, stroke: 1.5pt + t.accent)
    #v(1fr)
    #set text(font: body-font, size: 8.6pt, fill: t.muted)
    #set par(leading: 0.6em, spacing: 0.7em)
    *Edition:* #version (ISO B5 · 176 × 250 mm) \
    *Author:* #author \
    *License:* Dual-licensed under Apache-2.0 or MIT. You may use, copy, and share this book under either license. \
    *Typesetting:* Compiled with Typst 0.15. Body set in Source Serif 4, headings in Archivo, code in Martian Mono. \
    *Verification:* Every listing is a real `.tnc` file tested against #raw("tinoc " + version) with built-in libtcc JIT. \
    *Source & Updates:* #link("https://github.com/tinoc-lang/tinoc_book")[github.com/tinoc-lang/tinoc_book]
    #v(0.6cm)
  ]

  // Compact, pill-free Table of Contents (level 1 only keeps it crisp to ~2–3 pages)
  in-toc.update(true)
  {
    show outline.entry.where(level: 1): it => {
      v(0.28em, weak: true)
      strong(text(font: heading-font, size: 9pt, fill: t.ink)[#it])
    }
    show outline.entry.where(level: 2): it => {
      set text(font: body-font, size: 8.2pt, fill: t.muted)
      it
    }
    outline(title: "Contents", depth: 1, indent: 1.2em)
  }
  in-toc.update(false)

  pagebreak(to: if media == "print" { "odd" } else { none }, weak: true)
  in-front-matter.update(false)
  counter(page).update(1)

  body
}

// Swiss Part divider page (left-aligned, oversized Pine-Jade numeral)
#let part-page(number, title, subtitle, chapters: ()) = {
  pagebreak(to: "odd", weak: true)
  context {
    let t = active-tokens.get()
    page(header: none, footer: none)[
      #v(2.2cm)
      #text(font: code-font, size: 8.5pt, weight: "bold", fill: t.accent, tracking: 0.12em)[
        ■ PART
      ]
      #v(0.18cm)
      #text(font: heading-font, size: 58pt, weight: "bold", fill: t.accent, tracking: -0.04em)[
        #number
      ]
      #v(0.3cm)
      #line(length: 100%, stroke: 1.5pt + t.ink)
      #v(0.5cm)
      #text(font: heading-font, size: 22pt, weight: "bold", fill: t.ink, tracking: -0.02em)[#title]
      #v(0.3cm)
      #text(font: body-font, size: 10.2pt, style: "italic", fill: t.muted)[#subtitle]
      #if chapters.len() > 0 [
        #v(1.2cm)
        #text(font: code-font, size: 6.8pt, weight: "bold", fill: t.muted, tracking: 0.1em)[IN THIS PART]
        #v(0.35em)
        #for item in chapters [
          #block(above: 0.25em, below: 0.25em)[
            #text(font: body-font, size: 9pt, fill: t.ink)[#item]
          ]
        ]
      ]
      #v(1fr)
    ]
  }
}

// Attached code-listing block: keeps listing title + code together with ZERO double border
#let code-box(title: none, lang: none, breakable: auto, body) = {
  context {
    let t = active-tokens.get()
    in-code-box.update(true)
    show raw.where(block: true): it => {
      set text(font: code-font, size: 6.75pt)
      set par(leading: 0.52em)
      it
    }
    let is-brk = if breakable == auto { false } else { breakable }
    block(
      width: 100%,
      stroke: 0.55pt + t.rule,
      radius: t.radius,
      breakable: is-brk,
      above: 0.68em,
      below: 0.78em,
    )[
      #if title != none or lang != none [
        #block(
          width: 100%,
          fill: t.code-head-bg,
          stroke: (bottom: 0.5pt + t.rule),
          inset: (x: 8pt, y: 3.6pt),
          sticky: true,
        )[
          #grid(
            columns: (1fr, auto),
            column-gutter: 8pt,
            align: (left, right),
            text(font: code-font, size: 6.6pt, fill: t.ink)[#title],
            text(font: code-font, size: 6.2pt, weight: "bold", fill: t.accent, tracking: 0.08em)[#if lang != none and lang != "" { upper(lang) }],
          )
        ]
      ]
      #block(
        width: 100%,
        fill: t.code-bg,
        inset: (x: 7.5pt, y: 5.8pt),
        body,
      )
    ]
    in-code-box.update(false)
  }
}

// Dedicated terminal output / compiler diagnostic block (binds label + output together)
#let terminal-box(title: "OUTPUT", is-error: false, breakable: false, body) = {
  context {
    let t = active-tokens.get()
    let border = if is-error { t.err } else { t.accent }
    let bg = if is-error { t.err-bg } else { t.term-bg }
    let fg = if is-error { t.ink } else { t.term-fg }
    let head-bg = if is-error { rgb("#F6E3DD") } else { t.term-head-bg }
    in-code-box.update(true)
    show raw.where(block: true): it => {
      set text(font: code-font, size: 6.6pt, fill: fg)
      set par(leading: 0.5em)
      it
    }
    block(
      width: 100%,
      stroke: (left: 2.2pt + border, top: 0.5pt + t.rule, right: 0.5pt + t.rule, bottom: 0.5pt + t.rule),
      radius: t.radius,
      breakable: breakable,
      above: 0.6em,
      below: 0.72em,
    )[
      #block(
        width: 100%,
        fill: head-bg,
        stroke: (bottom: 0.45pt + t.rule),
        inset: (x: 7.5pt, y: 3pt),
        sticky: true,
      )[
        #text(font: code-font, size: 6.3pt, weight: "bold", fill: if is-error { t.err } else { fg }, tracking: 0.08em)[#upper(title)]
      ]
      #block(
        width: 100%,
        fill: bg,
        inset: (x: 7.5pt, y: 5.2pt),
        body,
      )
    ]
    in-code-box.update(false)
  }
}

// Grayscale-safe sharp Swiss callout boxes with sticky headers (never orphan empty header strips)
#let callout(label, border-col, bg-col, breakable: false, body) = {
  context {
    let t = active-tokens.get()
    block(
      width: 100%,
      fill: bg-col,
      stroke: (left: 2.5pt + border-col, top: 0.45pt + t.rule, right: 0.45pt + t.rule, bottom: 0.45pt + t.rule),
      inset: (x: 8.5pt, y: 6.8pt),
      radius: 0pt,
      breakable: breakable,
      above: 0.75em,
      below: 0.85em,
    )[
      #block(sticky: true, below: 0.25em)[
        #text(font: code-font, size: 7pt, weight: "bold", fill: border-col, tracking: 0.08em)[#label]
      ]
      #body
    ]
  }
}

#let note(body) = callout("■ NOTE", rgb("#334155"), rgb("#F4F6F8"), breakable: false, body)
#let pro-tip(body) = callout("◆ PRO TIP", rgb("#145C42"), rgb("#EDF6F2"), breakable: false, body)
#let watch-out(body) = callout("▲ WATCH OUT", rgb("#B45309"), rgb("#FEF8EC"), breakable: false, body)
#let try-it(body) = callout("▸ TRY IT YOURSELF", rgb("#0F4733"), rgb("#EDF6F2"), breakable: true, body)

// Closing Colophon page (back matter)
#let colophon-page(version: "beta-v1.0-p1") = {
  page(header: none, footer: none)[
    #v(1fr)
    #line(length: 100%, stroke: 1.1pt + rgb("#0D0E0D"))
    #v(0.5cm)
    #text(font: code-font, size: 7.4pt, weight: "bold", fill: rgb("#145C42"), tracking: 0.1em)[■ COLOPHON]
    #v(0.35cm)
    #set text(font: body-font, size: 9pt, fill: rgb("#454B48"))
    #set par(leading: 0.62em, spacing: 0.8em)
    This book was typeset with *Typst 0.15* on ISO B5 paper (176 × 250 mm).
    Body text is set in *Source Serif 4*, headings and display numerals in *Archivo*,
    and code listings in *Martian Mono*.

    Every Tinoc program and terminal output in this edition (#version) was compiled
    and verified with the real `tinoc` compiler and its built-in `libtcc` JIT engine.

    Dual-licensed under Apache-2.0 or MIT. Source code, errata, and the latest PDF
    and web editions are available at:
    #link("https://github.com/tinoc-lang/tinoc_book")[github.com/tinoc-lang/tinoc_book]
    #v(0.6cm)
    #line(length: 100%, stroke: 0.45pt + rgb("#C4CBC7"))
    #v(0.3cm)
    #text(font: code-font, size: 6.8pt, fill: rgb("#525855"))[THE TINOC PROGRAMMING BOOK · #upper(version)]
  ]
}
