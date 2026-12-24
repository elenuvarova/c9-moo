class_name Arena
extends Node2D
## Plays one Run: feeds it input every physics frame and draws the farm at
## night as flat shapes (grey box). Knows nothing about menus or scores.

signal run_finished(score: int, cause: StringName)

const K := Liftable.Kind
const S := Watcher.State
## How long pop-up words stay on screen (s).
const POPUP_TIME := 1.0
## Floating words: how fast they rise (px/s), the least gap between two, and
## where a word that would cover another may go instead (steps to the side,
## lines down).
const WORD_RISE := 6.0
const WORD_GAP := 2.0
const WORD_SIDE := 4.0
const WORD_SIDE_STEPS := 20
## Up first where there is room, then down: far enough to pass under the saucer.
const WORD_LINES: Array[float] = [0.0, -6.0, -10.0, 13.0, 19.0, 26.0, 32.0, 39.0, 46.0, 52.0, 58.0]
## Speech bubbles. pos is the tail's tip, at the speaker: the dog's mouth (he
## faces left, from his spot at dog_x on the ground), or the window. One art
## texel is 0.5 units, so the line, the corners and the steps are 0.5.
const DOG_MOUTH := Vector2(-4, -11)
const TEXEL := 0.5
const BUBBLE_TAIL := 5.0
const BUBBLE_H := 13.0
const BUBBLE_PAD := 4.0
const BUBBLE_OUT := 0.2
const CAUGHT_TIME := 1.2
## The first stamp of a night says why, in five words: they take longer to read.
const LESSON_TIME := 2.0
## The middle of the CAUGHT stamp: under the saucer, over the pasture.
const STAMP_AT := Vector2(160, 74)
## The slipper's flight to the saucer, then its fall (s).
const SLIPPER_FLY := 0.45
const SLIPPER_FALL := 0.5
## The farmer shows the slipper raised this long before it leaves his hand.
const SLIPPER_WINDUP := 0.15
## How long the shutters take to bang shut or swing open (s).
const SHUTTER_TIME := 0.12
const BARK_SHOW := 1.0
## "LET GO" over a saucer still held after its tumble, repeated this often.
const LET_GO_EVERY := 2.0
## The press that starts a night lasts a tenth of a second or two for most
## people: it is asked to let go only once it has plainly stayed down.
const LET_GO_AFTER := 0.5
## This many holds in a row, each shorter than TAP_MAX and with nothing aboard,
## are somebody tapping: "HOLD" shows over the saucer.
const TAPS := 3
const TAP_MAX := 0.6
## Grandma leans out of the small attic window, so she is drawn smaller.
const GRANDMA_TEXEL := 0.3
## The lamp light around a saucer that still beams: its reach, how flat it is,
## and the width of its edge.
const LAMP_RADIUS := 27.0
const LAMP_SQUASH := 0.62
const RIM_WIDTH := 1.0
## The farmhouse: walls, the farmer's window and grandma's attic window.
const HOUSE := Rect2(6, 104, 44, 46)
const WINDOW := Rect2(35.75, 139, 19.5, 12)
const ATTIC := Rect2(14.75, 121, 6.75, 9)
## Where the house sprite's top-left goes, and its units per texel.
const HOUSE_AT := Vector2(-5.5, 83.5)
const HOUSE_TEXEL := 0.75
const WASHING_LINE_Y := 138.0
const MOON_POS := Vector2(286, 34)

var run: Run
## Returns {"move": Vector2, "beam": bool}. Defaults to the keyboard and gamepad.
var input_source: Callable = Controls.read_night
## Optional: set by Main for real play; null on attract and in tests (silent).
var sound: Sound
## Off in the operator menu for players who find screen shake uncomfortable.
var shake_enabled := true
## False for the bot's night behind the title: its caption already says what it does.
var hints := true
## The operator's "press to hold" mode, for the words over the saucer.
var toggle_hold := false
## How the beam is drawn (`BeamLook.Look`); the art probe switches it.
var beam_look := BeamLook.Look.SPARKLE
## How the saucer tumbles when caught and swaps to and from the moon face
## (`UfoMotion`); the art probe switches them.
var tumble_look := UfoMotion.Tumble.DIZZY
var swap_look := UfoMotion.Swap.SQUASH
## Who flies the saucer (Pilots); only the saucer's picture and the HUD's
## lives change with it.
var pilot: StringName = Pilots.DEFAULT:
	set(value):
		pilot = Pilots.or_default(value)
		if is_instance_valid(_hud):
			_hud.pilot = pilot

var _popups: Array[Dictionary] = []
var _stars: Array[Vector2] = []
var _time := 0.0
var _trauma := 0.0
var _was := {}
## Whether the moon face was on last frame, and when it last changed.
var _moon_was := false
## Per window ("farmer", "grandma"): when its state last changed, and whether
## its shutters are shut (since the last "Hm.") with the time they moved.
var _state_at := {}
var _shut := {}
var _shutter_at := {}
## The slipper in the air: {"from", "to", "at"} or empty.
var _slipper := {}
## When the dog last barked; it barks on screen for BARK_SHOW seconds.
var _bark_at := -10.0
var _swap_at := -10.0
## When "LET GO" last showed; -INF while the button is not stuck after a catch.
var _let_go_at := -INF
## How long the press that started the night (or closed the menu) has stayed down.
var _blocked_for := 0.0
## Short holds in a row with nothing aboard, when the beam last went on (-1
## while it is off), and whether this hold brought anything up.
var _taps := 0
var _beam_since := -1.0
var _hold_paid := false
## Loaded sprites and the part of each image that is not transparent.
var _tex := {}
var _used := {}

@onready var _hud: Hud = $Hud


func _ready() -> void:
	_tex = Style.load_sprites()
	for key in _tex:
		var img := (_tex[key] as Texture2D).get_image()
		var frames := Style.frame_count(_tex[key])
		if frames > 1:
			# Strips: one box that holds every frame, measured in frame space.
			var h := img.get_height()
			var box := Rect2i()
			for f in frames:
				var r := img.get_region(Rect2i(f * h, 0, h, h)).get_used_rect()
				box = r if box.size == Vector2i.ZERO else box.merge(r)
			_used[key] = box
		else:
			_used[key] = img.get_used_rect()


