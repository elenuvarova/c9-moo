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

A booth game has a few seconds to explain itself. We wanted one rule a passer-by gets from watching a single round: **hold the button to beam a cow up; when the farmer's window lights up, let go.** Let go in time and the saucer puts on a moon face. The farmer squints at two moons, says "Hm." and goes back to bed.

## What it does

- **Hold to beam, let go to hide.** Fly the saucer over the farm and pull up calves, cows, a prize cow, and by mistake chickens, a scarecrow or the dog.
- **A shadow that never lies.** Before every look a shadow grows in the window for at least 0.6 seconds. Keep the beam on and a slipper flies. The third catch ends the night.
- **Greed is the game.** A cow that arrives while the window is lit scores double.
- **One night in 90 seconds**, from midnight to the rooster. Each hour brings something new: fake lamps, grandma with a candle, a dog that barks.
- **A report from base** with your haul and one dry remark: "It does not moo. We checked."

## Why it suits a booth

There is no tutorial: the first hour holds only the basics. Between players the game resets itself and a bot shows how to play. Scores are kept in a local file, so it works without Wi-Fi, and a second monitor can show today's top ten and the live score to the queue. It also runs in a browser, with touch controls on phones.

## How we built it

Godot 4.7 and GDScript in **JetBrains Rider**, with Claude running through **JetBrains Air** and in a terminal session on the same project. Elena decided what the game is and what to fix after the big reviews; Claude wrote the code, the tests and the tools and made the sprites and sounds, almost all in PixelLab. `AI_SHOWCASE.md` in the repository logs the work task by task. The booth shell (screens, leaderboard, operator menu) comes from Elena's other entry, Quack; the game itself is new.

## Challenges we ran into

- **Fair warning, measured.** "The shadow never lies" is a promise, so a test plays sixty greedy nights and checks every single look.
- **What a newcomer does.** Someone who kept holding the button after a catch was treated as idle and sent back to the title. Now a held button always counts as a player, and `LET GO` appears over the saucer.

## Tested by people and by machines

About five people played Moo, on a laptop and on phones, and we changed the game after their remarks. Behind them stand 539 automated tests and 3000 booth cycles in a row without a leak.

## What we learned

The cheapest tutorial is time. Difficulty grows with the hours of the night, so a player meets the characters a few at a time.

## What's next

A day at a real booth with a real queue, the leaderboard on a real second monitor, and Elena's own recorded "moo".
```

### Open issues the text above must keep honest

True on 24 Dec 2026. Update "Challenges" and "What's next" if any is resolved before submitting.

- About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). There has been no day at a real booth.
- Nobody has listened to the sounds yet; they were checked only by measurement.
- The second-monitor leaderboard has been seen on a virtual second monitor on Windows, not on a real one and not on a Mac; the Windows build and a gamepad have been played by a script on a GitHub machine, not by a person. That script plays builds made on GitHub from the same commit; the released `Moo.exe` itself has not been started on Windows yet. The scripted checks of the phone controls ran in browser emulation; on real phones only testers played.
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
