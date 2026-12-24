extends Control
var main
var t := 0.0
var last := 1

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	var w := 330.0
	var x := size.x / 2 - w * 1.5 - 24
	var y := size.y - 146
	var go := func(m: String): return func():
		main.open("map", {mode = m})
		Sound.say(["numbers" if m == "num" else "clocks"])
	add_child(Btn.make(Rect2(x, y, w, 112), "", "Numbers", Color("2e86ff"), go.call("num")))
	add_child(Btn.make(Rect2(x + w + 24, y, w, 112), "", "Clocks", Color("ff7a3d"), go.call("clock")))
	add_child(Btn.make(Rect2(x + w * 2 + 48, y, w, 112), "brush", "Paint", Color("b05cff"), func():
		main.open("paint")
		Sound.say(["paint"])))
	for c in get_children(): if c is Btn: c.size_px = 46
	add_child(Btn.make(Rect2(48, 28, 88, 88), "gear", "", Color("6b74ff"), func():
		main.open("settings")
		Sound.say(["settings"])))
	var shop := Btn.make(Rect2(152, 28, 170, 88), "star", str(Save.wallet()), Color("b05cff"), func():
		main.open("shop")
		Sound.say(["shop"]))
	add_child(shop)
	var i := 0
	for k in ["music", "voice"]:
		var b := Btn.make(Rect2(size.x - 136 - i * 100, 28, 88, 88), k, "", Color("18b8c4"), func(): pass)
		b.off = not Save.on(k)
		b.pressed.connect(func():
			b.off = not Save.toggle(k)
			Sound.refresh()
			b.queue_redraw())
		add_child(b)
		i += 1

func _process(d: float) -> void:
	t += d * (0.5 if Art.calm() else 1.0)
	queue_redraw()

func _draw() -> void:
	var g := size.y - 170
	Art.scenery(self, size, t * 150, "num", g)
	Art.text(self, "Number Run", Vector2(size.x / 2, 190), 122, Color("ffe14d"), 34)
	var beat := fmod(t, 1.8)
	var hop := sin(PI * clampf(beat / 0.6, 0, 1)) * 34
	var n := int(t / 1.8) % 20 + 1
	Art.trail(self, Vector2(size.x * 0.34, g - hop), 190, t * 9)
	Art.runner(self, "num", n, Vector2(size.x * 0.34, g - hop), 170, t * 9, hop > 4)
	Art.runner(self, "clock", 180 + floorf(t) * 5, Vector2(size.x * 0.66, g), 160, t * 9 + 1)
