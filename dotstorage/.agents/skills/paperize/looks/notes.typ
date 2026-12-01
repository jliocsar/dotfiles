#import "lib.typ": *

// notes: JC's look. full width, black only (ink-light), Charter for text, Ioskeley Mono for code only,
// no fills or syntax colors, four sizes. margins clear the HP DeskJet 2800's 12.7mm bottom edge
#let ink = black
#let serif = "Charter"
#let mono = "Ioskeley Mono"
#let size = (title: 20pt, section: 14pt, body: 11pt, small: 9.5pt)

// full page width: same margins both sides (the HP clips 3mm at the sides, 12.7mm at the bottom)
#let margin = (top: 22mm, bottom: 22mm, left: 20mm, right: 20mm)

#set document(title: sys.inputs.at("title", default: none))
#set page(
  paper: "a4",
  margin: margin,
  header: none,
  // the HP can't print the bottom 12.7mm: keep the footer above that
  footer-descent: 15%,
  footer: if not bare {
    set text(size.small, style: "italic")
    [#current-section #h(1fr) #page-of]
  },
)

#set text(font: serif, size: size.body * squeeze, fill: ink, lang: "en", hyphenate: true)
#set par(leading: 0.7em * squeeze, spacing: 1.1em * squeeze, justify: true)
#set list(marker: [–], indent: 2pt, body-indent: 6pt)
#set enum(indent: 2pt, body-indent: 6pt)
#set footnote.entry(separator: line(length: 30%, stroke: 0.4pt + ink))
#show footnote.entry: set text(size.small)
#show link: link-rule

#show heading.where(level: 1): it => block(below: 4pt, text(size: size.title * squeeze, weight: 700, it.body))
#show heading.where(level: 2): it => head(above: 22pt, below: 9pt, room: 38pt, text(size: size.section * squeeze, weight: 700, it.body))
#show heading.where(level: 3): it => head(above: 15pt, below: 6pt, room: 38pt, text(size: size.body * squeeze, weight: 700, it.body))
#show heading.where(level: 4): it => head(above: 12pt, below: 5pt, room: 38pt, text(size: size.body * squeeze, weight: 700, style: "italic", it.body))

// code: mono, no fill, no syntax colors; a thin rule on the left marks a block
#set raw(theme: none)
// no ligatures in code: print the characters a reader would type (>= not ⩾, => not ⇒)
#show raw: set text(font: mono, size: size.small * squeeze, fill: ink, ligatures: false, discretionary-ligatures: false, features: (calt: 0))
#show raw.where(block: true): it => block(
  above: 1.4em, below: 1.4em, breakable: it.lines.len() > 30, width: 100%,
  stroke: (left: 0.6pt + ink), inset: (left: 12pt, right: 4pt, y: 7pt), fit-code(it),
)

// tables, book style: a rule above and below the table, a lighter one under the header,
// hairlines between rows (one line per boundary, never doubled)
#set table(stroke: (_, y) => (top: if y == 1 { 0.5pt + ink } else if y > 1 { 0.25pt + ink }), inset: (x: 5pt, y: 5pt))
#show table: it => block(stroke: (top: 0.8pt + ink, bottom: 0.8pt + ink), it)
#show table.cell.where(y: 0): set text(weight: 700)
#show figure.caption: set text(size.small, style: "italic")

#image-max-height.update(115mm)
#body()
#report("notes", margin)
