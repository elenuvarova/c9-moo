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
## A stuck stick has let go once it has stayed in the middle this long: a push
## from one side to the other only passes it.
const LET_GO_MSEC := 100
## How far a stick must be pushed to count; a push that has begun ends below the second.
const DEAD_ZONE := 0.3
const DEAD_ZONE_REST := 0.2
## A stuck stick this far from where it rests is being pushed on purpose.
const OFF_REST := 0.5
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
## The same for a pad's stick and d-pad: the way each pushes ([direction, since
## msec]) and where the stuck ones rest. A spare pad lying on its stick would
## fly the saucer by itself and cancel the player's push the other way.
static var _push_since := {}
static var _push_stuck := {}
static var _let_go_since := {}


## Safe to call more than once: rebuilds each action from scratch.
static func ensure() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, DEAD_ZONE)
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
		if action == &"beam":
			# On the website a click closes the loading page; it goes on being the button.
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.device = ALL_DEVICES
			InputMap.action_add_event(action, click)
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
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		down["mouse"] = true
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
	# Each axis with its own dead zone. get_vector() has one for both together, and
	# then a push up that leans sideways by a hair flies the saucer.
	var move := Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_up", &"move_down")).limit_length(1.0)
	var others := _move_without_stuck_pads(now, night)
	if others != Vector2.INF:
		move = others
	if move == Vector2.ZERO and others == Vector2.INF:
		move = Vector2(
			float(Input.is_action_just_pressed(&"move_right")) - float(Input.is_action_just_pressed(&"move_left")),
			float(Input.is_action_just_pressed(&"move_down")) - float(Input.is_action_just_pressed(&"move_up")))
	return {
		"move": move,
		"beam": (Input.is_action_pressed(&"beam") and fresh) or Input.is_action_just_pressed(&"beam"),
	}


## A pad has three things that push: the stick sideways, the stick up and down,
## and the d-pad. Each is judged by itself, so a worn stick does not take the
## d-pad with it. One that has pushed one way without change for STUCK_MSEC on a
## screen that waits is not a player: it is ignored until it lets go. During a
## night a long push is flying, so nothing is judged there; what was stuck before
## stays ignored. Returns the move of everything else, or Vector2.INF while
## nothing is stuck (the usual case: the actions decide).
static func _move_without_stuck_pads(now: int, night: bool) -> Vector2:
	var rest := Vector2.ZERO
	for pad in MAX_PADS:
		var v := Vector2(
			_push([pad, "x"], Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), now, night),
			_push([pad, "y"], Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y), now, night))
		v.x += _push([pad, "dpad x"], _dpad(pad, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT), now, night)
		v.y += _push([pad, "dpad y"], _dpad(pad, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN), now, night)
		rest += v.clamp(-Vector2.ONE, Vector2.ONE)
	if _push_stuck.is_empty():
		return Vector2.INF
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		for key: Key in KEYS[action]:
			if Input.is_physical_key_pressed(key) and Input.is_action_pressed(action):
				rest += {&"move_left": Vector2.LEFT, &"move_right": Vector2.RIGHT, &"move_up": Vector2.UP, &"move_down": Vector2.DOWN}[action]
				break
	return rest.clamp(-Vector2.ONE, Vector2.ONE).limit_length(1.0)


static func _dpad(pad: int, back: JoyButton, forth: JoyButton) -> float:
	return float(Input.is_joy_button_pressed(pad, forth)) - float(Input.is_joy_button_pressed(pad, back))


## What one of those pushes says, 0 while it is stuck. A worn stick can still be
## pushed on purpose: far enough from where it rests, it counts.
static func _push(source: Array, value: float, now: int, night: bool) -> float:
	var seen: Array = _push_since.get(source, [0, now])
	var side := int(signf(value))
	# Any push past the dead zone flies the saucer, so any such push may be a stuck
	# one. It ends only well inside the zone: a trembling stick is still leaning.
	var way := side if absf(value) >= DEAD_ZONE or (side == seen[0] and absf(value) >= DEAD_ZONE_REST) else 0
	if _push_stuck.has(source):
		if way == 0 and (not _let_go_since.has(source) or now - int(_let_go_since[source]) < LET_GO_MSEC):
			if not _let_go_since.has(source):
				_let_go_since[source] = now
			return 0.0
		# A stick pushed over passes the middle; only one that stays there has let go.
		if way != 0 and (not _let_go_since.has(source) or now - int(_let_go_since[source]) < LET_GO_MSEC):
			_let_go_since.erase(source)
			return value if absf(value - float(_push_stuck[source])) > OFF_REST else 0.0
		_push_stuck.erase(source)
		_let_go_since.erase(source)
		_push_since.erase(source)
	if way == 0:
		_push_since.erase(source)
		return 0.0
	if not _push_since.has(source) or seen[0] != way or night:
		_push_since[source] = [way, now]
	if now - int(_push_since[source][1]) >= STUCK_MSEC:
		_push_stuck[source] = value
		return 0.0
	return value if absf(value) >= DEAD_ZONE else 0.0


## The same during a night: for an arena played on its own.
static func read_night() -> Dictionary:
	return read(Time.get_ticks_msec(), true)


## Lets go of the keyboard and the mouse: when the window loses focus, the key-up goes to
## another window and the action would stay down. Gamepads are heard without
## focus, so what a pad holds stays held.
static func release_keys() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action) and not _pad_holds(action):
			Input.action_release(action)
	for source: String in _down_since.keys():
		if source.begins_with("key ") or source == "mouse":
			_down_since.erase(source)
			_stuck.erase(source)


static func _pad_holds(action: StringName) -> bool:
	for pad in MAX_PADS:
		for button: JoyButton in PAD_BUTTONS[action]:
			if Input.is_joy_button_pressed(pad, button):
				return true
		if PAD_AXES.has(action) and Input.get_joy_axis(pad, PAD_AXES[action][0]) * PAD_AXES[action][1] > DEAD_ZONE:
			return true
	return false
