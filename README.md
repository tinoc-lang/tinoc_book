# The Tinoc Programming Book

A hands-on book for learning **Tinoc** (`beta-v1.0-p1` -> `v1.0-p1`), written for both complete beginners and experienced programmers.

Every code example in this book is a real `.tnc` file under `code/`, compiled and tested against the real Tinoc compiler.

## Book Progress (7 Parts, 35 Chapters + 4 Appendices)

- **Part I: Getting Started and First Programs (Chapters 1–5)** — Complete
- **Part II: Control Flow and Procedures (Chapters 6–10)** — Complete
- **Part III: Compound Data and Text (Chapters 11–15)** — Complete
- **Part IV: Pointers, Safety, and Error Handling (Chapters 16–20)** — Complete
- **Part V: Generics, Compile-Time Code, and Allocators (Chapters 21–25)** — Complete
- **Part VI: Projects, Standard Library, Tooling, and C Interop (Chapters 26–30)** — Complete
- **Part VII: Real Projects and the Tinoc Roadmap (Chapters 31–35)** — Coming next
- **Appendices A–D: Complete Language, Stdlib, CLI/`tinoc.tncc`, and Migration Reference** — Planned

## Repo Layout

- `chapters/` — Source Markdown files for all 35 chapters + 4 appendices.
- `code/` — Real, runnable `.tnc` files for every listing in the book.
- `grammars/` — Syntax highlighting grammars for Tinoc (`tinoc.tmLanguage.json` for web/VS Code and `tinoc.sublime-syntax` for Typst PDF).
- `site/` — Ultra-lightweight Zola web book (zero `node_modules`, Newsreader + Bricolage Grotesque + Cascadia Code, built-in search & Tinoc syntax highlighting).
- `pdf/` — Typst 0.15+ print/PDF book template and build entry.
- `scripts/` — Strict POSIX `sh` and Python 3 scripts (tested on Linux, macOS, and Termux).

## Quick Commands

All shell scripts use strict POSIX `sh`, so `sh scripts/...` and `./scripts/...` both work on Linux, macOS, and Termux.

### 1. Test Every Code Example

```sh
sh scripts/test_examples.sh
```

If `tinoc` is not in your `PATH`, pass the binary path:

```sh
TINOC_BIN=/path/to/tinoc sh scripts/test_examples.sh
```

### 2. Run the Web Book Locally (Zola)

Install Zola once (a single tiny native binary — no Node or `node_modules`):

- **Termux:** `pkg install zola`
- **macOS:** `brew install zola`
- **Linux:** see [Zola installation](https://www.getzola.org/documentation/getting-started/installation/)

Then preview locally with live reload:

```sh
sh scripts/serve_site.sh
```

Or build static files into `site/public/`:

```sh
sh scripts/build_site.sh
```

To deploy on **Vercel**, import the repo and set **Root Directory** to `site` (the included `site/vercel.json` handles installing Zola and building automatically).

### 3. Build the PDF (Typst 0.15+)

```sh
sh scripts/fetch_fonts.sh
sh scripts/build_pdf.sh
```

On **Termux**, install the tools first with:

```sh
pkg install curl python typst nodejs
```

## License

Dual-licensed under Apache-2.0 or MIT (see `LICENSE-APACHE` and `LICENSE-MIT`).
