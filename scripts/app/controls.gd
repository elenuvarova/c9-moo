class_name Controls
extends Object
## Registers the game's input actions from code, so the bindings are readable
## here instead of as serialized events in project.godot. Every connected
## gamepad plays: a booth button box may not be device 0.

## InputMap's "any device".
const ALL_DEVICES := -1
## A beam button held this long on a screen that waits for a press is not a
## player: a pad lies face down, or something rests on a key. It is ignored
## until it is let go, so it cannot block every other keyboard and gamepad.
## During a night holding the button is the game, so nothing held there is
## stuck, however long; only what was stuck before the night stays ignored.
const STUCK_MSEC := 8000
const MAX_PADS := 8

const KEYS := {
	&"move_left": [KEY_LEFT, KEY_A],
	&"move_right": [KEY_RIGHT, KEY_D],
	&"move_up": [KEY_UP, KEY_W],
	&"move_down": [KEY_DOWN, KEY_S],
	&"beam": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z],
}
const PAD_BUTTONS := {
	&"move_left": [JOY_BUTTON_DPAD_LEFT],
	&"move_right": [JOY_BUTTON_DPAD_RIGHT],
	&"move_up": [JOY_BUTTON_DPAD_UP],
	&"move_down": [JOY_BUTTON_DPAD_DOWN],
	# Whichever input the big booth button is wired to.
	&"beam": [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START],
}
const PAD_AXES := {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

## When each beam key or button that is down went down (msec), by name; during
## a night, the last moment it was seen held there.
static var _down_since := {}
## The beam keys and buttons judged stuck, until they are let go.
static var _stuck := {}


## Safe to call more than once: rebuilds each action from scratch.
static func ensure() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.3)
		for key: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			e.device = ALL_DEVICES
			InputMap.action_add_event(action, e)
		for button: JoyButton in PAD_BUTTONS[action]:
			var b := InputEventJoypadButton.new()
			b.button_index = button
			b.device = ALL_DEVICES
			InputMap.action_add_event(action, b)
		if PAD_AXES.has(action):
			var m := InputEventJoypadMotion.new()
			m.axis = PAD_AXES[action][0]
			m.axis_value = PAD_AXES[action][1]
			m.device = ALL_DEVICES
			InputMap.action_add_event(action, m)


## Whether a beam key or button that is down belongs to a player. `night`: a
## night is being played, where a long hold is no sign of a stuck button.
static func _beam_is_fresh(now: int, night: bool) -> bool:
	var down := {}
	for key: Key in KEYS[&"beam"]:
		if Input.is_physical_key_pressed(key):
			down["key %d" % key] = true
	for pad in MAX_PADS:
		for button: JoyButton in PAD_BUTTONS[&"beam"]:
			if Input.is_joy_button_pressed(pad, button):
				down["pad %d %d" % [pad, button]] = true
	for source: String in _down_since.keys():
		if not down.has(source):
			_down_since.erase(source)
			_stuck.erase(source)
	var fresh := down.is_empty() # pressed by code, not by a device
	for source: String in down:
		if not _down_since.has(source) or (night and not _stuck.has(source)):
			_down_since[source] = now
		if now - int(_down_since[source]) >= STUCK_MSEC:
			_stuck[source] = true
		fresh = fresh or not _stuck.has(source)
	return fresh


## What the player is doing right now. A tap that went down and up between two
## frames is no longer held, but still counts for this one.
static func read(now := Time.get_ticks_msec(), night := false) -> Dictionary:
	var fresh := _beam_is_fresh(now, night)
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if move == Vector2.ZERO:
		move = Vector2(
			float(Input.is_action_just_pressed(&"move_right")) - float(Input.is_action_just_pressed(&"move_left")),
			float(Input.is_action_just_pressed(&"move_down")) - float(Input.is_action_just_pressed(&"move_up")))
	return {
		"move": move,
		"beam": (Input.is_action_pressed(&"beam") and fresh) or Input.is_action_just_pressed(&"beam"),
	}


## The same during a night: for an arena played on its own.
static func read_night() -> Dictionary:
	return read(Time.get_ticks_msec(), true)


## Lets go of the keyboard: when the window loses focus, the key-up goes to
## another window and the action would stay down. Gamepads are heard without
## focus, so what a pad holds stays held.
static func release_keys() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action) and not _pad_holds(action):
			Input.action_release(action)
	for source: String in _down_since.keys():
		if source.begins_with("key "):
			_down_since.erase(source)
			_stuck.erase(source)


static func _pad_holds(action: StringName) -> bool:
	for pad in MAX_PADS:
		for button: JoyButton in PAD_BUTTONS[action]:
			if Input.is_joy_button_pressed(pad, button):
				return true
		if PAD_AXES.has(action) and Input.get_joy_axis(pad, PAD_AXES[action][0]) * PAD_AXES[action][1] > 0.3:
			return true
	return false
