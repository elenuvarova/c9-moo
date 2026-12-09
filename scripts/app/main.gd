class_name Main
extends Node2D
## Playtest loop for the grey box: title → night → mission report → next
## night. Every finished run adds a line to user://sessions.csv.
## (Replaced by the full booth flow from Quack in plan task T10.)

enum Screen { TITLE, PLAY, RESULT }

const ARENA := preload("res://scenes/game/arena.tscn")
const TUNING := preload("res://data/tuning.tres")
## The report ignores the button for this long, so mashing does not skip it.
const RESULT_LOCK := 1.0

var session_log_path := "user://sessions.csv"
## Returns {"move": Vector2, "beam": bool}.
var input_source: Callable = Controls.read
var screen := Screen.TITLE
var arena: Arena

var _tuning: Tuning
## True at launch, so a button already down does not start a night.
var _was_pressed := true
var _screen_time := 0.0
var _lives_lost: Array[StringName] = []
var _result := {}
var _seed := 0


func _ready() -> void:
	Controls.ensure()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_tuning = TUNING.duplicate(true)
	_seed = int(Time.get_unix_time_from_system())


func _process(delta: float) -> void:
	_screen_time += delta
	var pressed: bool = input_source.call()["beam"]
	var tapped := pressed and not _was_pressed
	_was_pressed = pressed
	match screen:
		Screen.TITLE:
			if tapped:
				_start_night()
		Screen.RESULT:
			if tapped and _screen_time >= RESULT_LOCK:
				_start_night()
	queue_redraw()


func _start_night() -> void:
	if arena != null:
		arena.queue_free()
		remove_child(arena)
	arena = ARENA.instantiate()
	arena.input_source = input_source
	add_child(arena)
	_seed += 1
	arena.start(_tuning, _seed)
	_lives_lost.clear()
	arena.run.life_lost.connect(func(cause: StringName) -> void: _lives_lost.append(cause))
	arena.run_finished.connect(_on_run_finished)
	_set_screen(Screen.PLAY)


func _on_run_finished(score: int, cause: StringName) -> void:
	var run := arena.run
	SessionLog.append(session_log_path, SessionLog.format_row(int(Time.get_unix_time_from_system()), run.elapsed, score, run.hour(), cause, _lives_lost))
	_result = {
		"title": MissionReport.cause_title(cause),
		"lines": MissionReport.lines(run.haul),
		"score": score,
		"remark": MissionReport.remark(run.haul, score, run.times_caught),
	}
	_set_screen(Screen.RESULT)


func _set_screen(next: Screen) -> void:
	screen = next
	_screen_time = 0.0
	if arena != null:
		arena.visible = next == Screen.PLAY
		arena.z_index = 0


func _draw() -> void:
	match screen:
		Screen.TITLE:
			draw_rect(Rect2(0, 0, 320, 180), Style.SKY)
			draw_string(Style.DISPLAY, Vector2(0, 70), "MOO", HORIZONTAL_ALIGNMENT_CENTER, 320, 24, Style.MOON)
			draw_string(Style.BODY, Vector2(0, 96), "HOLD: beam a cow up", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.TEXT)
			draw_string(Style.BODY, Vector2(0, 108), "LIT WINDOW: let go, be the moon", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.LAMP)
			if int(_screen_time * 2.0) % 2 == 0:
				draw_string(Style.BODY, Vector2(0, 140), "PRESS SPACE TO START", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.GOLD)
		Screen.RESULT:
			draw_rect(Rect2(0, 0, 320, 180), Style.SKY)
			draw_string(Style.DISPLAY, Vector2(0, 30), _result["title"], HORIZONTAL_ALIGNMENT_CENTER, 320, 12, Style.LAMP)
			var y := 52.0
			for line: Dictionary in _result["lines"]:
				var name: String = Liftable.Kind.keys()[line["kind"]].capitalize()
				draw_string(Style.BODY, Vector2(110, y), "%s  x%d" % [name, line["count"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.TEXT)
				y += 11.0
			draw_string(Style.BODY, Vector2(0, 140), "MOOS %d" % _result["score"], HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.GOLD)
			draw_string(Style.BODY, Vector2(0, 156), _result["remark"], HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.MUTED)
			if _screen_time >= RESULT_LOCK:
				draw_string(Style.BODY, Vector2(0, 172), "PRESS SPACE FOR THE NEXT NIGHT", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Style.TEXT)
