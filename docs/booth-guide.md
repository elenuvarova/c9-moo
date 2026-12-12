# Moo booth guide

One page for whoever runs the booth.

## Before the doors open

- **macOS, first start:** the build is signed ad hoc, not notarised, so a copy that came by download or AirDrop is blocked ("cannot verify the developer"). Right-click `Moo.app` → Open → Open, or System Settings → Privacy & Security → Open Anyway. Once is enough.
- **Windows:** the build has not yet been played on a Windows machine; try it the day before.
- Turn off sleep, the screen saver and automatic updates, and switch on Do Not Disturb (macOS Focus, Windows Focus assist), so nothing covers the game during the day.
- Keys that leave the game: Cmd+Q (macOS) or Alt+F4 (Windows) quit it. A short Esc does nothing; Esc held 2 s opens the operator menu.

## Start

1. Plug in the keyboard or gamepad, then start Moo (macOS: `Moo.app`; Windows: `Moo.exe`). It opens full screen on the attract screen. To get a window instead, turn off Fullscreen in the operator menu.
2. Players press the big button (Space, Enter, Z, or gamepad A/B) to start. Left and right arrows or the stick fly the saucer; hold the button to beam a cow up, let go when a window lights.
3. A night lasts up to 1:30 (the operator can change it), from 00:00 to the rooster at 05:00. After it: the mission report, three letters for the top ten, today's leaderboard, then back to attract. Nothing needs resetting between players.

If nobody touches the game for 20 seconds, the night ends and the booth returns to attract by itself. On the name screen, 15 quiet seconds save the letters shown (a countdown shows for the last 5).

On the title, left and right pick who flies the saucer: four alien pilots, the same game. The pick stays for the next player, and the leaderboard shows each player's pilot beside the name.

The attract screen repeats: the title for 7 seconds, a bot playing for 8 (with a caption of what it is doing, such as "SHH. YOU ARE THE MOON"), and today's leaderboard for 5 (only with one monitor and once someone has scored today).

**Second monitor.** Connect one and the leaderboard opens on it full screen by itself: today's top ten, the all-time best and the score of the night in progress. It sits on the monitor after the game's (Display in the operator menu picks the game's). Unplug it and the board moves back into the attract cycle; plug it back in and the window returns within a second or two.

## Operator menu

Hold **Esc** for **2 seconds**. The game pauses. Arrows choose and change, the button selects, Esc closes. Changes are saved at once to `booth.cfg` and survive restarts.

| Setting | What it does |
|---|---|
| Volume | 0–100 % in steps of 10. 0 mutes everything. |
| Music | Music plays only during a night; turn it off if the hall is loud. |
| Screen shake | Turn off for players who find it uncomfortable. |
| Beam button | "Hold and let go" (default), or "press to hold, press to let go" for players who cannot hold a button. |
| Run length | 1:00, 1:30 (default), 2:00 or 2:30. Shorter nights move a long queue faster. Takes effect from the next night; the clock still runs 00:00 to 05:00. |
| Display | Which monitor the game uses, when more than one is connected. |
| Fullscreen | On by default. Off gives a window, e.g. to reach the desktop. |
| Reset scores | Clears the whole leaderboard. Press twice to confirm. |

Under the menu, small print says which build runs (`build <commit> <date>`); quote it when reporting a problem.

## Where files live

| File | macOS | Windows |
|---|---|---|
| Scores | `~/Library/Application Support/Godot/app_userdata/Moo/scores.json` | `%APPDATA%\Godot\app_userdata\Moo\scores.json` |
| Booth settings | same folder, `booth.cfg` | same folder, `booth.cfg` |
| Night log (CSV) | same folder, `sessions.csv` | same folder, `sessions.csv` |

Deleting `booth.cfg` restores the default settings. A damaged `scores.json` gives an empty leaderboard and the game keeps running; the damaged file is first moved aside as `scores.json.damaged-<number>` in the same folder, so its scores can be recovered.

## If something goes wrong

- **No sound:** check Volume and Music in the operator menu, then the computer's volume. In a browser, sound starts only after the first key press or tap.
- **Wrong monitor:** operator menu → Display.
- **Game frozen or closed:** start it again. Scores are saved after every name entry.
- **Stuck on the name screen:** it saves by itself after 15 quiet seconds; a stick that stays pushed does not count as a player, so check it is not jammed.
