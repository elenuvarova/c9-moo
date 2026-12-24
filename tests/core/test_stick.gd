extends GdUnitTestSuite
## One push of a stick is one step, also for a stick that trembles.


func test_a_push_counts_from_half_way_and_ends_near_the_centre() -> void:
	assert_int(Stick.way(0.49, 0)).is_equal(0)
	assert_int(Stick.way(0.5, 0)).is_equal(1)
	assert_int(Stick.way(0.3, 1)).is_equal(1)
	assert_int(Stick.way(0.2, 1)).is_equal(0)
	assert_int(Stick.way(-0.5, 0)).is_equal(-1)
	assert_int(Stick.way(-0.3, -1)).is_equal(-1)


func test_a_push_the_other_way_is_a_new_push() -> void:
	assert_int(Stick.way(-0.6, 1)).is_equal(-1)
	assert_int(Stick.way(-0.3, 1)).is_equal(0)
