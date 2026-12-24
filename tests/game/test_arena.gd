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


func test_the_first_catch_of_a_night_says_why() -> void:
	var arena := _arena()
	arena.run.times_caught = 1
	arena.run.caught.emit(&"farmer", 6, Liftable.Kind.COW)
	assert_array(arena.popup_texts()).is_equal(["CAUGHT – HE SAW THE BEAM"])
	arena = _arena()
	arena.run.times_caught = 1
	arena.run.caught.emit(&"grandma", 6, Liftable.Kind.COW)
	assert_array(arena.popup_texts()).is_equal(["CAUGHT – SHE SAW THE BEAM"])


func test_a_later_catch_shows_how_far_the_cow_got() -> void:
	var arena := _arena()
	arena.run.times_caught = 2
	arena.run.caught.emit(&"farmer", 89, Liftable.Kind.COW)
	assert_array(arena.popup_texts()).contains(["CAUGHT – COW AT 89%"])


func test_a_catch_stamp_names_what_was_in_the_beam() -> void:
	var arena := _arena()
	arena.run.times_caught = 2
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
	arena.run.times_caught = 2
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


## The boxes of the floating words on screen now, by their text.
func _word_boxes(arena: Arena) -> Array:
	var out := []
	for w: Dictionary in arena.qa_popups():
		if w["kind"] == "word":
			out.append({"text": w["text"], "box": Rect2(w["x"], w["y"], w["w"], w["h"])})
	return out


## Lets the words float for their whole life and returns the first two that
## touch, as "A over B at 0.35 s"; "" when none ever does. Every word must also
## stay on the screen and under the top strip.
func _first_overlap(arena: Arena) -> String:
	for step in 70:
		var words := _word_boxes(arena)
		for i in words.size():
			var a: Rect2 = words[i]["box"]
			if a.position.x < 0.0 or a.end.x > 320.0 or a.position.y < 12.0:
				return "%s off the field at %.2f s: %s" % [words[i]["text"], step * DT, a]
			for j in range(i + 1, words.size()):
				if a.intersects(words[j]["box"]):
					return "%s over %s at %.2f s" % [words[i]["text"], words[j]["text"], step * DT]
		for p: Dictionary in arena._popups:
			p["age"] += DT
		arena._popups = arena._popups.filter(func(p: Dictionary) -> bool: return p["age"] < p["life"])
	return ""


func test_a_word_alone_floats_where_it_was_put() -> void:
	var arena := _arena()
	# Well clear of the saucer, which nothing covers.
	arena._popup(Vector2(80, 60), "DOUBLE MOO", Style.GOLD)
	var box: Rect2 = _word_boxes(arena)[0]["box"]
	assert_float(box.get_center().x).is_equal_approx(80.0, 0.6)
	assert_float(box.end.y).is_equal_approx(62.0, 0.6)


func test_two_words_at_one_spot_do_not_cover_each_other() -> void:
	var arena := _arena()
	arena._popup(Vector2(160, 24), "+2", Style.GOLD)
	arena._popup(Vector2(162, 24), "+1", Style.GOLD)
	assert_str(_first_overlap(arena)).is_equal("")


func test_the_bonus_word_keeps_clear_of_the_points_and_the_nerves() -> void:
	# Two cows under a lit window in one hold, then the button is let go: the
	# best moment of a night puts five words in one place.
	for x: float in [20.0, 90.0, 160.0, 240.0, 300.0]:
		var arena := _arena()
		var side := -1.0 if x > 160.0 else 1.0
		arena._popup(Vector2(x - 3, 24), "+4", Style.GOLD)
		arena._popup(Vector2(x - 3 + side * 42.0, 34), "NERVES ×2", Style.LAMP)
		for i in 12:
			for p: Dictionary in arena._popups:
				p["age"] += DT
		arena._popup(Vector2(x + 2, 24), "+2", Style.GOLD)
		arena._popup(Vector2(x + 2 + side * 42.0, 34), "NERVES ×2", Style.LAMP)
		arena._popup(Vector2(x, 30), "DOUBLE MOO", Style.GOLD)
		assert_int(_word_boxes(arena).size()).is_equal(5)
		assert_str(_first_overlap(arena)).override_failure_message("saucer at %d: %s" % [x, _first_overlap(arena)]).is_equal("")


