class_name Result
## The star card shown when a level is finished.
static func open(host: Control, at: Vector2, stars: int, to_map: Callable, again: Callable, next: Callable) -> void:
	var box := Control.new()
	box.size = Vector2(700, 380)
	box.position = at
	box.draw.connect(func():
		Art.panel(box, Rect2(Vector2.ZERO, box.size), Color("fff6df"), 44, 8)
		for i in 3:
			var p := Btn.star(Vector2(350 + (i - 1) * 150, 134 - (12 if i == 1 else 0)), 72 if i == 1 else 62)
			box.draw_colored_polygon(p, Color("ffc21f") if i < stars else Color("d9d2bd"))
			p.append(p[0])
			box.draw_polyline(p, Art.INK, 6, true)
		box.draw_colored_polygon(Btn.star(Vector2(590, 36), 17), Color("ffc21f"))
		Art.text(box, str(Save.wallet()), Vector2(640, 36), 32, Art.INK))
	host.add_child(box)
	box.add_child(Btn.make(Rect2(50, 234, 130, 116), "grid", "", Color("18b8c4"), to_map))
	box.add_child(Btn.make(Rect2(206, 234, 130, 116), "again", "", Color("ff9f1c"), again))
	box.add_child(Btn.make(Rect2(362, 234, 288, 116), "next", "", Color("2ec46d"), next))
