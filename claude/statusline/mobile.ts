#!/usr/bin/env bun
// Proto (JC 12-07): a phone-friendly statusline. Three rows at most, never
// wrapped, no icons:
//   1. Personal|Work • model • effort
//   2. repository • context (Xk/1m)
//   3. usage limits: % used and time to the reset (5h, 7d)
// A row wider than the terminal is cut with an ellipsis, not wrapped.
// Try it: "command": "bun run --env-file /dev/null $HOME/.dotfiles/claude/statusline/mobile.ts"
import { existsSync, readFileSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";

import { BOLD, COLORS, ELLIPSIS, THRESHOLDS, WIDTHS } from "./config";
import { postToGlorp } from "./glorp";

type Limit = { used_percentage?: number; resets_at?: number };
type Input = {
  session_id?: string;
  cwd?: string;
  model?: { id?: string; display_name?: string };
  workspace?: { current_dir?: string };
  context_window?: {
    used_percentage?: number | null;
    context_window_size?: number | null;
    current_usage?: {
      input_tokens?: number;
      cache_creation_input_tokens?: number;
      cache_read_input_tokens?: number;
    } | null;
  };
  rate_limits?: { five_hour?: Limit; seven_day?: Limit };
  worktree?: { name?: string };
  effort?: { level?: string };
};

// A piece of a row: plain text and the color it's drawn in.
type Part = { text: string; color: string; bold?: boolean };

const { reset, gray, yellow, red } = COLORS;
// The divider is drawn darker than the text (zenbones bright black, #4d4540)
// so the values stand out (JC 12-08, divider round 2, option 6).
const DOT = " · ";
const DIVIDER_COLOR = "\x1b[38;2;77;69;64m";

const isWorkSession = () =>
  process.env.WORK === "1" ||
  Boolean(process.env.CLAUDE_CONFIG_DIR) ||
  process.env.EXECUTOR_TOOLKIT === "work";

const pctColor = (pct: number) =>
  pct > THRESHOLDS.danger ? red : pct > THRESHOLDS.warn ? yellow : gray;

// ─── Row 1: env • model • effort ───
function identityRow(input: Input): Array<Part> {
  const parts: Array<Part> = [
    { text: isWorkSession() ? "Work" : "Personal", color: gray, bold: true },
    { text: input.model?.display_name ?? input.model?.id ?? "?", color: gray },
  ];
  const level = input.effort?.level;
  if (level) {
    const loud = level === "max" || level === "ultracode";
    parts.push({ text: level, color: loud || level === "xhigh" ? yellow : gray, bold: loud });
  }
  return parts;
}

// ─── Row 2: repository • context ───
function repoName(input: Input): string {
  if (input.worktree?.name) return input.worktree.name;
  const cwd = resolve(input.workspace?.current_dir ?? input.cwd ?? process.cwd());
  for (let dir = cwd; ; dir = dirname(dir)) {
    if (existsSync(join(dir, ".git"))) return basename(dir);
    if (dirname(dir) === dir) return basename(cwd) || "~";
  }
}

const formatTokens = (n: number) => (n < 1000 ? String(n) : `${Math.round(n / 1000)}k`);

function formatWindow(n: number | null | undefined): string {
  if (!n || n <= 0) return "";
  if (n >= 1_000_000) {
    const m = n / 1_000_000;
    return `/${m % 1 === 0 ? m : m.toFixed(1)}m`;
  }
  return `/${Math.round(n / 1000)}k`;
}

function contextTokens(input: Input): number | null {
  const u = input.context_window?.current_usage;
  if (!u) return null;
  return (u.input_tokens ?? 0) + (u.cache_creation_input_tokens ?? 0) + (u.cache_read_input_tokens ?? 0);
}

// Tokens in context now, over the window. used_percentage is measured
// against the auto-compact line (~395k on a 1m window), so it only colors.
function contextPart(input: Input): Part {
  const ctx = input.context_window;
  const color = ctx?.used_percentage == null ? gray : pctColor(Math.floor(ctx.used_percentage));
  const tokens = contextTokens(input);
  const count = tokens == null ? "—" : formatTokens(tokens);
  return { text: `${count}${formatWindow(ctx?.context_window_size)}`, color };
}

// ─── Row 3: usage limits, % used and time to the reset ───
function untilReset(sec?: number): number | null {
  return sec ? Math.max(0, sec * 1000 - Date.now()) : null;
}

function formatHM(ms: number) {
  const m = Math.floor(ms / 60_000);
  return `${Math.floor(m / 60)}h${String(m % 60).padStart(2, "0")}m`;
}

function formatDH(ms: number) {
  const h = Math.floor(ms / 3_600_000);
  return `${Math.floor(h / 24)}d${h % 24}h`;
}

// "5h 42% (0h35m)", colored by how much of the limit is used.
function resetPart(label: string, limit: Limit | undefined, fmt: (ms: number) => string): Part | null {
  const ms = untilReset(limit?.resets_at);
  const pct = limit?.used_percentage;
  if (ms == null && pct == null) return null;
  const pctText = pct == null ? "—%" : `${Math.floor(pct)}%`;
  const resetText = ms == null ? "" : ` (${fmt(ms)})`;
  return { text: `${label} ${pctText}${resetText}`, color: pct == null ? gray : pctColor(pct) };
}

function resetRow(input: Input): Array<Part> {
  return [
    resetPart("5h", input.rate_limits?.five_hour, formatHM),
    resetPart("7d", input.rate_limits?.seven_day, formatDH),
  ].filter((p): p is Part => p !== null);
}

// ─── Layout: one line per row, cut to fit, never wrapped ───
function terminalColumns(): number {
  if (process.stdout.columns && process.stdout.columns > 0) return process.stdout.columns;
  const env = parseInt(process.env.COLUMNS ?? "", 10);
  if (env > 0) return env;
  try {
    const probe = Bun.spawnSync({ cmd: ["sh", "-c", "stty size < /dev/tty 2>/dev/null"] });
    const cols = Number((probe.stdout?.toString().trim() ?? "").split(/\s+/)[1]);
    if (cols > 0) return cols;
  } catch {}
  return WIDTHS.fallbackColumns;
}

const width = (s: string) => [...s].length;

function cut(s: string, max: number): string {
  if (max <= 0) return "";
  return width(s) <= max ? s : [...s].slice(0, max - 1).join("") + ELLIPSIS;
}

// Shrinks the widest part until the row fits, so a long repo name gives way
// before the context count does.
function fit(parts: Array<Part>, columns: number): Array<Part> {
  const out = parts.map((p) => ({ ...p }));
  const total = () => out.reduce((n, p) => n + width(p.text), 0) + DOT.length * (out.length - 1);
  while (total() > columns) {
    const widest = out.reduce((a, b) => (width(b.text) > width(a.text) ? b : a));
    const over = total() - columns;
    const next = cut(widest.text, width(widest.text) - over);
    if (next === widest.text || width(next) <= 1) break;
    widest.text = next;
  }
  return out;
}

const draw = (parts: Array<Part>) =>
  parts.map((p) => `${p.bold ? BOLD : ""}${p.color}${p.text}${reset}`).join(`${DIVIDER_COLOR}${DOT}${reset}`);

async function main() {
  const raw = await Bun.stdin.text();
  const input: Input = raw.trim() ? JSON.parse(raw) : {};
  const columns = terminalColumns() - WIDTHS.safetyMargin;
  const rows = [
    identityRow(input),
    [{ text: repoName(input), color: gray }, contextPart(input)],
    resetRow(input),
  ].filter((r) => r.length > 0);
  process.stdout.write(rows.map((r) => draw(fit(r, columns))).join("\n"));

  const tokens = contextTokens(input);
  await postToGlorp({
    session_id: input.session_id,
    model: input.model?.display_name ?? input.model?.id,
    effort: input.effort?.level,
    context:
      tokens == null
        ? null
        : {
            tokens,
            window: input.context_window?.context_window_size,
            used_percentage: input.context_window?.used_percentage,
          },
    five_hour: input.rate_limits?.five_hour,
    seven_day: input.rate_limits?.seven_day,
  });
}

main().catch((err) => {
  process.stderr.write(String(err));
  process.exit(1);
});
