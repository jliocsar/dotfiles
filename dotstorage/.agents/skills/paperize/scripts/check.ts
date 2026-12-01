#!/usr/bin/env bun
// paperize print checks: compile a look and prove the pdf is fit for paper.
// used by paperize.ts; runnable alone: check.ts <look.typ> <doc.md> <out.pdf>
// needs: typst, gs, pdfinfo, pdffonts, pdfimages, pdftotext
import { $ } from "bun";

// printer's unprintable edge per side, in mm. read live from IPP when the printer is up,
// else the last known values (HP DeskJet 2800, 12-01: 2.96mm sides/top, 12.7mm bottom).
// the printer: PAPERIZE_PRINTER (an ipp uri), else the device uri of the CUPS queue PAPERIZE_QUEUE (default HP_DeskJet_2800)
async function printerUri() {
  if (process.env.PAPERIZE_PRINTER) return process.env.PAPERIZE_PRINTER;
  const queue = process.env.PAPERIZE_QUEUE ?? "HP_DeskJet_2800";
  const line = (await $`lpstat -v ${queue}`.nothrow().quiet()).stdout.toString();
  return line.match(/(ipps?:\/\/\S+)/)?.[1];
}
const KNOWN_MARGINS_MM = { top: 2.96, bottom: 12.7, left: 2.96, right: 2.96 };
async function printerMargins() {
  const uri = await printerUri();
  if (!uri) return { ...KNOWN_MARGINS_MM, source: "last known (no printer queue found)" };
  const res = await $`timeout 8 ipptool -tv ${uri} get-printer-attributes.test`.nothrow().quiet();
  const text = res.stdout.toString();
  const read = (side: string) => {
    const hit = text.match(new RegExp(`media-${side}-margin-supported \\([^)]*\\) = ([\\d,]+)`));
    return hit ? Math.max(...hit[1].split(",").map(Number)) / 100 : undefined; // IPP: hundredths of mm
  };
  const live = { top: read("top"), bottom: read("bottom"), left: read("left"), right: read("right") };
  if (Object.values(live).some((v) => v === undefined)) return { ...KNOWN_MARGINS_MM, source: "last known" };
  return { ...(live as typeof KNOWN_MARGINS_MM), source: "live from printer" };
}
const SAFETY_MM = 2;
const MIN_IMAGE_PPI = 150;
const MIN_SPACE_BELOW_HEADING_PT = 40; // heading + ~2 lines of text
const OVERHANG_PT = 3; // typst hangs punctuation/hyphens ~1-2pt into the side margins on purpose; descenders of a last line (footnotes) dip ~2pt below
const MIN_LAST_PAGE_FILL = 0.2;

const pt = (millimeters: number) => (millimeters * 72) / 25.4;
const mm = (points: number) => (points * 25.4) / 72;

async function bboxes(file: string) {
  const out = await $`nice -n 19 gs -q -dNOPAUSE -dBATCH -sDEVICE=bbox ${file} 2>&1`.text();
  const pattern = /%%HiResBoundingBox: ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)/g;

  return [...out.matchAll(pattern)].map((match) => match.slice(1).map(Number));
}

export type CheckOptions = {
  typ: string; // the look
  pdf: string; // where the pdf goes
  root: string; // typst --root
  inputs: string[]; // extra typst --input pairs (source=..., title=...)
  sourceFile: string; // the markdown on disk, for the link check
  work: string; // scratch dir (bare render, color scan)
};
export type Check = { name: string; ok: boolean; detail: string };

