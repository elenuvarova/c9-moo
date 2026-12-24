extends GdUnitTestSuite
## The main node composes the booth flow, arenas, session log and score storage.

const DT := 1.0 / 60.0
const SESSIONS_PATH := "user://test_main_sessions.csv"
const SCORES_PATH := "user://test_main_scores.json"
const BOOTH_PATH := "user://test_main_booth.cfg"

var _beam := false


func _main(initial_pressed := false) -> Main:
	var m: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	m.session_log_path = SESSIONS_PATH
	m.scores_path = SCORES_PATH
	m.booth_path = BOOTH_PATH
	_beam = initial_pressed
	m.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": _beam}
	add_child(m)
	m._process(DT)
	return m


func _flow(m: Main) -> BoothFlow:
	return m.get("flow") as BoothFlow


func _node_count(root: Node) -> int:
	var count := 1
	for child in root.get_children():
		count += _node_count(child)
	return count


func _tap(m: Main) -> void:
	_beam = true
	m._process(DT)
	_beam = false
	m._process(DT)


func _play_frames(m: Main, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		m._process(DT)
		m.arena._physics_process(DT)


func _idle(_seconds: float) -> Dictionary:
	return {"move": Vector2.ZERO, "beam": false}


func after_test() -> void:
	get_tree().paused = false
	for path in [SESSIONS_PATH, SCORES_PATH, SCORES_PATH + ".tmp", BOOTH_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_main_starts_on_attract() -> void:
	assert_int(_flow(_main()).screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_button_held_at_launch_does_not_start() -> void:
	var m := _main(true)
	var flow := _flow(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_beam = false
	m._process(DT)
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_button_starts_a_fresh_play_arena() -> void:
	var m := _main()
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_a_start_press_held_into_the_night_is_a_player_and_is_asked_to_let_go() -> void:
	var m := _main()
	_beam = true
	m._process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	_play_frames(m, 25.0)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(m.arena.run.is_over).is_false()
	assert_bool(m.arena.run.beam.on).is_false()
	assert_array(m.arena.popup_texts()).contains(["LET GO"])


func test_a_tap_that_starts_the_night_is_not_told_to_let_go() -> void:
	# A person's press lasts a tenth of a second or two: longer than the frame the night starts
	# on. The first word over the saucer must not be "LET GO" in the second they learn to hold.
	for held: float in [0.1, 0.2, 0.3]:
		var m := _main()
		_beam = true
		m._process(DT)
		assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
		_play_frames(m, held)
		_beam = false
		_play_frames(m, 0.1)
		assert_array(m.arena.popup_texts()).override_failure_message("a press of %.1f s" % held).not_contains(["LET GO"])
		m.free()


func test_a_start_press_still_down_after_most_of_a_second_is_told_to_let_go() -> void:
	var m := _main()
	_beam = true
	m._process(DT)
	_play_frames(m, 0.8)
	assert_array(m.arena.popup_texts()).contains(["LET GO"])


func test_bot_starts_and_plays() -> void:
	var m := _main()
	m.use_bot()
	for i in 180:
		m._process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_attract_arena_is_played_by_the_bot() -> void:
	var m := _main()
	# A calf starts right under the saucer, so the bot lights the beam at once
	# (how long the lift takes depends on who else wanders into the beam).
	var lit := 0
	for i in 60:
		m._process(DT)
		m.arena._physics_process(DT)
		if m.arena.run.beam.on:
			lit += 1
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_int(lit).is_greater(30)


func test_attract_view_gets_the_scores_for_its_inline_board() -> void:
	var m := _main()
	var view := m.get("_view") as Attract
	assert_object(view).is_not_null()
	assert_object(view.scores).is_same(m.scores)


func test_the_demo_does_what_its_caption_says() -> void:
	# "LIT WINDOW: LET GO" over a beam that stays on would teach the wrong thing.
	var m := _main()
	var view := m.get("_view") as Attract
	assert_object(view.run_source.call()).is_same(m.arena.run)
	var bot: UfoBot = m.get("_attract_bot")
	for seed_value in 6:
		var run := Run.new(Tuning.new(), seed_value)
		var lit_for := 0
		while not run.is_over:
			var input := bot.decide(run, DT)
			run.step(DT, input["move"], input["beam"])
			lit_for = lit_for + 1 if run.beam.on and run.window_lit() else 0
			assert_int(lit_for).is_less(3)


func test_report_view_gets_the_nights_haul() -> void:
	var m := _main()
	_tap(m)
	var run := m.arena.run
	run.haul.append({"kind": Liftable.Kind.COW, "lit": true})
	run.times_caught = 2
	m.arena.run_finished.emit(4, &"dawn")
	var view := m.get("_view") as MissionReportView
	assert_object(view).is_not_null()
	assert_int(view.haul.size()).is_equal(1)
	assert_int(view.score).is_equal(4)
	assert_str(String(view.cause)).is_equal("dawn")
	assert_int(view.times_caught).is_equal(2)
	assert_object(view.flow).is_same(_flow(m))


func test_name_entry_view_gets_the_flow_for_its_countdown() -> void:
	var m := _main()
	_flow(m).run_finished(50, &"no_lives", 100)
	_flow(m).tick(6.1, _idle(6.1))
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.NAME)
	var view := m.get("_view") as NameEntry
	assert_object(view).is_not_null()
	assert_object(view.flow).is_same(_flow(m))


func test_attract_arena_starts_over_when_its_run_ends() -> void:
	var m := _main()
	var first := m.arena
	first.run_finished.emit(5, &"no_lives")
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_object(m.arena).is_not_same(first)


func test_full_booth_cycle_saves_name_and_returns_to_attract() -> void:
	var m := _main()
	var flow := _flow(m)
	var nodes_before := _node_count(m)
	var screens := []
	flow.screen_changed.connect(func(screen: BoothFlow.Screen) -> void: screens.append(screen))
	_tap(m)
	m.arena.run_finished.emit(50, &"no_lives")
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(6.1, _idle(6.1))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	flow.tick(0.6, _idle(0.6)) # the button rests first
	for i in 3: # the button walks the three letters, then saves
		flow.tick(DT, {"move": Vector2.ZERO, "beam": false})
		flow.tick(DT, {"move": Vector2.ZERO, "beam": true})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_bool(FileAccess.file_exists(SCORES_PATH)).is_true()
	flow.tick(6.1, _idle(6.1))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	await get_tree().process_frame
	assert_int(_node_count(m)).is_equal(nodes_before)
	assert_array(screens).is_equal([
		BoothFlow.Screen.PLAY,
		BoothFlow.Screen.RESULT,
		BoothFlow.Screen.NAME,
		BoothFlow.Screen.BOARD,
		BoothFlow.Screen.ATTRACT,
	])
	assert_bool(FileAccess.file_exists(SESSIONS_PATH)).is_true()


func test_each_night_adds_a_line_with_its_hour_to_the_session_log() -> void:
	var m := _main()
	_tap(m)
	var run := m.arena.run
	run.elapsed = run.tuning.run_time_cap - 0.001
	m.arena._physics_process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.RESULT)
	var lines := FileAccess.get_file_as_string(SESSIONS_PATH).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[1]).contains(",dawn,")
	assert_str(lines[1]).contains(",4,")


func test_non_qualifying_score_skips_name_entry() -> void:
	var m := _main()
	var flow := _flow(m)
	var today := m.scores.today_start()
	for i in 10:
		m.scores.table.submit("ABC", 100 + i, today + i)
	_tap(m)
	m.arena.run_finished.emit(1, &"no_lives")
	flow.tick(6.1, _idle(6.1))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_idle_run_returns_to_attract_without_result_or_score() -> void:
	var m := _main()
	var flow := _flow(m)
	_tap(m)
	m.arena.run_finished.emit(0, &"idle")
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_bool(FileAccess.file_exists(SESSIONS_PATH)).is_true()


func test_returning_to_attract_replaces_the_old_run() -> void:
	var m := _main()
	var flow := _flow(m)
	_tap(m)
	var first := m.arena.run
	m.arena.run_finished.emit(0, &"no_lives")
	flow.tick(6.1, _idle(6.1))
	flow.tick(6.1, _idle(6.1))
	await get_tree().process_frame
	flow.tick(0.6, _idle(0.6)) # the button rests first
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_same(first)


func test_the_report_judges_a_night_by_its_own_length() -> void:
	var m := _main()
	_tap(m)
	m.tuning.run_time_cap = 60.0 # the operator changed it during a 90 s night
	m.arena.run_finished.emit(40, &"dawn")
	var report: MissionReportView = m.get("_view")
	assert_int(report.top_score).is_equal(45)
	assert_int(report.chicken_count).is_equal(18)


func test_a_short_night_needs_fewer_chickens_for_the_chicken_remark() -> void:
	var m := _main()
	m.tuning.run_time_cap = 60.0
	_tap(m)
	m.tuning.run_time_cap = 90.0 # changed in the menu during the night
	m.arena.run_finished.emit(10, &"dawn")
	var report: MissionReportView = m.get("_view")
	assert_int(report.top_score).is_equal(30)
	assert_int(report.chicken_count).is_equal(12)


func test_operator_menu_pauses_the_game_and_saves_changes() -> void:
	var m := _main()
	m.open_operator_menu()
	assert_bool(m.is_operator_menu_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.RUN_CAP
	m.input_source = func() -> Dictionary: return {"move": Vector2.LEFT, "beam": false}
	m._process(DT)
	assert_float(m.tuning.run_time_cap).is_equal(60.0)
	assert_float(BoothConfig.load_from(BOOTH_PATH).run_cap).is_equal(60.0)
	m.close_operator_menu()
	assert_bool(get_tree().paused).is_false()


func test_the_operator_menu_hushes_the_beam_hum_and_the_music() -> void:
	var m := _main()
	var sound: Sound = m.get("_sound")
	sound.hum(true)
	assert_bool((sound.get("_hum") as AudioStreamPlayer).playing).is_true()
	m.open_operator_menu()
	assert_bool(sound.hushed).is_true()
	assert_bool((sound.get("_hum") as AudioStreamPlayer).playing).is_false()
	sound.hum(true)
	assert_bool((sound.get("_hum") as AudioStreamPlayer).playing).is_false()
	m.close_operator_menu()
	assert_bool(sound.hushed).is_false()
	sound.hum(true)
	assert_bool((sound.get("_hum") as AudioStreamPlayer).playing).is_true()


func test_no_music_survives_a_change_in_the_operator_menu() -> void:
	var m := _main()
	m.set("_no_music", true)
	m.open_operator_menu()
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.RUN_CAP
	m.input_source = func() -> Dictionary: return {"move": Vector2.LEFT, "beam": false}
	m._process(DT)
	m.close_operator_menu()
	assert_bool((m.get("_sound") as Sound).music_enabled).is_false()


func test_run_cap_from_the_operator_menu_reaches_the_next_night() -> void:
	for cap: float in [60.0, 150.0]:
		var m := _main()
		m.booth.run_cap = cap
		m.call("_apply_booth")
		_tap(m)
		var run := m.arena.run
		assert_float(run.tuning.run_time_cap).is_equal(cap)
		var hours := []
		run.hour_started.connect(func(h: int) -> void: hours.append(h))
		var wiggle := 1.0
		var guard := 0
		while run.elapsed < cap - 0.1 and not run.is_over and guard < int(200.0 / DT):
			wiggle = -wiggle # keeps the night from ending as idle
			run.step(DT, Vector2(wiggle, 0.0), false)
			guard += 1
		assert_bool(run.is_over).is_false()
		assert_int(run.hour()).is_equal(4)
		assert_array(hours).is_equal([1, 2, 3, 4])
		guard = 0
		while not run.is_over and guard < int(200.0 / DT):
			run.step(DT, Vector2.ZERO, false)
			guard += 1
		assert_str(Hud.clock_text(run.elapsed, run.tuning.run_time_cap)).is_equal("05:00")


func test_toggle_hold_turns_two_taps_into_a_hold_during_play() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m) # starts play
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	_tap(m)
	assert_bool(m.call("_read_arena_input")["beam"]).is_true()
	_tap(m)
	assert_bool(m.call("_read_arena_input")["beam"]).is_false()


func test_toggle_hold_lets_go_of_its_latch_after_a_catch() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m) # starts play
	_play_frames(m, 0.5) # past the relight lock
	_tap(m) # latch: beam on
	_play_frames(m, 0.1)
	var run := m.arena.run
	assert_bool(run.beam.on).is_true()
	run.farmer.state = Watcher.State.LOOK
	run.farmer.time_left = 2.0
	_play_frames(m, 0.3)
	assert_int(run.times_caught).is_equal(1)
	assert_bool(run.beam.on).is_false()
	_play_frames(m, run.tuning.stun_time + 0.1) # the tumble ends
	_tap(m)
	_play_frames(m, 0.1)
	assert_bool(run.beam.on).is_true()


