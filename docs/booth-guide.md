# Moo booth guide

One page for whoever runs the booth.

## Before the doors open

- **macOS, first start:** the build is signed ad hoc, not notarised, so a copy that came by download or AirDrop is blocked ("cannot verify the developer"). Try to open it once, then System Settings → Privacy & Security → Open Anyway. Once is enough. (Right-click → Open still works on macOS 14 and older; since macOS 15 it does not.)
- **Windows:** the file to hand out is `Moo-windows.zip` (`Moo.exe` and `NOTICES.txt`); unzip it first. The build is not signed, so Windows may stop it the first time ("Windows protected your PC"): choose More info, then Run anyway. If Smart App Control is on, there is no such button; play in the browser there. A script has played it on a Windows machine with real key presses, a virtual gamepad and a virtual second monitor ([qa-2026-12-23.md](qa-2026-12-23.md)); no person has yet. Try it on the booth PC, with its keyboard or gamepad, the day before.
- Turn off sleep, the screen saver and automatic updates, and switch on Do Not Disturb (macOS Focus, Windows Focus assist), so nothing covers the game during the day.
- Keys that leave the game: Cmd+Q (macOS) or Alt+F4 (Windows). Pressed once they only ask: `QUIT?`. Wait a second and press them again within 5 seconds: the game closes. A second press that comes sooner looks like a held key and does not count, and after 5 seconds the question goes away. So a visitor's stray keys do not close the booth. A short Esc does nothing; Esc held 2 s opens the operator menu.

## Day checklist

**Morning**

1. Plug in the keyboard, the gamepads or button box, and the second monitor if you have one. Keep a keyboard within reach: only its Esc key opens the operator menu.
2. Start Moo. Open the operator menu and check Volume, Music, Run length and Display. The small print under the menu names the build.
3. Play one night. Then use Reset scores if the test names should not be on the board.

**During the day**

- Nothing needs resetting between players.
- A look now and then is enough: the title should be cycling, and the second monitor should show the leaderboard.

**Evening**

