extends GdUnitTestSuite
## Toggle-hold: off passes the button through; on, a press latches and the
## next press lets go.


func test_off_passes_the_button_through() -> void:
	var h := HoldToggle.new()
	assert_bool(h.filter(true)).is_true()
	assert_bool(h.filter(false)).is_false()


func test_on_latches_until_the_next_press() -> void:
	var h := HoldToggle.new()
	h.enabled = true
	assert_bool(h.filter(true)).is_true()
	assert_bool(h.filter(false)).is_true()
	assert_bool(h.filter(false)).is_true()
	assert_bool(h.filter(true)).is_false()
	assert_bool(h.filter(false)).is_false()


func test_reset_ignores_a_press_that_was_already_down() -> void:
	var h := HoldToggle.new()
	h.enabled = true
	h.reset(true)
	assert_bool(h.filter(true)).is_false()
	assert_bool(h.filter(false)).is_false()
	assert_bool(h.filter(true)).is_true()