func test_closing_the_operator_menu_with_the_button_does_not_start_a_run() -> void:
	var m := _main()
	m.open_operator_menu()
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.CLOSE
	_beam = true
	m._process(DT)
	assert_bool(m.is_operator_menu_open()).is_false()
	m._process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	_beam = false
	m._process(DT)
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)


func test_dev_runs_keep_the_board_inline_and_feed_it_the_live_score() -> void:
	var m := _main()
	assert_bool(m.board.window_allowed).is_false()
	m.board.refresh()
	assert_object(m.board.window).is_null()
	assert_bool(_flow(m).inline_board).is_true()
	assert_int(m.board.live_score).is_equal(-1)
	_tap(m)
	m.arena.run.score = 7
	m._process(DT)
	assert_int(m.board.live_score).is_equal(7)


func test_board_highlights_the_new_name_only_on_name_and_board_screens() -> void:
	var m := _main()
	var flow := _flow(m)
	flow.last_rank = 3
	m._process(DT)
	assert_int(m.board.last_rank).is_equal(0)
	flow.screen = BoothFlow.Screen.BOARD
	m._process(DT)
	assert_int(m.board.last_rank).is_equal(3)


func test_resetting_scores_redraws_the_board_window_too() -> void:
	var m := _main()
	var before := m.board.redraws
	m.board.set("_board", auto_free(Leaderboard.new()))
	m.scores.reset()
	assert_int(m.board.redraws).is_greater(before)
	m.board.set("_board", null)


