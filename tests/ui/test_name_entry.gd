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
