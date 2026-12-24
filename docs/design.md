# Moo: game design

A UFO hangs over a farm at night. Hold the button and the beam pulls a cow up. Let go before the farmer looks out of the window: the UFO goes dark and pretends to be the moon, and the cow hangs in mid-air, still chewing. One screen, arrows plus one button, about a minute and a half per run.

All numbers below are the defaults in `scripts/core/tuning.gd`. `data/tuning.tres`, which the game loads, can override any of them without touching code; today it overrides none.

## Screen

Side view. On the left is the farmhouse with a window and an attic window. To the right is the pasture: a washing line, a dog kennel, a scarecrow, cows. Above them are the UFO and the real moon.

```
 ▲▲▲        02:40                     MOOS 12
 ──────────────────────────────────────────────
                     ___             ( moon )
                   _(o o)_
                     \  /
   /\                 \/
  /▒▒\  attic        (••) ← cow rising, chewing
 ┌────┐
 │ ▓▓ │← window lit
 │    │ long johns   kennel          scarecrow
 ┴────┴~~╤═╤═╤~~~~~~~⌂~~~~(••)~~~~~~~~~┼~~~~(••)
```

A 12 px strip at the top, as in Quack: lives on the left (small saucers), the night clock in the middle, the score on the right. The play field is 320×168; the ground is at y = 160.

## Controls

- **Left and right** fly the UFO (90 px/s, fixed height).
- **Hold the button:** the beam is on. Everything under it rises. While the beam is on, the UFO stays put. The beam's pull is shared: with two things in the beam, each rises at half speed.
- **Let go:** the beam goes off. If a window is lit, the UFO also puts on its moon face. Whatever was rising sinks slowly (half the way in one second), legs kicking. While anyone is looking out, it freezes in mid-air instead. Turn the beam on again and the lift carries on from that height.
- So **the later you let go, the less you lose.** Drop a cow at the first lamp and it sinks almost to the ground before the look. Hold on through the shadow and it hangs at the same height for the whole look.
- **Reaching the saucer:** a pop, points, a line in the report.
- **Leaving the game** (desktop builds, 24 Dec): Cmd+Q or Alt+F4 once only asks, `QUIT?` and "do it again to close the game" over whatever is on screen. The same keys again within 5 s, as a new press, close it; after 5 s the question goes away. A visitor's stray keys do not close a booth.

## The farmer

He checks the yard on a schedule, with a warning in three stages:

| Stage | What you see | How long | Meaning |
|---|---|---|---|
| 1. Lamp | The window lights up yellow | 0.5–0.9 s | "He might look." From 01:00 some lamps are fakes: the light goes out, he went to the fridge |
| 2. Shadow | The shutters swing open, a nightcap silhouette grows towards the glass, a blinking "!" over the window | 0.8 s, down to 0.6 s late in the night, never less | "He is about to look." This sign never lies |
| 3. Look | The farmer in pyjamas and a nightcap leans out | 1.2–1.8 s | The beam must be off |

- **Beam off during the look:** the farmer squints at two moons, says "Hm." and bangs the shutters shut. The cow hangs in the air chewing; he does not notice it. The UFO can still move, at half speed (45 px/s).
- **Beam on during the look:** a stamp thumps down, "CAUGHT - COW AT 89%" (it names the highest thing in the beam: CALF, PRIZE COW, CHICKEN, LONG JOHNS…, or EMPTY BEAM), and he throws a slipper. One life lost, the UFO tumbles for a second, then 1.5 s of safety. The cargo starts to sink. The third catch shows none of this: the report comes at once.
- **Margin for the player:** the first 0.1 s of a look never catches (booth TVs lag).

## Greed

- **Lit window, double points.** A cow that arrives while any window is at lamp or shadow (stage 1 or 2) and nobody is looking yet scores double: "NERVES x2". This is the main choice in the game: drop the cow at 80 % or push on.
- **Two at once.** One hold is the time from the beam turning on to it turning off. If two or more cows reach the saucer in one hold, letting go adds a bonus equal to their number: "DOUBLE MOO" for two, "3x MOO" and so on for more. Junk does not count, doubling does not apply to the bonus, a hold ended by a catch gives no bonus, and a hold still on when the rooster crows is paid.

## What the beam pulls

| What | Points | Lift, s | Where and when |
|---|---|---|---|
| Calf | 1 | 1.2 | Wanders the pasture. The first one of a night stands right under the UFO until the beam first lights, so the first hold succeeds |
| Cow | 2 | 2.0 | Wanders the pasture |
| Prize cow with a ribbon | 5 | 3.2 | From 01:00, grazes right by the house |
| Chicken | 0 | 0.4 | From 01:00, runs about and heads for the beam on its own |
| Scarecrow | 0 | 1.5 | Stands on the right |
| Long johns | 0 | 0.6 | Two pairs on the line by the house |
| Dog | 0 | 1.5 | From 03:00, sleeps by the kennel |

Junk scores nothing and steals the beam's pull: while a chicken is in the beam, the cow next to it rises at half speed. Chickens run towards the light. Junk does go into the report. There are always about four cows on the field: new ones walk in from the right. The prize cow comes out from behind the house.

## The night, hour by hour

A run is one night, 00:00 to 05:00. By default it lasts 90 s, so one hour of night is 18 s. New things arrive one at a time; this replaces a tutorial. Unlike Quack, difficulty grows with time, not with score, so every player sees everything in one run.

