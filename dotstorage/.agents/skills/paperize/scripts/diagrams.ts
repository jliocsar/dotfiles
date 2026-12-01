#!/usr/bin/env bun
// paperize diagrams: turns ```mermaid fences into black & white vector SVGs drawn for the page,
// so labels print at body-adjacent size instead of being shrunk from a screen-sized render.
//
// usage: scripts/diagrams.ts <in.md> <out.md> [options]
//   --column-pt   text column width                 (default 362.8 = 128mm)
//   --wide-pt     width a diagram may take when the column is too narrow (default 510.2 = 180mm)
//   --height-pt   tallest a diagram may be           (default 650)
//   --label-pt    label size we draw for             (default 9.5)
//   --min-label-pt  smallest label we accept on paper (default 8)
//   --ref-prefix  path written into the markdown for each svg (default: relative to out.md)
//
// writes <out dir>/diagrams/<hash>.svg (.wide.svg when it needs the wide slot) and diagrams/index.json,
// which the checker reads to prove label sizes. renders are cached by hash of source + settings.
// pele does the layout (no browser). if pele can't parse a diagram, headless chrome + mermaid.js does it.
import { render, PeleError } from "pele";
import pelePackage from "pele/package.json";
import { parseArgs } from "node:util";
import { dirname, relative, join, basename } from "node:path";
import { mkdir } from "node:fs/promises";
import { $ } from "bun";
import fonts from "./fonts.json";

const PT_PER_PX = 0.75; // typst places svg user units at 96dpi
const VERSION = 1; // bump to bust the cache when the drawing code changes

const { values: opts, positionals } = parseArgs({
  args: Bun.argv.slice(2),
  allowPositionals: true,
  options: {
    "column-pt": { type: "string", default: "362.8" },
    "wide-pt": { type: "string", default: "510.2" },
    "height-pt": { type: "string", default: "650" },
    "label-pt": { type: "string", default: "9.5" },
    "min-label-pt": { type: "string", default: "8" },
    "ref-prefix": { type: "string" },
  },
});
const [input, output] = positionals;
if (!input || !output) {
  console.error("usage: diagrams.ts <in.md> <out.md> [--column-pt n] [--wide-pt n] [--label-pt n] [--min-label-pt n]");
  process.exit(2);
}
const columnPx = Number(opts["column-pt"]) / PT_PER_PX;
const widePx = Number(opts["wide-pt"]) / PT_PER_PX;
const heightPx = Number(opts["height-pt"]) / PT_PER_PX;
const labelPx = Number(opts["label-pt"]) / PT_PER_PX;
const minLabelPt = Number(opts["min-label-pt"]);
const outDir = join(dirname(output), "diagrams");
const refPrefix = opts["ref-prefix"] ?? relative(dirname(output), outDir) + "/";
await mkdir(outDir, { recursive: true });

// --- text widths in our print fonts (pele would otherwise measure with Arial) ---
const glyph = new Map([...fonts.chars].map((c, i) => [c, i]));
const fallback = fonts.regular[glyph.get("n")!];
const measurer = {
  width(text: string, size: number, style: number) {
    const table = style & 4 ? fonts.mono : style & 1 ? (style & 2 ? fonts.boldItalic : fonts.bold) : style & 2 ? fonts.italic : fonts.regular;
    let units = 0;
    for (const c of text) units += table[glyph.get(c) ?? -1] ?? fallback;
    return (units / fonts.unitsPerEm) * size;
  },
};

// --- black & white: pele colors through css variables, which typst's svg renderer ignores ---
const INK: Record<string, string> = { fg: "#000", l: "#000", m: "#000", b: "#000", c: "#000", bg: "#fff", s: "#fff", a: "#fff" };
function inkOnly(svg: string, fontPx: number) {
  let out = svg
    .replace(/^<svg([^>]*?) style="[^"]*"/, `<svg$1 font-family="${fonts.serif}" font-size="${fontPx}"`)
    .replaceAll(' style="rx:var(--_r)"', ' rx="3"')
    .replaceAll("var(--_fm)", `'${fonts.mono}'`)
    .replace(/var\(--_([a-z]+)\)/g, (all, name) => INK[name] ?? all);
  if (out.includes("var(")) throw new Error("svg still has css variables: " + out.match(/[^ ]*var\([^)]*\)/)?.[0]);
  return out;
}

