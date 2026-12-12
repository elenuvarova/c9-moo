extends GdUnitTestSuite
## The four saucer pilots a player picks from on the title.


func test_four_pilots_green_first() -> void:
	assert_array(Pilots.IDS).is_equal([&"green", &"cyclops", &"grey", &"jelly"])
	assert_str(String(Pilots.DEFAULT)).is_equal("green")


func test_step_walks_the_list_and_wraps_both_ways() -> void:
	assert_str(String(Pilots.step(&"green", 1))).is_equal("cyclops")
	assert_str(String(Pilots.step(&"jelly", 1))).is_equal("green")
	assert_str(String(Pilots.step(&"green", -1))).is_equal("jelly")
	assert_str(String(Pilots.step(&"grey", -1))).is_equal("cyclops")


func test_unknown_pilot_becomes_the_default() -> void:
	assert_str(String(Pilots.or_default(&"martian"))).is_equal("green")
	assert_str(String(Pilots.or_default(&""))).is_equal("green")
	assert_str(String(Pilots.or_default(&"jelly"))).is_equal("jelly")
	assert_str(String(Pilots.step(&"martian", 1))).is_equal("cyclops")


func test_sprite_keys_keep_the_old_names_for_green() -> void:
	assert_str(String(Pilots.key(&"ufo_idle_strip", &"green"))).is_equal("ufo_idle_strip")
	assert_str(String(Pilots.key(&"ufo", &"cyclops"))).is_equal("ufo_cyclops")
	assert_str(String(Pilots.key(&"head", &"green"))).is_equal("head_green")


func test_every_pilot_has_its_saucer_strip_and_head() -> void:
	for id in Pilots.IDS:
		for base in [&"ufo", &"ufo_idle_strip", &"head"]:
			var key := Pilots.key(base, id)
			assert_bool(Style.SPRITES.has(String(key))).override_failure_message("no sprite key %s" % key).is_true()
			assert_bool(ResourceLoader.exists(Style.SPRITES[String(key)])).override_failure_message("missing file for %s" % key).is_true()
