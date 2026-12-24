extends Control
var main
var mode := "num"
const ROWS := {num = ["Up to 10", "Up to 20", "Mix it up"], clock = ["In the hour", "Over the hour", "Back and forth"]}
const COLS := ["2ec46d", "2e86ff", "b05cff"]

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 28, 88, 88), "home", "", Color("18b8c4"), func(): main.open("menu")))
	var sp := Btn.make(Rect2(size.x - 136, 28, 88, 88), "fast" if Save.on("fast", false) else "slow", "", Color("ff9f1c"), func(): pass)
	sp.pressed.connect(func():
		sp.icon_name = "fast" if Save.toggle("fast", false) else "slow"
		sp.queue_redraw())
	add_child(sp)
	var x0 := size.x / 2 - 560 + 250
	var y0 := size.y / 2 - 200
	for i in 18:
		var n := i + 1
		var r := Rect2(x0 + (i % 6) * 146, y0 + (i / 6) * 176, 128, 146)
		var b := Btn.make(r, "", "", Color(COLS[i / 6]), func(): main.open("run", {mode = mode, level = n}))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.text(q, str(n), c - Vector2(0, 20), 62, Color.WHITE, 14)
			for s in 3:
				var p := Btn.star(c + Vector2((s - 1) * 35, 42), 17)
				q.draw_colored_polygon(p, Color("ffe14d") if s < Save.stars(mode, n) else Color(0, 0, 0, 0.28))
		add_child(b)

func _draw() -> void:
	Art.scenery(self, size, 300, mode, size.y - 60)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.25))
	Art.text(self, "Numbers" if mode == "num" else "Clocks", Vector2(size.x / 2, 74), 72, Color.WHITE, 22)
	for i in 3:
		Art.text(self, ROWS[mode][i], Vector2(size.x / 2 - 560 + 112, size.y / 2 - 130 + i * 176), 32, Color.WHITE, 12)
