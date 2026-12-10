extends GdUnitTestSuite
## The beam: on while held, off when let go, never more than three flashes a second.

const DT := 1.0 / 60.0


func _beam() -> Beam:
	return Beam.new(Tuning.new())


func _hold(beam: Beam, seconds: float, held: bool) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		beam.tick(DT, held)
		t += DT


func test_press_turns_it_on() -> void:
	var beam := _beam()
	beam.tick(DT, true)
	assert_bool(beam.on).is_true()


func test_release_turns_it_off() -> void:
	var beam := _beam()
	beam.tick(DT, true)
	beam.tick(DT, false)
	assert_bool(beam.on).is_false()


func test_relight_waits_out_the_lock_then_lights_by_itself() -> void:
	var beam := _beam()
	beam.tick(DT, true)
	beam.tick(DT, false) # off at t = 0
	_hold(beam, 0.2, false)
	_hold(beam, 0.1, true) # pressed again at 0.2 s, still held at 0.3 s
	assert_bool(beam.on).is_false()
	_hold(beam, 0.07, true) # past 0.35 s
	assert_bool(beam.on).is_true()


func test_cut_stays_off_while_held_until_pressed_again() -> void:
	var beam := _beam()
	beam.tick(DT, true)
	beam.cut()
	assert_bool(beam.on).is_false()
	_hold(beam, 2.0, true)
	assert_bool(beam.on).is_false()
	beam.tick(DT, false)
	beam.tick(DT, true)
	assert_bool(beam.on).is_true()


func test_mashing_never_flashes_more_than_three_times_a_second() -> void:
	var beam := _beam()
	var lights := 0
	var was_on := false
	for frame in 60:
		beam.tick(DT, frame % 2 == 0)
		if beam.on and not was_on:
			lights += 1
		was_on = beam.on
	assert_int(lights).is_less_equal(3)
	assert_int(lights).is_greater(1)


func test_not_allowed_keeps_it_dark_but_a_held_button_is_not_a_release() -> void:
	var beam := _beam()
	beam.tick(DT, true)
	beam.cut()
	_hold(beam, 1.0, true)
	for frame in 30:
		beam.tick(DT, true, false)
	assert_bool(beam.on).is_false()
	beam.tick(DT, true)
	assert_bool(beam.on).is_false()
	beam.tick(DT, false, false)
	_hold(beam, 0.5, false)
	beam.tick(DT, true, false)
	assert_bool(beam.on).is_false()
	beam.tick(DT, true)
	assert_bool(beam.on).is_true()


func test_after_a_cut_it_says_it_waits_for_a_release() -> void:
	var beam := _beam()
	assert_bool(beam.waits_for_release()).is_false()
	beam.tick(DT, true)
	beam.cut()
	_hold(beam, 1.0, true)
	assert_bool(beam.waits_for_release()).is_true()
	beam.tick(DT, false)
	assert_bool(beam.waits_for_release()).is_false()
