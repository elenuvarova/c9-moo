# Art direction picks (T0.5)

Chosen by Elena on 9 Dec 2026. Style: cute cartoon pixel art, selective outline, basic shading, purple-blue night (scene `E-kawaii.png`).

| Role | File | Note |
|---|---|---|
| Cow (reference for all cows) | `cow6-grazing.png` | Calf and prize cow are derived from it; the grass under its feet goes |
| Farmer (reference) | `farmer4-flashlight.png` | Red beard, green nightcap, flashlight. Simplify the darkest detail so it reads at game size |

Other probes in this folder were not picked. Next sprites are made from these references (img2img), not from scratch.

## Stage 3: the beam — D picked

`beam-looks.png`: one row per look, three moments of one lift (0.9 s, 1.15 s, 1.4 s). Drawn in code (`scripts/game/beam_look.gd`), no new sprites; reshoot with `godot --path . -- --art-probe --grab=<dir>`. Elena asked the agent to pick on 10 Dec 2026: **D**, the only look with crisp pixel edges and a dithered body, like the sprites; the specks drifting up show which way the beam pulls; a cow reads best against it; nothing flashes.

| Row | Look |
|---|---|
| A | Soft gradient with one shimmer line (the grey-box beam) |
| B | Three flat bands (pale edge, body, bright core) with thin lines climbing |
| C | Faint cone with bright rings rising into the saucer |
| D | Bright edges, a dithered body and specks drifting up |

## Stage 3: the tumble after a catch — D picked

`tumble-looks.png`: one row per look, at 10 %, 30 %, 50 % and 75 % of the 1 s stun (`--art-probe --probe=motion`). A spin (the grey box), B knocked down, C wobble, D dizzy stars. Picked by the agent at Elena's request: **D**. A and B swing the saucer round its base and out of its spot, which reads as a mess next to a rising cow; C does not say "caught"; D wobbles in place with three gold stars circling the dome, which says "dazed" at a glance and suits the kawaii style.

## Stage 3: the swap to and from the moon face — B picked

`moon-swap-looks.png`: one row per look, at 0, 0.05, 0.1 and 0.15 s of the 0.18 s swap. A instant (the grey box), B squash, C puff, D shrink and grow. Picked: **B**. A cartoon "change of costume", and the saucer never leaves the screen; C's soft round blobs do not match the pixel art; D blanks the saucer for a moment, which reads as a flicker.

## Stage 3: the farmer's window, the slipper (drawn in code)

`house-window.png`, left to right, top to bottom (`--art-probe --probe=house`): lamp light through shut shutters; shadow with the shutters thrown open; the shadow come up to the glass; the look; "Hm." and the shutters banging shut; asleep behind shut shutters; the slipper in flight; the slipper falling; grandma's shadow in the attic. One version each, made by the agent at Elena's request; shot twice, fixing a dim lamp behind the slats, a shadow that read as a blob, grey shutters on a red house and a slipper too small to see.

The shutters tie picture to sound: the `shutters` sound already played when the shadow appeared, so the shutters now swing open at that moment and bang shut after "Hm.". At the start of a night they are open. **For the playtest:** the lamp now shows as bright stripes through the slats rather than a plain yellow window; check that people still notice it.

## Stage 3: the yard (drawn in code)

`yard.png`, top to bottom (`--art-probe --probe=yard`): the dog asleep, waking with one and three bark pips, barking, trotting in; posts for the washing line in each. The bark meter is three pips over the kennel (a count, not only a colour) and the dog trembles harder as it fills. The dog barks on screen for a second after a bark; before, it played the bark animation all the time, even asleep or walking.

**Needed a sprite:** a sleeping dog (in the game since 10 Dec, below). The only dog sprite sits with its eyes and mouth open, so the "z"s alone do not make it look asleep.

## Stage 3: new sprites (generated 10 Dec 2026) — picked by the agent at Elena's request, in the game

PixelLab, from the sprites already in the game (`farmer.png`, `dog.png`, `cow.png`), so they keep the picked style.

| Need | Candidates | Agent's suggestion |
|---|---|---|
| Angry farmer (after a catch; was a red tint) | `farmer-angry-slipper.png` (shouting, slipper raised), `farmer-angry-steam.png` (grumpy, fist, steam); side by side with the old one in `farmer-dog-candidates.png` | The slipper one: it sets up the slipper that flies a moment later |
| Sleeping dog (the only dog sprite sits with eyes open) | `dog-sleep-curled.png`, `dog-sleep-bubble.png` (same sheet) | The bubble one: same build as the standing dog, so the switch to barking does not jump |
| Grandma in the attic (was a circle) | `grandma-16.png`, 16 candidates numbered left to right, top to bottom | 4, 7 or 9 (candle, glasses, suspicious). Every candidate has a window frame drawn in; the attic window is 7×9 game px, so the frame has to be edited out of the pick |

Picked: the farmer raising a slipper (`farmer_angry.png`), the dog asleep with a bubble (`dog_sleep.png`), and grandma 9 with the frame edited out (`grandma-9-frameless.png` → `grandma.png`; at about 15 game px her face is lost, but the raised candle still reads as "looking"). The rough edge where the angry farmer still held his slipper while the thrown one flew is fixed (below).

## Stage 3: words and lives (drawn in code)

