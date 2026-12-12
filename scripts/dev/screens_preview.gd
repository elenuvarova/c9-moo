extends Node2D
## Developer preview: cycles through the booth screens with sample data so
## they can be looked at or recorded. Not used by the game.
## Run with: godot --path . -- --screens-preview
## Add --grab=<dir> to save one still of each screen there (window minimised,
## drawn by hand as Main does) and quit after one round.

const SHOW_FOR := 4.0
const K := Liftable.Kind

var _views: Array[Callable] = []
var _index := -1
var _left := 0.0
var _view: Node2D
var _arena: Arena
var _bot := HeroBot.new()
var _grab_dir := ""
var _grabbed := false


func _ready() -> void:
	Controls.ensure()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--grab="):
			_grab_dir = arg.trim_prefix("--grab=")
	if _grab_dir != "":
		DirAccess.make_dir_recursive_absolute(_grab_dir)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		get_tree().root.size = Vector2i(1920, 1080)
	var table := ScoreTable.new()
	var now := int(Time.get_unix_time_from_system())
	# Neutral sample names (no sponsor-like initials: the stills go into the video);
	# scores in the range bot nights reach at 90 s.
	var rows := [["ELE", 68], ["BOB", 61], ["UFO", 55], ["ANN", 49], ["KAI", 44], ["LOU", 38], ["MOO", 31], ["ZED", 26], ["COW", 19], ["CAT", 12]]
	for i in rows.size():
		table.submit(rows[i][0], rows[i][1], now, 0, Pilots.IDS[(i * 3 + 1) % Pilots.IDS.size()])
	var haul: Array[Dictionary] = []
	for kind in [K.CALF, K.COW, K.COW, K.CALF, K.PRIZE, K.CHICKEN, K.COW, K.LAUNDRY, K.CALF]:
		haul.append({"kind": kind, "lit": kind == K.COW})
	_views = [
		func() -> Node2D:
			_start_arena()
			return Attract.new(),
		func() -> Node2D:
			# Attract in its demo slot: 10 s into the 20 s cycle.
			_start_arena()
			var v := Attract.new()
			v.scores = Scores.new()
			v.scores.table = table
			v.flow = BoothFlow.new(Tuning.new(), table)
			v.flow.screen_time = 10.0
			v.run_source = func() -> Run: return _arena.run
			return v,
		func() -> Node2D:
			# Attract in its leaderboard slot: 16 s into the 20 s cycle.
			_start_arena()
			var v := Attract.new()
			v.scores = Scores.new()
			v.scores.table = table
			v.flow = BoothFlow.new(Tuning.new(), table)
			v.flow.screen_time = 16.0
			return v,
		func() -> Node2D:
			var v := MissionReportView.new()
			v.haul = haul
			v.score = 24
			v.cause = &"dawn"
			return v,
		func() -> Node2D:
			var v := MissionReportView.new()
			v.cause = &"no_lives"
			v.times_caught = 3
			return v,
		func() -> Node2D:
			var v := NameEntry.new()
			v.picker = NamePicker.new()
			v.picker.slot = 1
			return v,
		func() -> Node2D:
			var v := Leaderboard.new()
			v.table = table
			v.last_rank = 3
			return v,
		func() -> Node2D:
			# The second-monitor board while someone is playing.
			var v := Leaderboard.new()
			v.table = table
			v.footer = Leaderboard.Footer.LIVE
			v.live_score = 23
			return v,
		func() -> Node2D:
			var v := OperatorMenuView.new()
			v.menu = OperatorMenu.new(BoothConfig.new(), 2)
			v.menu.selected = OperatorMenu.Item.HOLD
			return v,
	]
	_next()


func _process(delta: float) -> void:
	_left -= delta
	if _grab_dir != "" and not _grabbed and _left <= SHOW_FOR * 0.5:
		_grabbed = true
		_grab.call_deferred(_index)
	if _left <= 0.0:
		if _grab_dir != "" and _index == _views.size() - 1:
			get_tree().quit()
			return
		_next()
	if is_instance_valid(_view):
		_view.queue_redraw()


func _next() -> void:
	_index = (_index + 1) % _views.size()
	_left = SHOW_FOR
	_grabbed = false
	if is_instance_valid(_view):
		_view.queue_free()
	if is_instance_valid(_arena) and _index > 2:
		_arena.queue_free()
	_view = _views[_index].call()
	_view.z_index = 10
	add_child(_view)


func _start_arena() -> void:
	if is_instance_valid(_arena):
		return
	_arena = load("res://scenes/game/arena.tscn").instantiate() as Arena
	_arena.input_source = func() -> Dictionary: return _bot.decide(_arena.run)
	add_child(_arena)
	_arena.start(Tuning.new(), 7)


func _grab(index: int) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_grab_dir.path_join("screen%02d.png" % index))
