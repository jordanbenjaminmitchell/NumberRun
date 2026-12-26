extends Control
var main
var t := 0.0
static var tab := 0     # the game comes back to the tab that was open

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	var go := func(m: String, line: String): return func():
		main.open("map", {mode = m})
		Sound.say([line])
	var tabs := [
		["Reading", "7a3e5d", [["Letters", "c4472d", "r_engine", go.call("abc", "abc")], ["Sounds", "2f5d8a", "e_drum", go.call("ear", "ear")], ["Words", "4e7f4b", "r_jar", go.call("word", "word")], ["Read", "7a3e5d", "r_monster", go.call("tale", "tale")], ["Books", "2a7f7a", "e_book", func():
				if main.app: main.app.open("books")
				else: main.open("menu")]]],
		["Numbers", "2f5d8a", [["Counting", "2a7f7a", "e_duck", go.call("count", "count")], ["Numbers", "2f5d8a", "sticker_star", go.call("num", "numbers")],
			 ["To 100", "4e7f4b", "silver", go.call("big", "big")], ["To 1,000", "8a5a3a", "k_ship", go.call("thou", "thou")], ["Partners", "b0476a", "e_mirrorball", go.call("lab", "lab")], ["Stories", "c4472d", "e_book", go.call("story", "stories")], ["Times", "7a3e5d", "basket", go.call("times", "times")], ["Puzzles", "57879a", "pan", go.call("puz", "puzzles")]]],
		["Shapes and Measure", "d9692a", [["Clocks", "d9692a", "sticker_clock", go.call("clock", "clocks")], ["Fractions", "b0476a", "sticker_pizza", go.call("frac", "shapes")], ["Measure", "8a5a3a", "tool_ruler", go.call("meas", "measure")], ["Shape Lab", "4e7f4b", "buddy_meadow", go.call("spot", "spot")], ["Shapes", "57879a", "sticker_star", func(): main.open("shapes")]]],
		["Play", "4e7f4b", [["Battle", "c4472d", "monster_space_dizzy", func(): main.open("arena")], ["Big Number", "4a4e8a", "sticker_rocket", func(): main.open("mega")], ["2 Players", "2f5d8a", "sticker_b_meadow", func(): main.open("duo")],
			["Build", "5d6b3a", "box", func(): main.open("make")], ["Books", "2a7f7a", "e_book", func():
				if main.app: main.app.open("books")
				else: main.open("menu")], ["Paint", "4e7f4b", "sticker_flower", func():
				main.open("paint")
				Sound.say(["paint"])], ["Shop", "b98147", "hat_wizard", func():
				if main.app: main.app.open("shop")
				else: main.open("shop")
				Sound.say(["shop"])]]]]
	for i in 4:
		var b := Btn.make(Rect2(size.x / 2 - 540 + [0, 240, 480, 860][i], size.y - 232, [230, 230, 370, 220][i], 76), "", tabs[i][0], Color(tabs[i][1]) if tab == i else Color("8d867b"), func():
			tab = i
			build.call_deferred())
		b.size_px = 32
		b.picked = tab == i
		add_child(b)
	var list: Array = tabs[tab][2]
	var w := minf(196.0, (size.x - 40) / list.size() - 10)
	for i in list.size():
		var b := Btn.make(Rect2(size.x / 2 - list.size() / 2.0 * (w + 10) + 5 + i * (w + 10), size.y - 146, w, 134), "", list[i][0], Color(list[i][1]), list[i][3])
		b.picture = list[i][2]
		b.size_px = 28
		add_child(b)
	var d := Save.daily()
	var day := Btn.make(Rect2(size.x - 48 - 300, 248, 300, 130), "", "", Color("e9b23b"), func(): main.open("daily"))
	day.draw_more = func(q: Btn, c: Vector2):
		Art.text(q, "Today's", c - Vector2(0, 38), 32, Art.INK)
		Art.text(q, "Journey", c - Vector2(0, 5), 36, Art.INK)
		for i in 5:
			var p := c + Vector2((i - 2) * 40, 36)
			q.draw_colored_polygon(Art.snipped(p, 15, 10), Color("4e7f4b") if i < d.done else Color("fbf3e0"))
	add_child(day)
	var way := Btn.make(Rect2(size.x - 48 - 300, 128, 300, 110), "", "", Color("c4472d"), func(): main.open("path"))
	way.draw_more = func(q: Btn, c: Vector2):
		way_card(q, Vector2(c.x, c.y), q.size.x)
	add_child(way)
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
	# Who is playing now. Tap to change.
	var me := Btn.make(Rect2(size.x - 48 - 300, 386, 300, 84), "", "", Color("2a7f7a"), func(): main.open("players"))
	me.draw_more = func(q: Btn, c: Vector2):
		Art.number(q, Save.face(), Vector2(46, c.y + 27), 54)
		var s := Save.name_of()
		var sz := 32
		while sz > 18 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 190: sz -= 1
		Art.text(q, s, Vector2(180, c.y), sz, Color.WHITE)
	add_child(me)
	if main.app: add_child(Reader.button(Rect2(48, 386, 96, 84)))
	var home := 0
	if main.app:
		home = 100
		add_child(Btn.make(Rect2(48, 28, 88, 88), "home", "", Color("c4472d"), func(): main.leave()))
	add_child(Btn.make(Rect2(48 + home, 28, 88, 88), "gear", "", Color("4a4e8a"), func():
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

## A road with five stops and a present. The home screen shows the same one.
static func way_card(q: Btn, c: Vector2, w: float) -> void:
	var sz := 40
	while sz > 18 and Art.font.get_string_size("My Path", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w - 40: sz -= 1
	Art.text(q, "My Path", Vector2(c.x, c.y - 20), sz, Art.CREAM)
	var gap := (w - 70) / 5.0
	var at := Way.at(Save.cfg)
	q.draw_line(Vector2(35, c.y + 26), Vector2(w - 48, c.y + 26), Color("f3e2bd"), 10)
	for i in 5: q.draw_colored_polygon(Art.snipped(Vector2(35 + i * gap, c.y + 26), 13, 10), Color("e9b23b") if i < at else Art.CREAM)
	preload("res://scripts/Act.gd").pin(q, "e_gift", Vector2(35 + 5 * gap, c.y + 22), 42)

func _process(d: float) -> void:
	t += d * (0.5 if Art.calm() else 1.0)
	queue_redraw()

func _draw() -> void:
	var g := size.y - 240
	Art.scenery(self, size, t * 90, "meadow", g)
	var tx := Art.pic("title")
	var more := 100 if main.app else 0
	var w := minf(760, size.x - 590 - more)
	draw_texture_rect(tx, Rect2((300 + more + size.x - 250) / 2 - w / 2, 22, w, w * tx.get_height() / tx.get_width()), false)
	var o := 100 if main.app else 0
	Art.panel(self, Rect2(152 + o, 34, 130, 76), Art.CREAM)
	Art.star(self, Vector2(186 + o, 72), 22)
	Art.text(self, str(Save.wallet()), Vector2(240 + o, 72), 34, Art.INK)
	var beat := fmod(t, 1.8)
	var hop := sin(PI * clampf(beat / 0.6, 0, 1)) * 34
	var n := int(t / 1.8) % 20 + 1
	# A letter, a number and a clock are on the way together
	for x in [0.255, 0.4, 0.585]: Art.shadow(self, Vector2(size.x * x, g + 4), 160 - (hop if x == 0.4 else 0.0))
	if Save.buddy() != "": Art.buddy(self, Vector2(size.x * 0.488, g - absf(sin(t * 5)) * 22), Save.buddy(), 96)
	Art.trail(self, Vector2(size.x * 0.4, g - hop), 178, t * 9)
	Art.runner(self, "abc", int(t / 1.8), Vector2(size.x * 0.255, g), 168, t * 9 + 2)
	Art.runner(self, "num", n, Vector2(size.x * 0.4, g - hop), 178, t * 9, hop > 4)
	Art.runner(self, "clock", 180 + floorf(t) * 5, Vector2(size.x * 0.585, g), 162, t * 9 + 1)
