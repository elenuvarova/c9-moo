extends GdUnitTestSuite
## The careful bot (attract, --demo, soak) and the greedy one (attract demo):
## whole nights at 60 frames a second on seeds 1…30 with the default Tuning.

const DT := 1.0 / 60.0
const SEEDS := 30
const K := Liftable.Kind

## Played once for the whole suite: {"careful": [Run], "hero": [Run]}.
var _nights := {}


func before() -> void:
	_nights["careful"] = []
	_nights["hero"] = []
	for seed in range(1, SEEDS + 1):
		_nights["careful"].append(_play(UfoBot.new(), seed))
		_nights["hero"].append(_play(HeroBot.new(), seed))


static func _play(bot: UfoBot, seed_value: int) -> Run:
	var run := Run.new(Tuning.new(), seed_value)
	var guard := 0
	while not run.is_over and guard < 60 * 200:
		var input := bot.decide(run, DT)
		run.step(DT, input["move"], input["beam"])
		guard += 1
	return run


func _quiet_run() -> Run:
	var run := Run.new(Tuning.new(), 7)
	run.spawning = false
	run.liftables.clear()
	return run


func test_careful_bot_is_never_caught_and_brings_cows_home() -> void:
	for run: Run in _nights["careful"]:
		assert_int(run.times_caught).is_equal(0)
		assert_int(run.score).is_greater(0)


func test_bot_never_ends_a_night_by_idling() -> void:
	for run: Run in _nights["careful"]:
		assert_bool(run.is_over).is_true()
		assert_float(run.elapsed).is_greater_equal(run.tuning.run_time_cap - 0.02)
	for run: Run in _nights["hero"]:
		assert_float(run.elapsed).is_greater_equal(run.tuning.run_time_cap - 0.02)


func test_bot_taps_about_once_a_second_on_menus() -> void:
	var bot := UfoBot.new()
	var presses := 0
	var was := false
	for i in 300:
		var input := bot.decide(null, DT)
		assert_vector(input["move"]).is_equal(Vector2.ZERO)
		if input["beam"] and not was:
			presses += 1
		was = input["beam"]
	assert_int(presses).is_equal(5)


func test_bot_keeps_the_beam_off_while_a_window_is_lit() -> void:
	var run := _quiet_run()
	run.liftables.append(Liftable.make(K.COW, run.ufo_pos.x, run.tuning))
	run.farmer.state = Watcher.State.LAMP
	var input := UfoBot.new().decide(run, DT)
	assert_bool(input["beam"]).is_false()
	assert_vector(input["move"]).is_equal(Vector2.ZERO)


func test_bot_flies_to_a_cow_then_beams_it() -> void:
	var run := _quiet_run()
	run.liftables.append(Liftable.make(K.COW, run.ufo_pos.x + 40.0, run.tuning))
	var bot := UfoBot.new()
	var input := bot.decide(run, DT)
	assert_bool(input["beam"]).is_false()
	assert_float(input["move"].x).is_greater(0.0)
	run.ufo_pos.x += 39.0
	input = bot.decide(run, DT)
	assert_bool(input["beam"]).is_true()
	assert_vector(input["move"]).is_equal(Vector2.ZERO)


func test_bot_picks_the_cow_already_highest_up() -> void:
	var run := _quiet_run()
	var near := Liftable.make(K.COW, run.ufo_pos.x + 10.0, run.tuning)
	var high := Liftable.make(K.CALF, run.ufo_pos.x - 60.0, run.tuning)
	high.progress = 0.4
	run.liftables.append_array([near, high])
	assert_float(UfoBot.new().decide(run, DT)["move"].x).is_less(0.0)


func test_bot_leaves_cows_by_the_kennel_while_the_dog_sleeps() -> void:
	var run := _quiet_run()
	var t := run.tuning
	run.liftables.append(Liftable.make(K.DOG, t.dog_x, t))
	run.liftables.append(Liftable.make(K.COW, t.dog_x + 4.0, t))
	run.ufo_pos.x = t.dog_x + 4.0
	assert_bool(UfoBot.new().decide(run, DT)["beam"]).is_false()
	# The greedy bot does not care.
	assert_bool(HeroBot.new().decide(run, DT)["beam"]).is_true()


