# Moo

A small UFO over a farm at night. Beam up the cows before the farmer looks out of the window. When the window lights up, let go: the UFO pretends to be the moon.

![A calf rising in the UFO's beam while the farmhouse window glows](docs/screenshot.png)

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game). Full design: [docs/design.md](docs/design.md). Plan and progress: [docs/plan.md](docs/plan.md).

**Play in a browser:** https://moo.ontwrpn.com (keyboard, or touch on a phone or tablet).

**Status:** the full game with art and sound. The sprites, the shapes drawn in code, 14 sound effects and the night theme are in (sources in [assets/ASSETS.md](assets/ASSETS.md)); the sounds still wait for Elena's ear, and her own recorded moo will replace the generated one. What remains is polish after the playtest and the submission video. The booth loop: attract with a bot (left and right pick one of four alien pilots) → night → mission report with a stamp → three-letter name → today's leaderboard (on a second monitor if there is one), an operator menu (hold Esc 2 s). Running a booth: [docs/booth-guide.md](docs/booth-guide.md).

## Controls

Left and right arrows (or A/D, or a gamepad) to fly. One button (Space, Enter or Z): hold to beam, let go to hide.

On a phone or tablet: left thumb flies, right thumb beams (sideways gives a bigger farm). On an iPhone, Share → Add to Home Screen should open it full screen (set up and checked in Safari's engine on a computer; not yet tried on a real iPhone).

Keys are bound by position: on an AZERTY keyboard the keys in the places of A, D and Z do what A, D and Z do here. Arrows, Space and Enter are the same everywhere.

## Accessibility

- One button and a direction; an operator option turns holding into press-once, press-again.
- Every warning is a shape and a sound as well as a colour: the lamp, the shadow in the window, a blinking `!`, shutters thrown open, a `WOOF` bubble. Checked with simulated red-green colour blindness (`docs/probes/colour-check-*.png`).
- Never more than three flashes a second: after the beam goes off it cannot light again for 0.35 s, and a test holds it to that. Recorded play measured 0.5 to 1.5 flashes a second with `tools/check_flashes.py`.
- From the first shadow to the look there is always at least 0.6 s; a test checks it on hundreds of random nights.

## How it was made

Elena Uvarova came up with the game, set its rules and settled the open questions. Claude (Anthropic), running inside JetBrains Rider through JetBrains Air and in a terminal session, wrote the code, tests and tools, generated sprite and sound candidates in PixelLab and picked most of them itself. Every step is logged in [AI_SHOWCASE.md](AI_SHOWCASE.md): what was kept, what was thrown away, and who decided.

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

## Soak

```
tools/soak.sh 1000       # 1000 bot nights headless; prints RESULT clean or leak
```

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

Needs the Godot 4.7.2 export templates. The operator menu shows which commit a build was made from. The macOS build is signed ad hoc, not notarised: see [docs/booth-guide.md](docs/booth-guide.md) for opening it. The Windows build exports without errors but has not yet been played on a Windows machine.

`tools/publish_web.sh` is the author's own deploy to https://moo.ontwrpn.com; it needs a private site repository and settings that are not in this repository.

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio: see [assets/ASSETS.md](assets/ASSETS.md). Godot's licence and the font licences: [NOTICES.txt](NOTICES.txt), which ships beside every build (`tools/make_notices.gd`).
