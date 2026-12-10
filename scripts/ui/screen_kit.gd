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
		ci.draw_string_outline(Style.DISPLAY, Vector2(rect.position.x, y), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 8, 3, Style.INK)
		ci.draw_string(Style.DISPLAY, Vector2(rect.position.x, y), heading, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 8, Style.LAMP)


## Pixel text. With `width` it is centred in that width starting at `at.x`.
## Sizes stay crisp: BODY at multiples of 8, DISPLAY at multiples of 4.
static func text(ci: CanvasItem, s: String, at: Vector2, size: int, color: Color, width := -1.0, font: Font = Style.BODY) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	ci.draw_string(font, at, s, align, width, size, color)


## Big outlined title in the display face, centred across the screen.
static func title(ci: CanvasItem, s: String, y: float, size: int, color: Color) -> void:
	ci.draw_string_outline(Style.DISPLAY, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, W, size, 3, Style.INK)
	ci.draw_string(Style.DISPLAY, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, W, size, color)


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
	var size := 8
	var w1 := font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var w2 := font.get_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var gap := 12.0
	var x := (W - (w1 + gap + w2)) * 0.5
	ci.draw_string(font, Vector2(x, y), before, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Style.TEXT)
	button_icon(ci, Vector2(x + w1 + gap * 0.5, y - 3.0), 3.5)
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
