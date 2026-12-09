# Moo grey-box playtest (13 Dec 2026)

Goal: find out whether the grey box is funny and whether people want another night. Shapes only, no final art or sound.

## Builds

- macOS: `build/macos/Moo.zip` (`tools/export.sh macos`)
- Web: `build/web/` (`tools/export.sh web`, then serve the folder, e.g. `python3 -m http.server 8080` inside it)
- Or from the source: `godot --path .`

Controls: left and right arrows; Space (or Enter, Z) — hold to beam, let go to hide.

## Order

1. Elena: five nights. Do not read the rules first; play as a passer-by would.
2. One or two people who do not usually play games. Say only: "arrows and space". Do not explain the window.
3. The 5-second test: show someone 5 seconds of the game (no sound), then ask "what is this game about?"

## Write down after each person

| Question | Notes |
|---|---|
| Did they laugh or smile? At what? | |
| Did they play a second night without being asked? | |
| 5-second test: what did they say the game was about? | |
| Did they work out on their own that they must let go when the window lights up? After how many catches? | |
| After a catch, could they say why they were caught? | |
| Did they notice the double points under a lit window, or the moon face? | |
| Anything confusing, unfair or boring? | |

## Numbers

Every finished night adds a line to `sessions.csv` (duration, score, hour reached, end cause, who caught them). Print the summary:

```
godot --headless --path . -s tools/sessions_report.gd
```

On macOS the file is `~/Library/Application Support/Godot/app_userdata/Moo/sessions.csv`. If older rows are there, note how many lines it had before the playtest.

## Decision (Elena)

- Is it funny?
- Do people play again unasked?
- Is it clear in 5 seconds, and do they find "let go" on their own?
- Median night 60–90 s? (A night is capped at 90 s, so a median near 90 means most people survive to dawn; that is fine if they lose a life or two on the way.)

If not: tune the numbers in `data/tuning.tres` (farmer rhythm, lift times, `sink_rate`). If that does not help, go back to the other two designs (claw-machine cow, flashlight).
