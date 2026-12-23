class_name NamePicker
extends RefCounted
## Three-letter A–Z selector, arcade style: up/down change the letter (held,
## they repeat), left/right move between letters, and the button moves to the
## next letter, saving on the third.

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Names the public board never shows: they are saved as MOO_NAME instead.
## English swear words and slurs, a few in Dutch and French (the booth is in
## Belgium). Short on purpose: three letters cannot say much.
const BLOCKED := [
	"ASS", "CUM", "DIC", "DIK", "FAG", "FCK", "FUC", "FUK", "FUX", "JIZ",
	"KKK", "NAZ", "NGR", "NIG", "SEX", "SHT", "TIT", "WTF",
	"KUT", "PIK", "LUL",
]
const MOO_NAME := "MOO"
## A held arrow waits this long, then repeats this often.
const REPEAT_AFTER := 0.4
const REPEAT_EVERY := 0.12

var slot := 0
var _letters: Array[String] = ["A", "A", "A"]
var _previous_move := Vector2.ZERO
var _repeat_left := 0.0
## The way the stick was already pushed as the screen opened, per axis (-1, 0
## or 1): not a push of this screen, so it does nothing until it is let go.
var _held_before := Vector2.ZERO


func _init(held := Vector2.ZERO) -> void:
	_held_before = Vector2(signf(held.x) if absf(held.x) > 0.5 else 0.0, signf(held.y) if absf(held.y) > 0.5 else 0.0)


## True when the button was pressed on the last letter: the name is done.
func tick(dt: float, move: Vector2, pressed: bool) -> bool:
	if _held_before.x != 0.0:
		if absf(move.x) > 0.5 and signf(move.x) == _held_before.x:
			move.x = 0.0
		else:
			_held_before.x = 0.0
	if _held_before.y != 0.0:
		if absf(move.y) > 0.5 and signf(move.y) == _held_before.y:
			move.y = 0.0
		else:
			_held_before.y = 0.0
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
			if _repeat_left <= 0.0: # after a hitch the letters do not race to catch up
				_repeat_left = REPEAT_EVERY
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


## The name to save: `letters`, or MOO_NAME if they spell something rude.
static func clean(letters: String) -> String:
	return MOO_NAME if letters in BLOCKED else letters


func _step_letter(dir_y: float) -> void:
	var current := ALPHABET.find(_letters[slot])
	var change := 1 if dir_y < 0.0 else -1
	_letters[slot] = ALPHABET.substr(posmod(current + change, ALPHABET.length()), 1)