func test_a_moved_word_stays_near_where_it_belongs() -> void:
	var arena := _arena()
	arena._popup(Vector2(160, 24), "+2", Style.GOLD)
	arena._popup(Vector2(160, 30), "DOUBLE MOO", Style.GOLD)
	var moved: Rect2 = _word_boxes(arena)[1]["box"]
	assert_bool(moved.intersects(_word_boxes(arena)[0]["box"])).is_false()
	assert_float(absf(moved.get_center().x - 160.0)).is_less(60.0)
	assert_float(moved.end.y).is_less(64.0)


func test_a_word_takes_its_own_spot_again_once_the_old_one_is_gone() -> void:
	var arena := _arena()
	arena._popup(Vector2(80, 30), "LET GO", Style.LAMP)
	for p: Dictionary in arena._popups:
		p["age"] = 2.0
	arena._popups = arena._popups.filter(func(p: Dictionary) -> bool: return p["age"] < p["life"])
	arena._popup(Vector2(80, 30), "LET GO", Style.LAMP)
	var box: Rect2 = _word_boxes(arena)[0]["box"]
	assert_float(box.get_center().x).is_equal_approx(80.0, 0.6)
	assert_float(box.end.y).is_equal_approx(32.0, 0.6)


## Plays `arena` with the button down for `down` seconds and up for `up`, `times` over.
func _tap_beam(arena: Arena, times: int, down := 0.1, up := 0.4) -> void:
	var held := [false]
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": held[0]}
	for n in times:
		held[0] = true
		for i in roundi(down / DT):
			arena._physics_process(DT)
		held[0] = false
		for i in roundi(up / DT):
			arena._physics_process(DT)


func test_three_short_taps_with_nothing_aboard_are_told_to_hold() -> void:
	var arena := _arena()
	_tap_beam(arena, 2)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])
	_tap_beam(arena, 1)
	assert_array(arena.popup_texts()).contains(["HOLD"])


func test_a_tapper_is_told_again_until_they_hold() -> void:
	var arena := _arena()
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 3)
	for i in 70:
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])
	_tap_beam(arena, 3)
	assert_array(arena.popup_texts()).contains(["HOLD"])


func test_a_long_hold_or_something_aboard_starts_the_count_over() -> void:
	var arena := _arena()
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 2)
	_tap_beam(arena, 1, 0.8)
	_tap_beam(arena, 2)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])
	arena = _arena()
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 2)
	var hen := Liftable.make(Liftable.Kind.CHICKEN, 160.0, arena.run.tuning)
	hen.progress = 0.95
	arena.run.liftables.assign([hen])
	_tap_beam(arena, 1)
	assert_int(arena.run.haul.size()).is_equal(1)
	_tap_beam(arena, 2)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_letting_go_for_a_lit_window_is_no_tap() -> void:
	var arena := _arena()
	arena.run.farmer.state = Watcher.State.LAMP
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 4)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_in_press_to_hold_mode_a_tapper_is_told_to_press_once() -> void:
	var arena := _arena()
	arena.toggle_hold = true
	_tap_beam(arena, 3)
	assert_array(arena.popup_texts()).contains(["PRESS ONCE"])
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_let_go_travels_with_the_saucer() -> void:
	var arena := _arena()
	arena.input_source = func() -> Dictionary: return {"move": Vector2.RIGHT, "beam": false, "blocked": true}
	for i in roundi((Arena.LET_GO_AFTER + 0.1) / DT):
		arena._physics_process(DT)
	assert_array(arena.popup_texts()).contains(["LET GO"])
	for i in 40:
		arena._physics_process(DT)
	var box: Rect2 = _word_boxes(arena)[0]["box"]
	assert_float(box.get_center().x).is_equal_approx(arena.run.ufo_pos.x, 1.5)


