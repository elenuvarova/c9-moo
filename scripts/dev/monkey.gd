class_name Monkey
extends Node
## Monkey test: MonkeyBot plays booth cycles through the real Main, opens the
## operator menu at any moment and changes settings, while every step is held
## against rules that must never break. Seeded, so a failure replays:
## tools/soak.sh --monkey [seeds] [cycles], or one seed with
## godot --headless --path . res://scenes/dev/monkey.tscn -- --seed=N --cycles=M
## Adapted from Quack.

const DT := 1.0 / 60.0
const MAX_ITEMS := 30
const MAX_POPUPS := 40
const _EPS := 0.001
## Steps between "beat" lines; tools/soak.sh reads their silence as a freeze.
const BEAT := 6000
## Which screens may follow which.
const NEXT := {
	BoothFlow.Screen.ATTRACT: [BoothFlow.Screen.PLAY],
	BoothFlow.Screen.PLAY: [BoothFlow.Screen.RESULT, BoothFlow.Screen.ATTRACT],
	BoothFlow.Screen.RESULT: [BoothFlow.Screen.NAME, BoothFlow.Screen.BOARD, BoothFlow.Screen.ATTRACT],
	BoothFlow.Screen.NAME: [BoothFlow.Screen.BOARD],
	BoothFlow.Screen.BOARD: [BoothFlow.Screen.ATTRACT],
}

signal finished

var seed_value := 1
var cycles := 50
var quit_when_done := true
var file_prefix := ""

var main: Main
var bot: MonkeyBot
var steps := 0
var cycles_done := 0
var problem := ""
## What the run covered, for the report.
var seen := {"menus": 0, "hour": 0, "names": 0, "idle": 0, "hitches": 0, "catches": 0, "cargo": 0, "pilots": {}}

var _screen := BoothFlow.Screen.ATTRACT
## Game seconds on this screen, menu time left out.
var _on_screen := 0.0
var _run: Run
var _score := 0
var _lives := 0
var _hour := 0
var _haul := 0
var _x := 0.0
var _grace := 0.0
var _beam_on := false
## Night time when the beam last went off, and when each shadow began.
var _beam_off_at := -INF
var _shadow_at := {}
var _state := {}
var _frame_dt := DT
var _mix := RandomNumberGenerator.new()


func _ready() -> void:
	if get_tree().current_scene == self:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--seed="):
				seed_value = int(a.get_slice("=", 1))
			elif a.begins_with("--cycles="):
				cycles = maxi(int(a.get_slice("=", 1)), 1)
	if file_prefix == "":
		file_prefix = "user://monkey_%d" % seed_value
	process_mode = Node.PROCESS_MODE_ALWAYS # the operator menu pauses the tree
	seed(seed_value) # Main picks night seeds with randi()
	_mix.seed = seed_value
	bot = MonkeyBot.new(seed_value)
	_remove_files()
	main = load("res://scenes/main.tscn").instantiate() as Main
	main.scores_path = file_prefix + "_scores.json"
	main.session_log_path = file_prefix + "_sessions.csv"
	main.booth_path = file_prefix + "_booth.cfg"
	add_child(main)
	main.set_process(false)
	main.input_source = _bot_input
	main.flow.screen_changed.connect(_on_screen_changed)
	main.flow.name_confirmed.connect(func(_n: String, _s: int) -> void: seen["names"] += 1)
	print("START monkey seed=%d cycles=%d" % [seed_value, cycles])


func _process(_delta: float) -> void:
	if main == null:
		return
	# A few seconds of play, then one engine frame, so freed nodes go and
	# every screen is drawn at all sorts of moments.
	for i in _mix.randi_range(20, 400):
		_step()
		if problem != "" or cycles_done >= cycles:
			_finish()
			return


func _step() -> void:
	steps += 1
	if steps % BEAT == 0:
		print("beat seed=%d step=%d cycle=%d screen=%s mood=%s" % [seed_value, steps, cycles_done, BoothFlow.Screen.keys()[main.flow.screen], MonkeyBot.Mood.keys()[bot.mood]])
	_meddle()
	# Now and then the computer hitches, or wakes from sleep minutes later.
	_frame_dt = DT
	if bot.chance(0.0002):
		_frame_dt = [0.1, 0.5, 3.0, 600.0][bot.pick(4)]
		seen["hitches"] += 1
	var before := _screen
	var in_menu := main.is_operator_menu_open()
	main._process(_frame_dt)
	if main.is_operator_menu_open():
		_check(get_tree().paused, "the menu is open but the game runs")
		return
	_check(not get_tree().paused, "the game is paused with no menu open")
	if is_instance_valid(main.arena):
		main.arena.set_physics_process(false)
		main.arena._physics_process(DT)
	# The arena steps by physics frames, so a hitch does not advance a night.
	# The frame that closes the menu belongs to the menu: the screens stood still.
	if _screen == before and not in_menu:
		_on_screen += DT if _screen == BoothFlow.Screen.PLAY else _frame_dt
	_check_run()
	_check_screen_time()


