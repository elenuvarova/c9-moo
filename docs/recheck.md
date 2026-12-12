# Full re-check, 10 Dec 2026

**Followed by the [re-check of 12 Dec 2026](recheck-2026-12-12.md)**, which says which findings below are fixed and what is still open.

One pass over the whole project before the 13 Dec playtest and the 10 Jan submission. Everything describes **commit `b589bf8`** on `proto/greybox` (Godot 4.7.2, export templates 4.7.2). Nothing in the game was changed; fixes wait until Elena has read this. Raw command output: [recheck-evidence.md](recheck-evidence.md). Elena's hands-on sheet (Russian): [recheck-elena.md](recheck-elena.md).

**Severity.** Blocker: breaks a booth session, loses points, breaks a hackathon rule or someone's rights, leaks a secret; cannot submit like this. Serious: a player, operator or judge will notice; fix before submission. Minor: visible if you look. Note: a decision for Elena. **Test gaps** are listed separately: nobody notices them today, but they decide whether a later fix can break a rule unseen.

**Who checked.** The agent, four review agents (logic; repo and licences; docs against code; live hackathon rules), one agent that broke rules in the code to test the tests, and one that read this report against the plan and spot-checked 16 claims (its corrections are in). A finding marked *reproduced* was run by a review agent in a scratch clone; its probe output was not kept, and the code path was re-read for this report.

## How it was checked

- **Fresh clone** of `b589bf8`, no `.godot` cache: 248 tests green; web, macOS and Windows all export; `git status` clean afterwards.
- **Soak** `tools/soak.sh 1000`: `RESULT clean`.
- **Bot statistics:** 7,200 seeded nights through `Run`: six strategies × 1000 at 90 s, careful and greedy × 300 at 60 s and 150 s.
- **Broken files** fed to `Scores`, `BoothConfig`, `SessionLog` on throwaway `user://` paths.
- **Three new takes** on this commit, one with a real catch and the slipper; `tools/check_flashes.py`.
- **Browsers** (Playwright 1.65) against https://moo.ontwrpn.com: Chromium and WebKit headless, Firefox in a visible window, 9 screen sizes, throttled networks.
- **Colour:** protanopia, deuteranopia, tritanopia (Machado 2009), greyscale on every booth screen and a catch frame; WCAG contrast from the palette.
- **Site, webhook, certificate; repo history and files; the live Devpost pages** (read 10 Dec ~20:15 CET, not logged in); PixelLab's terms.

## Findings

### Blockers

**Status 10 Dec 2026:** B3, B4 and B5 are fixed in the commit after `74379eb`. `NOTICES.txt` (Moo's MIT licence, Godot's licence, its third-party notices and the font licences) ships beside each build, inside `Moo.zip` and inside the `.pck`. The macOS build's `NSHumanReadableCopyright` points to the file. B4 now covers Luckiest Guy (Apache 2.0) and Nunito (OFL), because `74379eb` removed Press Start 2P. B1 and B2 were fixed on Elena's answer the same night (`283ca70`): a held button counts as a player and never ends the night as idle, and a combo still in the beam at 05:00 is paid. A "LET GO" word now shows over a saucer still held after its tumble (`b9dfd34`).

**Also fixed 10 Dec, after Elena's answers:** S1, the top remark now needs half a point per second of night (30/45/75 at 60/90/150 s; bots: greedy 52–62 % of nights, careful never; `c288c20`). S4, the key that closes the web loader no longer reaches the game (Chromium and WebKit, `f3df326`). N4, builds leave out `scenes/dev` and `scripts/dev` and honour only `--board-window` and `--no-music`; `--demo` plays on its own files (`81f0d63`). M8, the webhook and Coolify ids moved to an ignored `tools/publish.env` (`9b84e4f`). N3, new commits use a GitHub noreply address; history is not rewritten.

