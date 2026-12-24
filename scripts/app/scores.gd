class_name Scores
extends RefCounted
## Loads and saves the score table while keeping the booth usable on I/O errors.
## Beside scores.json live .bak (the save before the last) and, only after a
## save that could not finish, .tmp (or .new, one step earlier). .reset is left
## by a reset that could write nothing.

signal changed

var path := "user://scores.json"
var table: ScoreTable = ScoreTable.new()
## today_start() is read from the clock at most once a second; screens ask every frame.
var _today := 0
var _today_until_msec := 0


## Reads the table. A save that never reached the file (cut off, or another
## program held it) left a whole .new or .tmp, newer than the file. A file that
## is missing, empty, damaged or locked falls back to the save before it (.bak).
func load_table() -> void:
	table = ScoreTable.new()
	_unread = false
	if FileAccess.file_exists(path + ".reset"):
		# The last reset could not write a word; everything here is from before it.
		table.clear()
		return
	var newer_path := path + ".new"
	var newer := _read(newer_path)
	if not ScoreTable.is_table(newer):
		newer_path = path + ".tmp"
		newer = _read(newer_path)
	var text := _read(path)
	if ScoreTable.is_table(newer):
		push_warning("scores taken from %s" % newer_path)
		table = ScoreTable.from_json(newer)
		# The file it never replaced was held by another program all the last
		# session, and may hold scores that session never saw.
		if ScoreTable.is_table(text):
			table.merge(ScoreTable.from_json(text), today_start())
		_unread = text == LOCKED
		return
	if ScoreTable.is_table(text):
		table = ScoreTable.from_json(text)
		return
	if FileAccess.file_exists(path) and (text == LOCKED or not text.strip_edges().is_empty()):
		# Locked and not to be moved either: its scores are taken in later.
		_unread = _set_aside() != OK and text == LOCKED
	var kept := _read(path + ".bak")
	if ScoreTable.is_table(kept):
		push_warning("scores taken from %s.bak" % path)
		table = ScoreTable.from_json(kept)


const LOCKED := "locked"
## True while scores.json could be neither read nor moved aside at the start.
var _unread := false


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
func _set_aside() -> Error:
	var aside := "%s.damaged-%d" % [path, int(Time.get_unix_time_from_system())]
	var error := _rename(path, aside)
	push_warning("score table damaged, moved aside to %s (error %d)" % [aside, error])
	return error


## A file that could not be read at the start holds scores this table does
## not. They are taken in as soon as the file can be read, before a save puts
## anything in its place.
func _take_in_unread() -> void:
	if not _unread:
		return
	var text := _read(path)
	if text == LOCKED:
		return
	_unread = false
	if ScoreTable.is_table(text):
		table.merge(ScoreTable.from_json(text), today_start())
	elif FileAccess.file_exists(path) and not text.strip_edges().is_empty():
		_set_aside()


func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


func submit(name: String, score: int, pilot := Pilots.DEFAULT) -> int:
	_take_in_unread()
	var place := table.submit(name, score, int(Time.get_unix_time_from_system()), today_start(), pilot)
	_save()
	changed.emit()
	return place


func reset() -> void:
	_take_in_unread()
	table.clear()
	# A disk too full to say so must not leave the old scores to come back.
	# Removing needs no room.
	if not _save():
		_remove(path)
		# Held by another program, it stays. Giving a file another name needs no room
		# either: .reset says that whatever is still there was wiped.
		for old: String in [path + ".bak", path + ".tmp", path + ".new"]:
			if FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".reset"):
				_rename(old, path + ".reset")
			_remove(old)
	changed.emit()


func today_start() -> int:
	var now := Time.get_ticks_msec()
	if now >= _today_until_msec:
		var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
		_today = ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias_minutes)
		_today_until_msec = now + 1000
	return _today


## False if nothing new could be written.
func _save() -> bool:
	# Not straight into .tmp: while the file is held, .tmp is the only whole copy
	# of what was saved since, and a write that fails or is cut off would empty it.
	var new_path := path + ".new"
	# A power cut can have left the only whole copy one step earlier, in .new.
	if ScoreTable.is_table(_read(new_path)):
		_rename(new_path, path + ".tmp")
	var text := table.to_json()
	if not _write(new_path, text):
		return false
	# A full disk takes the bytes without a word (the engine does not report a
	# failed flush): the save counts only if the file reads back whole.
	if _read(new_path) != text:
		push_warning("score table write failed, the disk may be full: %s" % path)
		_remove(new_path)
		return false
	var temp_path := path + ".tmp"
	if _rename(new_path, temp_path) != OK:
		temp_path = new_path
	_remove(path + ".reset") # the table just written says so itself
	# A copy from before a reset must never be there to fall back on.
	var kept := _read(path + ".bak")
	if ScoreTable.is_table(kept) and table.wiped(ScoreTable.from_json(kept)):
		_remove(path + ".bak")
	# Windows deletes the old file before moving the new one in, so the last
	# save is kept as .bak: at every moment one whole copy is on the disk.
	# Only a whole table becomes the copy: an emptied or unreadable file must
	# not replace a good one.
	var old := _read(path)
	if ScoreTable.is_table(old) and not table.wiped(ScoreTable.from_json(old)):
		_rename(path, path + ".bak")
	var error := _rename(temp_path, path)
	if error != OK:
		push_warning("score table replace failed, kept as %s" % temp_path)
	elif temp_path == new_path:
		# An older .tmp that could not be replaced must not be read as newer.
		_remove(path + ".tmp")
	return true


## Puts `text` in a file. False if the disk says it could not.
func _write(file_path: String, text: String) -> bool:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_warning("score table not writable: %s" % path)
		return false
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_warning("score table write failed: %s" % path)
		_remove(file_path)
		return false
	return true


func _remove(file_path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))