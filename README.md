<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/tinoc-lang/tinoc/main/assets/svg/tinoc-banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/tinoc-lang/tinoc/main/assets/svg/tinoc-banner-light.svg">
    <img alt="Tinoc — Procedural Systems Language" src="https://raw.githubusercontent.com/tinoc-lang/tinoc/main/assets/svg/tinoc-banner-dark.svg" width="100%">
  </picture>
</p>

# The Tinoc Programming Book

A hands-on book for learning **Tinoc** (`beta-v1.0-p1` -> `v1.0-p1`), written for both complete beginners and experienced programmers.

Every code example in this book is a real `.tnc` file under `code/`, compiled and tested against the real Tinoc compiler.

- **Web Book:** https://tinoc-book.vercel.app
- **Latest PDF:** https://github.com/tinoc-lang/tinoc_book/releases/download/latest-pdf/tinoc-book.pdf

## Book Progress (8 Parts, 43 Chapters + 4 Appendices)

- **Part I: Getting Started and First Programs (Chapters 1–5)** — Complete
- **Part II: Control Flow and Procedures (Chapters 6–10)** — Complete
- **Part III: Compound Data and Text (Chapters 11–15)** — Complete
- **Part IV: Pointers, Safety, and Error Handling (Chapters 16–20)** — Complete
- **Part V: Generics, Compile-Time Code, and Allocators (Chapters 21–25)** — Complete
- **Part VI: Projects, Standard Library, Tooling, and C Interop (Chapters 26–30)** — Complete
- **Part VII: Real Projects and the Tinoc Roadmap (Chapters 31–35)** — Complete
- **Appendices A–D: Complete Language, Stdlib, CLI/`tinoc.tncc`, and Migration Reference** — Complete

## Repo Layout

- `chapters/` — Source Markdown files for all 43 chapters + 4 appendices.
- `code/` — Real, runnable `.tnc` files for every listing in the book.
- `grammars/` — Syntax highlighting grammars for Tinoc (`tinoc.tmLanguage.json` for web/VS Code and `tinoc.sublime-syntax` for Typst PDF).
- `site/` — Ultra-lightweight Zola web book (zero `node_modules`, Source Serif 4 + Space Grotesk + Cascadia Code matching the PDF, built-in search & Tinoc syntax highlighting).
- `pdf/` — Typst 0.15+ print/PDF book template and build entry.
- `scripts/` — Strict POSIX `sh` and Python 3 scripts (tested on Linux, macOS, and Termux).
- `vercel.json` & `site/vercel.json` — Zero-config Vercel deployment (works from either repo root or `site/`).
- `.github/workflows/publish.yml` — GitHub Actions CI that syncs chapters, builds the Zola site, compiles the Typst PDF, and updates the rolling `latest-pdf` GitHub Release on every push to `main`.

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

To deploy on **Vercel**, simply import this repository (leave **Root Directory** blank, or set it to `site` — both are supported automatically, and `scripts/sync_site.py` runs on every deploy).

### 3. Build the PDF (Typst 0.15+)

```sh
sh scripts/fetch_fonts.sh
sh scripts/build_pdf.sh
```

On **Termux**, install the tools first with:

```sh
pkg install curl python typst zola
```

## License

Dual-licensed under Apache-2.0 or MIT (see `LICENSE-APACHE` and `LICENSE-MIT`).
