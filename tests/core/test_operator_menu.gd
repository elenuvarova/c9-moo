extends GdUnitTestSuite
## Operator menu: arrows choose and change, held arrows step once, reset needs
## a second press, close closes.


func _menu() -> OperatorMenu:
	return OperatorMenu.new(BoothConfig.new(), 2)


func test_down_moves_and_wraps_around() -> void:
	var m := _menu()
	m.tick(Vector2.UP, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.CLOSE)
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.VOLUME)


func test_holding_an_arrow_steps_once() -> void:
	var m := _menu()
	for i in 10:
		m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.MUSIC)


func test_left_and_right_change_the_selected_setting() -> void:
	var m := _menu()
	assert_str(String(m.tick(Vector2.LEFT, false))).is_equal("changed")
	assert_float(m.config.volume).is_equal_approx(0.7, 0.0001)
	m.selected = OperatorMenu.Item.HOLD
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.RIGHT, false)
	assert_bool(m.config.toggle_hold).is_true()


func test_reset_needs_a_second_press_and_moving_away_disarms() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.RESET
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("")
	assert_bool(m.reset_armed).is_true()
	m.tick(Vector2.ZERO, false)
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("reset")
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.ZERO, true)
	m.tick(Vector2.DOWN, false)
	assert_bool(m.reset_armed).is_false()


func test_close_item_closes() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.CLOSE
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("close")


func test_every_item_has_a_row() -> void:
	assert_int(_menu().rows().size()).is_equal(OperatorMenu.Item.size())


func test_a_screen_that_was_unplugged_says_so() -> void:
	var m := _menu()
	m.config.screen = 2
	m.screen_count = 1
	assert_str(m.rows()[OperatorMenu.Item.SCREEN][1]).is_equal("screen 3 (not connected)")


func test_fullscreen_item_toggles_and_shows_its_state() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.FULLSCREEN
	assert_str(m.rows()[OperatorMenu.Item.FULLSCREEN][0]).is_equal("Fullscreen")
	assert_str(m.rows()[OperatorMenu.Item.FULLSCREEN][1]).is_equal("on")
	assert_str(String(m.tick(Vector2.RIGHT, false))).is_equal("changed")
	assert_bool(m.config.fullscreen).is_false()
	m.tick(Vector2.ZERO, false)
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("changed")
	assert_bool(m.config.fullscreen).is_true()


func test_hidden_items_are_skipped_and_not_shown() -> void:
	var m := _menu()
	m.hidden = [OperatorMenu.Item.SCREEN, OperatorMenu.Item.FULLSCREEN]
	m.selected = OperatorMenu.Item.RUN_CAP
	m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.RESET)
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.UP, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.RUN_CAP)
	assert_int(m.shown().size()).is_equal(OperatorMenu.Item.size() - 2)
	assert_bool(OperatorMenu.Item.FULLSCREEN in m.shown()).is_false()


func test_hold_row_speaks_of_the_beam() -> void:
	var m := _menu()
	assert_str(m.rows()[OperatorMenu.Item.HOLD][0]).is_equal("Beam button")
	assert_str(m.rows()[OperatorMenu.Item.HOLD][1]).is_equal("hold and let go")
	m.config.toggle_hold = true
	assert_str(m.rows()[OperatorMenu.Item.HOLD][1]).is_equal("press to hold, press to let go")


func test_the_build_line_names_the_commit_or_says_there_is_no_stamp() -> void:
	assert_str(OperatorMenu.build_label("17c257a 2026-12-12\n")).is_equal("build 17c257a 2026-12-12")
	# The editor, the tests, and an export made from the Godot editor: none has a stamp.
	assert_str(OperatorMenu.build_label("")).is_equal("no build stamp: not made by tools/export.sh")


func test_a_trembling_stick_is_one_push() -> void:
	var menu := OperatorMenu.new(BoothConfig.new())
	menu.config.volume = 0.5
	for i in 60:
		menu.tick(Vector2(-0.48 if i % 2 == 0 else -0.52, 0.0), false)
	assert_float(menu.config.volume).is_equal_approx(0.4, 0.001)
	menu.tick(Vector2.ZERO, false)
	var before := menu.selected
	for i in 60:
		menu.tick(Vector2(0.0, 0.48 if i % 2 == 0 else 0.52), false)
	assert_int(menu.selected).is_equal(before + 1)
