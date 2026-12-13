extends GdUnitTestSuite
## Player-facing strings use real punctuation: a spaced en dash, not " - "; an
## ellipsis, not "..."; × for a multiplier; curly apostrophes. Nunito
## ExtraBold and Luckiest Guy carry all of these (checked 13 Dec 2026).

const ROOTS := ["res://scripts"]
## Lines that are code, not text on screen.
const SKIP := ["push_error", "push_warning", "print(", "prints(", "res://", "user://", "assert", "##", "#"]


func _scripts(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), out)


func _strings(line: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for m in re.search_all(line):
		out.append(m.get_string(1))
	return out


func test_player_text_has_no_ascii_stand_ins() -> void:
	var bad: Array[String] = []
	var files: Array[String] = []
	for r in ROOTS:
		_scripts(r, files)
	var rules := {
		" - ": RegEx.create_from_string(" - "),
		"...": RegEx.create_from_string("\\w\\.\\.\\.(?!\\.)"),
		"x2": RegEx.create_from_string("(^|\\s)x(\\d|%d)"),
		"'": RegEx.create_from_string("[A-Za-z]'[A-Za-z]"),
	}
	for path in files:
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			var code := line.strip_edges()
			if SKIP.any(func(k): return code.begins_with(k)) or code.contains("print"):
				continue
			for s in _strings(line):
				for name in rules:
					if rules[name].search(s) != null:
						bad.append("%s:%d %s in \"%s\"" % [path, n, name, s])
	assert_array(bad).is_empty()
