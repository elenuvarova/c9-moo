class_name Attract
extends Node2D
## Title over the bot's night: what the game is and how to start,
## readable in five seconds from a booth queue. Then the bot's night on its
## own with a caption of what it is doing (so the queue sees it let go when a
## window lights), then today's leaderboard. BoothFlow decides when.

var flow: BoothFlow
var scores: Scores
## Returns the bot's Run (or null) for the demo caption.
var run_source: Callable = func() -> Run: return null
## The operator's "press to hold" mode: the words say press, not hold.
var toggle_hold := false

## The demo strip lies along the bottom, over the grass under the ground line:
## every cow, the dog, the house and the saucer with its words stay in view.
## At the top it covered the saucer's dome and pilot.
const STRIP := Rect2(0, 161, 320, 19)
## The strip is one line high: the caption stands on the left, the prompt on the right.
const STRIP_LINE := 174.0
const STRIP_SIDE := 8.0

## The title's logo, stuck on afresh each time the title comes round.
var _logo: StickerLogo
var _was_title := false


## Caption for the demo strip: what the bot is doing right now. A look comes
## first, then a lit window, then the beam.
static func demo_caption(beam_on: bool, window_lit: bool, looking: bool, toggle := false) -> String:
	if looking:
		return "SHH. YOU ARE THE MOON"
	if window_lit:
		return "LIT WINDOW: PRESS AGAIN" if toggle else "LIT WINDOW: LET GO"
	if beam_on:
		return "PRESS TO BEAM UP" if toggle else "HOLD TO BEAM UP"
	return "FLY OVER A COW"


## The two rules on the title.
static func rules(toggle: bool) -> PackedStringArray:
	if toggle:
		return PackedStringArray(["PRESS: beam a cow up", "LIT WINDOW: press again, be the moon"])
	return PackedStringArray(["HOLD: beam a cow up", "LIT WINDOW: let go, be the moon"])


## Where the strip's prompt goes: ScreenKit.prompt_layout, moved to the right.
static func strip_prompt() -> Dictionary:
	var at := ScreenKit.prompt_layout("PRESS", "TO PLAY")
	at.x = ScreenKit.W - STRIP_SIDE - (at.w1 + at.gap + at.w2)
	return at


func caption() -> String:
	var run := run_source.call() as Run
	if run == null:
		return demo_caption(false, false, false, toggle_hold)
	return demo_caption(run.beam.on, run.window_lit(), run.anyone_looking(), toggle_hold)


## The rules as the title shows them on this booth.
func title_rules() -> PackedStringArray:
	return rules(toggle_hold)


func _ready() -> void:
	_logo = StickerLogo.new()
	_logo.position = Vector2(160, 77)
	add_child(_logo)


func phase() -> BoothFlow.AttractPhase:
	var today := scores.today_start() if scores != null else 0
	return flow.attract_phase(today) if flow != null and scores != null else BoothFlow.AttractPhase.TITLE


func _process(_delta: float) -> void:
	var title := phase() == BoothFlow.AttractPhase.TITLE
	if title and not _was_title:
		_logo.restart()
	_logo.visible = title
	_was_title = title


func _draw() -> void:
	var today := scores.today_start() if scores != null else 0
	match phase():
		BoothFlow.AttractPhase.BOARD:
			# The board panel reaches into the HUD strip; hide the strip so it does not peek out half-covered.
			draw_rect(Hud.STRIP.grow_side(SIDE_BOTTOM, 1.0), Style.SKY)
			Leaderboard.paint(self, scores.table, today, 0, Leaderboard.Footer.PROMPT, -1, 0.55)
		BoothFlow.AttractPhase.DEMO:
			_draw_demo()
		_:
			_draw_title()


## The bot's night uncovered, with one strip: the caption and the prompt.
func _draw_demo() -> void:
	draw_rect(STRIP, Color(Style.SKY, 0.85))
	draw_line(Vector2(0, STRIP.position.y), Vector2(ScreenKit.W, STRIP.position.y), Style.BAR_EDGE, 1.0)
	var run := run_source.call() as Run
	var warn := run != null and run.window_lit()
	ScreenKit.text(self, caption(), Vector2(STRIP_SIDE, STRIP_LINE), Style.SIZE, Style.LAMP if warn else Style.TEXT)
	ScreenKit.prompt(self, "PRESS", "TO PLAY", STRIP_LINE, true, strip_prompt())


func _draw_title() -> void:
	ScreenKit.backdrop(self, 0.55)
	var box := Rect2(40, 16, 240, 150)
	ScreenKit.panel(self, box)
	var pilot := flow.pilot if flow != null else Pilots.DEFAULT
	ScreenKit.sprite(self, Pilots.key(&"ufo_idle_strip", pilot), Vector2(160, 36), 1.0, -1, 8.0)
	# Left and right pick who flies: arrows either side of the saucer.
	for side in [-1.0, 1.0]:
		var tip := Vector2(160 + side * 31, 34)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 6, -5), tip + Vector2(-side * 6, 5)]), Style.LAMP)
	var lines := title_rules()
	ScreenKit.text(self, lines[0], Vector2(0, 108), Style.SIZE, Style.TEXT, ScreenKit.W)
	ScreenKit.text(self, lines[1], Vector2(0, 122), Style.SIZE, Style.LAMP, ScreenKit.W)
	ScreenKit.text(self, "LEFT / RIGHT: pick your pilot", Vector2(0, 136), Style.SIZE, Style.MUTED, ScreenKit.W)
	ScreenKit.prompt(self, "PRESS", "TO PLAY", 152)
