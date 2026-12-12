class_name Scores
extends RefCounted
## Loads and saves the score table while keeping the booth usable on I/O errors.

signal changed

var path := "user://scores.json"
var table: ScoreTable = ScoreTable.new()
## today_start() is read from the clock at most once a second; screens ask every frame.
var _today := 0
var _today_until_msec := 0


func load_table() -> void:
	table = ScoreTable.new()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("score table not readable: %s" % path)
		return
	var text := file.get_as_text()
	file.close()
	table = ScoreTable.from_json(text)
	if not text.strip_edges().is_empty() and not JSON.parse_string(text) is Dictionary:
		_set_aside()


## A damaged file would be overwritten by the next name: move it aside first,
## so an operator can still recover the scores in it.
func _set_aside() -> void:
	var aside := "%s.damaged-%d" % [path, int(Time.get_unix_time_from_system())]
	var error := DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(aside))
	push_warning("score table damaged, moved aside to %s (error %d)" % [aside, error])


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
	var error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp_path),
		ProjectSettings.globalize_path(path)
	)
	if error != OK:
		push_warning("score table replace failed: %s" % path)
		_remove_temp(temp_path)


func _remove_temp(temp_path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))