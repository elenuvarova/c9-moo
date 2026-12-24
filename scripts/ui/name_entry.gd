class_name NameEntry
extends Node2D
## Three letters for the leaderboard: arrows pick, the button moves on and saves on the third.

var picker: NamePicker
## For the countdown to the automatic save.
var flow: BoothFlow
## The countdown shows for the last this many seconds.
const COUNTDOWN_FROM := 5

const BOX := Rect2(56, 20, 208, 140)
const HINT := "up/down: letter   left/right: move"
const SLOT := Vector2(24, 30)
const GAP := 8.0


## Only today's first place is a high score; the rest are in the top ten.
static func heading(place: int) -> String:
	return "NEW HIGH SCORE" if place <= 1 else "TOP TEN"


static func place_text(score: int, place: int) -> String:
	return "MOOS %d, #%d TODAY" % [score, place]


## What follows "PRESS (o)".
static func after_word(last: bool) -> String:
	return "TO SAVE" if last else "FOR NEXT LETTER"


## The panel's heading for the place being named.
func title() -> String:
	return heading(flow.place if flow != null else 1)


static func countdown_text(left: int, saves: bool) -> String:
	return ("auto-save in %d" if saves else "closing in %d") % left


func _draw() -> void:
	ScreenKit.backdrop(self)
	ScreenKit.panel(self, BOX, title())
	if flow != null:
		ScreenKit.text(self, place_text(flow.last_score, flow.place), Vector2(0, 51), Style.SIZE, Style.TEXT, ScreenKit.W)
	if picker != null:
		var left := (ScreenKit.W - (SLOT.x * 3 + GAP * 2)) * 0.5
		for i in 3:
			var cell := Rect2(left + i * (SLOT.x + GAP), 64, SLOT.x, SLOT.y)
			var active := picker.slot == i
			draw_rect(cell, Style.SKY_LOW)
			draw_rect(cell, Style.LAMP if active else Style.BAR_EDGE, false, 1.0)
			ScreenKit.text(self, picker.name().substr(i, 1), Vector2(cell.position.x, cell.end.y - 7), Style.DISPLAY_HUGE, Style.TEXT if active else Style.MUTED, SLOT.x, Style.DISPLAY)
			if active:
				_arrow(Vector2(cell.get_center().x, cell.position.y - 4), -1.0)
				_arrow(Vector2(cell.get_center().x, cell.end.y + 4), 1.0)
	ScreenKit.text(self, HINT, Vector2(0, 119), Style.SIZE, Style.MUTED, ScreenKit.W)
	var left := flow.name_seconds_left() if flow != null else 0
	if left > 0 and left <= COUNTDOWN_FROM:
		ScreenKit.text(self, countdown_text(left, flow.name_will_save()), Vector2(0, 131), Style.SIZE, Style.LAMP, ScreenKit.W)
	var last := picker == null or picker.last_slot()
	ScreenKit.prompt(self, "PRESS", after_word(last), 142, last)


func _arrow(tip: Vector2, down: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(0, 2.5 * down), tip + Vector2(-3, -1.5 * down), tip + Vector2(3, -1.5 * down),
	]), Style.LAMP)
