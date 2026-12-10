# Art direction picks (T0.5)

Chosen by Elena on 9 Dec 2026. Style: cute cartoon pixel art, selective outline, basic shading, purple-blue night (scene `E-kawaii.png`).

| Role | File | Note |
|---|---|---|
| Cow (reference for all cows) | `cow6-grazing.png` | Calf and prize cow are derived from it; the grass under its feet goes |
| Farmer (reference) | `farmer4-flashlight.png` | Red beard, green nightcap, flashlight. Simplify the darkest detail so it reads at game size |

Other probes in this folder were not picked. Next sprites are made from these references (img2img), not from scratch.

## Stage 3: the beam — D picked

`beam-looks.png`: one row per look, three moments of one lift (0.9 s, 1.15 s, 1.4 s). Drawn in code (`scripts/game/beam_look.gd`), no new sprites; reshoot with `godot --path . -- --art-probe --grab=<dir>`. Elena asked the agent to pick on 10 Dec 2026: **D**, the only look with crisp pixel edges and a dithered body, like the sprites; the specks drifting up show which way the beam pulls; a cow reads best against it; nothing flashes.

| Row | Look |
|---|---|
| A | Soft gradient with one shimmer line (the grey-box beam, in the game now) |
| B | Three flat bands (pale edge, body, bright core) with thin lines climbing |
| C | Faint cone with bright rings rising into the saucer |
| D | Bright edges, a dithered body and specks drifting up |
