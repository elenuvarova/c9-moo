extends GdUnitTestSuite
## Game-feel helpers: shake, squash and pop stay within sane bounds.


func test_no_trauma_means_no_shake() -> void:
	for t in [0.0, 0.3, 1.7]:
		assert_vector(Juice.shake(0.0, t)).is_equal(Vector2.ZERO)


func test_shake_stays_within_its_maximum() -> void:
	for i in 200:
		var offset := Juice.shake(1.0, i * 0.013, 3.0)
		assert_float(absf(offset.x)).is_less_equal(3.0)
		assert_float(absf(offset.y)).is_less_equal(3.0)


func test_trauma_decays_to_zero_and_stops() -> void:
	assert_float(Juice.decay(0.5, 0.1)).is_equal_approx(0.2, 0.0001)
	assert_float(Juice.decay(0.1, 1.0)).is_equal(0.0)


func test_pop_starts_at_zero_overshoots_and_settles() -> void:
	assert_float(Juice.pop(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(Juice.pop(0.5)).is_greater(1.0)
	assert_float(Juice.pop(1.0)).is_equal(1.0)
	assert_float(Juice.pop(2.0)).is_equal(1.0)


func test_arc_starts_and_ends_on_its_points_and_rises_between() -> void:
	var from := Vector2(40, 140)
	var to := Vector2(200, 60)
	assert_vector(Juice.arc(from, to, 0.0, 30.0)).is_equal_approx(from, Vector2.ONE * 0.001)
	assert_vector(Juice.arc(from, to, 1.0, 30.0)).is_equal_approx(to, Vector2.ONE * 0.001)
	var mid := Juice.arc(from, to, 0.5, 30.0)
	assert_float(mid.x).is_equal_approx(120.0, 0.001)
	# Above the straight line by the arc's height.
	assert_float(mid.y).is_equal_approx(100.0 - 30.0, 0.001)
	assert_vector(Juice.arc(from, to, 2.0, 30.0)).is_equal_approx(to, Vector2.ONE * 0.001)
