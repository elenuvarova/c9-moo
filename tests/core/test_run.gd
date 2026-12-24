extends GdUnitTestSuite
## One whole night with no nodes: beam, lift and sink, watchers, catches,
## greed, the dog and the end of the run.

const DT := 1.0 / 60.0
const EPS := 0.0001
const K := Liftable.Kind
const S := Watcher.State


## A quiet night: nobody looks for a long time, nothing walks in.
func _run(first_look := 100.0) -> Run:
	var tuning := Tuning.new()
	tuning.first_look_after = first_look
	var run := Run.new(tuning, 1)
	run.spawning = false
	run.liftables.clear()
	return run


func _put(run: Run, kind: Liftable.Kind, x: float, progress := 0.0) -> Liftable:
	var item := Liftable.make(kind, x, run.tuning)
	item.progress = progress
	run.liftables.append(item)
	return item


func _steps(run: Run, seconds: float, held: bool, move := Vector2.ZERO) -> void:
	var t := 0.0
	while t < seconds - EPS:
		run.step(DT, move, held)
		t += DT


## Steps with the beam off until the farmer reaches `state`.
func _until_farmer(run: Run, state: Watcher.State) -> void:
	var t := 0.0
	while run.farmer.state != state and t < 200.0:
		run.step(DT, Vector2.ZERO, false)
		t += DT


func _night(first_look := 6.0) -> Run:
	var run := _run(first_look)
	run.liftables.clear()
	return run


# --- flying -----------------------------------------------------------------

func test_ufo_stops_at_the_right_edge() -> void:
	var run := _run()
	_steps(run, 10.0, false, Vector2.RIGHT)
	assert_float(run.ufo_pos.x).is_equal(300.0)


func test_ufo_does_not_move_while_beaming() -> void:
	var run := _run()
	var x := run.ufo_pos.x
	_steps(run, 1.0, true, Vector2.RIGHT)
	assert_float(run.ufo_pos.x).is_equal(x)


func test_ufo_drifts_at_half_speed_while_someone_looks() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	var x := run.ufo_pos.x
	_steps(run, 0.5, false, Vector2.LEFT)
	assert_float(x - run.ufo_pos.x).is_equal_approx(22.5, 0.8)


# --- lifting ----------------------------------------------------------------

func test_calf_under_the_ufo_reaches_the_saucer() -> void:
	var run := _run()
	var calf := _put(run, K.CALF, run.ufo_pos.x)
	var got := []
	run.beamed_up.connect(func(item: Liftable, points: int, lit: bool) -> void: got.append([item, points, lit]))
	_steps(run, 1.2 + DT, true)
	assert_array(got).is_equal([[calf, 1, false]])
	assert_int(run.score).is_equal(1)
	assert_int(run.haul.size()).is_equal(1)
	assert_bool(run.liftables.has(calf)).is_false()


func test_beam_reach_includes_part_of_the_animal() -> void:
	var run := _run()
	var near := _put(run, K.COW, run.ufo_pos.x + 10.0)
	var far := _put(run, K.COW, run.ufo_pos.x - 11.5)
	run.step(DT, Vector2.ZERO, true)
	assert_float(near.progress).is_greater(0.0)
	assert_float(far.progress).is_equal(0.0)


func test_let_go_and_it_sinks_at_half_a_lift_per_second() -> void:
	var run := _run()
	var cow := _put(run, K.COW, 40.0, 0.5)
	_steps(run, 0.5, false)
	assert_float(cow.progress).is_equal_approx(0.25, 0.01)
	_steps(run, 0.6, false)
	assert_float(cow.progress).is_equal(0.0)


func test_relighting_carries_on_from_where_it_sank_to() -> void:
	var run := _run()
	var cow := _put(run, K.COW, run.ufo_pos.x, 0.6)
	_steps(run, 0.4, false)
	assert_float(cow.progress).is_equal_approx(0.4, 0.01)
	run.step(DT, Vector2.ZERO, true)
	assert_float(cow.progress).is_greater(0.4)


