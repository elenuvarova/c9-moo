# The widest re-check, evening of 24 Dec 2026

Elena asked for the most careful re-check agents can do, and then for everything it found to be fixed. Read on the build `3a40b36`, the one on moo.ontwrpn.com at the time; the fixes are the commits from `eca1811` on, on the site since the same evening as `e430527`.

**These are scripts, simulated people and agents reading code, not people.** Nobody has played Moo at a booth yet, nothing was heard, and no real phone, gamepad or second monitor was used.

## How it was checked

| Who | What they did | What came out |
|---|---|---|
| Cloud, Linux | The whole suite three times, 3,000 simulated nights, 23,700 nights added up point by point | 446 of 446 each time; every night adds up |
| Cloud, Linux | Fifteen days of a booth in fast motion: 8,000 visits, 8,814 nights, 49 restarts, 16,478 boards compared with an independent count | Two faults, both also found by the readers: today's names lost after a restart over a full table, and a cut-off row in the log. Memory 40.3 → 41.4 MB, flat |
| Cloud, Linux | Random hands for thousands of screens (`tools/soak.sh --monkey`) | 52 of 60 seeds clean; in the other 8 the check itself was wrong about the last tumble |
| Three readers | Read the rules, the booth code and the storage code, and proved what they claimed with small programs | Most of the list below |
| One saboteur | Broke 50 lines on purpose to see whether a test notices | 27 noticed, 4 changed nothing, 19 did not: those are now covered, but for a few that only a picture can show |
| One in the browser | 346 checks in Chromium, phone, laptop and a laptop with a touch screen | The dead mouse, the diagonal, two fingers |
| One on pictures only | Every screen, looked at as a newcomer | Covered saucer, crowded words, cut-off pictures |
| One on documents | Every number and claim against the code | 25 statements that were no longer true (`914a086`) |

## What was wrong, and is fixed

Each fix has a test that failed first. The points, the lives and the timing of the looks are as they were, but for one: a new prize cow now really comes 12 s after one is taken.

**What could spoil a visit or a day**

| What happened | Commit |
|---|---|
| In "press to hold", a press in the tumble after a catch lit the beam by itself when the tumble ended: a second life gone in 20 of 20 tries. A button kept down got no LET GO, and the night ended after 20 s | `8b07e94` |
| A pad leaning on its stick at 31–50 % was never given up on and flew the saucer at full speed | `eca1811` |
| A trembling stick flicked through the operator menu, the letters of a name and the settings up to 30 times a second | `c75b702` |
| After a restart over a full table, today's ten names were gone from the board | `74055de` |
| A scores file held by another program could bring the old names back after Reset scores, or cost the last save | `fef3983`, `dfb6c3a` |
| A power cut in the middle of saving put the operator's settings back to the defaults | `5892906` |
| A row cut off in the session log swallowed the next night | `41a5f78`, `27f37ee` |
| On the website, one touch on a computer with a touch screen killed the mouse for good | `3cc9aae` |
| On a phone, a slanted push changed the letter and moved to the next box at once | `f02158c`, `7a93f0d` |

**What a visitor sees**

| What happened | Commit |
|---|---|
| The demo's caption covered the saucer and the pilot | `5d6174c`, `d6762ee` |
| One passing press on an abandoned report put "AAA" on the board | `4453c67` |
| "HE SAW THE BEAM" was gone before it could be read: now two seconds | `87e74c2` |
| Words lay over the saucer, the lit window's sign and the stamp | `cc56f0e` |
| "3× MOO" and "double moo", "LONG JOHNS" and "trousers", "PRIZE COW" and "prize" were the same things | `f835a6d` |
| Cows on the report ran into each other at full HD; dots ran into wide names on the board | `4e56899`, `d2fb2f4` |
| HOLD was said to the title's own bot, and to people who do hold | `4dbd30a` |
| A stick pushed up flew the saucer sideways; a trembling one kept an empty night going | `6b23c98`, `3ca8d48` |
| The beam could light again in the last frame of the third catch | `3414d4a` |
| A report still up at midnight counted for the day before | `ccac307` |
| On a slow keyboard a held Cmd+Q counted as a second press. The question now says "wait a second, then do it again" | `9a28a74` |
| The prompt said SPACE to someone who had just touched the screen | `84eeca3` |
| The web page: the failed loading screen did not fit, the loader taught "hold" on a stand set to "press", the BEAM button did not look like the one the prompts draw, clicks beside the field did nothing, the beam went off when one of two fingers lifted | `bd6c2d8`, `f35a9f4`, `c175338`, `485a1f9`, `1de2f53`, `edacd07` |

## The fixed build

