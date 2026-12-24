class_name Run
extends RefCounted
## One whole night of Moo with no nodes: the scene feeds input to step() and
## draws what it finds here. Tests, the bots, the attract screen and the soak
## test drive the same class.

## Something reached the saucer. `lit`: it arrived under a warning window.
signal beamed_up(item: Liftable, points: int, lit: bool)
## Cows aboard in one hold, paid when the beam goes off.
signal combo(count: int)
signal hour_started(hour: int)
signal barked
## A watcher saw the lit beam. `percent`: how far the highest cargo had got.
signal caught(who: StringName, percent: int, kind: int)
## The beam was cut without the button being let go (a catch). Toggle-hold
## mode lets go of its latch on this.
signal beam_lost
signal life_lost(cause: StringName)
signal finished(score: int, cause: StringName)

const K := Liftable.Kind
const _EPS := 0.0001

var tuning: Tuning
var beam: Beam
var farmer: Watcher
var grandma: Watcher
var liftables: Array[Liftable] = []
## Everything aboard, in order: {"kind": Liftable.Kind, "lit": bool}.
var haul: Array[Dictionary] = []
## False in tests that place every item by hand.
var spawning := true

var ufo_pos := Vector2.ZERO
var lives := 0
var score := 0
var elapsed := 0.0
var is_over := false
## Seconds left tumbling after a catch (no control).
var stun_left := 0.0
## Seconds left that a look cannot catch (counts the tumble too).
var grace_left := 0.0
## How close the dog is to barking, in seconds of beam near the kennel.
var bark_fill := 0.0
var times_caught := 0
## The parts of the score that are not the haul's own points: what lit windows
## added (NERVES) and the bonuses for several cows in one hold (DOUBLE MOO).
var nerves_points := 0
var combo_points := 0

var _pasture: Pasture
var _rng := RandomNumberGenerator.new()
var _hour := 0
var _idle := 0.0
## The way the stick was last pushed: how far does not matter, a worn one trembles.
var _last_way := Vector2i.ZERO
var _last_held := false
var _beam_was_on := false
var _hold_cows := 0
var _dog_rest_left := 0.0
var _farmer_was_looking := false


func _init(tuning_: Tuning, seed_value: int) -> void:
	tuning = tuning_
	beam = Beam.new(tuning)
	farmer = Watcher.new(tuning, seed_value, &"farmer", true)
	grandma = Watcher.new(tuning, seed_value + 1, &"grandma", false)
	_pasture = Pasture.new(tuning, seed_value + 2)
	_rng.seed = seed_value + 3
	ufo_pos = Vector2(tuning.ufo_start_x, tuning.ufo_y)
	lives = tuning.lives
	liftables = _pasture.opening(ufo_pos.x)


## button_down: the button is physically down even if the booth keeps the
## beam off (a start press still held); it only keeps the night from idling.
func step(dt: float, move: Vector2, beam_held: bool, button_down := false) -> void:
	if is_over:
		return
	_track_idle(dt, move, beam_held or button_down)
	elapsed += dt
	var h := hour()
	if h != _hour:
		_hour = h
		hour_started.emit(h)
	stun_left = maxf(stun_left - dt, 0.0)
	grace_left = maxf(grace_left - dt, 0.0)
	_update_beam(dt, beam_held, stun_left <= 0.0 and lives > 0)
	if beam.on:
		for item in liftables:
			item.waits = false
	_fly(dt, move)
	_update_watchers(dt)
	_update_dog(dt)
	_lift(dt)
	_check_catch()
	if spawning:
		liftables.append_array(_pasture.tick(dt, _hour, liftables))
	_pasture.wander(dt, liftables, ufo_pos.x if beam.on else NAN)
	if lives <= 0:
		# The last catch is seen like the others: stamp, slipper, tumble.
		if stun_left <= 0.0:
			_finish(&"no_lives")
	elif elapsed >= tuning.run_time_cap - _EPS:
		# The rooster is not a catch: cows taken in this hold still count.
		if beam.on:
			_pay_combo()
		_finish(&"dawn")
	elif _idle >= tuning.idle_limit - _EPS:
		_finish(&"idle")


## Hour of the night, 0 (00:00) to hours - 1 (04:00), stretched over the cap.
func hour() -> int:
	var per_hour := tuning.run_time_cap / tuning.hours
	return clampi(floori((elapsed + _EPS) / per_hour), 0, tuning.hours - 1)


func anyone_looking() -> bool:
	return farmer.is_looking() or grandma.is_looking()


## Some window glows (a lamp, a shadow or a look).
func window_lit() -> bool:
	return farmer.is_lit() or grandma.is_lit()


## A warning is up and nobody looks yet: cows arriving now score double.
func double_time() -> bool:
	return (farmer.warns() or grandma.warns()) and not anyone_looking()


