# Moo: stage 2 (the full booth) + tidy-up + groundwork for art and sound

Approved by Elena on 10 Dec 2026.

**Goal:** by the 13 Dec playtest the grey box becomes the full booth game: attract with a bot → night → mission report → name → leaderboard → attract, with the operator menu, a leaderboard window, a 1000-night soak and a web build with a touch pad.

**Architecture:** the game rules (`scripts/core/`: `Run`, `Watcher`, `Pasture`, `Beam`) do not change. The booth code is not rewritten but ported from `c9-quack` (branch `proto/greybox`, commit `2073116`) together with its tests. Only four things are Moo's own: the bots (`UfoBot`, `HeroBot`), the report screen, the attract screen and the web loading screen.

**Stack:** Godot 4.7.2, GDScript, GdUnit4 6.2.3 (`tools/test.sh`), exports with `tools/export.sh`.

**Spec:** `docs/design.md` (rules), `docs/plan.md` (tasks T8–T14), `.junie/guidelines.md` (how to work), `docs/ported-from-quack.md`.

## Context

Stage 1 closed a day early: T1–T7 were done on 9 Dec, 101 tests green, web and macOS builds in `build/`. Art started ahead of plan: 19 sprites in `assets/sprites/` are drawn by `scripts/game/arena.gd`, with flat shapes as a fallback.

Missing: all of stage 2. `scripts/app/main.gd` only does title → night → text report. No leaderboard, name entry, attract, bots, operator menu, second-monitor window, soak, web shell or touch pad. No sounds yet.

`docs/plan.md` put stage 2 on 14–16 Dec, after the playtest. **Decision: start it now, 10–12 Dec.** (1) The booth code does not depend on balance, so the playtest cannot cancel it; (2) a playtest with attract and a leaderboard answers "do people play again unasked" more honestly; (3) 14–16 Dec are freed for playtest fixes and an early start on art. The 13 Dec playtest stays.

Deadlines: 12 Jan 20:00 CET; Moo is submitted on 10 Jan; milestone "the game with art and sound at a link" on 30 Dec.

## Needs a separate yes from Elena

| What | When | Without it |
|---|---|---|
| Start stage 2 before the playtest | now (approving this plan) | wait until 14 Dec |
| T14: `moo.ontwrpn.com` (private `moo-web` repo, Cloudflare record, Coolify app, webhook) | by 12 Dec | playtest from a local build |
| Attract texts (Task 6) | when reviewing Task 6 | the proposed ones stay |
| Second monitor: look at the leaderboard window | by 30 Dec | checked by tests only |
| A real "moo" recorded on a phone | by 28 Dec | a synthetic sound |

Not touched without a separate yes: DNS, Coolify, a new repository, making the repository public, `main`.

## Global constraints

- Test first, see it fail for the right reason, then code, then the whole suite (`tools/test.sh`, never GdUnit directly).
- Logic without nodes lives in `scripts/core/`; `scripts/ui/` and `scripts/game/` only draw. Balance numbers and screen times only in `Tuning` (group "Booth").
- The input key is `"beam"` everywhere: `{"move": Vector2, "beam": bool}`. Ported code and tests keep no `quack`, `duck`, `bug`, `FIXED` (check: `grep -rniE 'quack|duck|\bbug' scripts tests` is empty).
- 320×180 canvas, fonts `Style.BODY` (multiples of 8) and `Style.DISPLAY` (multiples of 4). Text in the game and docs is English.
- No more than three flashes a second; a hint is never colour alone.
- New sprites and sounds only after Elena has seen them; every file in `assets/ASSETS.md`.
- Commit after each task on `proto/greybox`, push to the private `origin`; a row in `AI_SHOWCASE.md` and rows in `docs/ported-from-quack.md`.
- Quack → Moo colours: `BG`→`SKY`, `GUTTER`→`SKY_LOW`, `LINE_NO`→`MUTED`, `DUCK`→`GOLD`, `QUACK`→`LAMP`.

## Review focus

1. A player mashing from the end of the night cannot skip the report, the name or the board (they wait for 0.5 s of released button). Task 2.
2. A broken scores file or a read-only disk: an empty table, the booth keeps running. Task 1.
3. A second day in a row: yesterday's scores do not push today's name out when trimming to 100. Task 1.
4. Toggle-hold and a catch: after `Run.beam_lost` the latch lets go, and the next press lights the beam rather than only unlatching. New test in Task 7.
5. The operator sets a 60 or 150 s night: the next night uses it, the clock reaches 05:00, all five hours happen. New test in Task 7.
6. The monitor is unplugged mid-day: the window closes, the board returns to attract. Task 8.
7. The web tab is hidden with the beam held: the key is released. Manual check in Task 10.

## Schedule

| Day | Tasks |
|---|---|
| Thu 10 Dec | 0 (tidy-up), 1–3 (scores, screen flow, settings and menu), 4 (bots) |
| Fri 11 Dec | 5–7 (screens, attract, new `Main`), 8 (leaderboard window) |
| Sat 12 Dec | 9 (1000-night soak), 10 (web shell and pad), 11 (builds, booth guide), 12 if yes |
| Sun 13 Dec | **Playtest** with `docs/playtest.md` on the full build; a quiet two-hour soak at night |
| 14–16 Dec | Playtest fixes (numbers in `data/tuning.tres`), start of stage 3 |
| 17–30 Dec | Stage 3: art and sound, milestone 30 Dec |
| 4–10 Jan | Stages 4–5 as in `docs/plan.md` |