| # | Finding | How to see it | Expected → actual | Where |
|---|---|---|---|---|
| B1 | **Holding the button through a catch throws the night away.** Idle means "no change of input", so a button held still is idle. A catch cuts the beam until the button is let go; a player who keeps holding reaches 20 s of idle, and an idle night goes straight to the title: no report, no name, score lost. Same if they press to start and keep holding. *Reproduced:* caught at 8.42 s, held, night ended `idle` at 20.02 s with 3 points and 2 lives. | Get caught with the button down; keep holding | Night goes on → title after 20 s, score gone | `scripts/core/run.gd:95-96,119-125`, `scripts/core/booth_flow.gd:119-120` |
| B2 | **The DOUBLE MOO bonus is lost if the rooster crows (or idle ends the night) while the beam is on**: it is paid only when the beam goes off. *Reproduced:* 2 calves aboard at 05:00 → 2 points; letting go one frame earlier → 4. Small, but it loses points, and the greedy player holds the beam into the last second. | Hold two cows into 05:00 | Bonus paid → not paid | `scripts/core/run.gd:93-96,128-141` |
| B3 | **Godot's licence and its third-party notices are not shipped.** MIT requires the notice in copies. No credits screen, no notices file in the web build or `Moo.zip`, empty `NSHumanReadableCopyright`. | Unzip `Moo.zip`; open the site | Licence text reachable from every build → only inside the engine binary | no credits in `scripts/`; `export_presets.cfg` |
| B4 | **Press Start 2P (OFL 1.1) ships without its licence.** OFL allows bundling only with the notice and licence. | Search either build for "Open Font License" | Licence beside each build → only `assets/fonts/PressStart2P-OFL.txt` in the repo | `web/shell.html:41` (base64 font), font inside both `.pck` |
| B5 | **`assets/ASSETS.md` says sprites "are redrawn by hand".** Every sprite is PixelLab output or a PixelLab edit (`dog_sleep.png` and `farmer_angry.png` have two commits each, both PixelLab); the sentence is template text from the first commit. The rules require original work owned by the entrant and judges may read only the text: a false authorship line is the one thing here that could read as misrepresentation. One-line fix. | `git log -S'redrawn by hand'` → `af79f30` | Says what happened → says hand redrawing | `assets/ASSETS.md:5` |

**Submission work that blocks until done** (dated in the main plan): repo is private; `main` is the empty project, 45 commits behind, fast-forward possible with 0 conflicts; no video; nothing written for Potential Impact (who it is for, what problem it solves) or the category's "capture the excitement of esports"; JetBrains use is one sentence (`AI_SHOWCASE.md:3`; Junie never named), though Technological Implementation is the first criterion and the first tie-breaker, and the submission form now asks "Did you use JetBrains IDEs with JetBrains Air…? Yes / Partially / No".

### Serious

