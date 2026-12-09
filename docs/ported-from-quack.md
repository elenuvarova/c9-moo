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

The table grows as the booth code is ported (plan tasks T6–T13).
