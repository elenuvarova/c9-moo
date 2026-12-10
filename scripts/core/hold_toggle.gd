class_name HoldToggle
extends RefCounted
## Turns presses into a held button for players who cannot hold one: the first
## press starts holding, the next press lets go. With `enabled` off it passes
## the button through unchanged.

var enabled := false
var _latched := false
var _was_down := false


## Takes whether the button is down now; returns whether the game should see
## it as held.
func filter(down: bool) -> bool:
	var pressed := down and not _was_down
	_was_down = down
	if not enabled:
		_latched = false
		return down
	if pressed:
		_latched = not _latched
	return _latched


## Forget any latched hold, e.g. when a new run starts. `down` is whether the
## button is down right now, so a press that started earlier is not counted.
func reset(down := false) -> void:
	_latched = false
	_was_down = down
