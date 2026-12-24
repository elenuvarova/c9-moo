extends GdUnitTestSuite
## Loads and saves the persistent score table without stopping the booth on I/O errors.

const PATH := "user://test_scores.json"
const TEMP_PATH := PATH + ".tmp"


func before_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)
	_remove(PATH + ".bak")
	_remove(PATH + ".new")
	_remove(PATH + ".reset")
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
	if FileAccess.open(PATH, FileAccess.READ) != null:
		return # root reads it all the same, so it cannot be locked here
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
	func _rename(from: String, to: String) -> Error:
		return ERR_FILE_CANT_WRITE if from == path or to == path else super(from, to)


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


## A full disk: the file is made, the bytes never arrive, and nothing says so (the engine does
## not report a failed flush).
class FullDiskScores extends Scores:
	var arrives := 0
	func _write(file_path: String, text: String) -> bool:
		var file := FileAccess.open(file_path, FileAccess.WRITE)
		file.store_string(text.left(arrives))
		file.close()
		return true


func test_a_full_disk_does_not_empty_the_saved_scores() -> void:
	for arrives: int in [0, 25]: # nothing at all, or the first few bytes
		before_test()
		_saved(["ABC", "DEF"])
		var full := FullDiskScores.new()
		full.arrives = arrives
		full.path = PATH
		full.load_table()
		for i in 3:
			full.submit("NEW", 30 + i)
		# The names of this session cannot be kept; everything saved before is still there.
		assert_array(_names()).is_equal(["DEF", "ABC"])
		assert_array(full.table.top(10).map(func(r: Dictionary) -> String: return r["name"])).contains(["NEW"])


func test_a_broken_file_never_replaces_the_good_copy() -> void:
	_saved(["ABC", "DEF"])
	FileAccess.open(PATH, FileAccess.WRITE).close() # emptied behind the game's back
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("GHI", 30)
	assert_bool(ScoreTable.is_table(FileAccess.get_file_as_string(PATH + ".bak"))).is_true()
	assert_array(_names()).is_equal(["GHI", "ABC"])


## Another program holds scores.json as the game starts: it can be neither read nor moved.
## Later it lets go.
class LockedScores extends Scores:
	var locked := true
	func _read(file_path: String) -> String:
		return LOCKED if locked and file_path == path else super(file_path)
	func _rename(from: String, to: String) -> Error:
		return ERR_FILE_CANT_WRITE if locked and (from == path or to == path) else super(from, to)


func _locked() -> LockedScores:
	_saved(["ABC", "DEF"])
	_remove(PATH + ".bak") # the first start of this build over an older scores.json: no copy yet
	var scores := LockedScores.new()
	scores.path = PATH
	scores.load_table()
	assert_array(scores.table.top(10)).is_empty()
	return scores


func test_scores_in_a_file_locked_at_the_start_are_kept_once_it_is_let_go() -> void:
	var scores := _locked()
	scores.locked = false
	scores.submit("GHI", 30)
	scores.submit("JKL", 40)
	assert_array(_names()).is_equal(["JKL", "GHI", "DEF", "ABC"])
	assert_array(_set_aside()).is_empty()


func test_a_file_held_for_the_whole_session_is_read_at_the_next_start() -> void:
	var scores := _locked()
	scores.submit("GHI", 30) # still held: this goes to .tmp
	assert_array(_names()).is_equal(["GHI", "DEF", "ABC"])
	var later := Scores.new()
	later.path = PATH
	later.load_table()
	later.submit("JKL", 40)
	later.submit("MNO", 50)
	assert_array(_names()).is_equal(["MNO", "JKL", "GHI", "DEF", "ABC"])


func test_a_reset_while_the_file_is_held_still_clears_it_later() -> void:
	var scores := _locked()
	scores.locked = false
	scores.reset()
	assert_array(_names()).is_empty()


func test_the_pilot_survives_the_copies() -> void:
	var scores := _saved(["ABC"])
	scores.submit("JEL", 40, &"jelly")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TEMP_PATH))
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	assert_str(restored.table.top(1)[0]["pilot"]).is_equal("jelly")


## A full table of better scores from an earlier day.
func _write_full_old_table() -> void:
	var old := ScoreTable.new()
	var yesterday := Scores.new().today_start() - 1000
	for i in ScoreTable.MAX_ENTRIES:
		old.submit("OLD", 500 + i, yesterday - i)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(old.to_json())
	file.close()


func test_todays_names_survive_a_restart_over_a_full_table() -> void:
	_write_full_old_table()
	var held := _held()
	for i in 10:
		held.submit("NEW", 1 + i)
	var later := Scores.new()
	later.path = PATH
	later.load_table()
	assert_int(later.table.top(20, later.today_start()).size()).is_equal(10)


