extends Control
var main
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	var go := func(m: String, line: String): return func():
		main.open("map", {mode = m})
		Sound.say([line])
	var list := [
		["Numbers", "2f5d8a", "sticker_star", go.call("num", "numbers")], ["Clocks", "d9692a", "sticker_clock", go.call("clock", "clocks")], ["To 100", "4e7f4b", "silver", go.call("big", "big")],
		["Times", "7a3e5d", "basket", go.call("times", "times")], ["Fractions", "b0476a", "sticker_pizza", go.call("frac", "shapes")], ["Puzzles", "2a7f7a", "pan", go.call("puz", "puzzles")],
		["Battle", "c4472d", "monster_space_dizzy", func(): main.open("arena")], ["Big Number", "4a4e8a", "sticker_rocket", func(): main.open("mega")], ["2 Players", "2f5d8a", "sticker_b_meadow", func(): main.open("duo")],
		["Build", "8a5a3a", "box", func(): main.open("make")], ["Paint", "4e7f4b", "sticker_flower", func():
			main.open("paint")
			Sound.say(["paint"])], ["Shop", "b98147", "hat_wizard", func():
			main.open("shop")
			Sound.say(["shop"])]]
	var w := minf(242.0, (size.x - 60) / 6 - 10)
	for i in 12:
		var b := Btn.make(Rect2(size.x / 2 - 3 * (w + 10) + 5 + (i % 6) * (w + 10), size.y - (184 if i < 6 else 94), w, 82), "", list[i][0], Color(list[i][1]), list[i][3])
		b.picture = list[i][2]
		b.size_px = 26
		add_child(b)
	var d := Save.daily()
	var day := Btn.make(Rect2(size.x - 48 - 300, 226, 300, 150), "", "", Color("e9b23b"), func(): main.open("daily"))
	day.draw_more = func(q: Btn, c: Vector2):
		Art.text(q, "Today's", c - Vector2(0, 42), 36, Art.INK)
		Art.text(q, "Journey", c - Vector2(0, 6), 40, Art.INK)
		for i in 5:
			var p := c + Vector2((i - 2) * 40, 40)
			q.draw_colored_polygon(Art.snipped(p, 15, 10), Color("4e7f4b") if i < d.done else Color("fbf3e0"))
	add_child(day)
	var top: int = Save.cfg.get_value("add", "best", 1)
	var up := Btn.make(Rect2(48, 226, 200, 150), "", "", Color("c4472d"), func(): main.open("collect"))
	up.draw_more = func(q: Btn, c: Vector2):
		Art.text(q, "Add It", c - Vector2(0, 44), 38, Color.WHITE, 10)
		Art.text(q, "Up!", c - Vector2(0, 6), 42, Color.WHITE, 10)
		if top > 1: Art.text(q, "Best " + preload("res://scripts/Mega.gd").commas(top), c + Vector2(0, 40), 24, Color.WHITE, 8)
		else: for i in 3:
			Art.ball(q, c + Vector2((i - 1) * 46, 40), 19, Color("2f5d8a"))
			Art.text(q, "+1", c + Vector2((i - 1) * 46, 40), 19, Color.WHITE, 5)
	add_child(up)
	var names := Btn.make(Rect2(size.x - 48 - 300, 388, 300, 112), "", "", Color("2a7f7a"), func(): main.open("shapes"))
	names.draw_more = func(q: Btn, c: Vector2):
		Art.text(q, "Shape Names", c - Vector2(0, 24), 37, Color.WHITE, 10)
		for i in 5: ShapeKit.draw(q, ["cube", "circle", "cone", "star", "cylinder"][i], c + Vector2((i - 2) * 50, 24), 20, 0.0, ["e9b23b", "fbf3e0", "e4848e", "e9b23b", "fbf3e0"][i])
	add_child(names)
	add_child(Btn.make(Rect2(48, 28, 88, 88), "gear", "", Color("4a4e8a"), func():
		main.open("settings")
		Sound.say(["settings"])))
	var i := 0
	for k in ["music", "voice"]:
		var b := Btn.make(Rect2(size.x - 136 - i * 100, 28, 88, 88), k, "", Color("2a7f7a"), func(): pass)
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
	var g := size.y - 200
	Art.scenery(self, size, t * 90, "meadow", g)
	var tx := Art.pic("title")
	var w := minf(760, size.x - 590)
	draw_texture_rect(tx, Rect2((300 + size.x - 250) / 2 - w / 2, 22, w, w * tx.get_height() / tx.get_width()), false)
	Art.panel(self, Rect2(152, 34, 130, 76), Art.CREAM)
	Art.star(self, Vector2(186, 72), 22)
	Art.text(self, str(Save.wallet()), Vector2(240, 72), 34, Art.INK)
	var beat := fmod(t, 1.8)
	var hop := sin(PI * clampf(beat / 0.6, 0, 1)) * 34
	var n := int(t / 1.8) % 20 + 1
	Art.shadow(self, Vector2(size.x * 0.27, g + 4), 190 - hop)
	Art.shadow(self, Vector2(size.x * 0.55, g + 4), 180)
	if Save.buddy() != "": Art.buddy(self, Vector2(size.x * 0.415, g - absf(sin(t * 5)) * 22), Save.buddy(), 104)
	Art.trail(self, Vector2(size.x * 0.27, g - hop), 200, t * 9)
	Art.runner(self, "num", n, Vector2(size.x * 0.27, g - hop), 200, t * 9, hop > 4)
	Art.runner(self, "clock", 180 + floorf(t) * 5, Vector2(size.x * 0.55, g), 176, t * 9 + 1)
