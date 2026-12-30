extends RefCounted
## Pictures of keyboard keys, for the Windows version.
const Fam := preload("res://scripts/Fam.gd")

## One key, cut from paper. what is a letter, a word or one of: left, right, up, down.
static func cap(ci: CanvasItem, r: Rect2, what: String, down := false) -> void:
	var dip := 4.0 if down else 0.0
	Art.panel(ci, Rect2(r.position + Vector2(0, 5), r.size), Color("8f8570"), 0, 0, false)
	var top := Rect2(r.position + Vector2(0, dip), r.size)
	Art.panel(ci, top, Color("e9b23b") if down else Art.CREAM, 0, 0, false)
	var c := top.get_center()
	var way: Vector2 = {left = Vector2.LEFT, right = Vector2.RIGHT, up = Vector2.UP, down = Vector2.DOWN}.get(what, Vector2.ZERO)
	if way != Vector2.ZERO:
		var k := minf(r.size.x, r.size.y) * 0.24
		var side := way.orthogonal()
		ci.draw_colored_polygon(PackedVector2Array([c + way * k, c - way * k * 0.8 + side * k, c - way * k * 0.8 - side * k]), Art.INK)
		return
	var px := int(r.size.y * 0.56)
	while px > 10 and Art.font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 10: px -= 1
	Art.text(ci, what, c, px, Art.INK)

## The four arrow keys, with W A S D next to them. dir says which ones are pressed.
static func arrows(ci: CanvasItem, c: Vector2, k: float, dir := Vector2.ZERO, letters := true) -> void:
	var gap := k * 1.12
	for set_no in (2 if letters else 1):
		var m := c + Vector2((gap * 1.85) * (-1 if set_no == 0 else 1) if letters else 0.0, 0)
		var names: Array = ["up", "left", "down", "right"] if set_no == 0 else ["W", "A", "S", "D"]
		var on: Array = [dir.y < -0.35, dir.x < -0.35, dir.y > 0.35, dir.x > 0.35]
		var spots: Array = [Vector2(0, -gap / 2), Vector2(-gap, gap / 2), Vector2(0, gap / 2), Vector2(gap, gap / 2)]
		for i in 4: cap(ci, Rect2(m + spots[i] - Vector2(k, k) / 2, Vector2(k, k)), names[i], on[i])

## A small key in the corner of a button, so everybody can see what presses it.
static func label(b: Control, what: String) -> void:
	if not Fam.PC or b == null: return
	b.draw.connect(func():
		var w := maxf(34.0, Art.font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 16)
		cap(b, Rect2(b.size.x - w - 6, -12, w, 32), what))
