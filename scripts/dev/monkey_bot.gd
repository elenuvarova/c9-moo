class_name MonkeyBot
extends RefCounted
## The worst visitor a booth can get: seeded random input with no sense in it.
## Mashes, holds the button for ever, leans on the stick, hugs the edges,
## walks away, shakes a worn stick, and sometimes plays: carefully, greedily
## or straight into the farmer's slipper. UfoBot alone plays sensibly, so the
## soak rarely goes where a booth's bad days are. Adapted from Quack.

enum Mood { MASH, HOLD, LEAN, EDGE, AWAY, JITTER, FLAIL, PLAY_WELL, SHOW_OFF, RECKLESS }

var mood := Mood.FLAIL
var _rng := RandomNumberGenerator.new()
var _left := 0.0
var _dir := Vector2.ZERO
var _beam := false
var _flip_in := 0.0
var _careful := UfoBot.new()
var _hero := HeroBot.new()
var _reckless := RecklessBot.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	_reckless.catches = 99 # never learns


func decide(run: Run, dt: float) -> Dictionary:
	_left -= dt
	if _left <= 0.0:
		_new_mood()
	match mood:
		Mood.MASH:
			_flip(dt, 0.01, 0.08)
			return _input(_dir, _beam)
		Mood.HOLD:
			return _input(_dir, true)
		Mood.LEAN:
			return _input(_dir, false)
		Mood.EDGE:
			_flip(dt, 0.02, 1.2)
			return _input(_dir, _beam)
		Mood.AWAY:
			return _input(Vector2.ZERO, false)
		Mood.JITTER:
			# A worn stick: never at rest, sometimes across the dead zone.
			_flip(dt, 0.3, 2.0)
			return _input(Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)), _beam)
		Mood.PLAY_WELL:
			return _careful.decide(run, dt)
		Mood.SHOW_OFF:
			return _hero.decide(run, dt)
		Mood.RECKLESS:
			return _reckless.decide(run, dt)
	_flip(dt, 0.02, 0.5)
	if _rng.randf() < 0.1:
		_dir = _any_direction()
	return _input(_dir, _beam)


func chance(p: float) -> bool:
	return _rng.randf() < p


func pick(n: int) -> int:
	return _rng.randi_range(0, n - 1)


func _new_mood() -> void:
	mood = pick(Mood.size()) as Mood
	_beam = false
	_flip_in = 0.0
	_left = _rng.randf_range(0.2, 8.0)
	_dir = _any_direction()
	match mood:
		Mood.EDGE:
			_dir = Vector2([-1.0, 1.0][pick(2)], [-1.0, 0.0, 1.0][pick(3)])
			_left = _rng.randf_range(5.0, 40.0)
		Mood.PLAY_WELL, Mood.SHOW_OFF, Mood.RECKLESS:
			_left = _rng.randf_range(5.0, 120.0)
		Mood.AWAY, Mood.LEAN, Mood.HOLD:
			_left = _rng.randf_range(1.0, 30.0)


func _any_direction() -> Vector2:
	return Vector2(pick(3) - 1, pick(3) - 1)


func _flip(dt: float, shortest: float, longest: float) -> void:
	_flip_in -= dt
	if _flip_in <= 0.0:
		_beam = not _beam
		_flip_in = _rng.randf_range(shortest, longest)


func _input(move: Vector2, beam: bool) -> Dictionary:
	return {"move": move.limit_length(1.0), "beam": beam}
