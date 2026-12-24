class_name Pasture
extends RefCounted
## Who stands on the field and who walks in. Seeded, no nodes: Run calls
## tick() for arrivals and wander() to move the animals.

const K := Liftable.Kind

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()
var _arrival_wait := 0.0
var _chicken_wait := 0.0
var _prize_cooldown := 0.0
var _dog_sent := false


func _init(tuning: Tuning, seed_value: int) -> void:
	_tuning = tuning
	_rng.seed = seed_value


## The field at the start of the night: a calf right under the UFO, three
## more calves or cows on the pasture, the scarecrow and the washing.
func opening(ufo_x: float) -> Array[Liftable]:
	var first := _animal(K.CALF, ufo_x)
	first.vel_x = 0.0
	first.waits = true
	var items: Array[Liftable] = [first]
	while items.size() < _tuning.herd_target:
		var x := _rng.randf_range(_tuning.pasture_min_x, _tuning.pasture_max_x)
		items.append(_animal(_herd_kind(), x))
	items.append(Liftable.make(K.SCARECROW, _tuning.scarecrow_x, _tuning))
	for x in _tuning.laundry_x:
		items.append(Liftable.make(K.LAUNDRY, x, _tuning))
	return items


## New arrivals this step. The caller adds them to the field.
func tick(dt: float, hour: int, items: Array[Liftable]) -> Array[Liftable]:
	var arrivals: Array[Liftable] = []
	var herd := 0
	var chickens := 0
	var prize := false
	for item in items:
		match item.kind:
			K.CALF, K.COW: herd += 1
			K.CHICKEN: chickens += 1
			K.PRIZE: prize = true
	if herd < _tuning.herd_target:
		_arrival_wait += dt
		if _arrival_wait >= _tuning.arrival_every:
			_arrival_wait = 0.0
			arrivals.append(_walking_in(_herd_kind()))
	else:
		_arrival_wait = 0.0
	if hour >= _tuning.chicken_from_hour and chickens < _tuning.chicken_max:
		_chicken_wait += dt
		if _chicken_wait >= _tuning.arrival_every:
			_chicken_wait = 0.0
			arrivals.append(_walking_in(K.CHICKEN))
	# The wait starts when one is taken, not when it came out.
	_prize_cooldown = _tuning.prize_respawn if prize else maxf(_prize_cooldown - dt, 0.0)
	if hour >= _tuning.prize_from_hour and not prize and _prize_cooldown <= 0.0:
		arrivals.append(_animal(K.PRIZE, _tuning.prize_min_x))
	if hour >= _tuning.dog_from_hour and not _dog_sent:
		_dog_sent = true
		arrivals.append(_walking_in(K.DOG))
	return arrivals


## Moves every animal on the ground. `lure_x` is the x of a lit beam, or NAN;
## chickens run towards it.
func wander(dt: float, items: Array[Liftable], lure_x: float) -> void:
	for item in items:
		if item.held or item.progress > 0.0 or item.waits or not item.walks():
			continue
		var speed: float = _tuning.kind_speed[item.kind]
		if item.kind == K.DOG:
			item.x = move_toward(item.x, _tuning.dog_x, speed * dt)
			item.vel_x = 0.0 if item.x == _tuning.dog_x else -speed
			continue
		var lo := _tuning.prize_min_x if item.kind == K.PRIZE else _tuning.pasture_min_x
		var hi := _tuning.prize_max_x if item.kind == K.PRIZE else _tuning.pasture_max_x
		if item.x > hi:
			item.x -= speed * dt # still walking in from the right
			continue
		if item.kind == K.CHICKEN and not is_nan(lure_x):
			item.vel_x = signf(lure_x - item.x) * speed
		elif item.kind == K.CHICKEN:
			if item.vel_x == 0.0 or _rng.randf() < _tuning.chicken_turn * dt:
				item.vel_x = speed if _rng.randf() < 0.5 else -speed
		elif _rng.randf() < _tuning.wander_turn * dt:
			item.vel_x = [-speed, 0.0, speed][_rng.randi_range(0, 2)]
		item.x = clampf(item.x + item.vel_x * dt, lo, hi)
		if item.x <= lo or item.x >= hi:
			item.vel_x = -item.vel_x


func _herd_kind() -> Liftable.Kind:
	return K.CALF if _rng.randf() < _tuning.calf_share else K.COW


func _animal(kind: Liftable.Kind, x: float) -> Liftable:
	var item := Liftable.make(kind, x, _tuning)
	item.vel_x = _tuning.kind_speed[kind] * (1.0 if _rng.randf() < 0.5 else -1.0)
	return item


func _walking_in(kind: Liftable.Kind) -> Liftable:
	var item := Liftable.make(kind, _tuning.entry_x, _tuning)
	item.vel_x = -_tuning.kind_speed[kind]
	return item
