# Book Fonts for Typst PDF Builds

Run `sh scripts/fetch_fonts.sh` from the repository root to download the free SIL OFL variable TTF fonts into this folder:

- `Source Serif 4` (body text)
- `Archivo` (headings, chapter numbers, and labels)
- `Martian Mono` (code blocks, filenames, and terminal output)

Then build the PDF with:

```sh
sh scripts/build_pdf.sh
```