func start(tuning: Tuning, seed_value: int) -> void:
	run = Run.new(tuning, seed_value)
	run.beamed_up.connect(_on_beamed_up)
	run.combo.connect(func(n: int) -> void:
		_popup(run.ufo_pos + Vector2(0, -14), "DOUBLE MOO" if n == 2 else "%d× MOO" % n, Style.GOLD)
		_sfx(&"combo"))
	run.caught.connect(_on_caught)
	run.barked.connect(func() -> void:
		_bark_at = _time
		_popup(Vector2(run.tuning.dog_x + DOG_MOUTH.x, run.tuning.ground_y + DOG_MOUTH.y), "WOOF", Style.INK, POPUP_TIME, &"bubble")
		_sfx(&"bark"))
	run.hour_started.connect(func(_h: int) -> void: _sfx(&"hour"))
	run.finished.connect(func(score: int, cause: StringName) -> void:
		if cause == &"dawn":
			_sfx(&"rooster")
		run_finished.emit(score, cause))
	_popups.clear()
	_was.clear()
	_trauma = 0.0
	_taps = 0
	_beam_since = -1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_stars.clear()
	for i in 40:
		_stars.append(Vector2(rng.randf_range(0, 320), rng.randf_range(14, 100)))
	_hud.run = run
	_hud.pilot = pilot
	queue_redraw()


## Texts of the pop-ups on screen now (for tests).
func popup_texts() -> Array:
	return _popups.map(func(p: Dictionary) -> String: return p["text"])


func _physics_process(delta: float) -> void:
	_time += delta
	for p in _popups:
		p["age"] += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p["age"] < p["life"])
	_trauma = Juice.decay(_trauma, delta)
	position = Juice.shake(_trauma, _time) if shake_enabled else Vector2.ZERO
	_hud.position = -position
	if run != null and not run.is_over:
		var input: Dictionary = input_source.call()
		var blocked := bool(input.get("blocked", false))
		run.step(delta, input["move"], input["beam"], bool(input.get("down", blocked)))
		_watch_windows()
		_watch_taps()
		_blocked_for = _blocked_for + delta if blocked else 0.0
		_ask_to_let_go(blocked and _blocked_for >= LET_GO_AFTER)
		_carry_words()
	if sound != null:
		sound.hum(run != null and not run.is_over and run.beam.on, _hum_pitch())
	if run != null:
		var face := _moon_face()
		if face != _moon_was:
			_moon_was = face
			_swap_at = _time
	queue_redraw()
	_hud.queue_redraw()


func _on_beamed_up(item: Liftable, points: int, lit: bool) -> void:
	_hold_paid = true
	var at := Vector2(item.x, run.tuning.ufo_y - 20)
	_popup(at, "+%d" % points if points > 0 else "?", Style.GOLD if points > 0 else Style.MUTED)
	if lit and item.is_cow():
		# Beside the saucer, towards the middle of the screen (above it is the top strip).
		var side := -1.0 if item.x > 160.0 else 1.0
		_popup(at + Vector2(side * 42.0, 10.0), "NERVES ×2", Style.LAMP)
		_sfx(&"nerves")
	_sfx(&"moo" if item.is_cow() else &"pop")


## What the catch stamp calls the highest thing in the beam.
static func cargo_word(kind: int) -> String:
	match kind:
		Liftable.Kind.CALF: return "CALF"
		Liftable.Kind.COW: return "COW"
		Liftable.Kind.PRIZE: return "PRIZE COW"
		Liftable.Kind.CHICKEN: return "CHICKEN"
		Liftable.Kind.SCARECROW: return "SCARECROW"
		Liftable.Kind.LAUNDRY: return "LONG JOHNS"
		Liftable.Kind.DOG: return "DOG"
	return ""


## kind: Liftable.Kind of the highest thing in the beam, -1 for an empty beam.
func _on_caught(who: StringName, percent: int, kind: int) -> void:
	var w: Watcher = run.farmer if who == &"farmer" else run.grandma
	_slipper = {"from": _window_rect(w).get_center(), "to": run.ufo_pos, "at": _time + SLIPPER_WINDUP}
	var line := "%s AT %d%%" % [cargo_word(kind), percent] if kind >= 0 else "EMPTY BEAM"
	var life := CAUGHT_TIME
	if run.times_caught <= 1:
		# The first catch of a night is the lesson: it says why.
		line = "HE SAW THE BEAM" if who == &"farmer" else "SHE SAW THE BEAM"
		life = LESSON_TIME
	_popup(STAMP_AT, "CAUGHT – " + line, Style.DANGER, life, &"stamp")
	_trauma = 0.8
	_sfx(&"slipper")


## A newcomer who keeps holding after a catch does not know the beam needs a
## new press: say so once the tumble is over, and again while they hold on.
## blocked: the booth holds the beam off until a press that started the
## night (or closed the menu) is let go.
func _ask_to_let_go(blocked := false) -> void:
	if not (blocked or run.beam.waits_for_release()) or run.stun_left > 0.0:
		_let_go_at = -INF
		return
	if _time - _let_go_at >= LET_GO_EVERY:
		_let_go_at = _time
		_popup_over_saucer("LET GO")


## Somebody who taps gets nothing (a calf needs over a second of beam) and
## nothing else says so. A hold cut short by a catch or let go for a lit window
## is no tap.
func _watch_taps() -> void:
	if not hints:
		return
	if run.beam.on:
		if _beam_since < 0.0:
			_beam_since = _time
			_hold_paid = false
		return
	if _beam_since < 0.0:
		return
	var short := _time - _beam_since <= TAP_MAX and not _hold_paid
	_beam_since = -1.0
	if not short:
		_taps = 0 # they know how to hold, whatever ended it
		return
	if run.stun_left > 0.0 or run.window_lit():
		return
	_taps += 1
	if _taps >= TAPS:
		_taps = 0
		_popup_over_saucer("PRESS ONCE" if toggle_hold else "HOLD")


## A word for the player's hand: it stays over the saucer as it flies.
func _popup_over_saucer(text: String) -> void:
	# Above the dome: it keeps clear of it wherever the saucer flies.
	_popup(run.ufo_pos + Vector2(0, -18), text, Style.LAMP)
	_popups[-1]["over"] = (_popups[-1]["pos"] as Vector2) - run.ufo_pos