func test_bot_beams_cows_by_the_kennel_when_the_dog_has_wandered_off() -> void:
	var run := _quiet_run()
	var t := run.tuning
	# On the ground but away from the kennel: Run does not count this dog as asleep.
	run.liftables.append(Liftable.make(K.DOG, t.dog_x + 60.0, t))
	run.liftables.append(Liftable.make(K.COW, t.dog_x + 4.0, t))
	run.ufo_pos.x = t.dog_x + 4.0
	assert_bool(run.dog_asleep()).is_false()
	assert_bool(UfoBot.new().decide(run, DT)["beam"]).is_true()


func test_bot_never_chases_a_cow_it_cannot_reach() -> void:
	var run := _quiet_run()
	var t := run.tuning
	run.ufo_pos.x = t.ufo_max_x
	run.liftables.append(Liftable.make(K.COW, t.entry_x, t))
	run.liftables.append(Liftable.make(K.COW, t.ufo_max_x - 100.0, t))
	assert_float(UfoBot.new().decide(run, DT)["move"].x).is_less(0.0)


func test_hero_is_never_caught() -> void:
	for run: Run in _nights["hero"]:
		assert_int(run.times_caught).is_equal(0)


func test_hero_holds_through_the_lamp_and_lets_go_at_the_shadow() -> void:
	var run := _quiet_run()
	run.liftables.append(Liftable.make(K.COW, run.ufo_pos.x, run.tuning))
	var hero := HeroBot.new()
	run.farmer.state = Watcher.State.LAMP
	assert_bool(hero.decide(run, DT)["beam"]).is_true()
	run.farmer.state = Watcher.State.SHADOW
	assert_bool(hero.decide(run, DT)["beam"]).is_false()
	run.farmer.state = Watcher.State.SLEEP
	run.grandma.state = Watcher.State.LOOK
	assert_bool(hero.decide(run, DT)["beam"]).is_false()


func test_hero_goes_for_the_prize_cow_first() -> void:
	var run := _quiet_run()
	var t := run.tuning
	run.liftables.append(Liftable.make(K.COW, run.ufo_pos.x + 10.0, t))
	run.liftables.append(Liftable.make(K.PRIZE, t.prize_min_x, t))
	assert_float(HeroBot.new().decide(run, DT)["move"].x).is_less(0.0)


func test_hero_scores_double_under_a_lit_window() -> void:
	var lit := 0
	for run: Run in _nights["hero"]:
		for entry in run.haul:
			if entry["lit"]:
				lit += 1
	assert_int(lit).is_greater(0)


func test_hero_outscores_the_careful_bot() -> void:
	var careful := 0
	var hero := 0
	for i in SEEDS:
		careful += (_nights["careful"][i] as Run).score
		hero += (_nights["hero"][i] as Run).score
	assert_int(hero).is_greater(careful)


func test_the_reckless_bot_is_caught_exactly_once_and_then_plays_safe() -> void:
	for seed in range(1, 6):
		var run := _play(RecklessBot.new(), seed)
		assert_int(run.times_caught).is_equal(1)
		assert_bool(run.is_over).is_true()
		assert_int(run.lives).is_equal(Tuning.new().lives - 1)


func test_the_reckless_bot_can_wait_for_a_late_hour_before_it_is_caught() -> void:
	var caught_at := []
	for seed in range(1, 6):
		var bot := RecklessBot.new()
		bot.from_time = 72.0 # 04:00 of a 90 s night
		var run := Run.new(Tuning.new(), seed)
		run.caught.connect(func(_who: StringName, _p: int, _k: int) -> void: caught_at.append(run.elapsed))
		while not run.is_over:
			var input := bot.decide(run)
			run.step(1.0 / 60.0, input["move"], input["beam"])
		# The beam is only on when there is something to lift, so a late look
		# can pass with it off: at most one catch, never before 72 s.
		assert_int(run.times_caught).is_less_equal(1)
	assert_array(caught_at).is_not_empty()
	for t in caught_at:
		assert_float(t).is_greater_equal(72.0)
