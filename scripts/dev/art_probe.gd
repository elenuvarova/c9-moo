extends Node2D
## Developer probe for stage 3 art: draws the candidate looks for Elena to
## compare and saves stills. Not used by the game.
## Run with: godot --path . -- --art-probe --grab=<dir> [--probe=beam|motion]
## beam: each beam look with a cow on its way up (three moments of one lift).
## motion: each tumble after a catch and each swap to the moon face, frozen at
## fixed moments so the stills are exact.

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
	if probe == "motion":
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
