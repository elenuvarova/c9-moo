# Devpost submission: Moo

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET); the plan submits Moo on 10 Jan. Requirements re-read on 12 Dec 2026 at <https://cloud9.devpost.com/>, <https://cloud9.devpost.com/details/submission-specifics>, <https://cloud9.devpost.com/rules> and the organisers' forum answers.

Every number below comes from the repository and is listed with its source in [case/claims.md](case/claims.md). Re-check them on the day you submit (see the checklist at the end).

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://moo.ontwrpn.com> in any browser, keyboard or touch; macOS and Windows builds in a GitHub Release |
| Code repository (public, open-source licence shown in the About panel) | <https://github.com/elenuvarova/c9-moo>, MIT, `.idea` and `.junie` committed |
| Demo video (public on YouTube, under 3 minutes, showing the project working) | not rendered yet: the latest cut is `~/Movies/Moo video/renders/moo-v0.3.mp4`, and it shows the screens as they were before 24 Dec; upload text below |
| Text description: features, and which JetBrains tools did what | "About the project" and "JetBrains tools" below |
| Methodology write-up | "Methodology" below |
| Category | Category 3: Event Mini Game |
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

UFOs stealing cattle is an old joke, and there are games about it. Moo's own part is the bluff: when the beam goes off during a look, the saucer puts on a moon face. The farmer squints at two moons, says "Hm." and goes back to bed, while a cow hangs in mid-air between them, still chewing.

## What it does

- **Hold to beam, let go to hide.** Arrows (or a stick) fly the saucer over the farm. Hold the one button and the beam pulls up whatever is below: calves, cows, the prize cow with a ribbon, and also chickens, the scarecrow, the long johns on the line and the dog.
- **A warning that never lies.** Before every look the window lights, then a shadow grows behind the shutters for at least 0.6 seconds, then the farmer leans out. Let go in time and the cargo freezes in the air; keep the beam on and a slipper flies, the saucer tumbles, and the stamp says why: `CAUGHT - HE SAW THE BEAM` the first time in a night, then what you were caught with, `CAUGHT - PRIZE COW AT 84%`.
- **Greed is the game.** A cow that arrives while the window is already lit scores double (`NERVES x2`); two cows in one hold pay a `DOUBLE MOO`. Every hold is a choice between dropping the cow at 80 % and pushing on.
- **One night, five hours, no tutorial.** A run is a night from 00:00 to the rooster at 05:00, 90 seconds by default. Each hour brings something new: fake lamps, chickens and a prize cow at 01:00, grandma with a candle in the attic at 02:00, a sleeping dog that barks if you beam too close at 03:00, a farmer who cannot sleep at 04:00.
- **A report from base.** After the night, the haul as pictures, the score, and one dry remark from base: "Wrong animal. Please re-read the briefing." "The dog has taken command of the ship." "It does not moo. We checked."
- **Pick your pilot.** Left and right on the title choose one of four aliens to fly the saucer; the leaderboard shows each player's pilot beside the name.
- **Made for a queue.** Three letters for the top ten, today's leaderboard, then back to an attract screen where a bot plays with captions ("SHH. YOU ARE THE MOON"). Nothing needs resetting between players. A second monitor shows today's top ten and the live score of the night in progress, so the people waiting watch along. Scores are a local file, so everything works with Wi-Fi off.
- **Run by one person.** Hold Esc for two seconds: volume, music, screen shake, night length (1:00–2:30), a press-to-hold mode for players who cannot hold a button, display, scores reset, and which build is running.
- **Plays in a browser too.** On a phone or tablet, the left thumb flies and the right thumb beams.

## How we built it

Godot 4.7.2 and GDScript in **JetBrains Rider**, with Claude running inside Rider through **JetBrains Air**, and in a terminal session on the same project, as the agent that wrote the code.

