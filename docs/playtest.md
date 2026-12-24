# Moo playtest (13 Dec 2026)

> **Status on 24 Dec 2026: not held yet.** 13 Dec is the day it was planned for. By the files on the development Mac nobody outside has played since: `sessions.csv` has six nights of 9 and 10 Dec and none after. The script below still holds. The build has changed since it was written; what changed is in [qa-2026-12-23.md](qa-2026-12-23.md), [qa-2026-12-24-play.md](qa-2026-12-24-play.md) and [qa-2026-12-24-recheck.md](qa-2026-12-24-recheck.md).

Goal: find out whether the game is funny and whether people want another night. The build is the full booth loop (attract → night → mission report → name → leaderboard → attract) with all the sprites and sounds (the sounds generated, not yet heard by Elena; list in `docs/probes/PICKS.md`). Running the booth: [booth-guide.md](booth-guide.md).

## Builds

- macOS: `build/macos/Moo.zip` (`tools/export.sh macos`)
- Web: https://moo.ontwrpn.com (publish the current commit with `tools/publish_web.sh`), or locally from `build/web/` (`tools/export.sh web`, then serve the folder, e.g. `python3 -m http.server 8080` inside it)
- iPhone: open https://moo.ontwrpn.com in Safari, sideways is better. A tap starts, left thumb flies, right thumb beams. Sound should play even with the silent switch on (iOS 17 and later); nobody has tried it on a real iPhone yet, so check it first. For full screen without Safari's bars: Share → Add to Home Screen, then open Moo from the home screen.
- Or from the source: `godot --path .`

Controls: left and right arrows; Space (or Enter, Z) — hold to beam, let go to hide. On the web, phones get a touch pad (left thumb flies, right thumb beams). Up and down only matter for the letters of a name and in the operator menu.

The game starts on the attract screen; a press starts a night. Between people, do nothing: after the leaderboard it returns to attract by itself. Before the first person, hold Esc for 2 s and reset the scores, so the board shows only today's players.

## Order

1. Elena: five nights. Do not read the rules first; play as a passer-by would.
2. One or two people who do not usually play games. Say only: "arrows and space". Do not explain the window.
3. The 5-second test: show someone 5 seconds of the game (no sound), then ask "what is this game about?"
4. Leave the booth running on attract and watch whether passers-by start a night on their own.

## Write down after each person

| Question | Notes |
|---|---|
| Did they laugh or smile? At what? | |
| Did they play a second night without being asked? | |
| 5-second test: what did they say the game was about? | |
| Did they work out on their own that they must let go when the window lights up? After how many catches? | |
| After a catch, could they say why they were caught? | |
| Did they notice the double points under a lit window, or the moon face? | |
| Did they notice the lamp behind the shutters (bright stripes, new since 10 Dec) as quickly as the shadow? | |
| Did they enter a name? Did they look at the leaderboard? | |
| Anything confusing, unfair or boring? | |

## Numbers

Every finished night adds a line to `sessions.csv` (duration, score, hour reached, end cause, who caught them). Print the summary:

```
godot --headless --path . -s tools/sessions_report.gd
```

On macOS the file is `~/Library/Application Support/Godot/app_userdata/Moo/sessions.csv`. If older rows are there, note how many lines it had before the playtest. The soak, `--demo` and video takes write to their own files (`soak_*`, `take_*`), so they can run on the playtest machine.

## Decision (Elena)

- Is it funny?
- Do people play again unasked?
- Is it clear in 5 seconds, and do they find "let go" on their own?
- Median night 60–90 s? (A night is capped at 90 s, so a median near 90 means most people survive to dawn; that is fine if they lose a life or two on the way.)

If not: tune the numbers (defaults in `scripts/core/tuning.gd`, overrides in `data/tuning.tres`) (farmer rhythm, lift times, `sink_rate`). If that does not help, go back to the other two designs (claw-machine cow, flashlight).


## Seen in the bot's nights (for the decision)

Over 1000 nights the careful bot beamed up 8–19 chickens a night, because chickens run into a lit beam. If players also end with "Wrong animal. Please re-read the briefing.", look at `chicken_remark_rate` first (the remark needs 18 chickens in a 90 s night), then `chicken_max` and `chicken_turn` (set them in `data/tuning.tres`).
