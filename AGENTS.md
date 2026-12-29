# dotfiles

This repo is public. Anyone can read every file and every commit, and a commit stays readable after the file changes.

## Work stuff doesn't go here

Nothing from Julio's job goes in this repo: no employer or client name, no work repo, project, ticket or channel name, no work host or account, no config for a work-only tool. That covers file contents, file names, comments, commit messages, branch names and PR text.

- Work config lives in Julio's private work repo. A machine that needs it links that repo at `~/.dotfiles-private`.
- This repo reads it in two places and nowhere else: `zsh/dotfiles.zsh` sources `~/.dotfiles-private/init.zsh`, and nvim's `init.lua` loads `~/.dotfiles-private/nvim.lua`. Both do nothing when the link is missing. Add work things there, not here.
- Something here needs a work value: read it from the environment or from a file under `~/.dotfiles-private`, and keep working without it.
- Not sure whether a name is work: treat it as work and ask Julio.

Julio, 12-28: "work stuff doesn't go there as it's a public repo".
