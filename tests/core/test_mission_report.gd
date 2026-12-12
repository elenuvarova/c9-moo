extends GdUnitTestSuite
## The report to base: what was taken and one remark, first matching rule wins.

const K := Liftable.Kind


func _haul(kinds: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: int in kinds:
		out.append({"kind": kind, "lit": false})
	return out


func test_lines_count_each_kind_in_kind_order() -> void:
	var lines := MissionReport.lines(_haul([K.COW, K.CALF, K.COW, K.SCARECROW]))
	assert_array(lines).is_equal([
		{"kind": K.CALF, "count": 1}, {"kind": K.COW, "count": 2}, {"kind": K.SCARECROW, "count": 1}])


func test_lines_of_an_empty_haul_are_empty() -> void:
	assert_array(MissionReport.lines(_haul([]))).is_empty()


func test_remark_rules_in_order() -> void:
	var cases := [
		[[], 0, 0, "You had one job."],
		[[K.DOG, K.COW], 2, 0, "The dog has taken command of the ship."],
		[[K.SCARECROW, K.LAUNDRY], 0, 0, "None of this moos."],
		[[K.COW], 45, 0, "Earth is out of cows. Well done."],
		[[K.PRIZE], 5, 0, "The one with the ribbon outranks you now."],
		[[K.COW, K.LAUNDRY], 2, 0, "The crew thanks you for the trousers."],
		[[K.COW, K.SCARECROW], 2, 0, "It does not moo. We checked."],
		[[K.COW, K.CHICKEN, K.CHICKEN, K.CHICKEN], 2, 0, "Wrong animal. Please re-read the briefing."],
		[[K.COW], 2, 2, "The slipper has been filed as evidence."],
		[[K.COW, K.CALF], 3, 1, "Acceptable. The cows seem unbothered."],
	]
	for c: Array in cases:
		assert_str(MissionReport.remark(_haul(c[0]), c[1], c[2])).is_equal(c[3])


func test_the_dog_outranks_a_big_score() -> void:
	assert_str(MissionReport.remark(_haul([K.DOG, K.COW]), 40, 0)).is_equal("The dog has taken command of the ship.")


func test_nothing_taken_outranks_everything() -> void:
	assert_str(MissionReport.remark(_haul([]), 0, 3)).is_equal("You had one job.")


func test_two_chickens_are_not_enough_for_the_chicken_remark() -> void:
	assert_str(MissionReport.remark(_haul([K.COW, K.CHICKEN, K.CHICKEN]), 2, 0)).is_equal("Acceptable. The cows seem unbothered.")


func test_the_stamp_says_how_the_night_ended() -> void:
	assert_array(Array(MissionReport.stamp(&"dawn", 0))).is_equal(["SHIFT OVER", "the rooster crowed"])
	assert_array(Array(MissionReport.stamp(&"no_lives", 3))).is_equal(["BUSTED", "caught 3 times"])
	assert_array(Array(MissionReport.stamp(&"no_lives", 5))).is_equal(["BUSTED", "caught 5 times"])
	assert_array(Array(MissionReport.stamp(&"idle", 1))).is_empty()


func test_the_top_remark_needs_half_a_point_a_second_of_night() -> void:
	var tuning := Tuning.new()
	for c: Array in [[60.0, 30], [90.0, 45], [150.0, 75]]:
		tuning.run_time_cap = c[0]
		assert_int(MissionReport.top_score(tuning)).is_equal(c[1])


func test_the_top_remark_follows_its_threshold() -> void:
	var cows := _haul([K.COW, K.COW])
	assert_str(MissionReport.remark(cows, 44, 0, 45)).is_equal("Acceptable. The cows seem unbothered.")
	assert_str(MissionReport.remark(cows, 45, 0, 45)).is_equal("Earth is out of cows. Well done.")
