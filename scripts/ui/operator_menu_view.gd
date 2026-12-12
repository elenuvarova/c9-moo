class_name OperatorMenuView
extends Node2D
## Draws the operator menu over whatever is on screen.

var menu: OperatorMenu
## Which commit runs, read once when the menu opens.
var build := OperatorMenu.read_build_label()


func _draw() -> void:
	ScreenKit.backdrop(self, 0.85)
	var box := Rect2(40, 14, 240, 152)
	ScreenKit.panel(self, box, "OPERATOR")
	if menu == null:
		return
	var rows := menu.rows()
	var items := menu.shown()
	# Fewer rows (the web hides two) sit lower, still centred in the panel.
	var top := 52.0 + (OperatorMenu.Item.size() - items.size()) * 6.0
	for row in items.size():
		var i: int = items[row]
		var y := top + row * 12.0
		var active := i == menu.selected
		if active:
			draw_rect(Rect2(box.position.x + 4, y - 8.5, box.size.x - 8, 11), Color(Style.LAMP, 0.16))
			draw_rect(Rect2(box.position.x + 4, y - 8.5, 1.5, 11), Style.LAMP)
		var danger := i == OperatorMenu.Item.RESET and menu.reset_armed
		ScreenKit.text(self, rows[i][0], Vector2(54, y), Style.SIZE, Style.TEXT if active else Style.MUTED)
		var value: String = rows[i][1]
		if value != "":
			var shown := "< %s >" % value if active and i < OperatorMenu.Item.RESET else value
			draw_string(Style.BODY, Vector2(130, y), shown, HORIZONTAL_ALIGNMENT_RIGHT, 140, Style.SIZE if value.length() < 18 else Style.SIZE_SMALL, Style.DANGER if danger else Style.GOLD)
	ScreenKit.text(self, "arrows: choose and change    button: select    esc: close", Vector2(0, 160), Style.SIZE_SMALL, Style.MUTED, ScreenKit.W)
	ScreenKit.text(self, build, Vector2(0, 176), Style.SIZE_SMALL, Style.MUTED, ScreenKit.W)
