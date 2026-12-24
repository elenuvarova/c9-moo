class_name Main
extends Node2D
## Composition root for booth screens, game runs and local persistence:
## attract → night → mission report → name → leaderboard → attract.
## Every finished night adds a line to user://sessions.csv.

## Seconds Esc must be held to open the operator menu.
const OPERATOR_HOLD := 2.0
## Seconds without a change of input before a forgotten operator menu closes:
## it pauses the game, and nobody may be there to notice.
const OPERATOR_IDLE := 60.0
## A stick that flickers looks like someone choosing, so the menu also closes
## after this long without a press of the button.
const OPERATOR_IDLE_MAX := 180.0

var session_log_path := "user://sessions.csv"
var tuning: Tuning = preload("res://data/tuning.tres")
var scores_path := "user://scores.json"
var booth_path := BoothConfig.PATH
## Returns {"move": Vector2, "beam": bool}. --demo swaps in UfoBot.
var input_source: Callable = read_controls
## Plays the player's part in --demo and the soak test.
var _player_bot: UfoBot
## Plays the night behind the attract screen: the careful bot lets go the moment
## a window lights, as the caption over it says.
var _attract_bot := UfoBot.new()

var scores: Scores
var flow: BoothFlow
var arena: Arena
var booth: BoothConfig
## The leaderboard window on a second monitor (or the board inline on attract).
var board: Booth
var _last_run: Run
var _view: Node2D
var _current_input := {"move": Vector2.ZERO, "beam": false}
var _sound: Sound
var _last_name := ""
## --no-music: the music stays off whatever the operator menu says.
var _no_music := false
var _beam_blocked := false
## --qa: what the booth is doing, for checks from outside. In the browser it
## goes to window.__moo every frame (tools/web_play.cjs); the desktop builds
## add a line to user://qa.jsonl ten times a second (tools/hands/check.py).
var qa := false
var qa_path := "user://qa.jsonl"
## The file starts over when it reaches this size: the flag may be left on at a booth.
var qa_max_bytes := 4_000_000
var _qa_file: FileAccess
var _qa_wait := 0.0
## Whether the beam button is physically down this frame.
var _button_down := false
var _lives_lost: Array[StringName] = []
var _hold := HoldToggle.new()
## Press-to-hold: a press from before the end of a tumble that is still down.
var _stale_press := false
var _menu: OperatorMenu
var _menu_view: OperatorMenuView
var _esc_held := 0.0
var _menu_idle := 0.0
var _menu_unpressed := 0.0
var _menu_input := []
var _menu_way := Vector2i.ZERO
## The prompt asks again this often what the visitor's button is called.
const NAME_BUTTON_EVERY := 0.25
var _name_button_wait := 0.0
var _esc_was_down := false
## --grab=<dir>: the game saves every frame it draws as a PNG there, plus
## sounds.csv and ufo.csv, with its window minimised. macOS skips drawing a
## window that is covered, so Godot's own movie writer only works on top of
## everything; this draws by hand and needs no visible window.
var grab_dir := ""
## --take=<seed>:<frame>[:reckless]: the seed of the night to play, how many
## physics frames to play silently before the picture starts, and which bot
## plays it (HeroBot, or RecklessBot for a catch; see tools/record_take.sh).
var take_seed := -1
var take_skip := 0
var take_reckless := false
## reckless@<seconds>: the reckless bot is caught no earlier than this.
var take_reckless_from := 0.0
var _grab_frame := 0
var _grab_track: Array[String] = []
## This frame's delta, so the --demo bot keeps time on 120 Hz screens too.
var _frame_dt := 1.0 / 60.0
## Cmd+Q and Alt+F4 ask first; the same keys again within this many
## milliseconds close the game. A visitor's stray keys cannot close a booth.
const QUIT_WINDOW := 5000
## Close requests closer together than this are one held key repeating: the
## slowest keyboard setting on Windows waits a second before the first repeat.
const QUIT_FRESH := 1100
var _close_at := -1
var _quit_note: Node2D

@onready var _arena_slot: Node2D = $ArenaSlot
@onready var _view_slot: Node2D = $ViewSlot


