extends Control
var main
var mode := "num"
const ROWS := {num = ["Up to 10", "Up to 20", "Mix it up", "Make a ten"], clock = ["In the hour", "Over the hour", "Back and forth", "Read the clock"]}
const COLS := ["1f9e55", "1f6fe5", "8a45d6", "c2410c"]
var top := 130.0

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	top = size.y / 2 - 226
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("18b8c4"), func(): main.open("menu")))
	var sp := Btn.make(Rect2(size.x - 136, 24, 88, 88), Save.pace(), "", Color("c2410c"), func(): pass)
	sp.pressed.connect(func():
		sp.icon_name = Save.next_pace()
		Sound.say(["pace_" + sp.icon_name])
		sp.queue_redraw())
	add_child(sp)
	var x0 := size.x / 2 - 560 + 250
	for i in Levels.COUNT:
		var n := i + 1
		var r := Rect2(x0 + (i % 6) * 146, top + (i / 6) * 138, 128, 124)
		var b := Btn.make(r, "", "", Color(COLS[i / 6]), func(): main.open("run", {mode = mode, level = n}))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.text(q, str(n), c - Vector2(0, 18), 56, Color.WHITE, 14)
			for s in 3:
				var p := Btn.star(c + Vector2((s - 1) * 35, 36), 16)
				q.draw_colored_polygon(p, Color("ffe14d") if s < Save.stars(mode, n) else Color(0, 0, 0, 0.35))
			if Levels.boss(n):
				for e in [-1, 1]:
					q.draw_circle(Vector2(size_x(q) / 2 + e * 14, 2), 14, Art.INK, true, -1, true)
					q.draw_circle(Vector2(size_x(q) / 2 + e * 14, 2), 10.5, Color.WHITE, true, -1, true)
					q.draw_circle(Vector2(size_x(q) / 2 + e * 14 + 3, 4), 5, Art.INK, true, -1, true)
		add_child(b)

func size_x(q: Control) -> float:
	return q.size.x

func _draw() -> void:
	Art.scenery(self, size, 300, mode, size.y - 40)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.25))
	Art.text(self, "Numbers" if mode == "num" else "Clocks", Vector2(size.x / 2, 66), 66, Color.WHITE, 22)
	for i in 4:
		Art.text(self, ROWS[mode][i], Vector2(size.x / 2 - 560 + 112, top + 60 + i * 138), 32, Color.WHITE, 16)
