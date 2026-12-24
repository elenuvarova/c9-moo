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
	assert_array(MissionReportView.layout(_lines(1))).is_equal([Vector2(160, 72)])


func test_three_kinds_are_forty_apart_around_the_middle() -> void:
	assert_array(MissionReportView.layout(_lines(3))).is_equal([Vector2(120, 72), Vector2(160, 72), Vector2(200, 72)])


func test_seven_kinds_fill_the_row_symmetrically() -> void:
	var cells := MissionReportView.layout(_lines(7))
	assert_int(cells.size()).is_equal(7)
	assert_float(cells[0].x).is_equal(40.0)
	assert_float(cells[6].x).is_equal(280.0)
	for i in 7:
		assert_float(cells[i].x + cells[6 - i].x).is_equal(320.0)
		assert_float(cells[i].y).is_equal(72.0)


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


func test_the_three_cows_are_named_and_the_rest_are_not() -> void:
	assert_str(MissionReportView.label(Liftable.Kind.CALF)).is_equal("calf")
	assert_str(MissionReportView.label(Liftable.Kind.COW)).is_equal("cow")
	assert_str(MissionReportView.label(Liftable.Kind.PRIZE)).is_equal("prize cow")
	for kind in [Liftable.Kind.CHICKEN, Liftable.Kind.SCARECROW, Liftable.Kind.LAUNDRY, Liftable.Kind.DOG]:
		assert_str(MissionReportView.label(kind)).is_empty()


## The rows a picture covers on the report, from the sprite's own pixels.
func _rows(kind: Liftable.Kind, screen_scale: float) -> Vector2:
	var texture: Texture2D = ScreenKit.sprites()[ScreenKit.kind_key(kind)]
	var frame := Vector2(texture.get_size().x / Style.frame_count(texture), texture.get_size().y)
	var used := texture.get_image().get_region(Rect2i(Vector2i.ZERO, Vector2i(frame))).get_used_rect()
	var texel := MissionReportView.texel(kind, screen_scale)
	var top := Style.snap(Vector2(160, MissionReportView.ROW_Y) - frame * texel * 0.5, screen_scale).y
	return Vector2(top + used.position.y * texel, top + used.end.y * texel)


# From 640 px wide up; below that a pixel of the art cannot get any smaller.
func test_every_picture_fits_between_the_stamp_and_its_count() -> void:
	var stamp := ScreenKit.stamp_box("BUSTED – caught 3 times", MissionReportView.STAMP_CENTRE, Style.SIZE)
	# The count's baseline, less the height of a digit.
	var count_top := MissionReportView.ROW_Y + 26.0 - 7.2
	for screen_scale: float in [2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 12.0]:
		for kind: Liftable.Kind in K.values():
			var rows := _rows(kind, screen_scale)
			var what := "%s at scale %d covers %.1f to %.1f" % [K.keys()[kind], screen_scale, rows.x, rows.y]
			assert_float(rows.x).override_failure_message(what).is_greater_equal(stamp.end.y)
			assert_float(rows.y).override_failure_message(what).is_less_equal(count_top)


func test_cows_show_what_they_paid_and_junk_does_not() -> void:
	var t := Tuning.new()
	assert_str(MissionReportView.paid(K.CALF, 3, t.kind_points)).is_equal("+3")
	assert_str(MissionReportView.paid(K.COW, 7, t.kind_points)).is_equal("+14")
	assert_str(MissionReportView.paid(K.PRIZE, 2, t.kind_points)).is_equal("+10")
	for kind in [K.CHICKEN, K.SCARECROW, K.LAUNDRY, K.DOG]:
		assert_str(MissionReportView.paid(kind, 4, t.kind_points)).is_empty()


func test_the_bonuses_have_a_line_only_when_there_are_any() -> void:
	assert_str(MissionReportView.bonus_text(6, 2)).is_equal("nerves +6, moo bonus +2")
	assert_str(MissionReportView.bonus_text(6, 0)).is_equal("nerves +6")
	assert_str(MissionReportView.bonus_text(0, 3)).is_equal("moo bonus +3")
	assert_str(MissionReportView.bonus_text(0, 0)).is_empty()


func test_a_count_and_what_it_paid_fit_under_their_picture() -> void:
	for pair in [["×12", "+24"], ["×20", "+20"], ["×4", "+20"]]:
		assert_float(MissionReportView.count_width(pair[0], pair[1])).is_less_equal(MissionReportView.STEP - 2.0)


func test_the_report_uses_the_words_of_the_night() -> void:
	# One thing, one word: what the catch stamp called it under the field, the report calls it too.
	assert_str(MissionReportView.label(K.PRIZE)).is_equal(Arena.cargo_word(K.PRIZE).to_lower())
	# The bonus was two cows' or three cows' ("DOUBLE MOO", "3× MOO"): its line is true of both.
	assert_str(MissionReportView.bonus_text(0, 3)).contains("moo").not_contains("double")


func test_neighbouring_pictures_never_overlap() -> void:
	# A phone held upright draws at scale 2, where the cows used to run into each other.
	for screen_scale: float in [2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 12.0]:
		for kind: Liftable.Kind in K.values():
			var texture: Texture2D = ScreenKit.sprites()[ScreenKit.kind_key(kind)]
			var frame := Vector2i(int(texture.get_size().x) / Style.frame_count(texture), int(texture.get_size().y))
			var used := texture.get_image().get_region(Rect2i(Vector2i.ZERO, frame)).get_used_rect()
			# The paint's reach from the picture's centre, the wider side of the two.
			var half := maxf(frame.x * 0.5 - used.position.x, used.end.x - frame.x * 0.5)
			var wide := 2.0 * half * MissionReportView.texel(kind, screen_scale)
			assert_float(wide).override_failure_message("%s at scale %d is %.1f wide" % [K.keys()[kind], screen_scale, wide]) \
				.is_less_equal(MissionReportView.STEP)


func test_counts_of_ninety_nine_do_not_collide() -> void:
	var points := Tuning.new().kind_points
	for kind: Liftable.Kind in K.values():
		var pay := MissionReportView.paid(kind, 99, points)
		var size := MissionReportView.count_size("×99", pay)
		assert_float(MissionReportView.count_width("×99", pay, size)).is_less_equal(MissionReportView.STEP - 2.0)
	# The usual counts keep the usual size.
	assert_int(MissionReportView.count_size("×12", "+24")).is_equal(Style.SIZE)


func test_each_bonus_of_the_night_goes_under_its_own_name() -> void:
	var page: MissionReportView = auto_free(MissionReportView.new())
	page.nerves = 6
	page.doubles = 2
	assert_str(page.bonus_line()).is_equal("nerves +6, moo bonus +2")


func test_no_name_under_a_picture_is_cut_off_or_runs_into_the_next() -> void:
	var width := func(s: String) -> float: return Style.BODY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x
	for kind: Liftable.Kind in [K.CALF, K.COW, K.PRIZE]:
		assert_float(width.call(MissionReportView.label(kind))).is_less_equal(MissionReportView.LABEL_ROOM)
	# "cow" stands beside "prize cow": their halves leave a gap.
	assert_float((width.call("cow") + width.call("prize cow")) * 0.5).is_less(MissionReportView.STEP - 2.0)
