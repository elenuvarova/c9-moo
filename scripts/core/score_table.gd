class_name ScoreTable
extends RefCounted
## In-memory score records and ranking rules. File access lives in Scores.

const MAX_ENTRIES := 100
const SECONDS_PER_DAY := 24 * 60 * 60

var _entries: Array[Dictionary] = []
## Names the last reset, "" if there never was one. A saved copy that does not
## carry it was written before that reset.
var cleared := ""


## Adds a score and returns its place among the scores set at or after
## `since_unix` (today's board), or 0 if it did not make the table. When the
## table is full, scores of other days go first, so a busy booth never
## loses today's names to them. `pilot` is who flew the saucer
## (Pilots), drawn beside the name.
func submit(raw_name: String, score: int, unix_time: int, since_unix := 0, pilot := Pilots.DEFAULT) -> int:
	var entry := {"name": clean_name(raw_name), "score": score, "time": unix_time, "pilot": String(Pilots.or_default(pilot))}
	_insert_entry(entry, since_unix)
	var place := 0
	for existing in _entries:
		if not _is_since(existing, since_unix):
			continue
		place += 1
		if is_same(existing, entry):
			return place
	return 0


func top(n: int, since_unix: int = 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if n <= 0:
		return result
	for entry in _entries:
		if not _is_since(entry, since_unix):
			continue
		result.append(entry.duplicate(true))
		if result.size() >= n:
			break
	return result


## True if any score was set at or after `since_unix`. Copies nothing, so
## screens can ask every frame.
func any_since(since_unix: int) -> bool:
	for entry in _entries:
		if _is_since(entry, since_unix):
			return true
	return false


## Whether a score belongs to the day that began at `since_unix` (0: any day).
## A later one was saved while the clock ran ahead. The day the clocks go back
## has 25 hours.
static func _is_since(entry: Dictionary, since_unix: int) -> bool:
	var age := int(entry["time"]) - since_unix
	return age >= 0 and (since_unix <= 0 or age < SECONDS_PER_DAY + 3600)


func qualifies(score: int, n: int = 10, since_unix: int = 0) -> bool:
	if score <= 0 or n <= 0:
		return false
	var current := top(n, since_unix)
	if current.size() < n:
		return true
	return score > int(current[-1]["score"])


## The place `score` would take if it were saved now (after its ties).
func place_for(score: int, since_unix := 0) -> int:
	var place := 1
	for entry in _entries:
		if _is_since(entry, since_unix) and int(entry["score"]) >= score:
			place += 1
	return place


func clear() -> void:
	_entries.clear()
	# Not a count: a table that never saw the file must not arrive at the same one.
	cleared = "%d-%d" % [int(Time.get_unix_time_from_system()), randi()]


## True if `other` holds nothing this table's last reset did not wipe.
func wiped(other: ScoreTable) -> bool:
	return cleared != "" and other.cleared != cleared


## Takes in the scores of `other` that this table does not have. Two records
## are the same score if name, score, time and pilot all match. A table from
## before a reset gives nothing.
func merge(other: ScoreTable, keep_since := 0) -> void:
	if wiped(other):
		return
	if cleared == "":
		cleared = other.cleared
	for entry in other._entries:
		if not _entries.any(func(mine: Dictionary) -> bool: return mine == entry):
			_insert_entry(entry.duplicate(), keep_since)


func to_json() -> String:
	var data := {"version": 1, "entries": _entries}
	if cleared != "":
		data["cleared"] = cleared
	return JSON.stringify(data)


## True if `text` is a saved table, however few of its records are usable.
static func is_table(text: String) -> bool:
	var parser := JSON.new()
	return parser.parse(text) == OK and parser.data is Dictionary and parser.data.get("entries") is Array


static func from_json(text: String) -> ScoreTable:
	var table := ScoreTable.new()
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return table
	var records: Variant = parser.data.get("entries", null)
	if not records is Array:
		return table
	if parser.data.get("cleared") is String:
		table.cleared = parser.data["cleared"]
	for record in records:
		if not record is Dictionary:
			continue
		var raw_name: Variant = record.get("name", null)
		var raw_score: Variant = record.get("score", null)
		var raw_time: Variant = record.get("time", null)
		if not raw_name is String or not _is_number(raw_score) or not _is_number(raw_time):
			continue
		table._insert_entry({
			"name": clean_name(raw_name),
			"score": int(raw_score),
			"time": int(raw_time),
			# Scores from before pilots existed, or with one we no longer have, fly green.
			"pilot": String(Pilots.or_default(record.get("pilot", null))),
		})
	return table


static func clean_name(raw: String) -> String:
	var cleaned := ""
	var normalized := raw.to_upper()
	for i in normalized.length():
		var code := normalized.unicode_at(i)
		if code >= 65 and code <= 90:
			cleaned += normalized.substr(i, 1)
			if cleaned.length() == 3:
				break
	while cleaned.length() < 3:
		cleaned += "A"
	# Also catches rude names saved before the filter existed.
	return NamePicker.clean(cleaned)


static func day_start(unix_time: int, bias_minutes: int) -> int:
	var bias_seconds := bias_minutes * 60
	var local_time := unix_time + bias_seconds
	var local_midnight := floori(float(local_time) / SECONDS_PER_DAY) * SECONDS_PER_DAY
	return local_midnight - bias_seconds


func _insert_entry(entry: Dictionary, keep_since := 0) -> void:
	var index := _entries.size()
	for i in _entries.size():
		var existing: Dictionary = _entries[i]
		var higher_score := int(entry["score"]) > int(existing["score"])
		var earlier_tie := int(entry["score"]) == int(existing["score"]) and int(entry["time"]) < int(existing["time"])
		if higher_score or earlier_tie:
			index = i
			break
	_entries.insert(index, entry)
	while _entries.size() > MAX_ENTRIES:
		_entries.remove_at(_drop_index(keep_since))


## The lowest score that is not of the day that began at `keep_since` (from before
## it, or saved while the clock ran ahead), else the lowest score. Never the
## all-time best (index 0).
func _drop_index(keep_since: int) -> int:
	for i in range(_entries.size() - 1, 0, -1):
		if not _is_since(_entries[i], keep_since):
			return i
	return _entries.size() - 1


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT