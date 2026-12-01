#import "@preview/cmarker:0.1.8"

// --input bare=1 drops header, footer and page decorations, so the checker
// can test that the body alone stays inside the text area.
#let bare = sys.inputs.at("bare", default: "0") == "1"

// the checker lowers this (1.0 -> 0.94) when a few lines spill onto a last page
#let squeeze = float(sys.inputs.at("squeeze", default: "1"))

// the markdown to print (an absolute path; paperize.ts compiles with --root /),
// with diagrams already drawn and image paths made absolute
#let source = read(sys.inputs.at("source"))

#let image-max-height = state("image-max-height", 100mm)
#let diagram-max-height = state("diagram-max-height", 230mm)
// how far a ".wide.svg" diagram may reach past the right edge of the text column
#let wide-overhang = state("wide-overhang", 0pt)

// images keep their aspect ratio: full width, unless that makes them taller
// than the look's cap, then capped by height.
// diagrams (from scripts/diagrams.ts) are drawn at print size: never enlarged, so labels stay
// at the size they were drawn for, and ".wide" ones may use the overhang.
#let md-image(path, alt: none) = figure(
  context layout(size => {
    let natural = measure(image(path))
    let diagram = path.contains("/diagrams/")
    let wide = path.ends-with(".wide.svg")
    let overhang = if wide { wide-overhang.get() } else { 0pt }
    let slot = size.width + overhang
    let cap = if diagram { diagram-max-height.get() } else { image-max-height.get() }
    let width = if diagram { calc.min(natural.width, slot) } else { slot }
    if natural.height * (width / natural.width) > cap { width = natural.width * (cap / natural.height) }

    [#metadata((path: path, page: here().page(), scale: width / natural.width, wide: wide)) <paperize-image>]
    // a wide diagram covers the notes column, so paint it white over the dot grid
    let drawn = image(path, alt: alt, width: width)
    if wide { pad(right: -overhang, block(width: slot, fill: white, align(center, drawn))) } else { drawn }
  }),
  caption: if alt not in (none, "") { alt },
)

// code: shrink to fit the longest line (down to 78%) instead of wrapping;
// past that it wraps
// blocks up to 30 lines never split across pages
#let fit-code(it, min-scale: 0.78) = layout(size => {
  let natural = measure(it).width
  let short = it.lines.len() <= 30
  let fitted = if natural <= size.width {
    it
  } else {
    let factor = calc.max(min-scale, size.width / natural)
    scale(factor * 100%, reflow: true, block(width: size.width / factor, it))
  }

  block(breakable: not short, fitted)
})

// --scope helpers.typ (paperize.ts): every definition in that file can be called from
// <!--raw-typst ...--> blocks (cmarker evaluates them inside its package, so they can't import it themselves)
#let scope-file = sys.inputs.at("scope", default: none)
#let helpers = if scope-file != none { import scope-file as module; dictionary(module) } else { (:) }

// a cover (or any page without a footer): put #paperize-cover() on it and the page-number check skips it
#let paperize-cover() = context [#metadata(here().page()) <paperize-cover>]

#let body(..args) = cmarker.render(
  source,
  // markdown "---" breaks: headings already separate sections on paper
  scope: (image: md-image, rule: () => v(2pt), paperize-cover: paperize-cover) + helpers,
  ..args,
)

// links: on paper a link is only useful if its address is printed
#let link-rule(it) = {
  if type(it.dest) == str and it.dest.starts-with("http") {
    it.body
    footnote(raw(it.dest))
  } else {
    it.body
  }
}

// keep a heading off the page bottom: reserve room for ~3 lines under it,
// so it moves to the next page instead of hanging alone
#let head(above: 1em, below: 0.6em, room: 36pt, body) = {
  block(above: above, below: 0pt, breakable: false, {
    body
    v(below + room)
  })
  v(-room)
}

#let page-of = context [#counter(page).display() / #counter(page).final().first()]

// the section a page starts in, or the first one that starts on it
#let current-section = context {
  let page = here().page()
  let starting = query(heading.where(level: 2)).filter(h => h.location().page() == page)
  let before = query(heading.where(level: 2).before(here()))

  if starting.len() > 0 { starting.first().body } else if before.len() > 0 { before.last().body }
}

// facts for the checker: page size, margins, every heading's position
#let report(look, margin) = context {
  let headings = query(heading).map(h => {
    let p = h.location().position()
    (page: p.page, y: p.y.pt(), level: h.level)
  })
  let m = (:)
  for (k, v) in margin { m.insert(k, v.to-absolute().pt()) }
  [#metadata((
    look: look,
    width: page.width.pt(),
    height: page.height.pt(),
    margin: m,
    overhang: wide-overhang.final().pt(),
    headings: headings,
  )) <paperize>]
}
