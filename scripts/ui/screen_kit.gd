class_name ScreenKit
extends Object
## Shared drawing for the booth screens: night panels, pixel text, the
## big-button icon and pixel sprites. Static helpers that draw onto any
## CanvasItem, so each screen stays a short list of what goes where.

const W := 320.0
const H := 180.0
## Baseline of a panel's heading below the panel's top edge.
const HEADING_Y := 18.0

static var _sprites: Dictionary = {}


static func sprites() -> Dictionary:
	if _sprites.is_empty():
		_sprites = Style.load_sprites()
	return _sprites


static func screen_scale(ci: CanvasItem) -> float:
	return maxf(1.0, ci.get_viewport().get_final_transform().get_scale().x)


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Fills the whole screen with the night sky, optionally see-through.
static func backdrop(ci: CanvasItem, alpha := 1.0) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(Style.SKY, alpha))


## A night panel: dark body, a thin edge, and a heading in lamp light.
static func panel(ci: CanvasItem, rect: Rect2, heading := "", alpha := 0.94) -> void:
	ci.draw_rect(rect.grow(1.0), Color(Style.BAR_EDGE, alpha))
	ci.draw_rect(rect, Color(Style.BAR, alpha))
	if heading != "":
		var y := rect.position.y + HEADING_Y
		ci.draw_string_outline(Style.DISPLAY, Vector2(rect.position.x, y), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, Style.DISPLAY_SIZE, 3, Style.INK)
		ci.draw_string(Style.DISPLAY, Vector2(rect.position.x, y), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, Style.DISPLAY_SIZE, Style.LAMP)


## Text. With `width` it is centred in that width starting at `at.x`.
static func text(ci: CanvasItem, s: String, at: Vector2, size: int, color: Color, width := -1.0, font: Font = Style.BODY) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	ci.draw_string(font, at, s, align, width, size, color)


## Like draw_string, but every digit takes the width of the widest one, so a
## ticking clock or a growing score stays put (Nunito has no tabular figures).
static func tabular(ci: CanvasItem, font: Font, at: Vector2, s: String, align: HorizontalAlignment, width: float, size: int, color: Color) -> void:
	var cell := 0.0
	for d in "0123456789":
		cell = maxf(cell, font.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	# Runs of digits and of everything else, each with its width.
	var runs: Array[String] = []
	for ch in s:
		if _digit(ch) or runs.is_empty() or _digit(runs[-1]):
			runs.append(ch)
		else:
			runs[-1] += ch
	var widths: Array[float] = []
	var total := 0.0
	for run in runs:
		var w := cell if _digit(run) else font.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		widths.append(w)
		total += w
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x += (width - total) * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x += width - total
	for i in runs.size():
		if _digit(runs[i]):
			ci.draw_string(font, Vector2(x, at.y), runs[i], HORIZONTAL_ALIGNMENT_CENTER, cell, size, color)
		else:
			ci.draw_string(font, Vector2(x, at.y), runs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		x += widths[i]


static func _digit(s: String) -> bool:
	return s[0] >= "0" and s[0] <= "9"


## Big outlined title in the display face, centred across the screen.
static func title(ci: CanvasItem, s: String, y: float, size: int, color: Color) -> void:
	ci.draw_string_outline(Style.DISPLAY, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, W, size, 3, Style.INK)
	ci.draw_string(Style.DISPLAY, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, W, size, color)


## A rubber stamp: a word in a box, an optional line under it. It thumps
## down over its first STAMP_DROP seconds (age < 0 draws nothing). No tilt:
## a turned pixel font loses its letters (H reads as A).
const STAMP_DROP := 0.12

static func stamp(ci: CanvasItem, word: String, line: String, centre: Vector2, color: Color, age: float, line_size := Style.SIZE_SMALL) -> void:
	if age < 0.0:
		return
	var drop := 1.0 + 0.6 * maxf(0.0, 1.0 - age / STAMP_DROP)
	var w := maxf(Style.DISPLAY.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.DISPLAY_BIG).x, \
		Style.BODY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_size).x) + 12.0
	var h := 19.0 + (float(line_size) + 5.0 if line != "" else 0.0)
	ci.draw_set_transform(centre.round(), 0.0, Vector2.ONE * drop)
	var box := Rect2(-round(w * 0.5), -15, round(w), h)
	ci.draw_rect(box, Color(Style.INK, 0.85))
	ci.draw_rect(box.grow(-1.0), color, false, 1.0)
	ci.draw_string(Style.DISPLAY, Vector2(box.position.x, 0), word, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, Style.DISPLAY_BIG, color)
	if line != "":
		ci.draw_string(Style.BODY, Vector2(box.position.x, line_size + 3), line, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, line_size, Style.TEXT)
	ci.draw_set_transform(Vector2.ZERO)


