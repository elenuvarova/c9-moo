extends GdUnitTestSuite
## The promises a booth player relies on, pinned as numbers: every look is
## warned by a shadow of at least 0.6 s, the first 0.1 s of a look never
## catches, the first look waits 6 s, the beam cannot flash more than three
## times a second, and a night lasts exactly what the operator chose.
## Written after the 10 Dec re-check found these held only by accident (T1–T3).

const DT := 1.0 / 60.0
const EPS := 0.0001
const S := Watcher.State
const MIN_SHADOW := 0.6
const MIN_GRACE := 0.1
const QUIET_START := 6.0
const MIN_RELIGHT := 0.35


func _floors(t: Tuning, label: String) -> void:
	assert_float(t.min_warning).override_failure_message(label + ": min_warning").is_greater_equal(MIN_SHADOW - EPS)
	for s in t.shadow_time:
		assert_float(s).override_failure_message(label + ": shadow_time").is_greater_equal(MIN_SHADOW - EPS)
	assert_float(t.catch_grace).override_failure_message(label + ": catch_grace").is_greater_equal(MIN_GRACE - EPS)
	assert_float(t.first_look_after).override_failure_message(label + ": first_look_after").is_greater_equal(QUIET_START - EPS)
	assert_float(t.beam_relight).override_failure_message(label + ": beam_relight").is_greater_equal(MIN_RELIGHT - EPS)


func test_the_defaults_keep_every_safety_floor() -> void:
	_floors(Tuning.new(), "tuning.gd")


func test_the_shipped_tuning_file_keeps_every_safety_floor() -> void:
	# The game loads this file (main.gd), so an override here reaches players.
	var shipped: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	_floors(shipped, "data/tuning.tres")


func test_a_shadow_set_too_short_is_still_held_to_the_floor() -> void:
	var tuning := Tuning.new()
	for i in tuning.shadow_time.size():
		tuning.shadow_time[i] = 0.3
	for seed_value in 30:
		var w := Watcher.new(tuning, seed_value, &"farmer", true)
		var shadow := 0.0
		var t := 0.0
		while t < 40.0:
			var before := w.state
			w.tick(DT, 4)
			t += DT
			if w.state == S.SHADOW:
				shadow += DT
			if w.state == S.LOOK and before == S.SHADOW:
				assert_float(shadow).is_greater_equal(MIN_SHADOW - EPS)
			if w.state != S.SHADOW:
				shadow = 0.0


## Farmer, grandma and the dog together, through the real night with the
## greedy bot (it beams near the dog, so barks happen): every look of either
## watcher comes after its own shadow of at least 0.6 s.
func test_every_look_has_its_own_full_shadow_with_farmer_grandma_and_dog() -> void:
	var looks := 0
	var barks := [0]
	for seed_value in range(1, 61):
		var run := Run.new(Tuning.new(), seed_value)
		var bot := HeroBot.new()
		run.barked.connect(func() -> void: barks[0] += 1)
		var shadow := {&"farmer": 0.0, &"grandma": 0.0}
		var was := {&"farmer": S.SLEEP, &"grandma": S.SLEEP}
		while not run.is_over:
			var input := bot.decide(run)
			run.step(DT, input["move"], input["beam"])
			for w: Watcher in [run.farmer, run.grandma]:
				if w.state == S.SHADOW:
					shadow[w.who] += DT
				if w.state == S.LOOK and was[w.who] != S.LOOK:
					looks += 1
					assert_float(shadow[w.who]).override_failure_message("seed %d %s at %.2f s: shadow %.3f" % [seed_value, w.who, run.elapsed, shadow[w.who]]).is_greater_equal(MIN_SHADOW - EPS)
				if w.state != S.SHADOW:
					shadow[w.who] = 0.0
				was[w.who] = w.state
	assert_int(looks).is_greater(500)
	assert_int(barks[0]).is_greater(0)


func test_a_night_lasts_exactly_the_length_the_operator_chose() -> void:
	for cap in [60.0, 90.0, 150.0]:
		var tuning := Tuning.new()
		tuning.run_time_cap = cap
		var run := Run.new(tuning, 7)
		run.liftables.clear()
		run.spawning = false
		var cause := [&""]
		run.finished.connect(func(_score: int, c: StringName) -> void: cause[0] = c)
		var steps := 0
		var wiggle := Vector2.LEFT
		# A bounded loop: a night that never ends fails here instead of hanging.
		while not run.is_over and steps < int(200.0 / DT):
			wiggle = -wiggle
			run.step(DT, wiggle, false)
			steps += 1
		assert_str(String(cause[0])).override_failure_message("cap %d" % cap).is_equal("dawn")
		assert_float(run.elapsed).override_failure_message("cap %d" % cap).is_between(cap - DT, cap + DT)
		assert_int(run.hour()).is_equal(tuning.hours - 1)
