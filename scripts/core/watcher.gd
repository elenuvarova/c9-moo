class_name Watcher
extends RefCounted
## Someone at a window: the farmer (wakes up on his own schedule) or grandma
## (looks out only when asked). Each look comes after a lamp and a shadow;
## the shadow never lies and never lasts less than Tuning.min_warning.
## Every state lasts at least its full duration: a state ends on the first
## tick at which its time has run out.

enum State { SLEEP, LAMP, SHADOW, LOOK, ANGRY }

const _EPS := 0.0001

var who: StringName
var state := State.SLEEP
## Seconds left in the current state (INF while grandma waits to be asked).
var time_left := 0.0

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()
var _autonomous: bool
var _look_elapsed := 0.0
var _rest_after_angry := 0.0
## Hour of the last duration picked; a bark between ticks reuses it.
var _last_hour := 0


func _init(tuning: Tuning, seed_value: int, who_: StringName, autonomous: bool) -> void:
	_tuning = tuning
	_rng.seed = seed_value
	who = who_
	_autonomous = autonomous
	if _autonomous:
		time_left = _tuning.first_look_after + _rng.randf_range(0.0, 1.0)
	else:
		time_left = INF


func tick(dt: float, hour: int) -> void:
	if state == State.LOOK:
		_look_elapsed += dt
	time_left -= dt
	if time_left > _EPS:
		return
	match state:
		State.SLEEP:
			if _autonomous:
				_enter(State.LAMP, _rng.randf_range(_tuning.lamp_min, _tuning.lamp_max))
			else:
				_enter_shadow(hour)
		State.LAMP:
			if _rng.randf() < _at(_tuning.fake_chance, hour):
				_sleep(hour)
			else:
				_enter_shadow(hour)
		State.SHADOW:
			_look_elapsed = 0.0
			if _autonomous:
				_enter(State.LOOK, _rng.randf_range(_tuning.look_min, _tuning.look_max))
			else:
				_enter(State.LOOK, _rng.randf_range(_tuning.partner_look_min, _tuning.partner_look_max))
		State.LOOK:
			_sleep(hour)
		State.ANGRY:
			_sleep(hour, _rest_after_angry)


## Window glows (lamp, shadow or a look).
func is_lit() -> bool:
	return state == State.LAMP or state == State.SHADOW or state == State.LOOK


## A warning is showing, but nobody is looking yet.
func warns() -> bool:
	return state == State.LAMP or state == State.SHADOW


func is_looking() -> bool:
	return state == State.LOOK


## Looking out and past the grace at the start of the look.
func catches() -> bool:
	return state == State.LOOK and _look_elapsed > _tuning.catch_grace + _EPS


## Seconds until the look, while the shadow shows; INF otherwise.
func time_to_look() -> float:
	return time_left if state == State.SHADOW else INF


## The dog barked: an asleep or lamp-lit watcher goes straight to the shadow.
func bark() -> void:
	if state == State.SLEEP or state == State.LAMP:
		_enter_shadow(-1)


## Grandma: look out after `delay` seconds (shadow, then look). Only from sleep.
func look_after(delay: float) -> void:
	if state == State.SLEEP:
		time_left = delay


## Caught the UFO: angry at the window, then quiet for at least `rest` seconds.
func scold(rest: float) -> void:
	_rest_after_angry = rest
	_enter(State.ANGRY, _tuning.angry_time)


func _enter(next: State, duration: float) -> void:
	state = next
	time_left = duration


func _enter_shadow(hour: int) -> void:
	var h := hour if hour >= 0 else _last_hour
	_enter(State.SHADOW, maxf(_at(_tuning.shadow_time, h), _tuning.min_warning))


func _sleep(hour: int, at_least := 0.0) -> void:
	if not _autonomous:
		_enter(State.SLEEP, INF)
		return
	var gap := _rng.randf_range(_at(_tuning.farmer_gap_min, hour), _at(_tuning.farmer_gap_max, hour))
	_enter(State.SLEEP, maxf(gap, at_least))



func _at(values: Array[float], hour: int) -> float:
	_last_hour = clampi(hour, 0, values.size() - 1)
	return values[_last_hour]
