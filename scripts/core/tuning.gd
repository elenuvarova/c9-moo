class_name Tuning
extends Resource
## Every balance number in Moo. Defaults here are the starting values from
## docs/design.md; data/tuning.tres can override any of them without code.
## Arrays indexed by hour hold one value per hour of the night (00:00–04:00).

@export_group("Run")
## Lives at the start of a night.
@export var lives: int = 3
## Hard cap on a run, seconds: 05:00, the rooster. The booth menu overrides it.
@export var run_time_cap: float = 90.0
## The night runs 00:00 to 05:00: this many hours share the run cap.
@export var hours: int = 5
## Seconds without any change of input that end a run (the player walked away).
@export var idle_limit: float = 20.0
## After a catch the UFO tumbles out of control for this long ...
@export var stun_time: float = 1.0
## ... and then cannot be caught for this long.
@export var grace_time: float = 1.5

@export_group("UFO")
@export var ufo_start_x: float = 160.0
## Height of the saucer; cargo reaching it is aboard.
@export var ufo_y: float = 44.0
@export var ufo_min_x: float = 20.0
@export var ufo_max_x: float = 300.0
## Flying speed, px/s; while someone looks out, the "moon" drifts slower.
@export var ufo_speed: float = 90.0
@export var moon_speed: float = 45.0
@export var ground_y: float = 160.0

@export_group("Beam")
## Half width of the beam at the ground, px.
@export var beam_half_width: float = 9.0
## The beam also catches this share of an animal's half width beyond its edge.
@export var grab_scale: float = 1.2
## Cargo out of the beam sinks this much of the lift per second.
@export var sink_rate: float = 0.5
## Points multiplier for a cow that arrives under a lit window.
@export var lit_multiplier: int = 2
## Cows aboard in one hold that pay a bonus on letting go.
@export var combo_min: int = 2
## Base says "Earth is out of cows" from this many points per second of night
## (45 at 90 s). Points grow with the night, so a fixed number fit only one
## length. Bots: a flawless greedy night makes about 0.5. Set from playtest data.
@export var top_remark_rate: float = 0.5
## Base says "Wrong animal" from this many chickens per second of night (12
## at 60 s, 18 at 90 s). Chickens run into the beam by themselves, ten to
## twelve a minute whoever plays, so a fixed three was true of every night
## and the two remarks ranked below it were never seen. The remark is for the
## night that took more of them than a night brings by itself.
@export var chicken_remark_rate: float = 0.2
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
## Grandma never looks out before this hour.
@export var grandma_from_hour: int = 2
## Chance per hour that grandma looks out after the farmer's look.
@export var partner_chance: Array[float] = [0.0, 0.0, 0.35, 0.4, 0.5]
## Grandma looks out this long after the farmer's look ends.
@export var partner_delay_min: float = 0.8
@export var partner_delay_max: float = 1.4
## The dog barks when the beam stays this close to the kennel this long ...
@export var dog_radius: float = 28.0
@export var bark_time: float = 0.6
## ... and then cannot bark again for this long.
@export var dog_rest: float = 4.0

@export_group("Booth")
## Seconds before a quiet name-entry screen accepts the letters currently shown.
@export var screen_idle_limit: float = 15.0
## Longest a name screen can stay open whatever the input does (a faulty stick
## that flickers looks like a player for ever).
@export var name_time_max: float = 60.0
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
