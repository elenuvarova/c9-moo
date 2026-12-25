# Devpost submission: Moo

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET); the plan submits Moo on 10 Jan. Requirements re-read on 12 and 24 Dec 2026 at <https://cloud9.devpost.com/>, <https://cloud9.devpost.com/details/submission-specifics>, <https://cloud9.devpost.com/rules> and the organisers' forum answers.

Every number below comes from the repository and is listed with its source in [case/claims.md](case/claims.md). Re-check them on the day you submit.

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://moo.ontwrpn.com> in a current browser, keyboard or touch; macOS and Windows builds in a GitHub Release |
| Code repository (public, open-source licence shown in the About panel) | <https://github.com/elenuvarova/c9-moo>, MIT (art and audio CC BY 4.0), `.idea` and `.junie` committed |
| Demo video (public on YouTube, under 3 minutes, showing the project working) | `~/Movies/Moo video/renders/moo-v1.2.mp4`, 2:45, game filmed on 24 Dec from the published build `e430527`, Rider and Air on 25 Dec; not uploaded yet, upload text below |
| Text description: features, and which JetBrains tools did what | "About the project" and "JetBrains tools" below |
| Methodology write-up | "Methodology" below |
| Category | Category 3: Event Mini Game |
| New or existing project | New: the first commit is of 8 Dec 2026. The booth shell comes from Elena's other entry, Quack ([ported-from-quack.md](ported-from-quack.md)) |
| Testing instructions | "Testing instructions" below |
| Junie | Not used for Moo |
| Bonus: Best AI-Powered Workflow Story | [AI_SHOWCASE.md](../AI_SHOWCASE.md) (direct link below) |
| Gallery images | [img/devpost/](img/devpost/): six 1920×1280 PNGs and a GIF |

---

## Project name

Moo

## Tagline (max 200 characters)

> A UFO steals cows at night. When the farmer looks out, let go of the button and pretend to be the moon. One button, 90 seconds, a leaderboard that works without Wi-Fi.

(167 characters.)

## About the project

Paste into the "About the project" field (Markdown).

