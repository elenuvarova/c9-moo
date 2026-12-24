extends GdUnitTestSuite
## What the leaderboard shows under the table.


func test_window_footer_shows_the_live_score_or_invites_the_next_player() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 14))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 0))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, -1))).is_equal("prompt")


func test_attract_footer_is_the_start_prompt_and_a_plain_board_has_none() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.PROMPT, -1))).is_equal("prompt")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.NONE, 14))).is_equal("")


func test_leader_dots_stop_short_of_the_score() -> void:
	var dots := Leaderboard.leader_dots(122.0, 240.0)
	assert_float(dots[0]).is_equal(122.0)
	assert_bool(dots[-1] <= 239.0).is_true()
	assert_array(Leaderboard.leader_dots(122.0, 120.0)).is_empty()


func test_live_score_speaks_of_moos() -> void:
	# The word first, as on the night's own screen ("MOOS 14"): "1 MOOS" would read wrong.
	assert_str(Leaderboard.live_text(14)).is_equal("now playing: MOOS 14")
	assert_str(Leaderboard.live_text(1)).is_equal("now playing: MOOS 1")


func test_the_board_shows_today_s_top_ten_only() -> void:
	var table := ScoreTable.new()
	for i in 12:
		table.submit("ABC", 10 + i, 5000 + i)
	var rows := Leaderboard.shown_rows(table, 5000)
	assert_int(rows.size()).is_equal(10)
	assert_int(rows[0]["score"]).is_equal(21)
	assert_int(Leaderboard.shown_rows(table, 6000).size()).is_equal(0)


func test_a_score_outside_the_ten_is_told_so() -> void:
	assert_str(Leaderboard.yours_text(25)).is_equal("you: MOOS 25")
	assert_str(Leaderboard.yours_text(0)).is_equal("you: MOOS 0")
	assert_str(Leaderboard.yours_text(-1)).is_equal("")


func test_an_empty_board_does_not_ask_who_has_just_played_to_be_the_first() -> void:
	assert_str(Leaderboard.empty_text(-1)).is_equal("no scores yet. be the first")
	assert_str(Leaderboard.empty_text(0)).is_equal("no cows home yet")


func test_the_dots_start_after_the_widest_name() -> void:
	for name in ["WWW", "WOW", "WMW", "MMM", "III", "ABC"]:
		var end := Leaderboard.NAME_X + Style.BODY.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x
		var from := Leaderboard.dots_from(name)
		assert_float(from).override_failure_message("%s ends at %.1f, dots start at %.1f" % [name, end, from]).is_greater_equal(end + 2.0)
		# The dots of all rows stand in one set of columns.
		assert_float(fmod(from - Leaderboard.DOTS_X, 4.0)).is_equal_approx(0.0, 0.001)
	assert_float(Leaderboard.dots_from("III")).is_equal(Leaderboard.DOTS_X)


func test_a_night_of_no_points_still_gets_its_own_line() -> void:
	assert_str(Leaderboard.own_line(false, 0)).is_equal("you: MOOS 0")
	assert_str(Leaderboard.own_line(false, -1)).is_equal("")
	assert_str(Leaderboard.own_line(true, 0)).is_equal("")


func test_the_way_on_shows_only_once_the_button_counts() -> void:
	assert_str(String(Leaderboard.footer_shown(Leaderboard.Footer.CONTINUE, -1, false))).is_equal("")
	assert_str(String(Leaderboard.footer_shown(Leaderboard.Footer.CONTINUE, -1, true))).is_equal("continue")
	assert_str(String(Leaderboard.footer_shown(Leaderboard.Footer.PROMPT, -1, false))).is_equal("prompt")
