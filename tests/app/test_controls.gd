extends GdUnitTestSuite
## Arrows, WASD and a gamepad move; space, enter, Z and pad A hold the beam.


func before_test() -> void:
	Controls.ensure()


func test_all_actions_exist() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"beam"]:
		assert_bool(InputMap.has_action(action)).override_failure_message(str(action)).is_true()


func _has_key(action: StringName, key: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == key:
			return true
	return false


func test_arrows_and_wasd_move() -> void:
	assert_bool(_has_key(&"move_left", KEY_LEFT)).is_true()
	assert_bool(_has_key(&"move_left", KEY_A)).is_true()
	assert_bool(_has_key(&"move_up", KEY_UP)).is_true()
	assert_bool(_has_key(&"move_up", KEY_W)).is_true()


func test_beam_keys() -> void:
	for key in [KEY_SPACE, KEY_ENTER, KEY_Z]:
		assert_bool(_has_key(&"beam", key)).override_failure_message(str(key)).is_true()


func test_gamepad_a_beams() -> void:
	var found := false
	for e in InputMap.action_get_events(&"beam"):
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
			found = true
	assert_bool(found).is_true()


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"beam").size()
	Controls.ensure()
	assert_int(InputMap.action_get_events(&"beam").size()).is_equal(before)
