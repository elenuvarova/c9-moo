extends GdUnitTestSuite
## The attract demo explains what the bot is doing, so a passer-by learns the
## game from watching: beam a cow up, let go when a window lights.


func test_demo_caption_follows_the_bot() -> void:
	assert_str(Attract.demo_caption(false, false, false)).is_equal("FLY OVER A COW")
	assert_str(Attract.demo_caption(true, false, false)).is_equal("HOLD TO BEAM UP")
	assert_str(Attract.demo_caption(false, true, false)).is_equal("WINDOW LIT: LET GO")
	assert_str(Attract.demo_caption(false, true, true)).is_equal("SHH. YOU ARE THE MOON")


func test_a_look_outranks_the_window_and_the_window_outranks_the_beam() -> void:
	assert_str(Attract.demo_caption(true, true, true)).is_equal("SHH. YOU ARE THE MOON")
	assert_str(Attract.demo_caption(true, true, false)).is_equal("WINDOW LIT: LET GO")


func test_caption_reads_the_bots_night() -> void:
	var a: Attract = auto_free(Attract.new())
	var run := Run.new(Tuning.new(), 1)
	a.run_source = func() -> Run: return run
	assert_str(a.caption()).is_equal("FLY OVER A COW")
	run.farmer.state = Watcher.State.LOOK
	assert_str(a.caption()).is_equal("SHH. YOU ARE THE MOON")
	a.run_source = func() -> Run: return null
	assert_str(a.caption()).is_equal("FLY OVER A COW")
