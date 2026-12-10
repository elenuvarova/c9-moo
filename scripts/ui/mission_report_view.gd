class_name MissionReportView
extends Node2D
## The report to base at the end of a night: how it ended, everything that
## came aboard as pictures with a count, the score and base's remark.
## The words come from MissionReport; this only draws them.

## Centre of the row of haul pictures, and the step between them.
const ROW_Y := 80.0
const STEP := 40.0

var haul: Array[Dictionary] = []
var score := 0
var cause := &""
var times_caught := 0
## Shows the prompt only once the button counts; null shows it at once.
var flow: BoothFlow


## Centres of the haul pictures: one row, STEP apart, centred on the screen.
static func layout(lines: Array[Dictionary]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := lines.size()
	for i in n:
		out.append(Vector2(ScreenKit.W * 0.5 + (i - (n - 1) * 0.5) * STEP, ROW_Y))
	return out


func _draw() -> void:
	ScreenKit.backdrop(self)
	var box := Rect2(16, 8, 288, 164)
	ScreenKit.panel(self, box, MissionReport.cause_title(cause))
	var lines := MissionReport.lines(haul)
	var cells := layout(lines)
	for i in lines.size():
		var at := cells[i]
		ScreenKit.sprite(self, ScreenKit.kind_key(lines[i]["kind"]), at, 1.0, 0)
		ScreenKit.text(self, "x%d" % lines[i]["count"], Vector2(at.x - STEP * 0.5, at.y + 22.0), 16, Style.TEXT, STEP)
	if lines.is_empty():
		ScreenKit.text(self, "nothing came aboard", Vector2(0, ROW_Y + 4.0), 16, Style.MUTED, ScreenKit.W)
	ScreenKit.title(self, "MOOS %d" % score, 126, 8, Style.GOLD)
	ScreenKit.text(self, MissionReport.remark(haul, score, times_caught), Vector2(0, 144), 16, Style.MUTED, ScreenKit.W)
	if flow == null or flow.result_takes_press():
		ScreenKit.prompt(self, "PRESS", "TO CONTINUE", 162)
