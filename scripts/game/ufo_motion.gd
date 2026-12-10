class_name UfoMotion
extends RefCounted
## How the saucer moves when it is caught (the tumble) and when it puts the
## moon face on or takes it off (the swap). The game uses DIZZY and SQUASH
## (picked 10 Dec 2026); the rest stay for the art probe. Pure, so tested.

enum Tumble { SPIN, KNOCKED, WOBBLE, DIZZY }
enum Swap { INSTANT, SQUASH, PUFF, SHRINK }

const TUMBLE_NAMES := ["A spin", "B knocked down", "C wobble", "D dizzy stars"]
const SWAP_NAMES := ["A instant", "B squash", "C puff", "D shrink and grow"]
## How long the swap to or from the moon face takes (s).
const SWAP_TIME := 0.18


## The pose while stunned: {"angle": radians, "offset": Vector2 in game px,
## "stars": bool}. `stun_left` counts down from `stun_time` to 0.
static func tumble(look: int, stun_left: float, stun_time: float) -> Dictionary:
	var pose := {"angle": 0.0, "offset": Vector2.ZERO, "stars": false}
	if stun_left <= 0.0 or stun_time <= 0.0:
		return pose
	var k := clampf(1.0 - stun_left / stun_time, 0.0, 1.0)
	var rest := 1.0 - k
	match look:
		Tumble.KNOCKED:
			# Two backward turns that slow down, a drop and a float back up.
			pose["angle"] = -TAU * 2.0 * (1.0 - Juice.ease_out(k)) if k < 1.0 else 0.0
			pose["offset"] = Vector2(0.0, 10.0 * sin(PI * k))
		Tumble.WOBBLE:
			pose["angle"] = sin(k * TAU * 3.0) * 0.6 * rest
			pose["offset"] = Vector2(sin(k * TAU * 6.0) * 2.0 * rest, 0.0)
		Tumble.DIZZY:
			pose["angle"] = sin(k * TAU * 2.0) * 0.35 * rest
			pose["offset"] = Vector2(0.0, 2.0 * sin(PI * k))
			pose["stars"] = true
		_:
			pose["angle"] = stun_left * 10.0
	return pose


## The swap, `since` seconds after the face changed: {"scale": Vector2,
## "puff": 0..1 while a puff of cloud covers the change, else -1}.
static func swap(look: int, since: float) -> Dictionary:
	var s := clampf(since / SWAP_TIME, 0.0, 1.0)
	var out := {"scale": Vector2.ONE, "puff": -1.0}
	if s >= 1.0:
		return out
	match look:
		Swap.SQUASH:
			# Flattens at once, then wobbles back to its shape.
			var squash := 0.35 * (1.0 - s) * cos(s * PI * 3.0)
			out["scale"] = Vector2(1.0 + squash, 1.0 - squash)
		Swap.PUFF:
			out["puff"] = s
		Swap.SHRINK:
			out["scale"] = Vector2.ONE * Juice.ease_out(s)
	return out
