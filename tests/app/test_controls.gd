extends GdUnitTestSuite
## Arrows, WASD and a gamepad move; space, enter, Z and pad A hold the beam.


func before_test() -> void:
	Controls.ensure()
	Controls._down_since.clear()
	Controls._stuck.clear()
	Controls._push_since.clear()
	Controls._push_stuck.clear()
	Controls._let_go_since.clear()


func test_all_actions_exist() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"beam"]:
		assert_bool(InputMap.has_action(action)).override_failure_message(str(action)).is_true()


func _has_key(action: StringName, key: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == key:
			return true
	return false


func test_arrows_and_wasd_move() -> void:
	assert_bool(_has_key(&"move_left", KEY_LEFT)).is_true()
	assert_bool(_has_key(&"move_left", KEY_A)).is_true()
	assert_bool(_has_key(&"move_up", KEY_UP)).is_true()
	assert_bool(_has_key(&"move_up", KEY_W)).is_true()


func test_beam_keys() -> void:
	for key in [KEY_SPACE, KEY_ENTER, KEY_Z]:
		assert_bool(_has_key(&"beam", key)).override_failure_message(str(key)).is_true()


func test_gamepad_a_beams() -> void:
	var found := false
	for e in InputMap.action_get_events(&"beam"):
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
			found = true
	assert_bool(found).is_true()


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"beam").size()
	Controls.ensure()
	assert_int(InputMap.action_get_events(&"beam").size()).is_equal(before)


func _pad_button(device: int, button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = pressed
	return e


func _key(key: Key, pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = pressed
	return e


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Two frames later a press is no longer "just pressed".
func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_any_gamepad_beams_not_only_the_first() -> void:
	# A second pad, or an arcade encoder behind a "phantom" device 0, must still play.
	for device in [0, 1, 3]:
		assert_bool(InputMap.event_is_action(_pad_button(device, JOY_BUTTON_A, true), &"beam")) \
			.override_failure_message("device %d" % device).is_true()


func test_any_gamepad_moves() -> void:
	for device in [0, 1, 3]:
		var stick := InputEventJoypadMotion.new()
		stick.device = device
		stick.axis = JOY_AXIS_LEFT_X
		stick.axis_value = -1.0
		assert_bool(InputMap.event_is_action(stick, &"move_left")).override_failure_message("stick %d" % device).is_true()
		assert_bool(InputMap.event_is_action(_pad_button(device, JOY_BUTTON_DPAD_UP, true), &"move_up")) \
			.override_failure_message("d-pad %d" % device).is_true()


func test_every_face_and_shoulder_button_beams() -> void:
	# Whichever input the big booth button is wired to.
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START]:
		assert_bool(InputMap.event_is_action(_pad_button(0, button, true), &"beam")) \
			.override_failure_message("button %d" % button).is_true()


func test_a_button_resting_on_a_waiting_screen_stops_counting_and_blocks_nobody() -> void:
	# A second gamepad lies face down on the table all day.
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, true))
	await _frames()
	assert_bool(Controls.read(1000)["beam"]).is_true()
	assert_bool(Controls.read(1000 + Controls.STUCK_MSEC - 1)["beam"]).is_true()
	assert_bool(Controls.read(1000 + Controls.STUCK_MSEC)["beam"]).is_false()
	_send(_key(KEY_SPACE, true))
	assert_bool(Controls.read(20000)["beam"]).is_true()
	_send(_key(KEY_SPACE, false))
	await _frames()
	assert_bool(Controls.read(20100)["beam"]).is_false()
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.read(20200)
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, true)) # picked up again
	assert_bool(Controls.read(20300)["beam"]).is_true()
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.read(20400)


func test_a_resting_button_is_given_up_on_after_eight_seconds() -> void:
	# The number itself: long enough for a visitor who leans on the button while reading the
	# board, short enough that the booth is not blocked for the next one.
	_send(_key(KEY_SPACE, true))
	await _frames()
	Controls.read(0)
	var at_seven: bool = Controls.read(7000)["beam"]
	var at_nine: bool = Controls.read(9000)["beam"]
	_send(_key(KEY_SPACE, false))
	Controls.read(9100)
	assert_bool(at_seven).is_true()
	assert_bool(at_nine).is_false()


func test_holding_the_beam_all_night_is_playing() -> void:
	# In Moo holding the button is the game: nothing held during a night is stuck.
	_send(_key(KEY_SPACE, true))
	await _frames()
	for msec in range(0, 150000, 500):
		assert_bool(Controls.read(msec, true)["beam"]).override_failure_message("let go at %d ms" % msec).is_true()
	_send(_key(KEY_SPACE, false))
	Controls.read(150000, true)