`words.png` (`--art-probe --probe=words`): every pop-up at once. Score words (`+2`, `NERVES x2`, `DOUBLE MOO`) are outlined so they read over the sky, the beam and the moon, and kept on screen and under the top strip; `WOOF` and `Hm.` are speech bubbles with a tail to the speaker; `CAUGHT` is a stamp that thumps down, with what was in the beam under it. Lives are little saucer sprites; a lost one is an empty outline (a shape, not only a colour). After looking: `+2` sat on the saucer's dome, so it moved up and `NERVES x2` moved beside the saucer; the stamp lost its tilt, which turned the H of CAUGHT into an A.

## Stage 3: report labels and the icon

The report names the three cows under their pictures (`calf`, `cow`, `prize`), since at report size they look alike; the haul row moved up 8 px to make room. The game icon replaces Godot's: the saucer beaming up a cow on the night sky, built from the game's own sprites by `tools/make_icon.gd` (rerun it if those sprites change).

## Stage 3: sound (generated 10 Dec 2026) — in the game, not yet heard by anyone

The agent cannot listen. The sounds were generated in PixelLab from text prompts and checked by measurement only: loudness, peaks, silence at the edges, and a spectrogram each (two bursts for the bark, three crow syllables for the rooster, a whoosh then a smack for the slipper). The first `hour` came out almost silent and was made again. Every effect is trimmed, mono and levelled by its role: the moo and the rooster loudest, menu ticks quietest.

**Easiest way to hear them in place:** two short videos of real nights with the effects and the music, in `~/Movies/Moo video/previews/`: `night-with-sound.mp4` (26 s, seven cows, two under a lit window, "Hm.", the bell of the first hour) and `catch-with-sound.mp4` (5 s: lamp, shutters, the catch and the slipper). In the videos the hum stays at one pitch; in the game it climbs as the cow rises.

**Elena, please listen before the playtest:** `open assets/audio/sfx`, then select a file in Finder and press Space. In the game they also play on https://moo.ontwrpn.com.

| File | When it plays | Listen for |
|---|---|---|
| `moo.wav` | a cow beamed aboard | funny, not a real-cow recording that sounds sad; your own phone moo (by 28 Dec) replaces it |
| `pop.wav` | a chicken or junk aboard | short, does not annoy after the twentieth time |
| `combo.wav` | combo | happy, short |
| `nerves.wav` (24 Dec, made by code, not PixelLab) | a cow aboard under a lit window, with the moo | four quick notes, cheeky; does not sound like the combo |
| `bark.wav` | the dog barks | two woofs, not scary |
| `hour.wav` | each new hour | a small bell, not a doorbell |
| `slipper.wav` | after a catch | whoosh, then smack |
| `lamp.wav` | a window lights up | a click you notice; it is the warning, so it must not hide under the music |
| `shutters.wav` | the shutters of both windows, opening at a shadow and banging shut after "Hm." | wooden bang |
| `confirm.wav`, `blip.wav`, `reset.wav` | menus, name entry, scores reset | quiet, not shrill |
| `rooster.wav` | dawn, night over | one full crow |
| `hm.wav` | a look ends without a catch (grandma's plays higher) | a suspicious murmur, not a word |
| `hum.wav` | while the beam is on; it climbs as the cow rises | soft enough to hold for a long time; no tick where it loops |
| `music/night.wav` | during the night only | sneaky, calm, the effects sit on top; the loop jump (after 1:26 back to 0:26) should not be heard |

Any one that is wrong: say which, and what it should sound like instead; a new take costs one or two generations.

## Stage 3: screens (drawn in code)

`screens.png` (`--art-probe --probe=screens`): the title, the report after a dawn and after a bust, the name entry, the board. The title's MOO is now block letters with cow spots instead of the font. The report's outcome is a stamp that thumps down half a second after the report appears, where the heading was: gold `SHIFT OVER` / "the rooster crowed" after a dawn, red `BUSTED` / "caught 3 times" when the lives ran out; a night that stopped because nobody played keeps the plain `MISSION REPORT` heading. The arena's `CAUGHT` uses the same stamp. After looking: spots on the edge of a letter read as holes in it, so every spot keeps a pixel of white around it; the first stamp beside the score covered it and ran off the panel.

Not done, on purpose: the report as a sheet of paper (dark text on cream reads worse from a queue than the panel does). The name entry and the board are unchanged; they read well as they are.

## Stage 4 checks, done early (10 Dec): flashes and colour

**Flashes.** `tools/check_flashes.py` on 31 s of takes (a whole stretch of night with seven cows, and a catch with the lamp, the shutters, the slipper and the tumble): at most 1 flash a second in any 1/144 of the screen (three later takes, one with the slipper, measured 0.5 to 1.5), against the limit of 3 (WCAG 2.3.1, counted on cells far smaller than the rule's area, so stricter than it).

**Colour.** Simulated red-green colour blindness (protanopia, deuteranopia) on the house through a look, `colour-check-house.png` (normal, deuteranopia, protanopia per row). The lit window and the shadow read by brightness and shape for everyone. The red `!` over the window did not: on the house, which also goes dark, it nearly vanished. It now has a light rim in its red phase and a dark rim in its yellow phase, `colour-check-sign.png`. It was never the only warning (the lamp and the shadow come with it), but now it is a clear shape too.

## The farmer's throw (10 Dec)

`farmer-fist-candidates.png`: the angry farmer as he was, then two edits without the slipper, an empty fist and an open hand. Picked the fist: the open hand reads as a wave. In the game he now holds the slipper up for 0.15 s after a catch, throws it, and shakes an empty fist while it flies and after (`farmer-throw.png`, from a recorded take).
