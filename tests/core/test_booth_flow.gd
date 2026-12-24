extends GdUnitTestSuite
## Pure state-machine tests for the booth screens.

const DT := 1.0 / 60.0


func _flow() -> BoothFlow:
	return BoothFlow.new(Tuning.new(), ScoreTable.new())


func _flow_input(pressed := false, move := Vector2.ZERO) -> Dictionary:
	return {"move": move, "beam": pressed}


func _start(flow: BoothFlow) -> void:
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	flow.tick(DT, _flow_input())


func test_starts_on_attract_and_button_starts_play() -> void:
	var flow := _flow()
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_start(flow)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_button_held_on_entry_does_not_start_play() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_idle_run_returns_directly_to_attract() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"idle", 100)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_other_run_end_shows_result_then_board_when_not_qualifying() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"no_lives", 100)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_result_button_is_locked_then_skips_to_name_for_a_qualifying_score() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(0.5, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(DT, _flow_input())
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)


func test_name_confirmation_emits_and_moves_to_board() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append([name, score]))
	flow.tick(0.6, _flow_input()) # a new screen takes the button once it has rested
	for i in 3: # the button walks the three letters, then saves
		flow.tick(DT, _flow_input())
		flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_array(confirmed).is_equal([["AAA", 50]])


func test_result_and_board_auto_advance_after_six_seconds() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_name_timeout_saves_the_letters_on_screen() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append([name, score]))
	flow.tick(15.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_array(confirmed).is_equal([["AAA", 50]])


func test_a_stick_held_in_one_direction_does_not_keep_the_name_screen_forever() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	for dir in [Vector2.RIGHT, Vector2.UP]:
		for i in int(16.0 / DT):
			flow.tick(DT, _flow_input(false, dir))
			if flow.screen != BoothFlow.Screen.NAME:
				break
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_name_screen_counts_down_to_the_automatic_save() -> void:
	var flow := _flow()
	assert_int(flow.name_seconds_left()).is_equal(0)
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.name_seconds_left()).is_equal(15)
	flow.tick(10.5, _flow_input())
	assert_int(flow.name_seconds_left()).is_equal(5)
	# Any arrow starts the count again.
	flow.tick(DT, _flow_input(false, Vector2.UP))
	assert_int(flow.name_seconds_left()).is_equal(15)


func _name_screen() -> BoothFlow:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	return flow


func test_a_trembling_stick_does_not_hold_the_name_screen() -> void:
	# A worn stick never rests: it reports slightly different values every frame.
	for rest: Vector2 in [Vector2(0.0, 0.9), Vector2(0.9, 0.0), Vector2(0.35, 0.0), Vector2(0.0, -0.35)]:
		var flow := _name_screen()
		for i in int(16.0 / DT):
			flow.tick(DT, _flow_input(false, rest + Vector2(0.04 * sin(i), 0.04 * cos(i * 1.7))))
		assert_int(flow.screen).override_failure_message("held by a stick trembling at %s" % rest).is_not_equal(BoothFlow.Screen.NAME)


func test_no_name_screen_stays_open_longer_than_a_minute() -> void:
	# A faulty stick that flickers between up and rest looks like a player for ever.
	var flow := _name_screen()
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append(score))
	var frames := 0
	while flow.screen == BoothFlow.Screen.NAME and frames < int(120.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2.UP if frames % 20 < 10 else Vector2.ZERO))
		frames += 1
	assert_float(frames * DT).is_between(59.0, 60.5)
	assert_array(confirmed).is_equal([50])


func test_a_stick_held_through_the_report_does_not_save_the_name_on_one_press() -> void:
	# Still flying left as the night ends: the held stick is not a push on the name screen.
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"dawn", 300)
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append(name))
	for i in int(2.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2.LEFT))
	flow.tick(DT, _flow_input(true, Vector2.LEFT))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	for i in int(1.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2.LEFT))
	assert_int(flow.picker.slot).is_equal(0)
	flow.tick(DT, _flow_input(true, Vector2.LEFT))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.picker.slot).is_equal(1)
	assert_array(confirmed).is_empty()


