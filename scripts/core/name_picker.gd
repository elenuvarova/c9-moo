class_name NamePicker
extends RefCounted
## Three-letter A–Z selector, arcade style: up/down change the letter (held,
## they repeat), left/right move between letters, and the button moves to the
## next letter, saving on the third.

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## A held arrow waits this long, then repeats this often.
const REPEAT_AFTER := 0.4
const REPEAT_EVERY := 0.12

var slot := 0
var _letters: Array[String] = ["A", "A", "A"]
var _previous_move := Vector2.ZERO
var _repeat_left := 0.0


## True when the button was pressed on the last letter: the name is done.
func tick(dt: float, move: Vector2, pressed: bool) -> bool:
	if absf(move.x) > 0.5 and absf(_previous_move.x) <= 0.5:
		slot = posmod(slot + (1 if move.x > 0.0 else -1), 3)
	var vertical := absf(move.y) > 0.5
	if vertical and absf(_previous_move.y) <= 0.5:
		_step_letter(move.y)
		_repeat_left = REPEAT_AFTER
	elif vertical and signf(move.y) == signf(_previous_move.y):
		_repeat_left -= dt
		if _repeat_left <= 0.0:
			_step_letter(move.y)
			_repeat_left += REPEAT_EVERY
	_previous_move = move
	if not pressed:
		return false
	if last_slot():
		return true
	slot += 1
	return false


func last_slot() -> bool:
	return slot == 2


func name() -> String:
	return "".join(_letters)


func _step_letter(dir_y: float) -> void:
	var current := ALPHABET.find(_letters[slot])
	var change := 1 if dir_y < 0.0 else -1
	_letters[slot] = ALPHABET.substr(posmod(current + change, ALPHABET.length()), 1)
