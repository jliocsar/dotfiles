#!/usr/bin/env bun
// one-off: builds fonts.json, the glyph widths pele needs to lay out labels in our print fonts.
// pele can't see fonts outside a browser, so it would guess with Arial and boxes come out too tight.
// usage: scripts/measure-fonts.ts [serif] [mono]   (needs typst)
import { $ } from "bun";

const serif = Bun.argv[2] ?? "Charter";
const mono = Bun.argv[3] ?? "Ioskeley Mono";
const chars = [...Array.from({ length: 95 }, (_, i) => String.fromCharCode(32 + i)), ..."–—‘’“”…→←↔·•×≥≤±°§é"];
const dir = import.meta.dir;
const typ = `#let chars = (${chars.map((c) => JSON.stringify(c)).join(", ")},)
#let w(font, weight, style, c) = measure(text(font: font, size: 1000pt, weight: weight, style: style, c)).width / 1pt
#context [#metadata((
  regular: chars.map(c => w(${JSON.stringify(serif)}, 400, "normal", c)),
  bold: chars.map(c => w(${JSON.stringify(serif)}, 700, "normal", c)),
  italic: chars.map(c => w(${JSON.stringify(serif)}, 400, "italic", c)),
  boldItalic: chars.map(c => w(${JSON.stringify(serif)}, 700, "italic", c)),
  mono: chars.map(c => w(${JSON.stringify(mono)}, 400, "normal", c)),
)) <m>]`;
const tmp = `${dir}/.measure.typ`;
await Bun.write(tmp, typ);
const widths = await $`typst query ${tmp} "<m>" --field value --one`.json();
await $`rm ${tmp}`;
await Bun.write(`${dir}/fonts.json`, JSON.stringify({ serif, mono, unitsPerEm: 1000, chars: chars.join(""), ...widths }) + "\n");
console.log(`fonts.json: ${serif} + ${mono}, ${chars.length} glyphs`);