## Those words go where the saucer goes. At the edge of the field a word cannot
## follow all the way: it changes sides before the saucer slides under it.
func _carry_words() -> void:
	for p in _popups:
		if not p.has("over"):
			continue
		var over: Vector2 = p["over"]
		if _over_saucer(over, p):
			var beside := _word_width(p["text"]) / 2.0 + saucer_box(Vector2.ZERO).size.x / 2.0 + WORD_GAP
			for spot: Vector2 in [Vector2(-over.x, over.y), Vector2(beside, over.y), Vector2(-beside, over.y)]:
				if not _over_saucer(spot, p):
					over = spot
					break
			p["over"] = over
		p["pos"] = run.ufo_pos + over


## True if a word this far from the saucer would lie over it at any moment.
func _over_saucer(over: Vector2, p: Dictionary) -> bool:
	for k: float in [0.0, 0.5, 1.0]:
		if word_box(run.ufo_pos + over, p["text"], float(p["life"]) * k).intersects(saucer_box(run.ufo_pos)):
			return true
	return false


## "×2" stands by this window: a cow is on its way up while it warns, and
## would score double.
func offers_double(w: Watcher) -> bool:
	return w.warns() and run.double_time() and run.liftables.any(func(item: Liftable) -> bool: return item.held and item.is_cow())


## The window's light falls on a saucer whose beam is still on: the warning,
## where the player's eyes are.
func lamp_on_saucer() -> bool:
	return run.beam.on and run.window_lit()


## The soft rings of that light, widest first; none while there is no light.
func saucer_rings() -> Array[float]:
	var out: Array[float] = []
	if lamp_on_saucer():
		for i in 3:
			out.append(LAMP_RADIUS - 3.0 * i)
	return out


## The clear edge of that light, a closed line in the lamp's colour: the soft
## rings alone are faint over clouds and the moon. No points while there is no
## light. It stands still and does not blink.
func saucer_rim() -> PackedVector2Array:
	var out := PackedVector2Array()
	if not lamp_on_saucer():
		return out
	for i in 48:
		var a := TAU * i / 48.0
		out.append(run.ufo_pos + Vector2(cos(a), sin(a) * LAMP_SQUASH) * LAMP_RADIUS)
	out.append(out[0])
	return out


## "Hm." when a look ends without a catch; the lamp click and the shutters.
func _watch_windows() -> void:
	for w: Watcher in [run.farmer, run.grandma]:
		var before: int = _was.get(w.who, S.SLEEP)
		if before != w.state:
			_state_at[w.who] = _time
		if before == S.LOOK and w.state == S.SLEEP:
			# The tail points into the lit window the voice comes from.
			var at := _window_rect(w).get_center() + Vector2(2, -3)
			_popup(at, "Hm.", Style.INK, POPUP_TIME, &"bubble")
			# Grandma's "Hm." is the same murmur, higher.
			_sfx(&"hm", 1.0 if w.who == &"farmer" else 1.35)
			# He shuts the shutters on the way back to bed.
			_shut[w.who] = true
			_shutter_at[w.who] = _time
			_sfx(&"shutters")
		elif before != S.LAMP and w.state == S.LAMP:
			_sfx(&"lamp")
		elif before != S.SHADOW and w.state == S.SHADOW:
			# ...and throws them open to look out.
			if _shut.get(w.who, false):
				_shut[w.who] = false
				_shutter_at[w.who] = _time
			_sfx(&"shutters")
		_was[w.who] = w.state


## kind: &"word" floats up with an outline, &"bubble" is a speech bubble
## (WOOF, "Hm."), &"stamp" is the CAUGHT stamp.
func _popup(at: Vector2, text: String, color: Color, life := POPUP_TIME, kind := &"word") -> void:
	if kind == &"word":
		at = _free_spot(at, text, life)
	_popups.append({"pos": at, "text": text, "color": color, "age": 0.0, "life": life, "kind": kind})


## Where a new floating word goes so that it covers no word already there, nor
## the saucer, a window's "!" or the catch stamp: the spot asked for, else the
## nearest clear one beside it, else a line or more up or down. (Two cows under
## a lit window in one hold put five words in one place.)
func _free_spot(at: Vector2, text: String, life: float) -> Vector2:
	for step in _steps_aside():
		if _word_fits(at + step, text, life):
			return at + step
	return at


static var _aside: Array[Vector2] = []


## Every step aside a word may take, the nearest first. Sideways before up or
## down: a unit down the screen costs as much as four to the side.
static func _steps_aside() -> Array[Vector2]:
	if _aside.is_empty():
		var found: Array = []
		for dy: float in WORD_LINES:
			for i in range(-WORD_SIDE_STEPS, WORD_SIDE_STEPS + 1):
				found.append([absf(i) * WORD_SIDE + absf(dy) * 4.0, found.size(), Vector2(i * WORD_SIDE, dy)])
		found.sort() # by cost, then in the order they were listed
		for f: Array in found:
			_aside.append(f[2])
	return _aside


## Where a window's "!" stands.
static func bang_box(window: Rect2) -> Rect2:
	return Rect2(window.get_center().x - 3.0, window.position.y - 14.0, 6.0, 12.0)


## The saucer with its dome and pilot, whichever face it wears.
static func saucer_box(at: Vector2) -> Rect2:
	return Rect2(at.x - 18.0, at.y - 15.5, 36.0, 30.5)


## True if a word born at `at` would ever lie over something that must be seen.
func _word_covers(at: Vector2, text: String, life: float) -> bool:
	var keep: Array[Rect2] = [bang_box(WINDOW), bang_box(ATTIC)]
	if run != null:
		keep.append(saucer_box(run.ufo_pos))
	for p in _popups:
		if p["kind"] == &"stamp":
			keep.append(ScreenKit.stamp_box(p["text"], p["pos"]))
	for k: float in [0.0, 0.5, 1.0]:
		var box := word_box(at, text, life * k)
		if keep.any(func(r: Rect2) -> bool: return box.intersects(r)):
			return true
	return false


