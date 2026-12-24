class_name Leaderboard
extends Node2D
## Today's top ten saucers, plus the best score of all time. Drawn as
## its own screen after a run, inside the attract screen, and in the window on
## a second monitor; `paint` holds the drawing so all three look the same.

## X positions of the dots between a name and its score, every 4 units.
static func leader_dots(from: float, to: float) -> Array[float]:
	var out: Array[float] = []
	var x := from
	while x <= to - 1.0:
		out.append(x)
		x += 4.0
	return out


## Where a name starts, and the first column of dots.
const NAME_X := 96.0
const DOTS_X := 122.0


## The first column of dots clear of `name`: WWW and MMM reach past the first.
static func dots_from(name: String) -> float:
	var end := NAME_X + Style.BODY.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x
	return DOTS_X + 4.0 * ceilf(maxf(0.0, end + 2.0 - DOTS_X) / 4.0)


## What goes under the table: nothing, the start prompt (attract), the score
## of the run in progress (second-monitor window), or the way on (after a night).
enum Footer { NONE, PROMPT, LIVE, CONTINUE }

var table: ScoreTable
var today_start := 0
var last_rank := 0
var footer := Footer.NONE
## Score of the run being played, or -1 when nobody is playing.
var live_score := -1
## The score of the night just played when it is not in the table, or -1.
var yours := -1
## Shows the way on only once the button counts; null shows it at once.
var flow: BoothFlow


func _draw() -> void:
	paint(self, table, today_start, last_rank, footer, live_score, 1.0, yours, flow == null or flow.board_takes_press())


## The board shows today's top ten.
const ROWS := 10


static func shown_rows(table: ScoreTable, today_start: int) -> Array[Dictionary]:
	return table.top(ROWS, today_start)


static func paint(ci: CanvasItem, table: ScoreTable, today_start: int, last_rank := 0, footer := Footer.NONE, live_score := -1, backdrop := 1.0, yours_ := -1, ready_ := true) -> void:
	ScreenKit.backdrop(ci, backdrop)
	var box := Rect2(40, 6, 240, 168)
	ScreenKit.panel(ci, box, "TODAY’S TOP SAUCERS")
	if table == null:
		return
	var rows := shown_rows(table, today_start)
	if rows.is_empty():
		ScreenKit.text(ci, empty_text(yours_), Vector2(0, 80), Style.SIZE, Style.MUTED, ScreenKit.W)
	for i in rows.size():
		var y := 46.0 + i * 10.0
		var row: Dictionary = rows[i]
		var mine := i + 1 == last_rank
		if mine:
			ci.draw_rect(Rect2(box.position.x + 4, y - 7.5, box.size.x - 8, 9.5), Color(Style.GOOD, 0.16))
			ci.draw_rect(Rect2(box.position.x + 4, y - 7.5, 1.5, 9.5), Style.GOOD)
		ScreenKit.text(ci, "#%d" % (i + 1), Vector2(64, y), Style.SIZE, Style.GOOD if mine else Style.MUTED)
		# Who flew it: the pilot's head just before the name.
		var head: Texture2D = ScreenKit.sprites().get(String(Pilots.key(&"head", row.get("pilot", Pilots.DEFAULT))))
		if head != null:
			ci.draw_texture_rect(head, Rect2(Vector2(84, y - 8.0), Vector2(9, 9)), false)
		ScreenKit.text(ci, String(row["name"]), Vector2(NAME_X, y), Style.SIZE, Style.TEXT)
		var score := str(row["score"])
		ci.draw_string(Style.BODY, Vector2(150, y), score, HORIZONTAL_ALIGNMENT_RIGHT, 106, Style.SIZE, Style.GOLD)
		# Dot leaders carry the eye from the name across to its score.
		var dots_to := 256.0 - Style.BODY.get_string_size(score, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x - 5.0
		for x in leader_dots(dots_from(String(row["name"])), dots_to):
			ci.draw_rect(Rect2(x, y - 2.0, 1.0, 1.0), Color(Style.MUTED, 0.9 if mine else 0.7))
	# With a footer the all-time line moves up to make room for it.
	var best_y := 165.0 if footer == Footer.NONE else 153.0
	var best := table.top(1)
	var own := own_line(rows.is_empty(), yours_)
	if own != "":
		# Your own score matters more to you than the best of all time.
		ci.draw_rect(Rect2(box.position.x + 4, best_y - 8.5, box.size.x - 8, 11), Color(Style.GOOD, 0.16))
		ScreenKit.text(ci, own, Vector2(0, best_y), Style.SIZE, Style.TEXT, ScreenKit.W)
	elif not best.is_empty():
		ci.draw_line(Vector2(56, best_y - 11), Vector2(264, best_y - 11), Style.BAR_EDGE, 1.0)
		ScreenKit.text(ci, "all-time best: %s  %d" % [best[0]["name"], best[0]["score"]], Vector2(0, best_y), Style.SIZE, Style.MUTED, ScreenKit.W)
	match footer_shown(footer, live_score, ready_):
		&"prompt":
			ScreenKit.prompt(ci, "PRESS", "TO PLAY", 167)
		&"continue":
			ScreenKit.prompt(ci, "PRESS", "TO CONTINUE", 167)
		&"score":
			ScreenKit.text(ci, live_text(live_score), Vector2(0, 167), Style.SIZE, Style.GOLD, ScreenKit.W)


## Your own line under a table with names in it, or "" for the all-time best.
static func own_line(rows_empty: bool, yours_: int) -> String:
	return "" if rows_empty else yours_text(yours_)


## What is drawn under the table now: the way on waits until the button counts.
static func footer_shown(footer: Footer, live_score: int, ready_: bool) -> StringName:
	var kind := footer_kind(footer, live_score)
	return &"" if kind == &"continue" and not ready_ else kind


## The line for a score that is not in the ten.
static func yours_text(score: int) -> String:
	return "you: MOOS %d" % score if score >= 0 else ""


## Over an empty table; `yours_` is the score of whoever has just played.
static func empty_text(yours_: int) -> String:
	return "no scores yet. be the first" if yours_ < 0 else "no cows home yet"


## The second-monitor window's line while someone plays.
static func live_text(live_score: int) -> String:
	return "now playing: MOOS %d" % live_score


## What goes under the table: &"prompt", &"score", &"continue" or &"" (nothing). The
## second-monitor window invites the queue while nobody is playing.
static func footer_kind(footer: Footer, live_score: int) -> StringName:
	match footer:
		Footer.PROMPT:
			return &"prompt"
		Footer.LIVE:
			return &"score" if live_score >= 0 else &"prompt"
		Footer.CONTINUE:
			return &"continue"
	return &""