1. Quit the game (Cmd+Q or Alt+F4, twice, a second apart: the first press asks).
2. Copy `scores.json` and `sessions.csv` if you want to keep them (see [Where files live](#where-files-live)). Today's board starts empty again the next day by itself.

## Start

1. Plug in the keyboard or gamepads, then start Moo (macOS: `Moo.app`; Windows: `Moo.exe`). It opens full screen on the attract screen. To get a window instead, turn off Fullscreen in the operator menu.
2. Players press the big button to start: Space, Enter or Z, or on a gamepad A, B, X, Y, either shoulder button or Start. Left and right arrows (or A/D, a stick or the d-pad) fly the saucer; hold the button to beam a cow up, let go when a window lights. Every connected gamepad plays, so a button box works however it is wired.
3. A night lasts up to 1:30 (the operator can change it), from 00:00 to the rooster at 05:00; the third catch ends it sooner. After it: the mission report, three letters for the top ten, today's leaderboard, then back to attract. Nothing needs resetting between players.

If nobody touches the game for 20 seconds, the night ends and the booth returns to attract by itself; a night that had points shows its report first. On the name screen, the letters shown are saved after 15 seconds without a change, and after 60 seconds whatever happens (a countdown shows for the last 5). One press on the report of an abandoned night opens this screen too: if nobody touches a letter, it says "closing in" instead of "auto-save in" and nothing is saved. A stick still held from the night moves nothing there until it is let go.

**Something resting on the controls.** A beam key or button that stays down for 8 seconds on a screen that waits for a press (every screen but a night, and also under the operator menu) stops counting until it is let go, so other players can still start. A gamepad's stick or d-pad that pushes one way for 8 seconds there is ignored until it lets go; each is judged by itself, so a pad with a worn stick can still be played with its d-pad, and with firm pushes of the stick. During a night holding is the game, so nothing is judged stuck then. A resting arrow key is not detected: if the saucer drifts by itself, check the keyboard.

On the title, left and right pick who flies the saucer: four alien pilots, the same game. The pick stays for the next player, and the leaderboard shows each player's pilot beside the name.

The attract screen repeats: the title for 7 seconds, a bot playing for 8 (with a caption of what it is doing, such as "SHH. YOU ARE THE MOON"), and today's leaderboard for 5 (only with one monitor and once someone has scored today).

**Second monitor.** Connect one and the leaderboard opens on it full screen by itself: today's top ten, the all-time best and the score of the night in progress. It sits on the monitor after the game's (Display in the operator menu picks the game's). Unplug it and the board moves back into the attract cycle; plug it back in and the window returns within a second or two. When a monitor is added or removed, the game also goes back to the monitor chosen under Display. If a monitor changes resolution or position (a TV waking up), the board window reopens to fit it. If the window cannot be kept on its monitor after three tries, the board stays in the attract cycle until a monitor is plugged in or out.

## Operator menu

Hold **Esc** for **2 seconds**. The game pauses. Up and down choose, left and right change, the button selects, Esc closes. Changes are saved at once to `booth.cfg` and survive restarts. An arrow or button already held as the menu opens does nothing.

A forgotten menu closes by itself: after 60 seconds without any change of input, or after 180 seconds without a press of the button.

| Setting | What it does |
|---|---|
| Volume | 0–100 % in steps of 10. 0 mutes everything. |
| Music | Music plays only during a night, and waits while this menu is open; turn it off if the hall is loud. |
| Screen shake | Turn off for players who find it uncomfortable. |
| Beam button | "Hold and let go" (default), or "press to hold, press to let go" for players who cannot hold a button. The words on the screens change with it. |
| Run length | 1:00, 1:30 (default), 2:00 or 2:30. Shorter nights move a long queue faster. Takes effect from the next night; the clock still runs 00:00 to 05:00. |
| Display | Which monitor the game uses, when more than one is connected. |
| Fullscreen | On by default. Off gives a window, e.g. to reach the desktop. |
| Reset scores | Clears the whole leaderboard for good. Press twice to confirm. |
| Close | Closes the menu, like Esc. |

Under the menu, small print says which build runs (`build <commit> <date>`; `-dirty` after the commit means it was built from uncommitted changes); quote it when reporting a problem.

## Where files live

| File | macOS | Windows |
|---|---|---|
| Scores | `~/Library/Application Support/Godot/app_userdata/Moo/scores.json` | `%APPDATA%\Godot\app_userdata\Moo\scores.json` |
| Booth settings | same folder, `booth.cfg` | same folder, `booth.cfg` |
| Night log (CSV) | same folder, `sessions.csv` | same folder, `sessions.csv` |

Deleting `booth.cfg` (and `booth.cfg.tmp`, if there is one) restores the default settings.

**To empty the leaderboard, use Reset scores in the operator menu.** Deleting `scores.json` does not do it: the game keeps the save before the last as `scores.json.bak` and reads that instead.

The game looks after the scores itself:

- `scores.json.tmp` (or `scores.json.new`) appears only when a save could not finish. A whole one is read at the next start.
- A damaged `scores.json` is moved aside as `scores.json.damaged-<number>`, so its scores can be recovered, and the game carries on with `scores.json.bak` (an empty board if there is none).
- A file that another program holds as the game starts is moved aside the same way. If the system will not let it be moved, it is left alone and its scores are taken in once it can be read.
- A save counts only if it reads back whole, so a full disk does not empty the saved scores. Names entered while the disk is full may be lost when the game closes.
- Scores saved while the computer's clock ran ahead are not shown on today's board.

## If something goes wrong

- **No sound:** check Volume and Music in the operator menu, then the computer's volume. In a browser, sound starts only after the first key press or tap, and a hidden tab is silent.
- **The keyboard does nothing:** another window may have the keyboard. Bring Moo to the front (Cmd+Tab or Alt+Tab).
- **A button or stick is ignored:** it was held for 8 seconds on a waiting screen. Free it; it counts again as soon as it is let go. Check that nothing rests on the keyboard or a gamepad.
- **The mouse:** the left button is the beam button, on every screen. Nothing on the screen can be clicked by itself, and the saucer still flies with the arrows.
- **A letter key does something else on a French or German keyboard:** keys are read by their place, not their letter. The arrows and Space are the same on every keyboard; point players to those.
- **Wrong monitor:** operator menu → Display.
- **The game sits in a window after a monitor was unplugged or plugged in:** operator menu → Fullscreen off, then on again. This has not been seen, but on a Mac it has not been tried with a real second monitor either.
- **Game frozen or closed:** start it again. Scores are saved after every name entry.
- **Stuck on the name screen:** it saves by itself after 15 seconds without a change, 60 seconds at most (or closes without saving, if it says "closing in").
- **In a browser, the loading screen does not answer to a gamepad:** press Space, click or tap. A browser may keep the sound off until then; from the title on, the gamepad plays.
- **The web version does not load:** the loading screen says "the beam flickered out" with the reason; reload the page. After 20 seconds with nothing arriving it says the connection is slow.

## Start-up flags

A built game accepts `--board-window` (opens the leaderboard window even with one monitor), `--no-music` and `--qa`, each after `--`. `--qa` is for automated checks: it writes what the game is doing to `qa.jsonl` in the folder above, ten lines a second, starting over at 4 MB (in a browser it reports to `window.__moo` instead). Do not leave it on at a booth.