## True if a word born at `at` covers nothing to be seen and keeps WORD_GAP
## away from every live word for as long as both float.
func _word_fits(at: Vector2, text: String, life: float) -> bool:
	if _word_covers(at, text, life):
		return false
	for p in _popups:
		if p["kind"] != &"word":
			continue
		var both: float = minf(float(p["life"]) - float(p["age"]), life)
		for k: float in [0.0, 0.5, 1.0]:
			var mine := word_box(at, text, both * k).grow(WORD_GAP)
			if mine.intersects(word_box(p["pos"], p["text"], float(p["age"]) + both * k)):
				return false
	return true


## The look of the first pop-up showing `text`, or "" if none.
func popup_kind(text: String) -> String:
	for p in _popups:
		if p["text"] == text:
			return String(p["kind"])
	return ""


func _sfx(name: StringName, pitch := 1.0) -> void:
	if sound != null:
		sound.play(name, pitch)


## The hum climbs as whatever is in the beam rises, up to a fifth at the top.
func _hum_pitch() -> float:
	var top := 0.0
	if run != null:
		for item in run.liftables:
			if item.held:
				top = maxf(top, item.progress)
	return 1.0 + 0.5 * top


func _exit_tree() -> void:
	if sound != null:
		sound.hum(false)


func _window_rect(w: Watcher) -> Rect2:
	return WINDOW if w.who == &"farmer" else ATTIC


# --- drawing ------------------------------------------------------------------

## Draws the visible part of a sprite with its bottom centre at `at`.
## `flip` mirrors it; `turn` rotates it around that point.
## `stretch` scales it around its middle.
func _sprite(key: String, at: Vector2, texel: float, flip := false, turn := 0.0, tint := Color.WHITE, frame := 0, stretch := Vector2.ONE) -> void:
	var used: Rect2i = _used[key]
	used.position.x += frame * (_tex[key] as Texture2D).get_height()
	var size := Vector2(used.size)
	var half_h := size.y * texel / 2.0
	at.y += half_h * (stretch.y - 1.0)
	draw_set_transform(at, turn, Vector2(texel * stretch.x * (-1.0 if flip else 1.0), texel * stretch.y))
	draw_texture_rect_region(_tex[key], Rect2(Vector2(-size.x / 2.0, -size.y), size), Rect2(used), tint)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if _tex.has("bg"):
		draw_rect(Rect2(-8, -8, 336, 196), Style.SKY)
		draw_texture(_tex["bg"], Vector2.ZERO)
	else:
		draw_rect(Rect2(-8, 0, 336, 188), Style.SKY)
		draw_rect(Rect2(-8, 100, 336, 50), Style.SKY_LOW)
		for star in _stars:
			draw_rect(Rect2(star, Vector2.ONE * 0.5), Style.STAR)
	for i in 4:
		draw_circle(MOON_POS, 9.0 + 4.0 - i, Color(Style.MOON, 0.06 * (i + 1)))
	draw_circle(MOON_POS, 9.0, Style.MOON)
	draw_circle(MOON_POS + Vector2(-3, -2), 1.6, Style.MOON.darkened(0.08))
	draw_circle(MOON_POS + Vector2(3, 3), 1.1, Style.MOON.darkened(0.08))
	if run == null:
		return
	var ground := run.tuning.ground_y
	if not _tex.has("bg"):
		draw_rect(Rect2(-8, ground, 336, 40), Style.GROUND)
		draw_line(Vector2(-8, ground), Vector2(328, ground), Style.GROUND_EDGE, 1.0)
	_draw_house()
	_draw_washing_line()
	_draw_kennel()
	if run.beam.on:
		_draw_beam()
	# Junk at the back, animals in front, whatever is rising on top.
	var order := run.liftables.duplicate()
	order.sort_custom(func(p: Liftable, q: Liftable) -> bool: return _depth(p) < _depth(q))
	for item in order:
		_draw_item(item)
	_draw_times_two()
	_draw_ufo()
	_draw_slipper()
	for p in _popups:
		match p["kind"]:
			&"bubble":
				_draw_bubble(p)
			&"stamp":
				_draw_stamp(p)
			_:
				_draw_word(p)


## A word that pops in and floats up, outlined so it reads over sky or beam.
func _draw_word(p: Dictionary) -> void:
	var k: float = Juice.pop(p["age"] / 0.25)
	var at := _word_at(p)
	var size := Style.DISPLAY_SIZE if k > 0.5 else Style.SIZE_SMALL
	_outlined(Style.DISPLAY, at + Vector2(-80, 0), p["text"], 160, size, p["color"])


## Where a floating word's baseline is centred now: on screen and below the
## top strip.
func _word_at(p: Dictionary) -> Vector2:
	return word_spot(p["pos"], p["text"], p["age"])


## The same for a word born at `pos`, `age` seconds on: it floats up WORD_RISE
## a second, kept on the screen and below the top strip.
static func word_spot(pos: Vector2, text: String, age: float) -> Vector2:
	var at := (pos + Vector2(0, -WORD_RISE * age)).round()
	var half := _word_width(text) / 2.0
	at.x = clampf(at.x, half + 2.0, 318.0 - half)
	at.y = maxf(at.y, 24.0)
	return at


## The box that word takes on the field.
static func word_box(pos: Vector2, text: String, age: float) -> Rect2:
	var w := _word_width(text)
	return Rect2(word_spot(pos, text, age) - Vector2(w / 2.0, Style.DISPLAY_SIZE - 2.0), Vector2(w, Style.DISPLAY_SIZE))


static var _widths := {}


static func _word_width(text: String) -> float:
	if not _widths.has(text):
		_widths[text] = Style.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_SIZE).x
	return _widths[text]