## The MOO logo: block letters with cow spots, LOGO_CELL px a block.
const LOGO_CELL := 4.0
const LOGO_GLYPHS := {
	"M": ["XX...XX", "XXX.XXX", "XXXXXXX", "XX.X.XX", "XX...XX", "XX...XX", "XX...XX"],
	"O": [".XXXXX.", "XXXXXXX", "XX...XX", "XX...XX", "XX...XX", "XXXXXXX", ".XXXXX."],
}
## Spots per letter of MOO, as [x, y, w, h] px inside the letter. Each keeps
## a pixel of white around it: a spot on the edge reads as a hole in the letter.
const LOGO_SPOTS := [
	[[1, 5, 5, 7], [21, 17, 5, 6], [13, 13, 2, 2]],
	[[9, 1, 9, 5], [21, 13, 5, 7], [2, 21, 4, 3]],
	[[2, 9, 5, 8], [12, 22, 8, 5], [21, 2, 3, 4]],
]

static func logo(ci: CanvasItem, centre: Vector2) -> void:
	var word := "MOO"
	var c := LOGO_CELL
	var letter_w := 7.0 * c
	var gap := c
	var total := word.length() * letter_w + (word.length() - 1) * gap
	var origin := (centre - Vector2(total * 0.5, 3.5 * c)).round()
	for pass_ in 2:
		for i in word.length():
			var rows: Array = LOGO_GLYPHS[word[i]]
			for r in rows.size():
				for col in (rows[r] as String).length():
					if (rows[r] as String)[col] == "X":
						var cell := Rect2(origin + Vector2(i * (letter_w + gap) + col * c, r * c), Vector2(c, c))
						ci.draw_rect(cell.grow(2.0) if pass_ == 0 else cell, Style.INK if pass_ == 0 else Style.COW)
	for i in word.length():
		var at := origin + Vector2(i * (letter_w + gap), 0)
		for spot: Array in LOGO_SPOTS[i]:
			ci.draw_rect(Rect2(at + Vector2(spot[0], spot[1]), Vector2(spot[2], spot[3])), Style.SPOT)


## The big round button, drawn rather than typed so every font shows it.
static func button_icon(ci: CanvasItem, centre: Vector2, r := 3.0) -> void:
	ci.draw_circle(centre, r + 0.75, Style.INK)
	ci.draw_circle(centre, r, Style.LAMP)
	ci.draw_circle(centre - Vector2(r, r) * 0.3, r * 0.35, Color(1, 1, 1, 0.5))


## True while a blinking prompt is lit: 0.85 s on, 0.35 s off.
static func prompt_visible(at := now()) -> bool:
	return fmod(at, 1.2) <= 0.85


## "PRESS (o) TO PLAY", centred, blinking slower than 3 times a second.
static func prompt(ci: CanvasItem, before: String, after: String, y: float, blink := true) -> void:
	if blink and not prompt_visible():
		return
	var font := Style.DISPLAY
	var size := Style.DISPLAY_SIZE
	var w1 := font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var w2 := font.get_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var gap := 12.0
	var x := (W - (w1 + gap + w2)) * 0.5
	ci.draw_string(font, Vector2(x, y), before, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Style.TEXT)
	button_icon(ci, Vector2(x + w1 + gap * 0.5, y - 4.5), 3.5)
	ci.draw_string(font, Vector2(x + w1 + gap, y), after, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Style.TEXT)


## One frame of a pixel sprite strip, centred, at `growth` times normal size
## (rounded to whole screen pixels), animated by the clock unless `frame` is set.
static func sprite(ci: CanvasItem, key: StringName, centre: Vector2, growth := 1.0, frame := -1, fps := 8.0) -> Vector2:
	var all := sprites()
	if not all.has(key):
		return Vector2.ZERO
	var texture: Texture2D = all[key]
	var frames := Style.frame_count(texture)
	var fh := texture.get_size().y
	var fw := texture.get_size().x / frames
	var scale := screen_scale(ci)
	var size := Vector2(fw, fh) * Style.texel_for(growth, scale)
	var f := frame if frame >= 0 else int(now() * fps)
	var corner := Style.snap(centre - size * 0.5, scale)
	ci.draw_texture_rect_region(texture, Rect2(corner, size), Rect2(fw * (f % frames), 0, fw, fh))
	return size


## Sprite key in Style.SPRITES for a kind of cargo.
static func kind_key(kind: Liftable.Kind) -> StringName:
	match kind:
		Liftable.Kind.CALF: return &"calf"
		Liftable.Kind.COW: return &"cow"
		Liftable.Kind.PRIZE: return &"prize"
		Liftable.Kind.CHICKEN: return &"chicken"
		Liftable.Kind.SCARECROW: return &"scarecrow"
		Liftable.Kind.LAUNDRY: return &"laundry"
	return &"dog"