## Command-line flags that may reach an exported build: the booth's own, and
## --qa, which only reports and changes nothing a visitor meets. The
## developer ones (--demo, --take, --grab, --pilot, --cycle-pilots, --art-probe,
## --screens-preview)
## work only when the game runs from the project.
const BUILD_FLAGS := ["--board-window", "--no-music", "--qa"]


## `args` with the developer flags dropped when `exported`.
static func usable_args(args: PackedStringArray, exported: bool) -> PackedStringArray:
	if not exported:
		return args
	var out := PackedStringArray()
	for arg in args:
		if arg in BUILD_FLAGS:
			out.append(arg)
	return out


## A take or the --demo bot plays on its own files, never the booth's scores.
static func uses_own_files(args: PackedStringArray, take_seed_: int) -> bool:
	return take_seed_ >= 0 or "--demo" in args


func _ready() -> void:
	var args := usable_args(OS.get_cmdline_user_args(), OS.has_feature("template"))
	if "--art-probe" in args:
		# Stage 3 art candidates side by side; see scripts/dev/art_probe.gd.
		get_tree().change_scene_to_file.call_deferred("res://scenes/dev/art_probe.tscn")
		set_process(false)
		return
	if "--screens-preview" in args:
		# Developer preview of the booth screens; see scripts/dev/screens_preview.gd.
		get_tree().change_scene_to_file.call_deferred("res://scenes/dev/screens_preview.tscn")
		set_process(false)
		return
	Controls.ensure()
	# Over everything, the operator menu included.
	_quit_note = Node2D.new()
	_quit_note.z_index = 30
	_quit_note.visible = false
	_quit_note.draw.connect(_draw_quit_note)
	add_child(_quit_note)
	# Only a booth's build asks: the editor, the tests and the soak close at once.
	if OS.has_feature("template") and not OS.has_feature("web"):
		get_tree().auto_accept_quit = false
	qa = "--qa" in args
	for arg in args:
		if arg.begins_with("--grab="):
			grab_dir = arg.trim_prefix("--grab=")
		elif arg.begins_with("--take="):
			var parts := arg.trim_prefix("--take=").split(":")
			take_seed = int(parts[0])
			take_skip = int(parts[1]) if parts.size() > 1 else 0
			take_reckless = parts.size() > 2 and parts[2].begins_with("reckless")
			take_reckless_from = float(parts[2].get_slice("@", 1)) if take_reckless and "@" in parts[2] else 0.0
	if uses_own_files(args, take_seed):
		# A take or the demo bot must never touch the booth's real scores or run
		# log. Default settings and an empty table each time, so a take always
		# plays the same.
		scores_path = "user://take_scores.json"
		session_log_path = "user://take_sessions.csv"
		booth_path = "user://take_booth.cfg"
		for path in [scores_path, booth_path]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Main keeps running while the game is paused for the operator menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_arena_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_view_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_sound = Sound.new()
	add_child(_sound)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	tuning = tuning.duplicate(true) as Tuning
	scores = Scores.new()
	scores.path = scores_path
	scores.load_table()
	scores.changed.connect(_on_scores_changed)
	booth = BoothConfig.load_from(booth_path)
	flow = BoothFlow.new(tuning, scores.table)
	flow.screen_changed.connect(_on_screen_changed)
	flow.name_confirmed.connect(_on_name_confirmed)
	if "--demo" in args:
		use_bot()
	# Video takes: --pilot=<id> picks who flies; --cycle-pilots pushes right
	# every 1.25 s on the title, to film the pick.
	for arg in args:
		if arg.begins_with("--pilot="):
			flow.pilot = Pilots.or_default(arg.trim_prefix("--pilot="))
	if "--cycle-pilots" in args:
		var read := input_source
		var frames := [0]
		input_source = func() -> Dictionary:
			var input: Dictionary = (read.call() as Dictionary).duplicate()
			frames[0] += 1
			if flow.screen == BoothFlow.Screen.ATTRACT and frames[0] % 75 == 0:
				input["move"] = Vector2.RIGHT
			return input
	board = Booth.new()
	board.flow = flow
	board.scores = scores
	board.force_window = "--board-window" in args
	# Like full screen: only exported desktop builds open the window, so the
	# editor, tests and the soak never pop one up.
	board.window_allowed = (OS.has_feature("template") or board.force_window) \
		and not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	board.screens_changed.connect(_apply_window)
	add_child(board)
	_apply_booth()
	if "--no-music" in args:
		_no_music = true
		_sound.music_enabled = false
	_show_screen(flow.screen)
	if take_seed >= 0:
		_start_take()
	if grab_dir != "":
		_start_grab()


