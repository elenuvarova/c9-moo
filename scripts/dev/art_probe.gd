extends Node2D
## Developer probe for stage 3 art: draws the candidate looks for Elena to
## compare and saves stills. Not used by the game.
## Run with: godot --path . -- --art-probe --grab=<dir> [--probe=beam|motion|house|yard|words]
## beam: each beam look with a cow on its way up (three moments of one lift).
## motion: each tumble after a catch and each swap to the moon face, frozen at
## fixed moments so the stills are exact.
## house: the farmer's window through one look (shutters, shadow, face, "Hm."),
## the slipper in flight, and grandma's shadow in the attic.
## yard: the dog asleep, waking (bark pips), barking and trotting in; the
## washing line with its laundry.
## screens: the title, the mission report, the name entry and the board, built
## the way Main builds them, from made-up scores.

const K := Liftable.Kind
## Seconds before each still of one beam look, so the motion shows.
const BEAM_STILLS := [0.9, 0.25, 0.25]
## Moments of the tumble, as the share of the stun that has passed.
const TUMBLE_AT := [0.1, 0.3, 0.5, 0.75]
## Moments of the swap, in seconds after the face changed.
const SWAP_AT := [0.0, 0.05, 0.1, 0.15]

var _grab_dir := "user://art_probe"


