# skills

Personal agent skills. Symlinked into `~/.claude/skills/` and friends.

## Installed with `npx skills`

These are tracked in `dotstorage/skills-lock.json`, the one lock for them. Each
lives here as a real directory, with a relative symlink at
`.claude/skills/<skill>` pointing back.

| skill                                | upstream                                                                                        | note                     |
| ------------------------------------ | ----------------------------------------------------------------------------------------------- | ------------------------ |
| `agent-vms`                          | https://github.com/jliocsar/iac — `skills/agent-vms/SKILL.md`                                   | local edits, skipped     |
| `blast-radius`                       | https://github.com/cursor/plugins — `pstack/skills/blast-radius/SKILL.md`                       |                          |
| `bro`                                | https://github.com/cursor/plugins — `pstack/skills/bro/SKILL.md`                                |                          |
| `create-formal-verification-skill`   | https://github.com/cursor/plugins — `pstack/skills/create-formal-verification-skill/SKILL.md`   |                          |
| `file-storage`                       | https://github.com/tigrisdata/skills — `skills/file-storage/SKILL.md`                           | local edits, skipped     |
| `hoard`                              | https://github.com/jliocsar/hoard — `skills/hoard/SKILL.md`                                     |                          |
| `interrogate`                        | https://github.com/cursor/plugins — `pstack/skills/interrogate/SKILL.md`                        |                          |
| `ketchup`                            | https://github.com/cursor/plugins — `pstack/skills/ketchup/SKILL.md`                            |                          |
| `lx`                                 | https://github.com/jliocsar/lx — `skills/lx/SKILL.md`                                           |                          |
| `maintain-formal-verification-skill` | https://github.com/cursor/plugins — `pstack/skills/maintain-formal-verification-skill/SKILL.md` |                          |
| `reframe`                            | https://github.com/cursor/plugins — `pstack/skills/reframe/SKILL.md`                            |                          |
| `sharpen`                            | https://github.com/cursor/plugins — `pstack/skills/sharpen/SKILL.md`                            |                          |
| `show-me`                            | https://github.com/humanlayer/skills — `plugins/show-me/skills/show-me/SKILL.md`                | vendored, see below      |
| `statechart`                         | https://github.com/cursor/plugins — `pstack/skills/statechart/SKILL.md`                         |                          |
| `technical-writing`                  | https://github.com/cursor/plugins — `pstack/skills/technical-writing/SKILL.md`                  |                          |
| `typesafe-ai`                        | https://github.com/typesafe-ai/skills — `skills/typesafe-ai/SKILL.md`                           | no `.claude/skills` link |
| `unslop`                             | https://github.com/cursor/plugins — `pstack/skills/unslop/SKILL.md`                             |                          |
| `using-exe-dev`                      | https://github.com/boldsoftware/exe.dev — `skill/SKILL.md`                                      |                          |

The TLA+ toolchain the formal-verification skills use (`java`,
`tla2tools.jar`) is in the global mise config, with a `tlc` wrapper at
`.local/bin/tlc`.

### Updating

`update` (`system:update` → `dev:claude-plugins`) runs
`npx skills update -p` from `dotstorage/`, so new versions land here as a
dotfiles diff to commit. For each skill in the lock:

- its directory here is gone (deleted by hand): the update drops it from the
  lock and never brings it back.
- it has local edits (`npx skills ls` says `modified`): skipped, and named in
  the log. Update it by hand, or drop the edits and let the next `update` take it.
- otherwise: updated from upstream.

### Adding one

Run from `dotstorage/`, with the skill's folder URL so the lock pins its path:

1. `npx skills add https://github.com/<owner>/<repo>/tree/main/<path>/<skill> -a claude-code --symlink -y`
   puts it in `.agents/skills/<skill>`, links `.claude/skills/<skill>` to it, and adds it to the lock.
2. Add a row to the table above.

### Removing one

Delete `.agents/skills/<skill>` and its `.claude/skills/<skill>` link. The next
`update` drops it from the lock (or remove the entry yourself), and the table row.

## Vendored skills

Some skills come from someone else's repo and are patched for this setup. Those
are split in two:

- `~/.agents/skills/<skill>/` is the raw upstream copy, untouched.
- `~/.claude/skills/<skill>/` is a real directory (not a symlink) with the
  patched `SKILL.md`, plus `SKILL.md.diff` (`diff -u upstream local`): the
  exact set of changes we own, so it's always clear what to carry over when
  upstream moves.

| skill     | upstream                                                                                           |
| --------- | -------------------------------------------------------------------------------------------------- |
| `show-me` | https://github.com/humanlayer/skills — `plugins/show-me/skills/show-me/SKILL.md`                    |

### Updating a vendored skill

Run from `dotstorage/`:

1. Fetch the current upstream file over the raw copy, e.g.
   `curl -sfL https://raw.githubusercontent.com/humanlayer/skills/main/plugins/show-me/skills/show-me/SKILL.md -o .agents/skills/show-me/SKILL.md`
2. Merge: apply the diff on top of the new upstream file
   (`patch -o .claude/skills/show-me/SKILL.md .agents/skills/show-me/SKILL.md .claude/skills/show-me/SKILL.md.diff`),
   and fix any rejected hunks by hand.
3. Regenerate the diff so it stays honest:
   `diff -u --label upstream/SKILL.md --label local/SKILL.md .agents/skills/show-me/SKILL.md .claude/skills/show-me/SKILL.md > .claude/skills/show-me/SKILL.md.diff`

### show-me

Local changes on top of upstream:

- dropped `disable-model-invocation: true` so the model can reach for it on its own
- call trees use a `claude-code-callgraph` fence instead of `text` / `diff`.
  That fence (and `mermaid`) is rendered in the Claude Code TUI by the
  `MessageDisplay` hook at `~/.claude/hooks/render-fences.ts`, using the
  active theme's colors. Transcript and model still see the raw fence.