func test_times_two_stands_by_the_window_only_while_a_cow_is_on_its_way() -> void:
	var arena := _arena()
	var run := arena.run
	run.liftables.clear()
	run.farmer.state = Watcher.State.LAMP
	assert_bool(arena.offers_double(run.farmer)).is_false()
	var hen := Liftable.make(Liftable.Kind.CHICKEN, 160.0, run.tuning)
	hen.held = true
	run.liftables.append(hen)
	assert_bool(arena.offers_double(run.farmer)).is_false()
	var cow := Liftable.make(Liftable.Kind.COW, 160.0, run.tuning)
	cow.held = true
	run.liftables.append(cow)
	assert_bool(arena.offers_double(run.farmer)).is_true()
	assert_bool(arena.offers_double(run.grandma)).is_false()
	run.farmer.state = Watcher.State.SHADOW
	assert_bool(arena.offers_double(run.farmer)).is_true()
	run.farmer.state = Watcher.State.LOOK
	assert_bool(arena.offers_double(run.farmer)).is_false()


func test_the_lamp_falls_on_a_saucer_that_still_beams() -> void:
	var arena := _arena()
	var run := arena.run
	run.farmer.state = Watcher.State.LAMP
	assert_bool(arena.lamp_on_saucer()).is_false()
	run.beam.on = true
	assert_bool(arena.lamp_on_saucer()).is_true()
	run.farmer.state = Watcher.State.SLEEP
	assert_bool(arena.lamp_on_saucer()).is_false()


func test_nerves_have_a_sound_of_their_own() -> void:
	var arena := _arena()
	var sound: Sound = auto_free(Sound.new())
	arena.sound = sound
	var t := arena.run.tuning
	arena.run.beamed_up.emit(Liftable.make(Liftable.Kind.COW, 100.0, t), 2, false)
	arena.run.beamed_up.emit(Liftable.make(Liftable.Kind.CHICKEN, 100.0, t), 0, true)
	assert_array(sound.played).not_contains([&"nerves"])
	arena.run.beamed_up.emit(Liftable.make(Liftable.Kind.COW, 100.0, t), 4, true)
	assert_array(sound.played).contains([&"nerves", &"moo"])
	assert_bool(ResourceLoader.exists(Sound.SFX_DIR + "nerves.wav")).is_true()


func test_the_catch_stamp_stays_on_the_field_with_its_widest_line() -> void:
	var arena := _arena()
	for line in ["LONG JOHNS AT 100%", "SCARECROW AT 100%", "SHE SAW THE BEAM"]:
		arena._popups.clear()
		arena._popup(Arena.STAMP_AT, "CAUGHT – " + line, Style.DANGER, 1.2, &"stamp")
		var w: Dictionary = arena.qa_popups()[0]
		var box := Rect2(w["x"], w["y"], w["w"], w["h"])
		assert_bool(Rect2(0, 12, 320, 120).encloses(box)).is_true()
		assert_float(box.size.x).is_greater(Style.BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x)


func test_the_bots_night_behind_the_title_is_not_told_how_to_hold() -> void:
	var arena := _arena()
	arena.hints = false
	_tap_beam(arena, 6)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_a_long_hold_that_ends_under_a_lamp_starts_the_count_over() -> void:
	var arena := _arena()
	arena.run.spawning = false
	arena.run.liftables.clear()
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 2)
	arena.run.farmer.state = Watcher.State.LAMP
	_tap_beam(arena, 1, 0.8)
	arena.run.farmer.state = Watcher.State.SLEEP
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 1)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_a_tap_of_four_tenths_of_a_second_is_still_a_tap() -> void:
	var arena := _arena()
	arena.run.spawning = false
	arena.run.liftables.clear()
	_tap_beam(arena, 3, 0.4)
	assert_array(arena.popup_texts()).contains(["HOLD"])


func test_a_hold_of_seven_tenths_of_a_second_is_no_tap() -> void:
	var arena := _arena()
	arena.run.spawning = false
	arena.run.liftables.clear()
	_tap_beam(arena, 3, 0.7)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_taps_after_something_came_aboard_are_still_counted() -> void:
	var arena := _arena()
	arena.run.farmer.time_left = 60.0
	arena.run.spawning = false
	var hen := Liftable.make(Liftable.Kind.CHICKEN, 160.0, arena.run.tuning)
	hen.progress = 0.95
	arena.run.liftables.assign([hen])
	_tap_beam(arena, 1)
	assert_int(arena.run.haul.size()).is_equal(1)
	_tap_beam(arena, 3)
	assert_array(arena.popup_texts()).contains(["HOLD"])