| # | Finding | Evidence | Where |
|---|---|---|---|
| S1 | **One report line for nearly every good night.** "Earth is out of cows" fires at a fixed 30 points whatever the night length: greedy bot 95% of nights at 90 s, 94% at 150 s; careful bot 72% at 150 s but 1% at 60 s. The plan's bar was no line in more than half of the nights. 8 of the 10 lines came up in bot play; "You had one job" (empty haul) and "None of this moos" (junk only) are reachable by the rules but never came up. | bot statistics | `scripts/core/mission_report.gd:29` |
| S2 | **Name screen held for ever by a stick.** Any non-zero direction resets its 15 s timer; a stuck or leaned-on stick keeps the booth there until someone notices. *Reproduced:* 120 s holding down, still on the name screen. | — | `scripts/core/booth_flow.gd:64-67` |
| S3 | **The catch stamp says `COW AT N%`** when the highest thing in the beam is a chicken, laundry, the scarecrow or the dog. Bots never do it (they aim at cows); a person beaming the dog will. | — | `scripts/core/run.gd:225-228`, `scripts/game/arena.gd:157` |
| S4 | **Web: the key that closes the loader also starts a night**, so a keyboard player never sees the title with "HOLD / LIT WINDOW" (a tap on a phone does show it). Chromium and WebKit both: a night 00:08 in, 2.5 s after the press. | Playwright | `web/shell.src.html` `dismiss()` |
| S5 | **Web load is slow:** ready in 13–15 s on a fast line, 28 s at 9 Mbit/s, 31 s at 4 Mbit/s (headless Chromium, cache off), 13 s on a reload. The plan's bar was under 20 s on 4G. The progress bar moves throughout. | evidence | — |
| S6 | **Opening the operator menu while the beam is on** leaves the hum and the music looping under the paused game (read from code). | — | `scripts/app/main.gd:263`, `scripts/game/arena.gd:131-134` |
| S7 | **A damaged `scores.json` silently becomes an empty table** and is overwritten at the next name entry; no backup, no message. The loader itself is robust (7 broken files load as empty). On Windows a rename onto an existing file may delete the target first (plausible from Godot's Windows code, not tested). | evidence | `scripts/app/scores.gd:14-24,49-69` |
| S8 | **macOS: `Moo.zip` is ad-hoc signed (`codesign=1`), not notarised.** A copy that arrives by download or AirDrop is blocked by Gatekeeper ("cannot verify the developer"); the booth guide does not say what to do (Right-click → Open, or System Settings → Privacy & Security → Open Anyway). | — | `export_presets.cfg:44`, `docs/booth-guide.md` |
| S9 | **README promises a Windows build that nobody has run.** It exports from a clean clone (113 MB `Moo.exe`); `build/` has none; the booth guide sends Windows operators to `Moo.exe`. | evidence | `README.md:71`, `docs/booth-guide.md:7` |
| S10 | **"Who decided" is overstated.** README says PixelLab candidates were "for Elena to choose from"; 32 of 39 `AI_SHOWCASE.md` rows say "Decided by: Agent" (7 Elena), including the beam look, the tumble, the angry farmer, the sleeping dog, grandma, the "Hm" and hum takes and the empty fist. The rules want "the Entrant's ideas and creativity", and the forum answer approving agent work assumed the entrant makes the design decisions. Could become a blocker if judges read it as not her work. | `AI_SHOWCASE.md` | `README.md:28` |
| S11 | **No sound has been heard by a person**: all 14 effects and the theme are "Not yet heard by Elena", and README says so. | — | `assets/ASSETS.md:34-48`, `README.md:11` |
| S12 | **The Quack link is private**: `docs/ported-from-quack.md:3` (reached from README:36) gives judges a 404 unless Quack opens too. | `gh repo view` | — |

### Minor

| # | Finding | Where |
|---|---|---|
| M1 | Under protanopia the red CAUGHT/BUSTED stamp turns grey-olive: contrast 3.0:1 on its panel, enough for large text (3:1), not for small. Grey and red text on the lower sky reach only 4.4 and 4.2:1. Everything else ≥ 5:1; nothing else depends on colour alone. | `scripts/game/style.gd` |
| M2 | README's flash line ("at most one flash a second… measured on recorded play") is stronger than the measurement (bot takes, no mashing). Re-measured on this commit: 1.0, 1.5 and 0.5 flashes/s. The limit is enforced (0.35 s relight, `test_beam.gd:54`); the red warning sign blinks at exactly 3 a second, as its comment says (`arena.gd:340-342`), smaller than a counter cell. Suggested: "never more than 3 a second; about 1 in recorded play". | `README.md:23` |
| M3 | `docs/design.md` still describes the greybox: freeze-frame on a catch, "!" over the house, `ROOSTER! SHIFT OVER`, `NERVES ×2` (the pixel font has no ×), shutters that "rattle" then open, a "rank" screen, idle skipping only the name entry (it skips the report too), grandma's delay vs her look, fakes "one in four" (0.3 after 03:00). All other numbers match `tuning.gd`. | `docs/design.md:42-46,51,76,80,99` |
| M4 | iPhone claims in README ("Add to Home Screen") and `playtest.md` ("sound with the silent switch on") come from WebKit emulation; `AI_SHOWCASE.md:41` correctly says "not yet tried on a real iPhone". | `README.md:17`, `docs/playtest.md:9` |
| M5 | Text style: "PRESS TO PLAY" vs "TO START" in the same attract cycle; "no scores yet. be the first"; "now playing: N MOOS" vs "MOOS N"; web loader "hold:" vs game "HOLD:". | `scripts/ui/leaderboard.gd:65` and others |
| M6 | The operator menu needs a physical Esc (no gamepad route) and has no Quit item. | `scripts/app/main.gd:227` |
| M7 | Site: no link preview tags (`og:title`, `og:image`), so a Devpost or chat link shows bare; `/favicon.ico` is 404 (the PNG icon and the iPhone icon work); 404 page is plain nginx. | page `<head>` |
| M8 | `tools/publish_web.sh` names the private site repo, the Coolify panel URL, the webhook id and the app UUID (no secrets; tokens are read from files). `.junie/guidelines.md:31` tells the agent not to make the repo public. | `tools/publish_web.sh:3,13-16`, `.junie/guidelines.md:31` |
| M9 | Stale notes: `PICKS.md:41` (sleeping dog "needed"), `PICKS.md:80` and the ASSETS shutters row, `AI_SHOWCASE.md:29,33,34` still "waiting for Elena" though resolved, `AI_SHOWCASE.md:11` "CAUGHT – COW AT 89 %", `plan.md` T13 and stage 4/5 marks, `night.mp3` in a superpowers plan. | listed files |
| M10 | Operator menu can show "screen 2 of 1" after a monitor is unplugged. | `scripts/core/operator_menu.gd:106` |
| M11 | Keys are bound by physical position (`controls.gd:37`): on a Belgian AZERTY board the keys labelled Q and W do what the README calls A and Z. Arrows, Space and Enter are the same everywhere. | `README.md` controls |
| M12 | With shake off the field stops shaking; the saucer's tumble after a catch still plays (it is game motion, not camera shake) and the stamp still pops in. | `scripts/game/arena.gd:127` |

### Test gaps

| # | Gap | Where |
|---|---|---|
| T1 | No test plays farmer, grandma and dog together; a mutation that skips the farmer's shadow when the dog barks while grandma is lit passes all 248 tests. (Today's code is right: in 7,200 bot nights every look had its own shadow of at least 0.600 s.) | `tests/core/test_watcher.gd:59,175` |
| T2 | A 60 s night that runs to 90 s passes all tests (the clock is clamped and still reads 05:00); a 150 s night that ends at 90 s hangs `test_main.gd:256` instead of failing. | `tests/core/test_run.gd:376-393`, `tests/app/test_main.gd:245-262` |
| T3 | The safety floors (shadow ≥ 0.6 s, 0.1 s grace, first look ≥ 6 s, 0.35 s relight) are not pinned as numbers; no test loads `data/tuning.tres`, which the game does load (`main.gd:11`, empty today). A 0.3 s shadow in that file passes; the same in `tuning.gd` is caught only by accident; removing the 0.6 s clamp passes. | `tests/` |
| T4 | "Thousands of runs, counts do not grow" rests on the manual `soak.sh`; `test_soak.gd:92` plays 3 nights with no leak check; a per-night leak into a static list shows only as an orphan warning. | `tests/app/test_soak.gd` |
| T5 | Not repeatable: `test_main` plays random nights (`randi()` seed, `lit > 30` at :88-99); clock read twice across midnight (`test_scores.gd:62-64`, `test_main.gd:197-203`); a blink-edge race (`test_booth.gd:153-160`); a 120 s wall-clock limit (`test_soak.gd:102`). `test_booth.gd:19` builds `Scores` on the real default path (harmless today). | — |

