extends Control
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
var g
var t := 0.0
var cog := false

func _ready() -> void:
	g.sounds.tune("night")
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(build)
	build()
	g.say(["u_title"])

func back() -> bool:
	if not cog: return false
	cog = false
	build()
	return true

func road() -> float: return size.y * 0.83
func build() -> void:
	for c in get_children(): c.queue_free()
	var x := size.x / 2 - 60
	var w := minf(560, size.x / 2 + 20)
	var top := size.y * 0.33
	if g.app: add_child(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		g.sounds.play("tap")
		g.leave()))
	add_child(Key.make(Rect2(size.x - 104, 16, 84, 84), "gear" if not cog else "cross", "", P.PURPLE, func():
		g.sounds.play("tap")
		cog = not cog
		build()))
	if cog:
		var all := [["music", "Music", P.BLUE, true], ["sound", "Sounds", P.TEAL, true], ["voice", "Reading voice", P.GREEN, true], ["calm", "Calm pictures", P.PINK, false]]
		for i in 4:
			var q: Array = all[i]
			var b := Key.make(Rect2(x, top + i * 96, w, 84), "", "", q[2], func():
				g.flip(q[0], q[3])
				g.sounds.play("tap")
				build())
			b.draw_more = func(z, m):
				P.text(z, q[1], Vector2(m.x - 50, m.y), 34, P.CREAM)
				var on: bool = g.set_up.get(q[0], q[3]) == true
				P.panel(z, Rect2(z.size.x - 128, m.y - 23, 104, 46), P.GOLD if on else P.GREY, false)
				P.text(z, "On" if on else "Off", Vector2(z.size.x - 76, m.y), 30, P.INK if on else P.CREAM)
			add_child(b)
		return
	var run: bool = g.has_run() and g.sim.phase != "defeat"
	var play := Key.make(Rect2(x, top, w, 132), "", "", P.GREEN, func():
		g.sounds.play("ding")
		if g.sim.phase == "defeat": g.new_run()
		g.carry_on())
	play.picked = true
	play.draw_more = func(z, m):
		z.glyph("next", Vector2(70, m.y), 34, P.CREAM)
		P.text(z, "Play" if not run else "Keep going", Vector2(m.x + 30, m.y - (12 if run else 0)), 54 if not run else 46, P.CREAM)
		if run: P.text(z, "Night %d of 9" % g.sim.day, Vector2(m.x + 30, m.y + 32), 26, Color(P.CREAM, 0.9))
	add_child(play)
	var y := top + 152
	var kind: int = 0 if g.on("norush", false) else 1 if g.on("easy", false) else 2
	var about: Array = [["i_Time", "No rush", "Foes wait for you", P.BLUE, "u_norush"], ["i_Moon", "Easy nights", "Slow and gentle", P.TEAL, "u_easy"], ["f_bruiser", "Full nights", "Quicker, and tougher foes", P.ORANGE, "u_hard"]]
	var hard := Key.make(Rect2(x, y, w, 92), "", "", about[kind][3], func():
		kind = (kind + 1) % 3
		g.set_up.norush = kind == 0
		g.set_up.easy = kind < 2
		g.Keep.keep_settings(g.set_up)
		g.suit()
		g.sounds.play("tap")
		g.say([about[kind][4]])
		build())
	hard.set_meta("id", "kind")
	hard.draw_more = func(z, m):
		P.fit(z, about[kind][0], Vector2(62, m.y), Vector2(74, 74))
		P.text(z, about[kind][1], Vector2(m.x + 14, m.y - 14), 38, P.CREAM)
		P.text(z, about[kind][2], Vector2(m.x + 14, m.y + 23), 22, Color(P.CREAM, 0.95))
		for i in 3: z.draw_circle(Vector2(z.size.x - 34, m.y - 20 + i * 20), 6, P.CREAM if i == kind else Color(P.CREAM, 0.35), true, -1, true)
	add_child(hard)
	var stone := Key.make(Rect2(x, y + 108, w / 2 - 8, 124), "", "", P.RED, func():
		g.sounds.play("tap")
		g.go("stone"))
	stone.draw_more = func(z, m):
		P.fit(z, "g_stone", Vector2(64, m.y), Vector2(92, 92))
		P.text(z, "Stone", Vector2(m.x + 44, m.y - 16), 36, P.CREAM)
		P.text(z, "%d of 32" % g.sim.bound_essences.size(), Vector2(m.x + 44, m.y + 22), 26, P.CREAM)
	add_child(stone)
	var book := Key.make(Rect2(x + w / 2 + 8, y + 108, w / 2 - 8, 124), "", "", P.BLUE, func():
		g.sounds.play("tap")
		g.go("night", {mode = "book"}))
	book.draw_more = func(z, m):
		P.fit(z, "g_book", Vector2(64, m.y), Vector2(88, 88))
		P.text(z, "Book", Vector2(m.x + 44, m.y), 38, P.CREAM)
	add_child(book)
	if g.family() == null or not P.CREW.has(-int(g.family().face())):
		# Tapping the apprentice changes who it is
		var who := Button.new()
		who.flat = true
		who.focus_mode = FOCUS_NONE
		who.position = Vector2(size.x * 0.24 - 90, road() - 230)
		who.size = Vector2(200, 240)
		for n in ["normal", "hover", "pressed"]: who.add_theme_stylebox_override(n, StyleBoxEmpty.new())
		who.pressed.connect(func():
			var all: Array = P.CREW.keys()
			g.set_up.hero = all[(all.find(g.hero()) + 1) % all.size()]
			g.Keep.keep_settings(g.set_up)
			g.sounds.play("giggle"))
		add_child(who)

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	var y := road()
	var sky := P.pic("night")
	var z := maxf(size.x / sky.get_width(), y / sky.get_height())
	draw_texture_rect(sky, Rect2(0, y - sky.get_height() * z, sky.get_width() * z, sky.get_height() * z), false)
	P.fit(self, "i_Moon", Vector2(size.x * 0.34, size.y * 0.36), Vector2(110, 110))
	for q in [["far", 0.34, 10], ["wood", 0.3, 6]]:
		var tx := P.pic(q[0])
		var h: float = size.y * q[1]
		var w := h * tx.get_width() / tx.get_height()
		for i in 3: draw_texture_rect(tx, Rect2(i * w - 100, y - h + q[2], w, h), false)
	var gr := P.pic("ground")
	for i in 3: draw_texture_rect(gr, Rect2(i * 1024, y, 1024, 210), false)
	var tw := P.pic("tower")
	var th := size.y * 0.72
	draw_texture_rect(tw, Rect2(20, y + 14 - th, th * tw.get_width() / tw.get_height(), th), false)
	P.shadow(self, Vector2(size.x * 0.24, y + 24), 150)
	P.hero(self, g.hero(), Vector2(size.x * 0.24, y + 22), 158, t * 2.2)
	for i in 3:
		var x := fposmod(size.x * 0.44 + i * 118 - t * (0.0 if P.calm else 26.0), size.x * 0.62) + size.x * 0.34
		P.fit(self, ["f_minion", "f_bomber", "f_runner"][i], Vector2(x, y + 44 - absf(sin(t * 5 + i)) * (0 if P.calm else 9)), Vector2(82, 82))
	if not cog:
		P.title(self, "Alchemist", Vector2(size.x / 2 + 216, 66), 80, t)
		P.title(self, "Apprentice", Vector2(size.x / 2 + 216, 154), 80, t + 1)
	else: P.title(self, "Settings", Vector2(size.x / 2 + 216, 110), 80, t)
	P.text(self, "By Mitchellaneous Games", Vector2(size.x - 170, size.y - 22), 22, P.CREAM)
