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
## The way the stick is pushed, per axis (-1, 0 or 1).
var _way := Vector2i.ZERO
var _repeat_left := 0.0
## The way the stick was already pushed as the screen opened, per axis (-1, 0
## or 1): not a push of this screen, so it does nothing until it is let go.
var _held_before := Vector2i.ZERO


func _init(held := Vector2.ZERO) -> void:
	_held_before = Stick.ways(held, Vector2i.ZERO)
	_way = _held_before


## True when the button was pressed on the last letter: the name is done.
func tick(dt: float, move: Vector2, pressed: bool) -> bool:
	var was := _way
	_way = Stick.ways(move, was)
	if _way.x != _held_before.x:
		_held_before.x = 0
	if _way.y != _held_before.y:
		_held_before.y = 0
	if _way.x != 0 and _way.x != was.x:
		slot = posmod(slot + _way.x, 3)
	if _way.y != 0 and _held_before.y == 0:
		if _way.y != was.y:
			_step_letter(_way.y)
			_repeat_left = REPEAT_AFTER
		else:
			_repeat_left -= dt
			if _repeat_left <= 0.0:
				_step_letter(_way.y)
				_repeat_left += REPEAT_EVERY
				if _repeat_left <= 0.0: # after a hitch the letters do not race to catch up
					_repeat_left = REPEAT_EVERY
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


func _step_letter(dir_y: int) -> void:
	var current := ALPHABET.find(_letters[slot])
	var change := 1 if dir_y < 0 else -1
	_letters[slot] = ALPHABET.substr(posmod(current + change, ALPHABET.length()), 1)
