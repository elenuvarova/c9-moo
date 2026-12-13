# Claims and their sources

Every number and fact used in the submission (`docs/devpost.md`), the video (`docs/video-plan.md`), `README.md` and `AI_SHOWCASE.md`, with the command or file that proves it. Counted on 12 Dec 2026 on branch `proto/greybox`; re-count on submission day and update every place that quotes a number.

| Claim | Value (12 Dec) | Source |
|---|---|---|
| Automated tests | 307, 0 failing | `grep -r "func test_" tests \| wc -l`; `tools/test.sh` → `Overall Summary: 307 test cases \| 0 errors \| 0 failures` |
| Test files | 30 | `ls tests/*/test_*.gd \| wc -l` |
| Commits | 78 at `512671e` | `git rev-list --count HEAD` |
| Built from 8 to 12 December 2026 | empty project `af79f30` on 8 Dec; commits per day 1 / 13 / 42 / 5 / 17 at `512671e` | `git log --format=%ad --date=short \| sort \| uniq -c` |
| Lines of GDScript in `scripts/` | 4,862 | `cat scripts/*/*.gd \| wc -l` |
| Sprites and sounds | 36 sprite files, 14 effects, 1 music theme (51) | `ls assets/sprites/*.png`, `assets/audio/sfx/*.wav`, `assets/audio/music/` |
| Every sprite and sound is PixelLab output or a PixelLab edit; logo built in Figma; icon composed by a script | | `assets/ASSETS.md`, `git log` per file (each sprite has one add commit) |
| Soak: 3000 booth cycles on the fixed build | `RESULT clean after 3000 runs`, nodes 21, objects 1823–1826, orphans 0, 469 s | `tools/soak.sh 3000`, 12 Dec 03:07, code as at `512671e` |
| Soak: 3000 booth cycles in a row, nothing leaks | `RESULT clean after 3000 runs`, objects 1819–1826, nodes 21, orphans 0 | `tools/soak.sh 3000` on a fresh clone of `1063810`, 12 Dec |
| Bot nights checked | 7,200 in the 10 Dec re-check (6 strategies × 1000 at 90 s, 4 × 300 at 60 and 150 s); 400 more for video takes on 12 Dec | `docs/recheck-evidence.md`; `tools/find_takes.gd` runs |
| Every look comes after a shadow of at least 0.6 s | 0 looks without a full shadow in 7,200 nights; pinned by `tests/core/test_safety.gd` (60 greedy nights, farmer, grandma and dog) | `docs/recheck-evidence.md`, `test_safety.gd` |
| No more than three flashes a second | 0.35 s relight lock (`Tuning.beam_relight`, `tests/core/test_safety.gd`); measured 0.5–1.5 flashes/s on recorded takes | `tools/check_flashes.py`, `docs/recheck-evidence.md` |
| Rules broken on purpose to test the tests | 52; 39 caught at first, all 52 after new tests | mutation note below |
| Night lasts 90 s by default, 1:00–2:30 by the operator | `Tuning.run_time_cap = 90.0`; menu steps 60/90/120/150 | `scripts/core/tuning.gd`, `scripts/core/booth_config.gd`, `test_safety.gd` |
| Idle 20 s ends a night; name screen saves after 15 s; report and board 6 s each | `idle_limit`, `screen_idle_limit`, `result_time`, `board_time` | `scripts/core/tuning.gd` |
| Scores work offline | no network code in `scripts/`; scores in `user://scores.json` written through a temp file and a rename | `grep -rn "HTTP\|http" scripts` (none); `scripts/app/scores.gd` |
| Second-monitor leaderboard with the live score | `scripts/app/booth.gd`, `scripts/ui/leaderboard.gd` (`now playing: N MOOS`) | tests in `tests/app/test_booth.gd`, `tests/ui/test_leaderboard.gd`; not yet seen on a real second monitor |
| JetBrains Rider was the IDE; Claude ran inside it through JetBrains Air | `.idea/` committed; the agent's session reports product RD (Rider) build 263 | `air-ide whoami` in the agent's session; `AI_SHOWCASE.md` |
| Junie was not used for Moo | | no commit co-authored by Junie: `git log --format=%b \| grep -i "co-authored.*junie"` is empty |
| Who decided | `AI_SHOWCASE.md`, 53 rows: 38 Agent, 12 Elena, 1 Agent with texts for Elena, 1 Elena (story) with Agent (shots), 1 not recorded | `awk` over the log's last column |
| Booth shell ported from Quack | file by file | `docs/ported-from-quack.md` |
| The catch stamp names what was in the beam | `CAUGHT - PRIZE COW AT 84%` in take 06-catch (seed 19, reckless from 72 s) | `tools/find_takes.gd -- 80 1 reckless@72`, `tests/game/test_arena.gd` |
| Tempo of the night theme | 96.4 BPM, loop of exactly 96 beats | onset autocorrelation of `assets/audio/music/night.wav`; loop length 59.77 s |

**Soak note.** On 12 Dec the 1000-cycle soak of `1063810` reported `leak: objects 1825 -> 1826` while nodes and orphans stayed flat and the count moved between 1822 and 1826 without a trend; a 3000-cycle run of the same build ended `RESULT clean` in the same band. The rule (last sample above the warm-up peak) can trip on ±1 of objects still in flight. The fixed build's 3000-cycle soak (row above) was clean.

**Mutation note.** On 12 Dec an agent broke 52 rules one at a time in a scratch clone (`b28bc52`) and ran the whole suite after each: 39 were caught. Tests were added for the 13 that survived (`9dd262e` and the commit after it), and all 13 were run again against them: all caught. Harness and logs were scratch files, not kept in the repo.

**Not claimed anywhere:** that people have played it at a booth (no playtest yet), that the sounds were heard (they were measured), that it runs on Windows or a real phone (not yet tried), or any player numbers.

## Re-count 13 Dec 2026 (ontwrpn.com case, Moo part)

At `e26dbe2`: 87 commits from 8 to 13 Dec (1 / 13 / 42 / 5 / 25 / 1 per day); 309 test cases, 0 failures; 36 sprite files, 14 effects, 1 music theme; no commit co-authored by Junie. Soak 3000 cycles, 7,200 bot nights and the 52 mutations are quoted from the 12 Dec rows above. On 13 Dec WOOF and "Hm." were redrawn with their tails at the speaker, the popups took "×" and an en dash, and the live build https://moo.ontwrpn.com serves `e26dbe2`. Still not claimed: a playtest, sounds heard by a person, a real phone.