## Every pop-up on screen with the box it takes on the field, for checks from
## outside (--qa): {text, kind, x, y, w, h}.
func qa_popups() -> Array:
	var out := []
	for p in _popups:
		var box: Rect2
		match p["kind"]:
			&"bubble":
				box = bubble_box(p["pos"], Style.BODY.get_string_size(p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x)
			&"stamp":
				box = ScreenKit.stamp_box(p["text"], p["pos"])
			_:
				box = word_box(p["pos"], p["text"], p["age"])
		out.append({text = p["text"], kind = String(p["kind"]), x = box.position.x, y = box.position.y, w = box.size.x, h = box.size.y})
	return out


func _outlined(font: Font, at: Vector2, text: String, width: float, size: int, color: Color) -> void:
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, at + d, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, Style.INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


## A speech bubble on the art's texel grid: TEXT paper, a one-texel INK line
## and cut corners, its tail running down to the speaker at p["pos"], the
## words centred. It rises one texel into place and fades over its last 0.2 s.
func _draw_bubble(p: Dictionary) -> void:
	var text: String = p["text"]
	var tip: Vector2 = p["pos"]
	var box := bubble_box(tip, Style.BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.SIZE).x)
	if p["age"] < 0.08:
		box.position.y += TEXEL
	var a := clampf((p["life"] - p["age"]) / BUBBLE_OUT, 0.0, 1.0)
	var paper := Color(Style.TEXT, a)
	var ink := Color(Style.INK, a)
	var t := TEXEL
	var bx := clampf(_snap(tip.x - 2.5), box.position.x + 2.0, box.end.x - 7.0)
	var bottom := box.end.y
	_cut_rect(box, ink)
	draw_colored_polygon(PackedVector2Array([Vector2(bx - t, bottom - t), Vector2(bx + 5.0 + t, bottom - t), tip + Vector2(0, t)]), ink)
	_cut_rect(box.grow(-t), paper)
	draw_colored_polygon(PackedVector2Array([Vector2(bx, bottom - 2.0 * t), Vector2(bx + 5.0, bottom - 2.0 * t), tip + Vector2(0, -t)]), paper)
	draw_string(Style.BODY, Vector2(box.position.x, box.position.y + 9.5), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, Style.SIZE, Color(p["color"], a))


## Where a bubble's box goes: above its tip, centred on it, inside the screen.
static func bubble_box(tip: Vector2, text_w: float) -> Rect2:
	var w := maxf(_snap(text_w) + BUBBLE_PAD * 2.0, 16.0)
	var x := clampf(_snap(tip.x - w / 2.0), 2.0, 318.0 - w)
	var y := maxf(_snap(tip.y - BUBBLE_TAIL - BUBBLE_H), 14.0)
	return Rect2(x, y, w, BUBBLE_H)


static func _snap(v: float) -> float:
	return roundf(v / TEXEL) * TEXEL


## A rectangle with its corner texels cut, for a softer pixel-art box.
func _cut_rect(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x + TEXEL, r.position.y, r.size.x - 2.0 * TEXEL, r.size.y), c)
	draw_rect(Rect2(r.position.x, r.position.y + TEXEL, r.size.x, r.size.y - 2.0 * TEXEL), c)


## CAUGHT lands like a rubber stamp: big, thumping down to size, with
## what was in the beam underneath.
func _draw_stamp(p: Dictionary) -> void:
	var parts: PackedStringArray = (p["text"] as String).split(" – ")
	ScreenKit.stamp(self, parts[0], parts[1] if parts.size() > 1 else "", p["pos"], p["color"], p["age"])


