class_name MissionReportView
extends Node2D
## The report to base at the end of a night: how it ended, everything that
## came aboard as pictures with a count, the score and base's remark.
## The words come from MissionReport; this only draws them.

## Centre of the row of haul pictures, and the step between them.
const ROW_Y := 72.0
const STEP := 40.0
## Haul pictures are this much bigger than on the field, unless that is taller
## than the room between the stamp and the counts.
const GROWTH := 1.5
const ROOM := 38.0
## The stamp thumps down this long after the report appears, where the
## heading would be.
const STAMP_AT := 0.5
const STAMP_CENTRE := Vector2(160, 32)

static var _heights := {}

var haul: Array[Dictionary] = []
var score := 0
var cause := &""
var times_caught := 0
## What lit windows and holds of several cows added to the score.
var nerves := 0
var doubles := 0
## Points per Liftable.Kind on the night just played.
var kind_points: Array[int] = [1, 2, 5, 0, 0, 0, 0]
## Score for base's top remark (MissionReport.top_score).
var top_score := 45
## Chickens for base's chicken remark (MissionReport.chicken_count).
var chicken_count := 18
## Shows the prompt only once the button counts; null shows it at once.
var flow: BoothFlow


## Centres of the haul pictures: one row, STEP apart, centred on the screen.
static func layout(lines: Array[Dictionary]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := lines.size()
	for i in n:
		out.append(Vector2(ScreenKit.W * 0.5 + (i - (n - 1) * 0.5) * STEP, ROW_Y))
	return out


## A name under the picture for the kinds that look alike at this size (the
## three cows); the others are plain to see.
static func label(kind: Liftable.Kind) -> String:
	match kind:
		Liftable.Kind.CALF:
			return "calf"
		Liftable.Kind.COW:
			return "cow"
		Liftable.Kind.PRIZE:
			return "prize cow"
	return ""


## What `count` of a kind paid, before any bonus: "+14", or "" for junk.
static func paid(kind: Liftable.Kind, count: int, points: Array[int]) -> String:
	return "+%d" % (count * points[kind]) if points[kind] > 0 else ""


## The rest of the score, so that the sheet adds up; "" when there is none.
static func bonus_text(nerves_: int, doubles_: int) -> String:
	var parts := PackedStringArray()
	if nerves_ > 0:
		parts.append("nerves +%d" % nerves_)
	if doubles_ > 0:
		parts.append("moo bonus +%d" % doubles_)
	return ", ".join(parts)


const PAID_GAP := 2.0

## The width of "×7 +14" under a picture.
static func count_width(count: String, pay: String) -> float:
	var w := Style.BODY.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x
	if pay != "":
		w += PAID_GAP + Style.BODY.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x
	return w


## How much bigger than on the field a haul picture is drawn: 1.5 times, or
## as many whole screen pixels to a texel as fit into ROOM (the scarecrow is
## twice as tall as a cow).
static func growth(kind: Liftable.Kind, screen_scale: float) -> float:
	var one := Style.TEXEL * screen_scale
	var px := roundf(one * GROWTH)
	while px > 1.0 and _height(kind) * px / screen_scale > ROOM:
		px -= 1.0
	return px / one


## Rows of the sprite's first frame that hold any paint, kept after the first look.
static func _height(kind: Liftable.Kind) -> float:
	if not _heights.has(kind):
		var texture: Texture2D = ScreenKit.sprites()[ScreenKit.kind_key(kind)]
		var frame := Vector2i(int(texture.get_size().x) / Style.frame_count(texture), int(texture.get_size().y))
		_heights[kind] = float(texture.get_image().get_region(Rect2i(Vector2i.ZERO, frame)).get_used_rect().size.y)
	return _heights[kind]


## Base's remark on this night, as drawn.
func remark() -> String:
	return MissionReport.remark(haul, score, times_caught, top_score, chicken_count)


func _draw() -> void:
	ScreenKit.backdrop(self)
	var box := Rect2(16, 8, 288, 164)
	var words := MissionReport.stamp(cause, times_caught)
	# The stamp says how the night ended, so it stands in for the heading.
	ScreenKit.panel(self, box, "" if words.size() == 2 else "MISSION REPORT")
	var lines := MissionReport.lines(haul)
	var cells := layout(lines)
	var screen_scale := ScreenKit.screen_scale(self)
	for i in lines.size():
		var at := cells[i]
		var kind: Liftable.Kind = lines[i]["kind"]
		ScreenKit.sprite(self, ScreenKit.kind_key(kind), at, growth(kind, screen_scale), 0)
		var count := "×%d" % lines[i]["count"]
		var pay := paid(kind, lines[i]["count"], kind_points)
		var left := at.x - count_width(count, pay) * 0.5
		ScreenKit.text(self, count, Vector2(left, at.y + 26.0), Style.SIZE, Style.TEXT)
		if pay != "":
			ScreenKit.text(self, pay, Vector2(left + count_width(count, "") + PAID_GAP, at.y + 26.0), Style.SIZE, Style.GOLD)
		var name := label(kind)
		if name != "":
			ScreenKit.text(self, name, Vector2(at.x - STEP * 0.5, at.y + 35.0), Style.SIZE, Style.MUTED, STEP)
	if lines.is_empty():
		ScreenKit.text(self, "nothing came aboard", Vector2(0, ROW_Y + 4.0), Style.SIZE, Style.MUTED, ScreenKit.W)
	ScreenKit.text(self, bonus_text(nerves, doubles), Vector2(0, 119), Style.SIZE, Style.GOLD, ScreenKit.W)
	ScreenKit.title(self, "MOOS %d" % score, 133, Style.DISPLAY_SIZE, Style.GOLD)
	ScreenKit.text(self, remark(), Vector2(0, 147), Style.SIZE, Style.MUTED, ScreenKit.W)
	if words.size() == 2:
		var age := flow.screen_time - STAMP_AT if flow != null else 1.0
		ScreenKit.stamp(self, words[0], words[1], STAMP_CENTRE, Style.DANGER if cause == &"no_lives" else Style.GOLD, age)
	if flow == null or flow.result_takes_press():
		ScreenKit.prompt(self, "PRESS", "TO CONTINUE", 164)
