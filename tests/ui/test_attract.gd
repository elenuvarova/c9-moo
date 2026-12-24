extends GdUnitTestSuite
## The attract demo explains what the bot is doing, so a passer-by learns the
## game from watching: beam a cow up, let go when a window lights.


func test_demo_caption_follows_the_bot() -> void:
	assert_str(Attract.demo_caption(false, false, false)).is_equal("FLY OVER A COW")
	assert_str(Attract.demo_caption(true, false, false)).is_equal("HOLD TO BEAM UP")
	assert_str(Attract.demo_caption(false, true, false)).is_equal("LIT WINDOW: LET GO")
	assert_str(Attract.demo_caption(false, true, true)).is_equal("SHH. YOU ARE THE MOON")


func test_a_look_outranks_the_window_and_the_window_outranks_the_beam() -> void:
	assert_str(Attract.demo_caption(true, true, true)).is_equal("SHH. YOU ARE THE MOON")
	assert_str(Attract.demo_caption(true, true, false)).is_equal("LIT WINDOW: LET GO")


func test_caption_reads_the_bots_night() -> void:
	var a: Attract = auto_free(Attract.new())
	var run := Run.new(Tuning.new(), 1)
	a.run_source = func() -> Run: return run
	assert_str(a.caption()).is_equal("FLY OVER A COW")
	run.farmer.state = Watcher.State.LOOK
	assert_str(a.caption()).is_equal("SHH. YOU ARE THE MOON")
	a.run_source = func() -> Run: return null
	assert_str(a.caption()).is_equal("FLY OVER A COW")


func test_in_press_to_hold_mode_the_words_say_press() -> void:
	assert_str(Attract.demo_caption(true, false, false, true)).is_equal("PRESS TO BEAM UP")
	assert_str(Attract.demo_caption(true, true, false, true)).is_equal("LIT WINDOW: PRESS AGAIN")
	assert_str(Attract.demo_caption(false, true, true, true)).is_equal("SHH. YOU ARE THE MOON")
	assert_array(Array(Attract.rules(false))).is_equal(["HOLD: beam a cow up", "LIT WINDOW: let go, be the moon"])
	assert_array(Array(Attract.rules(true))).is_equal(["PRESS: beam a cow up", "LIT WINDOW: press again, be the moon"])
	for line in Attract.rules(true):
		assert_float(Style.BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x).is_less(228.0)


func test_the_demo_strip_leaves_the_saucer_its_words_and_the_farm_in_view() -> void:
	var tuning := Tuning.new()
	var strip := Attract.STRIP
	assert_bool(Rect2(0, 0, 320, 180).encloses(strip)).is_true()
	# Cows, the dog and the junk stand on the ground line; the kennel reaches a unit below it.
	assert_float(strip.position.y).is_greater_equal(tuning.ground_y + 1.0)
	# The words stand in it on one line, clear of the screen's edge: a stand's TV may trim it.
	assert_float(Attract.STRIP_LINE - 8.0).is_greater_equal(strip.position.y + 2.0)
	assert_float(Attract.STRIP_LINE).is_less_equal(strip.end.y - 4.0)


func test_the_demo_caption_and_the_prompt_stand_side_by_side() -> void:
	var widest := 0.0
	for toggle: bool in [false, true]:
		for bot: Array in [[false, false, false], [true, false, false], [false, true, false], [false, true, true]]:
			var words := Attract.demo_caption(bot[0], bot[1], bot[2], toggle)
			widest = maxf(widest, Style.BODY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x)
	for word: String in ["", "SPACE"]:
		ScreenKit.button_word = word
		var at := Attract.strip_prompt()
		var end: float = at.x + at.w1 + at.gap + at.w2
		assert_float(at.x).override_failure_message("button '%s'" % word).is_greater_equal(Attract.STRIP_SIDE + widest + 12.0)
		assert_float(end).override_failure_message("button '%s'" % word).is_equal_approx(320.0 - Attract.STRIP_SIDE, 0.01)
	ScreenKit.button_word = ""


func test_the_demo_caption_of_a_press_to_hold_booth_says_press() -> void:
	var a: Attract = auto_free(Attract.new())
	var run := Run.new(Tuning.new(), 1)
	a.run_source = func() -> Run: return run
	a.toggle_hold = true
	run.beam.on = true
	assert_str(a.caption()).is_equal("PRESS TO BEAM UP")


func test_the_title_of_a_press_to_hold_booth_says_press() -> void:
	var a: Attract = auto_free(Attract.new())
	assert_str(a.title_rules()[0]).is_equal("HOLD: beam a cow up")
	a.toggle_hold = true
	assert_str(a.title_rules()[0]).is_equal("PRESS: beam a cow up")
