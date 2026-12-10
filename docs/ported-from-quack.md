# Code ported from Quack

Moo and [Quack](https://github.com/elenuvarova/c9-quack) are two separate games by the same author for the same hackathon. They share the booth code, not the game: Quack's rules live in its `Run`, `DriftSpawner` and friends; Moo's in its own `Run`, `Watcher`, `Pasture` and `Liftable`.

Source: `c9-quack`, branch `proto/greybox`, commit `2073116` (9 Dec 2026). Each file was copied together with its tests, and the tests were green before and after the renames (the input key `quack` became `beam`).

| Moo file | From Quack | Changes |
|---|---|---|
| `addons/gdUnit4/` | same | none (GdUnit4 6.2.3, MIT) |
| `tools/test.sh` | same | none |
| `tools/export.sh` | same | game name in output paths |
| `export_presets.cfg` | same | game name, bundle id |
| `tests/core/test_smoke.gd` | same | none |
| `scripts/app/controls.gd`, `tests/app/test_controls.gd` | same | action `quack` → `beam` |
| `scripts/game/juice.gd`, `tests/game/test_juice.gd` | same | none |
| `scripts/app/sound.gd` | same | music path; no loop points until there is music |
| `scripts/game/style.gd` | same | only the generic helpers (`load_sprites`, `frame_count`, `texel_for`, `snap`); colours are Moo's |
| `scripts/app/session_log.gd`, `tests/app/test_session_log.gd` | same | column `level` → `hour` |
| `scripts/app/sessions_report.gd`, `tests/app/test_sessions_report.gd`, `tools/sessions_report.gd` | same | none |
| `tools/contact_sheet.gd` | same | none |
| `assets/fonts/monogram.ttf`, `PressStart2P-Regular.ttf`, `PressStart2P-OFL.txt` | same | none |
| `scripts/core/score_table.gd`, `scripts/app/scores.gd`, `tests/core/test_score_table.gd`, `tests/app/test_scores.gd` | same | none |
| `scripts/core/booth_flow.gd`, `scripts/core/name_picker.gd`, `tests/core/test_booth_flow.gd`, `tests/core/test_name_picker.gd` | same | input key `quack` → `beam`; one comment |
| `scripts/core/booth_config.gd`, `operator_menu.gd`, `hold_toggle.gd` and their tests | same | menu row `Quack button` → `Beam button` (`press to hold, press to let go` / `hold and let go`), with a new test; comments speak of the beam and the night clock |

The table grows as the booth code is ported (plan tasks T6–T13).
