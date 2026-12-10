extends GdUnitTestSuite
## The title logo sticks its letters on one after another, and each settles
## exactly at rest, so the still title is the Figma layout.


func test_letters_start_hidden_and_settle_at_rest() -> void:
	var start := StickerLogo.pose(0.0)
	assert_float(start.alpha).is_equal(0.0)
	assert_float(start.scale.x).is_greater(1.0)
	var rest := StickerLogo.pose(1.0)
	assert_float(rest.alpha).is_equal(1.0)
	assert_vector(rest.scale).is_equal(Vector2.ONE)
	assert_float(rest.rot).is_equal(0.0)
	assert_float(rest.lift).is_equal(0.0)


func test_a_letter_squashes_before_it_rests() -> void:
	var squash := StickerLogo.pose(0.55)
	assert_float(squash.scale.y).is_greater(squash.scale.x)
	var spread := StickerLogo.pose(0.75)
	assert_float(spread.scale.x).is_greater(spread.scale.y)


func test_letters_go_on_in_turn() -> void:
	var t := StickerLogo.FIRST + StickerLogo.SLAP * 0.5
	assert_float(StickerLogo.progress(0, t)).is_greater(0.0)
	assert_float(StickerLogo.progress(1, t)).is_equal(0.0)
	var done := StickerLogo.duration()
	for i in StickerLogo.PATHS.size():
		assert_float(StickerLogo.progress(i, done)).is_equal(1.0)


func test_letter_textures_are_in_the_build() -> void:
	for path: String in StickerLogo.PATHS:
		assert_bool(ResourceLoader.exists(path)).is_true()
