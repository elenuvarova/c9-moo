class_name Stick
extends Object
## Turns how far a stick is pushed into steps, for the screens where one push is
## one step. A worn stick trembles: the push ends only well below where it began.

## A push begins at half of what the controls report (about two thirds of a
## real stick's travel, past its dead zone)...
const PUSH := 0.5
## ...and ends below this.
const REST := 0.25


## The way one axis is pushed now (-1, 0 or 1); `was` is the answer before.
static func way(value: float, was: int) -> int:
	var side := int(signf(value))
	if absf(value) >= PUSH:
		return side
	return was if side == was and absf(value) >= REST else 0


static func ways(move: Vector2, was: Vector2i) -> Vector2i:
	return Vector2i(way(move.x, was.x), way(move.y, was.y))