func test_cargo_freezes_while_someone_looks() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	var cow := _put(run, K.COW, 40.0, 0.5)
	while run.farmer.state == S.LOOK:
		run.step(DT, Vector2.ZERO, false)
		if run.farmer.state == S.LOOK:
			assert_float(cow.progress).is_equal(0.5)
	_steps(run, 0.2, false)
	assert_float(cow.progress).is_less(0.5)


func test_shared_beam_lifts_a_chicken_and_a_cow_at_half_speed() -> void:
	var run := _run()
	var cow := _put(run, K.COW, run.ufo_pos.x)
	var chicken := _put(run, K.CHICKEN, run.ufo_pos.x)
	_steps(run, 0.8 + DT, true)
	assert_bool(run.liftables.has(chicken)).is_false()
	assert_float(cow.progress).is_equal_approx(0.2, 0.01)
	var before := cow.progress
	_steps(run, 0.5, true)
	assert_float(cow.progress - before).is_equal_approx(0.25, 0.01)


# --- greed ------------------------------------------------------------------

func test_cow_arriving_under_a_lit_window_scores_double() -> void:
	var run := _night()
	_until_farmer(run, S.LAMP)
	var cow := _put(run, K.COW, run.ufo_pos.x, 0.99)
	var lit := []
	run.beamed_up.connect(func(_i: Liftable, points: int, l: bool) -> void: lit.append([points, l]))
	_steps(run, 0.1, true)
	assert_bool(run.liftables.has(cow)).is_false()
	assert_array(lit).is_equal([[4, true]])
	assert_int(run.score).is_equal(4)


func test_cow_arriving_during_the_grace_of_a_look_is_not_doubled() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_put(run, K.COW, run.ufo_pos.x, 0.995)
	var got := []
	run.beamed_up.connect(func(_i: Liftable, points: int, l: bool) -> void: got.append([points, l]))
	run.step(DT, Vector2.ZERO, true)
	assert_array(got).is_equal([[2, false]])


func test_two_cows_in_one_hold_pay_a_bonus_on_letting_go() -> void:
	var run := _run()
	_put(run, K.COW, run.ufo_pos.x)
	_put(run, K.COW, run.ufo_pos.x + 2.0)
	var combos := []
	run.combo.connect(func(n: int) -> void: combos.append(n))
	_steps(run, 4.0 + DT, true)
	assert_int(run.score).is_equal(4)
	assert_array(combos).is_empty()
	run.step(DT, Vector2.ZERO, false)
	assert_array(combos).is_equal([2])
	assert_int(run.score).is_equal(6)


func test_junk_never_makes_a_combo() -> void:
	var run := _run()
	_put(run, K.CALF, run.ufo_pos.x)
	var scarecrow := _put(run, K.SCARECROW, run.ufo_pos.x)
	var combos := []
	run.combo.connect(func(n: int) -> void: combos.append(n))
	_steps(run, 3.0 + DT, true)
	run.step(DT, Vector2.ZERO, false)
	assert_bool(run.liftables.has(scarecrow)).is_false()
	assert_array(combos).is_empty()
	assert_int(run.haul.size()).is_equal(2)
	assert_int(run.score).is_equal(1)


func test_a_catch_cancels_the_combo() -> void:
	var run := _night()
	_until_farmer(run, S.SHADOW)
	_put(run, K.CALF, run.ufo_pos.x, 0.99)
	_put(run, K.COW, run.ufo_pos.x, 0.1)
	var combos := []
	run.combo.connect(func(n: int) -> void: combos.append(n))
	while run.lives == 3:
		run.step(DT, Vector2.ZERO, true)
	_steps(run, 0.5, false)
	assert_array(combos).is_empty()


# --- catches ----------------------------------------------------------------

