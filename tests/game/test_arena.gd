extends GdUnitTestSuite
## The arena feeds its input to the Run every physics frame and reports the end.

const DT := 1.0 / 60.0


func _arena(move := Vector2.ZERO, beam := false) -> Arena:
	var arena: Arena = auto_free(load("res://scenes/game/arena.tscn").instantiate())
	add_child(arena)
	arena.input_source = func() -> Dictionary: return {"move": move, "beam": beam}
	arena.start(Tuning.new(), 3)
	return arena


func test_arena_steps_the_run_with_its_input() -> void:
	var arena := _arena(Vector2.RIGHT)
	var start := arena.run.ufo_pos.x
	for i in 20:
		arena._physics_process(DT)
	assert_float(arena.run.ufo_pos.x).is_greater(start)


func test_arena_holds_the_beam_from_its_input() -> void:
	var arena := _arena(Vector2.ZERO, true)
	arena._physics_process(DT)
	assert_bool(arena.run.beam.on).is_true()


func test_arena_reports_the_end_once() -> void:
	var arena := _arena()
	var ends := []
	arena.run_finished.connect(func(score: int, cause: StringName) -> void: ends.append(cause))
	arena.run.elapsed = arena.run.tuning.run_time_cap - 0.001
	for i in 5:
		arena._physics_process(DT)
	assert_array(ends).is_equal([&"dawn"])


func test_a_cow_aboard_pops_its_points() -> void:
	var arena := _arena()
	var cow := Liftable.make(Liftable.Kind.COW, 100.0, arena.run.tuning)
	arena.run.beamed_up.emit(cow, 4, true)
	assert_array(arena.popup_texts()).contains(["+4", "NERVES ×2"])


func test_a_catch_shows_how_far_the_cow_got() -> void:
	var arena := _arena()
	arena.run.caught.emit(&"farmer", 89, Liftable.Kind.COW)
	assert_array(arena.popup_texts()).contains(["CAUGHT – COW AT 89%"])


func test_a_catch_stamp_names_what_was_in_the_beam() -> void:
	var arena := _arena()
	arena.run.caught.emit(&"farmer", 64, Liftable.Kind.CHICKEN)
	arena.run.caught.emit(&"grandma", 30, Liftable.Kind.LAUNDRY)
	arena.run.caught.emit(&"farmer", 0, Liftable.Kind.CALF)
	arena.run.caught.emit(&"farmer", 0, -1)
	assert_array(arena.popup_texts()).contains(["CAUGHT – CHICKEN AT 64%", "CAUGHT – LONG JOHNS AT 30%", "CAUGHT – CALF AT 0%", "CAUGHT – EMPTY BEAM"])


func test_start_again_clears_the_previous_run() -> void:
	var arena := _arena()
	arena.run.caught.emit(&"farmer", 10, Liftable.Kind.COW)
	arena.start(Tuning.new(), 4)
	assert_array(arena.popup_texts()).is_empty()


func test_words_have_their_look() -> void:
	var arena := _arena()
	arena.run.caught.emit(&"farmer", 89, Liftable.Kind.COW)
	arena.run.barked.emit()
	var cow := Liftable.make(Liftable.Kind.COW, 100.0, arena.run.tuning)
	arena.run.beamed_up.emit(cow, 2, false)
	assert_str(arena.popup_kind("CAUGHT – COW AT 89%")).is_equal("stamp")
	assert_str(arena.popup_kind("WOOF")).is_equal("bubble")
	assert_str(arena.popup_kind("+2")).is_equal("word")


func test_the_rooster_crows_at_dawn_and_not_when_the_lives_run_out() -> void:
	var arena := _arena()
	var sound: Sound = auto_free(Sound.new())
	arena.sound = sound
	arena.run.finished.emit(10, &"no_lives")
	assert_array(sound.played).not_contains([&"rooster"])
	arena.run.finished.emit(10, &"dawn")
	assert_array(sound.played).contains([&"rooster"])


func test_the_beam_hums_only_while_it_is_on() -> void:
	var arena := _arena(Vector2.ZERO, true)
	var sound: Sound = auto_free(Sound.new())
	arena.sound = sound
	arena._physics_process(DT)
	assert_bool(sound.humming).is_true()
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": false}
	for i in 3:
		arena._physics_process(DT)
	assert_bool(sound.humming).is_false()


func test_a_look_that_ends_says_hm_out_loud() -> void:
	var arena := _arena()
	var sound: Sound = auto_free(Sound.new())
	arena.sound = sound
	arena._was[&"farmer"] = Watcher.State.LOOK
	arena.run.farmer.state = Watcher.State.SLEEP
	arena._watch_windows()
	assert_array(sound.played).contains([&"hm", &"shutters"])


func test_the_farmer_raises_the_slipper_then_throws_it() -> void:
	var arena := _arena()
	arena.run.caught.emit(&"farmer", 50, Liftable.Kind.COW)
	assert_bool(arena.slipper_in_hand()).is_true()
	for i in 12:
		arena._physics_process(DT)
	assert_bool(arena.slipper_in_hand()).is_false()


## A player still holding after a catch is told to let go once the tumble ends,
## and again every few seconds while they keep holding.
func test_holding_after_a_catch_asks_to_let_go() -> void:
	var arena := _arena(Vector2.ZERO, true)
	arena._physics_process(DT)
	arena.run.beam.cut()
	arena.run.stun_left = 0.5
	for i in 20:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).not_contains(["LET GO"])
	for i in 20:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).contains(["LET GO"])
	for i in 60:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).not_contains(["LET GO"])
	for i in 80:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).contains(["LET GO"])


func test_letting_go_after_a_catch_never_asks() -> void:
	var held := [true]
	var arena := _arena()
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": held[0]}
	arena._physics_process(DT)
	arena.run.beam.cut()
	held[0] = false
	for i in 120:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).not_contains(["LET GO"])


func test_the_hum_stops_when_the_night_ends_with_the_button_held() -> void:
	var arena := _arena(Vector2.ZERO, true)
	var sound: Sound = auto_free(Sound.new())
	arena.sound = sound
	arena._physics_process(DT)
	assert_bool(sound.humming).is_true()
	arena.run.is_over = true
	arena._physics_process(DT)
	assert_bool(sound.humming).is_false()


func test_a_speech_bubble_sits_over_its_speaker_and_stays_on_screen() -> void:
	var t := Tuning.new()
	var dog := Vector2(t.dog_x, t.ground_y) + Arena.DOG_MOUTH
	for tip in [dog, Arena.WINDOW.get_center() + Vector2(2, -3), Arena.ATTIC.get_center() + Vector2(2, -3)]:
		for text in ["WOOF", "Hm."]:
			var box := Arena.bubble_box(tip, Style.BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x)
			assert_bool(Rect2(0, 0, 320, 180).encloses(box)).is_true()
			assert_float(box.end.y).is_less_equal(tip.y - Arena.BUBBLE_TAIL + 0.01)
			assert_bool(box.position.x <= tip.x and tip.x <= box.end.x).is_true()
