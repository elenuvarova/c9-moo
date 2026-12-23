extends GdUnitTestSuite
## A short monkey run in the normal suite; tools/soak.sh --monkey plays more.


func after_test() -> void:
	get_tree().paused = false


func _monkey(seed_value := 1) -> Monkey:
	var monkey: Monkey = auto_free(Monkey.new())
	monkey.seed_value = seed_value
	monkey.cycles = 3
	monkey.file_prefix = "user://test_monkey"
	monkey.quit_when_done = false
	add_child(monkey)
	return monkey


func test_random_senseless_input_breaks_no_rule() -> void:
	for seed_value in [101, 102]:
		var monkey := _monkey(seed_value)
		await assert_signal(monkey).wait_until(120000).is_emitted("finished")
		assert_str(monkey.problem).override_failure_message("seed %d: %s" % [seed_value, monkey.problem]).is_empty()
		assert_int(monkey.cycles_done).is_equal(3)


func test_the_monkey_notices_lives_that_come_back() -> void:
	var monkey := _monkey()
	monkey.main.flow.start_play()
	monkey.call("_check_run")
	monkey.main.arena.run.lives = 2
	monkey.main.arena.run.farmer.state = Watcher.State.ANGRY # a catch
	monkey.call("_check_run")
	monkey.main.arena.run.lives = 3
	monkey.call("_check_run")
	assert_str(monkey.problem).is_equal("lives went from 2 to 3")
	monkey.call("_finish")


func test_the_monkey_notices_a_look_that_came_too_soon() -> void:
	# The promise of the game: a shadow shows for at least min_warning before any look.
	var monkey := _monkey()
	monkey.main.flow.start_play()
	var run: Run = monkey.main.arena.run
	monkey.call("_check_run")
	run.farmer.state = Watcher.State.SHADOW
	monkey.call("_check_run")
	run.elapsed += 0.3
	run.farmer.state = Watcher.State.LOOK
	monkey.call("_check_run")
	assert_str(monkey.problem).is_equal("farmer looked 0.30 s after the shadow")
	monkey.call("_finish")


func test_the_monkey_notices_a_beam_that_flashes_too_fast() -> void:
	var monkey := _monkey()
	monkey.main.flow.start_play()
	var run: Run = monkey.main.arena.run
	run.beam.on = true
	monkey.call("_check_run")
	run.beam.on = false
	run.elapsed += 0.1
	monkey.call("_check_run")
	run.beam.on = true
	run.elapsed += 0.1
	monkey.call("_check_run")
	assert_str(monkey.problem).is_equal("the beam relit after 0.10 s")
	monkey.call("_finish")


func test_the_monkey_notices_a_life_lost_with_nobody_at_a_window() -> void:
	var monkey := _monkey()
	monkey.main.flow.start_play()
	monkey.call("_check_run")
	monkey.main.arena.run.lives = 2
	monkey.call("_check_run")
	assert_str(monkey.problem).is_equal("a life went with nobody at a window")
	monkey.call("_finish")


func test_the_monkey_notices_a_saucer_off_the_field() -> void:
	var monkey := _monkey()
	monkey.main.flow.start_play()
	monkey.main.arena.run.ufo_pos.x = 400.0
	monkey.call("_check_run")
	assert_str(monkey.problem).starts_with("the saucer is off the field")
	monkey.call("_finish")


func test_the_same_seed_plays_the_same_input() -> void:
	var a := MonkeyBot.new(5)
	var b := MonkeyBot.new(5)
	for i in 2000:
		assert_dict(a.decide(null, 1.0 / 60.0)).is_equal(b.decide(null, 1.0 / 60.0))