func test_a_button_stuck_before_the_night_stays_ignored_through_it() -> void:
	_send(_pad_button(2, JOY_BUTTON_B, true))
	await _frames()
	Controls.read(0)
	assert_bool(Controls.read(Controls.STUCK_MSEC)["beam"]).is_false()
	for msec in range(Controls.STUCK_MSEC, Controls.STUCK_MSEC + 90000, 1000):
		assert_bool(Controls.read(msec, true)["beam"]).override_failure_message("heard at %d ms" % msec).is_false()
	# The player's own key lights the beam and lets it go.
	_send(_key(KEY_Z, true))
	assert_bool(Controls.read(100000, true)["beam"]).is_true()
	_send(_key(KEY_Z, false))
	await _frames()
	assert_bool(Controls.read(100100, true)["beam"]).is_false()
	_send(_pad_button(2, JOY_BUTTON_B, false))
	Controls.read(100200)


func test_a_button_held_from_the_night_into_the_report_has_eight_seconds_from_there() -> void:
	_send(_key(KEY_SPACE, true))
	await _frames()
	for msec in range(0, 60001, 1000):
		Controls.read(msec, true)
	assert_bool(Controls.read(60000 + Controls.STUCK_MSEC - 1)["beam"]).is_true()
	assert_bool(Controls.read(60000 + Controls.STUCK_MSEC)["beam"]).is_false()
	_send(_key(KEY_SPACE, false))
	Controls.read(70000)


func test_a_tap_shorter_than_a_frame_still_counts() -> void:
	await _frames()
	_send(_key(KEY_SPACE, true))
	_send(_key(KEY_SPACE, false))
	assert_bool(Controls.read(0)["beam"]).is_true()
	await _frames()
	assert_bool(Controls.read(100)["beam"]).is_false()


func test_a_flick_of_an_arrow_shorter_than_a_frame_still_counts() -> void:
	await _frames()
	_send(_key(KEY_LEFT, true))
	_send(_key(KEY_LEFT, false))
	assert_float(Controls.read(0)["move"].x).is_less(-0.5)
	await _frames()
	assert_float(Controls.read(100)["move"].x).is_equal(0.0)


func test_losing_focus_lets_go_of_the_keyboard() -> void:
	# The key-up goes to the window that took the focus, so the beam would stay lit.
	_send(_key(KEY_SPACE, true))
	_send(_key(KEY_RIGHT, true))
	await _frames()
	Controls.release_keys()
	var input := Controls.read(0, true)
	assert_bool(input["beam"]).is_false()
	assert_float(input["move"].x).is_equal(0.0)
	_send(_key(KEY_SPACE, false))
	_send(_key(KEY_RIGHT, false))
	Controls.read(100)


func test_losing_focus_keeps_what_a_gamepad_holds() -> void:
	# Gamepads are heard without focus: their key-up still arrives.
	_send(_pad_button(0, JOY_BUTTON_DPAD_RIGHT, true))
	_send(_pad_button(0, JOY_BUTTON_A, true))
	await _frames()
	Controls.release_keys()
	var input := Controls.read(0, true)
	assert_float(input["move"].x).is_greater(0.5)
	assert_bool(input["beam"]).is_true()
	_send(_pad_button(0, JOY_BUTTON_DPAD_RIGHT, false))
	_send(_pad_button(0, JOY_BUTTON_A, false))
	Controls.read(100)


func test_the_arena_alone_reads_its_controls_as_a_night() -> void:
	_send(_key(KEY_SPACE, true))
	await _frames()
	Controls.read(0)
	assert_bool(Controls.read(Controls.STUCK_MSEC)["beam"]).is_false()
	_send(_key(KEY_SPACE, false))
	Controls.read(Controls.STUCK_MSEC + 1)
	_send(_key(KEY_SPACE, true))
	assert_bool(Controls.read_night()["beam"]).is_true()
	_send(_key(KEY_SPACE, false))
	Controls.read_night()


func _stick(device: int, x: float, y := 0.0) -> void:
	for pair: Array in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.device = device
		e.axis = pair[0]
		e.axis_value = pair[1]
		_send(e)


func test_a_spare_pad_lying_on_its_stick_neither_flies_the_saucer_nor_cancels_the_player() -> void:
	_stick(3, 1.0)
	await _frames()
	var first: Vector2 = Controls.read(0)["move"]
	var later: Vector2 = Controls.read(Controls.STUCK_MSEC)["move"]
	# The player's own keys fly both ways, for as long as they are held.
	_send(_key(KEY_LEFT, true))
	await _frames()
	var left: Vector2 = Controls.read(Controls.STUCK_MSEC + 100)["move"]
	_send(_key(KEY_LEFT, false))
	await _frames()
	# It stays ignored through a night, and is heard again once let go and pushed anew.
	var in_night: Vector2 = Controls.read(Controls.STUCK_MSEC + 60000, true)["move"]
	_stick(3, 0.0)
	await _frames()
	Controls.read(Controls.STUCK_MSEC + 61000)
	_stick(3, 1.0)
	var anew: Vector2 = Controls.read(Controls.STUCK_MSEC + 61100)["move"]
	_stick(3, 0.0)
	await _frames()
	Controls.read(Controls.STUCK_MSEC + 62000)
	assert_float(first.x).is_greater(0.5)
	assert_float(later.x).is_equal(0.0)
	assert_float(left.x).is_less(-0.5)
	assert_float(in_night.x).is_equal(0.0)
	assert_float(anew.x).is_greater(0.5)


