extends GdUnitTestSuite
## The mission report screen: where the haul pictures go, and which sprite
## stands for each kind of cargo.

const K := Liftable.Kind


func _lines(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		out.append({"kind": K.values()[i], "count": 1})
	return out


func test_one_kind_sits_in_the_middle() -> void:
	assert_array(MissionReportView.layout(_lines(1))).is_equal([Vector2(160, 80)])


func test_three_kinds_are_forty_apart_around_the_middle() -> void:
	assert_array(MissionReportView.layout(_lines(3))).is_equal([Vector2(120, 80), Vector2(160, 80), Vector2(200, 80)])


func test_seven_kinds_fill_the_row_symmetrically() -> void:
	var cells := MissionReportView.layout(_lines(7))
	assert_int(cells.size()).is_equal(7)
	assert_float(cells[0].x).is_equal(40.0)
	assert_float(cells[6].x).is_equal(280.0)
	for i in 7:
		assert_float(cells[i].x + cells[6 - i].x).is_equal(320.0)
		assert_float(cells[i].y).is_equal(80.0)


func test_no_haul_has_no_cells() -> void:
	assert_array(MissionReportView.layout(_lines(0))).is_empty()


func test_every_kind_has_a_sprite_key() -> void:
	var keys := {}
	for kind in K.values():
		keys[kind] = String(ScreenKit.kind_key(kind))
	assert_dict(keys).is_equal({
		K.CALF: "calf", K.COW: "cow", K.PRIZE: "prize", K.CHICKEN: "chicken",
		K.SCARECROW: "scarecrow", K.LAUNDRY: "laundry", K.DOG: "dog",
	})
	for kind in K.values():
		assert_bool(Style.SPRITES.has(keys[kind])).is_true()