func test_a_hold_cut_short_by_a_catch_is_no_tap() -> void:
	var arena := _arena()
	arena.run.farmer.time_left = 60.0
	_tap_beam(arena, 2)
	arena.run.farmer.state = Watcher.State.LOOK
	_tap_beam(arena, 1, 0.3)
	assert_int(arena.run.times_caught).is_equal(1)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_hold_is_said_again_only_after_three_more_taps() -> void:
	var arena := _arena()
	arena.run.farmer.time_left = 60.0
	arena.run.spawning = false
	arena.run.liftables.clear()
	_tap_beam(arena, 3)
	for i in 70:
		arena._physics_process(DT)
	_tap_beam(arena, 1)
	assert_array(arena.popup_texts()).not_contains(["HOLD"])


func test_the_lesson_of_the_first_catch_stays_long_enough_to_read() -> void:
	# Five words; the later stamps keep their shorter time.
	for c: Array in [[1, Arena.LESSON_TIME], [2, Arena.CAUGHT_TIME]]:
		var arena := _arena()
		arena.run.times_caught = c[0]
		arena.run.caught.emit(&"farmer", 40, Liftable.Kind.COW)
		assert_float(float(arena._popups[0]["life"])).is_equal(float(c[1]))
	assert_float(Arena.LESSON_TIME).is_equal_approx(2.0, 0.21)
	assert_float(Arena.CAUGHT_TIME).is_equal(1.2)
	# And it is gone before the watcher who caught you can warn again.
	var t := Tuning.new()
	assert_float(Arena.LESSON_TIME).is_less(t.stun_time + t.grace_time)


## What a word must leave in view: the saucer with its pilot.
func _covered_saucer(arena: Arena) -> String:
	var at := arena.run.ufo_pos
	# The saucer's painted pixels: 36 by 28.5 units, 14 under its point, bobbing 1.
	var saucer := Rect2(at.x - 18.0, at.y - 15.5, 36.0, 30.5)
	for step in 70:
		for w: Dictionary in _word_boxes(arena):
			if (w["box"] as Rect2).intersects(saucer):
				return "%s over the saucer at %.2f s: %s" % [w["text"], step * DT, w["box"]]
		for p: Dictionary in arena._popups:
			p["age"] += DT
		arena._popups = arena._popups.filter(func(p: Dictionary) -> bool: return p["age"] < p["life"])
	return ""


## Two cows under a lit window in one hold, and a thumb still on the button.
func _many_words(x: float) -> Arena:
	var arena := _arena()
	arena.run.ufo_pos.x = x
	var t := arena.run.tuning
	for kind: int in [Liftable.Kind.CALF, Liftable.Kind.COW]:
		arena._on_beamed_up(Liftable.make(kind, x, t), 4 if kind == Liftable.Kind.COW else 2, true)
	arena.run.combo.emit(3)
	arena._popup_over_saucer("LET GO")
	return arena


func test_words_never_lie_over_the_saucer_and_its_pilot() -> void:
	for x: float in [20.0, 64.0, 130.0, 160.0, 240.0, 300.0]:
		var arena := _many_words(x)
		assert_int(_word_boxes(arena).size()).is_equal(6)
		var covered := _covered_saucer(arena)
		assert_str(covered).override_failure_message("saucer at %d: %s" % [x, covered]).is_equal("")
		var touching := _first_overlap(_many_words(x))
		assert_str(touching).override_failure_message("saucer at %d: %s" % [x, touching]).is_equal("")


func test_words_never_lie_over_a_window_s_bang() -> void:
	var arena := _arena()
	for rect: Rect2 in [Arena.WINDOW, Arena.ATTIC]:
		arena._popups.clear()
		var bang := Arena.bang_box(rect)
		arena._popup(Vector2(bang.get_center().x, bang.end.y - 2.0), "+2", Style.GOLD)
		var box: Rect2 = _word_boxes(arena)[0]["box"]
		assert_bool(box.intersects(bang)).override_failure_message("%s over %s" % [box, bang]).is_false()


