class_name StickerLogo
extends Node2D
## The MOO title: three cow-hide letters stuck on one after another, like
## stickers. Each drops in big and tilted, squashes, and settles.
## Letters are DynaPuff turned to outlines in Figma (file "bbe graphic design",
## page "MOO logo", frame "MOO · DynaPuff"), exported at 2x. They are drawn
## smooth with mipmaps, not on the pixel grid: the title is the one place the
## booth shows a drawn logo rather than pixel art.

const PATHS := [
	"res://assets/sprites/logo_m.png",
	"res://assets/sprites/logo_o1.png",
	"res://assets/sprites/logo_o2.png",
]
## Each letter's box in the Figma frame, in Figma px. The O's overlap the
## letter before them; later letters are drawn on top.
const BOXES := [
	Rect2(30.4, 35.3, 254.7, 270.8),
	Rect2(229.8, 46.0, 265.1, 254.1),
	Rect2(448.2, 33.6, 265.6, 254.6),
]
## Width of the whole logo on the 320×180 screen; the node sits at its centre.
const WIDTH := 116.0
## Seconds: first letter's delay, gap between letters, one letter's slap.
const FIRST := 0.15
const STEP := 0.3
const SLAP := 0.55

var _textures: Array[Texture2D] = []
var _t := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for path: String in PATHS:
		if ResourceLoader.exists(path):
			_textures.append(load(path) as Texture2D)


## Sticks the letters on again from the start.
func restart() -> void:
	_t = 0.0
	queue_redraw()


## Seconds until the last letter has settled.
static func duration() -> float:
	return FIRST + STEP * (PATHS.size() - 1) + SLAP


## How far letter `i` is through its slap at `t` seconds: 0 before it starts, 1 once settled.
static func progress(i: int, t: float) -> float:
	return clampf((t - FIRST - STEP * i) / SLAP, 0.0, 1.0)


## A letter's look at slap progress `p`: alpha, scale, rotation (degrees) and
## lift (Figma px, negative is up). Keyframes: dropped in big and tilted, then
## squashed tall at 55 %, wide at 75 %, at rest at 100 %.
static func pose(p: float) -> Dictionary:
	var keys := [
		[0.0, 0.0, Vector2(1.8, 1.8), -14.0, -30.0],
		[0.55, 1.0, Vector2(0.92, 1.06), 3.0, 0.0],
		[0.75, 1.0, Vector2(1.04, 0.96), -1.0, 0.0],
		[1.0, 1.0, Vector2.ONE, 0.0, 0.0],
	]
	p = clampf(p, 0.0, 1.0)
	for k in range(1, keys.size()):
		var a: Array = keys[k - 1]
		var b: Array = keys[k]
		if p <= b[0]:
			var w: float = (p - a[0]) / (b[0] - a[0])
			if k == 1:
				w = 1.0 - pow(1.0 - w, 3.0)  # the drop eases out as it lands
			return {
				"alpha": lerpf(a[1], b[1], w),
				"scale": (a[2] as Vector2).lerp(b[2], w),
				"rot": lerpf(a[3], b[3], w),
				"lift": lerpf(a[4], b[4], w),
			}
	return {"alpha": 1.0, "scale": Vector2.ONE, "rot": 0.0, "lift": 0.0}


func _process(delta: float) -> void:
	if _t < duration():
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _textures.size() != BOXES.size():
		return
	var whole: Rect2 = BOXES[0]
	for box: Rect2 in BOXES:
		whole = whole.merge(box)
	var k := WIDTH / whole.size.x
	for i in BOXES.size():
		var box: Rect2 = BOXES[i]
		var look := pose(progress(i, _t))
		if look.alpha <= 0.0:
			continue
		var centre: Vector2 = (box.get_center() - whole.get_center()) * k + Vector2(0, look.lift * k)
		draw_set_transform(centre, deg_to_rad(look.rot), look.scale * k)
		draw_texture_rect(_textures[i], Rect2(-box.size * 0.5, box.size), false, Color(1, 1, 1, look.alpha))
	draw_set_transform(Vector2.ZERO)