// compiles the look (tightening up to 6% if a few lines spill onto a last page) and checks the pdf for paper
export async function compileAndCheck({ typ, pdf, root, inputs: extra, sourceFile, work }: CheckOptions) {
const inputs = extra.flatMap((pair) => ["--input", pair]);
const bare = `${work}/bare.pdf`;
  const compile = async (squeeze: number) => {
    const output = await $`nice -n 19 typst compile --root ${root} ${inputs} --input squeeze=${squeeze} ${typ} ${pdf} 2>&1`.text();
    await $`nice -n 19 typst compile --root ${root} ${inputs} --input bare=1 --input squeeze=${squeeze} ${typ} ${bare}`.quiet();

    return output;
  };

  const pageCount = async () => Number((await $`pdfinfo ${pdf}`.text()).match(/Pages:\s+(\d+)/)![1]);

  let squeeze = 1;
  let compiled = await compile(squeeze);

  const facts = JSON.parse(
    await $`typst query --root ${root} ${inputs} ${typ} "<paperize>" --field value --one`.text(),
  );
  const { width, height, margin } = facts;

  const lastPageFill = async () => {
    const [, lastBottom] = (await bboxes(bare)).at(-1)!;

    return (height - margin.top - lastBottom) / (height - margin.top - margin.bottom);
  };

  // a few lines alone on the last page: tighten type and spacing up to 6% if that saves the sheet
  const startPages = await pageCount();

  if (startPages > 1 && (await lastPageFill()) < MIN_LAST_PAGE_FILL) {
    let best = startPages;

    for (const candidate of [0.98, 0.96, 0.94]) {
      await compile(candidate);
      const candidatePages = await pageCount();

      if (candidatePages < best) {
        best = candidatePages;
        squeeze = candidate;

        if ((await lastPageFill()) >= MIN_LAST_PAGE_FILL) break;
      }
    }

    compiled = await compile(squeeze);
  }

  const checks: { name: string; ok: boolean; detail: string }[] = [];
  const add = (name: string, ok: boolean, detail: string) => checks.push({ name, ok, detail });

  // 0. no compile warnings (unknown fonts, missing glyphs, ...)
  const warnings = [...compiled.matchAll(/warning: (.+)/g)].map((match) => match[1]);
  add("no compile warnings", warnings.length === 0, warnings.length ? warnings.join("; ") : "clean");

  // 1. paper size
  const info = await $`pdfinfo ${pdf}`.text();
  const pages = Number(info.match(/Pages:\s+(\d+)/)![1]);
  const isA4 = Math.abs(width - 595.28) < 1 && Math.abs(height - 841.89) < 1;
  add("paper is A4", isA4, `${mm(width).toFixed(0)}x${mm(height).toFixed(0)}mm, ${pages} pages`);

  // 2. all ink inside the printer's printable area (+ safety), per side
  const printer = await printerMargins();
  const inkBoxes = await bboxes(pdf);
  // gs bbox: origin bottom-left, so y1 = gap to the bottom edge
  const gap = {
    left: Math.min(...inkBoxes.map(([x1]) => x1)),
    bottom: Math.min(...inkBoxes.map(([, y1]) => y1)),
    right: Math.min(...inkBoxes.map(([, , x2]) => width - x2)),
    top: Math.min(...inkBoxes.map(([, , , y2]) => height - y2)),
  };
  const sides = ["top", "bottom", "left", "right"] as const;
  const tight = sides.filter((side) => gap[side] < pt(printer[side] + SAFETY_MM));
  add(
    "ink inside printable area",
    tight.length === 0,
    sides.map((side) => `${side} ${mm(gap[side]).toFixed(1)}/${(printer[side] + SAFETY_MM).toFixed(1)}mm`).join(", ") +
      ` (ink gap / needed, printer margins ${printer.source})`,
  );

  // 3. body never spills out of the text area (code, tables, images)
  const bodyBoxes = await bboxes(bare);
  // wide diagrams may reach into the right margin by the look's overhang, on their pages only
  const images: { path: string; page: number; scale: number; wide: boolean }[] = JSON.parse(
    await $`typst query --root ${root} ${inputs} ${typ} "<paperize-image>" --field value`.text(),
  );
  const widePages = new Set(images.filter((image) => image.wide).map((image) => image.page));
  const spills = bodyBoxes
    .map(([x1, y1, x2, y2], index) => {
      const left = margin.left - x1;
      const right = x2 - (width - margin.right) - (widePages.has(index + 1) ? facts.overhang : 0);
      const top = y2 - (height - margin.top);
      const bottom = margin.bottom - y1;
      const worst = Math.max(left, right, top, bottom);

      return { page: index + 1, worst };
    })
    .filter((spill) => spill.worst > OVERHANG_PT);
  add(
    "nothing overflows the text area",
    spills.length === 0,
    spills.length === 0
      ? "code, tables and images fit or wrap"
      : spills.map((spill) => `p${spill.page} +${mm(spill.worst).toFixed(1)}mm`).join(", "),
  );

  // 3a. diagram labels big enough to read: size drawn (scripts/diagrams.ts index.json) x scale placed
  const MIN_LABEL_PT = 8;
  const diagrams = [];
  for (const image of images.filter((image) => image.path.includes("/diagrams/"))) {
    const dir = (root === "/" ? "" : root) + image.path.slice(0, image.path.lastIndexOf("/"));
    const file = image.path.slice(image.path.lastIndexOf("/") + 1);
    const index: Record<string, { file: string; minLabelPx: number; renderer: string }> = await Bun.file(`${dir}/index.json`).json();
    const entry = Object.values(index).find((e) => e.file === file);
    diagrams.push({ file, page: image.page, pt: entry ? entry.minLabelPx * 0.75 * image.scale : 0, renderer: entry?.renderer ?? "unknown" });
  }
  const smallLabels = diagrams.filter((d) => d.pt < MIN_LABEL_PT);
  add(
    "diagram labels readable",
    smallLabels.length === 0,
    diagrams.length === 0
      ? "no diagrams"
      : diagrams.map((d) => `p${d.page} ${d.pt.toFixed(1)}pt`).join(", ") + ` (min ${MIN_LABEL_PT}pt; ${[...new Set(diagrams.map((d) => d.renderer))].join(", ")})`,
  );

  // 3b. last page worth a sheet
  const lastFill = await lastPageFill();
  add(
    "last page worth a sheet",
    pages === 1 || lastFill >= MIN_LAST_PAGE_FILL,
    `last page ${Math.round(lastFill * 100)}% full${squeeze === 1 ? "" : `, after tightening to ${Math.round(squeeze * 100)}%`}`,
  );

  // 4. fonts embedded, no fallback fonts
  const fonts = (await $`pdffonts ${pdf}`.text()).split("\n").slice(2).filter(Boolean);
  const notEmbedded = fonts.filter((line) => line.split(/\s+/).at(-5) !== "yes");
  const families = [...new Set(fonts.map((line) => line.split(/\s+/)[0].replace(/^[A-Z]{6}\+/, "")))];
  add("fonts embedded", notEmbedded.length === 0, `${fonts.length} subsets: ${families.join(", ")}`);

  const fallback = families.filter((family) => /Emoji|DejaVu|LastResort/i.test(family));
  add(
    "no fallback fonts",
    fallback.length === 0,
    fallback.length ? `glyphs fell back to ${fallback.join(", ")}` : "every glyph from the look's own fonts",
  );

  // 5. no heading stranded at a page bottom
  const bodyBottom = height - margin.bottom;
  const stranded = facts.headings.filter(
    (heading: { page: number; y: number }) => bodyBottom - heading.y < MIN_SPACE_BELOW_HEADING_PT,
  );
  add(
    "no stranded headings",
    stranded.length === 0,
    stranded.length === 0
      ? `${facts.headings.length} headings, each with room below`
      : stranded.map((heading: { page: number }) => `p${heading.page}`).join(", "),
  );

  // 6. images sharp enough
  const imageLines = (await $`pdfimages -list ${pdf}`.text()).split("\n").slice(2).filter(Boolean);
  const ppis = imageLines.map((line) => Number(line.trim().split(/\s+/)[12]));
  const lowest = ppis.length ? Math.min(...ppis) : Infinity;
  add(
    "images sharp enough",
    lowest >= MIN_IMAGE_PPI,
    ppis.length ? `${ppis.length} raster images, lowest ${lowest} ppi (want >= ${MIN_IMAGE_PPI})` : "no raster images (diagrams are vector)",
  );

  // 7. every web link printed as text
  const source = await Bun.file(sourceFile).text();
  const urls = [...source.matchAll(/\]\((https?:[^)\s]+)\)/g)].map((match) => match[1]);
  const text = (await $`pdftotext ${pdf} -`.text()).replace(/\s+/g, "");
  const missing = urls.filter((url) => !text.includes(url));
  add(
    "links printed as text",
    missing.length === 0,
    urls.length ? `${urls.length - missing.length}/${urls.length} urls in print` : "no web links here; relative links stay as their text",
  );

  // 8. page numbers on every page
  // pages marked with paperize-cover() (a cover, a full-page plate) carry no number on purpose
  const covers: number[] = JSON.parse(await $`typst query --root ${root} ${inputs} ${typ} "<paperize-cover>" --field value`.text());
  const unnumbered: number[] = [];

  for (let page = 1; page <= pages; page++) {
    if (covers.includes(page)) continue;
    const pageText = await $`pdftotext -f ${page} -l ${page} ${pdf} -`.text();
    const numbered = new RegExp(`\\b${page}\\s*/\\s*${pages}\\b`).test(pageText);

    if (!numbered) unnumbered.push(page);
  }

  add(
    "page numbers",
    unnumbered.length === 0,
    unnumbered.length ? `missing on p${unnumbered.join(",")}` : `"n / ${pages}" on every page${covers.length ? ` but the cover${covers.length > 1 ? "s" : ""} (p${covers.join(",")})` : ""}`,
  );

  // 8b. color: how many pixels carry visible color (40dpi render)
  const colorPages: number[] = [];
  const scratch = `${work}/color`;
  await $`rm -rf ${scratch} && mkdir -p ${scratch} && nice -n 19 pdftoppm -r 40 ${pdf} ${scratch}/p`.quiet();

  for (const [index, name] of (await $`ls ${scratch}`.text()).trim().split("\n").entries()) {
    const bytes = new Uint8Array(await Bun.file(`${scratch}/${name}`).arrayBuffer());
    const header = new TextDecoder().decode(bytes.slice(0, 40)).split(/\s+/);
    const pixelStart = bytes.length - Number(header[1]) * Number(header[2]) * 3;
    let colored = 0;

    for (let at = pixelStart; at < bytes.length; at += 3) {
      const chroma = Math.max(bytes[at], bytes[at + 1], bytes[at + 2]) - Math.min(bytes[at], bytes[at + 1], bytes[at + 2]);

      if (chroma > 40) colored++;
    }

    if (colored > 20) colorPages.push(index + 1);
  }

  await $`rm -rf ${scratch}`.quiet();
  add(
    "black & white only",
    colorPages.length === 0,
    colorPages.length ? `color on p${colorPages.join(",")}` : "no colored pixels on any page",
  );

  // 9. ink use (rough, from gs inkcov)
  const inkcov = await $`nice -n 19 gs -q -o - -r40 -sDEVICE=inkcov ${pdf}`.text();
  const coverage = [...inkcov.matchAll(/([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+CMYK/g)].map((match) =>
    match.slice(1).map(Number),
  );
  const darkness = coverage.reduce((sum, page) => sum + page[3], 0) / coverage.length;
  add("ink", true, `~${(darkness * 100).toFixed(1)}% page coverage`);


  return { pages, squeeze, checks };
}

if (import.meta.main) {
  const [typ, sourceFile, pdf] = Bun.argv.slice(2);
  if (!typ || !sourceFile || !pdf) {
    console.error("usage: check.ts <look.typ> <doc.md (absolute)> <out.pdf>   (paperize.ts is the usual way in)");
    process.exit(2);
  }
  const work = `${pdf}.work`;
  await $`mkdir -p ${work}`;
  const result = await compileAndCheck({ typ, pdf, root: "/", inputs: [`source=${sourceFile}`], sourceFile, work });
  console.log(JSON.stringify(result, null, 2));
}
