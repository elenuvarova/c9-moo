extends SceneTree
## How a night goes for the stand-in people of tools/humans.json: the ones who
## have not read the rule, tap instead of holding, or ride the shadow by eye.
## tools/persona_stats.gd asks what the balance allows a player who knows the
## game; this asks what a visitor gets out of the first night.
##
##   godot --headless --path . -s tools/humans.gd -- [--nights=1000] [--cap=90]
##       [--only=reader,first_night] [--set=first_look_after=9] [--hours]
##
## --set changes a number of Tuning for this run only (lists: a:b:c). --hours
## adds what each hour of the night is spent on. Nothing here changes the game.

const DT := 1.0 / 60.0
const K := Liftable.Kind
const S := Watcher.State
## The middle of the farmer's window, where the warning shows (Arena._window_rect).
const WINDOW_X := 45.0
## What a second of the night is spent on, in the order it is asked.
const USES := ["tumbling", "told to let go", "hiding", "lifting a cow", "lifting junk", "beam on nothing", "flying"]

var _set := {}


func _init() -> void:
	var nights := 1000
	var cap := 90
	var only: PackedStringArray = []
	var hours := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--nights="):
			nights = int(arg.trim_prefix("--nights="))
		elif arg.begins_with("--cap="):
			cap = int(arg.trim_prefix("--cap="))
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--set="):
			var pair := arg.trim_prefix("--set=").split("=")
			_set[pair[0]] = pair[1]
		elif arg == "--hours":
			hours = true
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/humans.json"))["people"]
	print("\n## %d s, %d nights each%s\n" % [cap, nights, "" if _set.is_empty() else ", with %s" % _set])
	print("| player | busted | night, s (median) | score p10 / median / p90 | no points | first cow, s | first catch, s | catches | by hour 0-4 | cows | lit cows | nights with NERVES | DOUBLE MOO | presses | unanswered: tumble / relight / arrow under beam |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var spent := {}
	for id: String in people:
		if only.is_empty() or id in only:
			spent[id] = _row(people[id], id, nights, cap)
	if hours:
		for id: String in spent:
			_hours(people[id]["label"], spent[id])
	quit()


func _tuning(cap: int) -> Tuning:
	var t: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	t.run_time_cap = float(cap)
	for key: String in _set:
		var was: Variant = t.get(key)
		assert(was != null, "no such number in Tuning: " + key)
		if was is Array:
			var list: Array[float] = []
			for v in String(_set[key]).split(":"):
				list.append(float(v))
			t.set(key, list)
		else:
			t.set(key, type_convert(_set[key], typeof(was)))
	return t


func _row(p: Dictionary, id: String, nights: int, cap: int) -> Dictionary:
	var tuning := _tuning(cap)
	var all := {"busted": 0, "length": [], "score": [], "zero": 0, "cow": [], "catch": [], "caught": 0, "hours": [0, 0, 0, 0, 0],
		"cows": 0, "lit": 0, "nerves": 0, "combos": 0, "presses": 0, "tumble": 0, "relight": 0, "arrow": 0,
		"far": [], "missed": 0, "warned": 0, "uses": [], "in_hour": [0.0, 0.0, 0.0, 0.0, 0.0], "looks": [0, 0, 0, 0, 0], "remarks": {}}
	for h in 5:
		all["uses"].append({})
	for i in nights:
		_night(tuning, 5000 + i, p, hash([id, i]), all)
	var n := float(nights)
	var mid := func(list: Array, share := 0.5) -> String:
		if list.is_empty():
			return "–"
		list.sort()
		var v: float = list[mini(int(list.size() * share), list.size() - 1)]
		return ("%d" % v) if v == floorf(v) else "%.1f" % v
	print("| %s | %.0f%% | %s | %s / %s / %s | %.0f%% | %s | %s (%.0f%% of nights) | %.2f | %s | %.1f | %.1f | %.0f%% | %.2f | %.0f | %.1f / %.1f / %.1f |" % [
		p["label"], 100.0 * all["busted"] / n, mid.call(all["length"]), mid.call(all["score"], 0.1), mid.call(all["score"]), mid.call(all["score"], 0.9),
		100.0 * all["zero"] / n, mid.call(all["cow"]), mid.call(all["catch"]), 100.0 * all["catch"].size() / n, all["caught"] / n,
		"/".join(all["hours"].map(func(c: int) -> String: return "%.2f" % (c / n))), all["cows"] / n, all["lit"] / n, 100.0 * all["nerves"] / n,
		all["combos"] / n, all["presses"] / n, all["tumble"] / n, all["relight"] / n, all["arrow"] / n])
	all["nights"] = nights
	return all


func _hours(label: String, all: Dictionary) -> void:
	var far: Array = all["far"]
	far.sort()
	print("\n### %s\n\nSaucer to window when a warning starts: median %.0f px, farthest tenth from %.0f px (the field is 320 px wide). Warnings met: %.1f a night, missed %.0f%%.\n" % [
		label, far[far.size() / 2], far[int(far.size() * 0.9)], all["warned"] / float(all["nights"]), 100.0 * all["missed"] / maxf(all["warned"], 1.0)])
	print("| share of the hour | 00:00 | 01:00 | 02:00 | 03:00 | 04:00 |\n|---|---|---|---|---|---|")
	for use: String in USES:
		var row := "| %s |" % use
		for h in 5:
			row += " %.0f%% |" % (100.0 * float(all["uses"][h].get(use, 0.0)) / maxf(all["in_hour"][h], 0.001))
		print(row)
	var looks := "| looks a minute |"
	for h in 5:
		looks += " %.1f |" % (60.0 * all["looks"][h] / maxf(all["in_hour"][h], 0.001))
	print(looks)
	var remarks: Dictionary = all["remarks"]
	var said := remarks.keys()
	said.sort_custom(func(a: String, b: String) -> bool: return remarks[a] > remarks[b])
	print("\nBase says: " + ", ".join(said.map(func(r: String) -> String: return "\"%s\" %.0f%%" % [r, 100.0 * remarks[r] / float(all["nights"])])))


## One night; adds what happened to `all`.
func _night(tuning: Tuning, seed_value: int, p: Dictionary, rng_seed: int, all: Dictionary) -> void:
	var run := Run.new(tuning, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	run.combo.connect(func(_count: int) -> void: all["combos"] += 1)
	# [time, farmer, grandma] as shown, oldest first.
	var shown: Array = []
	var late: float = p["react"]
	var blind := false
	var ride := 0.0
	var shadow_seen_at := INF
	var was_seen := [S.SLEEP, S.SLEEP]
	var was_real := [S.SLEEP, S.SLEEP]
	var hold_until := -1.0
	var target: Liftable = null
	var think_at := 0.0
	var first_cow := -1.0
	var was_down := false
	var was_move := 0.0
	var tap_left := 0.0
	var tap_down := false
	while not run.is_over:
		var real := [run.farmer.state, run.grandma.state]
		var h := run.hour()
		for i in 2:
			if real[i] != was_real[i]:
				if real[i] == S.LOOK:
					all["looks"][h] += 1
				var begins: bool = real[i] == S.LAMP or (real[i] == S.SHADOW and was_real[i] != S.LAMP)
				if begins:
					var far := absf(run.ufo_pos.x - WINDOW_X)
					all["far"].append(far)
					all["warned"] += 1
					blind = rng.randf() < p["slip"] + p["slip_far"] * clampf(far / 255.0, 0.0, 1.0)
					all["missed"] += int(blind)
					late = p["react"] * rng.randf_range(0.75, 1.35)
					if p.has("ride"):
						ride = rng.randf_range(p["ride"][0], p["ride"][1])
		was_real = real
		shown.append([run.elapsed, real[0], real[1]])
		while shown.size() > 1 and shown[1][0] <= run.elapsed - late:
			shown.pop_front()
		var seen: Array = [shown[0][1], shown[0][2]]
		if (seen[0] == S.SHADOW and was_seen[0] != S.SHADOW) or (seen[1] == S.SHADOW and was_seen[1] != S.SHADOW):
			shadow_seen_at = run.elapsed
		was_seen = seen
		var danger := false
		if run.times_caught >= p["knows_after"] and not blind:
			match p["lets_go"]:
				"lamp":
					danger = seen.any(func(s: int) -> bool: return s == S.LAMP or s == S.SHADOW or s == S.LOOK)
				"shadow":
					danger = S.SHADOW in seen or S.LOOK in seen
				"by_eye":
					danger = S.LOOK in seen or (S.SHADOW in seen and run.elapsed >= shadow_seen_at + ride)
		# Someone who has understood does not light the beam in front of a face at the window.
		if p["knows_after"] < 99 and run.times_caught >= p["knows_after"] and S.LOOK in seen:
			danger = true
		if run.elapsed >= think_at or (target != null and not run.liftables.has(target)):
			think_at = run.elapsed + p["think"] * rng.randf_range(0.7, 1.3)
			target = _choose(run, p["wants"], target)
		var move := 0.0
		var down := false
		if run.elapsed < hold_until:
			down = true
		elif danger or run.beam.waits_for_release():
			down = false
		elif p.has("park"):
			var way: float = float(p["park"]) - run.ufo_pos.x
			if absf(way) > 2.0:
				move = signf(way)
			else:
				down = true
		elif target != null:
			var reach := tuning.beam_half_width + target.half_width * (tuning.grab_scale - 1.0) - 2.0
			var gap := clampf(target.x, tuning.ufo_min_x, tuning.ufo_max_x) - run.ufo_pos.x
			if absf(target.x - run.ufo_pos.x) <= reach:
				down = true
			else:
				move = signf(gap)
		if p.has("taps") and down:
			tap_left -= DT
			if tap_left <= 0.0:
				tap_down = not tap_down
				tap_left = p["taps"][0] if tap_down else p["taps"][1]
			down = tap_down
		var pressed := down and not was_down
		var beam_was := run.beam.on
		var caught_was := run.times_caught
		var haul_was := run.haul.size()
		run.step(DT, Vector2(move, 0.0), down, down)
		if pressed:
			all["presses"] += 1
			if not run.beam.on:
				all["tumble" if run.stun_left > 0.0 else "relight"] += 1
		if move != 0.0 and was_move == 0.0 and beam_was:
			all["arrow"] += 1
		was_down = down
		was_move = move
		if run.haul.size() > haul_was and first_cow < 0.0 and run.score > 0:
			first_cow = run.elapsed
		if run.times_caught > caught_was:
			if caught_was == 0:
				all["catch"].append(run.elapsed)
			all["caught"] += 1
			all["hours"][h] += 1
			hold_until = run.elapsed + p["after_catch"]
		var use := "flying"
		if run.stun_left > 0.0:
			use = "tumbling"
		elif run.beam.waits_for_release():
			use = "told to let go"
		elif run.beam.on:
			use = "beam on nothing"
			for item in run.liftables:
				if item.held:
					use = "lifting a cow" if item.is_cow() or use == "lifting a cow" else "lifting junk"
		elif danger or run.anyone_looking():
			use = "hiding"
		all["uses"][h][use] = float(all["uses"][h].get(use, 0.0)) + DT
		all["in_hour"][h] += DT
	var lit := 0
	for item: Dictionary in run.haul:
		if item["kind"] == K.CALF or item["kind"] == K.COW or item["kind"] == K.PRIZE:
			all["cows"] += 1
			lit += int(item["lit"])
	all["lit"] += lit
	all["nerves"] += int(lit > 0)
	all["busted"] += int(run.lives <= 0)
	all["length"].append(run.elapsed)
	all["score"].append(float(run.score))
	all["zero"] += int(run.score == 0)
	if first_cow >= 0.0:
		all["cow"].append(first_cow)
	var said := MissionReport.remark(run.haul, run.score, run.times_caught, MissionReport.top_score(tuning), MissionReport.chicken_count(tuning))
	all["remarks"][said] = int(all["remarks"].get(said, 0)) + 1


## What already rises, else the nearest thing the beam can reach (cows only, once a player knows better).
func _choose(run: Run, wants: String, current: Liftable) -> Liftable:
	var t := run.tuning
	var best: Liftable = null
	var best_cost := INF
	for item in run.liftables:
		if wants == "cows" and not item.is_cow():
			continue
		var reach := t.beam_half_width + item.half_width * (t.grab_scale - 1.0)
		if item.x < t.ufo_min_x - reach or item.x > t.ufo_max_x + reach:
			continue
		var cost := absf(item.x - run.ufo_pos.x) - item.progress * 200.0 - (15.0 if item == current else 0.0)
		if cost < best_cost:
			best_cost = cost
			best = item
	return best
