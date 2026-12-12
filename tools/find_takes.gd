extends SceneTree
## Finds video takes without opening a window: HeroBot plays many seeded
## nights through the real Arena (same code path as the game) and every
## notable moment is printed with the physics frame it happened on.
## Record one afterwards with tools/record_take.sh <seed> <first frame> <frames>.
##
## Usage: godot --headless --path . -s res://tools/find_takes.gd -- [seeds=200] [first=1] [reckless[@seconds]]
## reckless: RecklessBot, caught once on purpose (record with --take=<seed>:<frame>:reckless).
## Output: one line per event, `seed frame event detail`, then a summary per seed.

const DT := 1.0 / 60.0

var run_aborted := false
var _done := false


## Nodes added in _initialize do not get _ready yet, so the work runs on the first frame.
func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	_run_all()
	return true


func _run_all() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 200
	var first := int(args[1]) if args.size() > 1 else 1
	var reckless := false
	var reckless_from := 0.0
	for a in args:
		if a.begins_with("reckless"):
			reckless = true
			reckless_from = float(a.get_slice("@", 1)) if "@" in a else 0.0
	var tuning: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	print("seed\tframe\tevent\tdetail")
	var summary: Array[String] = []
	for s in range(first, first + count):
		summary.append(_play(s, tuning, reckless, reckless_from))
		if run_aborted:
			quit(1)
			return
	print("\nseed\tscore\thour\tframes\tcause\tcows\tlit\tcombos\tcaught\tbarks")
	for line in summary:
		print(line)
	quit()


func _play(seed_value: int, tuning: Tuning, reckless: bool, reckless_from := 0.0) -> String:
	var arena: Arena = load("res://scenes/game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.start(tuning.duplicate(true) as Tuning, seed_value)
	var bot: HeroBot = HeroBot.new()
	if reckless:
		var r := RecklessBot.new()
		r.from_time = reckless_from
		bot = r
	arena.input_source = func() -> Dictionary: return bot.decide(arena.run)
	var run := arena.run
	if run == null:
		run_aborted = true
		push_error("arena did not start")
		return ""
	var frame := [0]
	var stats := {"cows": 0, "lit": 0, "combos": 0, "caught": 0, "barks": 0, "cause": ""}
	var log := func(event: String, detail: String) -> void:
		print("%d\t%d\t%s\t%s" % [seed_value, frame[0], event, detail])
	run.beamed_up.connect(func(item: Liftable, points: int, lit: bool) -> void:
		if item.is_cow():
			stats["cows"] += 1
		if lit:
			stats["lit"] += 1
		log.call("lit_aboard" if lit else "aboard", "%s +%d" % [Liftable.Kind.keys()[item.kind].to_lower(), points]))
	run.combo.connect(func(n: int) -> void:
		stats["combos"] += 1
		log.call("combo", str(n)))
	run.caught.connect(func(who: StringName, percent: int, kind: int) -> void:
		stats["caught"] += 1
		log.call("caught", "%s %s %d%%" % [who, Arena.cargo_word(kind).to_lower() if kind >= 0 else "empty", percent]))
	run.barked.connect(func() -> void:
		stats["barks"] += 1
		log.call("bark", ""))
	run.hour_started.connect(func(h: int) -> void: log.call("hour", str(h)))
	run.finished.connect(func(score: int, cause: StringName) -> void:
		stats["cause"] = cause
		log.call("finished", "%s score=%d" % [cause, score]))
	# Watchers have no signals: their states are compared frame to frame.
	# lamp / fake (a lamp that went out) / shadow / look / hm (a look that
	# caught nothing); a look logs how high the highest thing in the air hangs.
	var was := {&"farmer": Watcher.State.SLEEP, &"grandma": Watcher.State.SLEEP}
	while not run.is_over and frame[0] < 60 * 200:
		arena._physics_process(DT)
		frame[0] += 1
		for watcher: Watcher in [run.farmer, run.grandma]:
			var before: int = was[watcher.who]
			var now := watcher.state
			if now == before:
				continue
			was[watcher.who] = now
			match now:
				Watcher.State.LAMP:
					log.call("lamp", watcher.who)
				Watcher.State.SHADOW:
					log.call("shadow", watcher.who)
				Watcher.State.LOOK:
					var hanging := 0.0
					for item in run.liftables:
						hanging = maxf(hanging, item.progress)
					log.call("look", "%s hanging=%d%% x=%d" % [watcher.who, roundi(hanging * 100.0), roundi(run.ufo_pos.x)])
				Watcher.State.SLEEP:
					if before == Watcher.State.LAMP:
						log.call("fake", watcher.who)
					elif before == Watcher.State.LOOK:
						log.call("hm", watcher.who)
	var line := "%d\t%d\t%d\t%d\t%s\t%d\t%d\t%d\t%d\t%d" % [seed_value, run.score, run.hour(), frame[0], stats["cause"], stats["cows"], stats["lit"], stats["combos"], stats["caught"], stats["barks"]]
	arena.free()
	return line
