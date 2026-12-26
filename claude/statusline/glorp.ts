// Sends the numbers Glorp shows under an agent's chat to the Glorp on this
// machine: model, effort, context and the usage limits. Nothing else leaves.
import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const URL = "http://127.0.0.1:4711/statusline";
// Live Glorp keeps its data here. No file, no Glorp: the whole cost is one stat.
const DATABASE = join(
  process.env.XDG_DATA_HOME || join(homedir(), ".local", "share"),
  "glorp",
  "glorp.sqlite",
);
// Claude Code waits for this process, so a Glorp that accepts and never answers
// may hold the line for this long and no longer.
const MAX_WAIT_MS = 200;

type Limit = { used_percentage?: number; resets_at?: number };
export type GlorpStatus = {
  session_id?: string;
  model?: string;
  effort?: string;
  context: { tokens: number; window?: number | null; used_percentage?: number | null } | null;
  five_hour?: Limit;
  seven_day?: Limit;
};

const limit = (l?: Limit) => (l ? { used_percentage: l.used_percentage, resets_at: l.resets_at } : null);

// Never throws and never prints: a Glorp that's down, slow or refusing must not
// show in the statusline.
export async function postToGlorp(status: GlorpStatus): Promise<void> {
  try {
    if (!status.session_id || !existsSync(DATABASE)) return;
    await fetch(URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        ...status,
        five_hour: limit(status.five_hour),
        seven_day: limit(status.seven_day),
      }),
      signal: AbortSignal.timeout(MAX_WAIT_MS),
    });
  } catch {}
}