The whole night is plain classes with no scene nodes: `Run.step(delta, move, beam_held)` moves the saucer, the beam, the watchers, the animals and the score. Scenes only draw its state. The same class is played by a person, by 530 automated tests, by the attract-screen bot, by bots that play thousands of seeded nights to check the balance, and by a soak harness that plays 1000 full booth cycles in a row and checks that nothing leaks.

Elena Uvarova decided what the game is: the moon bluff out of three proposals, the kawaii art style out of five, the fixes after each review. Claude, in JetBrains Air, wrote the code, the tests and the tools, and generated the sprites and sounds in PixelLab (one effect with a script of its own), picking most of them itself when Elena asked it to. `AI_SHOWCASE.md` logs every task with who decided.

The booth shell (screens, leaderboard, operator menu, second-monitor window, soak test, the web page around the game) comes from Elena's other entry, Quack, and is listed file by file in `docs/ported-from-quack.md`. The game itself is new, and so is the loading screen.

## Challenges we ran into

- **Fair warning, measured.** "The shadow never lies" is a promise, so it is a number: every look comes after a shadow of at least 0.6 s, plus 0.1 s in which a look cannot catch, for booth TVs that lag. A test plays sixty greedy nights with the farmer, grandma and the dog together and checks every single look.
- **An agent that cannot hear made the sound.** Every effect was checked by measurement instead: loudness, peaks, silent edges and a spectrogram each. The first bell was nearly silent and was made again; the beam hum loops by cross-fading its end into its start, and its pitch climbs as the cow rises.
- **What a newcomer does.** Reviews found that a player who keeps holding the button after a catch, or holds the press that started the night, was treated as idle and sent back to the title. Now a held button is always a player, and a `LET GO` word appears over the saucer.
- **A leak that was a font cache.** The first 1000-night soak said `leak`: objects crept up while nodes stayed flat. Logging every night showed it rose only when a string was drawn for the first time; each font caches about 64 shaped strings and then stops. The soak now fills those caches first, instead of loosening its rule.

## Accomplishments that we're proud of

- A complete booth loop, from attract to leaderboard and back, with no reset between players, playable in a browser and as a desktop build.
- Warnings that work without colour and without sound: every one is also a shape and a movement, checked under simulated colour blindness; the beam cannot flash more than three times a second, and the whole picture passes the flash test of WCAG 2.3.1.
- 530 automated tests, all green on macOS and on Linux; on Windows the 446 of the afternoon of 24 Dec were. On 12 Dec an agent broke 52 of the game's rules on purpose, one at a time, to see which the tests notice: 39 were caught; tests were added for the other 13, and now all 52 are.
- 3000 booth cycles in a row with flat node and object counts, on 12 Dec and again on 23 Dec.

## What we learned

The cheapest tutorial is time. Because difficulty grows with the hours of the night, not with the score, a player who lasts until dawn meets every character in one run, a few at a time. And with an agent writing the code, the scarce thing is decisions, so the plan, the reviews and every call are written down in the repository.

## What's next

- A playtest with people at a booth, and tuning from the session log the game already writes.
- The second-monitor leaderboard on real hardware, the Windows build played by a person on a Windows PC, and a real phone.
- Elena's own recorded "moo" in place of the generated one.
```

### Open issues the text above must keep honest

True on 24 Dec 2026. Update "Challenges" and "What's next" if any is resolved before submitting.

- No playtest with people has been run yet (the one planned for 13 Dec is not on record).
- Nobody has listened to the sounds yet; they were checked only by measurement.
- The second-monitor leaderboard has been seen on a virtual second monitor on Windows, not on a real one and not on a Mac; the Windows build and a gamepad have been played by a script on a GitHub machine, not by a person; the phone controls were checked in browser emulation only.
- The two-hour soak at normal speed ran clean on 23 Dec (72 nights, no growth) on a Mac busy with other work; it has not been run on the booth's own computer.

## Potential Impact

Devpost's criterion: "a credible, specific case for solving a real problem for a real audience". Fold into "About" if there is room, or keep for the methodology.

```markdown
**Who it is for.** The people who staff an event booth (Cloud9 at a tournament or a fan festival, JetBrains at GDC) and the fans and developers walking past them. The booth staff need a game that runs all day without them; the passers-by have a few seconds of attention and a queue behind them.

