extends GdUnitTestSuite
## What the leaderboard shows under the table.


func test_window_footer_shows_the_live_score_or_invites_the_next_player() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 14))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 0))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, -1))).is_equal("prompt")


func test_attract_footer_is_the_start_prompt_and_the_board_screen_has_none() -> void:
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
