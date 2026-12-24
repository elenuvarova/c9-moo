# Moo: rules for coding agents

Game rules are in `docs/design.md`; what was done so far, and who decided, is in `AI_SHOWCASE.md`. Read both first. The booth code came from `c9-quack`; see `docs/ported-from-quack.md`.

## Project

- Godot 4.7.2, GDScript only (C# does not export to the web), Compatibility renderer.
- 320×180 canvas, integer scaling, Nearest filter. Play field is `Rect2(0, 12, 320, 168)` under a 12 px HUD strip; the ground is at y 160.
- Booth mini-game for the Cloud9 × JetBrains hackathon, Category 3. Deadline 12 Jan 2027, 20:00 CET; we submit Moo on 10 Jan.

## Architecture

- `scripts/core/` holds the game logic. These are plain `RefCounted` classes with no nodes: `Run.step(dt, move, beam_held)` advances the game. Tests, the bots, the attract screen and the soak test all drive this same class.
- `scripts/game/` and `scripts/ui/` only draw what they find in a `Run`. Keep logic out of them.
- `scripts/app/` holds the screens and plumbing.
- Every balance number lives in `Tuning` (`scripts/core/tuning.gd`, values in `data/tuning.tres`). Never hard-code a balance number in logic.

## How to work

- Test first, always. Write the GdUnit4 test, run it and **see it fail for the right reason**, then write the code, then run the whole suite.
- Run tests with `tools/test.sh` (all) or `tools/test.sh res://tests/core/test_run.gd` (one file). Exit code 0 means green.
- Build with `tools/export.sh [web|macos|windows|all]` into `build/`.
- Commit after each task. Use a short imperative subject that says what the player or developer gets.
- After each task, add one row to `AI_SHOWCASE.md`: date, task, what the agent did, what was kept or rejected, who decided. This is hackathon evidence. Keep it honest.
- Text in the game, README and docs is in English. Talk to Elena in Russian, in plain words.

## Do not

- Do not add or replace sprites without Elena seeing them first. List every art and audio file with its source in `assets/ASSETS.md`.
- Do not add Cloud9 or JetBrains logos, or technology mascots.
- Without Elena's explicit yes, do not change DNS, Coolify or Cloudflare, do not make the repository public, and do not push to `main`.
- Do not delete `.idea/` from git. It is evidence of JetBrains use.

## Known traps

- A new `class_name` file is invisible to the test run until Godot rescans. `tools/test.sh` runs `--import` first, so always use the script and never call GdUnit directly.
- `tools/test.sh` passes `--remote-debug tcp://127.0.0.1:0` so a parse error cannot hang headless Godot at a `debug>` prompt. The two "Remote Debugger … port" error lines in the output are expected.
- `docs/` and `build/` contain `.gdignore`, so Godot does not import images from them. Keep it that way.
- Float sums such as `1.0 + 0.6` land just under `1.6`. Compare timers with a margin (`_EPS = 0.0001`).
