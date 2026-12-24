extends Control
var main
var t := 0.0
var last := 1

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	var w := minf(286.0, (size.x - 70) / 4 - 14)
	var go := func(m: String, line: String): return func():
		main.open("map", {mode = m})
		Sound.say([line])
	var list := [["Numbers", Color("1f7bf2"), go.call("num", "numbers")], ["Clocks", Color("e8640f"), go.call("clock", "clocks")], ["To 100", Color("1f9e55"), go.call("big", "big")],
		["Big Number", Color("b3246b"), func(): main.open("mega")],
		["Puzzles", Color("0f8f9c"), go.call("puz", "puzzles")],
		["2 Players", Color("c2410c"), func(): main.open("duo")],
		["Paint", Color("8a45d6"), func():
			main.open("paint")
			Sound.say(["paint"])]]
	for i in 7:
		var many := 4 if i < 4 else 3
		var x := size.x / 2 - many * (w + 14) / 2 + 7 + (i % 4) * (w + 14)
		var b := Btn.make(Rect2(x, size.y - (172 if i < 4 else 88), w, 80), "", list[i][0], list[i][1], list[i][2])
		b.size_px = 38
		add_child(b)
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
	var g := size.y - 186
	Art.scenery(self, size, t * 150, "meadow", g)
	Art.text(self, "Number Journey", Vector2(size.x / 2, 190), 122, Color("ffe14d"), 34)
	var beat := fmod(t, 1.8)
	var hop := sin(PI * clampf(beat / 0.6, 0, 1)) * 34
	var n := int(t / 1.8) % 20 + 1
	Art.shadow(self, Vector2(size.x * 0.34, g + 4), 170 - hop)
	Art.shadow(self, Vector2(size.x * 0.66, g + 4), 170)
	if Save.buddy() != "": Art.buddy(self, Vector2(size.x * 0.5, g - absf(sin(t * 5)) * 22), Save.buddy(), 96)
	Art.trail(self, Vector2(size.x * 0.34, g - hop), 190, t * 9)
	Art.runner(self, "num", n, Vector2(size.x * 0.34, g - hop), 170, t * 9, hop > 4)
	Art.runner(self, "clock", 180 + floorf(t) * 5, Vector2(size.x * 0.66, g), 160, t * 9 + 1)