```markdown
## Inspiration

A booth game has a few seconds to explain itself to someone in a queue. We wanted one rule a passer-by gets from watching a single round: **hold the button to beam a cow up; when the farmer's window lights up, let go.**

UFOs stealing cattle is an old joke, and there are games about it. Moo's own part is the bluff: let go while a window is lit, and the saucer puts on a moon face. The farmer squints at two moons, says "Hm." and goes back to bed, while a cow hangs in mid-air under one of them, still chewing.

## What it does

- **Hold to beam, let go to hide.** Arrows (or a stick) fly the saucer over the farm. Hold the one button and the beam pulls up whatever is below: calves, cows, the prize cow with a ribbon, and also chickens, the scarecrow, the long johns on the line and the dog.
- **A shadow that never lies.** Before every look a shadow grows in the lit window for at least 0.6 seconds, then the farmer leans out. Let go in time and the cargo hangs in the air while he looks; keep the beam on and a slipper flies, the saucer tumbles, and the stamp says why: `CAUGHT - HE SAW THE BEAM` the first time in a night, then what you were caught with, `CAUGHT - PRIZE COW AT 84%`. The third catch ends the night.
- **Greed is the game.** A cow that arrives while the window is already lit scores double (`NERVES x2`); two cows in one hold pay a `DOUBLE MOO`. Every hold is a choice between dropping the cow at 80 % and pushing on.
- **One night, five hours, no tutorial.** A run is a night from 00:00 to the rooster at 05:00, 90 seconds by default. Each hour brings something new: fake lamps, chickens and a prize cow at 01:00, grandma with a candle in the attic at 02:00, a sleeping dog that barks if you beam too close at 03:00, a farmer who cannot sleep at 04:00.
- **A report from base.** After the night, the haul as pictures, the score, and one dry remark from base: "Wrong animal. Please re-read the briefing." "The dog has taken command of the ship." "It does not moo. We checked."
- **Pick your pilot.** Left and right on the title choose one of four aliens to fly the saucer; the leaderboard shows each player's pilot beside the name.
- **Made for a queue.** Three letters for the top ten, today's leaderboard, then back to an attract screen where a bot plays with captions ("SHH. YOU ARE THE MOON"). Nothing needs resetting between players. A second monitor shows today's top ten and the live score of the night in progress, so the people waiting watch along. Scores are a local file, so everything works with Wi-Fi off.
- **Run by one person.** Hold Esc for two seconds: volume, music, screen shake, night length (1:00–2:30), a press-to-hold mode for players who cannot hold a button, display, scores reset, and which build is running.
- **Plays in a browser too.** On a phone or tablet, the left thumb flies and the right thumb beams.

## How we built it

Godot 4.7.2 and GDScript in **JetBrains Rider**, with Claude running inside Rider through **JetBrains Air**, and in a terminal session on the same project, as the agent that wrote the code.

The whole night is plain classes with no scene nodes: `Run.step(delta, move, beam_held)` moves the saucer, the beam, the watchers, the animals and the score. Scenes only draw its state. The same class is played by a person, by many of the 539 automated tests, by the attract-screen bot, by bots that play thousands of seeded nights to check the balance, and by a soak harness that plays 1000 full booth cycles in a row and checks that nothing leaks.

Elena Uvarova decided what the game is (the moon bluff out of three proposals, the kawaii art style out of five) and, after the big reviews, what to fix. Claude, in JetBrains Air, wrote the code, the tests and the tools, and generated the sprites and sounds in PixelLab (one effect with a script of its own), picking most of them itself. `AI_SHOWCASE.md` logs the work task by task, with who decided.

The booth shell (screens, leaderboard, operator menu, second-monitor window, soak test, the web page around the game) comes from Elena's other entry, Quack, and is listed file by file in `docs/ported-from-quack.md`. The game itself is new, and so is the loading screen.

## Challenges we ran into

- **Fair warning, measured.** "The shadow never lies" is a promise, so it is a number: every look comes after a shadow of at least 0.6 s, plus 0.1 s in which a look cannot catch, for booth TVs that lag. A test plays sixty greedy nights with the farmer, grandma and the dog together and checks every single look.
- **An agent that cannot hear made the sound.** Every effect was checked by measurement instead: loudness, peaks, silent edges and a spectrogram each. The first bell was nearly silent and was made again; the beam hum loops by cross-fading its end into its start, and its pitch climbs as the cow rises.
- **What a newcomer does.** Reviews found that a player who keeps holding the button after a catch, or holds the press that started the night, was treated as idle and sent back to the title. Now a held button is always a player, and a `LET GO` word appears over the saucer.
- **A leak that was a font cache.** The first 1000-night soak said `leak`: objects crept up while nodes stayed flat. Logging every night showed it rose only when a string was drawn for the first time; each font caches about 64 shaped strings and then stops. The soak now fills those caches before it starts counting.

## Accomplishments that we're proud of

- A complete booth loop, from attract to leaderboard and back, with no reset between players, playable in a browser and as a desktop build.
- Warnings that work without colour and without sound: the shadow before every look is a shape that grows, checked under simulated colour blindness; the beam cannot flash more than three times a second, and the whole picture passes the flash test of WCAG 2.3.1.
- 539 automated tests, all green on macOS, Linux and Windows. On 12 Dec an agent broke 52 of the game's rules on purpose, one at a time, to see which the tests notice: 39 were caught; tests were added for the other 13, and now all 52 are.
- 3000 booth cycles in a row with flat node and object counts, on 12 Dec and again on 23 Dec.

## What we learned

The cheapest tutorial is time. Because difficulty grows with the hours of the night, not with the score, a player who lasts until dawn meets nearly every character in one run, a few at a time. And with an agent writing the code, the scarce thing is decisions, so the calls, and most of the reviews behind them, are written down in the repository.

## What's next

- A playtest with people at a booth, and tuning from the session log the game already writes.
- The second-monitor leaderboard on real hardware, the Windows build played by a person on a Windows PC, and a real phone.
- Elena's own recorded "moo" in place of the generated one.
```

### Open issues the text above must keep honest

True on 24 Dec 2026. Update "Challenges" and "What's next" if any is resolved before submitting.