func _damage(text := "{broken") -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_reset_while_the_file_is_held_survives_a_restart() -> void:
	_saved(["ABC", "DEF"])
	_held().reset()
	assert_array(_names()).is_empty()
	# Still held: the names of the next sessions are kept, the old ones stay gone.
	_held().submit("GHI", 30)
	_held().submit("JKL", 40)
	assert_array(_names()).is_equal(["JKL", "GHI"])


func test_a_damaged_file_after_a_reset_does_not_bring_the_old_scores_back() -> void:
	for damage in ["", "{broken"]:
		before_test()
		_saved(["ABC", "DEF"]).reset()
		_damage(damage)
		assert_array(_names()).override_failure_message("after '%s'" % damage).is_empty()


func test_the_save_after_a_held_reset_does_not_keep_the_old_scores_as_the_copy() -> void:
	_saved(["ABC", "DEF"])
	_held().reset()
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("GHI", 30)
	_damage()
	assert_array(_names()).is_empty()


func test_a_reset_while_the_file_is_locked_still_clears_it_later() -> void:
	var scores := _locked()
	scores.reset() # not yet let go: nobody knows what is in the file
	scores.locked = false
	scores.submit("GHI", 30)
	assert_array(_names()).is_equal(["GHI"])


func test_names_from_a_locked_session_join_the_table_saved_after_a_reset() -> void:
	_saved(["ABC"]).reset()
	_saved(["DEF"])
	var scores := LockedScores.new()
	scores.path = PATH
	scores.load_table() # reads .bak; the file itself is held all session
	scores.submit("GHI", 30)
	assert_array(_names()).is_equal(["GHI", "DEF"])


## A full disk that does say so: nothing can be written.
class UnwritableScores extends Scores:
	func _write(_file_path: String, _text: String) -> bool:
		return false


func test_a_reset_on_a_full_disk_still_removes_the_old_scores() -> void:
	for scores: Scores in [UnwritableScores.new(), FullDiskScores.new()]:
		before_test()
		_saved(["ABC", "DEF"])
		scores.path = PATH
		scores.load_table()
		scores.reset()
		assert_array(_names()).is_empty()


## The file is held and the power goes while the next save is being written.
class KilledScores extends HeldScores:
	var dead := false
	func _write(file_path: String, text: String) -> bool:
		var file := FileAccess.open(file_path, FileAccess.WRITE)
		file.store_string(text.left(25))
		file.close()
		dead = true
		return false
	func _rename(from: String, to: String) -> Error:
		return ERR_FILE_CANT_WRITE if dead else super(from, to)
	func _remove(file_path: String) -> void:
		if not dead:
			super(file_path)


func test_a_save_that_fails_keeps_the_one_the_held_file_never_got() -> void:
	var full := FullDiskScores.new()
	full.arrives = 25
	var killed := KilledScores.new()
	for failing: Scores in [full, killed]:
		before_test()
		_saved(["ABC", "DEF"])
		_held().reset()
		_held().submit("GHI", 30)
		failing.path = PATH
		failing.load_table()
		failing.submit("JKL", 40)
		assert_array(_names()).is_equal(["GHI"])
		assert_array(_names()).is_equal(["GHI"]) # and after one more restart


func test_a_save_cut_off_before_it_became_the_tmp_is_recovered() -> void:
	_saved(["ABC", "DEF"])
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(PATH + ".new"))
	assert_array(_names()).is_equal(["DEF", "ABC"])


func test_a_second_power_cut_does_not_undo_a_reset_that_got_no_further_than_the_new() -> void:
	_saved(["ABC", "DEF"])
	_held().reset()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH + ".tmp"), ProjectSettings.globalize_path(PATH + ".new"))
	var killed := KilledScores.new()
	killed.path = PATH
	killed.load_table()
	killed.submit("JKL", 40)
	assert_array(_names()).is_empty()


## The file is held and the disk is full: nothing can be written, and the old file can be neither
## replaced nor removed. A small file can still be given another name.
class HeldFullScores extends HeldScores:
	func _write(_file_path: String, _text: String) -> bool:
		return false
	func _remove(file_path: String) -> void:
		if file_path != path:
			super(file_path)


func test_a_reset_stays_a_reset_with_the_file_held_and_the_disk_full() -> void:
	for reset_before: bool in [false, true]:
		before_test()
		_saved(["ABC", "DEF"])
		if reset_before:
			_held().reset()
			_held().submit("GHI", 30)
		var stuck := HeldFullScores.new()
		stuck.path = PATH
		stuck.load_table()
		stuck.reset()
		assert_array(_names()).override_failure_message("reset before: %s" % reset_before).is_empty()
		assert_array(_names()).is_empty() # and after one more restart
		var next := Scores.new()
		next.path = PATH
		next.load_table()
		next.submit("NEW", 5)
		assert_array(_names()).is_equal(["NEW"])
		assert_array(_names()).is_equal(["NEW"])
	before_test()