## Idle means nobody at the controls: no change of direction and the button
## not held. A held button is a player (often one who has not yet learnt to
## let go after a catch), so it never throws the night away.
func _track_idle(dt: float, move: Vector2, held: bool) -> void:
	var way := Vector2i(int(signf(move.x)), int(signf(move.y)))
	if held or way != _last_way or held != _last_held:
		_idle = 0.0
	else:
		_idle += dt
	_last_way = way
	_last_held = held


func _update_beam(dt: float, held: bool, allowed: bool) -> void:
	beam.tick(dt, held, allowed)
	if beam.on and not _beam_was_on:
		_hold_cows = 0
	elif _beam_was_on and not beam.on:
		_pay_combo()
	_beam_was_on = beam.on


func _pay_combo() -> void:
	if _hold_cows >= tuning.combo_min:
		score += _hold_cows
		combo_points += _hold_cows
		combo.emit(_hold_cows)
	_hold_cows = 0


func _fly(dt: float, move: Vector2) -> void:
	if stun_left > 0.0 or beam.on:
		return
	var speed := tuning.moon_speed if anyone_looking() else tuning.ufo_speed
	ufo_pos.x = clampf(ufo_pos.x + signf(move.x) * speed * dt, tuning.ufo_min_x, tuning.ufo_max_x)


func _update_watchers(dt: float) -> void:
	farmer.tick(dt, _hour)
	grandma.tick(dt, _hour)
	var looking := farmer.is_looking()
	if _farmer_was_looking and farmer.state == Watcher.State.SLEEP:
		if _hour >= tuning.grandma_from_hour and _rng.randf() < tuning.partner_chance[_hour]:
			grandma.look_after(_rng.randf_range(tuning.partner_delay_min, tuning.partner_delay_max))
	_farmer_was_looking = looking


func _update_dog(dt: float) -> void:
	_dog_rest_left = maxf(_dog_rest_left - dt, 0.0)
	var near := beam.on and absf(ufo_pos.x - tuning.dog_x) < tuning.dog_radius and dog_asleep()
	if _dog_rest_left > 0.0:
		bark_fill = 0.0
	elif near:
		bark_fill += dt
		if bark_fill >= tuning.bark_time - _EPS:
			bark_fill = 0.0
			_dog_rest_left = tuning.dog_rest
			farmer.bark()
			barked.emit()
	else:
		bark_fill = maxf(bark_fill - dt, 0.0)


## The dog lies on the ground by its kennel (Run only lets a sleeping dog bark).
func dog_asleep() -> bool:
	for item in liftables:
		if item.kind == K.DOG and item.progress <= 0.0 and absf(item.x - tuning.dog_x) < 1.0:
			return true
	return false


func _lift(dt: float) -> void:
	var in_beam: Array[Liftable] = []
	for item in liftables:
		item.held = beam.on and _in_reach(item)
		if item.held:
			in_beam.append(item)
		elif item.progress > 0.0 and not anyone_looking():
			item.progress = maxf(item.progress - tuning.sink_rate * dt, 0.0)
	for item in in_beam:
		item.progress += dt / item.lift_time / in_beam.size()
		if item.progress >= 1.0 - _EPS:
			_deliver(item)


func _in_reach(item: Liftable) -> bool:
	var reach := tuning.beam_half_width + item.half_width * (tuning.grab_scale - 1.0)
	return absf(item.x - ufo_pos.x) <= reach + _EPS


func _deliver(item: Liftable) -> void:
	var lit := double_time()
	var points := item.value * (tuning.lit_multiplier if lit else 1)
	score += points
	nerves_points += points - item.value
	haul.append({"kind": item.kind, "lit": lit})
	liftables.erase(item)
	if item.is_cow():
		_hold_cows += 1
	beamed_up.emit(item, points, lit)


func _check_catch() -> void:
	if not beam.on or grace_left > 0.0:
		return
	for watcher: Watcher in [farmer, grandma]:
		if watcher.catches():
			_caught_by(watcher)
			return


func _caught_by(watcher: Watcher) -> void:
	var highest := 0.0
	var kind := -1
	for item in liftables:
		if item.held and (kind < 0 or item.progress > highest):
			highest = item.progress
			kind = item.kind
		item.held = false
	_hold_cows = 0
	beam.cut()
	_beam_was_on = false
	lives -= 1
	times_caught += 1
	stun_left = tuning.stun_time
	grace_left = tuning.stun_time + tuning.grace_time
	watcher.scold(tuning.stun_time + tuning.grace_time)
	caught.emit(watcher.who, floori(highest * 100.0 + _EPS), kind)
	life_lost.emit(watcher.who)
	beam_lost.emit()


func _finish(cause: StringName) -> void:
	is_over = true
	finished.emit(score, cause)