| Check | Result |
|---|---|
| Tests | 539 of 539 on the Mac (`606d2fe`); 526 of 526 on Linux, three times (`401692f`) |
| Nights in a row | 1,000 on the Mac and 3,000 on Linux, clean: objects and memory flat |
| Random presses | 60 seeds of 40 visits each on Linux, all clean |
| Chromium | every ordinary scenario passed. One check of the title's timing failed on a busy Mac: the check's own clock was wrong, not the game's (7 s each time); corrected |
| WebKit, the engine of Safari | 331 checks, no failure |
| Firefox, on Linux | 18 scenarios, no failure left. Two checks of the sound failed on a machine without a sound card and passed once it had a virtual one |
| Long visits, every remark and stamp, odd keyboards, zoom, four screen sizes; Chromium on Linux | 41 of 42 scenarios (`0fb8cb2`). One failure in a phone visit was the script's own: it lifted a finger that was already up (`de2340e`). The other, "Earth is out of cows", needs 30 points in a 60 s night and the scripted player did not get there in two tries of four nights. It now gets up to twelve; on the Mac the remark came on nights 2 and 7. It has not been run on Linux again |
| Balance before and after, 1000 nights of each simulated player on Linux (`3a40b36` and `401692f`) | prize cows come less often, so the mean score is 2–4 % lower at 90 to 150 s and less than a point lower at 60 s. The best tenth of nights lost more (greedy, 150 s: 100 to 95). Endings by the third catch, length of the night and cows aboard did not move beyond chance |
| After the second reviewer's fixes | 56 checks in Chromium, 42 in WebKit, 300 nights in a row and 3 seeds of random presses: no failure |
| Flashes, WCAG 2.3.1 | at most 10 of 66 parts of the picture flash more than three times a second (16 would fail) |
| Live site | published from a fresh clone of `e430527` on Elena's word; the four main files are the same there and in the build. Headless and silent in Chromium, WebKit and an emulated phone: the page loads, a night starts, the first cow comes aboard, no errors. On the phone a finger closed the loader and a key played the night |
| Mac and Windows builds | `build/`, stamp `acb1fc6`: the same game, only documents and a check changed after `e430527`. The Mac app built from `e430527` ran without a window and without an error. Nobody ran that `Moo.exe`: GitHub did not start the Windows stand-in. It ran the same night once the repository was public, on version 1.0 (`f283a1a`): the full visit passed on Windows and on a Mac that did not build it, and all 539 tests passed on Windows |

A last round took what the first had left: a word pushed aside no longer ends up over the saucer at the edge of the field, words in a crowd stand two units apart, the first tap on a computer with a touch screen is already a press, and zeros left by a power cut no longer end the report on the log (`cc221b0`).

## A second pair of eyes on the fixes

A fresh reviewer read every fix, ran old and new code side by side and played 21,000 random histories of saves, resets, held files, full disks and power cuts. It found what the tests had not, some of it made by the fixes themselves:

| What it found | Commit |
|---|---|
| A pad with a worn stick, once given up on, lost its d-pad as well, for whole nights. Stick and d-pad are now judged apart, and a firm push of a worn stick still counts | `5392c3e` |
| The name screen of an abandoned night counted down to an "auto-save" and then saved nothing. It now says "closing in" | `fcdbc38` |
| Settings could go back, and wiped names return, when two or three faults met: a held file, a full disk, a second power cut | `d80330a` |
| Placing a word in a crowd cost twice as much time as before | `606d2fe` |
| The seeds in the filming table no longer gave the shots they promised | the table in [video-plan.md](video-plan.md) |

## Left as it is

- "Earth is out of cows" (half a point a second) now comes up in 23 of 100 nights of the game's own bot instead of 71 (62 of 200 in a second count), because prize cows are rarer and that bot's score sits close to the limit. For the simulated players of `tools/persona_stats.gd` and `tools/humans.gd` it fell by 5 points of a hundred at most, at 60 and 90 s. The rule is kept until people have played; it is one number, `top_remark_rate`.

- If another program holds the spare files beside `scores.json` as well, old names can still return after Reset scores, or the last names be lost.
- The takes for the video showed the old screens; the same night they were filmed again for cut v1.0 ([video-plan.md](video-plan.md)), and all the gallery pictures are new.

## Numbers corrected

The night lengths of the simulated newcomers in [qa-2026-12-24-play.md](qa-2026-12-24-play.md) were measured before the third catch got its own second. With it they are one second longer: 27.1, 27.2, 43.3, 63.2 and 80.3 s. Parked at the right edge the same player scores 28 and is busted in 24 % of nights (the report says 29 and 22 %).