func test_beam_on_during_a_look_costs_a_life() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	var cow := _put(run, K.COW, run.ufo_pos.x, 0.5)
	var events := []
	run.caught.connect(func(who: StringName, percent: int, kind: int) -> void: events.append([&"caught", who, percent, kind]))
	run.life_lost.connect(func(cause: StringName) -> void: events.append([&"life_lost", cause]))
	run.beam_lost.connect(func() -> void: events.append([&"beam_lost"]))
	run.step(DT, Vector2.ZERO, true)
	assert_int(run.lives).is_equal(2)
	assert_array(events).contains_exactly([[&"caught", &"farmer", 50, K.COW], [&"life_lost", &"farmer"], [&"beam_lost"]])
	assert_bool(run.beam.on).is_false()
	assert_float(cow.progress).is_greater(0.0)


func test_after_a_catch_the_ufo_tumbles_and_the_held_button_does_nothing() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	run.step(DT, Vector2.ZERO, true)
	var x := run.ufo_pos.x
	_steps(run, 0.9, true, Vector2.RIGHT)
	assert_float(run.ufo_pos.x).is_equal(x)
	assert_bool(run.beam.on).is_false()
	_steps(run, 2.0, true)
	assert_bool(run.beam.on).is_false()


func test_letting_go_in_the_first_tenth_of_a_look_is_safe() -> void:
	var run := _night()
	_until_farmer(run, S.SHADOW)
	while run.farmer.state == S.SHADOW:
		run.step(DT, Vector2.ZERO, true)
	_steps(run, 0.05, true)
	_steps(run, 2.0, false)
	assert_int(run.lives).is_equal(3)


func test_a_catch_names_the_highest_thing_in_the_beam() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	_put(run, K.CHICKEN, run.ufo_pos.x, 0.64)
	_put(run, K.COW, run.ufo_pos.x, 0.2)
	var got := []
	run.caught.connect(func(_who: StringName, percent: int, kind: int) -> void: got.append([percent, kind]))
	run.step(DT, Vector2.ZERO, true)
	# The chicken (0.4 s lift, beam shared by two) rises one frame before the catch.
	assert_array(got).is_equal([[66, K.CHICKEN]])


func test_a_catch_with_something_barely_lifted_is_not_an_empty_beam() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	_put(run, K.COW, run.ufo_pos.x, 0.0)
	var got := []
	run.caught.connect(func(_who: StringName, percent: int, kind: int) -> void: got.append([percent, kind]))
	run.step(DT, Vector2.ZERO, true)
	assert_array(got).is_equal([[0, K.COW]])


func test_a_catch_with_nothing_in_the_beam_has_no_kind() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	var got := []
	run.caught.connect(func(_who: StringName, percent: int, kind: int) -> void: got.append([percent, kind]))
	run.step(DT, Vector2.ZERO, true)
	assert_array(got).is_equal([[0, -1]])


func test_pressing_late_in_a_look_is_caught_at_once() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.2, false)
	run.step(DT, Vector2.ZERO, true)
	assert_int(run.lives).is_equal(2)


func test_two_and_a_half_seconds_of_protection_after_a_catch() -> void:
	var tuning := Tuning.new()
	tuning.first_look_after = 6.0
	tuning.partner_chance = [1.0, 1.0, 1.0, 1.0, 1.0]
	var run := Run.new(tuning, 1)
	run.spawning = false
	run.liftables.clear()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	run.step(DT, Vector2.ZERO, true) # caught at t0
	assert_int(run.lives).is_equal(2)
	run.step(DT, Vector2.ZERO, false)
	run.grandma.look_after(0.0)
	_steps(run, 1.6, false) # grandma: shadow, then looking past her grace
	assert_bool(run.grandma.catches()).is_true()
	_steps(run, 0.4, true) # beam on from about 1.65 s to 2.05 s after the catch
	assert_int(run.lives).is_equal(2)


# --- watchers, the dog --------------------------------------------------------

