# Moo: plan from an empty project to the 10 January submission

Approved by Elena on 9 Dec 2026. The game rules are in [design.md](design.md); this file lists the tasks, their tests and their dates. Tick a box when its commit lands.

**Architecture:** the whole game is computed in plain classes without nodes (`scripts/core/`, one method `Run.step(dt, move, beam_held)`); scenes only draw the state. The booth wrapper (screens, scores, operator menu, second window, soak, web shell) is ported from `c9-quack`, not rewritten.

**Permissions that came with the approval:** commit task by task to `proto/greybox` and push to the private `origin`; up to 20 PixelLab probe pictures. DNS, Coolify, a new `moo-web` repo, making the repo public and merging into `main` each need a separate yes.

## Watch for (each has a test in its task)

1. Mashing the button: the beam never flashes more than three times a second (T1).
2. The button held from launch, through a catch, or forever: after a catch the beam stays off until the button is released and pressed again; a held button counts as a player, so it never ends the night as idle (changed 10 Dec 2026 after re-check B1: holding through a catch used to throw the night away) (T1, T4).
3. Two watchers and the dog at once: every look still has its own shadow of at least 0.6 s (T2).
4. Run cap set to 60 or 150 s: all five hours happen and the clock ends exactly at 05:00 (T4, T6).
5. Thousands of runs: node and object counts do not grow (T12).

## Stage 0. Setup (10 Dec)

- [x] T0.1 Repo tidy: `proto/greybox`, ignore tool scratch, commit `.idea`.
- [x] T0.2 Tests run: GdUnit4 6.2.3 and `tools/test.sh` from Quack.
- [x] T0.3 Project settings and exports as in Quack; the web build opens.
- [x] T0.4 Docs: this file, `design.md`, `ported-from-quack.md`, `.junie/guidelines.md`, `AI_SHOWCASE.md`, README.
- [x] T0.5 Three probe pictures in PixelLab (one frame in three night palettes, plus close-ups); Elena picks a direction or rejects all. Five probes made; Elena picked E-kawaii on 9 Dec (`docs/probes/PICKS.md`).
- [x] T0.6 Devpost gallery check: not published yet on 9 Dec; re-check later (see design.md).

## Stage 1. Grey box (10–12 Dec), check on 13 Dec

- [x] T1 `Tuning` and `Beam` (0.35 s relight lock, `cut()` until the button is released).
- [x] T2 `Watcher`: SLEEP → LAMP → SHADOW → LOOK → SLEEP, fakes, `bark()`, `look_after()`, `scold()`; shadow never under 0.6 s.
- [x] T3 `Liftable` and `Pasture`: seven kinds, herd of four, prize cow, chickens that follow the beam, the dog.
- [x] T4 `Run`: lift and sink, freeze while watched, shared pull, double points, combo, catches with 2.5 s of protection, grandma, dog barks, hours, end causes.
- [x] T5 `MissionReport`: haul lines, base's remark, end title.
- [x] T6 Grey-box arena and HUD (night clock).
- [x] T7 Short loop, `sessions.csv`, builds for the playtest, `docs/playtest.md`.

**13 Dec, Elena decides:** is it funny; do people play again unasked; is it clear in 5 seconds (and do they work out on their own that they must let go); after a catch, do they understand why; median run 60–90 s. If not, tune the numbers; if that fails, go back to the other two designs.

## Stage 2. Full booth game (14–16 Dec)

Started early, on 10 Dec, by Elena's decision; the 13 Dec playtest stays. Step-by-step plan: [superpowers/plans/2026-12-10-stage-2-booth.md](superpowers/plans/2026-12-10-stage-2-booth.md).

- [x] T8 Port scores and the screen state machine with their tests; no `quack` left in `scripts/` or `tests/`.
- [x] T9 `UfoBot` (careful) and `HeroBot extends UfoBot` (greedy, for attract).
- [x] T10 All screens: attract → play → report → name → board → attract.
- [x] T11 Leaderboard window on a second monitor; inline on one screen and on the web.
- [x] T12 Soak: 1000 runs with no growth (done 10 Dec: `RESULT clean`); two hours at normal speed (done 23 Dec without a window: 72 nights, 1849 objects on the first and on the last; [booth check](qa-2026-12-23.md)).
- [x] T13 Web shell with a cow-in-the-beam loading screen (shapes until sprites are approved), touch pad with a four-way stick and a BEAM button.
- [x] T14 `moo.ontwrpn.com` *(Elena's yes on 10 Dec)*: private `moo-web` repo with built files, nginx with noindex, Coolify auto-deploy on push; publish with `tools/publish_web.sh`.

## Stage 3. Art and sound (17–30 Dec)

Started ahead of plan on 9 Dec: three art passes in the arena (probes v1–v3) brought 19 sprites into `assets/sprites/` (background, house, cow with walk and float, calf, prize cow, chicken, dog, kennel, scarecrow, laundry, farmer, UFO and the moon disguise); shapes remain the fallback for everything else.

By 10 Dec every group of the stage-3 list has a first version in the game: beam, tumble and moon swap; shutters, slipper, angry farmer, grandma; washing line, bark pips, sleeping dog; outlined words, bubbles, stamps, saucer lives; the MOO logo and the report stamp; 14 sounds and a looping night theme. What is left for stage 3 is Elena's verdict on each (`docs/probes/PICKS.md`), above all on the sounds, which nobody has heard yet, and her own recorded moo.

Elena picked the style and the reference sprites; for the later sprites she asked the agent to pick (see `AI_SHOWCASE.md`). Order: UFO and beam → cows → house and farmer → junk and yard → background → HUD and stamps → screens → sound. **Milestone 30 Dec:** the full game with art and sound at a working web link. 31 Dec – 3 Jan: rest and reserve.

## Stage 4. Polish (4–6 Jan)

Balance from live `sessions.csv`; juice; flash and colour checks (done early, 10 Dec); a two-hour run on the final build with Wi-Fi off on two monitors; re-check the Devpost gallery.

## Stage 5. Submission (7–10 Jan)

Takes tool (ported 10 Dec: `tools/find_takes.gd`, `tools/record_take.sh`, sound mixed by `tools/mix_take_sound.py`), video 2:30–2:45 with subtitles, README, `AI_SHOWCASE.md`, Devpost text, final branch review and merge *(after Elena's yes)*, public repo *(after Elena's yes)*, `v1.0` with builds. **Submit Moo on 10 Jan**, Quack on 11 Jan; 12 Jan until 20:00 CET is reserve only.