## A video take: HeroBot plays the seeded night right away, fast-forwarded in
## silence to the first frame worth filming. Same frames as tools/find_takes.gd.
func _start_take() -> void:
	flow.start_play()
	var hero: HeroBot = HeroBot.new()
	if take_reckless:
		var reckless := RecklessBot.new()
		reckless.from_time = take_reckless_from
		hero = reckless
	var take_arena := arena
	take_arena.input_source = func() -> Dictionary: return hero.decide(take_arena.run)
	take_arena.sound = null
	for i in take_skip:
		take_arena._physics_process(1.0 / 60.0)
	take_arena.sound = _sound


func _start_grab() -> void:
	DirAccess.make_dir_recursive_absolute(grab_dir)
	_sound.log_events = true
	_sound.clock = func() -> int: return _grab_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	get_tree().root.size = Vector2i(1920, 1080)


## Draws the frame by hand and saves it; called at the end of each frame.
func _grab() -> void:
	RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	image.save_png(grab_dir.path_join("f%08d.png" % _grab_frame))
	# Where the saucer is on this frame, in game units, so a video camera can follow it.
	if is_instance_valid(arena) and arena.run != null:
		_grab_track.append("%d,%.2f,%.2f,%d" % [_grab_frame, arena.run.ufo_pos.x, arena.run.ufo_pos.y, arena.run.hour()])
	_grab_frame += 1


func _save_grab_logs() -> void:
	var file := FileAccess.open(grab_dir.path_join("sounds.csv"), FileAccess.WRITE)
	file.store_line("frame,name,pitch,volume_db")
	for e: Array in _sound.event_log:
		file.store_line("%d,%s,%.4f,%.2f" % e)
	file.close()
	var track := FileAccess.open(grab_dir.path_join("ufo.csv"), FileAccess.WRITE)
	track.store_line("frame,x,y,hour")
	for line in _grab_track:
		track.store_line(line)
	track.close()


## The booth's own keys and pads. During a night a held button is the game;
## on every other screen one held for long is something resting on it. Under
## the operator menu nobody is playing, whatever screen is behind it.
func read_controls(now := Time.get_ticks_msec()) -> Dictionary:
	return Controls.read(now, flow != null and flow.screen == BoothFlow.Screen.PLAY and _menu == null)


func _notification(what: int) -> void:
	# Another window took the keyboard: the key-up will go there, not here.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Controls.release_keys()
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if grab_dir != "" and _sound != null:
			_save_grab_logs()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _quit_note != null and not get_tree().auto_accept_quit:
		if close_asked():
			get_tree().quit()


## A request to close the game (Cmd+Q, Alt+F4, the window's own button):
## shows the question, and says whether this one answers an earlier one.
func close_asked(now := Time.get_ticks_msec()) -> bool:
	var since := now - _close_at
	var again := _close_at >= 0 and since >= QUIT_FRESH and since <= QUIT_WINDOW
	_close_at = now
	_quit_note.visible = true
	return again


func _draw_quit_note() -> void:
	var box := Rect2(70, 62, 180, 50)
	ScreenKit.panel(_quit_note, box, "QUIT?", 1.0)
	ScreenKit.text(_quit_note, "wait a second, then do it again", Vector2(box.position.x, box.position.y + 37), Style.SIZE, Style.TEXT, box.size.x)


## The careful bot plays the player's part (--demo, soak).
func use_bot() -> void:
	_player_bot = UfoBot.new()
	input_source = func() -> Dictionary:
		var run := arena.run if is_instance_valid(arena) and flow.screen == BoothFlow.Screen.PLAY else null
		return _player_bot.decide(run, _frame_dt)