### Notes (Elena decides)

| # | Question | Facts |
|---|---|---|
| N1 | Is greed meant to be free for a quick player? | The greedy bot (holds through the lamp, lets go at the shadow) was never caught in 1000 nights and scored 47.7 against the careful bot's 23.1; the shadow always gives ≥ 0.6 s. Bots are either never caught or caught on purpose, so "catches rise towards 04:00" cannot be judged from them: that is the playtest's question. |
| N2 | Busy Cat (planned for 11 Jan) shares Moo's loop ("hold, let go before the boss turns") and booth shell. | Rules §4: each entry "unique and substantially different… as determined by the Sponsor and Devpost in their sole discretion". Moo vs Quack is clearly different (top-down duck in a code editor vs side-view UFO bluff; shared shell disclosed in `docs/ported-from-quack.md`). |
| N3 | Gmail address on all 46 commits, public with the repo. | Keep; or a GitHub noreply address from now on; or rewrite history before opening (irreversible). |
| N4 | Dev scenes ship. `--demo` (`main.gd:107`, writes the real `scores.json`), `--take`, `--art-probe`, soak start only from a desktop command line; the web build's `args` are empty and the page reads only `?sim` and `?still` (loader preview). | Exclude `scenes/dev`, `scripts/dev` or keep. |
| N5 | No version number; macOS says 0.1; bundle id `com.ontwrpn.moo`. Can't tell which commit a booth runs. | A commit or version line in the operator menu. Also: the published `index.pck` has the same size as a fresh export of `b589bf8` and was built in the minute of that commit, but its bytes differ; a fresh clone exports byte-identically twice, so the difference comes from the main folder's import cache. Exporting from a clean clone would make "site = commit" provable. |
| N6 | Filter for three-letter names? | none today (`name_picker.gd`) |
| N7 | `noindex` and `robots.txt Disallow: /`. | No rule cares; access must stay free until judging ends (site up until 4 Feb 2027). Certificate renews itself via Coolify's Let's Encrypt (expires 10 Mar 2027); no uptime alert exists. |
| N8 | No `.air` folder. | Rules "encourage" `.idea`, `.junie` or `.air`; any one is enough; `.idea` holds genuine Rider files. |
| N9 | A tie with today's 10th place gets no name entry and no word why; a night ending after midnight counts for the new day. | `score_table.gd`, `scores.gd:41-47` |
| N10 | Logos: the organisers now say Cloud9 and JetBrains logos may be used, as long as the game is not presented as theirs. | forum_topics/46084 (~9 Dec) |
| N11 | The asset licence column says "PixelLab terms of service", which gives visitors no open licence. | PixelLab terms (updated 30 Oct 2026, read 10 Dec) give the user ownership and free use and distribution (except training models): §1.3, §3.3. The art could go under e.g. CC BY 4.0. |

