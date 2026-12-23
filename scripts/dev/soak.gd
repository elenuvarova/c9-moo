class_name Soak
extends Node
## Soak test (T12): UfoBot plays night after night through the real Main, on
## its own score, session and booth files. After every return to attract the
## soak waits for freed nodes to go, then samples node and object counts.
## Fast mode steps the game itself, many 1/60 s steps per frame; hours mode
## lets the engine play at normal speed and measures the frame interval.
## Run with tools/soak.sh, which runs this scene headless.

signal finished

const DT := 1.0 / 60.0
## Game steps per engine frame in fast mode (10 s of play).
const STEPS_PER_FRAME := 600
## A frame longer than this counts as a long frame (ms).
const LONG_FRAME_MS := 33.3
## Before a sample, wait until the object count holds still this many frames.
const SETTLE_STILL_FRAMES := 30
const SETTLE_MAX_FRAMES := 300

var runs_target := 1000
## 0 = fast mode; otherwise play at normal speed for this many hours.
var hours := 0.0
var sample_every := 100
var log_path := "user://soak.log"
var scores_path := "user://soak_scores.json"
var sessions_path := "user://soak_sessions.csv"
var booth_path := "user://soak_booth.cfg"
var quit_when_done := true

var main: Main
var runs_done := 0
var samples: Array[Dictionary] = []
var leaks_found := PackedStringArray()

var _started_usec := 0
var _back_on_attract := false
var _done := false
## True while waiting to sample: the game must stand still so every sample
## sees the same moment (attract, first step), not a field full of cows.
var _sampling := false
var _last_frame_usec := 0
var _frame_sum_ms := 0.0
var _frame_count := 0
var _frame_max_ms := 0.0
var _long_frames := 0


static func parse_args(args: PackedStringArray) -> Dictionary:
	var out := {"runs": 1000, "hours": 0.0}
	for a in args:
		if a.begins_with("--runs="):
			out["runs"] = maxi(int(a.get_slice("=", 1)), 1)
		elif a.begins_with("--hours="):
			out["hours"] = maxf(float(a.get_slice("=", 1)), 0.0)
	return out


## Samples from the first half of the runs (at least the first one). Counts
## climb a little whenever a sound plays for the first time, and a rare one
## may wait a few hundred runs; that is a one-off cost. A leak keeps growing,
## so the second half ends above the first half's peak.
static func warm_up(all: Array[Dictionary], total_runs: int) -> Array[Dictionary]:
	var limit := maxi(total_runs / 2, 1)
	return all.filter(func(s: Dictionary) -> bool: return int(s["run"]) <= limit)


## The last sample, with the lowest count of the last three: a count trembles
## by an object or two from one sample to the next, a leak lifts all of them.
static func settled(all: Array[Dictionary]) -> Dictionary:
	var out := all[-1].duplicate()
	for s in all.slice(-3):
		for key in ["nodes", "objects", "orphans"]:
			out[key] = mini(int(out[key]), int(s[key]))
	return out


