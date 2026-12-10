class_name Beam
extends RefCounted
## The tractor beam: on while the button is held, off when it is let go.
## After going off it waits out a short lock before it can light again, and
## after cut() (a catch) it stays off until the button is released and
## pressed again, so a held button never relights it by itself.

var on := false

var _tuning: Tuning
var _lock_left := 0.0
var _needs_release := false


func _init(tuning: Tuning) -> void:
	_tuning = tuning


## `allowed` false keeps the beam from lighting (the UFO is tumbling) without
## counting as a release.
func tick(dt: float, held: bool, allowed := true) -> void:
	_lock_left = maxf(_lock_left - dt, 0.0)
	if not held:
		_needs_release = false
		if on:
			_turn_off()
		return
	if not allowed:
		if on:
			_turn_off()
		return
	if not on and not _needs_release and _lock_left <= 0.0:
		on = true


## True after a cut while the button is still held: the beam will not light
## until it is let go. The arena tells the player so.
func waits_for_release() -> bool:
	return _needs_release


## Forces the beam off, as after a catch. It lights again only on a new press.
func cut() -> void:
	if on:
		_turn_off()
	_needs_release = true


func _turn_off() -> void:
	on = false
	_lock_left = _tuning.beam_relight
