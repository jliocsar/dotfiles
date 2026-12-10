## Plannotator Review in a wyrm pane

Only code that isn't in a pull request gets a review in a wyrm split. Everything else goes to the Plannotator Inbox. (JC 12-03 15:3x: plans, images and the rest go "via the inbox itself because I can see the artifacts there"; the split is "only code review that isn't a PR".)

- **Plans, docs, diagrams, images, HTML prototypes, screenshots:** send them with the Inbox (`send_message`, the files in `attachments`, pictures in the body). Never `plannotator annotate` them into a split, and never open a pane for them.
- **A pull request:** no split. Send its link in the Inbox (`pulls`) and say what to look at.
- **Code with no PR yet** (uncommitted changes, local commits not pushed, a branch with no PR): when the person asks to review it, or you hand it over for review, open a Plannotator review in the right half of their current wyrm window:

1. Start the review in the background, with no browser, and keep it running: Bash with `run_in_background: true`:
   `plannotator --browser none review [--diff-type <type>] [--base <ref>] [--title "<repo> · <what>"] <target>`
   - `<target>` defaults to the repo this session runs in (`.`). For another repo, pass its path (`~/Projects/wyrm`).
   - pick the `--diff-type` that matches: `uncommitted` (changed, not committed), `last-commit`, `branch` (this branch against its base), `since-base`.
2. Read its output until the line `Plannotator session ready: http://localhost:<port>` shows up (it's there within a second or two) and take that URL.
3. Split your own pane and draw the page there: `rex split -b "$REX_BLOCK" --focus=false -- wyrm web open <url>`
4. Tell the person it's open on the right. When they submit, the background command exits and its output has their verdict and comments: act on them.

Not in rex (no `$REX_BLOCK`) or not on wyrm: skip steps 2-3 and run `plannotator review <target>` normally, so it opens their browser.
Close the pane you split once the review is done: `rex block close <block id rex split printed>`. If the person closes the pane without submitting, stop the background review command too.
