extends SceneTree
## Builds the game's icon (window, Dock, browser tab, phone home screen) from
## the sprites already in the game: the saucer beaming up a cow on a night sky.
## godot --headless --path . -s tools/make_icon.gd
## Writes assets/icon.png (256×256, drawn at 128 and doubled so pixels stay crisp).

const OUT := "res://assets/icon.png"
const BASE := 128
const RADIUS := 22


func _init() -> void:
	var img := Image.create(BASE, BASE, false, Image.FORMAT_RGBA8)
	img.fill(Style.SKY)
	img.fill_rect(Rect2i(0, 92, BASE, 24), Style.SKY_LOW)
	img.fill_rect(Rect2i(0, 116, BASE, 12), Style.GROUND)
	for p in [Vector2i(14, 18), Vector2i(104, 12), Vector2i(116, 40), Vector2i(20, 62), Vector2i(96, 78), Vector2i(40, 30)]:
		img.set_pixelv(p, Style.STAR)
	var ufo := _cut("res://assets/sprites/ufo.png")
	var cow := _cut("res://assets/sprites/cow_float.png")
	var ufo_at := Vector2i((BASE - ufo.get_width()) / 2, 6)
	var top := ufo_at.y + ufo.get_height() - 4
	_beam(img, top, 118, 7, 26)
	img.blend_rect(cow, Rect2i(Vector2i.ZERO, cow.get_size()), Vector2i((BASE - cow.get_width()) / 2, 64))
	img.blend_rect(ufo, Rect2i(Vector2i.ZERO, ufo.get_size()), ufo_at)
	_round_corners(img)
	img.resize(BASE * 2, BASE * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(OUT))
	print("wrote ", OUT)
	quit()


## The visible part of a sprite (its first frame, if a strip).
func _cut(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(img.get_used_rect())


## The beam in the game's sparkle look: a pale cone with bright edges.
func _beam(img: Image, top: int, bottom: int, top_half: float, half: float) -> void:
	var x := BASE / 2.0
	for y in range(top, bottom):
		var k := float(y - top) / float(bottom - top)
		var w := lerpf(top_half, half, k)
		for col in range(int(x - w), int(x + w) + 1):
			var edge := col == int(x - w) or col == int(x + w)
			var a := 0.75 if edge else (0.3 if (col + y) % 2 == 0 else 0.18)
			img.set_pixel(col, y, img.get_pixel(col, y).blend(Color(Style.BEAM, a)))


func _round_corners(img: Image) -> void:
	for y in BASE:
		for x in BASE:
			var cx := clampi(x, RADIUS, BASE - 1 - RADIUS)
			var cy := clampi(y, RADIUS, BASE - 1 - RADIUS)
			if Vector2(x - cx, y - cy).length() > RADIUS:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