func _process(delta: float) -> void:
	_frame_dt = delta
	if _quit_note.visible and Time.get_ticks_msec() - _close_at > QUIT_WINDOW:
		_quit_note.visible = false
	if grab_dir != "":
		_grab.call_deferred()
	_name_button_wait -= delta
	if _name_button_wait <= 0.0:
		_name_the_button()
	var input: Dictionary = input_source.call()
	if qa:
		_report_qa(delta)
	if _operator_tick(delta, input):
		return
	var was_screen := flow.screen
	flow.set_today(scores.today_start())
	flow.tick(delta, input)
	# A new pilot on the title: the demo saucer changes crew at once.
	if is_instance_valid(arena) and arena.pilot != flow.pilot:
		arena.pilot = flow.pilot
		_sound.play(&"blip")
	var down := bool(input.get("beam", false))
	_button_down = down
	if was_screen != flow.screen and flow.screen == BoothFlow.Screen.PLAY:
		_hold.reset(down)
		_stale_press = false
		if down:
			_beam_blocked = true
	_current_input = input.duplicate(true)
	# A press in the tumble after a catch must not latch: the beam would light by
	# itself when the tumble ends and cost the next life.
	if _hold.enabled and flow.screen == BoothFlow.Screen.PLAY and is_instance_valid(arena) and arena.run != null and arena.run.stun_left > 0.0:
		_hold.reset(down)
		_stale_press = down
	_stale_press = _stale_press and down
	# Toggle-hold mode only changes what the saucer sees, never the screen flow.
	_current_input["beam"] = _hold.filter(down)
	if _beam_blocked:
		_current_input["beam"] = false
		if not down:
			_beam_blocked = false
			_hold.reset(false)
	# A press still held from the start (or from closing the menu) is a player
	# waiting to learn the beam needs a new press: the arena says LET GO.
	_current_input["blocked"] = (_beam_blocked or _stale_press) and down
	# The button itself: whoever holds it is at the controls, beam or no beam.
	_current_input["down"] = down
	if flow.screen == BoothFlow.Screen.NAME and flow.picker != null:
		var now := flow.picker.name() + str(flow.picker.slot)
		if now != _last_name:
			_sound.play(&"blip")
			_last_name = now
	if is_instance_valid(_view):
		_view.queue_redraw()
	var playing := flow.screen == BoothFlow.Screen.PLAY and is_instance_valid(arena) and arena.run != null
	board.live_score = arena.run.score if playing else -1
	# Highlight the new name only while it is news, not beside the next player's score.
	var naming := flow.screen == BoothFlow.Screen.NAME or flow.screen == BoothFlow.Screen.BOARD
	board.last_rank = flow.last_rank if naming else 0


## Hold Esc for two seconds to open the operator menu; while it is open the
## game is paused and input goes to the menu. Returns true while open.
func _operator_tick(delta: float, input: Dictionary) -> bool:
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE)
	var esc_pressed := esc and not _esc_was_down
	_esc_was_down = esc
	_esc_held = _esc_held + delta if esc else 0.0
	if _menu == null:
		if _esc_held >= OPERATOR_HOLD:
			open_operator_menu()
			_esc_held = -INF # do not reopen until Esc is released
		return false
	var move: Vector2 = input.get("move", Vector2.ZERO)
	var pressed := bool(input.get("beam", false))
	_menu_way = Stick.ways(move, _menu_way)
	var now := [_menu_way, pressed, esc]
	_menu_idle = _menu_idle + delta if now == _menu_input else 0.0
	_menu_input = now
	_menu_unpressed = 0.0 if pressed else _menu_unpressed + delta
	if _menu_idle > OPERATOR_IDLE or _menu_unpressed > OPERATOR_IDLE_MAX:
		close_operator_menu()
		return true
	match _menu.tick(move, pressed):
		&"changed":
			_sound.play(&"blip")
			_apply_booth()
			booth.save(booth_path)
		&"reset":
			_sound.play(&"reset")
			scores.reset()
		&"close":
			close_operator_menu()
	if esc_pressed:
		close_operator_menu()
		_esc_held = -INF # still held: do not open it again
	if is_instance_valid(_menu_view):
		_menu_view.queue_redraw()
	return true


func _report_qa(delta: float) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__moo=" + JSON.stringify(qa_state()) + ";", true)
		return
	_qa_wait -= delta
	if _qa_wait > 0.0:
		return
	_qa_wait = 0.1
	if _qa_file == null or _qa_file.get_position() >= qa_max_bytes:
		_qa_file = FileAccess.open(qa_path, FileAccess.WRITE)
	if _qa_file != null:
		var s := qa_state()
		s.merge(_qa_windows())
		_qa_file.store_line(JSON.stringify(s))
		_qa_file.flush()


