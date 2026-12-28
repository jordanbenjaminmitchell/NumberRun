extends Control
## Today's journey: five short stops picked for this player, then a sticker.
const LOOK := {abc = ["r_engine", "Letters"], ear = ["e_drum", "Sounds"], word = ["r_jar", "Words"], tale = ["r_monster", "Read"], num = ["plus", "Numbers"], puz = ["pan", "Puzzle"], clock = ["sticker_clock", "Clock"], times = ["basket", "Times"], big = ["silver", "To 100"], frac = ["sticker_pizza", "Fractions"], meas = ["tool_ruler", "Measure"], count = ["e_duck", "Counting"], spot = ["buddy_meadow", "Shape Lab"], lab = ["e_mirrorball", "Partners"], story = ["e_book", "Stories"], thou = ["k_tenbox", "Hundreds"]}
var main
var d := {}
var t := 0.0
var spots: Array = []

func _ready() -> void:
	d = Save.daily()
	resized.connect(build)
	build()
	if d.done >= 5: Sound.say(["dailyall" if d.sticker else "dailydone"])
	else: Sound.say(["daily" if d.done == 0 else "dailynext"])

func build() -> void:
	for c in get_children(): c.queue_free()
	spots.clear()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var book := Btn.make(Rect2(size.x - 48 - 250, 24, 250, 88), "", "Stickers", Color("7a3e5d"), func():
		if main.app: main.app.open("book")
		else: main.open("stickers"))
	book.picture = "sticker_star"
	book.size_px = 32
	add_child(book)
	var wide := minf(size.x - 260, 1140)
	for i in 5: spots.append(Vector2(size.x / 2 - wide / 2 + wide * i / 4.0, size.y * 0.55 + sin(i * 2.1) * size.y * 0.045))
	if d.done < 5:
		for i in 5:
			var s: Dictionary = d.plan[i]
			var now: bool = i == d.done
			var b := Btn.make(Rect2(spots[i] - Vector2(84, 80), Vector2(168, 164)), "", "", Color("c4472d") if now else (Color("4e7f4b") if i < d.done else Color("8d867b")), func(): if now: go())
			b.picked = now
			b.draw_more = func(q: Btn, c: Vector2):
				var tx := Art.pic(LOOK[s.mode][0])
				var h := minf(78, 100.0 * tx.get_height() / tx.get_width())
				var w := h * tx.get_width() / tx.get_height()
				q.draw_texture_rect(tx, Rect2(c - Vector2(w / 2, h / 2 + 22), Vector2(w, h)), false)
				if s.mode == "num": Art.text(q, "+3", c - Vector2(0, 22), 36, Art.CREAM)
				Art.text(q, LOOK[s.mode][1], c + Vector2(0, 50), 26, Art.CREAM)
				if i < d.done: q.draw_polyline(PackedVector2Array([c + Vector2(28, -44), c + Vector2(42, -28), c + Vector2(68, -62)]), Color("e9b23b"), 12, true)
			add_child(b)
		var g := Btn.make(Rect2(size.x / 2 - 160, size.y - 124, 320, 100), "next", "Go!", Color("4e7f4b"), go)
		g.size_px = 50
		add_child(g)
	elif not d.sticker:
		var offer := Save.sticker_offer()
		for i in 3:
			var id: String = offer[i]
			var b := Btn.make(Rect2(size.x / 2 - 420 + i * 290, size.y / 2 - 130, 260, 270), "", "", Art.CREAM, func():
				Save.take_sticker(id)
				Sound.play("win")
				main.open("stickers"))
			b.draw_more = func(q: Btn, c: Vector2): q.draw_texture_rect(Art.pic("sticker_" + id), Rect2(c - Vector2(105, 105), Vector2(210, 210)), false)
			add_child(b)

func go() -> void:
	var s: Dictionary = d.plan[d.done]
	main.open(s.go, {mode = s.mode, level = s.level, salt = s.salt, tour = true})

func _process(x: float) -> void:
	t += x
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 900, "meadow", size.y - 150)
	Art.text(self, "Today's Journey", Vector2(size.x / 2, 66), 60, Art.INK, 16)
	if d.done < 5:
		var line := PackedVector2Array()
		for i in 81:
			var f := i / 80.0 * 4
			var k := mini(int(f), 3)
			line.append(spots[k].lerp(spots[k + 1], f - k) + Vector2(0, 30))
		draw_polyline(line, Color("f3e2bd"), 38, true)
		for i in range(1, 80, 4): draw_line(line[i], line[i + 1], Color("b98147"), 6, true)
		var p: Vector2 = spots[d.done] - Vector2(0, 88)
		Art.shadow(self, p + Vector2(0, 2), 110)
		Art.runner(self, "num", d.done + 1, p, 104, t * 6)
	elif not d.sticker: Art.text(self, "You did it! Pick a sticker.", Vector2(size.x / 2, 170), 44, Art.INK, 16)
	else:
		Art.runner(self, "num", 5, Vector2(size.x / 2, size.y - 150 - absf(sin(t * 4)) * (0.0 if Art.calm() else 40.0)), 230, t * 4, false, true)
		Art.text(self, "All done for today!", Vector2(size.x / 2, 190), 52, Art.INK, 16)
