class_name Hud
extends Node2D
## Top strip: lives as little saucers on the left, the night clock in the
## middle (00:00 → 05:00 over the run cap), cows stolen on the right.

const STRIP := Rect2(0, 0, 320, 12)

var run: Run
## Lives are little saucers flown by the night's pilot (Pilots).
var pilot: StringName = Pilots.DEFAULT:
	set(value):
		pilot = Pilots.or_default(value)
		_load_ufo()
var _ufo: Texture2D
## The saucer's visible part, measured once per pilot.
var _ufo_used := Rect2i()


func _init() -> void:
	_load_ufo()


func _load_ufo() -> void:
	var key := String(Pilots.key(&"ufo", pilot))
	var found := Style.load_sprites({key: Style.SPRITES.get(key, ""), "ufo": Style.SPRITES["ufo"]})
	_ufo = found.get(key, found.get("ufo"))
	_ufo_used = _ufo.get_image().get_used_rect() if _ufo != null else Rect2i()


func _draw() -> void:
	draw_rect(STRIP, Style.BAR)
	draw_line(Vector2(0, STRIP.end.y), Vector2(STRIP.end.x, STRIP.end.y), Style.BAR_EDGE, 0.5)
	if run == null:
		return
	for i in run.tuning.lives:
		var at := Vector2(8 + i * 13, 6.5)
		if i < run.lives and _ufo != null:
			# A little saucer per life left.
			var used := _ufo_used
			var k := 11.0 / used.size.x
			draw_texture_rect_region(_ufo, Rect2(at - Vector2(used.size) * k / 2.0, Vector2(used.size) * k), Rect2(used))
		elif i < run.lives:
			draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 4.5, Style.HULL)
			draw_set_transform(Vector2.ZERO)
			draw_circle(at + Vector2(0, -1.5), 1.8, Style.DOME)
		else:
			# A lost life is an empty outline: a different shape, not only a colour.
			draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, 4.5, 0.0, TAU, 16, Style.BAR_EDGE, 1.0)
			draw_set_transform(Vector2.ZERO)
			draw_arc(at + Vector2(0, -1.5), 1.8, PI, TAU, 8, Style.BAR_EDGE, 0.75)
	ScreenKit.tabular(self, Style.BODY, Vector2(0, 9.5), clock_text(run.elapsed, run.tuning.run_time_cap), HORIZONTAL_ALIGNMENT_CENTER, 320, Style.SIZE, Style.TEXT)
	ScreenKit.tabular(self, Style.BODY, Vector2(0, 9.5), "MOOS %d" % run.score, HORIZONTAL_ALIGNMENT_RIGHT, 316, Style.SIZE, Style.GOLD)


## "00:00" at the start, "05:00" at the cap.
static func clock_text(elapsed: float, cap: float) -> String:
	var minutes := int(5 * 60 * clampf(elapsed / cap, 0.0, 1.0) + 0.0001)
	return "%02d:%02d" % [minutes / 60, minutes % 60]
