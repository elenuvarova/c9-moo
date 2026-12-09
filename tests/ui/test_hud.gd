extends GdUnitTestSuite
## The night clock: 00:00 at the start, 05:00 at the run cap, whatever the cap.


func test_clock_follows_the_cap() -> void:
	for c: Array in [[0.0, 90.0, "00:00"], [45.0, 90.0, "02:30"], [90.0, 90.0, "05:00"], [60.0, 60.0, "05:00"], [75.0, 150.0, "02:30"], [200.0, 90.0, "05:00"]]:
		assert_str(Hud.clock_text(c[0], c[1])).is_equal(c[2])
