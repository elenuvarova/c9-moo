extends GdUnitTestSuite
## What the name screen tells about the score it is for.


func test_only_the_first_place_is_a_new_high_score() -> void:
	assert_str(NameEntry.heading(1)).is_equal("NEW HIGH SCORE")
	for place in [2, 6, 10]:
		assert_str(NameEntry.heading(place)).is_equal("TOP TEN")


func test_the_score_and_the_place_are_said() -> void:
	assert_str(NameEntry.place_text(1, 6)).is_equal("MOOS 1, #6 TODAY")
	assert_str(NameEntry.place_text(25, 1)).is_equal("MOOS 25, #1 TODAY")


func test_every_line_fits_the_panel() -> void:
	for line in [NameEntry.HINT, NameEntry.place_text(188, 10)]:
		assert_float(Style.BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x).is_less(NameEntry.BOX.size.x - 12.0)


func test_the_prompt_reads_as_a_sentence_and_fits_the_panel() -> void:
	assert_str(NameEntry.after_word(false)).is_equal("FOR NEXT LETTER")
	assert_str(NameEntry.after_word(true)).is_equal("TO SAVE")
	# "PRESS SPACE FOR NEXT LETTER" at a computer, the round button (12 units) elsewhere.
	var wide := func(s: String) -> float: return Style.DISPLAY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_SIZE).x
	for gap: float in [12.0, wide.call("SPACE") + 8.0]:
		assert_float(wide.call("PRESS") + gap + wide.call(NameEntry.after_word(false))).is_less(NameEntry.BOX.size.x - 12.0)


func test_the_heading_is_that_of_the_place_being_named() -> void:
	var entry: NameEntry = auto_free(NameEntry.new())
	entry.flow = BoothFlow.new(Tuning.new(), ScoreTable.new())
	entry.flow.place = 4
	assert_str(entry.title()).is_equal("TOP TEN")


func test_the_prompt_names_the_key_or_leaves_room_for_the_round_button() -> void:
	var word := ScreenKit.button_word
	ScreenKit.button_word = ""
	var round_one := ScreenKit.prompt_layout("PRESS", "TO SAVE")
	ScreenKit.button_word = "SPACE"
	var key := ScreenKit.prompt_layout("PRESS", "TO SAVE")
	ScreenKit.button_word = word
	assert_str(round_one.word).is_empty()
	assert_float(round_one.gap).is_equal(12.0)
	assert_str(key.word).is_equal("SPACE")
	assert_float(key.gap).is_greater(Style.DISPLAY.get_string_size("SPACE", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_SIZE).x)


func test_the_countdown_promises_a_save_only_when_there_will_be_one() -> void:
	assert_str(NameEntry.countdown_text(3, true)).is_equal("auto-save in 3")
	assert_str(NameEntry.countdown_text(3, false)).is_equal("closing in 3")
