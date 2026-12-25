# Submission video plan

Under 3 minutes, public on YouTube. Judges may score Moo from the video, the images and the text alone, so the video has to show the whole loop, say who it is for, and show how JetBrains tools were used. Story agreed with Elena on 12 Dec 2026: **one night by the clock**.

**Status:** cut v1.2 (25 Dec 2026), `~/Movies/Moo video/renders/moo-v1.2.mp4`: v1.1 with a closer frame on Rider and Air, see "Cut v1.2" below. Not uploaded. Cut v1.1 (25 Dec) was v1.0 with Rider and Air filmed at work. Cut v1.0 (24 Dec) filmed every game take again from the published build `e430527`. Before it, cut v0.3 (12 Dec 2026, evening): v0.2 after Elena's notes on v0.1 (no full stop before the caret, the real Rider window, more mysterious music, the new alien pilots), then the calf's tail fixed and every take re-filmed at commit `c678d19`. `~/Movies/Moo video/renders/moo-v0.3.mp4`, 2:34, 4K60, −14 LUFS.

## The story

The game already tells a story in five hours: almost every hour of the night adds a new character, and the night ends with the rooster. The video follows that night instead of listing features. The clock in the corner of the game is the chapter title. Captions are short, dry radio lines from the alien base, the same voice as the mission report ("Wrong animal. Please re-read the briefing."). It reads with the sound off; there is no voice-over unless Elena records her own (script at the end).

| Time | Part | On screen | Caption (status bar) |
|---|---|---|---|
| 0:00–0:08 | Cold open | Close on the farmhouse. The lamp clicks on; the shutters open; the farmer leans out. Two moons in the sky; between them a cow hangs in mid-air, chewing. "Hm." Shutters bang shut. One moon turns back into a saucer, the beam comes on, the cow goes up: moo. The music starts on the moo | `// base: the farmer has seen two moons. he is fine with it.` |
| 0:08–0:14 | Title | The three cow-hide letters of MOO stick on one by one; then the pilot changes under the arrows: green, cyclops, grey, jelly | `MOO. pick a pilot. be the moon` |
| 0:14–0:24 | The job | The attract screen with its four captions, then a wide shot of the farm. Arrows and one button, 90 seconds, no tutorial | `hold to beam. window lit: let go.` |
| 0:24–0:34 | 00:00 | A calf under the saucer, the first hold, the lamp, let go: the saucer becomes the moon and the farmer says "Hm." | `00:00 · one farmer. he checks.` |
| 0:34–0:46 | 01:00 | Greed: hold through the lamp, the cow arrives under a lit window, `NERVES x2`; a fake lamp; the prize cow with the ribbon; chickens running into the beam | `01:00 · greed pays double` |
| 0:46–0:54 | 02:00 | Grandma's candle in the attic, a second look right after the first | `02:00 · grandma is also awake` |
| 0:54–1:02 | 03:00 | The dog asleep by the kennel, the beam too close, `WOOF`, the farmer at the window at once | `03:00 · do not beam near the dog` |
| 1:02–1:12 | 04:00 | Checks come faster; a greedy hold one beat too long: `CAUGHT`, the slipper flies, the saucer tumbles | `04:00 · the farmer cannot sleep` |
| 1:12–1:16 | 05:00 | The rooster. `SHIFT OVER` | `05:00 · shift over` |
| 1:16–1:36 | The booth | The mission report with its stamp and base's remark, three letters (a rude name is saved as MOO), today's top saucers, the board on a second screen, the operator menu, press-to-hold | `made for a queue: 90 s a night, no wi-fi, a second screen for the people waiting` |
| 1:32–2:28 | How it was made | Rider on the shadow rule and its test, a session of Claude in JetBrains Air checking that rule, both filmed live (v1.1); the one-sentence brief → three ideas → "I am the moon"; five art styles → kawaii; tests, bot nights, a 1000-night soak; "the agent cannot hear": sound checked by spectrogram; an agent that broke rules on purpose to test the tests; booth code shared with Quack; the counters | one line per beat, see below |
| 2:28–2:45 | End card | Best moments two beats each, dawn, MOO, moo.ontwrpn.com, the tools | `Acceptable. The cows seem unbothered.` |

