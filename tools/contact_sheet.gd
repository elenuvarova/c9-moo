extends SceneTree
## Lay PNGs out on one sheet, scaled up with nearest-neighbour so pixels stay crisp.
## godot --headless --path . -s tools/contact_sheet.gd -- OUT.png SCALE COLUMNS IN1.png IN2.png ...

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0]
	var scale := int(args[1])
	var columns := int(args[2])
	var images: Array[Image] = []
	var cell := Vector2i.ZERO
	for path in args.slice(3):
		var img := Image.load_from_file(path)
		img.convert(Image.FORMAT_RGBA8)
		img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
		images.append(img)
		cell = Vector2i(maxi(cell.x, img.get_width()), maxi(cell.y, img.get_height()))
	var gap := 8
	var rows := ceili(float(images.size()) / columns)
	var sheet := Image.create(columns * (cell.x + gap) + gap, rows * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#ffffff"))
	for i in images.size():
		var at := Vector2i(gap + (i % columns) * (cell.x + gap), gap + (i / columns) * (cell.y + gap))
		sheet.blend_rect(images[i], Rect2i(Vector2i.ZERO, images[i].get_size()), at)
	sheet.save_png(out_path)
	print("wrote ", out_path, " ", sheet.get_size())
	quit()