func test_an_exported_build_ignores_developer_flags() -> void:
	var args := PackedStringArray(["--demo", "--take=3:10", "--grab=/tmp/x", "--art-probe", "--screens-preview", "--board-window", "--no-music", "--qa"])
	assert_array(Array(Main.usable_args(args, true))).is_equal(["--board-window", "--no-music", "--qa"])
	assert_array(Array(Main.usable_args(args, false))).is_equal(Array(args))


func test_the_demo_bot_and_takes_keep_away_from_the_real_scores() -> void:
	assert_bool(Main.uses_own_files(PackedStringArray(["--demo"]), -1)).is_true()
	assert_bool(Main.uses_own_files(PackedStringArray([]), 3)).is_true()
	assert_bool(Main.uses_own_files(PackedStringArray(["--board-window"]), -1)).is_false()


func test_the_menu_pauses_the_music_and_the_off_switch_keeps_it_off() -> void:
	var m := _main()
	var sound: Sound = m.get("_sound")
	var music := sound.get("_music") as AudioStreamPlayer
	sound.music(true)
	assert_bool(music.playing).is_true()
	sound.hushed = true
	assert_bool(music.stream_paused).is_true()
	sound.hushed = false
	assert_bool(music.stream_paused).is_false()
	sound.music_enabled = false
	sound.music(true)
	assert_bool(music.playing).is_false()