## Monitors, windows and gamepads as the system reports them.
func _qa_windows() -> Dictionary:
	var rect := func(at: Vector2i, size: Vector2i) -> Array: return [at.x, at.y, size.x, size.y]
	var screens := []
	for i in DisplayServer.get_screen_count():
		screens.append(rect.call(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)))
	var pads := []
	for pad in Input.get_connected_joypads():
		pads.append(Input.get_joy_name(pad))
	return {
		screens = screens, window = rect.call(DisplayServer.window_get_position(), DisplayServer.window_get_size()),
		window_screen = DisplayServer.window_get_current_screen(), window_mode = DisplayServer.window_get_mode(),
		focused = DisplayServer.window_is_focused(), pads = pads, live = board.live_score,
		board = rect.call(board.window.position, board.window.size) if is_instance_valid(board.window) else [],
		board_screen = board.window_screen_source.call(),
	}


## What the booth is doing, for checks from outside (tests, --qa). Plain JSON:
## a time that is not finite (grandma waiting to be asked) reads -1.
func qa_state() -> Dictionary:
	var move: Vector2 = _current_input.get("move", Vector2.ZERO)
	var s := {
		screen = String(BoothFlow.Screen.keys()[flow.screen]).to_lower(),
		menu = _menu != null, item = _menu.selected if _menu != null else -1,
		reset_armed = _menu != null and _menu.reset_armed,
		button = _button_down, beam_blocked = _beam_blocked, move_x = move.x, move_y = move.y,
		name = flow.picker.name(), slot = flow.picker.slot, name_left = flow.name_seconds_left(),
		score = flow.last_score, cause = String(flow.last_cause), rank = flow.last_rank,
		today = scores.table.top(99, scores.today_start()).size(), pilot = String(flow.pilot),
		run_cap = tuning.run_time_cap, music = booth.music, volume = booth.volume, shake = booth.shake, toggle_hold = booth.toggle_hold,
		# Which part of the screen is showing, and when it moves on by itself.
		phase = String(BoothFlow.AttractPhase.keys()[flow.attract_phase(scores.today_start())]).to_lower() \
			if flow.screen == BoothFlow.Screen.ATTRACT else "",
		screen_time = flow.screen_time, takes_press = flow.result_takes_press() or flow.board_takes_press(),
		sfx = _sound.played.slice(-8), sfx_n = _sound.played_count, music_on = _sound.music_playing(), humming = _sound.humming,
		fps = Engine.get_frames_per_second(), nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		objects = Performance.get_monitor(Performance.OBJECT_COUNT),
		caught_total = _last_run.times_caught if _last_run != null else 0,
		haul_total = _last_run.haul.size() if _last_run != null else 0,
		quit_asked = _quit_note != null and _quit_note.visible,
		remark = "", stamp = [], report = {}, bonus = "", caption = "", place = flow.place if flow.screen == BoothFlow.Screen.NAME else 0,
	}
	# The words a visitor reads on the report and over the bot's night.
	if is_instance_valid(_view) and _view is MissionReportView:
		var page := _view as MissionReportView
		s.merge({remark = page.remark(), stamp = Array(MissionReport.stamp(page.cause, page.times_caught)),
			report = _qa_haul(MissionReport.lines(page.haul)), bonus = MissionReportView.bonus_text(page.nerves, page.doubles)}, true)
	elif is_instance_valid(_view) and _view is Attract and s["phase"] == "demo":
		s["caption"] = (_view as Attract).caption()
	if is_instance_valid(arena) and arena.run != null:
		var run := arena.run
		var left := func(w: Watcher) -> float: return w.time_left if is_finite(w.time_left) else -1.0
		s.merge({
			# The bot's night behind the title is a demo; the visitor's is not.
			demo = flow.screen != BoothFlow.Screen.PLAY, over = run.is_over,
			run_score = run.score, lives = run.lives, hour = run.hour(), elapsed = run.elapsed, cap = run.tuning.run_time_cap,
			clock = Hud.clock_text(run.elapsed, run.tuning.run_time_cap),
			x = run.ufo_pos.x, beam = run.beam.on, waits = run.beam.waits_for_release(),
			stun = run.stun_left, grace = run.grace_left, caught = run.times_caught, haul = run.haul.size(),
			bark = run.bark_fill, double = run.double_time(),
			farmer = String(Watcher.State.keys()[run.farmer.state]).to_lower(), farmer_left = left.call(run.farmer),
			grandma = String(Watcher.State.keys()[run.grandma.state]).to_lower(), grandma_left = left.call(run.grandma),
			items = run.liftables.map(_qa_item), popups = arena.qa_popups(),
		})
	return s


