class_name Scores
extends RefCounted
## Loads and saves the score table while keeping the booth usable on I/O errors.
## Beside scores.json live .bak (the save before the last) and, only after a
## save that could not finish, .tmp.

signal changed

var path := "user://scores.json"
var table: ScoreTable = ScoreTable.new()
## today_start() is read from the clock at most once a second; screens ask every frame.
var _today := 0
var _today_until_msec := 0


## Reads the table. A save that never reached the file (cut off, or another
## program held it) left a whole .tmp, which is newer than the file. A file that
## is missing, empty, damaged or locked falls back to the save before it (.bak).
func load_table() -> void:
	table = ScoreTable.new()
	var newer := _read(path + ".tmp")
	if ScoreTable.is_table(newer):
		push_warning("scores taken from %s.tmp" % path)
		table = ScoreTable.from_json(newer)
		return
	var text := _read(path)
	if ScoreTable.is_table(text):
		table = ScoreTable.from_json(text)
		return
	if FileAccess.file_exists(path) and (text == LOCKED or not text.strip_edges().is_empty()):
		_set_aside()
	var kept := _read(path + ".bak")
	if ScoreTable.is_table(kept):
		push_warning("scores taken from %s.bak" % path)
		table = ScoreTable.from_json(kept)


const LOCKED := "locked"


## The file's text, "" if there is none, or LOCKED if it cannot be opened.
func _read(file_path: String) -> String:
	if not FileAccess.file_exists(file_path):
		return ""
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_warning("score table not readable: %s" % file_path)
		return LOCKED
	var text := file.get_as_text()
	file.close()
	return text


## A damaged or locked file would be overwritten by the next name: move it
## aside first, so an operator can still recover the scores in it. If even that
## fails, the names of this session are safe in .tmp, which is read first.
func _set_aside() -> void:
	var aside := "%s.damaged-%d" % [path, int(Time.get_unix_time_from_system())]
	var error := _rename(path, aside)
	push_warning("score table damaged, moved aside to %s (error %d)" % [aside, error])


func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


func submit(name: String, score: int, pilot := Pilots.DEFAULT) -> int:
	var place := table.submit(name, score, int(Time.get_unix_time_from_system()), today_start(), pilot)
	_save()
	changed.emit()
	return place


func reset() -> void:
	table.clear()
	_save()
	changed.emit()


func today_start() -> int:
	var now := Time.get_ticks_msec()
	if now >= _today_until_msec:
		var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
		_today = ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias_minutes)
		_today_until_msec = now + 1000
	return _today


func _save() -> void:
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("score table not writable: %s" % path)
		return
	file.store_string(table.to_json())
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_warning("score table write failed: %s" % path)
		_remove_temp(temp_path)
		return
	# Windows deletes the old file before moving the new one in, so the last
	# save is kept as .bak: at every moment one whole copy is on the disk.
	if FileAccess.file_exists(path):
		_rename(path, path + ".bak")
	var error := _rename(temp_path, path)
	if error != OK:
		push_warning("score table replace failed, kept as %s" % temp_path)


func _remove_temp(temp_path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))