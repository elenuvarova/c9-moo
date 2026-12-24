extends SceneTree
## Numbers, not verdicts: how nights go for players with a person's reactions.
## Each persona plays real nights through Run, seeing the windows `react`
## seconds late, missing some warnings, and holding on a while after a catch.
##
##   godot --headless --path . -s tools/persona_stats.gd -- [--nights=1000] [--caps=60,90,120,150]
##
## Prints one table per night length. Nothing here changes the game: the
## numbers are for deciding about balance by hand.

const DT := 1.0 / 60.0
const K := Liftable.Kind
const S := Watcher.State

## react: seconds before what the windows do reaches the hand. lets_go: at
## the "lamp" (careful), at the "shadow", or "late" (rides the shadow until
## the look is one reaction away). slip: share of warnings not noticed.
## after_catch: seconds the button stays down after a catch.
const PERSONAS := [
	{"name": "quick, careful", "react": 0.20, "lets_go": "lamp", "slip": 0.0, "after_catch": 0.3},
	{"name": "quick, shadow", "react": 0.20, "lets_go": "shadow", "slip": 0.0, "after_catch": 0.3},
	{"name": "quick, late", "react": 0.20, "lets_go": "late", "slip": 0.0, "after_catch": 0.3},
	{"name": "average, careful", "react": 0.35, "lets_go": "lamp", "slip": 0.08, "after_catch": 0.9},
	{"name": "average, shadow", "react": 0.35, "lets_go": "shadow", "slip": 0.08, "after_catch": 0.9},
	{"name": "average, late", "react": 0.35, "lets_go": "late", "slip": 0.08, "after_catch": 0.9},
	{"name": "slow, careful", "react": 0.50, "lets_go": "lamp", "slip": 0.15, "after_catch": 2.5},
	{"name": "slow, shadow", "react": 0.50, "lets_go": "shadow", "slip": 0.15, "after_catch": 2.5},
	{"name": "slow, late", "react": 0.50, "lets_go": "late", "slip": 0.15, "after_catch": 2.5},
]


func _init() -> void:
	var nights := 1000
	var caps: Array[int] = [60, 90, 120, 150]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--nights="):
			nights = int(arg.trim_prefix("--nights="))
		elif arg.begins_with("--caps="):
			caps.clear()
			for c in arg.trim_prefix("--caps=").split(","):
				caps.append(int(c))
	for cap in caps:
		_table(cap, nights)
	quit()


func _table(cap: int, nights: int) -> void:
	var tuning: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	tuning.run_time_cap = float(cap)
	var top := MissionReport.top_score(tuning)
	var wrong_animal := MissionReport.chicken_count(tuning)
	print("\n## Night of %d s, %d nights each (\"Earth is out of cows\" from %d points, \"Wrong animal\" from %d chickens)\n" % [cap, nights, top, wrong_animal])
	print("| player | score mean | p10 | median | p90 | max | busted | catches/night | by hour 0-4 | cows | under a lit window | DOUBLE MOO | chickens | %d+ chickens | barks | junk nights |" % wrong_animal)
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var remarks_by := {}
	for p: Dictionary in PERSONAS:
		var scores: Array[int] = []
		var busted := 0
		var catches := 0
		var by_hour: Array[int] = [0, 0, 0, 0, 0]
		var cows := 0
		var lit := 0
		var combos := 0
		var chickens := 0
		var chicken_nights := 0
		var barks := 0
		var junk_nights := 0
		var remarks := {}
		for i in nights:
			var n := _night(tuning, 1000 + i, p, i)
			scores.append(n["score"])
			busted += int(n["cause"] == &"no_lives")
			catches += n["caught"]
			for h: int in n["catch_hours"]:
				by_hour[h] += 1
			cows += n["cows"]
			lit += n["lit"]
			combos += n["combos"]
			chickens += n["chickens"]
			chicken_nights += int(n["chickens"] >= wrong_animal)
			barks += n["barks"]
			junk_nights += int(n["junk"] > 0)
			remarks[n["remark"]] = int(remarks.get(n["remark"], 0)) + 1
		scores.sort()
		var total := 0
		for s in scores:
			total += s
		var f := float(nights)
		print("| %s | %.1f | %d | %d | %d | %d | %.0f%% | %.2f | %s | %.1f | %.1f | %.2f | %.1f | %.0f%% | %.2f | %.0f%% |" % [
			p["name"], total / f, scores[int(f * 0.1)], scores[int(f * 0.5)], scores[mini(int(f * 0.9), nights - 1)], scores[-1],
			100.0 * busted / f, catches / f, "/".join(by_hour.map(func(c: int) -> String: return "%d%%" % roundi(100.0 * c / maxf(catches, 1.0)))),
			cows / f, lit / f, combos / f, chickens / f, 100.0 * chicken_nights / f, barks / f, 100.0 * junk_nights / f])
		remarks_by[p["name"]] = remarks
	print("\nBase's remark, share of nights:\n")
	var all := {}
	for name: String in remarks_by:
		for r: String in remarks_by[name]:
			all[r] = true
	var lines := all.keys()
	lines.sort()
	print("| player | " + " | ".join(lines) + " |")
	print("|---|" + "---|".repeat(lines.size()))
	for p: Dictionary in PERSONAS:
		var row := "| %s |" % p["name"]
		for r: String in lines:
			row += " %.0f%% |" % (100.0 * int(remarks_by[p["name"]].get(r, 0)) / float(nights))
		print(row)


