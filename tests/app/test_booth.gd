extends GdUnitTestSuite
## Where the leaderboard lives: its own window on a second monitor, or inside
## the attract screen when there is one monitor, on the web, or in dev runs.

var _screens := 2
var _game := 0
var _lands := true


func before_test() -> void:
	_screens = 2
	_game = 0
	_lands = true


func _booth(allowed := true) -> Booth:
	var table := ScoreTable.new()
	table.submit("ELE", 31, 100)
	var scores := Scores.new()
	scores.table = table
	var b: Booth = auto_free(Booth.new())
	b.flow = BoothFlow.new(Tuning.new(), table)
	b.scores = scores
	b.window_allowed = allowed
	b.screen_count_source = func() -> int: return _screens
	b.game_screen_source = func() -> int: return _game
	# The window lands where it was asked to, unless a test says otherwise.
	b.window_screen_source = func() -> int: return b.get("_board_screen") if _lands else -1
	add_child(b)
	return b


func test_board_mode_needs_two_screens_and_a_desktop() -> void:
	assert_int(Booth.board_mode(1, false)).is_equal(Booth.BoardMode.INLINE)
	assert_int(Booth.board_mode(2, true)).is_equal(Booth.BoardMode.INLINE)
	assert_int(Booth.board_mode(2, false)).is_equal(Booth.BoardMode.WINDOW)
	assert_int(Booth.board_mode(3, false)).is_equal(Booth.BoardMode.WINDOW)


func test_board_goes_on_the_screen_after_the_game() -> void:
	assert_int(Booth.board_screen(0, 2)).is_equal(1)
	assert_int(Booth.board_screen(1, 2)).is_equal(0)
	assert_int(Booth.board_screen(0, 3)).is_equal(1)
	assert_int(Booth.board_screen(2, 3)).is_equal(0)


func test_two_screens_open_the_window_and_take_the_board_off_attract() -> void:
	_screens = 2
	var b := _booth()
	b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.WINDOW)
	assert_bool(b.flow.inline_board).is_false()
	assert_bool(is_instance_valid(b.window)).is_true()


func test_unplugging_and_replugging_the_monitor_moves_the_board() -> void:
	_screens = 2
	var b := _booth()
	b.refresh()
	var first := b.window
	_screens = 1
	b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.INLINE)
	assert_bool(b.flow.inline_board).is_true()
	assert_object(b.window).is_null()
	await get_tree().process_frame
	assert_bool(is_instance_valid(first)).is_false()
	_screens = 2
	b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.WINDOW)
	assert_bool(b.flow.inline_board).is_false()
	assert_bool(is_instance_valid(b.window)).is_true()


func test_dev_runs_and_tests_keep_the_board_inline() -> void:
	_screens = 2
	var b := _booth(false)
	b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.INLINE)
	assert_bool(b.flow.inline_board).is_true()
	assert_object(b.window).is_null()


func test_window_board_shows_the_live_score_only_while_playing() -> void:
	_screens = 2
	var b := _booth()
	b.refresh()
	b.live_score = 12
	b.last_rank = 3
	b._process(0.016)
	var board := b.board_view()
	assert_int(board.live_score).is_equal(12)
	assert_int(board.last_rank).is_equal(3)
	assert_int(board.footer).is_equal(Leaderboard.Footer.LIVE)
	assert_object(board.table).is_same(b.scores.table)


func test_a_window_that_never_lands_gives_the_board_back_to_attract() -> void:
	_screens = 2
	_lands = false
	var b := _booth()
	for i in 4:
		b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.INLINE)
	assert_bool(b.flow.inline_board).is_true()
	assert_object(b.window).is_null()
	# Replugging the monitor is worth another try.
	_lands = true
	_screens = 1
	b.refresh()
	_screens = 2
	b.refresh()
	assert_int(b.mode).is_equal(Booth.BoardMode.WINDOW)
	assert_bool(is_instance_valid(b.window)).is_true()


func test_board_follows_the_game_only_after_two_matching_checks() -> void:
	_screens = 3
	var b := _booth()
	b.refresh()
	var first := b.window
	assert_int(b.get("_board_screen")).is_equal(1)
	_game = 1
	b.refresh()
	assert_object(b.window).is_same(first)
	b.refresh()
	assert_int(b.get("_board_screen")).is_equal(2)
	await get_tree().process_frame
	assert_bool(is_instance_valid(first)).is_false()


func test_unknown_game_screen_changes_nothing() -> void:
	_screens = 2
	var b := _booth()
	b.refresh()
	var first := b.window
	_game = -1
	b.refresh()
	b.refresh()
	assert_object(b.window).is_same(first)
	assert_int(b.get("_board_screen")).is_equal(1)


func test_first_check_waits_for_the_game_window_to_settle() -> void:
	_screens = 2
	var b := _booth()
	b._process(1.0)
	assert_object(b.window).is_null()
	b._process(1.1)
	assert_bool(is_instance_valid(b.window)).is_true()


func test_window_board_redraws_when_the_prompt_blinks() -> void:
	_screens = 2
	var b := _booth()
	b.refresh()
	b.set("_prompt_on", not ScreenKit.prompt_visible())
	var before := b.redraws
	b._process(0.016)
	assert_int(b.redraws).is_greater(before)


func test_prompt_blinks_slower_than_three_times_a_second() -> void:
	assert_bool(ScreenKit.prompt_visible(0.0)).is_true()
	assert_bool(ScreenKit.prompt_visible(0.9)).is_false()
	assert_bool(ScreenKit.prompt_visible(1.2)).is_true()


func test_window_is_titled_for_moo() -> void:
	var b := _booth()
	b.refresh()
	assert_str(b.window.title).is_equal("Moo leaderboard")


func test_a_settled_change_of_monitors_is_announced_once() -> void:
	# The game's own window may have been moved by the system: Main puts it back.
	var b := _booth()
	var calls := [0]
	b.screens_changed.connect(func() -> void: calls[0] += 1)
	b.refresh()
	b.refresh()
	assert_int(calls[0]).is_equal(0) # the count at start is not a change
	_screens += 1
	b.refresh()
	assert_int(calls[0]).is_equal(0) # may still be settling
	b.refresh()
	b.refresh()
	assert_int(calls[0]).is_equal(1)


func test_the_board_reopens_when_its_monitor_changes_size() -> void:
	# A TV that wakes up in another resolution.
	var b := _booth()
	var size := [Vector2i(1280, 720)]
	b.screen_rect_source = func(_s: int) -> Rect2i: return Rect2i(Vector2i.ZERO, size[0])
	b.refresh()
	b.refresh()
	var before := b.window
	size[0] = Vector2i(1920, 1080)
	b.refresh()
	assert_object(b.window).is_not_null()
	assert_object(b.window).is_not_same(before)
	assert_int(b.mode).is_equal(Booth.BoardMode.WINDOW)
	var after := b.window
	b.refresh()
	assert_object(b.window).is_same(after) # a steady screen is left alone