- No playtest with people has been run yet (the one planned for 13 Dec is not on record).
- Nobody has listened to the sounds yet; they were checked only by measurement.
- The second-monitor leaderboard has been seen on a virtual second monitor on Windows, not on a real one and not on a Mac; the Windows build and a gamepad have been played by a script on a GitHub machine, not by a person. That script plays builds made on GitHub from the same commit; the released `Moo.exe` itself has not been started on Windows yet. The phone controls were checked in browser emulation only.
- The two-hour soak at normal speed ran clean on 23 Dec (72 nights, no growth) on a Mac busy with other work; it has not been run on the booth's own computer.

## Potential Impact

Devpost's criterion: "a credible, specific case for solving a real problem for a real audience". Fold into "About" if there is room, or keep for the methodology.

```markdown
**Who it is for.** The people who staff an event booth (Cloud9 at a tournament or a fan festival, JetBrains at GDC) and the fans and developers walking past them. The booth staff need a game that runs all day without them; the passers-by have a few seconds of attention and a queue behind them.

**The problem.** A booth game fails in three ways: nobody understands it from the aisle, one player holds the machine for ten minutes, or it breaks at 3 pm and nobody notices. Moo answers each: one rule shown by a bot on the attract screen, a night capped at 90 seconds (1:00 to 2:30 by the operator), and a loop that resets itself, recovers from a damaged score file, and ran 3000 times in a row with a bot at the controls, without a leak.

**What it adds for the crowd.** A second screen with today's top ten and the live score turns the queue into an audience, and the three-letter names give people a reason to come back before the end of the day.
```

## Methodology write-up

Devpost asks for "a short explanation of your approach and how your tool solves the category's problem".

```markdown
The category asks for a booth game that is quick, understood with no tutorial, and survives a day of strangers. We designed from the queue backwards.

**Understood in seconds.** One rule, and a picture that explains it: a lit window means "let go". The warning is a shadow in the lit window, often with a lamp before it, and it is never shorter than 0.6 s, so the game is fair to someone who has never played. Each hour of the night adds something new, so the first one holds just calves, cows, a scarecrow, some washing and one farmer, and he looks out no earlier than the sixth second. The attract screen shows a bot playing, with a caption for what it is doing.

**Quick.** A night lasts up to 90 seconds (the operator can choose 1:00 to 2:30). The third catch ends it sooner, and so do twenty seconds without input. The report and the leaderboard stay six seconds each and the name screen saves itself after fifteen quiet seconds (a minute at most), so the next player never waits long for someone who walked away.

**Booth-ready.** Every night gets a fresh game object; a soak harness plays 1000 full booth cycles headless and checks that node and object counts stay flat. Scores are a local JSON file written through a temporary file and a rename, so a pulled plug cannot half-write it; the save before it is kept, and a damaged file is moved aside, not lost. The operator menu sits behind a two-second Esc hold and shows which build is running.

**Competitive.** Greed is rewarded (a cow delivered under a lit window scores double), so a good player plays closer to the farmer's look than a careful one, and the second screen's live score shows the queue who is doing it.
```

## JetBrains tools

Devpost asks for "a brief explanation of which JetBrains tools you used and what each one did".

```markdown
- **JetBrains Rider**: the IDE of the whole project. The Godot project and its GDScript, running and debugging the game, version control. The `.idea` folder is committed.
- **JetBrains Air, with Claude as the agent, inside Rider** (and Claude in a terminal session): the builder. From a written, dated plan it wrote the game core test first, the booth screens, the bots, the soak harness, the export, publishing and video-take tools and the web loader; it ran the reviews and the fixes; it generated sprite and sound candidates in PixelLab. `AI_SHOWCASE.md` logs the work task by task: what was kept, what was rejected and who decided.
```

Form question "Did you use JetBrains IDEs with JetBrains Air to build or orchestrate your project?": **Yes**.

## Testing instructions

