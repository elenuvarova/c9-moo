class_name Hud
extends Node2D
## Top strip: lives as little saucers on the left, the night clock in the
## middle (00:00 → 05:00 over the run cap), cows stolen on the right.

const STRIP := Rect2(0, 0, 320, 12)

var run: Run


func _draw() -> void:
	draw_rect(STRIP, Style.BAR)
	draw_line(Vector2(0, STRIP.end.y), Vector2(STRIP.end.x, STRIP.end.y), Style.BAR_EDGE, 0.5)
	if run == null:
		return
	for i in run.tuning.lives:
		var at := Vector2(8 + i * 12, 6.5)
		var color := Style.HULL if i < run.lives else Style.BAR_EDGE
		draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 4.5, color)
		draw_set_transform(Vector2.ZERO)
		draw_circle(at + Vector2(0, -1.5), 1.8, Style.DOME if i < run.lives else Style.BAR_EDGE)
	draw_string(Style.BODY, Vector2(0, 9.5), clock_text(run.elapsed, run.tuning.run_time_cap), HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Style.TEXT)
	draw_string(Style.BODY, Vector2(0, 9.5), "MOOS %d" % run.score, HORIZONTAL_ALIGNMENT_RIGHT, 316, 16, Style.GOLD)


## "00:00" at the start, "05:00" at the cap.
static func clock_text(elapsed: float, cap: float) -> String:
	var minutes := int(5 * 60 * clampf(elapsed / cap, 0.0, 1.0) + 0.0001)
	return "%02d:%02d" % [minutes / 60, minutes % 60]
