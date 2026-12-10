extends GdUnitTestSuite
## The saucer's tumble after a catch and its swap to and from the moon face:
## every look starts and ends at rest, so nothing jumps.

const STUN := 1.0


func test_every_tumble_ends_upright_in_place() -> void:
	for look in UfoMotion.TUMBLE_NAMES.size():
		var pose := UfoMotion.tumble(look, 0.0, STUN)
		assert_float(pose["angle"]).is_equal_approx(0.0, 0.0001)
		assert_vector(pose["offset"]).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.0001)
		assert_bool(pose["stars"]).is_false()


func test_every_tumble_actually_moves_while_stunned() -> void:
	for look in UfoMotion.TUMBLE_NAMES.size():
		var pose := UfoMotion.tumble(look, STUN * 0.6, STUN)
		var moved := absf(pose["angle"]) > 0.05 or (pose["offset"] as Vector2).length() > 0.5
		assert_bool(moved).override_failure_message("look %d stands still" % look).is_true()


func test_tumble_stays_near_the_saucer() -> void:
	for look in UfoMotion.TUMBLE_NAMES.size():
		for i in 21:
			var pose := UfoMotion.tumble(look, STUN * i / 20.0, STUN)
			assert_float((pose["offset"] as Vector2).length()).is_less_equal(12.0)


func test_every_swap_settles_at_full_size() -> void:
	for look in UfoMotion.SWAP_NAMES.size():
		var swap := UfoMotion.swap(look, UfoMotion.SWAP_TIME)
		assert_vector(swap["scale"]).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.0001)
		assert_float(swap["puff"]).is_less(0.0)
		swap = UfoMotion.swap(look, 5.0)
		assert_vector(swap["scale"]).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.0001)


func test_swap_never_turns_the_saucer_inside_out() -> void:
	for look in UfoMotion.SWAP_NAMES.size():
		for i in 21:
			var s: Vector2 = UfoMotion.swap(look, UfoMotion.SWAP_TIME * i / 20.0)["scale"]
			assert_float(s.x).is_greater_equal(0.0)
			assert_float(s.y).is_greater_equal(0.0)