```markdown
1. Open https://moo.ontwrpn.com in Chrome, Firefox or Safari. No account, nothing to install.
2. When the loading screen says PRESS SPACE TO CONTINUE, press Space; press it again on the title to start a night. On a phone or tablet, tap instead.
3. The arrows fly the saucer. Hold Space over a cow to beam it up; let go when a window lights up. On a phone or tablet, the left thumb flies and the right thumb beams.
4. A night lasts up to 90 seconds, and the third catch ends it. Then come the report, three letters for the leaderboard if the score made the top ten, and the title again. Leave the title alone and a bot plays.
5. Hold Esc for two seconds for the operator menu: volume, night length, press-to-hold.

The same game for macOS and Windows, with a second-monitor leaderboard: https://github.com/elenuvarova/c9-moo/releases/tag/v1.0. The Windows build is not signed and the Mac one is not notarised. On Windows, choose More info, then Run anyway. On a Mac, try to open it once, then System Settings → Privacy & Security → Open Anyway.

From source (Godot 4.7.2): `tools/test.sh` runs the 539 tests, and `tools/soak.sh 1000` plays 1000 booth cycles without a window.
```

## Bonus: Best AI-Powered Workflow Story

Link to paste: `https://github.com/elenuvarova/c9-moo/blob/main/AI_SHOWCASE.md`

## Built with

```
godot, gdscript, jetbrains-rider, jetbrains-air, claude, pixellab, figma, gdunit4, html5, webassembly
```

## "Try it out" links

- https://moo.ontwrpn.com
- https://github.com/elenuvarova/c9-moo
- https://github.com/elenuvarova/c9-moo/releases/tag/v1.0

## Gallery

Upload in this order. All were made again on 24 Dec, after the screens changed. Images 1–3 and the GIF are real frames from seeded bot nights of the published build `e430527` (the video's takes); 4 is a real frame of the web build (`tools/web_play.cjs <dir> gallery`), 5 is the game's report of the bot's night with seed 7, 6 is the leaderboard drawn by the game with sample names and scores. Frames are 1920×1080, padded to 1920×1280 (3:2) with the night's colour.

| File | Caption |
|---|---|
| `img/devpost/1-two-moons.png` | The farmer looks out and sees two moons. Two cows hang in the air, still chewing. |
| `img/devpost/2-nerves.png` | Hold through the lamp: a cow under a lit window scores double. |
| `img/devpost/3-grandma.png` | 02:00: grandma has a candle, and her own window. |
| `img/devpost/4-caught.png` | Caught with the beam on: the slipper comes out, and the stamp says why. |
| `img/devpost/5-report.png` | The report from base, with one dry remark. |
| `img/devpost/6-board.png` | The second screen: today's top saucers and the live score, stored locally, no Wi-Fi needed (sample names). |
| `img/devpost/moo.gif` | Fourteen seconds of play (640×360). |

## YouTube upload

- **File:** `~/Movies/Moo video/renders/moo-v1.2.mp4` (2:45, 3840×2160, 60 fps, −14 LUFS).
- **Visibility:** Public. Not "made for kids".
- **Title:** `Moo: a booth game where a UFO pretends to be the moon (Cloud9 × JetBrains hackathon)`
- **Thumbnail:** `img/devpost/1-two-moons.png` cropped to 16:9.
- **Description:**

```
Moo is a one-button booth game: a UFO steals cows at night, and when the farmer looks out of the window, it lets go and pretends to be the moon. A night lasts up to 90 seconds; the leaderboard works offline and can sit on a second monitor.

Play it in your browser: https://moo.ontwrpn.com
Source (MIT): https://github.com/elenuvarova/c9-moo
How AI and JetBrains tools built it: https://github.com/elenuvarova/c9-moo/blob/main/AI_SHOWCASE.md

Built with Godot 4.7 in JetBrains Rider, with Claude in JetBrains Air. Sprites and sound made in PixelLab, but for one sound effect made by a script and the logo, built in Figma.
Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.

0:00 Two moons, and the job
0:20 00:00, the night begins
0:30 01:00, greed
0:41 02:00 and 03:00, grandma and the dog
0:56 04:00, caught, and the rooster
1:15 The booth: name, leaderboard, second screen
1:31 How it was made: Rider, Air, tests, bots
2:27 Play it
```

- **Tags:** `godot, indie game, pixel art, booth game, arcade, jetbrains, rider, jetbrains air, ai agents, hackathon`