func test_grandma_sleeps_before_two() -> void:
	var tuning := Tuning.new()
	tuning.partner_chance = [1.0, 1.0, 0.0, 0.0, 0.0]
	var run := Run.new(tuning, 4)
	run.spawning = false
	for frame in 30 * 60:
		run.step(DT, Vector2.ZERO, false)
		assert_int(run.grandma.state).is_equal(S.SLEEP)


func test_grandma_follows_the_farmer_after_two() -> void:
	var tuning := Tuning.new()
	tuning.partner_chance = [0.0, 0.0, 1.0, 1.0, 1.0]
	var run := Run.new(tuning, 4)
	run.spawning = false
	run.elapsed = 36.0
	_until_farmer(run, S.LOOK)
	_until_farmer(run, S.SLEEP)
	var t := 0.0
	while run.grandma.state == S.SLEEP and t < 3.0:
		run.step(DT, Vector2.ZERO, false)
		t += DT
	assert_int(run.grandma.state).is_equal(S.SHADOW)
	assert_float(t).is_between(0.8 - DT, 1.4 + DT)


func test_grandma_is_not_called_after_a_catch() -> void:
	var tuning := Tuning.new()
	tuning.partner_chance = [1.0, 1.0, 1.0, 1.0, 1.0]
	var run := Run.new(tuning, 4)
	run.spawning = false
	run.liftables.clear()
	run.elapsed = 36.0
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	run.step(DT, Vector2.ZERO, true)
	assert_int(run.lives).is_equal(2)
	_steps(run, 4.0, false)
	assert_int(run.grandma.state).is_equal(S.SLEEP)


func _with_dog(run: Run) -> Liftable:
	run.elapsed = 54.0
	return _put(run, K.DOG, run.tuning.dog_x)


func test_beam_near_the_kennel_wakes_the_dog() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 190.0 + 20.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 0.65, true)
	assert_int(barks[0]).is_equal(1)
	assert_int(run.farmer.state).is_equal(S.SHADOW)


func test_beam_far_from_the_kennel_keeps_the_dog_asleep() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 190.0 + 29.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 2.0, true)
	assert_int(barks[0]).is_equal(0)


func test_the_dog_calms_down_when_the_beam_goes_off() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 210.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 0.4, true)
	_steps(run, 0.5, false)
	_steps(run, 0.4, true)
	assert_int(barks[0]).is_equal(0)


func test_the_dog_barks_at_most_once_in_four_seconds() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 230.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 0.65, true)
	run.ufo_pos.x = 210.0
	_steps(run, 3.0, true)
	assert_int(barks[0]).is_equal(1)


func test_a_dog_already_off_the_ground_does_not_bark() -> void:
	var run := _run()
	var dog := _with_dog(run)
	dog.progress = 0.3
	run.ufo_pos.x = 210.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 1.0, true)
	assert_int(barks[0]).is_equal(0)


# --- the night and the end ----------------------------------------------------

func test_hours_follow_the_run_cap() -> void:
	var run := _run()
	for case: Array in [[90.0, 17.9, 0], [90.0, 18.0, 1], [90.0, 89.9, 4], [60.0, 12.0, 1], [150.0, 149.9, 4], [150.0, 30.0, 1]]:
		run.tuning.run_time_cap = case[0]
		run.elapsed = case[1]
		assert_int(run.hour()).is_equal(case[2])


func test_a_full_night_announces_four_new_hours() -> void:
	var run := _run()
	var hours := []
	run.hour_started.connect(func(h: int) -> void: hours.append(h))
	while not run.is_over:
		run.step(DT, Vector2(1 if int(run.elapsed) % 4 < 2 else -1, 0), false)
	assert_array(hours).is_equal([1, 2, 3, 4])


