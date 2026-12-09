class_name Tuning
extends Resource
## Every balance number in Moo. Defaults here are the starting values from
## docs/design.md; data/tuning.tres can override any of them without code.
## Arrays indexed by hour hold one value per hour of the night (00:00–04:00).

@export_group("Beam")
## After the beam goes off it cannot relight for this long (no more than
## three flashes a second, WCAG 2.3.1).
@export var beam_relight: float = 0.35

@export_group("Field")
## Per Liftable.Kind (CALF, COW, PRIZE, CHICKEN, SCARECROW, LAUNDRY, DOG):
## points, seconds to lift with the beam to itself, half width in px,
## walking speed in px/s.
@export var kind_points: Array[int] = [1, 2, 5, 0, 0, 0, 0]
@export var kind_lift_time: Array[float] = [1.2, 2.0, 3.2, 0.4, 1.5, 0.6, 1.5]
@export var kind_half_width: Array[float] = [5.0, 8.0, 9.0, 3.0, 5.0, 6.0, 5.0]
@export var kind_speed: Array[float] = [14.0, 9.0, 5.0, 25.0, 0.0, 0.0, 20.0]
## Calves and cows kept on the field; a new one walks in when one is taken.
@export var herd_target: int = 4
## Share of calves among new arrivals (the rest are cows).
@export var calf_share: float = 0.4
## Seconds between arrivals while the herd is short.
@export var arrival_every: float = 2.5
## Animals walk in from here, on the right.
@export var entry_x: float = 330.0
## The pasture, where calves, cows and chickens wander.
@export var pasture_min_x: float = 64.0
@export var pasture_max_x: float = 312.0
## The prize cow grazes by the house.
@export var prize_min_x: float = 58.0
@export var prize_max_x: float = 110.0
@export var prize_from_hour: int = 1
## Seconds before a new prize cow comes out after one is taken.
@export var prize_respawn: float = 12.0
@export var chicken_from_hour: int = 1
@export var chicken_max: int = 2
@export var dog_from_hour: int = 3
## The kennel.
@export var dog_x: float = 190.0
@export var scarecrow_x: float = 250.0
@export var laundry_x: Array[float] = [72.0, 88.0]
## Chance per second that a wandering animal turns round or stops.
@export var wander_turn: float = 0.3
## Chickens are restless: they turn this often per second.
@export var chicken_turn: float = 2.0

@export_group("Watchers")
## Farmer's quiet time between checks, min and max seconds, per hour of night.
@export var farmer_gap_min: Array[float] = [5.0, 4.5, 4.0, 3.5, 3.0]
@export var farmer_gap_max: Array[float] = [7.0, 6.5, 6.0, 5.0, 4.5]
## The first check of the night never comes before this.
@export var first_look_after: float = 6.0
## Stage 1: the window lights up for this long (seconds).
@export var lamp_min: float = 0.5
@export var lamp_max: float = 0.9
## Chance that a lamp is a fake (he went to the fridge), per hour.
@export var fake_chance: Array[float] = [0.0, 0.25, 0.25, 0.3, 0.3]
## Stage 2: the shadow, per hour. Never shorter than min_warning.
@export var shadow_time: Array[float] = [0.8, 0.75, 0.7, 0.65, 0.6]
## The shortest warning the player ever gets before a look.
@export var min_warning: float = 0.6
## Stage 3: the farmer looks out for this long.
@export var look_min: float = 1.2
@export var look_max: float = 1.8
## Grandma looks out for this long.
@export var partner_look_min: float = 0.8
@export var partner_look_max: float = 1.2
## The start of a look never catches (booth TVs lag).
@export var catch_grace: float = 0.1
## A watcher who caught the UFO stays angry at the window this long.
@export var angry_time: float = 1.0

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
