extends GdUnitTestSuite
## Loads and saves the persistent score table without stopping the booth on I/O errors.

const PATH := "user://test_scores.json"
const TEMP_PATH := PATH + ".tmp"


func before_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)
	_remove(PATH + ".bak")
	_clean_aside()


func after_test() -> void:
	before_test()


func _clean_aside() -> void:
	for f in _set_aside():
		var file := "user://" + f
		FileAccess.set_unix_permissions(file, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		_remove(file)


func _remove(path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_submit_persists_and_a_new_instance_loads_the_table() -> void:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	assert_int(scores.submit("ab1", 75)).is_equal(1)
	assert_bool(FileAccess.file_exists(PATH)).is_true()
	assert_bool(FileAccess.file_exists(TEMP_PATH)).is_false()
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	var rows := restored.table.top(1)
	assert_int(rows.size()).is_equal(1)
	if rows.is_empty():
		return
	assert_dict(rows[0]).is_equal({"name": "ABA", "score": 75, "time": rows[0]["time"], "pilot": "green"})


func test_a_damaged_file_is_set_aside_before_the_next_name_overwrites_it() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string('{"version":1,"entries":[{"name":"ELE"')
	file.close()
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	assert_int(scores.table.top(10).size()).is_equal(0)
	scores.submit("NEW", 3)
	var aside := _set_aside()
	assert_int(aside.size()).is_equal(1)
	assert_str(FileAccess.get_file_as_string("user://" + aside[0])).is_equal('{"version":1,"entries":[{"name":"ELE"')


func test_an_empty_or_healthy_file_is_not_set_aside() -> void:
	FileAccess.open(PATH, FileAccess.WRITE).close()
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("ABC", 5)
	scores.load_table()
	scores.reset()
	scores.load_table()
	assert_int(_set_aside().size()).is_equal(0)


func _set_aside() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(PATH.get_file() + ".damaged-"):
			out.append(f)
	return out


func test_unwritable_path_keeps_the_table_in_memory() -> void:
	var scores := Scores.new()
	scores.path = "user://missing-scores-directory/scores.json"
	scores.load_table()
	scores.submit("ABC", 10)
	assert_array(scores.table.top(1).map(func(row: Dictionary) -> int: return row["score"])).is_equal([10])
	assert_bool(FileAccess.file_exists(scores.path)).is_false()


func test_reset_clears_and_saves_the_table() -> void:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("ABC", 10)
	scores.reset()
	assert_array(scores.table.top(10)).is_empty()
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	assert_array(restored.table.top(10)).is_empty()

func test_today_start_is_read_once_a_second_not_every_frame() -> void:
	var scores := Scores.new()
	var real := scores.today_start()
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	assert_int(real).is_equal(ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias))
	# A stale cached value is kept until its second is up, then read again.
	scores.set("_today", 42)
	assert_int(scores.today_start()).is_equal(42)
	scores.set("_today_until_msec", 0)
	assert_int(scores.today_start()).is_equal(real)


func _saved(names: Array) -> Scores:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	for i in names.size():
		scores.submit(names[i], 10 + i)
	return scores


func _names() -> Array:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	return scores.table.top(10).map(func(r: Dictionary) -> String: return r["name"])


func test_a_save_cut_off_halfway_is_recovered() -> void:
	# Windows deletes the old file before it moves the new one in: the power
	# may go in between, with the whole table only in the .tmp.
	_saved(["ABC", "DEF"])
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TEMP_PATH))
	assert_array(_names()).is_equal(["DEF", "ABC"])


func test_an_emptied_or_damaged_file_falls_back_to_the_save_before() -> void:
	for damage in ["", "{broken"]:
		_saved(["ABC", "DEF"])
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(damage)
		file.close()
		assert_array(_names()).override_failure_message("after '%s'" % damage).contains(["ABC"])
		before_test()


func test_a_locked_file_is_not_overwritten() -> void:
	if OS.get_name() == "Windows":
		return # no unix permissions there
	_saved(["ABC", "DEF"])
	FileAccess.set_unix_permissions(PATH, 0)
	assert_array(_names()).is_equal(["ABC"]) # the save before it
	var aside := _set_aside()
	assert_int(aside.size()).is_equal(1)
	if aside.size() == 1:
		FileAccess.set_unix_permissions("user://" + aside[0], FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		assert_str(FileAccess.get_file_as_string("user://" + aside[0])).contains("DEF")
	else:
		FileAccess.set_unix_permissions(PATH, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)


func test_a_reset_is_not_undone_by_the_copies() -> void:
	_saved(["ABC", "DEF"]).reset()
	assert_array(_names()).is_empty()


## A disk where another program holds the scores file: it can be read, not replaced or moved.
class HeldScores extends Scores:
	func _rename(_from: String, _to: String) -> Error:
		return ERR_FILE_CANT_WRITE


func _held() -> Scores:
	var scores := HeldScores.new()
	scores.path = PATH
	scores.load_table()
	return scores


func test_names_saved_while_the_file_is_held_survive_a_restart() -> void:
	_saved(["ABC"])
	var held := _held()
	held.submit("DEF", 20)
	held.submit("GHI", 30)
	assert_array(_names()).is_equal(["GHI", "DEF", "ABC"])


func test_a_damaged_file_that_cannot_be_moved_still_falls_back_to_the_copy() -> void:
	_saved(["ABC", "DEF"])
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	var held := _held()
	assert_array(held.table.top(10).map(func(r: Dictionary) -> String: return r["name"])).is_equal(["ABC"])
	held.submit("NEW", 50)
	assert_array(_names()).is_equal(["NEW", "ABC"])


func test_the_pilot_survives_the_copies() -> void:
	var scores := _saved(["ABC"])
	scores.submit("JEL", 40, &"jelly")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TEMP_PATH))
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	assert_str(restored.table.top(1)[0]["pilot"]).is_equal("jelly")