| Hour | What is added | Gap between checks, s |
|---|---|---|
| 00:00 | Only the farmer, calves and cows. The first check comes no earlier than 6 s in | 5–7 |
| 01:00 | Fake lamps (one in four goes out; three in ten from 03:00), the prize cow, chickens | 4.5–6.5 |
| 02:00 | Grandma in the attic window: sometimes her shadow starts 0.8–1.4 s after the farmer's look, then she looks out for 0.8–1.2 s. Her shadow has the same 0.6 s minimum | 4–6 |
| 03:00 | The dog comes home and lies down by the kennel. The beam within 28 px of the kennel for over 0.6 s and the dog barks: the farmer jumps straight to stage 2. Only a dog lying on the ground barks, at most once every 4 s. He can be stolen in two goes: lift, sit out the look, finish | 3.5–5 |
| 04:00 | The farmer cannot sleep: checks come faster | 3–4.5 |

**End of a run:** the rooster crows at 05:00 (stamp "SHIFT OVER", "the rooster crowed") or the three lives are gone ("BUSTED", "caught 3 times"). 20 s with no change of direction and the button not held also ends the run, without a report or a name entry. A held button counts as a player, so someone still holding after a catch, or still holding the press that started the night, keeps the night and sees "LET GO" (for the start press, only once it has stayed down 0.5 s). Nothing held during a night is judged stuck; on the waiting screens a button or gamepad stick resting for 8 s is ignored until let go (see [booth-guide.md](booth-guide.md)). The 90 s cap can be changed in the operator menu (60–150 s); the night clock stretches with it.

## Mission report

After the run: the mission report, a sheet headed by the stamp of how the night ended, with the haul as pictures and counts, the score and one remark from base. The first matching rule wins:

| # | When | Remark |
|---|---|---|
| 1 | Nothing taken | You had one job. |
| 2 | The dog is aboard | The dog has taken command of the ship. |
| 3 | No cows, only junk | None of this moos. |
| 4 | Score of half a point a second of night or more (30 at 60 s, 45 at 90 s, 75 at 150 s; `top_remark_rate`) | Earth is out of cows. Well done. |
| 5 | The prize cow is aboard | The one with the ribbon outranks you now. |
| 6 | Long johns aboard | The crew thanks you for the trousers. |
| 7 | The scarecrow is aboard | It does not moo. We checked. |
| 8 | A chicken for every five seconds of night or more (12 at 60 s, 18 at 90 s, 30 at 150 s; `chicken_remark_rate`). Chickens run into the beam by themselves, ten to twelve a minute, so this is a night that took more than its share | Wrong animal. Please re-read the briefing. |
| 9 | Caught twice or more | The slipper has been filed as evidence. |
| 10 | Anything else | Acceptable. The cows seem unbothered. |

Then, as in Quack: three-letter name (top 10 only; a rude one is saved as MOO) → today's top 10 → attract screen. The name screen saves by itself after 15 s without a change, 60 s at most; a direction still held from the night does nothing there until let go.

Pilots (12 Dec 2026, Elena's call): left and right on the title pick one of four aliens in the dome (green, a one-eyed purple, a grey, a pink jelly). Only the picture changes; the board shows the pilot's head beside the name. A push picks one pilot, and only after the stick was centred, so a stick held from the night picks nothing. A push begins at about two thirds of a stick's travel and ends only well below that, so a worn stick trembling at that point is one push (24 Dec).

## Humour

Deadpan faces everywhere. The cow chews on its way into the sky and keeps chewing while it hangs in the dark in front of the farmer. A UFO with a moon face next to the real moon. The farmer in a nightcap says "Hm." and goes back to bed. A slipper as a weapon. A dog that barks when the beam comes too close to its nap. Base's remarks. A real "moo" recorded on a phone (planned; the game has a generated one for now).

## Fairness and accessibility

- From the start of the shadow to the look: never less than 0.6 s, plus 0.1 s of grace. A test checks this on hundreds of random nights.
- Letting go is safe on the same frame, even if an animation is still playing.
- Every sound that matters for play has a visual twin: the lamp, the "!", the shutters, the word "WOOF". The chime of a new hour has only the clock.
- No more than three flashes per second: after the beam goes off it cannot come back on for 0.35 s.
- Hints never rely on colour alone: silhouette, sign, movement.
- Operator option: toggle-hold ("press to hold, press again to let go") for players who cannot hold a button.

## How Moo differs from Quack

| | Quack | Moo |
|---|---|---|
| View | top-down | side |
| What the player does | walks, dodges, eats on touch | holds and lets go in time |
| Threat | drifts across the field, you walk away | watches from a window, you hide |
| Difficulty grows with | score (build levels) | time (hours of the night) |
| End screen | logbook page with bugs | mission report with a remark |

The two games share only the booth code (screens, leaderboard, operator menu, second-monitor window, soak test, web shell). See [ported-from-quack.md](ported-from-quack.md).

## Inspiration and prior art

UFOs stealing cattle is an old joke ([TV Tropes: Aliens Steal Cattle](https://tvtropes.org/pmwiki/pmwiki.php/Main/AliensStealCattle)) and has several games: [That UFO Game](https://kvpm.itch.io/that-ufo-game) (stand still to cloak), [Farm Invader](https://store.steampowered.com/app/3277240) (a suspicion meter), [Abduction Action!](https://www.mobygames.com/game/48706/abduction-action/). Moo's own part is the "I am the moon" bluff, the cargo frozen in front of the farmer, the double-or-nothing lamp and the report from base. The warning stages and the 0.6 s minimum come from our earlier research for a "hold until the guard looks" game.

**Hackathon gallery check (9 Dec 2026):** the project gallery at cloud9.devpost.com is not published yet ("The hackathon managers haven't published this gallery yet"), so no other entry could be checked; Devpost search for UFO and cow found nothing from this hackathon. Re-check when the gallery opens and again before submission.

## Not ours, not used

Cloud9 and JetBrains logos (only colours), technology mascots, characters from other games.