// smallest text in the svg, in px (root font-size, or explicit font-size on <text>/<tspan>)
function smallestTextPx(svg: string, rootPx: number) {
  const sizes = [...svg.matchAll(/font-size[=:]"?([\d.]+)/g)].map((m) => Number(m[1]));
  return Math.min(rootPx, ...sizes);
}

type Drawn = { svg: string; width: number; height: number; minPx: number; renderer: string };

// pele's own spacing first; tighter ones only when a diagram doesn't fit its slot at full label size
const spacing = (nodeSpacing: number, rankSpacing: number, wrap: number) => {
  const gaps = { nodeSpacing, rankSpacing };
  return { flowchart: { ...gaps, wrappingWidth: Math.round(wrap * labelPx) }, er: gaps, class: gaps, state: gaps };
};
const PRESETS = [undefined, spacing(12, 20, 8.3), spacing(6, 16, 9.5)];

function drawWithPele(source: string, maxWidth: number, config?: Record<string, any>): Drawn {
  const base = { measurer, fontFamily: fonts.serif, fontFamilyMono: fonts.mono, responsive: false, autoDirection: true, directionBreakpoint: 1e6, maxWidth, padding: 4, ...(config && { config }) };
  // pele draws node text a little smaller than fontSize: render once to learn the ratio, then aim for labelPx
  const probe = render(source, { ...base, fontSize: labelPx });
  const ratio = smallestTextPx(probe.svg, labelPx) / labelPx;
  const fontPx = Math.round((labelPx / ratio) * 100) / 100;
  const result = render(source, { ...base, fontSize: fontPx });
  const svg = inkOnly(result.svg, fontPx);
  return { svg, width: result.width, height: result.height, minPx: smallestTextPx(svg, fontPx), renderer: `pele ${pelePackage.version}` };
}

async function drawWithChrome(source: string): Promise<Drawn> {
  const escaped = source.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");
  const html = `<!doctype html><html><body><pre class="mermaid">${escaped}</pre><script type="module">
import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs';
mermaid.initialize({ startOnLoad: false, theme: 'base', htmlLabels: false, flowchart: { htmlLabels: false, nodeSpacing: 22, rankSpacing: 32, padding: 6, wrappingWidth: 170 },
  themeVariables: { fontFamily: '${fonts.serif}', fontSize: '${labelPx}px', background: '#fff', primaryColor: '#fff', primaryTextColor: '#000', primaryBorderColor: '#000',
    secondaryColor: '#fff', tertiaryColor: '#fff', lineColor: '#000', textColor: '#000', mainBkg: '#fff', nodeBorder: '#000', clusterBkg: '#fff', clusterBorder: '#000',
    edgeLabelBackground: '#fff', titleColor: '#000', attributeBackgroundColorOdd: '#fff', attributeBackgroundColorEven: '#fff' } });
await mermaid.run();
</script></body></html>`;
  const page = join(outDir, ".chrome.html");
  await Bun.write(page, html);
  const dom = await $`nice -n 19 google-chrome --headless=new --disable-gpu --virtual-time-budget=15000 --dump-dom file://${page}`.quiet().text();
  await $`rm -f ${page}`;
  let svg = dom.match(/<svg[\s\S]*?<\/svg>/)?.[0];
  if (!svg) throw new Error("mermaid.js produced no svg");
  const [, , , w, h] = svg.match(/viewBox="([-\d.]+) ([-\d.]+) ([\d.]+) ([\d.]+)"/)!.map(Number);
  svg = svg
    .replace(/ style="max-width:[^"]*"/, "")
    .replace(/<svg /, `<svg width="${w}" height="${h}" `)
    .replaceAll("<br>", "<br/>");
  if (!svg.includes('xmlns="http://www.w3.org/2000/svg"')) svg = svg.replace("<svg ", '<svg xmlns="http://www.w3.org/2000/svg" ');
  return { svg, width: w, height: h, minPx: labelPx, renderer: "mermaid.js via chrome (pele could not parse it)" };
}

// how big the labels come out once the diagram is shrunk to fit a slot
const fit = (d: Drawn, slotPx: number) => {
  const scale = Math.min(1, slotPx / d.width, heightPx / d.height);
  return { scale, labelPt: d.minPx * PT_PER_PX * scale };
};

type Entry = { file: string; renderer: string; placement: "column" | "wide"; width: number; height: number; minLabelPx: number; labelPt: number; title?: string; warning?: string };
const indexFile = join(outDir, "index.json");
const index: Record<string, Entry> = (await Bun.file(indexFile).exists()) ? await Bun.file(indexFile).json() : {};
const used: Record<string, Entry> = {};
const fontsHash = Bun.hash(JSON.stringify(fonts)).toString(16);

async function diagram(source: string): Promise<Entry> {
  const key = new Bun.CryptoHasher("sha256")
    .update(JSON.stringify([VERSION, pelePackage.version, fontsHash, source, columnPx, widePx, heightPx, labelPx, minLabelPt]))
    .digest("hex")
    .slice(0, 12);
  const cached = index[key];
  if (cached && (await Bun.file(join(outDir, cached.file)).exists())) return (used[key] = cached);

  // first try that keeps labels >= min: the column before the wide slot, loose spacing before tight
  type Try = { drawn: Drawn; wide: boolean; labelPt: number };
  const tries: Try[] = [];
  try {
    search: for (const wide of [false, true])
      for (const config of PRESETS) {
        const drawn = drawWithPele(source, wide ? widePx : columnPx, config);
        tries.push({ drawn, wide, labelPt: fit(drawn, wide ? widePx : columnPx).labelPt });
        if (tries.at(-1)!.labelPt >= minLabelPt) break search;
      }
  } catch (error) {
    if (!(error instanceof PeleError) && !String(error).includes("css variables")) throw error;
    console.error(`pele: ${(error as Error).message}; using mermaid.js`);
    const drawn = await drawWithChrome(source);
    const wide = fit(drawn, columnPx).labelPt < minLabelPt;
    tries.push({ drawn, wide, labelPt: fit(drawn, wide ? widePx : columnPx).labelPt });
  }
  const pick = tries.find((t) => t.labelPt >= minLabelPt) ?? tries.reduce((a, b) => (b.labelPt > a.labelPt ? b : a));
  const { drawn, labelPt } = pick;
  const useWide = pick.wide;
  const file = `${key}${useWide ? ".wide" : ""}.svg`;
  await Bun.write(join(outDir, file), drawn.svg);
  const title = source.match(/^\s*accTitle\s*:\s*(.+)$/m)?.[1]?.trim();
  const entry: Entry = {
    file,
    renderer: drawn.renderer,
    placement: useWide ? "wide" : "column",
    width: drawn.width,
    height: drawn.height,
    minLabelPx: drawn.minPx,
    labelPt: Math.round(labelPt * 10) / 10,
    ...(title && { title }),
    ...(labelPt < minLabelPt && { warning: `labels print at ${labelPt.toFixed(1)}pt even at full width; consider splitting this diagram` }),
  };
  return (used[key] = entry);
}

// --- swap every ```mermaid fence for an image reference ---
const markdown = await Bun.file(input).text();
const fence = /^(`{3,}|~{3,})[ \t]*mermaid[^\n]*\n([\s\S]*?)^\1[ \t]*$/gm;
const fences = [...markdown.matchAll(fence)];
let result = markdown;
for (const match of fences) {
  const entry = await diagram(match[2]);
  const alt = (entry.title ?? "").replaceAll("]", "\\]");
  result = result.replace(match[0], () => `![${alt}](${refPrefix}${entry.file})`);
}
await Bun.write(output, result);
await Bun.write(indexFile, JSON.stringify(used, null, 2) + "\n");
for (const e of Object.values(used))
  console.error(`${e.file}: ${e.renderer}, ${e.placement}, labels ${e.labelPt}pt${e.warning ? " ⚠ " + e.warning : ""}`);
console.error(`${fences.length} diagram(s) → ${output}`);
