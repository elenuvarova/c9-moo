class_name SessionLog
extends Object
## Appends one CSV line per finished run (user://sessions.csv) so balance can
## be tuned from real play: length, score, the hour of night reached, and what cost each life.

const HEADER := "unix_time,duration_s,score,hour,end_cause,lives_lost_to"


static func format_row(unix_time: int, duration: float, score: int, hour: int, cause: StringName, lost: Array) -> String:
	var causes := ";".join(lost.map(func(c: StringName) -> String: return str(c)))
	return "%d,%.1f,%d,%d,%s,%s" % [unix_time, duration, score, hour, cause, causes]


## Never throws: a booth must keep running even if the disk is read-only.
static func append(path: String, row: String) -> void:
	var is_new := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if f == null:
		push_warning("session log not writable: %s" % path)
		return
	f.seek_end()
	if is_new:
		f.store_line(HEADER)
	f.store_line(row)
	f.close()
