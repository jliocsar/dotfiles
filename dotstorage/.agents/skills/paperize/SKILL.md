---
name: paperize
description: Turn a markdown document into a printable A4 PDF in JC's black-and-white print look (Typst + cmarker), with mermaid diagrams redrawn for paper (pele) and automatic checks that it prints well. Use when the user wants something printed or printable (a doc, notes, a handout, a study book), asks to "paperize" a file, or mentions the home printer (HP DeskJet 2800). Never prints by itself.
---

# paperize

Markdown in, a checked A4 pdf out. JC reads it on paper, so ink, margins and legibility matter more than looks on screen.

```sh
~/.claude/skills/paperize/scripts/paperize.ts doc.md [-o out.pdf] [--title "…"] [--previews]
```

- writes `doc.pdf` next to the markdown (or `-o`). `--previews` also writes `<pdf>.previews/p-N.png` (70dpi) to show the user
- prints a table of checks and **exits 1 if any fail**. fix the source and rerun; don't hand over a failing pdf without saying which check failed
- the first run installs pele into the skill (`bun install`); scratch and the diagram cache live in `~/.cache/paperize/`
- needs: bun, typst ≥ 0.14 (pulls `@preview/cmarker` once), poppler-utils, ghostscript, the fonts **Charter** and **Ioskeley Mono**; ipptool for live printer margins; google-chrome only as the diagram fallback

## The look ("notes", JC's pick)

- A4, full width, margins 22mm top and bottom, 20mm at the sides
- black only, no fills, no syntax colors. Charter for all text, Ioskeley Mono only for code
- four sizes: title 20pt (`#`), section 14pt (`##`), body 11pt (`###` bold, `####` bold italic), small 9.5pt (code, captions, footnotes)
- footer: the current `##` section on the left, "n / N" on the right. no header
- web links print their URL as a footnote, so the paper keeps the address
- tables: 0.8pt rules above and below the table, 0.5pt under the header, 0.25pt hairlines between rows
- code: thin rule on the left, padded, with ~1.4em of space above and below. shrinks to 78% before wrapping; blocks of 30 lines or fewer never split across pages
- headings never sit at a page bottom; `---` rules are dropped (headings already separate sections)
- if a few lines spill onto the last page, type tightens up to 6% to save the sheet

## Writing markdown for it

- one `#` title at the top, then `##` sections. `##` names go in the footer, so keep them short
- images: relative paths and http(s) URLs both work (they're downloaded). raster images need ≥ 150 ppi at print size, so prefer svg
- ```mermaid fences become vector diagrams drawn at the column width, with labels ≥ 8pt. add `accTitle: …` inside the fence to get a caption. if a diagram is too big to stay readable, the output warns you: split it
- your own typst helpers: `--scope helpers.typ` makes every definition in that file callable from raw-typst blocks, e.g. `<!--raw-typst #week(3, ("Read ch. 2",))-->`
- raw typst passes through html comments, e.g. `<!--raw-typst #pagebreak()-->` or `<!--raw-typst #outline(depth: 2)-->` for a table of contents. for a book: title, outline, then a pagebreak before each chapter
- a cover page: build it in raw typst with `page(footer: none)[…]` and call `#paperize-cover()` on it. The page-number check skips marked pages
- code prints without ligatures (`>=` stays `>=`)
- no emoji: the check flags any glyph that falls back to another font
- keep code lines under ~90 characters; past that they shrink, then wrap

## What the checks prove

- clean compile
- A4
- all ink ≥ 2mm inside the printer's unprintable edge (read live over IPP)
- nothing overflows the text area
- diagram labels ≥ 8pt on paper
- last page ≥ 20% full
- fonts embedded, no fallback fonts
- no stranded headings
- images ≥ 150 ppi
- every web URL in the printed text
- page numbers on every page
- black & white only
- ink coverage, for information

## Printing

**Never print unless the user asks in their own words.** A test print is their call: offer it. How to print, plus the HP DeskJet 2800 specs: [printer.md](printer.md).

## Files

- `scripts/paperize.ts`: entry point. Prepares the markdown, draws diagrams, compiles, checks
- `scripts/diagrams.ts`: mermaid fences → black & white svgs with pele (Charter metrics from `scripts/fonts.json`; rebuild with `scripts/measure-fonts.ts`), cached by hash
- `scripts/check.ts`: compile + the print checks
- `looks/notes.typ`: the look. `looks/lib.typ` holds the shared pieces (image sizing, code fitting, heading room, link footnotes, facts for the checker)
