extends GdUnitTestSuite
## Score ordering, name cleanup, persistence data and local-day filtering.


func test_higher_scores_come_first_and_earlier_ties_win() -> void:
	var table := ScoreTable.new()
	table.submit("LATE", 150, 200)
	table.submit("EAR", 150, 100)
	table.submit("LOW", 90, 50)
	var rows := table.top(3)
	assert_array(rows.map(func(row: Dictionary) -> String: return row["name"])).is_equal(["EAR", "LAT", "LOW"])
	assert_array(rows.map(func(row: Dictionary) -> int: return row["time"])).is_equal([100, 200, 50])


func test_names_are_exactly_three_ascii_letters() -> void:
	assert_str(ScoreTable.clean_name("ab1")).is_equal("ABA")
	assert_str(ScoreTable.clean_name("zqxmore")).is_equal("ZQX")
	assert_str(ScoreTable.clean_name("")).is_equal("AAA")


func test_empty_and_malformed_json_make_an_empty_table() -> void:
	for text in ["", "not json", "[]", "{\"entries\":\"wrong type\"}"]:
		var table: ScoreTable = ScoreTable.from_json(text)
		assert_array(table.top(ScoreTable.MAX_ENTRIES)).is_empty()


func test_rude_names_saved_before_the_filter_are_shown_as_moo() -> void:
	var table := ScoreTable.from_json('{"version":1,"entries":[{"name":"ASS","score":99,"time":5}]}')
	assert_str(table.top(1)[0]["name"]).is_equal("MOO")


func test_table_is_trimmed_to_one_hundred_entries() -> void:
	var table := ScoreTable.new()
	for score in 101:
		table.submit("ABC", score, score)
	var rows := table.top(ScoreTable.MAX_ENTRIES + 1)
	assert_int(rows.size()).is_equal(ScoreTable.MAX_ENTRIES)
	assert_int(rows[0]["score"]).is_equal(100)
	assert_int(rows[-1]["score"]).is_equal(1)


func test_top_filters_by_timestamp() -> void:
	var table := ScoreTable.new()
	table.submit("OLD", 300, 100)
	table.submit("TOD", 200, 200)
	table.submit("NEW", 100, 300)
	var rows := table.top(10, 200)
	assert_array(rows.map(func(row: Dictionary) -> String: return row["name"])).is_equal(["TOD", "NEW"])


func test_qualifies_requires_positive_score_and_beats_tenth_place() -> void:
	var table := ScoreTable.new()
	assert_bool(table.qualifies(0)).is_false()
	assert_bool(table.qualifies(1)).is_true()
	for i in 10:
		table.submit("ABC", 100 - i * 10, 100 + i)
	assert_bool(table.qualifies(10)).is_false()
	assert_bool(table.qualifies(11)).is_true()


func test_day_start_respects_positive_and_negative_timezone_offsets() -> void:
	var jan_1_midnight := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var jan_2_midnight := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 2, "hour": 0, "minute": 0, "second": 0})
	var utc_time := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 2, "hour": 0, "minute": 30, "second": 0})
	assert_int(ScoreTable.day_start(utc_time, 60)).is_equal(jan_2_midnight - 3600)
	assert_int(ScoreTable.day_start(utc_time, -120)).is_equal(jan_1_midnight + 7200)


func test_json_round_trip_keeps_cleaned_entries() -> void:
	var table := ScoreTable.new()
	table.submit("ab1", 75, 1234)
	var restored: ScoreTable = ScoreTable.from_json(table.to_json())
	assert_array(restored.top(1)).is_equal([{"name": "ABA", "score": 75, "time": 1234, "pilot": "green"}])

func test_any_since_says_whether_a_day_has_scores_without_copying() -> void:
	var table := ScoreTable.new()
	assert_bool(table.any_since(0)).is_false()
	table.submit("ELE", 31, 100)
	assert_bool(table.any_since(0)).is_true()
	assert_bool(table.any_since(100)).is_true()
	assert_bool(table.any_since(101)).is_false()


func test_a_full_table_drops_earlier_days_before_today() -> void:
	var table := ScoreTable.new()
	for i in ScoreTable.MAX_ENTRIES:
		table.submit("OLD", 500 + i, i)
	var place := table.submit("NEW", 1, 1000, 1000)
	assert_int(place).is_equal(1)
	assert_array(table.top(10, 1000).map(func(row: Dictionary) -> String: return row["name"])).is_equal(["NEW"])
	assert_int(table.top(ScoreTable.MAX_ENTRIES + 1).size()).is_equal(ScoreTable.MAX_ENTRIES)
	# The all-time best survives.
	assert_int(table.top(1)[0]["score"]).is_equal(500 + ScoreTable.MAX_ENTRIES - 1)


