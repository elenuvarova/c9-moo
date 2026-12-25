# Code ported from Quack

Moo and Quack ([repository `elenuvarova/c9-quack`](https://github.com/elenuvarova/c9-quack)) are two separate games by the same author for the same hackathon. They share the booth code, not the game: Quack's rules live in its `Run`, `DriftSpawner` and friends; Moo's in its own `Run`, `Watcher`, `Pasture` and `Liftable`.

Source: `c9-quack`, branch `proto/greybox`, commit `2073116` (9 Dec 2026). Each file was copied together with its tests, and the tests were green before and after the renames (the input key `quack` became `beam`). The "Changes" column says what was changed at the port and what Moo added later.

| Moo file | From Quack | Changes |
|---|---|---|
| `addons/gdUnit4/` | same | none (GdUnit4 6.2.3, MIT) |
| `tools/test.sh` | same | none |
| `tools/export.sh` | same | game name in output paths |
| `export_presets.cfg` | same | game name, bundle id |
| `tests/core/test_smoke.gd` | same | none |
| `scripts/app/controls.gd`, `tests/app/test_controls.gd` | same | action `quack` → `beam` |
| `scripts/game/juice.gd`, `tests/game/test_juice.gd` | same | none; later an arc for the farmer's slipper |
| `scripts/app/sound.gd` | same | music path; the night theme loops from its import settings; Moo's beam hum has its own looping player with 60 ms fades; the operator menu holds the music and stops the hum |
| `scripts/game/style.gd` | same | only the generic helpers (`load_sprites`, `frame_count`, `texel_for`, `snap`); colours are Moo's |
| `scripts/app/session_log.gd`, `tests/app/test_session_log.gd` | same | column `level` → `hour` |
| `scripts/app/sessions_report.gd`, `tests/app/test_sessions_report.gd`, `tools/sessions_report.gd` | same | none; later a damaged row in the log no longer ends the report |
| `tools/contact_sheet.gd` | same | none |
| `assets/fonts/monogram.ttf`, `PressStart2P-Regular.ttf`, `PressStart2P-OFL.txt` | same | removed on 10 Dec (`74379eb`): Moo uses Luckiest Guy and Nunito |
| `scripts/core/score_table.gd`, `scripts/app/scores.gd`, `tests/core/test_score_table.gd`, `tests/app/test_scores.gd` | same | later: rude names show as MOO also when loaded; a damaged file is moved aside before it is overwritten |
| `scripts/core/booth_flow.gd`, `scripts/core/name_picker.gd`, `tests/core/test_booth_flow.gd`, `tests/core/test_name_picker.gd` | same | input key `quack` → `beam`; one comment. Later: rude names saved as MOO; the name screen's timer restarts only on a change of input |
| `scripts/core/booth_config.gd`, `operator_menu.gd`, `hold_toggle.gd` and their tests | same | menu row `Quack button` → `Beam button` (`press to hold, press to let go` / `hold and let go`), with a new test; comments speak of the beam and the night clock |
| `scripts/ui/screen_kit.gd` | same | night panel with a heading in lamp light instead of an editor window; `bug_key` → `kind_key`; Moo colours and fonts |
| `scripts/ui/leaderboard.gd`, `tests/ui/test_leaderboard.gd` | same | heading `TODAY'S TOP SAUCERS`; live line `now playing: MOOS N` (new test); Moo colours |
| `scripts/ui/name_entry.gd`, `scripts/ui/operator_menu_view.gd` | same | headings in the night panel; Moo colours |
| `scripts/ui/mission_report_view.gd`, `tests/ui/test_mission_report_view.gd` | new (replaces Quack's `ResultLogbook`) | Moo's own |
| `scripts/ui/attract.gd`, `tests/ui/test_attract.gd` | same shape (title, demo with a caption, board) | Moo's own title and captions; the caption strip lies along the bottom, over the grass |
| `scripts/app/main.gd`, `scenes/main.tscn`, `tests/app/test_main.gd` | same | key `beam`; `beam_lost` lets go of the toggle-hold latch; session log by hour; Moo's report, bots and sound names; each night plays on its own copy of the tuning, so a new night length reaches the next night; `--take` added later (row below); exported builds honour only `--board-window`, `--no-music` and, since 23 Dec, `--qa`; two new tests (toggle-hold after a catch, night length 60 and 150 s) |
| `scripts/dev/screens_preview.gd`, `scenes/dev/screens_preview.tscn` | same | Moo's screens and sample data; `--grab=<dir>` saves one still of each screen |
| `scripts/app/booth.gd`, `tests/app/test_booth.gd` | same | window title `Moo leaderboard` (new test); three board tests in `test_main.gd` |
| `scripts/dev/soak.gd`, `scenes/dev/soak.tscn`, `tools/soak.sh`, `tests/app/test_soak.gd` | same | `use_bot()`; the soak first fills both fonts' shaped-text caches (`warm_font_caches()`, new test), which otherwise filled over hundreds of nights and looked like a leak |
| `web/shell.src.html` → `web/shell.html`, `tools/make_web_shell.py` | same | the canvas fitting, touch pad, key release on hide/blur and `?sim`/`?pad` kept; the loader is Moo's own (a cow rising in the beam with the real download, a pop and `PRESS SPACE TO CONTINUE`); pad button `BEAM` sends Space. Later: until the loader is gone the game hears no key and no gamepad |
| `tools/publish_web.sh` | same | site `moo.ontwrpn.com`, repo `moo-web`, its own webhook and Coolify app |
| `tools/record_take.sh`, `--take=<seed>:<frame>` in `scripts/app/main.gd` | same | `:reckless` plays the take with `RecklessBot` (caught once, for the slipper); `:reckless@72` not before 72 s into the night |
| `tools/mix_take_sound.py` | same | reads each effect's own sample rate (Moo's are 44.1 kHz); lays the beam hum's loop under its logged stretches |
| `tools/find_takes.gd` | same | Moo's moments: aboard / lit_aboard, combo, caught (with what was in the beam), bark, hour, and the watchers' lamp, fake, shadow, look and hm; `reckless` for catches |

Everything listed was ported by 10 Dec (plan tasks T6–T13).

**23 Dec 2026.** The fixes Quack (22 Dec) and Busy Cat (23 Dec) made to this shared booth shell were brought over, each with a test that failed first: the name screen's time limit, every gamepad and the resting-button rule, the operator menu that closes by itself, the score files (`.bak`, `.tmp`, a locked file), the limiter, the second monitor, the web loader's messages, the build checks, the soak's watchdog and the senseless-input run, the `--qa` report and the browser and hardware checks built on it (`tools/web_play.cjs`, `tools/hands/check.py`, the two workflows). The list and the results are in [qa-2026-12-23.md](qa-2026-12-23.md).