func test_a_word_keeps_off_the_catch_stamp() -> void:
	var arena := _arena()
	arena.run.times_caught = 1
	arena.run.caught.emit(&"farmer", 40, Liftable.Kind.COW)
	var w: Dictionary = arena.qa_popups()[0]
	var stamp := Rect2(w["x"], w["y"], w["w"], w["h"])
	arena._popup(Vector2(160, 70), "+2", Style.GOLD)
	assert_bool((_word_boxes(arena)[0]["box"] as Rect2).intersects(stamp)).is_false()


func test_the_warning_on_the_saucer_has_a_clear_rim() -> void:
	var arena := _arena()
	var run := arena.run
	assert_array(arena.saucer_rim()).is_empty()
	run.beam.on = true
	run.farmer.state = Watcher.State.LAMP
	var rim := arena.saucer_rim()
	assert_array(rim).is_not_empty()
	assert_that(rim[0]).is_equal(rim[rim.size() - 1]) # closed
	assert_float(Arena.RIM_WIDTH).is_equal(1.0)
	var ring := Rect2(rim[0], Vector2.ZERO)
	for point in rim:
		ring = ring.expand(point)
	# Around the saucer, under the top strip, and nowhere near a window or its "!".
	assert_bool(ring.encloses(Arena.saucer_box(run.ufo_pos).grow(-4.0))).is_true()
	assert_float(ring.position.y).is_greater(Hud.STRIP.end.y)
	for x: float in [run.tuning.ufo_min_x, run.tuning.ufo_max_x]:
		for rect: Rect2 in [Arena.WINDOW, Arena.ATTIC]:
			assert_bool(Rect2(x - ring.size.x / 2.0, ring.position.y, ring.size.x, ring.size.y).intersects(rect.merge(Arena.bang_box(rect)))).is_false()


func test_times_two_is_not_offered_while_somebody_looks() -> void:
	var arena := _arena()
	var run := arena.run
	var cow := Liftable.make(Liftable.Kind.COW, 160.0, run.tuning)
	cow.held = true
	run.liftables.assign([cow])
	run.farmer.state = Watcher.State.LOOK
	run.grandma.state = Watcher.State.LAMP
	assert_bool(arena.offers_double(run.grandma)).is_false()


func test_times_two_is_drawn_beside_the_window_that_offers_it() -> void:
	var arena := _arena()
	var run := arena.run
	assert_array(arena.times_two_spots()).is_empty()
	var cow := Liftable.make(Liftable.Kind.COW, 160.0, run.tuning)
	cow.held = true
	run.liftables.assign([cow])
	run.farmer.state = Watcher.State.SHADOW
	assert_array(arena.times_two_spots()).is_equal([Vector2(Arena.WINDOW.end.x - 2.0, Arena.WINDOW.position.y - 2.0)])


func test_the_saucer_is_lit_only_under_a_warning_with_the_beam_on() -> void:
	var arena := _arena()
	arena.run.farmer.state = Watcher.State.LAMP
	assert_array(arena.saucer_rings()).is_empty()
	arena.run.beam.on = true
	assert_array(arena.saucer_rings()).is_equal([27.0, 24.0, 21.0])


func test_a_word_for_the_hand_keeps_off_the_saucer_wherever_it_flies() -> void:
	for start: float in [20.0, 64.0, 130.0, 160.0, 240.0, 300.0]:
		var arena := _many_words(start)
		var word: Dictionary = arena._popups[-1]
		for x in range(14, 307, 4):
			arena.run.ufo_pos.x = x
			arena._carry_words()
			for age: float in [0.0, 0.5, 1.0]:
				var box := Arena.word_box(word["pos"], word["text"], age)
				var saucer := Arena.saucer_box(arena.run.ufo_pos)
				assert_bool(box.intersects(saucer)).override_failure_message("born at %d, flown to %d: %s over %s" % [start, x, box, saucer]).is_false()


func test_words_in_a_crowd_stand_two_units_apart() -> void:
	for x: float in [20.0, 64.0, 130.0, 160.0, 240.0, 300.0]:
		var boxes := _word_boxes(_many_words(x))
		for i in boxes.size():
			for j in i:
				var near: bool = (boxes[i]["box"] as Rect2).grow(1.9).intersects(boxes[j]["box"])
				assert_bool(near).override_failure_message("saucer at %d: %s and %s" % [x, boxes[i], boxes[j]]).is_false()