func test_dawn_ends_the_run() -> void:
	var run := _run()
	var ends := []
	run.finished.connect(func(score: int, cause: StringName) -> void: ends.append(cause))
	run.elapsed = 89.99
	run.step(DT, Vector2.ZERO, false)
	assert_bool(run.is_over).is_true()
	assert_array(ends).is_equal([&"dawn"])


## A night on its last life, one step after the farmer caught it.
func _third_catch() -> Run:
	var run := _night()
	run.lives = 1
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	run.step(DT, Vector2.ZERO, true)
	return run


func test_the_last_catch_plays_its_tumble_before_the_run_ends() -> void:
	var run := _third_catch()
	var ends := []
	run.finished.connect(func(_score: int, cause: StringName) -> void: ends.append(cause))
	assert_int(run.lives).is_equal(0)
	assert_bool(run.is_over).is_false()
	_steps(run, run.tuning.stun_time - 0.1, false, Vector2.LEFT)
	assert_array(ends).is_empty()
	_steps(run, 0.2, false)
	assert_array(ends).is_equal([&"no_lives"])
	var x := run.ufo_pos.x
	var elapsed := run.elapsed
	_steps(run, 1.0, false, Vector2.LEFT)
	assert_float(run.ufo_pos.x).is_equal(x)
	assert_float(run.elapsed).is_equal(elapsed)


func test_dawn_during_the_last_tumble_does_not_save_the_night() -> void:
	var run := _third_catch()
	var ends := []
	run.finished.connect(func(_score: int, cause: StringName) -> void: ends.append(cause))
	run.elapsed = run.tuning.run_time_cap - 0.5
	_steps(run, 1.2, false)
	assert_array(ends).is_equal([&"no_lives"])


func test_the_score_is_the_haul_plus_the_nerves_plus_the_double_moos() -> void:
	var nerves := 0
	var doubles := 0
	for seed_value in 12:
		var run := Run.new(Tuning.new(), seed_value)
		var bot := HeroBot.new()
		while not run.is_over:
			var input := bot.decide(run, DT)
			run.step(DT, input["move"], input["beam"])
		var base := 0
		for entry in run.haul:
			base += run.tuning.kind_points[entry["kind"]]
		assert_int(base + run.nerves_points + run.combo_points).is_equal(run.score)
		nerves += run.nerves_points
		doubles += run.combo_points
	assert_int(nerves).is_greater(0)
	assert_int(doubles).is_greater(0)


func test_twenty_seconds_with_no_input_end_the_run() -> void:
	var run := _run()
	var ends := []
	run.finished.connect(func(score: int, cause: StringName) -> void: ends.append(cause))
	run.step(DT, Vector2.ZERO, true)
	_steps(run, 19.9, false)
	assert_bool(run.is_over).is_false()
	_steps(run, 0.2, false)
	assert_array(ends).is_equal([&"idle"])


func test_a_held_button_is_not_idle() -> void:
	var run := _run()
	_steps(run, 30.0, true)
	assert_bool(run.is_over).is_false()


func test_a_button_held_while_the_beam_is_not_allowed_is_not_idle() -> void:
	var run := _run()
	for i in int(30.0 / DT):
		run.step(DT, Vector2.ZERO, false, true)
	assert_bool(run.is_over).is_false()


func test_holding_through_a_catch_keeps_the_night_and_its_points() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	run.score = 3
	run.step(DT, Vector2.ZERO, true)
	assert_int(run.lives).is_equal(2)
	_steps(run, 25.0, true)
	assert_bool(run.is_over).is_false()
	assert_int(run.score).is_equal(3)


func test_holding_the_beam_into_dawn_pays_the_combo() -> void:
	var run := _run()
	_put(run, K.COW, run.ufo_pos.x)
	_put(run, K.COW, run.ufo_pos.x + 2.0)
	var combos := []
	run.combo.connect(func(n: int) -> void: combos.append(n))
	_steps(run, 4.0 + DT, true)
	assert_int(run.score).is_equal(4)
	run.elapsed = run.tuning.run_time_cap - DT / 2.0
	run.step(DT, Vector2.ZERO, true)
	assert_bool(run.is_over).is_true()
	assert_array(combos).is_equal([2])
	assert_int(run.score).is_equal(6)


