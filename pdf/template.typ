// The Tinoc Programming Book — Typst 0.15+ Template
// Fonts: Newsreader (serif body) + Bricolage Grotesque (headings) + Cascadia Code (code)
// Verified against Google Fonts variable TTF family names in Typst 0.15.1 (`typst fonts --font-path pdf/fonts`).

#let body-font = "Newsreader 16pt"
#let heading-font = "Bricolage Grotesque 96pt"
#let code-font = "Cascadia Code"

#let accent = rgb("#0f766e")
#let accent-soft = rgb("#e6f4f1")
#let ink = rgb("#1f2937")
#let muted = rgb("#6b7280")
#let code-bg = rgb("#f6f8fa")
#let code-border = rgb("#d8dee4")

#let tinoc-book(
  title: "The Tinoc Programming Book",
  subtitle: "A Hands-On Guide to Tinoc (beta-v1.0-p1)",
  author: "The Tinoc Contributors",
  version: "beta-v1.0-p1",
  body,
) = {
  set document(title: title, author: author)

  set page(
    paper: "a5",
    margin: (inside: 19mm, outside: 16mm, top: 21mm, bottom: 21mm),
    header-ascent: 35%,
    footer-descent: 35%,
    header: context {
      if counter(page).get().first() > 2 {
        set text(font: heading-font, size: 7.8pt, fill: muted)
        grid(
          columns: (1fr, auto),
          align: (left, right),
          [#title],
          [#version],
        )
        v(-0.4em)
        line(length: 100%, stroke: 0.4pt + code-border)
      }
    },
    footer: context {
      if counter(page).get().first() > 1 {
        set text(font: heading-font, size: 8.5pt, fill: muted)
        align(center)[#counter(page).display()]
      }
    },
  )

  set text(
    font: body-font,
    size: 10pt,
    fill: ink,
    lang: "en",
  )

  set par(leading: 0.68em, justify: false, spacing: 0.95em)

  // Custom Tinoc syntax highlighting + Cascadia Code
  set raw(syntaxes: "/grammars/tinoc.sublime-syntax")

  show raw.where(block: false): box.with(
    fill: code-bg,
    inset: (x: 2.5pt, y: 0.8pt),
    outset: (y: 1.5pt),
    radius: 2.5pt,
  )

  show raw.where(block: false): set text(
    font: code-font,
    size: 0.84em,
    features: (zero: 1),
  )

  // Breakable code blocks so long listings flow cleanly across pages with zero overflow
  show raw.where(block: true): it => {
    set text(
      font: code-font,
      size: 7.7pt,
      features: (zero: 1),
    )
    set par(leading: 0.56em)
    block(
      width: 100%,
      fill: code-bg,
      stroke: 0.6pt + code-border,
      inset: (x: 8pt, y: 7pt),
      radius: 4pt,
      breakable: true,
      above: 0.8em,
      below: 0.9em,
      it,
    )
  }

  // Headings in Bricolage Grotesque (sticky prevents orphaned headings at page bottom)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(1.1em)
    block(sticky: true)[
      #set text(font: heading-font, size: 18.5pt, weight: "bold", fill: accent)
      #it
    ]
    v(0.5em)
  }

  show heading.where(level: 2): it => {
    v(1.0em)
    block(sticky: true)[
      #set text(font: heading-font, size: 12.8pt, weight: "bold", fill: ink)
      #it
    ]
    v(0.25em)
  }

  show heading.where(level: 3): it => {
    v(0.75em)
    block(sticky: true)[
      #set text(font: heading-font, size: 10.6pt, weight: "semibold", fill: accent)
      #it
    ]
    v(0.15em)
  }

  // Booktabs tables (horizontal rules only, breakable across pages)
  set table(
    stroke: (x, y) => (
      top: if y == 0 { 1.2pt + ink } else if y == 1 { 0.6pt + ink } else { none },
      bottom: 0.4pt + code-border,
    ),
    inset: (x: 6pt, y: 4.5pt),
  )
  show table: set text(size: 8.9pt)
  show table: set par(leading: 0.54em)
  show table.cell.where(y: 0): set text(font: heading-font, weight: "bold", size: 8.5pt)

  // Cover page
  page(header: none, footer: none)[
    #v(2.5cm)
    #text(font: heading-font, size: 10pt, weight: "bold", fill: accent, tracking: 0.12em)[
      TINOC EDITION #upper(version)
    ]
    #v(0.6cm)
    #text(font: heading-font, size: 28pt, weight: "extrabold", fill: ink)[#title]
    #v(0.4cm)
    #text(font: body-font, size: 13pt, style: "italic", fill: muted)[#subtitle]
    #v(1fr)
    #line(length: 40%, stroke: 1.5pt + accent)
    #v(0.4cm)
    #text(font: heading-font, size: 10pt, fill: ink)[#author]
  ]

  // Table of contents
  outline(title: "Contents", depth: 2, indent: 1.2em)

  body
}

// Part divider page (Go Book style)
#let part-page(number, title, subtitle) = {
  pagebreak(weak: true)
  page(header: none, footer: none)[
    #v(1fr)
    #align(center)[
      #text(font: heading-font, size: 11pt, weight: "bold", fill: accent, tracking: 0.14em)[
        PART #number
      ]
      #v(0.5cm)
      #text(font: heading-font, size: 22pt, weight: "bold", fill: ink)[#title]
      #v(0.4cm)
      #text(font: body-font, size: 10.5pt, style: "italic", fill: muted)[#subtitle]
    ]
    #v(1.3fr)
  ]
}

// Pedagogical callout boxes (Go Book + Beej clean style, breakable so they never overflow)
#let callout(label, border-col, bg-col, breakable: true, body) = block(
  width: 100%,
  fill: bg-col,
  stroke: (left: 3pt + border-col, rest: 0.5pt + border-col.lighten(60%)),
  inset: (x: 9pt, y: 7.5pt),
  radius: 3pt,
  breakable: breakable,
  above: 0.8em,
  below: 0.9em,
)[
  #text(font: heading-font, size: 8.8pt, weight: "bold", fill: border-col)[#label]
  #v(0.2em)
  #body
]

#let note(body) = callout("Note", rgb("#0284c7"), rgb("#f0f9ff"), body)
#let pro-tip(body) = callout("Pro Tip", rgb("#059669"), rgb("#ecfdf5"), body)
#let watch-out(body) = callout("Watch Out", rgb("#d97706"), rgb("#fffbeb"), body)
#let try-it(body) = callout("Try It Yourself", rgb("#0f766e"), rgb("#f0fdfa"), breakable: true, body)