## Tasks

- **Task 0. Tidy-up after the early art.** This file; `docs/plan.md` (T0.5 done, stage 2 started early, stage 3 progress); a row per sprite in `assets/ASSETS.md`; `AI_SHOWCASE.md` rows for the style pick and three art passes; README status; ground at y 160 in `docs/design.md` and `.junie/guidelines.md`.
- **Task 1. Leaderboard (T8.1).** Port `ScoreTable`, `Scores` and their tests unchanged.
- **Task 2. Screen flow and name entry (T8.2).** Port `BoothFlow`, `NamePicker`; the only logic change is the input key `"beam"`.
- **Task 3. Booth settings, operator menu, toggle-hold (T8.3).** Port `BoothConfig`, `OperatorMenu`, `HoldToggle`, `OperatorMenuView`; menu row "Beam button".
- **Task 4. Bots (T9), Moo's own.** `UfoBot.decide(run, dt) -> {"move", "beam"}`: taps on menus once a second; beam off and still while any window is lit; aims at the cow with the most progress (ties: nearest), skipping cows by a sleeping dog; beam on within 2 px. `HeroBot extends UfoBot`: holds through the lamp, lets go only at a shadow or a look (so it scores "NERVES x2"), ignores the dog and takes the prize cow first. Neither can be caught: both let go by the start of the shadow, which lasts at least 0.6 s. Tests over 30 seeded nights.
- **Task 5. Screen kit and screens (T10.1).** `ScreenKit`, `Leaderboard`, `NameEntry` from Quack with Moo colours and a night panel; `MissionReportView` (haul as sprites with `x<count>`, `MOOS`, remark, prompt only when the flow takes a press) with a pure `layout()`.
- **Task 6. Attract (T10.2).** Title over the bot's night, then the bot with a caption, then today's board. Proposed texts: `MOO`, `HOLD: beam a cow up`, `LIT WINDOW: let go, be the moon`, `PRESS TO PLAY`; captions `SHH. YOU ARE THE MOON` / `WINDOW LIT: LET GO` / `HOLD TO BEAM UP` / `FLY OVER A COW`.
- **Task 7. New `Main` (T10.3).** Port Quack's `Main` with Moo's report, bots, sound names and launch flags (`--demo`, `--no-music`, `--board-window`, `--screens-preview`, `--grab=<dir>`); keep `Controls.ensure()`, the hidden mouse, the tuning copy and `sessions.csv`. Two new tests (review focus 4 and 5).
- **Task 8. Leaderboard window on a second monitor (T11).** Port `Booth`; window title "Moo leaderboard".
- **Task 9. Soak (T12).** Port `soak.gd`, `tools/soak.sh`; `tools/soak.sh 1000` must print `RESULT clean`. A two-hour quiet soak on the night of 13 Dec.
- **Task 10. Web shell, loading screen, touch pad (T13).** Port Quack's shell; the loader is a cow rising in the beam with the real load progress; the pad is a stick and a `BEAM` button.
- **Task 11. Builds and docs for the playtest.** `docs/booth-guide.md`, updated `docs/playtest.md`, ticks in `docs/plan.md`; web and macOS builds; one full loop by hand.
- **Task 12. `moo.ontwrpn.com` (T14), only after a yes.**

## After stage 2: stage 3 backlog (art and sound, 14–30 Dec)

| Group | Needed |
|---|---|
| UFO and beam | the beam (a polygon now), the tumble after a catch, UFO ↔ moon transition, a real moon in the sky |
| House and people | silhouette in the window, the farmer leaning out, the angry farmer, grandma in the attic, shutters, `!`, the flying slipper |
| Yard | washing line, bark meter by the kennel, the dog asleep and walking |
| HUD and words | life icons, pop-ups `+2`, `NERVES x2`, `DOUBLE MOO`, `CAUGHT`, `Hm.`, `WOOF` |
| Screens | the `MOO` logo, the report sheet with a stamp, name and board styling, favicon and web icon |
| Sound (names already called in code) | `moo`, `pop`, `combo`, `bark`, `hour`, `slipper`, `lamp`, `shutters`, `confirm`, `blip`, `reset`; plus a rooster, "Hm.", the beam hum; music `assets/audio/music/night.mp3` only during the night |

## Verification (all of stage 2)

1. `tools/test.sh` green; roughly 300 tests, up from 101.
2. `grep -rniE 'quack|duck' scripts tests` empty.
3. `tools/soak.sh 1000`: `RESULT clean`.
4. `godot --path . -- --demo --grab=<dir>`: all five screens in the frames; a contact sheet for Elena.
5. By hand in `Moo.app`: the full loop; hold Esc 2 s, set the night to 60 s, turn on toggle-hold, reset the scores; a restart keeps scores and settings.
6. Web: `?sim`, `?pad`, four widths, hiding the tab with the beam held.
7. 13 Dec: the playtest with `docs/playtest.md`, then `godot --headless --path . -s tools/sessions_report.gd`.