static func _qa_haul(lines: Array[Dictionary]) -> Dictionary:
	var counts := {}
	for line in lines:
		counts[String(Liftable.Kind.keys()[line["kind"]]).to_lower()] = line["count"]
	return counts


static func _qa_item(item: Liftable) -> Dictionary:
	# The id is text: it is too long a number for JSON.
	return {id = str(item.get_instance_id()), kind = String(Liftable.Kind.keys()[item.kind]).to_lower(),
		x = item.x, p = item.progress, held = item.held, value = item.value, half = item.half_width}


func open_operator_menu() -> void:
	var screens := 1 if OS.has_feature("web") else DisplayServer.get_screen_count()
	_menu = OperatorMenu.new(booth, screens)
	# What is held as the menu opens (an arrow leaned on, the button) is not a choice in it.
	_menu.ignore_held(_current_input.get("move", Vector2.ZERO), _button_down)
	_menu_idle = 0.0
	_menu_unpressed = 0.0
	_menu_input = []
	if OS.has_feature("web"):
		_menu.hidden = [OperatorMenu.Item.SCREEN, OperatorMenu.Item.FULLSCREEN]
	_menu_view = OperatorMenuView.new()
	_menu_view.menu = _menu
	_menu_view.z_index = 20
	_menu_view.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_menu_view)
	get_tree().paused = true
	# Sound runs while paused (the menu blips), so the hum and music are held by hand.
	_sound.hushed = true


func close_operator_menu() -> void:
	booth.save(booth_path)
	if is_instance_valid(_menu_view):
		_menu_view.queue_free()
	_menu = null
	_menu_view = null
	get_tree().paused = false
	_sound.hushed = false
	# The press that closed the menu must not reach the game as well.
	flow.swallow_press()
	_beam_blocked = true


func is_operator_menu_open() -> bool:
	return _menu != null


## Puts the booth settings into effect. A new night length reaches the next
## night: each night plays on its own copy of the tuning.
func _apply_booth() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(bus, booth.volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(booth.volume, 0.001)))
	_sound.music_enabled = booth.music and not _no_music
	tuning.run_time_cap = booth.run_cap
	_hold.enabled = booth.toggle_hold
	if is_instance_valid(arena):
		arena.shake_enabled = booth.shake
		arena.toggle_hold = booth.toggle_hold
	if is_instance_valid(_view) and _view is Attract:
		(_view as Attract).toggle_hold = booth.toggle_hold
	_apply_window()


## Monitor and full screen. Moving a full-screen window to another monitor
## is unreliable, so drop to a window, move it, then go full screen again.
func _apply_window() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var mode := BoothConfig.window_mode(booth.fullscreen, OS.has_feature("template"), false)
	var move := booth.screen < DisplayServer.get_screen_count() and DisplayServer.window_get_current_screen() != booth.screen
	if move:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(booth.screen)
	if mode >= 0 and DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func _on_run_finished(score: int, cause: StringName) -> void:
	if flow.screen == BoothFlow.Screen.ATTRACT:
		# The bot's night behind the title ended: start another one.
		_replace_arena()
		return
	if flow.screen != BoothFlow.Screen.PLAY or not is_instance_valid(arena):
		return
	var run := arena.run
	var row := SessionLog.format_row(int(Time.get_unix_time_from_system()), run.elapsed if run else 0.0, score, run.hour() if run else 0, cause, _lives_lost)
	SessionLog.append(session_log_path, row)
	_last_run = run
	flow.run_finished(score, cause, scores.today_start())


## What the prompts call the button ("" for the round one): a visitor of the
## website at a computer has no round button to look for. `pad`: the page shows
## its touch pad.
static func button_word(web: bool, pad: bool, gamepads: int) -> String:
	return "SPACE" if web and not pad and gamepads == 0 else ""


