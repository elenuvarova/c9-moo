class_name BeamLook
extends RefCounted
## Ways to draw the tractor beam, for Elena to pick from (stage 3, art probe).
## The game uses SPARKLE (picked 10 Dec 2026); the others are kept for the
## art probe (`--art-probe`). Only draws: no game rules here.

enum Look { SOFT, STEPPED, RINGS, SPARKLE }

const NAMES := ["A soft", "B stepped", "C rings", "D sparkle (in the game)"]


## Draws the beam from the saucer's belly (`x`, `top`) down to the ground `g`.
## `half` is the half-width at the ground; `time` drives the motion.
static func draw(canvas: CanvasItem, look: int, x: float, top: float, g: float, half: float, time: float) -> void:
	match look:
		Look.STEPPED:
			_stepped(canvas, x, top, g, half, time)
		Look.RINGS:
			_rings(canvas, x, top, g, half, time)
		Look.SPARKLE:
			_sparkle(canvas, x, top, g, half, time)
		_:
			_soft(canvas, x, top, g, half, time)


static func _trapezoid(x: float, top: float, g: float, top_half: float, half: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - top_half, top), Vector2(x + top_half, top), Vector2(x + half, g), Vector2(x - half, g)])


static func _beam(a: float) -> Color:
	return Color(_base(), a)


static func _base() -> Color:
	return Color(Style.BEAM, 1.0)


## A: the grey-box beam, a soft gradient with one shimmer line.
static func _soft(c: CanvasItem, x: float, top: float, g: float, half: float, time: float) -> void:
	var strong := _beam(0.55)
	var weak := _beam(0.18)
	c.draw_polygon(_trapezoid(x, top, g, 6.0, half), PackedColorArray([strong, strong, weak, weak]))
	var shimmer := fmod(time * 40.0, g - top)
	c.draw_line(Vector2(x - half * 0.5, g - shimmer), Vector2(x + half * 0.5, g - shimmer), Color(1, 1, 1, 0.15), 1.0)
	_pool(c, x, g, half, 0.35)


## B: three flat bands, like a cel-shaded light: a pale edge, a body and a bright core.
## Thin lines climb the core so the beam reads as pulling up.
static func _stepped(c: CanvasItem, x: float, top: float, g: float, half: float, time: float) -> void:
	c.draw_colored_polygon(_trapezoid(x, top, g, 7.0, half + 2.0), _beam(0.14))
	c.draw_colored_polygon(_trapezoid(x, top, g, 5.0, half - 1.0), _beam(0.22))
	c.draw_colored_polygon(_trapezoid(x, top, g, 2.0, half * 0.4), Color(0.85, 1.0, 1.0, 0.28))
	var span := g - top
	for i in 4:
		var y := g - fmod(time * 30.0 + i * span / 4.0, span)
		var k := (y - top) / span
		var w := lerpf(5.0, half - 1.0, k)
		c.draw_line(Vector2(roundf(x - w), roundf(y)), Vector2(roundf(x + w), roundf(y)), Color(1, 1, 1, 0.22 * (1.0 - k * 0.5)), 1.0)
	_pool(c, x, g, half + 2.0, 0.3)


## C: a faint cone with bright rings that rise from the ground into the saucer.
static func _rings(c: CanvasItem, x: float, top: float, g: float, half: float, time: float) -> void:
	c.draw_colored_polygon(_trapezoid(x, top, g, 6.0, half), _beam(0.16))
	var span := g - top
	for i in 3:
		var t := fmod(time * 0.9 + i / 3.0, 1.0)
		var y := g - t * span
		var w := lerpf(half, 6.0, t)
		var a := 0.5 * sin(t * PI)
		c.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.3))
		c.draw_arc(Vector2.ZERO, w, 0.0, TAU, 24, Color(0.85, 1.0, 1.0, a), 1.5)
		c.draw_set_transform(Vector2.ZERO)
	_pool(c, x, g, half, 0.4)


## D: bright edges, a dithered body and specks of light drifting up.
static func _sparkle(c: CanvasItem, x: float, top: float, g: float, half: float, time: float) -> void:
	c.draw_colored_polygon(_trapezoid(x, top, g, 6.0, half), _beam(0.12))
	var span := g - top
	# Dither: every other pixel on every other row, inside the cone.
	for row in range(int(top) + 1, int(g), 2):
		var w := lerpf(6.0, half, (row - top) / span) - 1.0
		var shift := (row / 2) % 2
		for col in range(int(x - w) + shift, int(x + w), 2):
			c.draw_rect(Rect2(col, row, 1, 1), _beam(0.18))
	c.draw_line(Vector2(x - 6, top), Vector2(x - half, g), _beam(0.6), 1.0)
	c.draw_line(Vector2(x + 6, top), Vector2(x + half, g), _beam(0.6), 1.0)
	for i in 9:
		var t := fmod(time * 0.6 + i * 0.137, 1.0)
		var y := g - t * span
		var w := lerpf(half, 6.0, t) - 2.0
		var px := x + sin(i * 12.9) * w
		c.draw_rect(Rect2(roundf(px), roundf(y), 1, 1), Color(1, 1, 1, 0.8 * sin(t * PI)))
	_pool(c, x, g, half, 0.3)


## The pool of light on the ground.
static func _pool(c: CanvasItem, x: float, g: float, half: float, a: float) -> void:
	c.draw_set_transform(Vector2(x, g), 0.0, Vector2(1.0, 0.25))
	c.draw_circle(Vector2.ZERO, half, _beam(a))
	c.draw_set_transform(Vector2.ZERO)