func test_a_stick_held_all_through_a_night_is_a_player() -> void:
	_stick(0, -1.0)
	await _frames()
	var heard := true
	for msec in range(0, 60000, 1000):
		heard = heard and Controls.read(msec, true)["move"].x < -0.5
	_stick(0, 0.0)
	await _frames()
	Controls.read(61000)
	assert_bool(heard).is_true()


func test_a_second_pad_plays_while_the_first_lies_on_its_stick() -> void:
	_stick(0, 1.0)
	await _frames()
	Controls.read(0)
	Controls.read(Controls.STUCK_MSEC)
	_stick(1, -1.0)
	await _frames()
	var move: Vector2 = Controls.read(Controls.STUCK_MSEC + 100)["move"]
	_stick(0, 0.0)
	_stick(1, 0.0)
	await _frames()
	Controls.read(Controls.STUCK_MSEC + 1000)
	assert_float(move.x).is_less(-0.5)


func test_a_stick_that_changes_direction_is_not_stuck() -> void:
	# Choosing letters for a long time: up, down, up.
	var heard := true
	for i in 30:
		_stick(0, 0.0, -1.0 if i % 2 == 0 else 1.0)
		heard = heard and Controls.read(i * 1000)["move"].y != 0.0
	_stick(0, 0.0)
	await _frames()
	Controls.read(31000)
	assert_bool(heard).is_true()



func test_a_worn_stick_trembling_where_a_push_begins_picks_one_pilot() -> void:
	# The real path: the stick's own readings, through the controls, into the title.
	# 0.62 and 0.68 of the travel are just under and just over where a push begins to count.
	var flow := BoothFlow.new(Tuning.new(), ScoreTable.new())
	flow.tick(1.0 / 60.0, {"move": Vector2.ZERO, "beam": false})
	var changes := 0
	var last := flow.pilot
	for i in 420: # seven seconds: a stick that leans longer than eight is ignored anyway
		_stick(0, 0.62 if i % 2 == 0 else 0.68)
		flow.tick(1.0 / 60.0, Controls.read(i * 1000 / 60))
		changes += int(flow.pilot != last)
		last = flow.pilot
	_stick(0, 0.0)
	await _frames()
	assert_int(changes).is_equal(1)