func _draw_house() -> void:
	if _tex.has("house"):
		draw_set_transform(HOUSE_AT, 0.0, Vector2.ONE * HOUSE_TEXEL)
		draw_texture(_tex["house"], Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(HOUSE, Style.HOUSE)
		draw_colored_polygon(PackedVector2Array([Vector2(2, HOUSE.position.y), Vector2(28, 84), Vector2(54, HOUSE.position.y)]), Style.ROOF)
	_draw_window(run.farmer, WINDOW)
	_draw_window(run.grandma, ATTIC)
	for w: Watcher in [run.farmer, run.grandma]:
		var rect := _window_rect(w)
		_draw_shutters(w, rect)
		if w.state == S.SHADOW:
			# Three blinks a second at most; it is also a shape, not only a colour.
			var blink := int(_time * 6.0) % 2 == 0
			# Red on the dark house vanishes for red-green colour-blind players, so the
			# red "!" gets a light rim and the yellow one a dark rim: always a clear shape.
			var bang_at := Vector2(rect.get_center().x - 3.0, rect.position.y - 2.0)
			draw_string_outline(Style.DISPLAY, bang_at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_BIG, 2, Style.INK if blink else Style.TEXT)
			draw_string(Style.DISPLAY, bang_at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_BIG, Style.LAMP if blink else Style.DANGER)


func _draw_window(w: Watcher, rect: Rect2) -> void:
	if _tex.has("house"):
		_draw_window_lit(w, rect)
		return
	match w.state:
		S.SLEEP:
			draw_rect(rect, Style.WINDOW_DARK)
		S.LAMP:
			draw_rect(rect, Style.LAMP)
		S.SHADOW:
			draw_rect(rect, Style.LAMP)
			_draw_silhouette(w, rect)
		S.LOOK, S.ANGRY:
			draw_rect(rect, Style.LAMP)
			var head := rect.position + Vector2(rect.size.x + 2, rect.size.y * 0.45)
			var r := rect.size.y * 0.32
			draw_circle(head, r, Style.FARMER if w.state == S.LOOK else Style.DANGER)
			draw_colored_polygon(PackedVector2Array([head + Vector2(-r, -r * 0.6), head + Vector2(r * 1.8, -r * 2.2), head + Vector2(r, -r * 0.6)]), Style.NIGHTCAP)
			var eye := signf(run.ufo_pos.x - head.x) * r * 0.35
			draw_circle(head + Vector2(eye, -r * 0.1), r * 0.18, Style.INK)
	draw_rect(rect, Style.ROOF, false, 0.5)


func _draw_window_lit(w: Watcher, rect: Rect2) -> void:
	if w.state == S.SLEEP:
		return
	for i in 3:
		draw_rect(rect.grow(3.0 - i), Color(Style.LAMP, 0.12))
	draw_rect(rect, Style.LAMP)
	if w.state == S.SHADOW:
		_draw_silhouette(w, rect)
	elif (w.state == S.LOOK or w.state == S.ANGRY) and w.who == &"farmer" and _tex.has("farmer"):
		var key := "farmer"
		if w.state == S.ANGRY:
			# Slipper raised until it flies, then an empty fist.
			key = "farmer_angry" if slipper_in_hand() or not _tex.has("farmer_fist") else "farmer_fist"
			if not _tex.has(key):
				key = "farmer"
		var tint := Color.WHITE if w.state == S.LOOK or key != "farmer" else Color(1.0, 0.6, 0.6)
		_sprite(key, Vector2(rect.get_center().x, rect.end.y + 2.0), 0.5, run.ufo_pos.x < rect.get_center().x, 0.0, tint)
	elif (w.state == S.LOOK or w.state == S.ANGRY) and _tex.has("grandma"):
		var tint := Color.WHITE if w.state == S.LOOK else Color(1.0, 0.75, 0.75)
		_sprite("grandma", Vector2(rect.get_center().x, rect.end.y + 1.0), GRANDMA_TEXEL, run.ufo_pos.x < rect.get_center().x, 0.0, tint)
	elif w.state == S.LOOK or w.state == S.ANGRY:
		var r := rect.size.y * 0.32
		draw_circle(rect.get_center(), r, Style.FARMER if w.state == S.LOOK else Style.DANGER)


## The watcher's shadow behind the glass: head, nightcap and shoulders, growing
## as they come up to the window, with a slight sway.
func _draw_silhouette(w: Watcher, rect: Rect2) -> void:
	var near := Juice.ease_out((_time - float(_state_at.get(w.who, _time))) / 0.6)
	var k := lerpf(0.7, 1.0, near)
	var sway := sin(_time * 7.0) * 0.4
	var h := rect.size.y * k
	var base := Vector2(rect.get_center().x + sway, rect.end.y)
	var r := h * 0.24
	var head := base + Vector2(0.0, -h * 0.58)
	# Shoulders: a rounded hump cut off by the sill.
	var hump := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		hump.append(base + Vector2(cos(a) * h * 0.4, sin(a) * h * 0.4))
	draw_colored_polygon(hump, Style.SILHOUETTE)
	draw_circle(head, r, Style.SILHOUETTE)
	# A nightcap that flops over to one side, with a pompom.
	var tip := head + Vector2(r * 2.2, r * 0.2)
	draw_colored_polygon(PackedVector2Array([head + Vector2(-r * 1.1, -r * 0.2), head + Vector2(r * 0.4, -r * 1.7), tip]), Style.SILHOUETTE)
	draw_circle(tip, r * 0.45, Style.SILHOUETTE)


## Two wooden shutters, shut since the last "Hm." until the next look. Light
## from a lamp shows through the slats.
func _draw_shutters(w: Watcher, rect: Rect2) -> void:
	var shut: bool = _shut.get(w.who, false)
	var moved := clampf((_time - float(_shutter_at.get(w.who, -10.0))) / SHUTTER_TIME, 0.0, 1.0)
	var close := moved if shut else 1.0 - moved
	if close <= 0.0:
		return
	var half := rect.size.x / 2.0 * close
	var lit := w.is_lit()
	for side in [rect.position.x, rect.end.x - half]:
		var panel := Rect2(side, rect.position.y, half, rect.size.y)
		draw_rect(panel, Style.SHUTTER)
		# Slats: a lit lamp shines through every gap.
		var y := rect.position.y + 1.0
		while y < rect.end.y - 0.5:
			draw_rect(Rect2(panel.position.x, y, panel.size.x, 1.0), Style.LAMP if lit else Style.ROOF)
			y += 2.0
		draw_rect(panel, Style.ROOF, false, 0.5)


## The slipper thrown at a catch: an arc to the saucer, a bounce and a fall.
## The farmer still holds the slipper: it has not been thrown yet.
func slipper_in_hand() -> bool:
	return not _slipper.is_empty() and _time < float(_slipper["at"])


func _draw_slipper() -> void:
	if _slipper.is_empty() or slipper_in_hand():
		return
	var t := _time - float(_slipper["at"])
	var at: Vector2
	if t < SLIPPER_FLY:
		at = Juice.arc(_slipper["from"], _slipper["to"], t / SLIPPER_FLY, 24.0)
	elif t < SLIPPER_FLY + SLIPPER_FALL:
		var f := (t - SLIPPER_FLY) / SLIPPER_FALL
		at = (_slipper["to"] as Vector2) + Vector2(8.0 * f, 70.0 * f * f - 10.0 * f)
	else:
		_slipper = {}
		return
	draw_set_transform(at, t * 18.0, Vector2.ONE)
	# A pink slipper: dark sole, a fluffy top over the toes.
	draw_rect(Rect2(-5, 0, 10, 2), Style.ROOF)
	draw_rect(Rect2(-5, -2, 10, 2), Style.LIGHTS)
	draw_rect(Rect2(-5, -4, 5, 2), Style.LIGHTS.lightened(0.3))
	draw_set_transform(Vector2.ZERO)


func _draw_kennel() -> void:
	var x := run.tuning.dog_x + 12.0
	var g := run.tuning.ground_y
	if _tex.has("kennel"):
		_sprite("kennel", Vector2(x, g + 1.0), 0.5)
	else:
		draw_rect(Rect2(x - 6, g - 9, 12, 9), Style.KENNEL)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, g - 9), Vector2(x, g - 15), Vector2(x + 8, g - 9)]), Style.ROOF)
		draw_rect(Rect2(x - 2.5, g - 6, 5, 6), Style.INK)
	_draw_bark_meter(x, g - 20.0)


## How close the dog is to waking: three pips over the kennel that fill up
## (a count, so it does not rely on colour).
func _draw_bark_meter(x: float, y: float) -> void:
	if run.bark_fill <= 0.0:
		return
	var k := run.bark_fill / run.tuning.bark_time
	for i in 3:
		var pip := Rect2(roundf(x - 6.0 + i * 4.5), y, 3.0, 3.0)
		if k > i / 3.0:
			draw_rect(pip, Style.DANGER)
		else:
			draw_rect(pip, Style.MUTED, false, 0.5)


## Two posts and the line the laundry hangs from (its sprite has the pegs).
func _draw_washing_line() -> void:
	var g := run.tuning.ground_y
	for px in [64.0, 96.0]:
		draw_rect(Rect2(px - 0.5, WASHING_LINE_Y - 1.0, 1.0, g - WASHING_LINE_Y + 1.0), Style.KENNEL)
	draw_line(Vector2(64, WASHING_LINE_Y), Vector2(96, WASHING_LINE_Y), Style.MUTED, 0.5)


