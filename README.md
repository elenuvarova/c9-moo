# Moo

A small UFO over a farm at night. Beam up the cows before the farmer looks out of the window. When the window lights up, let go: the UFO pretends to be the moon.

![The farmer leans out of his lit window with a flashlight and sees two moons: the real one, and the UFO with a moon's face above two cows that hang in the air](docs/screenshot.png)

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game). Full design: [docs/design.md](docs/design.md). What was done, day by day: [AI_SHOWCASE.md](AI_SHOWCASE.md).

**Play in a browser:** https://moo.ontwrpn.com (keyboard, or touch on a phone or tablet).

**Download for macOS or Windows:** [the latest release](https://github.com/elenuvarova/c9-moo/releases/latest). Neither build is notarised or signed; [docs/booth-guide.md](docs/booth-guide.md) says how to open them.

**Status:** version 1.0, the full game with art and sound. The sprites, the shapes drawn in code, 15 sound effects and the night theme are in (sources in [assets/ASSETS.md](assets/ASSETS.md)); the sounds still wait for Elena's ear, and her own recorded moo will replace the generated one. About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). A plan for a recorded playtest is in [docs/playtest.md](docs/playtest.md). The booth loop: attract with a bot (left and right pick one of four alien pilots) → night → mission report with a stamp → three-letter name → today's leaderboard (on a second monitor if there is one), an operator menu (hold Esc 2 s). Running a booth: [docs/booth-guide.md](docs/booth-guide.md).

## Controls

Left and right arrows (or A/D, or a gamepad's left stick or d-pad) to fly. One button (Space, Enter or Z; on a gamepad A, B, X, Y, either shoulder or Start): hold to beam, let go to hide. Every connected gamepad plays.

On a phone or tablet: left thumb flies, right thumb beams (sideways gives a bigger farm). On an iPhone, Share → Add to Home Screen should open it full screen (set up and checked in Safari's engine on a computer; not yet tried on a real iPhone).

In the browser, a download that fails or breaks off is reported on the loading screen, and a hidden tab is silent.

Keys are bound by position: on an AZERTY keyboard the keys in the places of A, D and Z do what A, D and Z do here. Arrows, Space and Enter are the same everywhere.

## Accessibility

- One button and a direction; an operator option turns holding into press-once, press-again.
- Every warning is a shape and a sound as well as a colour: the lamp, the shadow in the window, a blinking `!`, shutters thrown open, a `WOOF` bubble. Checked with simulated red-green colour blindness (`docs/probes/colour-check-*.png`).
- The beam never flashes more than three times a second: after it goes off it cannot light again for 0.35 s, and a test holds it to that. Recorded play measured 0.5 to 1.5 flashes a second (12 Dec, with that day's version of `tools/check_flashes.py`), and the whole picture passes the flash test of WCAG 2.3.1 (23 Dec, `tools/web_play.cjs flashes`).
- From the first shadow to the look there is always at least 0.6 s; a test checks it on hundreds of random nights.

## How it was made

Elena Uvarova came up with the game, approved its rules and settled the open questions. Claude (Anthropic), running inside JetBrains Rider through JetBrains Air and in a terminal session, wrote the code, tests and tools, generated sprite and sound candidates in PixelLab and picked most of them itself. Every step is logged in [AI_SHOWCASE.md](AI_SHOWCASE.md): what was kept, what was thrown away, and who decided.

## Stack

- Godot 4.7.2, GDScript, Compatibility renderer (one look for the booth build and the web build)
- JetBrains Rider with Godot support, JetBrains Air with Claude
- 320×180 canvas, integer scaling to 1920×1080
- Tests: [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3 (MIT), vendored in `addons/gdUnit4`
- The booth code (screens, leaderboard, operator menu, second-monitor window, soak test) comes from the author's other entry, Quack: see [docs/ported-from-quack.md](docs/ported-from-quack.md)

## Run

Open the folder in Godot 4.7.2, or from a terminal:

```
godot --path .
```

## Test

```
tools/test.sh
```

Runs every suite under `tests/` headless and exits non-zero on failure. Set `GODOT_BIN` if `godot` is not on your `PATH`.

## Soak and monkey

```
tools/soak.sh 1000           # 1000 bot nights headless; node and object counts must not grow
tools/soak.sh --hours 2      # normal speed for 2 hours, frame times logged
tools/soak.sh --monkey       # random senseless input against the game's rules, 12 seeds of 30 cycles
```

Each run ends with a `RESULT` line: `clean`, `leak`, `broken` (a rule or a script error) or `frozen` (the watchdog stopped a silent run). The options and exit codes are in the header of [tools/soak.sh](tools/soak.sh).

## Other checks

| What | How to run | Needs |
|---|---|---|
| The web build in headless, muted browsers: hard cases, visitor paths, window sizes, flashes | `tools/export.sh web`, then `node tools/web_play.cjs <out-dir>` | Node, `playwright-core` on `NODE_PATH` and its browsers; `BROWSER=chromium`, `webkit` or `firefox`; `JOBS=1` (one scenario at a time) on a busy machine, where a key held by the clock on the wall is held too long |
| Players with a human reaction time and a referee that checks every frame of a night against [docs/design.md](docs/design.md) | part of `tools/web_play.cjs` (`tools/web_player.cjs`; visitor paths are in `tools/web_flows.cjs`) | as above |
| Flashes in filmed frames (WCAG 2.3.1) | `python3 tools/check_flashes.py <take dir or frames.json>` | Python 3; `ffmpeg` for a take folder |
| Scores, catches and remarks for bots with a person's reactions | `godot --headless --path . -s tools/persona_stats.gd -- --nights=1000` | Godot |
| The exported builds played by real key presses | `tools/hands/check.py`, run by [.github/workflows/stand-ins.yml](.github/workflows/stand-ins.yml) | CI only: it refuses to run elsewhere. A failed check leaves `fail-NN.trail.txt`, the game's own account of the minutes before it, beside the screenshots in the run's artifact |
| Tests, 1000 soak nights and three monkey seeds on Windows | [.github/workflows/windows-tests.yml](.github/workflows/windows-tests.yml) | GitHub Actions |

## Video takes

```
godot --headless --path . -s res://tools/find_takes.gd -- 200            # moments of 200 bot nights, with frames
godot --headless --path . -s res://tools/find_takes.gd -- 20 1 reckless  # nights with one catch
tools/record_take.sh 7:reckless 307 300 ~/Movies/take                   # 1920×1080 PNG frames + take.wav
```

## Build

```
tools/export.sh          # web, macOS and Windows into build/
tools/export.sh web      # one target
```

Needs the Godot 4.7.2 export templates, `python3` and `zip`. The script first deletes the old output, stops if a script or scene does not load, leaves no file behind from an export that fails, and checks that the pack holds only the game. The operator menu shows which commit a build was made from; the stamp is written into each build and kept beside them in `build/build.txt`, so an export made from the Godot editor has none and says so.

| Target | Result |
|---|---|
| web | `build/web/` |
| macOS | `build/macos/Moo.zip` |
| Windows | `build/windows/Moo-windows.zip` (`Moo.exe` and `NOTICES.txt`), the file to hand out |

The macOS build is signed ad hoc, not notarised: see [docs/booth-guide.md](docs/booth-guide.md) for opening it. The Windows build is not signed. A script has played it on a Windows machine (keyboard, a virtual gamepad, a virtual second monitor: [docs/qa-2026-12-23.md](docs/qa-2026-12-23.md), last on 24 Dec at `f283a1a`, version 1.0); no person has yet.

How the game plays for someone who does not know the rule, what it fails to tell them and every path through the screens: [docs/qa-2026-12-24-play.md](docs/qa-2026-12-24-play.md). The widest re-check so far, with what it found and what was fixed: [docs/qa-2026-12-24-recheck.md](docs/qa-2026-12-24-recheck.md).

`tools/publish_web.sh` is the author's own deploy to https://moo.ontwrpn.com (it runs the tests and publishes only a build of the committed code); it needs a private site repository and settings that are not in this repository.

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio in `assets/`, except the fonts: [CC BY 4.0](assets/LICENSE.txt), by Elena Uvarova; the source of every file is in [assets/ASSETS.md](assets/ASSETS.md). Godot's licence and the font licences: [NOTICES.txt](NOTICES.txt), which ships beside every build (`tools/make_notices.gd`).