## Opens the operator menu at random and leaves it by itself after a while.
func _meddle() -> void:
	if main.is_operator_menu_open():
		if bot.chance(0.004):
			main.close_operator_menu()
	elif bot.chance(0.0003):
		main.open_operator_menu()
		seen["menus"] += 1


func _bot_input() -> Dictionary:
	var run := main.arena.run if is_instance_valid(main.arena) and main.flow.screen == BoothFlow.Screen.PLAY else null
	return bot.decide(run, _frame_dt)


func _on_screen_changed(next: BoothFlow.Screen) -> void:
	_check(next in NEXT[_screen], "screen %s went to %s" % [BoothFlow.Screen.keys()[_screen], BoothFlow.Screen.keys()[next]])
	if next == BoothFlow.Screen.ATTRACT and _screen in [BoothFlow.Screen.PLAY, BoothFlow.Screen.RESULT]:
		# Only a night nobody finished skips the name and the board, and one with points shows them first.
		_check(main.flow.last_cause == &"idle", "a night that ended by %s skipped the board" % main.flow.last_cause)
		_check((main.flow.last_score > 0) == (_screen == BoothFlow.Screen.RESULT), "an abandoned night with %d points left from %s" % [main.flow.last_score, BoothFlow.Screen.keys()[_screen]])
		seen["idle"] += 1
	if next == BoothFlow.Screen.PLAY:
		seen["pilots"][main.flow.pilot] = true
	_screen = next
	_on_screen = 0.0
	if next == BoothFlow.Screen.ATTRACT:
		cycles_done += 1
		_check_table()


## The night being played (not the bot's night behind the title) against the
## rules of docs/design.md.
func _check_run() -> void:
	var run: Run = main.arena.run if is_instance_valid(main.arena) and main.flow.screen == BoothFlow.Screen.PLAY else null
	if run == null:
		return
	var t := run.tuning
	if run != _run:
		_run = run
		_score = 0
		_lives = t.lives
		_hour = 0
		_haul = 0
		_x = run.ufo_pos.x
		_grace = 0.0
		_beam_on = false
		_beam_off_at = -INF
		_shadow_at.clear()
		_state.clear()
	_check(is_finite(run.ufo_pos.x) and run.ufo_pos.x >= t.ufo_min_x - _EPS and run.ufo_pos.x <= t.ufo_max_x + _EPS and run.ufo_pos.y == t.ufo_y,
		"the saucer is off the field at %s" % run.ufo_pos)
	_check(run.lives >= 0 and run.lives <= _lives, "lives went from %d to %d" % [_lives, run.lives])
	_check(run.lives == _lives or _grace <= _EPS, "caught again %.2f s into the grace after a catch" % _grace)
	_check(run.lives == _lives or run.farmer.state == Watcher.State.ANGRY or run.grandma.state == Watcher.State.ANGRY, "a life went with nobody at a window")
	_check(run.score >= _score, "score fell from %d to %d" % [_score, run.score])
	_check(run.haul.size() >= _haul, "the hold went from %d to %d" % [_haul, run.haul.size()])
	_check(run.hour() >= _hour and run.hour() < t.hours, "the clock went from hour %d to %d" % [_hour, run.hour()])
	# A last catch just before dawn plays its tumble out: up to stun_time longer.
	var latest := t.run_time_cap + (t.stun_time if run.lives <= 0 else 0.0)
	_check(run.elapsed <= latest + DT + _EPS, "a night went on to %.2f s with dawn at %.0f" % [run.elapsed, t.run_time_cap])
	_check(run.liftables.size() < MAX_ITEMS, "%d things on the field" % run.liftables.size())
	for item in run.liftables:
		_check(is_finite(item.x) and item.progress >= 0.0 and item.progress < 1.0, "%s at x %s, %.2f of the way up" % [Arena.cargo_word(item.kind), item.x, item.progress])
	_check(not run.beam.on or run.stun_left <= 0.0, "the beam is on while the saucer tumbles")
	_check(not (run.beam.on and _beam_on) or is_equal_approx(run.ufo_pos.x, _x), "the saucer flew with its beam on")
	# No more than three flashes a second: the beam relights only after beam_relight.
	if run.beam.on and not _beam_on:
		_check(run.elapsed - _beam_off_at >= t.beam_relight - DT - _EPS, "the beam relit after %.2f s" % (run.elapsed - _beam_off_at))
	elif _beam_on and not run.beam.on:
		_beam_off_at = run.elapsed
	# The promise of the game: a look never comes without its shadow, min_warning long.
	for w: Watcher in [run.farmer, run.grandma]:
		var was: int = _state.get(w.who, Watcher.State.SLEEP)
		if w.state == Watcher.State.SHADOW and was != Watcher.State.SHADOW:
			_shadow_at[w.who] = run.elapsed
		elif w.state == Watcher.State.LOOK and was != Watcher.State.LOOK:
			var warned: float = run.elapsed - float(_shadow_at.get(w.who, -INF))
			_check(was == Watcher.State.SHADOW and warned >= t.min_warning - DT - _EPS, "%s looked %.2f s after the shadow" % [w.who, warned])
		_state[w.who] = w.state
	_check(main.arena.popup_texts().size() < MAX_POPUPS, "%d words on screen" % main.arena.popup_texts().size())
	if run.lives < _lives:
		seen["catches"] += 1
	seen["cargo"] += run.haul.size() - _haul
	seen["hour"] = maxi(seen["hour"], run.hour())
	_score = run.score
	_lives = run.lives
	_hour = run.hour()
	_haul = run.haul.size()
	_x = run.ufo_pos.x
	_grace = run.grace_left
	_beam_on = run.beam.on