## One night; returns what happened in it.
func _night(tuning: Tuning, seed_value: int, p: Dictionary, index: int) -> Dictionary:
	var run := Run.new(tuning, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p["name"], index])
	var out := {"catch_hours": [], "combos": 0, "barks": 0}
	run.combo.connect(func(_count: int) -> void: out["combos"] += 1)
	run.barked.connect(func() -> void: out["barks"] += 1)
	var react: float = p["react"]
	var seen: Array = [] # what the windows showed, oldest first: [time, farmer, grandma, farmer left, grandma left]
	var blind := false
	var was_lit := false
	var caught_seen := 0
	var hold_until := -1.0
	var target: Liftable = null
	var think_at := 0.0
	while not run.is_over:
		seen.append([run.elapsed, run.farmer.state, run.grandma.state, run.farmer.time_left, run.grandma.time_left])
		while seen.size() > 1 and seen[1][0] <= run.elapsed - react:
			seen.pop_front()
		var now: Array = seen[0]
		var states: Array = [now[1], now[2]]
		var lit: bool = states.any(func(s: int) -> bool: return s == S.LAMP or s == S.SHADOW or s == S.LOOK)
		if lit and not was_lit:
			blind = rng.randf() < p["slip"] # each warning is noticed or missed once
		was_lit = lit
		var danger := false
		if not blind:
			match p["lets_go"]:
				"lamp":
					danger = lit
				"shadow":
					danger = states.any(func(s: int) -> bool: return s == S.SHADOW or s == S.LOOK)
				"late":
					var margin := react + 0.12
					danger = states.has(S.LOOK) or (now[1] == S.SHADOW and now[3] < margin) or (now[2] == S.SHADOW and now[4] < margin)
		if run.times_caught > caught_seen:
			caught_seen = run.times_caught
			out["catch_hours"].append(run.hour())
			hold_until = run.elapsed + p["after_catch"]
		if run.elapsed >= think_at or (target != null and not run.liftables.has(target)):
			think_at = run.elapsed + 0.35
			target = _choose(run)
		var move := Vector2.ZERO
		var beam := false
		if run.elapsed < hold_until:
			beam = true # still holding on, not yet understood
		elif danger or run.beam.waits_for_release():
			beam = false
		elif target != null:
			var reach := tuning.beam_half_width + target.half_width * (tuning.grab_scale - 1.0) - 2.0
			var gap := clampf(target.x, tuning.ufo_min_x, tuning.ufo_max_x) - run.ufo_pos.x
			if absf(target.x - run.ufo_pos.x) <= reach:
				beam = true
			else:
				move = Vector2(signf(gap), 0.0)
		run.step(DT, move, beam, beam)
	var cows := 0
	var lit_count := 0
	var chickens := 0
	var junk := 0
	for h: Dictionary in run.haul:
		var kind: int = h["kind"]
		if kind == K.CALF or kind == K.COW or kind == K.PRIZE:
			cows += 1
			lit_count += int(h["lit"])
		elif kind == K.CHICKEN:
			chickens += 1
		else:
			junk += 1
	var cause := &"dawn" if run.lives > 0 else &"no_lives"
	out.merge({"score": run.score, "cause": cause, "caught": run.times_caught, "cows": cows, "lit": lit_count,
		"chickens": chickens, "junk": junk, "remark": MissionReport.remark(run.haul, run.score, run.times_caught, MissionReport.top_score(tuning), MissionReport.chicken_count(tuning))})
	return out


## A cow already on its way up, else the nearest cow the beam can reach.
func _choose(run: Run) -> Liftable:
	var t := run.tuning
	var best: Liftable = null
	var best_cost := INF
	for item in run.liftables:
		if not item.is_cow():
			continue
		var reach := t.beam_half_width + item.half_width * (t.grab_scale - 1.0)
		if item.x < t.ufo_min_x - reach or item.x > t.ufo_max_x + reach:
			continue
		var cost := absf(item.x - run.ufo_pos.x) - item.progress * 200.0
		if cost < best_cost:
			best_cost = cost
			best = item
	return best