func test_the_picked_pilot_flies_the_night_and_goes_on_the_board() -> void:
	var m := _main()
	var flow := _flow(m)
	flow.tick(DT, {"move": Vector2.RIGHT, "beam": false})
	flow.tick(DT, _idle(DT))
	m._process(DT)
	assert_str(String(m.arena.pilot)).override_failure_message("the attract demo flies the picked pilot").is_equal("cyclops")
	_tap(m)
	assert_str(String(m.arena.pilot)).is_equal("cyclops")
	m.arena.run_finished.emit(50, &"no_lives")
	flow.tick(6.1, _idle(6.1))
	flow.tick(0.6, _idle(0.6))
	for i in 3:
		flow.tick(DT, {"move": Vector2.ZERO, "beam": false})
		flow.tick(DT, {"move": Vector2.ZERO, "beam": true})
	assert_str(String(m.scores.table.top(1)[0]["pilot"])).is_equal("cyclops")


func test_an_operator_menu_left_open_closes_by_itself() -> void:
	# Someone held Esc and walked away: the booth must not stay paused all day.
	var m := _main()
	m.open_operator_menu()
	for i in 59:
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_true()
	m._process(2.1) # the first frame of the 59 only noted the input
	assert_bool(m.is_operator_menu_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_using_the_operator_menu_keeps_it_open() -> void:
	var m := _main()
	m.open_operator_menu()
	for i in 150:
		m.input_source = func() -> Dictionary: return {"move": Vector2.DOWN if i % 10 == 0 else Vector2.ZERO, "beam": false}
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_true()


func test_a_flickering_stick_does_not_hold_the_operator_menu() -> void:
	# A worn stick crossing the half-way point looks like someone choosing.
	var m := _main()
	m.open_operator_menu()
	for i in 185:
		m.input_source = func() -> Dictionary: return {"move": Vector2(0.49 if i % 2 else 0.51, 0.0), "beam": false}
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_false()


func test_a_direction_held_as_the_menu_opens_changes_nothing() -> void:
	# The operator leans on an arrow while holding Esc: the volume must stay.
	for held: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var m := _main()
		m.input_source = func() -> Dictionary: return {"move": held, "beam": false}
		m._process(DT)
		var volume := m.booth.volume
		m.open_operator_menu()
		for i in 5:
			m._process(DT)
		assert_float(m.booth.volume).is_equal(volume)
		assert_int(m._menu.selected).is_equal(OperatorMenu.Item.VOLUME)
		m.close_operator_menu()


func test_a_button_held_as_the_menu_opens_selects_nothing() -> void:
	var m := _main()
	_beam = true
	m._process(DT)
	m.open_operator_menu()
	m._menu.selected = OperatorMenu.Item.CLOSE
	for i in 5:
		m._process(DT)
	assert_bool(m.is_operator_menu_open()).is_true()


func test_esc_held_after_closing_the_menu_does_not_open_it_again() -> void:
	var m := _main()
	m.open_operator_menu()
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	Input.flush_buffered_events()
	for i in 50:
		m._process(0.1)
	var open := m.is_operator_menu_open()
	esc = esc.duplicate()
	esc.pressed = false
	Input.parse_input_event(esc)
	Input.flush_buffered_events()
	assert_bool(open).is_false()


func _space(pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SPACE
	e.keycode = KEY_SPACE
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func test_the_booth_reads_its_own_controls_by_default() -> void:
	var m: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	assert_bool(m.input_source == m.read_controls).is_true()


func test_a_button_held_all_night_is_heard_and_one_left_down_on_the_title_is_not() -> void:
	Controls._down_since.clear()
	Controls._stuck.clear()
	var m := _main()
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	_space(true)
	await get_tree().process_frame
	await get_tree().process_frame # the press is no longer "just pressed"
	for msec in range(0, 90001, 1000):
		assert_bool(m.read_controls(msec)["beam"]).override_failure_message("let go at %d ms" % msec).is_true()
	_flow(m).to_attract()
	assert_bool(m.read_controls(90000 + Controls.STUCK_MSEC - 1)["beam"]).is_true()
	assert_bool(m.read_controls(90000 + Controls.STUCK_MSEC)["beam"]).is_false()
	_space(false)
	m.read_controls(100000)


func test_a_button_stuck_under_the_operator_menu_is_judged_stuck_though_a_night_is_behind_it() -> void:
	# The menu was opened during a night and something has lain on the button since. Behind the
	# menu the screen is still the night, where a long hold is the game: but nobody is playing.
	Controls._down_since.clear()
	Controls._stuck.clear()
	var m := _main()
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	m.open_operator_menu()
	_space(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(m.read_controls(0)["beam"]).is_true()
	var heard: bool = m.read_controls(Controls.STUCK_MSEC)["beam"]
	_space(false)
	m.read_controls(Controls.STUCK_MSEC + 100)
	assert_bool(heard).is_false()


func test_a_window_that_loses_focus_lets_go_of_the_keyboard() -> void:
	var m := _main()
	_space(true)
	await get_tree().process_frame
	await get_tree().process_frame
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var held: bool = m.read_controls(0)["beam"]
	_space(false)
	m.read_controls(1)
	assert_bool(held).is_false()


func test_the_game_goes_back_to_its_monitor_when_the_monitors_change() -> void:
	var m := _main()
	assert_bool(m.board.screens_changed.is_connected(m._apply_window)).is_true()


func _json(m: Main) -> Dictionary:
	var text := JSON.stringify(m.qa_state())
	# JSON has no word for infinity; the page would not parse it.
	assert_bool(text.contains("inf") or text.contains("nan")).override_failure_message(text).is_false()
	var state: Variant = JSON.parse_string(text)
	assert_bool(state is Dictionary).is_true()
	return state


func test_qa_state_is_plain_json_on_every_screen() -> void:
	var m := _main()
	var flow := _flow(m)
	assert_str(_json(m)["screen"]).is_equal("attract")
	_tap(m)
	var state := _json(m)
	assert_str(state["screen"]).is_equal("play")
	assert_int(int(state["lives"])).is_equal(3)
	m.open_operator_menu()
	state = _json(m)
	assert_bool(state["menu"]).is_true()
	assert_int(int(state["item"])).is_equal(0)
	assert_bool(state["reset_armed"]).is_false()
	m.close_operator_menu()
	assert_int(int(_json(m)["item"])).is_equal(-1)
	flow.run_finished(7, &"dawn", 0)
	state = _json(m)
	assert_str(state["screen"]).is_equal("result")
	assert_int(int(state["score"])).is_equal(7)
	assert_str(state["cause"]).is_equal("dawn")
	assert_bool(state["takes_press"]).is_false()
	flow.tick(6.1, {"move": Vector2.ZERO, "beam": false})
	state = _json(m)
	assert_str(state["screen"]).is_equal("name")
	assert_str(state["name"]).is_equal("AAA")
	assert_int(int(state["slot"])).is_equal(0)
	assert_int(int(state["name_left"])).is_equal(15)
	flow.tick(15.1, {"move": Vector2.ZERO, "beam": false})
	state = _json(m)
	assert_str(state["screen"]).is_equal("board")
	assert_int(int(state["rank"])).is_equal(1)
	assert_int(int(state["today"])).is_equal(1)


func test_qa_state_shows_the_night_as_a_player_sees_it() -> void:
	var m := _main()
	_tap(m)
	var run := m.arena.run
	run.spawning = false
	run.liftables.clear()
	var cow := Liftable.make(Liftable.Kind.COW, 120.0, run.tuning)
	cow.progress = 0.25
	cow.held = true
	run.liftables.append(cow)
	run.liftables.append(Liftable.make(Liftable.Kind.DOG, 190.0, run.tuning))
	run.farmer.state = Watcher.State.SHADOW
	run.farmer.time_left = 0.4
	run.grace_left = 1.2
	run.elapsed = 40.0
	run.score = 5
	m.arena._popup(Vector2(160, 60), "DOUBLE MOO", Style.GOLD)
	m.arena._popup(Vector2(186, 149), "WOOF", Style.INK, 1.0, &"bubble")
	m.arena._popup(Vector2(160, 70), "CAUGHT – COW AT 25%", Style.DANGER, 1.2, &"stamp")
	var state := _json(m)
	assert_int(int(state["run_score"])).is_equal(5)
	assert_int(int(state["hour"])).is_equal(2)
	assert_str(state["clock"]).is_equal("02:13")
	assert_float(float(state["elapsed"])).is_equal_approx(40.0, 0.001)
	assert_float(float(state["cap"])).is_equal(90.0)
	assert_float(float(state["x"])).is_equal(160.0)
	assert_bool(state["beam"]).is_false()
	assert_float(float(state["grace"])).is_equal_approx(1.2, 0.01)
	assert_str(state["farmer"]).is_equal("shadow")
	assert_float(float(state["farmer_left"])).is_equal_approx(0.4, 0.01)
	assert_str(state["grandma"]).is_equal("sleep")
	assert_float(float(state["grandma_left"])).is_equal(-1.0) # she waits to be asked
	assert_bool(state["double"]).is_true()
	assert_bool(state["demo"]).is_false()
	var items: Array = state["items"]
	assert_int(items.size()).is_equal(2)
	assert_str(items[0]["kind"]).is_equal("cow")
	assert_float(float(items[0]["x"])).is_equal(120.0)
	assert_float(float(items[0]["p"])).is_equal_approx(0.25, 0.001)
	assert_bool(items[0]["held"]).is_true()
	assert_int(int(items[0]["value"])).is_equal(2)
	assert_str(items[1]["kind"]).is_equal("dog")
	assert_str(items[0]["id"]).is_not_equal(items[1]["id"])
	var words: Array = state["popups"]
	assert_array(words.map(func(w: Dictionary) -> String: return w["text"])).is_equal(["DOUBLE MOO", "WOOF", "CAUGHT – COW AT 25%"])
	assert_array(words.map(func(w: Dictionary) -> String: return w["kind"])).is_equal(["word", "bubble", "stamp"])
	for w: Dictionary in words:
		# Every word has a box on the field, below the top strip.
		assert_float(float(w["w"])).is_greater(10.0)
		assert_float(float(w["h"])).is_greater(5.0)
		assert_float(float(w["x"])).is_greater_equal(0.0)
		assert_float(float(w["x"]) + float(w["w"])).is_less_equal(320.0)
		assert_float(float(w["y"])).is_greater_equal(12.0)


func test_qa_state_shows_the_bots_night_behind_the_title_as_a_demo() -> void:
	var m := _main()
	var state := _json(m)
	assert_str(state["phase"]).is_equal("title")
	assert_bool(state["demo"]).is_true()
	assert_str(state["pilot"]).is_equal("green")
	assert_float(float(state["volume"])).is_equal_approx(0.8, 0.001)
	assert_bool(state["shake"]).is_true()
	assert_bool(state["toggle_hold"]).is_false()
	_flow(m).screen_time = 8.0
	assert_str(_json(m)["phase"]).is_equal("demo")
	assert_float(float(_json(m)["screen_time"])).is_equal(8.0)
	_tap(m)
	assert_str(_json(m)["phase"]).is_equal("")


func test_qa_state_tells_what_the_report_says() -> void:
	var m := _main()
	assert_str(_json(m)["remark"]).is_equal("") # no report on the title
	_tap(m)
	var run := m.arena.run
	for kind in [Liftable.Kind.COW, Liftable.Kind.COW, Liftable.Kind.LAUNDRY]:
		run.haul.append({"kind": kind, "lit": false})
	run.times_caught = 3
	m.arena.run_finished.emit(4, &"no_lives")
	var state := _json(m)
	assert_str(state["remark"]).is_equal("The crew thanks you for the long johns.")
	assert_array(state["stamp"]).is_equal(["BUSTED", "caught 3 times"])
	assert_dict(state["report"]).is_equal({"cow": 2.0, "laundry": 1.0})
	_flow(m).tick(6.1, _idle(6.1))
	assert_str(_json(m)["remark"]).is_equal("") # and none once it has gone


func test_qa_state_tells_the_caption_over_the_bots_night() -> void:
	var m := _main()
	assert_str(_json(m)["caption"]).is_equal("") # the title has no caption
	_flow(m).screen_time = 8.0
	m.arena.run.beam.cut()
	assert_str(_json(m)["caption"]).is_equal("FLY OVER A COW")
	m.arena.run.farmer.state = Watcher.State.LAMP
	assert_str(_json(m)["caption"]).is_equal("LIT WINDOW: LET GO")


func test_qa_state_counts_the_sounds_played() -> void:
	var m := _main()
	var before := int(_json(m)["sfx_n"])
	_tap(m)
	var state := _json(m)
	assert_int(int(state["sfx_n"])).is_equal(before + 1)
	assert_str((state["sfx"] as Array)[-1]).is_equal("confirm")
	assert_bool(state["music_on"]).is_true()
	m.open_operator_menu()
	assert_bool(_json(m)["music_on"]).is_false()


func test_qa_writes_what_the_booth_does_to_a_file_only_when_asked() -> void:
	var path := "user://test_main_qa.jsonl"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var m := _main()
	m.qa_path = path
	for i in 30:
		m._process(DT)
	assert_bool(FileAccess.file_exists(path)).is_false()
	m.qa = true
	for i in 30:
		m._process(DT)
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_int(lines.size()).is_between(4, 6) # ten times a second
	var state: Dictionary = JSON.parse_string(lines[-1])
	assert_str(state["screen"]).is_equal("attract")
	assert_bool(state.has("screens") and state.has("window") and state.has("pads") and state.has("board")).is_true()


func test_the_qa_file_starts_over_before_it_fills_the_disk() -> void:
	# The flag left on at a booth: ten lines a second, all day.
	var path := "user://test_main_qa_cap.jsonl"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var m := _main()
	m.qa_path = path
	m.qa = true
	m.qa_max_bytes = 6000
	var biggest := 0
	for i in 600:
		m._process(DT)
		biggest = maxi(biggest, FileAccess.get_file_as_bytes(path).size())
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_int(biggest).is_between(3000, 9000)
	assert_str(JSON.parse_string(lines[-1])["screen"]).is_equal("attract")


func test_one_close_request_asks_and_a_second_one_quits() -> void:
	var m := _main()
	assert_bool(m.qa_state()["quit_asked"]).is_false()
	assert_bool(m.close_asked(1000)).is_false()
	assert_bool(m.qa_state()["quit_asked"]).is_true()
	assert_bool(m.close_asked(2500)).is_true()


func test_a_close_request_long_after_the_first_asks_again() -> void:
	var m := _main()
	assert_bool(m.close_asked(1000)).is_false()
	assert_bool(m.close_asked(1000 + Main.QUIT_WINDOW + 1)).is_false()
	assert_bool(m.qa_state()["quit_asked"]).is_true()


func test_quit_keys_held_down_do_not_quit() -> void:
	var m := _main()
	var quits := 0
	# One press held, which the keyboard repeats; then a second, fresh press, held as well.
	for at: int in [1000, 1500, 1530, 1560, 1590, 2900, 2930, 2960]:
		quits += int(m.close_asked(at))
	assert_int(quits).is_equal(1)


func test_quit_keys_held_on_a_slow_keyboard_do_not_quit() -> void:
	# Windows lets a held key wait up to a second before it repeats.
	var m := _main()
	var quits := 0
	for at: int in [1000, 2000, 2400, 2800, 3200]:
		quits += int(m.close_asked(at))
	assert_int(quits).is_equal(0)


func test_the_quit_question_goes_away_by_itself() -> void:
	var m := _main()
	m.close_asked(Time.get_ticks_msec())
	m._process(DT)
	assert_bool(m.qa_state()["quit_asked"]).is_true()
	m.close_asked(Time.get_ticks_msec() - Main.QUIT_WINDOW - 1)
	m._process(DT)
	assert_bool(m.qa_state()["quit_asked"]).is_false()


func test_the_quit_question_shows_over_the_operator_menu() -> void:
	var m := _main()
	m.open_operator_menu()
	m.close_asked(Time.get_ticks_msec())
	var note: Node2D = m.get("_quit_note")
	assert_bool(note.visible).is_true()
	assert_int(note.z_index).is_greater((m.get("_menu_view") as Node2D).z_index)
	m.close_operator_menu()


func test_only_an_exported_desktop_build_asks_before_closing() -> void:
	# The editor, the tests and the soak close at once, as before.
	_main()
	assert_bool(get_tree().auto_accept_quit).is_true()


func test_the_report_gets_the_parts_of_the_score() -> void:
	var m := _main()
	_tap(m)
	m.arena.run.nerves_points = 6
	m.arena.run.combo_points = 2
	m.arena.run_finished.emit(25, &"dawn")
	var view := m.get("_view") as MissionReportView
	assert_int(view.nerves).is_equal(6)
	assert_int(view.doubles).is_equal(2)
	assert_str(m.qa_state()["bonus"]).is_equal("nerves +6, moo bonus +2")


func test_a_board_after_a_night_outside_the_ten_gets_the_score() -> void:
	var m := _main()
	var today := m.scores.today_start()
	for i in 10:
		m.scores.table.submit("ABC", 100 + i, today + i)
	_tap(m)
	m.arena.run_finished.emit(25, &"no_lives")
	_flow(m).tick(6.1, _idle(6.1))
	var view := m.get("_view") as Leaderboard
	assert_int(view.yours).is_equal(25)
	assert_object(view.flow).is_same(_flow(m))
	assert_int(view.footer).is_equal(Leaderboard.Footer.CONTINUE)


func test_a_board_with_the_new_name_on_it_does_not_repeat_the_score() -> void:
	var m := _main()
	_tap(m)
	m.arena.run_finished.emit(25, &"no_lives")
	var flow := _flow(m)
	flow.tick(6.1, _idle(6.1))
	flow.tick(15.1, _idle(15.1)) # nobody types: saved by itself
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_int((m.get("_view") as Leaderboard).yours).is_equal(-1)


func test_press_to_hold_reaches_the_words_on_every_screen() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m._apply_booth()
	assert_bool((m.get("_view") as Attract).toggle_hold).is_true()
	_tap(m)
	assert_bool(m.arena.toggle_hold).is_true()
	m.booth.toggle_hold = false
	m._apply_booth()
	assert_bool(m.arena.toggle_hold).is_false()


func test_the_prompt_names_the_key_only_for_a_keyboard_on_the_website() -> void:
	assert_str(Main.button_word(true, false, 0)).is_equal("SPACE")
	assert_str(Main.button_word(true, true, 0)).is_empty() # a phone has the round button
	assert_str(Main.button_word(true, false, 1)).is_empty() # so has a gamepad
	assert_str(Main.button_word(false, false, 0)).is_empty() # and the booth


## A press-to-hold night with the beam lit and the farmer about to catch it.
func _caught_in_press_to_hold(keep_down := false) -> Main:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m) # starts play
	_play_frames(m, 0.5)
	_beam = true
	_play_frames(m, 0.1)
	_beam = keep_down
	_play_frames(m, 0.1)
	var run := m.arena.run
	assert_bool(run.beam.on).is_true()
	run.farmer.state = Watcher.State.LOOK
	run.farmer.time_left = 2.0
	_play_frames(m, 0.3)
	assert_int(run.times_caught).is_equal(1)
	return m


func test_in_press_to_hold_a_press_during_the_tumble_does_not_light_the_beam_later() -> void:
	var m := _caught_in_press_to_hold()
	var run := m.arena.run
	_beam = true
	_play_frames(m, 0.1)
	_beam = false
	var lit := false
	for i in 90:
		_play_frames(m, DT)
		lit = lit or run.beam.on
	assert_float(run.stun_left).is_equal(0.0)
	assert_bool(lit).is_false()
	# The next press is a press again.
	_beam = true
	_play_frames(m, 0.1)
	assert_bool(run.beam.on).is_true()


func test_in_press_to_hold_a_button_kept_down_after_a_catch_is_asked_to_let_go_and_is_a_player() -> void:
	var m := _caught_in_press_to_hold(true)
	var run := m.arena.run
	run.farmer.time_left = 60.0
	var said := false
	for i in roundi((run.tuning.stun_time + 1.0) / DT):
		_play_frames(m, DT)
		said = said or "LET GO" in m.arena.popup_texts()
	assert_bool(run.beam.on).is_false()
	assert_bool(said).is_true()
	_play_frames(m, run.tuning.idle_limit + 1.0)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(run.is_over).is_false()


func test_in_press_to_hold_the_press_that_lets_go_is_not_told_to_let_go() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m)
	_play_frames(m, 0.5)
	_tap(m)
	_play_frames(m, 0.2)
	_beam = true
	_play_frames(m, 1.0)
	assert_bool(m.arena.run.beam.on).is_false()
	assert_array(m.arena.popup_texts()).not_contains(["LET GO"])


func test_only_the_visitors_night_gives_hints() -> void:
	var m := _main()
	assert_bool(m.arena.hints).is_false()
	_tap(m)
	assert_bool(m.arena.hints).is_true()


func test_the_screens_hear_of_midnight() -> void:
	var m := _main()
	m.scores.set("_today", 123456)
	m.scores.set("_today_until_msec", Time.get_ticks_msec() + 60000)
	m._process(DT)
	assert_int(_flow(m).get("_today_start")).is_equal(123456)


func test_a_forgotten_menu_closes_under_a_trembling_stick() -> void:
	var m := _main()
	var tick := [0]
	m.input_source = func() -> Dictionary:
		tick[0] += 1
		return {"move": Vector2(0.0, 0.48 if tick[0] % 2 == 0 else 0.52), "beam": false}
	m.open_operator_menu()
	for i in roundi(Main.OPERATOR_IDLE) + 2:
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_false()


func test_the_prompt_follows_a_touch_or_a_gamepad_within_a_moment() -> void:
	# On the website a computer with a touch screen shows its BEAM button at the first touch,
	# and a gamepad may be plugged in while the title is up: the screen does not change.
	var m := _main()
	ScreenKit.button_word = "STALE"
	for i in 30:
		m._process(DT)
	assert_str(ScreenKit.button_word).is_empty()


func test_every_screen_names_the_button_anew() -> void:
	var m := _main()
	ScreenKit.button_word = "STALE"
	_tap(m)
	assert_str(ScreenKit.button_word).is_empty()


func test_the_report_pays_by_the_nights_own_points() -> void:
	var m := _main()
	m.tuning = m.tuning.duplicate(true) as Tuning
	m.tuning.kind_points[Liftable.Kind.CALF] = 3
	_tap(m)
	m.arena.run_finished.emit(25, &"dawn")
	assert_int((m.get("_view") as MissionReportView).kind_points[Liftable.Kind.CALF]).is_equal(3)


func test_qa_state_says_when_the_board_takes_the_button() -> void:
	var m := _main()
	_tap(m)
	m.arena.run_finished.emit(0, &"no_lives")
	var flow := _flow(m)
	flow.tick(6.1, _idle(6.1))
	flow.tick(0.6, _idle(0.6))
	assert_bool(m.qa_state()["takes_press"]).is_true()
