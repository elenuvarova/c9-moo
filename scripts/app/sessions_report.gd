class_name SessionsReport
extends Object
## Summarizes run durations and the causes of lost lives from the session CSV.


## The log as text, "" if there is none. A power cut can leave zeros in the
## file, and text stops at the first one, so they are left out.
static func read(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.has(0):
		bytes = PackedByteArray(Array(bytes).filter(func(b: int) -> bool: return b != 0))
	return bytes.get_string_from_utf8()


static func summarize(csv_text: String) -> Dictionary:
	var empty := {"run_count": 0, "median_duration": 0.0, "life_loss_causes": {}}
	if csv_text.strip_edges().is_empty():
		return empty

	var lines := csv_text.strip_edges().split("\n", false)
	if lines.is_empty():
		return empty
	var header := lines[0].strip_edges().split(",")
	var first_row := 1
	# A log that older builds began in an empty file has no header.
	if header[0].is_valid_int():
		header = SessionLog.HEADER.split(",")
		first_row = 0
	var duration_column := -1
	var causes_column := -1
	for i in header.size():
		match header[i].strip_edges():
			"duration_s":
				duration_column = i
			"lives_lost_to":
				causes_column = i
	if duration_column < 0 or causes_column < 0:
		return empty

	var durations: Array[float] = []
	var causes: Dictionary = {}
	for line in lines.slice(first_row):
		var columns := line.strip_edges().split(",", true)
		# A row cut off, or two run together, is not as wide as the header.
		if columns.size() != header.size() or not columns[duration_column].strip_edges().is_valid_float():
			continue
		var duration := columns[duration_column].strip_edges().to_float()
		if duration < 0.0 or not is_finite(duration):
			continue
		durations.append(duration)
		for cause in columns[causes_column].split(";", false):
			var key: String = cause.strip_edges()
			if not key.is_empty():
				causes[key] = int(causes.get(key, 0)) + 1

	durations.sort()
	var median := 0.0
	if not durations.is_empty():
		var middle := durations.size() / 2
		median = durations[middle] if durations.size() % 2 == 1 else (durations[middle - 1] + durations[middle]) / 2.0
	return {"run_count": durations.size(), "median_duration": median, "life_loss_causes": causes}