func test_place_counts_only_scores_since_the_given_time() -> void:
	var table := ScoreTable.new()
	table.submit("OLD", 900, 10)
	table.submit("ONE", 50, 1000, 1000)
	assert_int(table.submit("TWO", 40, 1001, 1000)).is_equal(2)
	assert_int(table.submit("TOP", 60, 1002, 1000)).is_equal(1)


func test_trimming_to_one_hundred_never_drops_the_all_time_best() -> void:
	var table := ScoreTable.new()
	table.submit("ELE", 1000, 1)
	for i in 120:
		table.submit("BOB", 10 + i % 50, 1000 + i, 1000)
	assert_int(table.top(200).size()).is_equal(100)
	assert_str(table.top(1)[0]["name"]).is_equal("ELE")
	assert_int(table.top(1)[0]["score"]).is_equal(1000)


func test_a_score_keeps_its_pilot() -> void:
	var table := ScoreTable.new()
	table.submit("ELE", 31, 100, 0, &"cyclops")
	table.submit("BOB", 20, 101)
	var rows := table.top(2)
	assert_str(String(rows[0]["pilot"])).is_equal("cyclops")
	assert_str(String(rows[1]["pilot"])).is_equal("green")


func test_pilots_survive_the_file_and_old_or_odd_records_fly_green() -> void:
	var table := ScoreTable.new()
	table.submit("ELE", 31, 100, 0, &"jelly")
	var again := ScoreTable.from_json(table.to_json())
	assert_str(String(again.top(1)[0]["pilot"])).is_equal("jelly")
	var old := ScoreTable.from_json('{"version":1,"entries":[{"name":"OLD","score":9,"time":1},{"name":"ODD","score":8,"time":2,"pilot":"martian"},{"name":"NUM","score":7,"time":3,"pilot":4}]}')
	for row in old.top(3):
		assert_str(String(row["pilot"])).is_equal("green")


func test_scores_from_a_clock_that_ran_ahead_are_not_todays() -> void:
	# The booth computer's clock was three days ahead for an hour, then corrected.
	var today := 1_000_000
	var table := ScoreTable.new()
	table.submit("FUT", 900, today + 3 * 86400)
	assert_bool(table.any_since(today)).is_false()
	assert_int(table.submit("NOW", 100, today + 600, today)).is_equal(1)
	assert_array(table.top(5, today).map(func(r: Dictionary) -> String: return r["name"])).is_equal(["NOW"])
	assert_bool(table.qualifies(1, 1, today)).is_false()
	assert_bool(table.qualifies(101, 1, today)).is_true()
	# A day with the clocks going back has 25 hours.
	table.submit("LAT", 50, today + 24 * 3600 + 1800, today)
	assert_int(table.top(5, today).size()).is_equal(2)
	# With no day asked for, every score counts.
	assert_str(table.top(1)[0]["name"]).is_equal("FUT")


func test_a_saved_table_is_told_from_damage() -> void:
	assert_bool(ScoreTable.is_table('{"version":1,"entries":[]}')).is_true()
	assert_bool(ScoreTable.is_table(ScoreTable.new().to_json())).is_true()
	for damage in ["", "{broken", "[]", '{"version":1}', '{"entries":3}', "locked"]:
		assert_bool(ScoreTable.is_table(damage)).override_failure_message(damage).is_false()


func test_merging_takes_in_the_scores_it_does_not_have_once() -> void:
	var mine := ScoreTable.new()
	mine.submit("ABC", 10, 1000)
	mine.submit("DEF", 30, 1001, 0, &"jelly")
	var other := ScoreTable.from_json(mine.to_json())
	other.submit("GHI", 20, 1002)
	mine.submit("JKL", 5, 1003)
	mine.merge(other)
	assert_array(mine.top(10).map(func(r: Dictionary) -> String: return r["name"])).is_equal(["DEF", "GHI", "ABC", "JKL"])
	assert_str(mine.top(1)[0]["pilot"]).is_equal("jelly")
	mine.merge(other)
	assert_int(mine.top(10).size()).is_equal(4)


func test_a_full_table_of_future_scores_keeps_todays_new_one() -> void:
	# The clock ran ahead for a busy day, then was corrected.
	var today := 1_000_000
	var table := ScoreTable.new()
	for i in ScoreTable.MAX_ENTRIES:
		table.submit("FUT", 500 + i, today + 3 * 86400 + i)
	assert_int(table.submit("NEW", 1, today + 60, today)).is_equal(1)
	assert_bool(table.any_since(today)).is_true()
	assert_int(table.top(ScoreTable.MAX_ENTRIES + 1).size()).is_equal(ScoreTable.MAX_ENTRIES)
	# The all-time best survives.
	assert_int(table.top(1)[0]["score"]).is_equal(500 + ScoreTable.MAX_ENTRIES - 1)