"How it was made" in beats (each line is a caption over real material):

1. `built in jetbrains rider: godot 4.7, gdscript` — since v0.2 the real Rider window on `scripts/core/run.gd` at `func step` (captured by the agent with Elena's go-ahead: only Rider's window, opened with Rider's own command line; the agent-sessions panel is cut out by the crop, and a "GDScript LSP is not connected" band is cut out of the picture).
2. `claude in jetbrains air wrote the code, test first` — the Air session on the Moo project.
3. `the brief was one sentence. elena picked "i am the moon" from three ideas` — the three options as cards.
4. `five art styles in pixellab. elena picked kawaii` — `docs/probes/A-pastel … E-kawaii`, E lights up.
5. `the agent cannot hear: every sound checked by its spectrogram` — a spectrogram of `moo.wav` beside the waveform.
6. `bots play the real game: thousands of seeded nights` — `find_takes` lines scrolling, bot statistics.
7. `an agent broke rules on purpose to see if the tests notice` — the mutation table.
8. `booth code shared with quack, the game is new` — `docs/ported-from-quack.md`.
9. Counters from `docs/case/claims.md`: commits, tests, nights, sprites and sounds; `1 human + 1 agent`.

## Style rules

- Everything lives in the game's night: sky `#1b1f3b`, bar `#121428`, lamp yellow `#ffd36b`, gold for scores, Luckiest Guy for shouted words, Nunito ExtraBold for captions (`scripts/game/style.gd`).
- Captions sit in a dark status bar at the bottom of the frame, so nothing in the game covers them and they cover nothing that matters.
- 4K master, 3840×2160, 60 fps. Game footage is 1920×1080 at exactly 200 %, nearest-neighbour; close-ups at exactly 400 % of a quarter of the frame. Render with "Current Settings" so pixels stay square.
- Music: since v0.2, a mysterious UFO theme made in PixelLab for the video only (theremin, synth pads, sub bass, music-box stars; Elena picked take 2 of two). It came out at about 99 BPM and is slowed 2.6 % to the cut's 96.4 BPM (`~/Movies/Moo video/music/mystery-96.wav`); cuts on its beat. v0.1 used the game's night theme. Sound effects come from the takes. −14 LUFS.
- Captions end without a full stop before the typing caret (Elena, 12 Dec).
- Only real footage and real numbers from the repository. No third-party logos or music.
- One transition: the beam (a column of light wipes from one shot to the next).

## Takes

Game footage is filmed from seeded bot nights through the real arena, so every shot can be filmed again on a newer build with one command:

1. `godot --headless --path . -s res://tools/find_takes.gd -- 200` prints every moment of 200 HeroBot nights with its frame: aboard, lit_aboard, combo, caught, bark, hour, lamp, fake, shadow, look (with how high the highest thing hangs), hm, finished. Add `reckless` for nights with one catch.
2. `tools/record_take.sh <seed>[:reckless] <first frame> <frames> "$HOME/Movies/Moo video/footage/<name>"` saves 1920×1080 PNGs at 60 fps with the window minimised, `take.wav` (the logged effects), `sounds.csv` and `ufo.csv` (the saucer's position, which drives the camera).

Takes (`~/Movies/Moo video/footage-v1.0/`, filmed at `e430527`):

| Take | Seed | First frame | Frames | Moments (seconds into the take) |
|---|---|---|---|---|
| 00-attract | none (the attract screen, `--grab` only) | 0 | 960 | sticker logo 0.2–1.2, demo with captions from 7 |
| 00b-pilots | none (`--grab --cycle-pilots`) | 0 | 540 | sticker logo 0.2–1.2, right pushed every 1.25 s: cyclops 1.25, grey 2.5, jelly 3.75, green 5.0 |
| 03b-prize | 4 | 1400 | 420 | the prize cow (finale spare) |
| 01-cold | 18 | 1300 | 600 | lamp 2.27, shadow 3.05, look with a cow at 61 % 3.80, "Hm." 5.43, moo 7.03, DOUBLE MOO 8.53 |
| 02-start | 45 | 0 | 900 | calf 1.18, cow 3.85, lamp 6.12, look 7.58, "Hm." 9.03 |
| 03-greed | 13 | 1300 | 780 | lamp 2.60, prize cow under the lamp +10 NERVES x2 2.63, fake lamp 3.12, chickens |
| 04-grandma | 109 | 2660 | 450 | grandma's shadow 2.20, her look with the prize cow at 60 % 2.90, "Hm." 3.97 |
| 05-dog | 228 | 3788 | 450 | bark 3.05, look with a cow at 63 % 3.72, "Hm." 5.40, cow aboard 6.53 (MOOS 39, then 41) |
| 06-catch | 77:reckless@72 | 4467 | 600 | lamp 2.00, shadow 2.52, look 3.12, caught with the prize cow at 82 % 3.22 (a first catch: the stamp says HE SAW THE BEAM) |
| 07-dawn | 31 | 5100 | 1800 | 05:00 and SHIFT OVER 4.98 with 59 points, the report, the name screen, the board |

The table is for the build of the evening of 24 Dec 2026. These clips are in `footage-v1.0/`; `footage/` keeps the clips of v0.3, with other seeds for 04 to 07 (04: 109 from 2150; 05: 6 from 3700; 06: 19:reckless@72 from 4200; 07: 45 from 5100). The seeds of 05 and 06 were chosen so that the score in the corner only grows from hour to hour.

Booth stills: `--screens-preview --grab` (sample names and scores). Moo's spectrogram and waveform: ffmpeg `showspectrumpic` and `showwavespic` of `assets/audio/sfx/moo.wav`.

## Cut v1.2 (25 Dec 2026)

2:45, 3840×2160, 60 fps: v1.1 with another camera on the same Rider and Air takes. In v1.1 both shots opened wide, with the list of agent sessions and the tab of another project in view. Now the frame stays inside the editor and the session: Rider opens on its status bar and moves to the rule, Air opens on the session's header. Nothing was filmed again or painted over.

- The camera is `scripts/ide_keys.jsx`; its comment names the borders that keep the panel and the tabs out. Project `moo-video-v1.2.aep`, scripts of v1.1 kept in `scripts-v1.1/`.
- Frames 5150 to 6769 were rendered again in two parts; the other parts and the sound are v1.1's, joined without re-encoding (`scripts/join_v1.2.sh`): 9927 frames, no uneven step. Lengths, cuts and chapters did not move. Checked by comparing it with v1.1 and by looking at frames, not by ear.

## Cut v1.1 (25 Dec 2026)

2:45, 3840×2160, 60 fps. v1.0 had one still of Rider and, under the caption about Air, a typed git log: Air itself was never on screen. Now both are filmed, and the part is 18 beats longer; the rest of the film is v1.0's.

- **Rider, 14 beats:** `scripts/core/watcher.gd` at `_enter_shadow`, then the test that plays 60 nights to prove the rule, `test_every_look_has_its_own_full_shadow_with_farmer_grandma_and_dog`. One unbroken take.
- **Air, 22 beats:** a real session of Claude, started with `air-ide session start` and asked to check that every look comes after a shadow of at least 0.6 s. It read the rule and the test, ran 18 tests, all passed, and changed no file. The start and the answer are in the film, the waits are cut out.
- **How it was filmed:** `footage-v1.1/ide/takes/recwin.swift <window id> <seconds> <out.mov>` records the Rider window alone, without sound or cursor, also behind other windows. A second recording of the same window ends the first one. A window hidden behind another project's tab is not drawn: open a file in it first. `axmenu.swift` changes the editor tab through Rider's own menu, without keys or mouse. `scripts/cut_ide.sh` cuts the takes, `scripts/ide_keys.jsx` holds the camera moves.
- Project `moo-video-v1.1.aep`, scripts of v1.0 kept in `scripts-v1.0/`. Frames before 5150 are v1.0's, the rest rendered again in six parts and joined without re-encoding (`scripts/join_v1.1.sh`): 9927 frames, no uneven step, −13.9 LUFS, peak −1.3 dB. Checked by measurement and by looking at frames, not by ear.

Cuts that moved, in seconds: Air 100.7, the brief 114.4, finale 148.0, end card 155.5.

## Cut v1.0 (24 Dec 2026)

2:34, 3840×2160, 60 fps, −14 LUFS. Project `moo-video-v1.0.aep`, built by the same scripts (those of v0.3 are in `scripts-v0.3/`), with `footage-v1.0/` and `stills-v1.0/`. Story, captions, music and lengths are v0.3's. What changed:

- every take and every still of a screen is the published build `e430527`;
- the demo's own caption now lies at the bottom of the screen, so that shot stands 12 units higher, clear of the status bar;
- the close-up on the catch is wider, to hold the new stamp; its caption ends "the stamp says why";
- the second screen's live line reads "now playing: MOOS 39", then 41, as the game beside it does;
- the counters: 206 commits, 539 tests, 52 sprites and sounds, 8 to 24 December; the git log and the take finder's lines are new.

Rendered in nine parts by `scripts/render_parts.sh` in the video project, because After Effects ran out of memory on the whole film, and joined without re-encoding: 9255 frames, no uneven step, −13.9 LUFS, peak −1.1 dB.

The picture of the Rider window is the one captured on 12 Dec: a real window, but `run.gd` has changed since. Cuts, in seconds: title 7.9, the job 12.9, 00:00 20.4, 01:00 30.3, 02:00 41.5, 03:00 49.0, 04:00 56.5, 05:00 64.6, the booth 75.8, how it was made 92.0, finale 136.8, end card 144.3.

## Cut v0.1 (12 Dec 2026)

`~/Movies/Moo video/renders/moo-v0.1.mp4`: 2:34, 3840×2160, 60 fps, −14 LUFS. After Effects project `~/Movies/Moo video/moo-video.aep`, built entirely by the scripts in `~/Movies/Moo video/scripts/` (`mlib.jsx` kit, `build.jsx` master, `build_made.jsx`, `build_end.jsx`; `run.jsx` builds and saves). The beat is 0.62264 s; the music starts on the cold open's moo (5.43 s) and the beat grid counts from there.

Render: quit After Effects, then `aerender -project moo-video.aep -comp "MOO master" -RStemplate "Current Settings" -OMtemplate "H.264 - Match Render Settings - 40 Mbps"`, then a two-pass `loudnorm` to −14 LUFS with `-c:v copy`. The disk cache fills about 1 MB a frame; with little free disk, turn it off for the render (a byte-exact edit of `"Enabled 2"` in the AE prefs file, whose lines end in `\r`; rewriting the file with other line endings makes After Effects reset its preferences).

What v0 → v0.1 fixed after looking at contact sheets: an empty second where a take was shorter than its chapter; the attract screen returning to the title at the end of "the job"; the CAUGHT stamp cut off by a close-up (now 1.5×, whole); the second monitor's sample "23 MOOS" showing under the real score; code and git log running past their window; the kawaii frame hidden behind the background; the end card's letters too far apart.

Still open for Elena: an optional voice-over in her voice (script below; its times are the plan's, not the cut's). The reckless bot keeps holding after its catch, so 04:00 shows LET GO for a few seconds.

## Voice-over (optional, Elena's voice only)

About 2 words a second; the jokes are in the picture.

- **0:08:** "This is Moo. You are a UFO, and when the farmer looks, you are the moon."
- **0:14:** "It's made for an event booth: arrows, one button, ninety seconds, no tutorial."
- **0:24:** "Hold to beam a cow up. When the window lights up, let go."
- **0:34:** "Hold on through the lamp and the cow scores double. Greed is the whole game."
- **0:46:** "Every hour brings someone new: grandma, the dog, a farmer who can't sleep."
- **1:16:** "Then a report from base, three letters, and today's leaderboard on a second screen. No Wi-Fi needed."
- **1:36:** "I built it in JetBrains Rider, with Claude in JetBrains Air writing the code and the tests, and me deciding what the game is."
- **2:20:** "Moo. Play it at moo dot ontwrpn dot com."
