class_name BoothConfig
extends RefCounted
## Booth operator settings, saved to user://booth.cfg. Plain data: no nodes,
## so it is easy to test. A missing or broken file gives the defaults. Beside
## booth.cfg lives .tmp, only after a save that could not finish.

const PATH := "user://booth.cfg"
## Run lengths the operator can pick (s). The booth rule caps a session at 2:30.
const RUN_CAPS: Array[float] = [60.0, 90.0, 120.0, 150.0]

## Master volume, 0..1 in steps of 0.1.
var volume := 0.8
var music := true
## Screen shake on catches; some players find it uncomfortable.
var shake := true
## Toggle mode: press once to light the beam, press again to let go, for
## players who cannot hold a button.
var toggle_hold := false
## 1:30 by default: short enough for a booth queue, long enough to meet every
## hazard (the dog, the last of them, comes at 03:00, 54 s into a 1:30 night).
## The night clock stretches over whichever length is picked.
var run_cap := 90.0
## Which monitor the game window uses (desktop only).
var screen := 0
## Full screen in exported desktop builds, so the booth shows no window frame.
var fullscreen := true


func step_volume(direction: int) -> void:
	volume = clampf(snappedf(volume + 0.1 * signi(direction), 0.1), 0.0, 1.0)


func step_run_cap(direction: int) -> void:
	var i := RUN_CAPS.find(run_cap)
	if i < 0:
		i = RUN_CAPS.size() - 1
	run_cap = RUN_CAPS[clampi(i + signi(direction), 0, RUN_CAPS.size() - 1)]


func step_screen(direction: int, screen_count: int) -> void:
	screen = clampi(screen + signi(direction), 0, maxi(screen_count - 1, 0))


func save(path := PATH) -> Error:
	var f := ConfigFile.new()
	f.set_value("booth", "volume", volume)
	f.set_value("booth", "music", music)
	f.set_value("booth", "shake", shake)
	f.set_value("booth", "toggle_hold", toggle_hold)
	f.set_value("booth", "run_cap", run_cap)
	f.set_value("booth", "screen", screen)
	f.set_value("booth", "fullscreen", fullscreen)
	# Last, so that a file cut off anywhere does not have it.
	f.set_value("booth", "whole", true)
	var text := f.encode_to_text()
	# Not straight into .tmp: while another program holds the file, .tmp is the
	# only copy of what was set since.
	var new := ProjectSettings.globalize_path(path + ".new")
	var temp := ProjectSettings.globalize_path(path + ".tmp")
	_write(path + ".new", text)
	# A full disk takes the bytes without a word: only a file that reads back
	# whole replaces the old one.
	if FileAccess.get_file_as_string(path + ".new") != text:
		DirAccess.remove_absolute(new)
		return ERR_FILE_CANT_WRITE
	var error := DirAccess.rename_absolute(new, temp)
	if error != OK:
		DirAccess.remove_absolute(new)
		return error
	return DirAccess.rename_absolute(temp, ProjectSettings.globalize_path(path))


func _write(file_path: String, text: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


## Reads the file; any value that is missing or of the wrong kind keeps its
## default, and out-of-range values are pulled back into range.
static func load_from(path := PATH) -> BoothConfig:
	var c := BoothConfig.new()
	var f := ConfigFile.new()
	# A whole .tmp is a save that never reached the file, so it is the newer one.
	var newer := FileAccess.file_exists(path + ".tmp") and f.load(path + ".tmp") == OK
	if not (newer and _flag(f.get_value("booth", "whole", false), false)):
		f = ConfigFile.new()
		if f.load(path) != OK:
			return c
	c.volume = clampf(_num(f.get_value("booth", "volume", c.volume), c.volume), 0.0, 1.0)
	c.music = _flag(f.get_value("booth", "music", c.music), c.music)
	c.shake = _flag(f.get_value("booth", "shake", c.shake), c.shake)
	c.toggle_hold = _flag(f.get_value("booth", "toggle_hold", c.toggle_hold), c.toggle_hold)
	var cap := _num(f.get_value("booth", "run_cap", c.run_cap), c.run_cap)
	c.run_cap = cap if RUN_CAPS.has(cap) else 90.0
	c.screen = maxi(int(_num(f.get_value("booth", "screen", c.screen), c.screen)), 0)
	c.fullscreen = _flag(f.get_value("booth", "fullscreen", c.fullscreen), c.fullscreen)
	return c


static func _num(v: Variant, fallback: float) -> float:
	return float(v) if v is float or v is int else fallback


static func _flag(v: Variant, fallback: bool) -> bool:
	return v if v is bool else fallback


## The window mode to set, or -1 to leave the window alone: only exported
## desktop builds go full screen, never the editor, the tests or the web.
static func window_mode(full: bool, is_exported: bool, is_web: bool) -> int:
	if not is_exported or is_web:
		return -1
	return DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED


## "2:30" for 150 s.
static func cap_text(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
