extends GdUnitTestSuite
## Farmer and grandma: lamp, shadow, look. The shadow never lies and never
## lasts under the minimum warning, whatever else happens.

const DT := 1.0 / 60.0
const EPS := 0.0001
const S := Watcher.State


func _farmer(seed_value := 1) -> Watcher:
	return Watcher.new(Tuning.new(), seed_value, &"farmer", true)


func _run_until(w: Watcher, state: Watcher.State, hour := 0, limit := 60.0) -> float:
	var t := 0.0
	while w.state != state and t < limit:
		w.tick(DT, hour)
		t += DT
	return t


## Seconds the watcher stays in its current state.
func _time_in_state(w: Watcher, hour := 0) -> float:
	var current := w.state
	var t := 0.0
	while w.state == current and t < 60.0:
		w.tick(DT, hour)
		t += DT
	return t


func test_full_cycle_with_durations_in_bounds() -> void:
	var tuning := Tuning.new()
	var w := _farmer(7)
	_run_until(w, S.LAMP)
	var lamp := _time_in_state(w)
	assert_float(lamp).is_between(tuning.lamp_min - EPS, tuning.lamp_max + DT)
	assert_int(w.state).is_equal(S.SHADOW)
	var shadow := _time_in_state(w)
	assert_float(shadow).is_between(tuning.shadow_time[0] - EPS, tuning.shadow_time[0] + DT)
	assert_int(w.state).is_equal(S.LOOK)
	var look := _time_in_state(w)
	assert_float(look).is_between(tuning.look_min - EPS, tuning.look_max + DT)
	assert_int(w.state).is_equal(S.SLEEP)
	var gap := _time_in_state(w)
	assert_float(gap).is_between(tuning.farmer_gap_min[0] - EPS, tuning.farmer_gap_max[0] + DT)


func test_first_six_seconds_are_quiet() -> void:
	for seed_value in 100:
		var w := _farmer(seed_value)
		var t := 0.0
		while t < 6.0 - EPS:
			w.tick(DT, 0)
			assert_int(w.state).is_equal(S.SLEEP)
			t += DT


func test_every_look_follows_a_full_shadow_even_with_barks() -> void:
	var tuning := Tuning.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for seed_value in 200:
		var hour := seed_value % 5
		var w := _farmer(seed_value)
		var shadow_since := -1.0
		var t := 0.0
		while t < 150.0:
			if rng.randf() < 0.01:
				w.bark()
				if w.state == S.SHADOW and shadow_since < 0.0:
					shadow_since = t
			w.tick(DT, hour)
			t += DT
			if w.state == S.SHADOW and shadow_since < 0.0:
				shadow_since = t
			elif w.state == S.LOOK and shadow_since >= 0.0:
				assert_float(t - shadow_since).is_greater_equal(tuning.min_warning - EPS)
			if w.state != S.SHADOW:
				shadow_since = -1.0


func test_no_fake_lamps_in_the_first_hour() -> void:
	for seed_value in 50:
		var w := _farmer(seed_value)
		for lamp in 5:
			_run_until(w, S.LAMP, 0)
			_time_in_state(w, 0)
			assert_int(w.state).is_equal(S.SHADOW)


func test_about_a_quarter_of_lamps_are_fakes_after_one_am() -> void:
	var w := _farmer(3)
	var fakes := 0
	for lamp in 500:
		_run_until(w, S.LAMP, 1)
		_time_in_state(w, 1)
		if w.state == S.SLEEP:
			fakes += 1
		else:
			_run_until(w, S.SLEEP, 1)
	assert_float(fakes / 500.0).is_between(0.15, 0.35)


func test_first_tenth_of_a_second_of_a_look_never_catches() -> void:
	var w := _farmer(5)
	_run_until(w, S.LOOK)
	var t := DT
	while t < 0.1 - EPS:
		assert_bool(w.catches()).is_false()
		w.tick(DT, 0)
		t += DT
	w.tick(DT, 0)
	w.tick(DT, 0)
	assert_int(w.state).is_equal(S.LOOK)
	assert_bool(w.catches()).is_true()


func test_time_to_look_counts_down_in_shadow_only() -> void:
	var w := _farmer(2)
	assert_float(w.time_to_look()).is_equal(INF)
	_run_until(w, S.SHADOW)
	var first := w.time_to_look()
	assert_float(first).is_less_equal(Tuning.new().shadow_time[0])
	w.tick(DT, 0)
	assert_float(w.time_to_look()).is_less(first)


func test_bark_jumps_from_sleep_or_lamp_to_shadow() -> void:
	var w := _farmer(4)
	w.bark()
	assert_int(w.state).is_equal(S.SHADOW)
	var lamp := _farmer(4)
	_run_until(lamp, S.LAMP)
	lamp.bark()
	assert_int(lamp.state).is_equal(S.SHADOW)


func test_bark_changes_nothing_once_shadow_or_later() -> void:
	var w := _farmer(4)
	_run_until(w, S.SHADOW)
	w.tick(DT, 0)
	var left := w.time_left
	w.bark()
	assert_int(w.state).is_equal(S.SHADOW)
	assert_float(w.time_left).is_equal(left)
	_run_until(w, S.LOOK)
	w.bark()
	assert_int(w.state).is_equal(S.LOOK)
	w.scold(2.5)
	w.bark()
	assert_int(w.state).is_equal(S.ANGRY)


func test_scold_is_angry_then_quiet_for_the_rest_time() -> void:
	var tuning := Tuning.new()
	var w := _farmer(8)
	_run_until(w, S.LOOK)
	w.scold(2.5)
	assert_int(w.state).is_equal(S.ANGRY)
	assert_float(_time_in_state(w)).is_between(tuning.angry_time - EPS, tuning.angry_time + DT)
	assert_int(w.state).is_equal(S.SLEEP)
	assert_float(_time_in_state(w)).is_greater_equal(2.5 - EPS)


func test_grandma_waits_until_asked() -> void:
	var w := Watcher.new(Tuning.new(), 1, &"grandma", false)
	var t := 0.0
	while t < 60.0:
		w.tick(DT, 4)
		assert_int(w.state).is_equal(S.SLEEP)
		t += DT


func test_grandma_looks_after_the_delay_with_her_own_shadow() -> void:
	var tuning := Tuning.new()
	var w := Watcher.new(tuning, 1, &"grandma", false)
	w.look_after(1.0)
	assert_float(_time_in_state(w, 2)).is_between(1.0 - EPS, 1.0 + DT)
	assert_int(w.state).is_equal(S.SHADOW)
	assert_float(_time_in_state(w, 2)).is_greater_equal(tuning.min_warning - EPS)
	assert_int(w.state).is_equal(S.LOOK)
	assert_float(_time_in_state(w, 2)).is_between(tuning.partner_look_min - EPS, tuning.partner_look_max + DT)
	assert_int(w.state).is_equal(S.SLEEP)
	assert_float(_time_in_state(w, 2)).is_greater_equal(59.9)


func test_same_seed_same_night() -> void:
	var a := _farmer(42)
	var b := _farmer(42)
	for frame in 3000:
		a.tick(DT, frame / 600)
		b.tick(DT, frame / 600)
		assert_int(a.state).is_equal(b.state)