func test_ten_thousand_random_steps_keep_the_field_bounded() -> void:
	var run := Run.new(Tuning.new(), 11)
	run.tuning.run_time_cap = 10000.0
	run.tuning.idle_limit = 10000.0
	run.lives = 1000
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for frame in 10000:
		run.step(DT, Vector2(rng.randi_range(-1, 1), 0), rng.randf() < 0.5)
		assert_int(run.liftables.size()).is_less_equal(16)
		for item in run.liftables:
			assert_float(item.x).is_between(-20.0, 340.0)


func test_the_first_calf_waits_under_the_ufo() -> void:
	var run := Run.new(Tuning.new(), 3)
	var calves := run.liftables.filter(func(i: Liftable) -> bool: return i.kind == K.CALF and i.x == run.ufo_pos.x)
	assert_int(calves.size()).is_equal(1)


## docs/design.md: "The first one stands right under the UFO, so the first hold succeeds".
## A visitor reads the screen for a few seconds before they hold the button.
func test_the_first_calf_stands_there_until_the_beam_first_lights() -> void:
	for seed_value in 8:
		var run := Run.new(Tuning.new(), seed_value)
		var start := run.ufo_pos.x
		_steps(run, 4.0, false)
		var calves := run.liftables.filter(func(i: Liftable) -> bool: return i.kind == K.CALF and i.x == start)
		assert_int(calves.size()).is_equal(1)


func test_a_first_hold_some_seconds_into_the_night_takes_the_calf() -> void:
	for seed_value in 8:
		var run := Run.new(Tuning.new(), seed_value)
		_steps(run, 3.0, false)
		_steps(run, 2.5, true) # a cow that walked under the beam shares the pull
		assert_int(run.score).is_greater_equal(1)


func test_once_the_beam_has_lit_the_first_calf_wanders_like_the_rest() -> void:
	var run := Run.new(Tuning.new(), 3)
	run.tuning.run_time_cap = 10000.0
	run.tuning.idle_limit = 10000.0
	var start := run.ufo_pos.x
	var calf: Liftable = run.liftables.filter(func(i: Liftable) -> bool: return i.kind == K.CALF and i.x == start)[0]
	_steps(run, 1.0, false, Vector2.RIGHT) # away from it
	_steps(run, 0.2, true) # the beam lights on nothing
	_steps(run, 40.0, false)
	assert_float(calf.x).is_not_equal(start)


func test_a_bark_while_grandma_is_lit_still_gives_the_farmer_a_full_shadow() -> void:
	var run := _run()
	_with_dog(run)
	run.grandma._enter(S.SHADOW, 5.0)
	run.ufo_pos.x = 190.0 + 20.0
	var barks := [0]
	run.barked.connect(func() -> void: barks[0] += 1)
	_steps(run, 0.65, true)
	assert_int(barks[0]).is_equal(1)
	assert_int(run.farmer.state).is_equal(S.SHADOW)
	var shadow := 0.0
	while run.farmer.state == S.SHADOW:
		run.step(DT, Vector2.ZERO, false)
		shadow += DT
	assert_int(run.farmer.state).is_equal(S.LOOK)
	assert_float(shadow).is_greater_equal(run.tuning.min_warning - 2.0 * DT)


func test_a_cow_arriving_in_the_first_tenth_of_a_look_scores_single() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	run.grandma._enter(S.SHADOW, 5.0) # a warning up elsewhere must not make it double
	var cow := _put(run, K.COW, run.ufo_pos.x, 0.999)
	var got := []
	run.beamed_up.connect(func(item: Liftable, points: int, lit: bool) -> void: got.append([points, lit]))
	run.step(DT, Vector2.ZERO, true)
	assert_array(got).is_equal([[cow.value, false]])