**The problem.** A booth game fails in three ways: nobody understands it from the aisle, one player holds the machine for ten minutes, or it breaks at 3 pm and nobody notices. Moo answers each: one rule shown by a bot on the attract screen, a night capped at 90 seconds (1:00 to 2:30 by the operator), and a loop that resets itself, recovers from a damaged score file, and was played 3000 times in a row without growth.

**What it adds for the crowd.** A second screen with today's top ten and the live score turns the queue into an audience, and the three-letter names give people a reason to come back before the end of the day.
```

## Methodology write-up

Devpost asks for "a short explanation of your approach and how your tool solves the category's problem".

```markdown
The category asks for a booth game that is quick, understood with no tutorial, and survives a day of strangers. We designed from the queue backwards.

**Understood in seconds.** One rule, and a picture that explains it: a lit window means "let go". The warning has three stages (lamp, shadow, look) and the shadow is never shorter than 0.6 s, so the game is fair to someone who has never played. Each hour of the night adds something new, so the first one holds only calves, cows and one farmer, and he looks out no earlier than the sixth second. The attract screen shows a bot playing, with a caption for what it is doing.

**Quick.** A night is 90 seconds (the operator can choose 1:00 to 2:30). Twenty seconds without input ends it. The report and the leaderboard stay six seconds each and the name screen saves itself after fifteen quiet seconds (a minute at most), so the next player never waits for someone who walked away.

**Booth-ready.** Every night gets a fresh game object; a soak harness plays 1000 full booth cycles headless and checks that node and object counts stay flat. Scores are a local JSON file written through a temporary file and a rename, so a pulled plug cannot half-write it; the save before it is kept, and a damaged file is moved aside, not lost. The operator menu sits behind a two-second Esc hold and shows which build is running.

**Competitive.** Greed is rewarded (a cow delivered under a lit window scores double), so a good player plays closer to the farmer's look than a careful one, and the second screen's live score shows the queue who is doing it.
```

## JetBrains tools

Devpost asks for "a brief explanation of which JetBrains tools you used and what each one did".

```markdown
- **JetBrains Rider**: the IDE of the whole project. The Godot project and its GDScript, running and debugging the game, version control. The `.idea` folder is committed.
- **JetBrains Air, with Claude as the agent, inside Rider** (and Claude in a terminal session): the builder. From a written, dated plan it wrote the game core test first, the booth screens, the bots, the soak harness, the export, publishing and video-take tools and the web loader; it ran the reviews and the fixes; it generated sprite and sound candidates in PixelLab. `AI_SHOWCASE.md` logs every task, what was kept, what was rejected and who decided.
```

Form question "Did you use JetBrains IDEs with JetBrains Air to build or orchestrate your project?": **Yes**.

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

Upload in this order. Images 1–3 and the GIF are real frames from seeded bot nights of the build at commit `d1c8bde`. Images 4–6 were made again on 24 Dec, after the screens changed: 4 is a real frame of the web build (`tools/web_play.cjs <dir> gallery`), 5 is the game's report of the bot's night with seed 7, 6 is the leaderboard drawn by the game with sample names and scores. Frames are 1920×1080, padded to 1920×1280 (3:2) with the night's colour.

| File | Caption |
|---|---|
| `img/devpost/1-two-moons.png` | The farmer looks out and sees two moons. The cow hangs in the air, still chewing. |
| `img/devpost/2-nerves.png` | Hold through the lamp: a cow under a lit window scores double. |
| `img/devpost/3-grandma.png` | 02:00: grandma has a candle, and her own window. |
| `img/devpost/4-caught.png` | Caught with the beam on: the slipper comes out, and the stamp says why. |
| `img/devpost/5-report.png` | The report from base, with one dry remark. |
| `img/devpost/6-board.png` | The second screen: today's top saucers and the live score, stored locally, no Wi-Fi needed (sample names). |
| `img/devpost/moo.gif` | Fourteen seconds of play (640×360). |

## YouTube upload

- **File:** `~/Movies/Moo video/renders/moo-v1.0.mp4`, still to be rendered; the latest cut is `moo-v0.3.mp4` (3840×2160, 60 fps, −14 LUFS).
- **Visibility:** Public. Not "made for kids".
- **Title:** `Moo: a booth game where a UFO pretends to be the moon (Cloud9 × JetBrains hackathon)`
- **Thumbnail:** `img/devpost/1-two-moons.png` cropped to 16:9.
- **Description:**

```
Moo is a one-button booth game: a UFO steals cows at night, and when the farmer looks out of the window, it lets go and pretends to be the moon. Nights last 90 seconds; the leaderboard works offline and can sit on a second monitor.