func _name_the_button() -> void:
	_name_button_wait = NAME_BUTTON_EVERY
	var web := OS.has_feature("web")
	var pad := web and bool(JavaScriptBridge.eval("!!window.mooPad", true))
	ScreenKit.button_word = button_word(web, pad, Input.get_connected_joypads().size())


func _on_screen_changed(next: BoothFlow.Screen) -> void:
	_show_screen(next)


func _show_screen(next: BoothFlow.Screen) -> void:
	_name_the_button()
	if OS.has_feature("web"):
		# The page's stick goes one way at a time; in the night it only flies left and right.
		JavaScriptBridge.eval("window.mooNight=%s;" % str(next == BoothFlow.Screen.PLAY), true)
	_clear_view()
	# Music only during the night: an attract screen that plays music all day wears a booth down.
	_sound.music(next == BoothFlow.Screen.PLAY)
	match next:
		BoothFlow.Screen.ATTRACT:
			_last_run = null
			_replace_arena()
			var attract := Attract.new()
			attract.flow = flow
			attract.scores = scores
			attract.toggle_hold = booth.toggle_hold
			attract.run_source = func() -> Run: return arena.run if is_instance_valid(arena) else null
			_set_view(attract)
		BoothFlow.Screen.PLAY:
			_last_run = null
			_lives_lost.clear()
			_sound.play(&"confirm")
			_replace_arena(true)
			arena.run.life_lost.connect(func(cause: StringName) -> void: _lives_lost.append(cause))
			# A catch cuts the beam; a latched toggle-hold must let go too, or the
			# player's next press would only unlatch it.
			arena.run.beam_lost.connect(func() -> void: _hold.reset(_button_down))
		BoothFlow.Screen.RESULT:
			_clear_arena()
			var report := MissionReportView.new()
			if _last_run != null:
				report.haul = _last_run.haul.duplicate(true)
				report.times_caught = _last_run.times_caught
				report.nerves = _last_run.nerves_points
				report.doubles = _last_run.combo_points
			report.score = flow.last_score
			# The night just played, not the length the menu says now.
			var played: Tuning = _last_run.tuning if _last_run != null else tuning
			report.top_score = MissionReport.top_score(played)
			report.chicken_count = MissionReport.chicken_count(played)
			report.kind_points = played.kind_points
			report.cause = flow.last_cause
			report.flow = flow
			_set_view(report)
		BoothFlow.Screen.NAME:
			_clear_arena()
			var name_entry := NameEntry.new()
			name_entry.picker = flow.picker
			name_entry.flow = flow
			_last_name = flow.picker.name() + str(flow.picker.slot)
			_set_view(name_entry)
		BoothFlow.Screen.BOARD:
			_clear_arena()
			var page := Leaderboard.new()
			page.table = scores.table
			page.today_start = scores.today_start()
			page.last_rank = flow.last_rank
			page.yours = flow.last_score if flow.last_rank == 0 else -1
			page.footer = Leaderboard.Footer.CONTINUE
			page.flow = flow
			_set_view(page)


func _replace_arena(with_sound := false) -> void:
	_clear_arena()
	arena = load("res://scenes/game/arena.tscn").instantiate() as Arena
	if with_sound:
		arena.input_source = _read_arena_input
		arena.sound = _sound
	else:
		var bot := _attract_bot
		var attract := arena
		arena.input_source = func() -> Dictionary: return bot.decide(attract.run)
	arena.shake_enabled = booth.shake
	arena.toggle_hold = booth.toggle_hold
	arena.hints = with_sound
	arena.pilot = flow.pilot
	_arena_slot.add_child(arena)
	arena.start(tuning.duplicate(true) as Tuning, take_seed if with_sound and take_seed >= 0 else randi())
	arena.run_finished.connect(_on_run_finished)


func _clear_arena() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	arena = null


func _set_view(view: Node2D) -> void:
	_view = view
	_view_slot.add_child(view)


func _clear_view() -> void:
	if is_instance_valid(_view):
		_view.queue_free()
	_view = null


func _read_arena_input() -> Dictionary:
	return _current_input.duplicate(true)


func _on_name_confirmed(name: String, score: int) -> void:
	_sound.play(&"confirm")
	flow.last_rank = scores.submit(name, score, flow.pilot)


func _on_scores_changed() -> void:
	if is_instance_valid(_view):
		_view.queue_redraw()
	board.redraw()