func _click(pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	return e


func test_a_click_is_the_button() -> void:
	# On the website the mouse closes the loading page, so it must go on working.
	_send(_click(true))
	await _frames()
	assert_bool(Controls.read(0, true)["beam"]).is_true()
	_send(_click(false))
	await _frames()
	assert_bool(Controls.read(100, true)["beam"]).is_false()


func test_a_mouse_button_resting_on_a_waiting_screen_stops_counting() -> void:
	_send(_click(true))
	await _frames()
	Controls.read(0)
	assert_bool(Controls.read(Controls.STUCK_MSEC)["beam"]).is_false()
	_send(_click(false))
	Controls.read(Controls.STUCK_MSEC + 1)


func test_losing_focus_lets_go_of_the_mouse() -> void:
	_send(_click(true))
	await _frames()
	Controls.release_keys()
	assert_bool(Controls.read(0, true)["beam"]).is_false()
	_send(_click(false))
	Controls.read(100)


func test_a_finger_is_not_a_mouse() -> void:
	# The page's own pad turns fingers into keys; a second press from the same finger would double it.
	assert_bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch")).is_false()


func test_a_pad_leaning_a_little_is_given_up_on_like_one_lying_on_its_stick() -> void:
	# Just past the dead zone the saucer already flies at full speed, so a worn or
	# leaning stick there spoils every night as surely as one pushed all the way.
	for lean: float in [0.35, 0.45, -0.4]:
		before_test()
		_stick(2, lean)
		await _frames()
		var first: Vector2 = Controls.read(0)["move"]
		var later: Vector2 = Controls.read(Controls.STUCK_MSEC)["move"]
		_stick(2, 0.0)
		await _frames()
		Controls.read(Controls.STUCK_MSEC + 1000)
		assert_float(first.x).override_failure_message("lean %s" % lean).is_not_equal(0.0)
		assert_float(later.x).override_failure_message("lean %s" % lean).is_equal(0.0)


func test_a_stick_pushed_up_or_down_does_not_fly_sideways() -> void:
	# Nobody pushes a stick perfectly straight; the saucer flies at full speed whatever the size of the push.
	for push: Vector2 in [Vector2(0.05, -1.0), Vector2(-0.2, 0.9), Vector2(0.28, 0.8)]:
		_stick(0, push.x, push.y)
		await _frames()
		var move: Vector2 = Controls.read(0)["move"]
		_stick(0, 0.0)
		await _frames()
		Controls.read(1)
		assert_float(move.x).override_failure_message(str(push)).is_equal(0.0)
		assert_float(absf(move.y)).override_failure_message(str(push)).is_greater(0.5)


func test_a_diagonal_push_still_goes_both_ways() -> void:
	_stick(0, 0.7, -0.7)
	await _frames()
	var move: Vector2 = Controls.read(0)["move"]
	_stick(0, 0.0)
	await _frames()
	Controls.read(1)
	assert_float(move.x).is_greater(0.5)
	assert_float(move.y).is_less(-0.5)


func test_a_click_after_focus_was_lost_on_a_stuck_mouse_counts() -> void:
	_send(_click(true))
	await _frames()
	Controls.read(0)
	assert_bool(Controls.read(Controls.STUCK_MSEC)["beam"]).is_false()
	Controls.release_keys()
	_send(_click(true)) # the button-up went to the other window
	await _frames()
	assert_bool(Controls.read(Controls.STUCK_MSEC + 1000)["beam"]).is_true()
	_send(_click(false))
	Controls.read(Controls.STUCK_MSEC + 1001)


## A pad whose stick rests at `lean`, given up on while the title waited.
func _worn(lean: float) -> void:
	_stick(0, lean)
	await _frames()
	Controls.read(0)
	Controls.read(Controls.STUCK_MSEC)


func _dpad(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = button
	e.pressed = down
	_send(e)


func test_a_pad_with_a_worn_stick_still_flies_by_its_dpad() -> void:
	await _worn(0.35)
	var t := Controls.STUCK_MSEC + 100
	assert_float(Controls.read(t, true)["move"].x).is_equal(0.0)
	for way: Array in [[JOY_BUTTON_DPAD_LEFT, -1.0], [JOY_BUTTON_DPAD_RIGHT, 1.0]]:
		_dpad(way[0], true)
		await _frames()
		assert_float(Controls.read(t, true)["move"].x).is_equal(way[1])
		_dpad(way[0], false)
		await _frames()
		assert_float(Controls.read(t, true)["move"].x).is_equal(0.0)
	_stick(0, 0.0)
	await _frames()


func test_a_worn_stick_pushed_on_purpose_still_flies_and_rests_again() -> void:
	await _worn(0.35)
	var t := Controls.STUCK_MSEC + 100
	for push: Vector2 in [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.35, -1.0)]:
		# On its way over it passes the middle; that is not letting go.
		_stick(0, 0.0)
		await _frames()
		Controls.read(t + 16, true)
		_stick(0, push.x, push.y)
		await _frames()
		var move: Vector2 = Controls.read(t + 32, true)["move"]
		if push.y == 0.0:
			assert_float(signf(move.x)).override_failure_message(str(push)).is_equal(push.x)
		else:
			assert_float(move.x).override_failure_message(str(push)).is_equal(0.0)
			assert_float(move.y).override_failure_message(str(push)).is_less(-0.5)
		_stick(0, 0.35)
		await _frames()
		assert_float(Controls.read(t + 48, true)["move"].x).override_failure_message("back from %s" % push).is_equal(0.0)
		t += 1000
	_stick(0, 0.0)
	await _frames()


func test_a_stick_let_go_for_a_moment_counts_again() -> void:
	await _worn(1.0)
	var t := Controls.STUCK_MSEC + 100
	_stick(0, 0.0)
	await _frames()
	Controls.read(t)
	Controls.read(t + Controls.LET_GO_MSEC)
	_stick(0, 1.0)
	await _frames()
	assert_float(Controls.read(t + Controls.LET_GO_MSEC + 16)["move"].x).is_greater(0.5)
	_stick(0, 0.0)
	await _frames()


func test_a_stick_trembling_at_the_edge_of_its_dead_zone_is_given_up_on() -> void:
	# x lies on its side and y trembles, then x itself trembles.
	for both: Array in [[Vector2(1.0, 0.29), Vector2(1.0, 0.31)], [Vector2(0.29, 0.0), Vector2(0.31, 0.0)]]:
		before_test()
		for i in 100:
			_stick(0, both[i % 2].x, both[i % 2].y)
			await _frames()
			Controls.read(i * 100)
		_stick(0, both[1].x, both[1].y)
		await _frames()
		assert_float(Controls.read(10000)["move"].x).override_failure_message(str(both)).is_equal(0.0)
		_stick(0, 0.0)
		await _frames()