Play it in your browser: https://moo.ontwrpn.com
Source (MIT): https://github.com/elenuvarova/c9-moo
How AI and JetBrains tools built it: https://github.com/elenuvarova/c9-moo/blob/main/AI_SHOWCASE.md

Built with Godot 4.7 in JetBrains Rider, with Claude in JetBrains Air. Sprites and sound made in PixelLab, but for one sound effect made by a script and the logo, built in Figma.
Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.

0:00 Two moons
0:14 The job
0:24 00:00, the night begins
0:34 01:00, greed
0:46 02:00, grandma
0:54 03:00, the dog
1:02 04:00, caught
1:12 05:00, shift over
1:16 The booth: report, name, leaderboard, second screen
1:36 How it was made: Rider, Air, tests, bots
2:20 Play it
```

- **Tags:** `godot, indie game, pixel art, booth game, arcade, jetbrains, rider, jetbrains air, ai agents, hackathon`

## Submission-day checklist

Each step is Elena's; none has been done.

1. Re-run `tools/test.sh` and `tools/soak.sh 1000`; update the numbers here, in the README, `AI_SHOWCASE.md` and `case/claims.md` if they changed.
2. Merge `proto/greybox` into `main` (fast-forward; `main` is still the empty project, and it is what visitors see first).
3. Make the repository public. Check that the About panel shows "MIT license", set the website to https://moo.ontwrpn.com and add topics. Publish Quack at the same time, or `docs/ported-from-quack.md` names a private repository.
4. Build with `tools/export.sh`, tag `v1.0`, attach `build/macos/Moo.zip` and `build/windows/Moo-windows.zip` (`Moo.exe` with `NOTICES.txt`) to a GitHub Release.
5. Remove `noindex` from moo.ontwrpn.com (the `X-Robots-Tag` header and `robots.txt` in the `moo-web` repo, and the `robots` line in `web/shell.src.html`, then rebuild `web/shell.html`) and republish with `tools/publish_web.sh`.
6. Upload the video to YouTube as Public with the text above (chapters follow the plan in `docs/video-plan.md`, which cut v0.3 keeps to; check them against the final cut).
7. On Devpost: create the project, choose Category 3, answer the JetBrains Air question, add the bonus link. Paste each section above, upload the gallery, add the YouTube link, and submit by 10 Jan.
8. Open every link from a private browser window: the game, the repository, the release, the video, `AI_SHOWCASE.md`.

**Keep in mind:** Quack and Busy Cat are separate entries by the same author, and the rules ask that each be "unique and substantially different". Moo shares Quack's booth shell (listed in `docs/ported-from-quack.md`); the games themselves differ (side view, hold and let go, a watcher at a window, difficulty by the hour). The text above says so openly.