func _ready() -> void:
	Controls.ensure()
	var probe := "beam"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--grab="):
			_grab_dir = arg.trim_prefix("--grab=")
		elif arg.begins_with("--probe="):
			probe = arg.trim_prefix("--probe=")
	DirAccess.make_dir_recursive_absolute(_grab_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	get_tree().root.size = Vector2i(1920, 1080)
	if probe == "screens":
		await _shoot_screens()
	elif probe == "words":
		await _shoot_words()
	elif probe == "yard":
		await _shoot_yard()
	elif probe == "house":
		await _shoot_house()
	elif probe == "motion":
		for look in UfoMotion.TUMBLE_NAMES.size():
			await _shoot_tumble(look)
		for look in UfoMotion.SWAP_NAMES.size():
			await _shoot_swap(look)
	else:
		for look in BeamLook.NAMES.size():
			await _shoot_beam(look)
	get_tree().quit()


func _arena(beam: bool) -> Arena:
	var arena := load("res://scenes/game/arena.tscn").instantiate() as Arena
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": beam}
	add_child(arena)
	var tuning := Tuning.new()
	arena.start(tuning, 7)
	arena.run.spawning = false
	arena.run.liftables.clear()
	arena.run.ufo_pos.x = 140.0
	return arena


func _save(name: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(_grab_dir.path_join(name))


func _shoot_beam(look: int) -> void:
	var arena := _arena(true)
	arena.beam_look = look
	arena.run.liftables.append(Liftable.make(K.COW, 140.0, arena.run.tuning))
	for i in BEAM_STILLS.size():
		await get_tree().create_timer(BEAM_STILLS[i]).timeout
		_save("beam%d_%d.png" % [look, i])
	arena.queue_free()
	await get_tree().process_frame


## The arena is frozen (no physics), so each still shows exactly one moment.
func _shoot_tumble(look: int) -> void:
	var arena := _arena(false)
	arena.tumble_look = look
	await get_tree().physics_frame
	arena.set_physics_process(false)
	var stun := arena.run.tuning.stun_time
	for i in TUMBLE_AT.size():
		arena.run.stun_left = stun * (1.0 - TUMBLE_AT[i])
		arena._time = 2.0 + TUMBLE_AT[i] * stun
		arena.queue_redraw()
		await get_tree().process_frame
		_save("tumble%d_%d.png" % [look, i])
	arena.queue_free()
	await get_tree().process_frame


func _shoot_swap(look: int) -> void:
	var arena := _arena(false)
	arena.swap_look = look
	await get_tree().physics_frame
	arena.set_physics_process(false)
	arena.run.farmer.state = Watcher.State.LAMP
	for i in SWAP_AT.size():
		arena._swap_at = 2.0
		arena._time = 2.0 + SWAP_AT[i]
		arena.queue_redraw()
		await get_tree().process_frame
		_save("swap%d_%d.png" % [look, i])
	arena.queue_free()
	await get_tree().process_frame


func _shoot_house() -> void:
	var arena := _arena(false)
	await get_tree().physics_frame
	arena.set_physics_process(false)
	arena.run.ufo_pos.x = 110.0
	var f := arena.run.farmer
	var t := 10.0
	# [name, farmer state, shutters shut, seconds since shutters moved, seconds since state change, slipper age or -1]
	var shots := [
		["1-lamp-through-slats", Watcher.State.LAMP, true, 5.0, 0.5, -1.0],
		["2-shadow-shutters-open", Watcher.State.SHADOW, false, 0.06, 0.06, -1.0],
		["3-shadow-closer", Watcher.State.SHADOW, false, 5.0, 0.7, -1.0],
		["4-look", Watcher.State.LOOK, false, 5.0, 0.3, -1.0],
		["5-hm-shutters-bang", Watcher.State.SLEEP, true, 0.06, 0.06, -1.0],
		["6-asleep-shut", Watcher.State.SLEEP, true, 5.0, 5.0, -1.0],
		["7-slipper-flies", Watcher.State.ANGRY, false, 5.0, 0.2, 0.2],
		["8-slipper-falls", Watcher.State.ANGRY, false, 5.0, 0.7, 0.7],
	]
	for shot in shots:
		f.state = shot[1]
		arena._time = t
		arena._shut[&"farmer"] = shot[2]
		arena._shutter_at[&"farmer"] = t - shot[3]
		arena._state_at[&"farmer"] = t - shot[4]
		arena._slipper = {} if shot[5] < 0.0 else {"from": arena._window_rect(f).get_center(), "to": arena.run.ufo_pos, "at": t - shot[5]}
		arena.queue_redraw()
		await get_tree().process_frame
		_save("house_%s.png" % shot[0])
	f.state = Watcher.State.SLEEP
	arena.run.grandma.state = Watcher.State.SHADOW
	arena._state_at[&"grandma"] = t - 0.7
	arena._slipper = {}
	arena.queue_redraw()
	await get_tree().process_frame
	_save("house_9-grandma-shadow.png")
	arena.run.grandma.state = Watcher.State.LOOK
	arena.queue_redraw()
	await get_tree().process_frame
	_save("house_10-grandma-look.png")
	arena.queue_free()
	await get_tree().process_frame


func _shoot_yard() -> void:
	var arena := _arena(false)
	await get_tree().physics_frame
	arena.set_physics_process(false)
	var run := arena.run
	var t := run.tuning
	run.ufo_pos.x = 300.0
	for x in t.laundry_x:
		run.liftables.append(Liftable.make(K.LAUNDRY, x, t))
	var dog := Liftable.make(K.DOG, t.dog_x, t)
	run.liftables.append(dog)
	# [name, bark fill share, seconds since a bark, dog walking]
	var shots := [
		["1-asleep", 0.0, 10.0, false],
		["2-waking-third", 0.4, 10.0, false],
		["3-waking-most", 0.9, 10.0, false],
		["4-barking", 0.0, 0.2, false],
		["5-trotting-in", 0.0, 10.0, true],
	]
	for shot in shots:
		arena._time = 20.0 + shots.find(shot) * 0.37
		run.bark_fill = shot[1] * t.bark_time
		arena._bark_at = arena._time - shot[2]
		dog.vel_x = -20.0 if shot[3] else 0.0
		dog.x = t.dog_x + (30.0 if shot[3] else 0.0)
		arena.queue_redraw()
		await get_tree().process_frame
		_save("yard_%s.png" % shot[0])
	arena.queue_free()
	await get_tree().process_frame


## Every kind of pop-up at a few ages, plus the lives in the top strip.
func _shoot_words() -> void:
	var arena := _arena(false)
	await get_tree().physics_frame
	arena.set_physics_process(false)
	var run := arena.run
	run.ufo_pos.x = 120.0
	run.lives = 2
	for age in [0.05, 0.3, 0.7]:
		arena._popups.clear()
		arena._popup(Vector2(120, run.tuning.ufo_y - 20), "+2", Style.GOLD)
		arena._popup(Vector2(162, run.tuning.ufo_y - 10), "NERVES ×2", Style.LAMP)
		arena._popup(Vector2(305, 40), "DOUBLE MOO", Style.GOLD)
		arena._popup(Vector2(run.tuning.dog_x + 2, run.tuning.ground_y - 22), "WOOF", Style.INK, 1.0, &"bubble")
		arena._popup(Arena.WINDOW.get_center() + Vector2(2, -3), "Hm.", Style.INK, 1.0, &"bubble")
		arena._popup(Vector2(160, 80), "CAUGHT – COW AT 89%", Style.DANGER, 1.2, &"stamp")
		for p in arena._popups:
			p["age"] = age
		arena.queue_redraw()
		arena._hud.queue_redraw()
		await get_tree().process_frame
		_save("words_%.2f.png" % age)
	arena.queue_free()
	await get_tree().process_frame



func _shoot_screens() -> void:
	var table := ScoreTable.new()
	var now := int(Time.get_unix_time_from_system())
	for e in [["ELENA", 212], ["MOO", 180], ["ZAP", 150], ["ABC", 96], ["COW", 64], ["UFO", 40]]:
		table.submit(e[0], e[1], now)
	var flow := BoothFlow.new(Tuning.new(), table)
	var scores := Scores.new()
	scores.table = table
	var title := Attract.new()
	title.flow = flow
	add_child(title)
	await get_tree().process_frame
	_save("screen-title.png")
	title.queue_free()
	var report := MissionReportView.new()
	for k in [K.COW, K.CALF, K.COW, K.PRIZE, K.CHICKEN, K.COW]:
		report.haul.append({"kind": k, "lit": k == K.PRIZE})
	report.score = 150
	report.cause = &"dawn"
	report.times_caught = 1
	report.flow = flow
	flow.screen_time = 2.0
	add_child(report)
	await get_tree().process_frame
	_save("screen-report.png")
	report.cause = &"no_lives"
	report.times_caught = 3
	report.queue_redraw()
	await get_tree().process_frame
	_save("screen-report-busted.png")
	report.queue_free()
	flow.last_score = 150
	var entry := NameEntry.new()
	entry.picker = flow.picker if flow.picker != null else NamePicker.new()
	entry.flow = flow
	add_child(entry)
	await get_tree().process_frame
	_save("screen-name.png")
	entry.queue_free()
	var page := Leaderboard.new()
	page.table = table
	page.last_rank = 3
	add_child(page)
	await get_tree().process_frame
	_save("screen-board.png")
	page.queue_free()