func test_choosing_letters_keeps_the_name_screen_open() -> void:
	var flow := _name_screen()
	for i in int(40.0 / DT): # one arrow press a second for 40 s
		flow.tick(DT, _flow_input(false, Vector2.UP if i % 60 < 10 else Vector2.ZERO))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)


func test_the_countdown_shows_the_minute_running_out() -> void:
	var flow := _name_screen()
	for i in int(57.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2.UP if i % 20 < 10 else Vector2.ZERO))
	assert_int(flow.name_seconds_left()).is_equal(3)

func _flow_with_score() -> BoothFlow:
	var table := ScoreTable.new()
	table.submit("ELE", 31, 100)
	return BoothFlow.new(Tuning.new(), table)


func _attract_at(flow: BoothFlow, seconds: float) -> bool:
	flow.screen_time = 0.0
	flow.tick(seconds, _flow_input())
	return flow.attract_board_visible()


func _phase_at(flow: BoothFlow, seconds: float) -> BoothFlow.AttractPhase:
	flow.screen_time = 0.0
	flow.tick(seconds, _flow_input())
	return flow.attract_phase()


func test_attract_cycles_title_seven_demo_eight_board_five() -> void:
	var flow := _flow_with_score()
	assert_int(_phase_at(flow, 0.0)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 6.9)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 7.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 14.9)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.BOARD)
	assert_int(_phase_at(flow, 19.9)).is_equal(BoothFlow.AttractPhase.BOARD)
	assert_int(_phase_at(flow, 20.1)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 27.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_bool(_attract_at(flow, 15.1)).is_true()
	assert_bool(_attract_at(flow, 7.1)).is_false()


func test_attract_never_shows_an_empty_board() -> void:
	var flow := _flow()
	assert_bool(_attract_at(flow, 15.1)).is_false()
	# Without a board the cycle is title and demo only.
	assert_int(_phase_at(flow, 7.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 22.1)).is_equal(BoothFlow.AttractPhase.DEMO)


func test_attract_board_is_off_when_the_board_has_its_own_window() -> void:
	var flow := _flow_with_score()
	flow.inline_board = false
	assert_bool(_attract_at(flow, 15.1)).is_false()
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.TITLE)