func test_the_beam_cannot_light_while_the_saucer_tumbles() -> void:
	var run := _night()
	_until_farmer(run, S.LOOK)
	_steps(run, 0.15, false)
	_put(run, K.COW, run.ufo_pos.x, 0.5)
	run.step(DT, Vector2.ZERO, true)
	assert_int(run.times_caught).is_equal(1)
	run.step(DT, Vector2.ZERO, false)
	while run.stun_left > DT:
		run.step(DT, Vector2.ZERO, true)
		assert_bool(run.beam.on).is_false()


func test_a_stick_left_pushed_that_trembles_is_nobody() -> void:
	var run := _run()
	var ends := []
	run.finished.connect(func(_score: int, cause: StringName) -> void: ends.append(cause))
	for i in roundi((run.tuning.idle_limit + 1.0) / DT):
		run.step(DT, Vector2(0.71 if i % 2 == 0 else 0.73, 0), false)
	assert_array(ends).is_equal([&"idle"])


func test_changing_direction_keeps_the_night_going() -> void:
	var run := _run()
	for i in roundi((run.tuning.idle_limit + 5.0) / DT):
		run.step(DT, Vector2(1 if (i / 300) % 2 == 0 else -1, 0), false)
	assert_bool(run.is_over).is_false()


func test_the_beam_does_not_light_after_the_third_catch() -> void:
	var run := _run()
	run.spawning = false
	run.lives = 1
	run.step(DT, Vector2.ZERO, true)
	run.farmer.state = S.LOOK
	run.farmer.time_left = 60.0
	for i in 12:
		run.step(DT, Vector2.ZERO, true)
	assert_int(run.lives).is_equal(0)
	run.step(DT, Vector2.ZERO, false)
	var lit := false
	while not run.is_over:
		run.step(DT, Vector2.ZERO, true) # pressed again while tumbling
		lit = lit or run.beam.on
	assert_bool(lit).is_false()


func test_the_dog_calms_down_as_fast_as_it_woke() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 210.0
	_steps(run, 0.4, true)
	assert_float(run.bark_fill).is_equal_approx(0.4, 0.03)
	_steps(run, 0.2, false)
	assert_float(run.bark_fill).is_equal_approx(0.2, 0.03)


func test_the_dog_can_bark_again_after_its_four_seconds() -> void:
	var run := _run()
	_with_dog(run)
	run.ufo_pos.x = 210.0
	run.grace_left = 60.0 # the farmer's looks are not what this is about
	var at := []
	run.barked.connect(func() -> void: at.append(run.elapsed))
	_steps(run, 5.5, true)
	assert_int(at.size()).is_equal(2)
	assert_float(at[1] - at[0]).is_between(4.0, 4.8)
	at.clear()
	for c in run.barked.get_connections():
		run.barked.disconnect(c["callable"])


## The numbers docs/design.md promises, in the file the booth really plays from.
func test_the_night_is_tuned_as_the_design_says() -> void:
	var t: Tuning = load("res://data/tuning.tres")
	assert_float(t.stun_time).is_equal(1.0)
	assert_float(t.grace_time).is_equal(1.5)
	assert_float(t.catch_grace).is_equal(0.1)
	assert_array(t.farmer_gap_min).is_equal([5.0, 4.5, 4.0, 3.5, 3.0])
	assert_array(t.farmer_gap_max).is_equal([7.0, 6.5, 6.0, 5.0, 4.5])
	assert_float(t.look_min).is_equal(1.2)
	assert_float(t.look_max).is_equal(1.8)
	assert_float(t.min_warning).is_equal(0.6)
	assert_float(t.dog_radius).is_equal(28.0)
	assert_float(t.bark_time).is_equal(0.6)
	assert_float(t.dog_rest).is_equal(4.0)
	assert_float(t.prize_respawn).is_equal(12.0)