## Little pixel "z"s drifting up from a sleeping dog.
func _draw_zs(at: Vector2) -> void:
	for i in 2:
		var t := fmod(_time * 0.5 + i * 0.5, 1.0)
		var p := (at + Vector2(-4.0 + t * 3.0, -20.0 - t * 8.0)).round()
		var c := Color(Style.TEXT, 0.9 * sin(t * PI))
		draw_rect(Rect2(p, Vector2(3, 1)), c)
		draw_rect(Rect2(p + Vector2(1, 1), Vector2(1, 1)), c)
		draw_rect(Rect2(p + Vector2(0, 2), Vector2(3, 1)), c)


func _draw_beam() -> void:
	BeamLook.draw(self, beam_look, run.ufo_pos.x, run.ufo_pos.y + 4.0, run.tuning.ground_y, run.tuning.beam_half_width, _time)


func _depth(item: Liftable) -> float:
	var base := 0.0 if item.kind in [K.SCARECROW, K.LAUNDRY] else 1.0
	return base + item.progress * 10.0


func _item_y(item: Liftable) -> float:
	var g := run.tuning.ground_y
	if item.kind == K.LAUNDRY:
		g = WASHING_LINE_Y + 8.0
	return lerpf(g, run.tuning.ufo_y + 6.0, item.progress)


func _draw_item(item: Liftable) -> void:
	var at := Vector2(item.x, _item_y(item))
	var kick := sin(_time * 18.0) * 1.0 if item.progress > 0.0 else 0.0
	match item.kind:
		K.CALF, K.COW, K.PRIZE when _tex.has("cow"):
			var t := {K.CALF: 0.5, K.COW: 0.7, K.PRIZE: 0.8}[item.kind] as float
			var right := item.vel_x > 0.0
			if item.progress > 0.0 and _tex.has("cow_float_strip"):
				_sprite("cow_float_strip", at, t, right, sin(_time * 6.0) * 0.05, Color.WHITE, int(_time * 10.0) % 8)
			elif item.progress > 0.0:
				_sprite("cow_float", at, t, right, sin(_time * 14.0) * 0.08)
			elif item.kind != K.COW and _tex.has("calf" if item.kind == K.CALF else "prize"):
				var key := "calf" if item.kind == K.CALF else "prize"
				var hop := absf(sin(_time * 9.0 + item.x)) * -1.0 if item.vel_x != 0.0 else 0.0
				_sprite(key, at + Vector2(0, hop), t * (1.4 if item.kind == K.CALF else 1.0), right)
			elif item.vel_x != 0.0 and _tex.has("cow_walk_strip"):
				_sprite("cow_walk_strip", at, t, right, 0.0, Color.WHITE, int(_time * 8.0 + item.x) % 8)
			else:
				_sprite("cow", at, t, right)
			if item.kind == K.PRIZE and not _tex.has("prize"):
				draw_circle(at + Vector2(0, -8), 2.2, Style.RIBBON)
				draw_circle(at + Vector2(0, -8), 1.0, Style.GOLD)
		K.CALF, K.COW, K.PRIZE:
			var s := {K.CALF: 0.65, K.COW: 1.0, K.PRIZE: 1.1}[item.kind] as float
			var body := Rect2(at + Vector2(-8, -9) * s, Vector2(16, 6) * s)
			draw_rect(body, Style.COW)
			draw_circle(body.position + body.size * Vector2(0.35, 0.5), 1.6 * s, Style.SPOT)
			var face := -1.0 if item.vel_x < 0.0 else 1.0
			draw_rect(Rect2(at + Vector2(face * 8 - 2.5, -11) * s, Vector2(5, 5) * s), Style.COW)
			for leg in [-6.0, -3.0, 3.0, 6.0]:
				draw_line(at + Vector2(leg * s, -3 * s), at + Vector2(leg * s + kick, 0), Style.COW, 1.0)
			if item.progress > 0.0:
				var chew := int(_time * 5.0) % 2
				draw_rect(Rect2(at + Vector2(face * 9.5 - 1, -7.5 + chew) * s, Vector2(2, 1)), Style.SPOT)
			if item.kind == K.PRIZE:
				draw_circle(body.position + Vector2(body.size.x * 0.7, 0), 2.2, Style.RIBBON)
		K.CHICKEN when _tex.has("chicken"):
			var hop := absf(sin(_time * 12.0 + item.x)) * -1.0 if item.vel_x != 0.0 and item.progress == 0.0 else 0.0
			var turn := sin(_time * 16.0) * 0.15 if item.progress > 0.0 else 0.0
			if item.vel_x != 0.0 and item.progress == 0.0 and _tex.has("chicken_walk_strip"):
				_sprite("chicken_walk_strip", at, 0.4, item.vel_x < 0.0, 0.0, Color.WHITE, int(_time * 10.0 + item.x) % 8)
			else:
				_sprite("chicken", at + Vector2(0, hop), 0.4, item.vel_x < 0.0, turn)
		K.SCARECROW when _tex.has("scarecrow"):
			_sprite("scarecrow", at, 0.55, false, sin(_time * 10.0) * 0.1 if item.progress > 0.0 else 0.0)
		K.LAUNDRY when _tex.has("laundry"):
			var h := float((_used["laundry"] as Rect2i).size.y) * 0.5
			_sprite("laundry", at + Vector2(0, h - 8.0), 0.5, false, sin(_time * 2.0 + item.x) * 0.05)
		K.DOG when _tex.has("dog"):
			_draw_dog(item, at)
		K.CHICKEN:
			draw_circle(at + Vector2(0, -3), 3.0, Style.CHICKEN)
			draw_rect(Rect2(at + Vector2(-1, -7.5), Vector2(2, 1.5)), Style.COMB)
		K.SCARECROW:
			draw_line(at + Vector2(0, 0), at + Vector2(0, -16), Style.STRAW, 1.5)
			draw_line(at + Vector2(-6, -11), at + Vector2(6, -11), Style.STRAW, 1.5)
			draw_circle(at + Vector2(0, -17), 2.5, Style.STRAW)
		K.LAUNDRY:
			draw_rect(Rect2(at + Vector2(-3, -8), Vector2(6, 8)), Style.CLOTH)
			draw_line(at + Vector2(0, -4), at + Vector2(0, 0), Style.SKY_LOW, 0.5)
		K.DOG:
			draw_rect(Rect2(at + Vector2(-5, -4), Vector2(10, 4)), Style.DOG)
			draw_circle(at + Vector2(5, -4), 2.2, Style.DOG)