## Result per plan row

✓ passed · ✗ failed (finding) · — not checked (reason) · E: Elena's sheet

| Param | Row | Result |
|---|---|---|
| 1 Rules | Rules unchanged | ✓ Rules text unchanged, no amendment. New since 7–8 Dec: logos allowed (N10); agent-built work eligible if the entrant decides; webcam, mic, phones allowed as input; a repo alone satisfies "build", "not recommended"; form question on Air; licence must show in the repo's About panel; "no third-party trademarks or copyrighted music" is a video rule; +$100 Cloud9 store card per winner; update "Think Like a Coach" ("finish a run in under 3 minutes?"; booth fans count as an audience); Android Studio, YouTrack, TeamCity don't count; Resources: "use original artwork, names, sounds"; judging 27 Jan–3 Feb, winners ~8 Feb. Summary file not yet updated |
| | Required for submission | Public repo: to do (private). MIT licence in root: ✓, GitHub detects it. Run instructions: ✓ README, booth guide. Working build/link: ✓ web; desktop builds not released. Video ≤ 3 min: to do. Features: ✓ README. JetBrains tools and what each did: to do. Category text: to do. All by 10 Jan |
| | JetBrains evidence | `.idea` ✓ (Rider files), `.junie` guidelines only, `.air` none (N8); screen recordings of Rider/Air for the video: not made yet |
| | Category minimum | Full loop ✓ (`test_booth_flow`, `test_main`); clean reset ✓ (fresh tuning copy per night, idle timeouts); long run ✓ for 1000 fast nights, — for 2 h real time (E) |
| | Category wishes | Under 3 min ✓ (60–150 s nights); instantly clear: playtest (E); simple controls ✓ (arrows + one button, touch pad, toggle-hold); board on a second monitor offline: built, not seen (E); esports: ✗ nothing written |
| | Five criteria | Tech: strong on code, ✗ JetBrains side; Design: screenshot and screens ✓; Impact: ✗ nothing written; Idea: README and design prior art ✓ (add Cowsmic and Cow-tastrophe, two Devpost UFO-cow games from other hackathons); Presentation: ✗ no video yet |
| | Two entries | Moo vs Quack ✓ clearly different, shared shell disclosed; Busy Cat: N2 |
| | Own vs others' work | ✓ no third-party logos, music or names in assets or screens |
| | Gallery | Not published yet; no UFO/cow entry found through Devpost search. Check again 9–10 Jan |
| | noindex | N7 |
| | Deadlines | Submission open; deadline **12 Jan 2027, 20:00 Brussels** (11:00 PST); plan submits 10 Jan (two days' margin); no edits after the deadline |
| 2 Design | Every number in design.md | ✓ all match `tuning.gd`; wording drift M3 |
| | tuning.tres in the build | ✓ loaded (`main.gd:11`) and in the `.pck`; empty, so the code defaults play; T3 |
| | Ten report lines | ✓ order matches the design word for word; 8 of 10 seen in bot play; ✗ one line dominates (S1) |
| | Events per hour | ✓ fake lamps 22–25% on full nights (design "about one in four"; 0.3 late); first check after 6 s by code and test; gaps between farmer looks ≥ 4.15 s without barks; grandma about 2.4 looks a night from 02:00; dog barks only from 03:00. All within the design's tables |
| | Stale documents | ✗ M3, M9 |
| 3 Tests | 12 runs in a row | ✓ 12/12, 248 each |
| | Clean copy | ✓ |
| | Coverage map | ✓ every `core`/`app` file has tests except take/grab modes in `main.gd` and `sound.gd` (through the arena only); draw-only files untested by design |
| | "Watch for" items catch breakage | Partly: mashing, held button, grace, first check ✓; T1, T2, T3, T4 ✗ |
| | Tests leave real files alone | ✓ same SHA-256 before and after |
| | Random seeds and clock | ✗ T5 |
| | Independent logic review | ✓ done; findings B1, B2, S2, S6, S7, M10, N9 |
| 4 Booth loop | Normal path | By script ✓: dawn → SHIFT OVER "the rooster crowed"; three catches → BUSTED "caught 3 times" (`mission_report.gd:46-51`, screens sheet). By hand: E |
| | Mashing and holding | ✓ except B1 |
| | Nobody plays | ✓ 20 s idle ends the night without a name entry (but also without a report, M3); name screen accepts the shown letters after 15 s with a countdown, except S2 |
| | Board edges | ✓ 0 points, 11th entry, ties, 1000-entry file, 100-entry limit drops older days first and never the all-time best; midnight N9 |
| | Operator menu | By code and tests ✓: pause (`get_tree().paused`) and resume in place, settings saved on change and on close (`booth.cfg`, `test_booth_config`), reset needs a second press (`test_operator_menu`); S6. By hand on each screen: E |
| | Press-and-hold mode | ✓ `test_hold_toggle`, catch releases the latch (`main.gd:350`) |
| | Quit mid-night or on the name screen | ✓ by reading: nothing is written during a night; `sessions.csv` gets a line only when a night ends; scores are written only on a name, through a temp file and a rename. Not run |
| | Quack's late bugs | ✓ page-colour margins; ✓ pad in the side margins on wide phones; ✓ name saves on the third press; ✓ prompts appear only when the button counts; ✓ HUD hidden behind the attract board (`attract.gd:42`); ✓ 100-entry limit; ✓ closing the menu swallows the press; ✓ music loops from its import settings; ✓ shell regenerated on export. — overlapping pop-up words: not looked at |
| 5 Stability | 1000 nights | ✓ `RESULT clean` |
| | 2 h at normal speed | — E (needs a quiet Mac overnight). Quack's own 2 h soak, started 04:30 today, stopped logging at 05:34 and its process was still running at 20:30 |
| | Browser speed | ✓ 60 fps in Chromium and WebKit over 20 s, heap flat (not 20 nights: a booth runs the desktop app) |
| | Site load | ✗ S5 |
| | App launch time | — not measured (needs a visible window and a stopwatch on the attract frame; on Elena's sheet with the second Mac) |
| 6 Devices | Another Mac, Windows, iPhone, Android/iPad, gamepad, second monitor | — E. Android/iPad emulation not run: the iPhone run on 10 Dec covered WebKit touch, and Chromium's emulation would add little |
| | Desktop browsers | ✓ loads, keys reach the game, no console errors (Chromium, WebKit, Firefox); full loop and sound in browsers: — (E) |
| | Screen sizes | ✓ 1366×768, 1920×1080, 2560×1440, 4K (both ways), MacBook 16:10, iPhone sideways and upright: whole-number scale, centred, page-coloured margins |
| | AZERTY/QWERTZ | ✓ physical keys; wording M11 |
| 7 Booth | Offline | ✓ no network code anywhere |
| | Broken files | ✓ (S7 for what happens next) |
| | Writing scores per platform | macOS ✓ 20 writes in a row through temp + rename; Windows, browser reload: — (E) |
| | "Today" | Midnight ✓ (logic review, N9); time zone and DST: day start uses the system's current offset (`scores.gd:41-47`), so a DST change night shifts "today" by an hour; clock set back: entries keep their own times. Not run |
| | Keys that leave the game | By code: Cmd+Q quits (Godot default), Esc held 2 s opens the menu, a short Esc does nothing, mouse cursor hidden (`main.gd:97`). Cmd+W, F11, Windows key: — (E). Booth guide has no line on them |
| | Focus loss | ✓ by code: Godot releases held keys; the night keeps running |
| | Sleep and notifications | ✗ the booth guide has no "do not disturb / no sleep / no updates" lines |
| | Three-letter names | N6 |
| | Dev switches | ✓ web cannot pass them; N4 |
| 8 Accessibility | Flashes | ✓ 1.0, 1.5, 0.5 a second on three new takes incl. the slipper; — loader, attract screens and report stamp (the take tool films only nights) |
| | Colour | ✓ except M1 |
| | Contrast and size | ✓ ≥ 5:1 on panels (M1 for sky and protanopia); smallest text is the body font at size 8 (CAUGHT detail line, operator help line), 48 px at 1080p; readable at 3 m: E |
| | Without sound | ✓ every sound has a visible partner (+N, ?, NERVES x2, DOUBLE MOO, WOOF, CAUGHT, window light, shutters, clock, stamp, letter box) |
| | Shake off | ✓ M12 |
| | Fair timing | ✓ shadow ≥ 0.600 s before every one of more than 67,000 looks (all sets but the prize camper, whose counts were not kept); grace tested; T3 |
| | Site on a phone | ✓ BEAM button and stick far above 44 pt, `lang="en"`, title, no scrolling |
| 9 Fun and fair | Playtest, five-second test, chickens by people | — E (13 Dec) |
| | Bot scores as balance | N1; S1 |
| | Degenerate strategies | ✓ none beats the greedy bot: prize camping 36.8, never letting go 21.3 (busted after 33 s), calves only 4.4 |
| | First ten seconds | ✓ first check after 6 s (`test_watcher.gd:49`) |
| | Queue | ✓ at 90 s one player takes at most 90 + 6 (report) + about 20 (name) + 6 (board) ≈ 2 min; ✗ at 150 s about 3 min |
| 10 Art, sound, words | What a person has seen and heard | ✗ sounds and music: none (S11); sprites: 7 decisions were Elena's (S10); a full list: E |
| | Own moo | — E, by 28 Dec |
| | Even pixels | ✓ whole-number canvas scale on every size; sprite-level crispness and palette consistency on a zoomed shot: E |
| | Every word | ✓ no typos, all ASCII, all in both fonts; style M5 |
| | Overflow | ✓ longest remark 252 of 288 px; 7-kind report fits; 5-digit scores fit |
| 11 Rights | Godot licence | ✗ B3 |
| | Fonts | ✗ B4 (OFL); monogram CC0 ✓ |
| | PixelLab terms | ✓ public repo and contest allowed; recorded here, not yet in `ASSETS.md` |
| | ASSETS.md honest | Lists all 42 asset files and every listed path exists ✓; ✗ B5 |
| | GdUnit4 | ✓ MIT licence present; not in the `.pck` |
| | Others' games and marks | ✓ no logos; prior art named in design.md (That UFO Game, Farm Invader, Abduction Action!); add Cowsmic and Cow-tastrophe |
| | Shared code with Quack | ✓ disclosed file by file in `docs/ported-from-quack.md`; rules allow several entries per entrant if substantially different (§4); S12 |
| 12 Docs | README claims | See next table |
| | AI_SHOWCASE.md | ✓ test counts right for their dates (76, 101, 234, now 248); ✗ M9 stale rows; honest about the iPhone |
| | plan.md | ✓ ticks match; M9 |
| | booth-guide.md | ✓ times (20 s, 15 s, 6 s, 7/8/5 s), menu items, Esc 2 s, file paths; ✗ S8, S9, M6, no sleep/notification lines, no "copy a damaged `scores.json` aside" |
| | Links and paths | ✓ every relative link and path resolves except `night.mp3` (M9); ✗ S12 |
| | Read by a judge in 30 s | — E |
| 13 Repo | Secrets in files and history | ✓ none on any branch (pattern search; gitleaks not installed) |
| | `publish_web.sh` | M8 |
| | Personal | N3; no user paths |
| | Tracked files | ✓ no stray files; `build/`, `reports/`, `.godot/` ignored; largest file `night.wav` 14.4 MiB, `.git` 23 MB |
| | Ready for `main` | ✓ fast-forward, 0 conflicts |
| 14 Build and site | Build from scratch | ✓ three builds from a clean clone |
| | Inside the `.pck` | ✓ no tests, docs, tools, gdUnit4; dev scenes inside (N4) |
| | Which build | N5 |
| | macOS signing | S8 |
| | Site = build | ✓ `build/web` = site; = commit: N5 |
| | Headers and extras | ✓ noindex, no-cache, nosniff, gzip, icon, iPhone icon; M7 |
| | Auto-deploy | ✓ last push → 200 "Deployment queued." |
| | Site lives through judging | ✓ certificate to 10 Mar 2027, renewed by Coolify; no daily check (N7) |

## README claims

| Claim | Evidence | Status |
|---|---|---|
| Play at moo.ontwrpn.com | 200, serves `build/web` | ✓ |
| Booth loop, Esc 2 s menu, toggle-hold | `test_booth_flow`, `test_main`, `test_operator_menu`, `test_hold_toggle` | ✓ |
| Keys, phone controls | `controls.gd`, Playwright on iPhone sizes | ✓ (M11 wording) |
| Add to Home Screen on iPhone | WebKit emulation only | ✗ M4 |
| At most one flash a second | Bot takes only | ✗ M2 |
| Colour-blind checked | `docs/probes/colour-check-*.png`, this pass | ✓ (M1) |
| Godot 4.7, integer scaling, GdUnit4 | `project.godot`, sizes, `addons/gdUnit4` | ✓ |
| 14 sounds and a theme | `assets/audio` | ✓ (S11 not yet heard) |
| PixelLab candidates "for Elena to choose" | `AI_SHOWCASE.md` | ✗ S10 |
| `tools/test.sh`, `soak.sh`, takes, publish | run in this pass | ✓ |
| Web, macOS and Windows builds | Windows never run | ✗ S9 |
| Shared code with Quack | `ported-from-quack.md` | ✓ (S12 link) |
| MIT licence | `LICENSE` | ✓ |

## Bot statistics

| Strategy (90 s, 1000 nights) | Mean | p10–p90 | Caught | Most common report line |
|---|---|---|---|---|
| Careful (lets go at any light) | 23.1 | 14–33 | never | "Wrong animal" 30% (about 15 chickens a night come up with the cows) |
| Greedy (holds through the lamp) | 47.7 | 39–57 | never | "Earth is out of cows" 95% |
| Caught once on purpose | 47.8 | 38–57 | once | "Earth is out of cows" 94% |
| Never lets go | 21.3 | 12–32 | 3 (busted after 33 s, median) | "The one with the ribbon" 80% |
| Calves only | 4.4 | 1–9 | never | "Acceptable" 80% |
| Camps the prize cow | 36.8 | 29–46 | never | — |

Greedy at 60 s 29.5, at 150 s 78.8; careful 15.6 and 39.0. Every night at 60, 90 and 150 s ended at exactly its cap.

## Mutations (does a test catch a broken rule?)

| Rule broken | Caught |
|---|---|
| No relight lock; beam relights after a catch; held button starts a night or keeps it alive; bark gives a 0.2 s shadow; no catch grace; 0.3 s shadow in code; first check at 3 s; clock or hours ignore the cap; night ends 0.02 s early; a node leaked per arena | yes |
| 60 s night runs to 90 s; farmer's shadow skipped when the dog barks while grandma is lit; 0.3 s shadow in `tuning.tres`; `min_warning` clamp removed | **no** |
| 150 s night ends at 90 s | only as a hang |
| 0.3 s defaults in `tuning.gd` | only by an unrelated test |
| A node a night leaked into a static list | only an orphan warning |

## Not checked here

Real devices, the 2-hour soak, sound by ear, the TV at 3 m, the README read by a judge: on [Elena's sheet](recheck-elena.md). Flashes on the loader, attract and report screens (the take tool films only nights); overlapping pop-up words; app launch time; Android emulation.