func test_attract_board_is_only_for_attract() -> void:
	var flow := _flow_with_score()
	_start(flow)
	flow.tick(7.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(flow.attract_board_visible()).is_false()


func test_button_starts_play_while_the_attract_board_is_showing() -> void:
	var flow := _flow_with_score()
	flow.tick(16.0, _flow_input())
	assert_bool(flow.attract_board_visible()).is_true()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_attract_board_waits_for_todays_first_score() -> void:
	# scores.json keeps yesterday's rows; a new booth day must not show an empty board.
	var flow := _flow_with_score() # one row at unix time 100
	flow.tick(16.0, _flow_input())
	assert_bool(flow.attract_board_visible(1000)).is_false()
	assert_bool(flow.attract_board_visible(50)).is_true()


func test_result_takes_the_button_only_after_its_lock() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	assert_bool(flow.result_takes_press()).is_false()
	flow.tick(1.05, _flow_input())
	assert_bool(flow.result_takes_press()).is_true()


## Mashes the button for `seconds`: a press every 0.2 s, held 0.1 s.
func _mash(flow: BoothFlow, seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.001:
		flow.tick(0.1, _flow_input(true))
		flow.tick(0.1, _flow_input())
		t += 0.2


func _to_result(flow: BoothFlow, score := 50) -> void:
	_start(flow)
	flow.run_finished(score, &"no_lives", 100)


func test_mashing_does_not_skip_the_result_before_its_time() -> void:
	var flow := _flow()
	_to_result(flow)
	_mash(flow, 5.8)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	assert_bool(flow.result_takes_press()).is_false()


func test_mashing_does_not_walk_the_name_letters() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(6.1, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	_mash(flow, 4.0)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.picker.slot).is_equal(0)


func test_mashing_presses_do_not_restart_the_name_countdown() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(6.1, _flow_input())
	_mash(flow, 4.0)
	assert_int(flow.name_seconds_left()).is_equal(11)


func test_mashing_does_not_leave_the_board_or_start_a_run() -> void:
	var flow := _flow()
	_to_result(flow, 0)
	flow.tick(6.1, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	_mash(flow, 5.8)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	_mash(flow, 0.4) # board times out to attract
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_mash(flow, 3.0)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_a_rested_button_works_on_every_screen() -> void:
	var flow := _flow()
	_to_result(flow)
	_mash(flow, 2.0)
	flow.tick(0.6, _flow_input())
	assert_bool(flow.result_takes_press()).is_true()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.picker.slot).is_equal(1)
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_a_held_button_is_not_rest() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(DT, _flow_input(true))
	flow.tick(2.0, _flow_input(true))
	assert_bool(flow.result_takes_press()).is_false()
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)


func test_left_and_right_on_the_title_pick_a_pilot_one_push_at_a_time() -> void:
	var flow := _flow()
	assert_str(String(flow.pilot)).is_equal("green")
	for i in 30: # holding right moves one pilot, not one per frame
		flow.tick(DT, _flow_input(false, Vector2.RIGHT))
	assert_str(String(flow.pilot)).is_equal("cyclops")
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(false, Vector2.RIGHT))
	assert_str(String(flow.pilot)).is_equal("grey")
	flow.tick(DT, _flow_input())
	for i in 3:
		flow.tick(DT, _flow_input(false, Vector2.LEFT))
		flow.tick(DT, _flow_input())
	assert_str(String(flow.pilot)).is_equal("jelly")
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_up_and_down_do_not_change_the_pilot() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input(false, Vector2.UP))
	flow.tick(DT, _flow_input(false, Vector2.DOWN))
	assert_str(String(flow.pilot)).is_equal("green")


func test_picking_a_pilot_brings_the_title_back() -> void:
	var flow := _flow()
	var tuning := Tuning.new()
	flow.tick(tuning.attract_title_time + 1.0, _flow_input())
	assert_int(flow.attract_phase()).is_equal(BoothFlow.AttractPhase.DEMO)
	flow.tick(DT, _flow_input(false, Vector2.RIGHT))
	assert_int(flow.attract_phase()).is_equal(BoothFlow.AttractPhase.TITLE)


func test_a_stick_trembling_at_half_its_travel_is_one_push_and_the_title_moves_on() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input())
	var changes := 0
	var last := flow.pilot
	# A worn stick resting near half its travel: a little under or over, frame after frame.
	for i in 600: # ten seconds, longer than the title stays
		flow.tick(DT, _flow_input(false, Vector2(0.45 if i % 2 == 0 else 0.55, 0.0)))
		changes += int(flow.pilot != last)
		last = flow.pilot
	assert_int(changes).is_equal(1)
	assert_int(flow.attract_phase()).is_equal(BoothFlow.AttractPhase.DEMO)


func test_a_stick_counts_as_let_go_only_near_its_centre() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(false, Vector2(1.0, 0.0)))
	assert_str(String(flow.pilot)).is_equal("cyclops")
	flow.tick(DT, _flow_input(false, Vector2(0.3, 0.0))) # eased off, not let go
	flow.tick(DT, _flow_input(false, Vector2(1.0, 0.0)))
	assert_str(String(flow.pilot)).is_equal("cyclops")
	flow.tick(DT, _flow_input(false, Vector2(0.1, 0.0))) # let go
	flow.tick(DT, _flow_input(false, Vector2(1.0, 0.0)))
	assert_str(String(flow.pilot)).is_equal("grey")


