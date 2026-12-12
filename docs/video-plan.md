# Submission video plan

Under 3 minutes, public on YouTube. Judges may score Moo from the video, the images and the text alone, so the video has to show the whole loop, say who it is for, and show how JetBrains tools were used. Story agreed with Elena on 12 Dec 2026: **one night by the clock**.

**Status:** plan; takes and cut follow the 12 Dec re-check (`docs/recheck-2026-12-12.md`) so that they show the fixed build.

## The story

The game already tells a story in five hours: every hour of the night adds one new character, and the night ends with the rooster. The video follows that night instead of listing features. The clock in the corner of the game is the chapter title. Captions are short, dry radio lines from the alien base, the same voice as the mission report ("Wrong animal. Please re-read the briefing."). It reads with the sound off; there is no voice-over unless Elena records her own (script at the end).

| Time | Part | On screen | Caption (status bar) |
|---|---|---|---|
| 0:00–0:08 | Cold open | Close on the farmhouse. The lamp clicks on; the shutters open; the farmer leans out. Two moons in the sky; between them a cow hangs in mid-air, chewing. "Hm." Shutters bang shut. One moon turns back into a saucer, the beam comes on, the cow goes up: moo. The music starts on the moo | `// base: the farmer has seen two moons. he is fine with it.` |
| 0:08–0:14 | Title | The three cow-hide letters of MOO stick on one by one, the saucer lands on them | `be the moon` |
| 0:14–0:24 | The job | The attract screen with its four captions, then a wide shot of the farm. Arrows and one button, 90 seconds, no tutorial | `hold to beam. window lit: let go.` |
| 0:24–0:34 | 00:00 | A calf under the saucer, the first hold, the lamp, let go: the saucer becomes the moon and the farmer says "Hm." | `00:00 · one farmer. he checks.` |
| 0:34–0:46 | 01:00 | Greed: hold through the lamp, the cow arrives under a lit window, `NERVES x2`; a fake lamp; the prize cow with the ribbon; chickens running into the beam | `01:00 · greed pays double` |
| 0:46–0:54 | 02:00 | Grandma's candle in the attic, a second look right after the first | `02:00 · grandma is also awake` |
| 0:54–1:02 | 03:00 | The dog asleep by the kennel, the beam too close, `WOOF`, the farmer at the window at once | `03:00 · do not beam near the dog` |
| 1:02–1:12 | 04:00 | Checks come faster; a greedy hold one beat too long: `CAUGHT`, the slipper flies, the saucer tumbles | `04:00 · the farmer cannot sleep` |
| 1:12–1:16 | 05:00 | The rooster. `SHIFT OVER` | `05:00 · shift over` |
| 1:16–1:36 | The booth | The mission report with its stamp and base's remark, three letters (a rude name is saved as MOO), today's top saucers, the board on a second screen, the operator menu, press-to-hold | `made for a queue: 90 s a night, no wi-fi, a second screen for the people waiting` |
| 1:36–2:20 | How it was made | Rider with `Run.step()`, a session of Claude in JetBrains Air; the one-sentence brief → three ideas → "I am the moon"; five art styles → kawaii; tests, bot nights, a 1000-night soak; "the agent cannot hear": sound checked by spectrogram; an agent that broke rules on purpose to test the tests; booth code shared with Quack; the counters | one line per beat, see below |
| 2:20–2:35 | End card | Best moments two beats each, dawn, MOO, moo.ontwrpn.com, the tools | `Acceptable. The cows seem unbothered.` |

"How it was made" in beats (each line is a caption over real material):

1. `built in jetbrains rider: godot 4.7, gdscript` — Rider on `scripts/core/run.gd`, `Run.step()`.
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
- Music: the game's own night theme (`assets/audio/music/night.wav`, about 97.5 BPM); cuts on its beat. Sound effects come from the takes. −14 LUFS.
- Only real footage and real numbers from the repository. No third-party logos or music.
- One transition: the beam (a column of light wipes from one shot to the next).

## Takes

Game footage is filmed from seeded bot nights through the real arena, so every shot can be filmed again on a newer build with one command:

1. `godot --headless --path . -s res://tools/find_takes.gd -- 200` prints every moment of 200 HeroBot nights with its frame: aboard, lit_aboard, combo, caught, bark, hour, lamp, fake, shadow, look (with how high the highest thing hangs), hm, finished. Add `reckless` for nights with one catch.
2. `tools/record_take.sh <seed>[:reckless] <first frame> <frames> "$HOME/Movies/Moo video/footage/<name>"` saves 1920×1080 PNGs at 60 fps with the window minimised, `take.wav` (the logged effects), `sounds.csv` and `ufo.csv` (the saucer's position, which drives the camera).

The take list is filled in when the takes are filmed.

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
