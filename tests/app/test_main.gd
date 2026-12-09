extends GdUnitTestSuite
## The short playtest loop: title → night → report → next night.
## (Replaced by the full booth flow in plan task T10.)

const DT := 1.0 / 60.0
const LOG := "user://test_main_sessions.csv"

var _held := false


func before_test() -> void:
	_held = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))


func _main() -> Main:
	var main: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	main.session_log_path = LOG
	main.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": _held}
	add_child(main)
	main._process(DT) # the first frame, with the button as it is at launch
	return main


func _frames(main: Main, n: int) -> void:
	for i in n:
		main._process(DT)


func _tap(main: Main) -> void:
	_held = true
	_frames(main, 2)
	_held = false
	_frames(main, 2)


func test_starts_on_the_title_and_a_press_starts_a_night() -> void:
	var main := _main()
	assert_int(main.screen).is_equal(Main.Screen.TITLE)
	_tap(main)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_object(main.arena.run).is_not_null()


func test_a_button_held_at_launch_does_not_start() -> void:
	_held = true
	var main := _main()
	_frames(main, 10)
	assert_int(main.screen).is_equal(Main.Screen.TITLE)


func test_end_of_night_shows_the_report_and_logs_the_run() -> void:
	var main := _main()
	_tap(main)
	main.arena.run.elapsed = main.arena.run.tuning.run_time_cap - 0.001
	main.arena._physics_process(DT)
	_frames(main, 1)
	assert_int(main.screen).is_equal(Main.Screen.RESULT)
	var lines := FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[1]).contains(",dawn,")


func test_report_takes_the_button_after_a_second_and_starts_a_fresh_night() -> void:
	var main := _main()
	_tap(main)
	var first := main.arena.run
	first.elapsed = first.tuning.run_time_cap - 0.001
	main.arena._physics_process(DT)
	_frames(main, 1)
	_tap(main)
	assert_int(main.screen).is_equal(Main.Screen.RESULT)
	_frames(main, 60)
	_tap(main)
	assert_int(main.screen).is_equal(Main.Screen.PLAY)
	assert_object(main.arena.run).is_not_same(first)
	assert_bool(main.arena.run.is_over).is_false()