## Counts in the last sample above the warm-up peak, e.g. "nodes 57 -> 60".
static func leaks(warm: Array, last: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key in ["nodes", "objects", "orphans"]:
		var top := 0
		for s in warm:
			top = maxi(top, int(s[key]))
		if int(last[key]) > top:
			out.append("%s %d -> %d" % [key, top, last[key]])
	return out


## Fast and hours runs keep separate files, so one started while the other
## runs does not wipe its log, scores or settings.
static func log_for(hours_: float) -> String:
	return "user://%s.log" % _prefix(hours_)


static func _prefix(hours_: float) -> String:
	return "soak_hours" if hours_ > 0.0 else "soak"


## Runs between samples: every 100 at high speed, every 5 at normal speed
## (two hours are only ~45 runs). A short fast soak samples ten times, so
## there are several samples after the warm-up to tell a tremble from a leak.
static func sample_interval(hours_: float, runs := 1000) -> int:
	return 5 if hours_ > 0.0 else clampi(runs / 10, 1, 100)


## Each font keeps the last few dozen strings it drew, shaped (about 64).
## A booth draws a new string (a new score, a new count) only now and then,
## so that cache fills over hundreds of nights and looks like a slow leak.
## Drawing enough throwaway strings first fills it: later strings only
## replace old ones, so a real leak still shows.
static func warm_font_caches() -> void:
	var ci := RenderingServer.canvas_item_create()
	for font: Font in [Style.BODY, Style.DISPLAY]:
		for i in 200:
			font.draw_string(ci, Vector2.ZERO, "warm-up %d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	RenderingServer.free_rid(ci)


## Every sound loads the first time it plays, and a rare one (the bark, the
## slipper) may wait hundreds of nights; loaded up front, it cannot look like
## growth.
func _warm_sounds() -> void:
	var sound: Sound = main.get("_sound")
	for file in ResourceLoader.list_directory(Sound.SFX_DIR):
		if file.ends_with(".wav"):
			sound.call("_stream", StringName(file.get_basename()))


static func format_sample(s: Dictionary) -> String:
	var line := "run=%d nodes=%d objects=%d orphans=%d resources=%d memory_mb=%.1f seconds=%.1f" % [
		s["run"], s["nodes"], s["objects"], s["orphans"], s["resources"], float(s["memory"]) / 1048576.0, s["seconds"]]
	if s.has("frame_avg_ms"):
		line += " frame_avg_ms=%.1f frame_max_ms=%.1f long_frames=%d" % [s["frame_avg_ms"], s["frame_max_ms"], s["long_frames"]]
	return line


func _ready() -> void:
	if get_tree().current_scene == self:
		var args := parse_args(OS.get_cmdline_user_args())
		runs_target = args["runs"]
		hours = args["hours"]
		sample_every = sample_interval(hours, runs_target)
		var prefix := _prefix(hours)
		log_path = log_for(hours)
		scores_path = "user://%s_scores.json" % prefix
		sessions_path = "user://%s_sessions.csv" % prefix
		booth_path = "user://%s_booth.cfg" % prefix
	_started_usec = Time.get_ticks_usec()
	for path in [log_path, scores_path, sessions_path, booth_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_write("START %s runs=%d hours=%.2f" % [Time.get_datetime_string_from_system(), runs_target, hours])
	warm_font_caches()
	main = load("res://scenes/main.tscn").instantiate() as Main
	main.scores_path = scores_path
	main.session_log_path = sessions_path
	main.booth_path = booth_path
	add_child(main)
	_warm_sounds()
	main.use_bot()
	main.flow.screen_changed.connect(_on_screen_changed)
	if hours > 0.0:
		Engine.max_fps = 60
	else:
		main.set_process(false)
	_last_frame_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	if _done or _sampling:
		return
	if hours > 0.0:
		_measure_frame()
	else:
		_fast_steps()
	if _back_on_attract:
		_back_on_attract = false
		await _after_run()


func _fast_steps() -> void:
	for i in STEPS_PER_FRAME:
		main._process(DT)
		var arena := main.arena
		if is_instance_valid(arena):
			arena.set_physics_process(false)
			arena._physics_process(DT)
		if _back_on_attract:
			return


func _measure_frame() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_frame_usec) / 1000.0
	_last_frame_usec = now
	_frame_sum_ms += ms
	_frame_count += 1
	_frame_max_ms = maxf(_frame_max_ms, ms)
	if ms > LONG_FRAME_MS:
		_long_frames += 1


func _on_screen_changed(screen: BoothFlow.Screen) -> void:
	if screen == BoothFlow.Screen.ATTRACT:
		_back_on_attract = true


func _after_run() -> void:
	runs_done += 1
	var out_of_time := hours > 0.0 and _elapsed() >= hours * 3600.0
	var last := runs_done >= runs_target if hours <= 0.0 else out_of_time
	if runs_done == 1 or runs_done % sample_every == 0 or last:
		_hold_game(true)
		await _settle()
		_sample()
		_hold_game(false)
	if last:
		_finish()


## Stops the game for a sample; in hours mode the engine drives it, so its
## processing is switched off and back on. Frame timing skips the pause.
func _hold_game(hold: bool) -> void:
	_sampling = hold
	if hours <= 0.0:
		return
	main.set_process(not hold)
	if is_instance_valid(main.arena):
		main.arena.set_physics_process(not hold)
	_last_frame_usec = Time.get_ticks_usec()


## Waits until freed nodes are gone and the object count has stopped moving
## (the engine lets go of finished sounds a few frames late).
func _settle() -> void:
	var last := -1
	var still := 0
	for i in SETTLE_MAX_FRAMES:
		await get_tree().process_frame
		var now := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		still = still + 1 if now == last else 0
		last = now
		if still >= SETTLE_STILL_FRAMES:
			return


func _elapsed() -> float:
	return (Time.get_ticks_usec() - _started_usec) / 1000000.0


func _sample() -> void:
	var s := {
		"run": runs_done,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"memory": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"seconds": _elapsed(),
	}
	if hours > 0.0 and _frame_count > 0:
		s["frame_avg_ms"] = _frame_sum_ms / _frame_count
		s["frame_max_ms"] = _frame_max_ms
		s["long_frames"] = _long_frames
		_frame_sum_ms = 0.0
		_frame_count = 0
		_frame_max_ms = 0.0
		_long_frames = 0
	samples.append(s)
	_write(format_sample(s))


func _finish() -> void:
	_done = true
	var warm := warm_up(samples, runs_done)
	# Only samples after the warm-up can show a leak.
	leaks_found = leaks(warm, settled(samples.slice(warm.size()))) if samples.size() > warm.size() else PackedStringArray()
	if leaks_found.is_empty():
		_write("RESULT clean after %d runs" % runs_done)
	else:
		_write("RESULT leak after %d runs: %s" % [runs_done, ", ".join(leaks_found)])
	finished.emit()
	if quit_when_done:
		# Free the game first so the engine does not report it as left over,
		# and give the audio server a moment to let go of its last sounds.
		main.queue_free()
		await get_tree().create_timer(0.3).timeout
		get_tree().quit(0 if leaks_found.is_empty() else 1)


func _write(line: String) -> void:
	print(line)
	var f := FileAccess.open(log_path, FileAccess.READ_WRITE if FileAccess.file_exists(log_path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
