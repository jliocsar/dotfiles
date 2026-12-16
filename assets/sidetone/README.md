# Sidetone sender icons

The avatar each Sidetone sender shows on JC's iPhone. Sidetone's iPhone app downloads the image on every push from
`https://raw.githubusercontent.com/jliocsar/dotfiles/main/assets/sidetone/<name>.png`, so this repo has to stay public,
and a changed file shows up on the next push.

The rules come from Sidetone's notification extension: https, no redirect, at most 2 MB, PNG or JPEG (no SVG).
Every file is a 512×512 opaque PNG with the content in the middle, because iOS crops the avatar to a circle.
Source and renderer: ~/Projects/sidetone-research. Send with `sidetone-ping <sender> "<text>"` (dotstorage/.local/bin).

| file | sender |
| --- | --- |
| glorp.png | glorp (design/identity/app-icon-512.png) |
| wyrm.png | wyrm (assets/logo/wyrm-logo.png) |
| pie.png | pie (the fish pie from its README) |
| hapana.png | Work (Hapana spark), Steel's work pings |
| generic.png | every other personal project |
| flint.png | Flint: the glorp-proto clover, bot-avatars default colour (stored avatar, JC 12-16) |
| steel.png | Steel: the glorp-proto mech, bot-avatars default colour (stored avatar, JC 12-16) |