func test_the_pilot_stays_for_the_night_and_the_next_player() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input(false, Vector2.LEFT))
	_start(flow)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	flow.tick(DT, _flow_input(false, Vector2.RIGHT)) # steering the saucer picks no pilot
	assert_str(String(flow.pilot)).is_equal("jelly")
	flow.run_finished(0, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_str(String(flow.pilot)).is_equal("jelly")


func test_a_stick_already_held_when_the_title_comes_back_picks_nothing() -> void:
	var flow := _flow()
	_start(flow)
	flow.tick(DT, _flow_input(false, Vector2.RIGHT))
	flow.run_finished(0, &"idle", 100)
	flow.tick(DT, _flow_input(false, Vector2.RIGHT))
	assert_str(String(flow.pilot)).is_equal("green")


## Somebody walked away from a night that had points: they, or whoever steps up
## next, see what it brought; nobody at the controls means no name is saved.
func test_an_abandoned_night_with_points_shows_its_report_and_then_the_title() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(11, &"idle", 100)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_a_press_on_an_abandoned_nights_report_still_gives_the_name() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(11, &"idle", 100)
	flow.tick(1.1, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)


func test_the_name_screen_knows_the_place_it_is_for() -> void:
	var table := ScoreTable.new()
	for score in [90, 50, 50, 10]:
		table.submit("ABC", score, 200)
	table.submit("OLD", 500, 20) # yesterday's
	var flow := BoothFlow.new(Tuning.new(), table)
	for want in [[95, 1], [50, 4], [5, 5]]:
		_start(flow)
		flow.run_finished(want[0], &"dawn", 100)
		flow.tick(6.1, _flow_input())
		assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
		assert_int(flow.place).is_equal(want[1])
		flow.to_attract()


func test_the_board_says_when_it_takes_the_button() -> void:
	var flow := _flow()
	_start(flow)
	assert_bool(flow.board_takes_press()).is_false()
	flow.run_finished(0, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_bool(flow.board_takes_press()).is_false()
	flow.tick(0.6, _flow_input())
	assert_bool(flow.board_takes_press()).is_true()


func test_a_report_that_is_up_at_midnight_counts_for_the_new_day() -> void:
	var table := ScoreTable.new()
	for i in 10:
		table.submit("ABC", 50, 200)
	var flow := BoothFlow.new(Tuning.new(), table)
	_start(flow)
	flow.run_finished(5, &"dawn", 100)
	flow.set_today(1000) # midnight
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.place).is_equal(1)


func test_a_passer_by_who_presses_once_on_an_abandoned_report_leaves_no_name() -> void:
	var saved := []
	var flow := _flow()
	flow.name_confirmed.connect(func(name: String, _score: int) -> void: saved.append(name))
	_start(flow)
	flow.run_finished(11, &"idle", 100)
	flow.tick(1.1, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	for i in 100:
		if flow.screen == BoothFlow.Screen.NAME:
			flow.tick(1.0, _flow_input())
	assert_array(saved).is_empty()
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_somebody_who_starts_a_name_on_an_abandoned_report_keeps_it() -> void:
	var saved := []
	var flow := _flow()
	flow.name_confirmed.connect(func(name: String, _score: int) -> void: saved.append(name))
	_start(flow)
	flow.run_finished(11, &"idle", 100)
	flow.tick(1.1, _flow_input())
	flow.tick(DT, _flow_input(true))
	flow.tick(DT, _flow_input(false, Vector2.UP))
	for i in 100:
		if flow.screen == BoothFlow.Screen.NAME:
			flow.tick(1.0, _flow_input())
	assert_array(saved).is_equal(["BAA"])


func test_an_abandoned_report_says_it_will_not_be_saved_until_someone_types() -> void:
	for cause: StringName in [&"idle", &"dawn"]:
		var flow := _flow()
		flow.start_play()
		flow.run_finished(11, cause, 100)
		flow.tick(1.0, {"move": Vector2.ZERO, "beam": false})
		flow.tick(DT, {"move": Vector2.ZERO, "beam": true})
		flow.tick(DT, {"move": Vector2.ZERO, "beam": false})
		assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
		assert_bool(flow.name_will_save()).override_failure_message(cause).is_equal(cause != &"idle")
		flow.tick(DT, {"move": Vector2.UP, "beam": false})
		assert_bool(flow.name_will_save()).is_true()
