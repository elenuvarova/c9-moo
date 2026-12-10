extends Node2D
## Developer probe for stage 3 art: draws each candidate look of the beam with a
## cow on its way up and saves stills for Elena to compare. Not used by the game.
## Run with: godot --path . -- --art-probe --grab=<dir>

const K := Liftable.Kind
## Seconds before each still of one look, so the motion shows.
const STILLS := [0.9, 0.25, 0.25]

var _grab_dir := "user://art_probe"


func _ready() -> void:
	Controls.ensure()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--grab="):
			_grab_dir = arg.trim_prefix("--grab=")
	DirAccess.make_dir_recursive_absolute(_grab_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	get_tree().root.size = Vector2i(1920, 1080)
	for look in BeamLook.NAMES.size():
		await _shoot(look)
	get_tree().quit()


func _shoot(look: int) -> void:
	var arena := load("res://scenes/game/arena.tscn").instantiate() as Arena
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "beam": true}
	arena.beam_look = look
	add_child(arena)
	var tuning := Tuning.new()
	arena.start(tuning, 7)
	arena.run.spawning = false
	arena.run.liftables.clear()
	arena.run.ufo_pos.x = 140.0
	arena.run.liftables.append(Liftable.make(K.COW, 140.0, tuning))
	for i in STILLS.size():
		await get_tree().create_timer(STILLS[i]).timeout
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_grab_dir.path_join("beam%d_%d.png" % [look, i]))
	arena.queue_free()
	await get_tree().process_frame