## The dog: kicking in the beam, trotting to its kennel, barking for a moment
## after a bark, otherwise asleep (breathing, "z"s) and trembling as it wakes.
func _draw_dog(item: Liftable, at: Vector2) -> void:
	var right := item.vel_x > 0.0
	if item.progress > 0.0:
		_sprite("dog", at, 0.45, right, sin(_time * 16.0) * 0.15)
	elif item.vel_x != 0.0:
		_sprite("dog", at + Vector2(0, -absf(sin(_time * 12.0)) * 1.5), 0.45, right)
	elif _time - _bark_at < BARK_SHOW and _tex.has("dog_bark_strip"):
		_sprite("dog_bark_strip", at, 0.45, right, 0.0, Color.WHITE, int(_time * 10.0) % 8)
	else:
		var waking := run.bark_fill / run.tuning.bark_time
		if waking > 0.0 or not _tex.has("dog_sleep"):
			# Woken up: sits up and trembles harder as the bark comes.
			_sprite("dog", at + Vector2(sin(_time * 60.0) * waking, 0.0), 0.45, right)
		else:
			var breath := Vector2(1.0, 0.96 + 0.04 * sin(_time * 2.5))
			_sprite("dog_sleep", at, 0.45, right, 0.0, Color.WHITE, 0, breath)
			_draw_zs(at)


func _moon_face() -> bool:
	return not run.beam.on and run.window_lit() and run.stun_left <= 0.0


## Where "×2" is drawn now: beside each window that offers it.
func times_two_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for w: Watcher in [run.farmer, run.grandma]:
		if offers_double(w):
			var rect := _window_rect(w)
			out.append(Vector2(rect.end.x - 2.0, rect.position.y - 2.0))
	return out


func _draw_times_two() -> void:
	for at in times_two_spots():
		_outlined(Style.DISPLAY, at, "×2", 20, Style.DISPLAY_SIZE, Style.GOLD)


## Soft rings of lamp light around the saucer, as around the window.
func _draw_lamp_on_saucer(at: Vector2) -> void:
	var rings := saucer_rings()
	if rings.is_empty():
		return
	draw_set_transform(at, 0.0, Vector2(1.0, LAMP_SQUASH))
	for radius in rings:
		draw_circle(Vector2.ZERO, radius, Color(Style.LAMP, 0.2))
	# The rim is placed from the saucer's own point, as the light is.
	draw_set_transform(at - run.ufo_pos)
	draw_polyline(saucer_rim(), Style.LAMP, RIM_WIDTH)
	draw_set_transform(Vector2.ZERO)


func _draw_ufo() -> void:
	var pose := UfoMotion.tumble(tumble_look, run.stun_left, run.tuning.stun_time)
	var at: Vector2 = run.ufo_pos + pose["offset"]
	var tumble: float = pose["angle"]
	var moon_face := _moon_face()
	_draw_lamp_on_saucer(at)
	var swap := UfoMotion.swap(swap_look, _time - _swap_at)
	var stretch: Vector2 = swap["scale"]
	var still := String(Pilots.key(&"ufo", pilot))
	var strip := String(Pilots.key(&"ufo_idle_strip", pilot))
	if not _tex.has(still):
		still = "ufo"
		strip = "ufo_idle_strip"
	if _tex.has(still):
		var bob := sin(_time * 3.0) * 1.0
		if moon_face:
			_sprite("ufo_moon", at + Vector2(0, 12), 0.38, false, tumble, Color.WHITE, 0, stretch)
		else:
			if _tex.has(strip):
				_sprite(strip, at + Vector2(0, 14 + bob), 0.5, false, tumble, Color.WHITE, int(_time * 8.0) % 8, stretch)
			else:
				_sprite(still, at + Vector2(0, 14 + bob), 0.5, false, tumble, Color.WHITE, 0, stretch)
	else:
		_draw_ufo_shapes(at, tumble, moon_face, stretch)
	if pose["stars"]:
		_draw_dizzy_stars(at)
	if swap["puff"] >= 0.0:
		_draw_puff(at, swap["puff"])


func _draw_ufo_shapes(at: Vector2, tumble: float, moon_face: bool, stretch: Vector2) -> void:
	draw_set_transform(at, tumble, stretch)
	if moon_face:
		# "I am the moon."
		draw_circle(Vector2.ZERO, 9.0, Style.MOON)
		draw_circle(Vector2(-3, -1.5), 0.9, Style.INK)
		draw_circle(Vector2(3, -1.5), 0.9, Style.INK)
		draw_line(Vector2(-2, 3), Vector2(2, 3), Style.INK, 0.6)
	else:
		draw_circle(Vector2(0, -3), 4.5, Style.DOME)
		draw_set_transform(at, tumble, stretch * Vector2(1.0, 0.38))
		draw_circle(Vector2.ZERO, 13.0, Style.HULL)
		draw_set_transform(at, tumble, stretch)
		for i in 5:
			var lit := (i + int(_time * 6.0)) % 5 == 0
			draw_circle(Vector2(-9 + i * 4.5, 1), 0.9, Style.LIGHTS if lit else Style.HULL.darkened(0.3))
	draw_set_transform(Vector2.ZERO)


## Three little stars circling over the dome while the saucer is dazed.
func _draw_dizzy_stars(at: Vector2) -> void:
	for i in 3:
		var a := _time * 6.0 + i * TAU / 3.0
		var p := (at + Vector2(cos(a) * 9.0, -12.0 + sin(a) * 2.5)).round()
		draw_rect(Rect2(p, Vector2.ONE), Style.GOLD)
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(Style.GOLD, 0.6))
		draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color(Style.GOLD, 0.6))


## A puff of cloud that hides the swap: pale blobs that swell and fade.
func _draw_puff(at: Vector2, k: float) -> void:
	var a := 0.9 * (1.0 - k)
	for i in 6:
		var d := Vector2(cos(i * TAU / 6.0) * 9.0, sin(i * TAU / 6.0) * 4.0) * (0.6 + 0.6 * k)
		draw_circle(at + Vector2(0, 4) + d, 3.0 + 3.0 * k, Color(Style.MOON, a))
