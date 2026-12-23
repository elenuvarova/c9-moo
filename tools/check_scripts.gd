extends SceneTree
## Loads every script and scene of the game and exits 1 if one does not
## compile. Godot stores a script in a build without compiling it, so an export
## of a broken game passes without a word; tools/export.sh asks here first.
## Usage: godot --headless --path . -s tools/check_scripts.gd


func _init() -> void:
	var bad := PackedStringArray()
	var count := 0
	for path in _files("res://scripts") + _files("res://scenes") + _files("res://data"):
		count += 1
		var res: Resource = ResourceLoader.load(path) if ResourceLoader.exists(path) else null
		if res == null or (res is GDScript and not (res as GDScript).can_instantiate()):
			bad.append(path)
	if bad.is_empty():
		print("scripts and scenes: %d load" % count)
	else:
		printerr("does not load: %s" % ", ".join(bad))
	quit(0 if bad.is_empty() else 1)


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "tres"]:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
