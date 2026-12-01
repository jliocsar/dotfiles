#!/usr/bin/env bun
// paperize: markdown → a printable A4 pdf (typst + cmarker), checked for paper.
//
// usage: scripts/paperize.ts <doc.md> [options]
//   -o, --out <file.pdf>   default: <doc>.pdf next to the markdown
//   --look <name>          a file in looks/ (default: notes)
//   --title <text>         pdf title (default: the first "# " heading)
//   --previews             also write <out>.previews/p-N.png (70dpi) to look at
//   --scope <helpers.typ>  typst definitions callable from <!--raw-typst ...--> blocks
//
// prints a check table and exits 1 if any check fails. never prints to paper: see printer.md.
import { parseArgs } from "node:util";
import { dirname, basename, resolve, join, extname } from "node:path";
import { mkdir } from "node:fs/promises";
import { $ } from "bun";
import { compileAndCheck } from "./check.ts";

const skill = resolve(import.meta.dir, "..");
const { values: opts, positionals } = parseArgs({
  args: Bun.argv.slice(2),
  allowPositionals: true,
  options: {
    out: { type: "string", short: "o" },
    look: { type: "string", default: "notes" },
    title: { type: "string" },
    previews: { type: "boolean", default: false },
    scope: { type: "string" },
  },
});
const [input] = positionals;
if (!input) {
  console.error("usage: paperize.ts <doc.md> [-o out.pdf] [--look notes] [--title text] [--previews] [--scope helpers.typ]");
  process.exit(2);
}
const doc = resolve(input);
const pdf = resolve(opts.out ?? join(dirname(doc), basename(doc, extname(doc)) + ".pdf"));
const typ = join(skill, "looks", `${opts.look}.typ`);
if (!(await Bun.file(typ).exists())) throw new Error(`no look "${opts.look}" in ${skill}/looks`);
// scratch (prepared markdown, drawn diagrams, cached by hash) lives outside the doc's folder
const cache = process.env.XDG_CACHE_HOME ?? join(process.env.HOME!, ".cache");
const work = join(cache, "paperize", Bun.hash(pdf).toString(16));
await mkdir(work, { recursive: true });
await mkdir(dirname(pdf), { recursive: true });

// deps live in the skill (pele); node_modules isn't in the dotfiles, so install on first use
if (!(await Bun.file(join(skill, "node_modules/pele/package.json")).exists()))
  await $`bun install --frozen-lockfile`.cwd(skill).quiet();

// 1. images: relative paths → absolute (typst runs with --root /), web images downloaded
let markdown = await Bun.file(doc).text();
const title = opts.title ?? markdown.match(/^#\s+(.+)$/m)?.[1]?.trim() ?? basename(doc, extname(doc));
const parts = markdown.split(/(^(?:`{3,}|~{3,})[\s\S]*?^(?:`{3,}|~{3,})[ \t]*$)/m); // odd parts are code fences
for (let i = 0; i < parts.length; i += 2) {
  const found = [...parts[i].matchAll(/!\[([^\]]*)\]\(<?([^)\s>]+)>?(\s+"[^"]*")?\)/g)];
  for (const [whole, alt, target] of found) {
    let path: string;
    if (/^https?:/.test(target)) {
      const response = await fetch(target);
      if (!response.ok) throw new Error(`image ${target}: HTTP ${response.status}`);
      const type = response.headers.get("content-type") ?? "";
      const ext = type.includes("svg") ? ".svg" : type.includes("png") ? ".png" : type.includes("gif") ? ".gif" : ".jpg";
      path = join(work, "images", Bun.hash(target).toString(16) + ext);
      await Bun.write(path, await response.arrayBuffer());
    } else {
      path = resolve(dirname(doc), decodeURI(target));
    }
    parts[i] = parts[i].replace(whole, () => `![${alt}](${path})`);
  }
}
await Bun.write(join(work, "doc.md"), parts.join(""));

// 2. the look's text column, so diagrams get drawn for it
await Bun.write(join(work, "empty.md"), "x\n");
const facts = await $`typst query --root / --input source=${join(work, "empty.md")} ${typ} "<paperize>" --field value --one`.json();
const columnPt = facts.width - facts.margin.left - facts.margin.right;
const heightPt = facts.height - facts.margin.top - facts.margin.bottom - 40; // room for a caption

// 3. mermaid fences → svgs drawn at print size
const printable = join(work, "print.md");
const diagrams = await $`nice -n 19 ${join(skill, "scripts/diagrams.ts")} ${join(work, "doc.md")} ${printable} --ref-prefix ${join(work, "diagrams")}/ --column-pt ${columnPt} --wide-pt ${columnPt + (facts.overhang ?? 0)} --height-pt ${heightPt}`.quiet().nothrow();
if (diagrams.exitCode !== 0) throw new Error("diagrams.ts failed:\n" + diagrams.stderr.toString());

// 4. compile + check
const result = await compileAndCheck({ typ, pdf, root: "/", inputs: [`source=${printable}`, `title=${title}`, ...(opts.scope ? [`scope=${resolve(opts.scope)}`] : [])], sourceFile: printable, work });

if (opts.previews) {
  const dir = `${pdf}.previews`;
  await $`rm -rf ${dir} && mkdir -p ${dir} && nice -n 19 pdftoppm -r 70 -png ${pdf} ${dir}/p`;
}

const failed = result.checks.filter((check) => !check.ok);
console.log(`${pdf}: ${result.pages} pages, look "${opts.look}"${opts.previews ? `, previews in ${pdf}.previews/` : ""}`);
for (const check of result.checks) console.log(`  ${check.ok ? "ok  " : "FAIL"} ${check.name}: ${check.detail}`);
const notes = diagrams.stderr.toString().trim();
if (notes) console.log("diagrams:\n" + notes.replace(/^/gm, "  "));
process.exit(failed.length ? 1 : 0);
