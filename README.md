# Moo

A small UFO over a farm at night. Beam up the cows before the farmer looks out of the window. When the window lights up, let go: the UFO pretends to be the moon.

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game). Full design: [docs/design.md](docs/design.md). Plan and progress: [docs/plan.md](docs/plan.md).

**Status:** playable prototype with the first kawaii pixel sprites (farm, house, cows, farmer, UFO and its moon disguise) and flat shapes for the rest. The full booth loop works: attract with a bot → night → mission report → three-letter name → today's leaderboard (on a second monitor if there is one), an operator menu (hold Esc 2 s) and a web build with a touch pad. Full art and sound come next. Running a booth: [docs/booth-guide.md](docs/booth-guide.md).

## Controls

Left and right arrows (or A/D, or a gamepad) to fly. One button (Space, Enter or Z): hold to beam, let go to hide.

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

## Build

```
tools/export.sh          # web, macOS and Windows into build/
tools/export.sh web      # one target
tools/publish_web.sh     # export the web build and put it live at https://moo.ontwrpn.com
```

Needs the Godot 4.7.2 export templates.

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio: see [assets/ASSETS.md](assets/ASSETS.md).
