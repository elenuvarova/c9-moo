extends GdUnitTestSuite
## Booth settings: sensible defaults, steps stay in range, the file round-trips
## and a broken file falls back to defaults.

const PATH := "user://test_booth.cfg"


func before_test() -> void:
	for path: String in [PATH, PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func after_test() -> void:
	before_test()


func test_defaults_suit_a_booth() -> void:
	var c := BoothConfig.new()
	assert_float(c.run_cap).is_equal(90.0)
	assert_bool(c.toggle_hold).is_false()
	assert_bool(c.shake).is_true()
	assert_bool(c.fullscreen).is_true()


func test_volume_steps_stay_between_zero_and_one() -> void:
	var c := BoothConfig.new()
	for i in 20:
		c.step_volume(1)
	assert_float(c.volume).is_equal(1.0)
	for i in 20:
		c.step_volume(-1)
	assert_float(c.volume).is_equal(0.0)


func test_run_cap_steps_through_the_allowed_lengths() -> void:
	var c := BoothConfig.new()
	for i in 3:
		c.step_run_cap(1)
	assert_float(c.run_cap).is_equal(150.0)
	for i in 5:
		c.step_run_cap(-1)
	assert_float(c.run_cap).is_equal(60.0)
	assert_str(BoothConfig.cap_text(150.0)).is_equal("2:30")


func test_screen_stays_within_the_monitors() -> void:
	var c := BoothConfig.new()
	c.step_screen(1, 2)
	c.step_screen(1, 2)
	assert_int(c.screen).is_equal(1)
	c.step_screen(1, 1)
	assert_int(c.screen).is_equal(0)
	assert_bool(c.fullscreen).is_true()


func test_file_round_trips() -> void:
	var c := BoothConfig.new()
	c.volume = 0.3
	c.music = false
	c.shake = false
	c.toggle_hold = true
	c.run_cap = 90.0
	c.screen = 1
	c.fullscreen = false
	assert_int(c.save(PATH)).is_equal(OK)
	var back := BoothConfig.load_from(PATH)
	assert_float(back.volume).is_equal_approx(0.3, 0.0001)
	assert_bool(back.music).is_false()
	assert_bool(back.shake).is_false()
	assert_bool(back.toggle_hold).is_true()
	assert_float(back.run_cap).is_equal(90.0)
	assert_int(back.screen).is_equal(1)
	assert_bool(back.fullscreen).is_false()


func test_missing_or_broken_file_gives_defaults() -> void:
	assert_float(BoothConfig.load_from("user://no_such_booth.cfg").run_cap).is_equal(90.0)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("this is not [a config")
	f.close()
	assert_float(BoothConfig.load_from(PATH).volume).is_equal(0.8)


func test_bad_values_are_pulled_back_into_range() -> void:
	var f := ConfigFile.new()
	f.set_value("booth", "volume", 7.0)
	f.set_value("booth", "run_cap", 999.0)
	f.set_value("booth", "music", "yes")
	f.set_value("booth", "screen", -3)
	f.set_value("booth", "fullscreen", 0)
	f.save(PATH)
	var c := BoothConfig.load_from(PATH)
	assert_float(c.volume).is_equal(1.0)
	assert_float(c.run_cap).is_equal(90.0)
	assert_bool(c.music).is_true()
	assert_int(c.screen).is_equal(0)
	assert_bool(c.fullscreen).is_true()


func test_window_mode_only_changes_in_desktop_builds() -> void:
	var full := DisplayServer.WINDOW_MODE_FULLSCREEN
	var windowed := DisplayServer.WINDOW_MODE_WINDOWED
	# Exported desktop build: follows the setting.
	assert_int(BoothConfig.window_mode(true, true, false)).is_equal(full)
	assert_int(BoothConfig.window_mode(false, true, false)).is_equal(windowed)
	# Run from the editor or tests, or on the web: leave the window alone.
	assert_int(BoothConfig.window_mode(true, false, false)).is_equal(-1)
	assert_int(BoothConfig.window_mode(true, true, true)).is_equal(-1)
	assert_int(BoothConfig.window_mode(false, false, true)).is_equal(-1)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _quiet() -> BoothConfig:
	var c := BoothConfig.new()
	c.volume = 0.3
	c.run_cap = 120.0
	return c


## The disk takes only the first bytes and says nothing.
class FullDiskConfig extends BoothConfig:
	func _write(file_path: String, text: String) -> void:
		super(file_path, text.left(20))


func test_a_full_disk_keeps_the_saved_settings() -> void:
	_quiet().save(PATH)
	assert_int(FullDiskConfig.new().save(PATH)).is_not_equal(OK)
	assert_float(BoothConfig.load_from(PATH).volume).is_equal_approx(0.3, 0.0001)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()


func test_a_save_cut_off_before_the_rename_is_read_at_the_next_start() -> void:
	# What a save killed there leaves: the whole new file beside the old one, a
	# broken one or none at all (Windows removes the old file first).
	_quiet().save(PATH)
	var whole := FileAccess.get_file_as_string(PATH)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()
	for main: Variant in [null, "[booth]\nvolume=", "[booth]\n\nvolume=1.0\n"]:
		if main == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
		else:
			_write(PATH, main)
		_write(PATH + ".tmp", whole)
		assert_float(BoothConfig.load_from(PATH).run_cap).override_failure_message("main: %s" % main).is_equal(120.0)


func test_half_a_temporary_file_is_ignored() -> void:
	_quiet().save(PATH)
	var whole := FileAccess.get_file_as_string(PATH)
	for length in range(0, whole.length() - 1):
		var half := whole.left(length).replace("120.0", "60.0")
		_write(PATH + ".tmp", half)
		assert_float(BoothConfig.load_from(PATH).run_cap).override_failure_message("after %d" % length).is_equal(120.0)


func test_a_full_disk_keeps_the_settings_a_held_file_never_got() -> void:
	# booth.cfg was held by another program, so the last save lives in .tmp only.
	BoothConfig.new().save(PATH)
	_quiet().save(PATH + "2")
	_write(PATH + ".tmp", FileAccess.get_file_as_string(PATH + "2"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + "2"))
	assert_int(FullDiskConfig.new().save(PATH)).is_not_equal(OK)
	assert_float(BoothConfig.load_from(PATH).volume).is_equal_approx(0.3, 0.0001)
	assert_bool(FileAccess.file_exists(PATH + ".new")).is_false()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp"))
