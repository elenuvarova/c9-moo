extends GdUnitTestSuite
## Everything the beam can pull, with the numbers from the design table.

const K := Liftable.Kind


func test_make_uses_the_design_numbers_for_every_kind() -> void:
	var tuning := Tuning.new()
	var expected := {
		K.CALF: [1, 1.2, 5.0], K.COW: [2, 2.0, 8.0], K.PRIZE: [5, 3.2, 9.0],
		K.CHICKEN: [0, 0.4, 3.0], K.SCARECROW: [0, 1.5, 5.0],
		K.LAUNDRY: [0, 0.6, 6.0], K.DOG: [0, 1.5, 5.0],
	}
	for kind: int in expected:
		var item := Liftable.make(kind, 100.0, tuning)
		assert_int(item.kind).is_equal(kind)
		assert_float(item.x).is_equal(100.0)
		assert_int(item.value).is_equal(expected[kind][0])
		assert_float(item.lift_time).is_equal_approx(expected[kind][1], 0.0001)
		assert_float(item.half_width).is_equal_approx(expected[kind][2], 0.0001)
		assert_float(item.progress).is_equal(0.0)
		assert_bool(item.held).is_false()


func test_only_calves_cows_and_the_prize_cow_are_cows() -> void:
	var tuning := Tuning.new()
	for kind in K.values():
		var cow: bool = kind in [K.CALF, K.COW, K.PRIZE]
		assert_bool(Liftable.make(kind, 0.0, tuning).is_cow()).is_equal(cow)
