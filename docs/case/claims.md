# Claims and their sources

Every number and fact used in the submission (`docs/devpost.md`), the video (`docs/video-plan.md`), `README.md` and `AI_SHOWCASE.md`, with the command or file that proves it. First counted on 12 Dec 2026; the counts were redone on 23 Dec 2026 on branch `proto/greybox` at `6aa1808`, and the commits, the tests, the lines and the log's rows again on 24 Dec at `7154914`, after the fixes that followed the report (rows that report a run keep the date of that run). Late on 24 Dec every sentence of these texts was held against the code once more, and the inexact ones were corrected. Re-count on submission day and update every place that quotes a number.

| Claim | Value (23 Dec unless dated) | Source |
|---|---|---|
| Automated tests | 539, 0 failing (12 Dec: 307; 23 Dec: 395; 24 Dec, morning: 407, noon: 410, afternoon: 446) | the whole of `tests/`, its four folders side by side, on `606d2fe` on 24 Dec: 238 core + 60 game + 45 ui + 196 app; on Linux at `401692f`: 526 and 0, three times; on Windows at `f283a1a` (version 1.0): 539 and 0 |
| Test files | 36 | `ls tests/*/test_*.gd \| wc -l` |
| Commits | 206 at `e430527` (24 Dec, the build in the video); 149 at `8039864` | `git rev-list --count HEAD` |
| Built from 8 to 24 December 2026 | empty project `af79f30` on 8 Dec; commits per day on 8, 9, 10, 11, 12, 13, 23 and 24 Dec: 1 / 13 / 42 / 5 / 25 / 2 / 28 / 33 at `8039864` (the game's own code last changed on 24 Dec, in `8f4e6ef`) | `git log --format=%ad --date=short \| sort \| uniq -c` |
| Lines of GDScript in `scripts/` | 6,748 | `cat scripts/*/*.gd \| wc -l` |
| Sprites and sounds | 36 sprite files, 15 effects, 1 music theme (52) | `ls assets/sprites/*.png`, `assets/audio/sfx/*.wav`, `assets/audio/music/` |
| Every sprite and sound is PixelLab output or a PixelLab edit, except the effect `nerves.wav` (`tools/make_nerves_sound.py`, 24 Dec); logo built in Figma; icon composed by a script | | `assets/ASSETS.md`, `git log` per file (each sprite has one add commit) |
| Soak: 3000 booth cycles on the fixed build | `RESULT clean after 3000 runs`, nodes 21, objects 1823–1826, orphans 0, 469 s | `tools/soak.sh 3000`, 12 Dec 03:07, code as at `512671e` |
| Soak: 3000 booth cycles in a row, nothing leaks | `RESULT clean after 3000 runs`, objects 1819–1826, nodes 21, orphans 0 | `tools/soak.sh 3000` on a fresh clone of `1063810`, 12 Dec. Repeated on a fresh clone of `6aa1808` on 23 Dec: `RESULT clean after 3000 runs`, objects 1850–1857, nodes 21, orphans 0, and on a fresh clone of `1749ec8` on 24 Dec, after the fixes: `RESULT clean after 3000 runs`, objects 1848–1858, nodes 22 (the quit question is one more), orphans 0 ([qa-2026-12-23.md](../qa-2026-12-23.md)) |
| Two hours at normal speed | `RESULT clean after 72 runs` in 7306 s, objects 1849 on the first night and on the last, 38.7–38.8 MB, orphans 0 | `tools/soak.sh --hours 2` without a window on a fresh clone of `6aa1808`, 23 Dec 22:21 to 24 Dec 00:23, on a Mac busy with other work |
| Bot nights checked | 7,200 in the 10 Dec re-check (6 strategies × 1000 at 90 s, 4 × 300 at 60 and 150 s); 400 more for video takes on 12 Dec | `docs/recheck-evidence.md`; `tools/find_takes.gd` runs |
| Every look comes after a shadow of at least 0.6 s | 0 looks without a full shadow in 7,200 nights; pinned by `tests/core/test_safety.gd` (60 greedy nights, farmer, grandma and dog) | `docs/recheck-evidence.md`, `test_safety.gd` |
| The beam flashes no more than three times a second | 0.35 s relight lock (`Tuning.beam_relight`, `tests/core/test_safety.gd`); measured 0.5–1.5 flashes/s on recorded takes | `tools/check_flashes.py` as it was on 12 Dec (its method changed on 23 Dec), `docs/recheck-evidence.md` |
| Rules broken on purpose to test the tests | 52; 39 caught at first, all 52 after new tests | mutation note below |
| The third catch ends the night | `Tuning.lives = 3` | `scripts/core/tuning.gd`, `scripts/core/run.gd` |
| The first hour holds calves, cows, a scarecrow, some washing and one farmer; he looks out no earlier than the sixth second | chickens and the prize cow come from 01:00, grandma from 02:00, the dog from 03:00; the farmer's window stays dark for 6 s (`first_look_after`), and in 1000 bot nights the earliest look came at 7.33 s | `scripts/core/pasture.gd`, `scripts/core/tuning.gd`; the 1000 nights were run on 24 Dec by a scratch script, not kept in the repo |
| A player who lasts until dawn meets nearly every character | in 36 of the same 1000 nights grandma never looked out (the greedy bot; 49 with the careful one) | as above |
| Night lasts 90 s by default, 1:00–2:30 by the operator | `Tuning.run_time_cap = 90.0`; menu steps 60/90/120/150 | `scripts/core/tuning.gd`, `scripts/core/booth_config.gd`, `test_safety.gd` |
| Idle 20 s ends a night; name screen saves after 15 quiet seconds, 60 s at most; report and board 6 s each | `idle_limit`, `screen_idle_limit`, `name_time_max`, `result_time`, `board_time` | `scripts/core/tuning.gd` |
| Scores work offline | no network code in `scripts/`; scores in `user://scores.json` written through a temp file, read back, and renamed into place; the save before it is kept as `.bak` | `grep -rn "HTTP\|http" scripts` (none); `scripts/app/scores.gd` |
| Second-monitor leaderboard with the live score | `scripts/app/booth.gd`, `scripts/ui/leaderboard.gd` (`now playing: MOOS N`) | tests in `tests/app/test_booth.gd`, `tests/ui/test_leaderboard.gd`; not yet seen on a real second monitor |
| JetBrains Rider was the IDE; Claude ran inside it through JetBrains Air | `.idea/` committed; the agent's session reports product RD (Rider) build 263 | `air-ide whoami` in the agent's session; `AI_SHOWCASE.md` |
| Junie was not used for Moo | | no commit co-authored by Junie: `git log --format=%b \| grep -i "co-authored.*junie"` is empty |
| Who decided | `AI_SHOWCASE.md`, 79 rows: 54 Agent, 16 Elena, 1 Agent with texts for Elena, 1 Elena (story) with Agent (shots), 6 where Elena asked for it and the agent chose how, 1 not recorded | `awk` over the log's last column |
| Booth shell ported from Quack | file by file | `docs/ported-from-quack.md` |
| The catch stamp names what was in the beam (since 24 Dec from the second catch of a night; the first says HE or SHE SAW THE BEAM) | `CAUGHT - HE SAW THE BEAM` in take 06-catch of the video's cut v1.0 (seed 77, reckless from 72 s) | `tools/find_takes.gd -- 80 1 reckless@72`, `tests/game/test_arena.gd` |
| Tempo of the night theme | 96.4 BPM, loop of exactly 96 beats | onset autocorrelation of `assets/audio/music/night.wav`; loop length 59.77 s |

**Soak note.** The leak rule changed on 23 Dec (`9313c20`): the last sample now counts as the lowest of the last three after the warm-up. On 12 Dec the 1000-cycle soak of `1063810` reported `leak: objects 1825 -> 1826` while nodes and orphans stayed flat and the count moved between 1822 and 1826 without a trend; a 3000-cycle run of the same build ended `RESULT clean` in the same band. The rule of that day (last sample above the warm-up peak) could trip on ±1 of objects still in flight. The fixed build's 3000-cycle soak (row above) was clean.

**Mutation note.** On 12 Dec an agent broke 52 rules one at a time in a scratch clone (`b28bc52`) and ran the whole suite after each: 39 were caught. Tests were added for the 13 that survived (`9dd262e` and the commit after it), and all 13 were run again against them: all caught. Harness and logs were scratch files, not kept in the repo.

**Not claimed anywhere:** that people have played it at a booth (about five people played it on a laptop and on phones, as told by Elena on 26 Dec 2026; no session notes exist), that the sounds were heard (they were measured), that a person has played it on Windows (a script has, on GitHub's machine), or any player numbers beyond that.

## Re-count 13 Dec 2026 (ontwrpn.com case, Moo part)

At `e26dbe2`: 87 commits from 8 to 13 Dec (1 / 13 / 42 / 5 / 25 / 1 per day); 309 test cases, 0 failures; 36 sprite files, 14 effects, 1 music theme; no commit co-authored by Junie. Soak 3000 cycles, 7,200 bot nights and the 52 mutations are quoted from the 12 Dec rows above. On 13 Dec WOOF and "Hm." were redrawn with their tails at the speaker, the popups took "×" and an en dash, and the live build https://moo.ontwrpn.com serves `e26dbe2`. Still not claimed: a playtest, sounds heard by a person, a real phone.
