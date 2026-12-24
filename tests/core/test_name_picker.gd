extends GdUnitTestSuite
## Arrow-key selection for the three-letter leaderboard name.


func test_up_advances_the_current_letter() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")


func test_down_wraps_a_to_z() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.DOWN, false)
	assert_str(picker.name()).is_equal("ZAA")


func test_right_changes_the_active_cell() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.RIGHT, false)
	assert_int(picker.slot).is_equal(1)
	picker.tick(0.016, Vector2.ZERO, false)
	picker.tick(0.016, Vector2.RIGHT, false)
	assert_int(picker.slot).is_equal(2)


func test_button_confirms_after_moving_to_the_third_cell() -> void:
	var picker := NamePicker.new()
	for i in 2:
		picker.tick(0.016, Vector2.RIGHT, false)
		picker.tick(0.016, Vector2.ZERO, false)
	assert_int(picker.slot).is_equal(2)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_true()


func test_button_moves_to_the_next_letter_before_it_saves() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_false()
	assert_int(picker.slot).is_equal(1)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_false()
	assert_int(picker.slot).is_equal(2)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_true()
	assert_str(picker.name()).is_equal("BAA")


func test_held_arrow_repeats_after_a_pause() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false) # B at once
	for i in 20: # 0.32 s more: still inside the pause
		picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")
	for i in 30: # 0.48 s of repeats at 0.12 s
		picker.tick(0.016, Vector2.UP, false)
	# About four repeats; the exact count depends on float rounding at the edges.
	assert_int(NamePicker.ALPHABET.find(picker.name().substr(0, 1))).is_between(4, 6)
	assert_bool(picker.last_slot()).is_false()


func test_a_rude_name_is_saved_as_moo() -> void:
	for rude in ["ASS", "FCK", "KKK"]:
		assert_str(NamePicker.clean(rude)).is_equal("MOO")
	for fine in ["AAA", "BOB", "COW", "ZZZ"]:
		assert_str(NamePicker.clean(fine)).is_equal(fine)


func test_every_blocked_name_is_saved_as_moo_and_ordinary_ones_are_kept() -> void:
	for word in NamePicker.BLOCKED:
		assert_str(NamePicker.clean(word)).is_equal("MOO")
	for word in ["MOO", "COW", "ELE", "UFO"]:
		assert_str(NamePicker.clean(word)).is_equal(word)


func test_left_and_right_wrap_around_the_three_letters() -> void:
	var p := NamePicker.new()
	p.tick(0.1, Vector2.LEFT, false)
	assert_int(p.slot).is_equal(2)
	p.tick(0.1, Vector2.ZERO, false)
	p.tick(0.1, Vector2.RIGHT, false)
	assert_int(p.slot).is_equal(0)


func test_letters_do_not_race_after_a_hitch() -> void:
	# The computer froze for three seconds with an arrow held: one step, not a
	# step every frame until the missed repeats are used up.
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")
	picker.tick(3.0, Vector2.UP, false)
	assert_str(picker.name()).is_equal("CAA")
	for i in 5:
		picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("CAA")


func test_a_direction_held_as_the_screen_opens_is_not_a_push() -> void:
	var picker := NamePicker.new(Vector2.LEFT)
	for i in 60:
		picker.tick(1.0 / 60.0, Vector2.LEFT, false)
	assert_int(picker.slot).is_equal(0)
	picker.tick(1.0 / 60.0, Vector2.ZERO, false)
	picker.tick(1.0 / 60.0, Vector2.LEFT, false)
	assert_int(picker.slot).is_equal(2)


func test_up_held_as_the_screen_opens_spins_no_letter() -> void:
	var picker := NamePicker.new(Vector2.UP)
	for i in 120:
		picker.tick(1.0 / 60.0, Vector2.UP, false)
	assert_str(picker.name()).is_equal("AAA")
	picker.tick(1.0 / 60.0, Vector2.ZERO, false)
	picker.tick(1.0 / 60.0, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")


func test_the_other_way_works_while_one_direction_is_still_held_from_before() -> void:
	var picker := NamePicker.new(Vector2.LEFT)
	picker.tick(1.0 / 60.0, Vector2.LEFT, false)
	picker.tick(1.0 / 60.0, Vector2.RIGHT, false)
	assert_int(picker.slot).is_equal(1)


func test_a_trembling_stick_is_one_push() -> void:
	var picker := NamePicker.new()
	for i in 60:
		picker.tick(1.0 / 60.0, Vector2(0.48 if i % 2 == 0 else 0.52, 0.0), false)
	assert_int(picker.slot).is_equal(1)
	# Up and down repeat while held, at the pace of a steady stick.
	var steady := NamePicker.new()
	var worn := NamePicker.new()
	steady.tick(1.0 / 60.0, Vector2(0.0, -0.52), false)
	worn.tick(1.0 / 60.0, Vector2(0.0, -0.52), false)
	for i in 60:
		steady.tick(1.0 / 60.0, Vector2(0.0, -0.52), false)
		worn.tick(1.0 / 60.0, Vector2(0.0, -0.48 if i % 2 == 0 else -0.52), false)
	assert_str(worn.name()).is_equal(steady.name())


func test_a_trembling_stick_held_as_the_screen_opens_is_not_a_push() -> void:
	var picker := NamePicker.new(Vector2(0.52, 0.0))
	for i in 60:
		picker.tick(1.0 / 60.0, Vector2(0.48 if i % 2 == 0 else 0.52, 0.0), false)
	assert_int(picker.slot).is_equal(0)