func _check_screen_time() -> void:
	var t := main.tuning
	var longest := {
		# The night being played keeps the length it started with.
		BoothFlow.Screen.PLAY: BoothConfig.RUN_CAPS[-1] + 1.0,
		BoothFlow.Screen.RESULT: t.result_time,
		BoothFlow.Screen.NAME: t.name_time_max,
		BoothFlow.Screen.BOARD: t.board_time,
	}
	if longest.has(_screen):
		_check(_on_screen <= longest[_screen] + _frame_dt + 0.1, "%s stayed up %.1f s" % [BoothFlow.Screen.keys()[_screen], _on_screen])


func _check_table() -> void:
	var rows := main.scores.table.top(1000)
	_check(rows.size() <= ScoreTable.MAX_ENTRIES, "%d scores kept" % rows.size())
	for i in rows.size():
		_check(String(rows[i]["name"]).length() == 3 and int(rows[i]["score"]) > 0, "bad row %s" % rows[i])
		_check(Pilots.IDS.has(StringName(rows[i].get("pilot", ""))), "a row flown by %s" % rows[i].get("pilot", ""))
		_check(i == 0 or int(rows[i - 1]["score"]) >= int(rows[i]["score"]), "the board is out of order at %d" % i)
	_check(BoothConfig.RUN_CAPS.has(main.tuning.run_time_cap), "night length %s" % main.tuning.run_time_cap)
	_check(Pilots.IDS.has(main.flow.pilot), "pilot %s" % main.flow.pilot)


func _check(ok: bool, what: String) -> void:
	if not ok and problem == "":
		problem = what


func _finish() -> void:
	var line := "seed=%d cycles=%d steps=%d menus=%d hitches=%d idle=%d names=%d catches=%d cargo=%d last_hour=%d pilots=%d" % [
		seed_value, cycles_done, steps, seen["menus"], seen["hitches"], seen["idle"], seen["names"], seen["catches"], seen["cargo"], seen["hour"], seen["pilots"].size()]
	print("RESULT clean %s" % line if problem == "" else "RESULT broken %s: %s" % [line, problem])
	main.close_operator_menu()
	main.queue_free()
	main = null
	_remove_files()
	finished.emit()
	if quit_when_done:
		# Give the audio server a moment to let go of its last sounds.
		var code := 0 if problem == "" else 1
		await get_tree().create_timer(0.3).timeout
		get_tree().quit(code)


func _remove_files() -> void:
	for suffix in ["_scores.json", "_scores.json.tmp", "_scores.json.bak", "_sessions.csv", "_booth.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_prefix + suffix))
