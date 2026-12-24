extends GdUnitTestSuite
## The soak run: a bot plays run after run through the real Main while node
## and object counts are sampled at the same point of every cycle.

const LOG := "user://test_soak.log"
const SCORES := "user://test_soak_scores.json"
const SESSIONS := "user://test_soak_sessions.csv"
const BOOTH := "user://test_soak_booth.cfg"


func _sample(run: int, nodes: int, objects: int, orphans := 0) -> Dictionary:
	return {"run": run, "nodes": nodes, "objects": objects, "orphans": orphans, "resources": 40, "memory": 52428800, "seconds": 12.5}


func after_test() -> void:
	get_tree().paused = false
	for path in [LOG, SCORES, SCORES + ".tmp", SCORES + ".bak", SESSIONS, BOOTH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_equal_first_and_last_samples_are_clean() -> void:
	assert_array(Soak.leaks([_sample(1, 57, 900)], _sample(1000, 57, 900))).is_empty()


func test_grown_nodes_are_named() -> void:
	var found := Soak.leaks([_sample(1, 57, 900)], _sample(1000, 60, 900))
	assert_array(found).is_equal(PackedStringArray(["nodes 57 -> 60"]))


func test_grown_objects_and_orphans_are_named() -> void:
	var found := Soak.leaks([_sample(1, 57, 900, 0)], _sample(1000, 57, 1900, 3))
	assert_array(found).is_equal(PackedStringArray(["objects 900 -> 1900", "orphans 0 -> 3"]))


func test_warm_up_caches_are_not_a_leak() -> void:
	# Sounds load the first time they play, so early runs climb a little.
	var warm_up := [_sample(1, 57, 1732), _sample(100, 57, 1745)]
	assert_array(Soak.leaks(warm_up, _sample(1000, 57, 1745))).is_empty()
	assert_array(Soak.leaks(warm_up, _sample(1000, 57, 1746))).is_equal(PackedStringArray(["objects 1745 -> 1746"]))


func test_warm_up_is_the_first_half_of_the_runs() -> void:
	# A rare sound may first play after run 100; a real leak keeps growing,
	# so the second half must stay at or below the first half's peak.
	var all: Array[Dictionary] = []
	for run in [1, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1000]:
		all.append(_sample(run, 57, 900))
	assert_array(Soak.warm_up(all, 1000).map(func(s: Dictionary) -> int: return s["run"])).is_equal([1, 100, 200, 300, 400, 500])
	assert_array(Soak.warm_up(all.slice(0, 2), 3).map(func(s: Dictionary) -> int: return s["run"])).is_equal([1])


func test_one_late_sound_then_flat_is_clean() -> void:
	# The 8 Dec soak: 1743 at run 100, 1744 from run 200 to 1000.
	var all: Array[Dictionary] = [_sample(1, 18, 1738), _sample(100, 18, 1743)]
	for run in [200, 300, 400, 500, 600, 700, 800, 900, 1000]:
		all.append(_sample(run, 18, 1744))
	assert_array(Soak.leaks(Soak.warm_up(all, 1000), all[-1])).is_empty()


## The counts of the 1000-run soak of 23 Dec, stretched to 3000: they tremble
## by an object or two and do not grow.
func test_a_count_that_trembles_is_not_a_leak_and_a_slow_one_is() -> void:
	var tremble := [1836, 1840, 1845, 1847, 1845, 1845, 1846, 1845, 1845, 1845, 1845, 1846, 1845, 1847, 1845, 1845,
		1846, 1845, 1845, 1847, 1845, 1846, 1845, 1845, 1846, 1845, 1847, 1845, 1845, 1847, 1848]
	var still: Array[Dictionary] = []
	var leaking: Array[Dictionary] = []
	for i in tremble.size():
		still.append(_sample(maxi(i * 100, 1), 21, tremble[i]))
		leaking.append(_sample(maxi(i * 100, 1), 21, tremble[i] + i)) # one object lost in 100 runs
	# The old rule called the last sample alone a leak: one object above the peak.
	assert_array(Soak.leaks(Soak.warm_up(still, 3000), still[-1])).is_not_empty()
	assert_array(Soak.leaks(Soak.warm_up(still, 3000), Soak.settled(still.slice(16)))).is_empty()
	assert_array(Soak.leaks(Soak.warm_up(leaking, 3000), Soak.settled(leaking.slice(16)))).is_not_empty()


func test_hours_mode_samples_often_enough_to_compare_halves() -> void:
	# At normal speed two hours are only ~45 runs; sampling every 100 would
	# leave the first run alone against the last one.
	assert_int(Soak.sample_interval(0.0)).is_equal(100)
	assert_int(Soak.sample_interval(2.0)).is_equal(5)


func test_a_short_soak_samples_often_enough_to_tell_a_tremble_from_a_leak() -> void:
	# 200 runs sampled every 100 left one sample after the warm-up: one object
	# of tremble read as a leak (23 Dec: "objects 1852 -> 1853").
	assert_int(Soak.sample_interval(0.0, 200)).is_equal(20)
	assert_int(Soak.sample_interval(0.0, 1000)).is_equal(100)
	assert_int(Soak.sample_interval(0.0, 3000)).is_equal(100)
	assert_int(Soak.sample_interval(0.0, 5)).is_equal(1)
	assert_int(Soak.sample_interval(2.0, 200)).is_equal(5)


func test_every_sound_is_loaded_before_the_first_sample() -> void:
	# A sound loads the first time it plays, and a rare one (the bark, the
	# slipper) may wait hundreds of nights: that must not look like growth.
	var soak: Soak = auto_free(Soak.new())
	soak.runs_target = 1
	soak.log_path = LOG
	soak.scores_path = SCORES
	soak.sessions_path = SESSIONS
	soak.booth_path = BOOTH
	soak.quit_when_done = false
	add_child(soak)
	var sound: Sound = soak.main.get("_sound")
	var loaded: Dictionary = sound.get("_streams")
	for sfx in ["bark", "slipper", "rooster", "reset", "hum", "moo"]:
		assert_bool(loaded.get(StringName(sfx)) != null).override_failure_message(sfx).is_true()
	await assert_signal(soak).wait_until(120000).is_emitted("finished")


func test_hours_mode_keeps_its_own_log() -> void:
	# A fast soak started meanwhile must not wipe a long run's log.
	assert_str(Soak.log_for(0.0)).is_equal("user://soak.log")
	assert_str(Soak.log_for(2.0)).is_equal("user://soak_hours.log")


func test_log_line_has_every_count() -> void:
	var line := Soak.format_sample(_sample(100, 57, 900, 0))
	assert_str(line).is_equal("run=100 nodes=57 objects=900 orphans=0 resources=40 memory_mb=50.0 seconds=12.5")


func test_log_line_adds_frame_times_when_measured() -> void:
	var s := _sample(3, 57, 900)
	s["frame_avg_ms"] = 16.71
	s["frame_max_ms"] = 21.04
	s["long_frames"] = 2
	assert_str(Soak.format_sample(s)).ends_with(" frame_avg_ms=16.7 frame_max_ms=21.0 long_frames=2")


func test_arguments_choose_runs_or_hours() -> void:
	assert_dict(Soak.parse_args(PackedStringArray([]))).is_equal({"runs": 1000, "hours": 0.0})
	assert_dict(Soak.parse_args(PackedStringArray(["--runs=25"]))).is_equal({"runs": 25, "hours": 0.0})
	assert_dict(Soak.parse_args(PackedStringArray(["--hours=2"]))).is_equal({"runs": 1000, "hours": 2.0})


func test_three_fast_runs_finish_and_write_the_log() -> void:
	var soak: Soak = auto_free(Soak.new())
	soak.runs_target = 3
	soak.sample_every = 1
	soak.log_path = LOG
	soak.scores_path = SCORES
	soak.sessions_path = SESSIONS
	soak.booth_path = BOOTH
	soak.quit_when_done = false
	add_child(soak)
	await assert_signal(soak).wait_until(120000).is_emitted("finished")
	assert_int(soak.runs_done).is_equal(3)
	assert_int(soak.samples.size()).is_equal(3)
	assert_int(soak.samples[0]["run"]).is_equal(1)
	assert_int(soak.samples[2]["run"]).is_equal(3)
	# The soak plays on its own files, never on the booth's real scores and settings.
	assert_str(soak.main.scores.path).is_equal(SCORES)
	assert_str(soak.main.booth_path).is_equal(BOOTH)
	assert_bool(FileAccess.file_exists(SESSIONS)).is_true()
	var text := FileAccess.get_file_as_string(LOG)
	assert_int(text.count("run=")).is_equal(3)
	assert_bool(text.contains("RESULT")).is_true()


## Each font keeps the last few dozen strings it drew, shaped. A booth sees a
## new string (a new score, a new count) only now and then, so that cache fills
## over hundreds of nights and looked like a leak. The soak fills it first.
func test_warm_font_caches_fill_the_shaped_text_caches() -> void:
	Soak.warm_font_caches()
	var ci := RenderingServer.canvas_item_create()
	var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for font: Font in [Style.BODY, Style.DISPLAY]:
		for i in 50:
			font.draw_string(ci, Vector2.ZERO, "fresh text %d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	var after := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	RenderingServer.free_rid(ci)
	assert_int(after).is_equal(before)
