class_name Tuning
extends Resource
## Every balance number in Moo. Defaults here are the starting values from
## docs/design.md; data/tuning.tres can override any of them without code.
## Arrays indexed by hour hold one value per hour of the night (00:00–04:00).

@export_group("Beam")
## After the beam goes off it cannot relight for this long (no more than
## three flashes a second, WCAG 2.3.1).
@export var beam_relight: float = 0.35

@export_group("Booth")
## Seconds before a quiet name-entry screen accepts the letters currently shown.
@export var screen_idle_limit: float = 15.0
## Maximum time the result report is shown.
@export var result_time: float = 6.0
## The result report cannot be skipped during this first second.
@export var result_lock: float = 1.0
## A new booth screen takes the button only once it has been let go this long
## on that screen, so a player still mashing from the run cannot skip the
## result, the name and the board straight into a new run.
@export var press_rest: float = 0.5
## Maximum time the leaderboard is shown.
@export var board_time: float = 6.0
## Attract: seconds of the title over the bot's run.
@export var attract_title_time: float = 7.0
## Attract: seconds of the greedy bot's run on its own, with a caption.
@export var attract_demo_time: float = 8.0
## Attract: seconds of the inline leaderboard (skipped when there is none to show).
@export var attract_board_time: float = 5.0
