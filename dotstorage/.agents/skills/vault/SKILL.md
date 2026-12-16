---
name: vault
description: Read and write julio's notes and tasks in his Obsidian vault (github jliocsar/vault) through the `vault` CLI. Use when he asks to find, read, write, add to or check something in his notes, tasks, todos or knowledge base, or mentions the vault or Obsidian. Replaces hoard for notes and tasks (hoard still holds artifacts until they move to the bucket).
---

julio keeps his notes in an Obsidian vault and talks to agents (often from his phone, through Glorp) instead of opening Obsidian himself. You are his interface to it. The vault is a git repo; every machine has a clone, and the CLI keeps clones in sync.

Run it as `~/.dotfiles/scripts/vault` on the laptop and on Agent VMs (it isn't on PATH; below, `vault` means that path). Every command pulls first; every write commits and pushes right after. Don't run git in the vault yourself.

## Layout

- `notes/` notes, one markdown file each. The file name is the title (Obsidian shows it as one), so name notes like a person would: `Trip to Lisbon.md`.
- `tasks/<list>.md` task lists, one `- [ ] text` / `- [x] text` line per task. `inbox` is the default list.
- `sources/x-likes/`, `sources/gh-stars/` written by the ingest pipelines. Read them, don't hand-edit them.
- No files in git: images, PDFs, pages and other artifacts go to the tigris bucket `agents-workspace` under `jc/`. Link them from a note.
- Agent loop prompts and their specs aren't notes either. They live in the same bucket under `jc/agents/<area>/<loop>/` (the work loops: `jc/agents/work/`), where the agents that run them edit them. Don't copy them into the vault.

Links between notes are Obsidian wikilinks: `[[Note name]]` or `[[Note name|text]]`. Tags go in the frontmatter (`tags: [a, b]`) or inline as `#tag`.

## Commands

```sh
~/.dotfiles/scripts/vault find <text>                      # notes whose name or text matches, case-insensitive
~/.dotfiles/scripts/vault read <note>                      # print it. <note> = a path in the vault or a name, exact then unique substring
~/.dotfiles/scripts/vault path <note>                      # its absolute path
echo "body" | ~/.dotfiles/scripts/vault new "Title" [--dir notes] [--tag t]...   # prints the new note's path
echo "text" | ~/.dotfiles/scripts/vault append <note>      # adds at the end, on a new line
~/.dotfiles/scripts/vault tasks [--list name] [--done]     # open (or done) tasks:  list:line: - [ ] text
~/.dotfiles/scripts/vault task add <text> [--list inbox]
~/.dotfiles/scripts/vault task done <text> [--list name]   # checks off the one open task containing <text>
~/.dotfiles/scripts/vault sync [-m "what changed"]         # commit everything, merge, push
~/.dotfiles/scripts/vault status                           # ahead/behind, uncommitted files, conflict copies, last log lines
~/.dotfiles/scripts/vault init                             # clone it to ~/Vault if it isn't there (a fresh VM)
~/.dotfiles/scripts/vault dir                              # where the vault is: ~/Vault (an older VM clone stays at ~/vault)
```

To change a note in the middle (not just append): `vault path <note>`, edit that file with your normal file tools, then `vault sync -m "<one line: what you changed>"`. Do it in one go, so the 5-minute timer doesn't commit a half-done edit.

## Exit codes

- `0` done. `2` bad usage. `5` a note with that name exists (append, or pick another title).
- `4` nothing matched, or more than one did: the candidates are on stderr. Ask julio or pick the exact path, never guess.
- `3` done, but the same file had changed somewhere else too. Both versions were kept: the remote one sits beside the note as `<name> (conflict <date> from remote).md`. Tell julio, and offer to merge the two by hand (then delete the copy and `vault sync`).
- `1` failed. "saved locally, but the push failed" means the edit is safe in the local clone and the next sync retries; say so instead of retrying in a loop.

## Rules

- Write the way julio writes his notes: short, plain, his words when he dictates. Don't pad a note he asked you to jot down.
- Confirm what you changed with the note's path, so he can find it.
- There is no delete command. If he asks to delete a note, move it to `.trash/` with `mv` (Obsidian's own trash) and `vault sync -m "trash <note>"`.
- The CLI takes a lock per clone, so two commands never interleave. A wait of a few seconds is the timer or another agent syncing.
