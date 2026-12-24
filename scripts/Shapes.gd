extends Control
## Shape Names. Look: a book of 27 shapes that say their names. Find: hear a name and tap the shape.
## Name: see a shape and pick its name, with every choice read out loud.
const ROUND := 8
var main
var tab := "look"
var page := 0
var open := ""            # the shape shown big in the book
var ask := ""             # the shape being asked about
var cards: Array = []
var tried: Array = []
var count := 0
var slips := 0
var fresh := true
var state := "ask"        # ask, right, done
var t := 0.0
var st := 0.0
var speak_i := -1         # which name is being read
var speak_t := 0.0
var turns: Array = []
var gold := false
var box: Control
var bits: Array = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	Sound.tune("space")
	resized.connect(build)
	build()
	Sound.say(["shapebook"])

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	for i in 3:
		var id: String = ["look", "find", "name"][i]
		var b := Btn.make(Rect2(size.x / 2 - 300 + i * 204, 24, 192, 84), ["", "voice", "hint"][i], ["Look", "Find it", "Name it"][i], Color("2f5d8a") if tab == id else Color("8d867b"), func(): go(id))
		b.size_px = 28
		b.picked = tab == id
		if i == 0: b.picture = "sticker_star"
		add_child(b)
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	if tab == "look": build_book()
	elif state != "done": build_cards()
	queue_redraw()

func go(id: String) -> void:
	tab = id
	open = ""
	count = 0
	slips = 0
	state = "ask"
	if id == "look":
		build.call_deferred()
		return
	next()
	Sound.say(["findshape" if id == "find" else "nameshape"] + question())

# ---------------------------------------------------------------- the book
func per_page() -> int:
	return 9

func build_book() -> void:
	if open != "":
		box.add_child(Btn.make(Rect2(size.x / 2 - 470, size.y - 130, 110, 100), "back", "", Color("7a3e5d"), step.bind(-1)))
		box.add_child(Btn.make(Rect2(size.x / 2 + 360, size.y - 130, 110, 100), "next", "", Color("7a3e5d"), step.bind(1)))
		box.add_child(Btn.make(Rect2(size.x / 2 - 230, size.y - 130, 220, 100), "voice", "Say it", Color("2f5d8a"), func(): Sound.say(["sn_" + open, "sf_" + open])))
		box.add_child(Btn.make(Rect2(size.x / 2 + 10, size.y - 130, 220, 100), "grid", "All", Color("4e7f4b"), func():
			open = ""
			build.call_deferred()))
		for b in box.get_children(): b.size_px = 34
		return
	var list: Array = ShapeKit.ORDER.slice(page * per_page(), (page + 1) * per_page())
	var w := minf(220, (size.x - 260) / 5 - 12)
	var h := minf(250, (size.y - 170) / 2 - 12)
	for i in list.size():
		var k: String = list[i]
		var b := Btn.make(Rect2(size.x / 2 + (i % 5 - (2.5 if i < 5 else 2.0)) * (w + 12) + 6, 134 + (i / 5) * (h + 12), w, h), "", "", Art.CREAM, func(): show_one(k))
		b.draw_more = func(q: Btn, c: Vector2):
			ShapeKit.draw(q, k, c - Vector2(0, 26), minf(w, h - 60) * 0.36, t + i)
			label(q, ShapeKit.title(k), Vector2(c.x, h - 42), w - 24, 27, Art.INK, true)
			if ShapeKit.known(k): Art.star(q, Vector2(w - 26, 26), 20)
		box.add_child(b)
	for s in 2: box.add_child(Btn.make(Rect2(24 if s == 0 else size.x - 112, size.y / 2, 88, 110), ["back", "next"][s], "", Color("7a3e5d"), func():
		page = posmod(page + s * 2 - 1, 3)
		build.call_deferred()))

func show_one(k: String) -> void:
	open = k
	page = ShapeKit.ORDER.find(k) / per_page()
	Sound.say(["sn_" + k, "sf_" + k])
	build.call_deferred()

func step(by: int) -> void:
	show_one(ShapeKit.ORDER[posmod(ShapeKit.ORDER.find(open) + by, ShapeKit.ORDER.size())])

## Words that shrink to fit their card.
func label(ci: CanvasItem, s: String, at: Vector2, room: float, sz: int, ink := Art.INK, two_lines := false) -> void:
	# Two short lines are easier to read than one tiny one
	if two_lines and " " in s and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room:
		var a := s.split(" ")
		for i in 2: Art.text(ci, a[i], at + Vector2(0, (i - 0.5) * sz * 1.02), sz - 1, ink)
		return
	while sz > 16 and (Art.font if sz >= 36 else Art.read).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room: sz -= 1
	Art.text(ci, s, at, sz, ink)

# ---------------------------------------------------------------- the two games
func next() -> void:
	var set_now := ShapeKit.open_set()
	ask = ShapeKit.choose(rng, set_now, ask)
	cards = ShapeKit.others(ask, set_now, 3 if tab == "find" else 2, tab == "find", rng)
	cards.append(ask)
	cards = FracKit.mix(rng, cards)
	turns = cards.map(func(k): return 0.0 if k in ["square", "circle", "heart", "star", "half_circle"] else rng.randf_range(-0.4, 0.4))
	tried = []
	fresh = true
	state = "ask"
	st = 0
	speak_i = -1
	build.call_deferred()

func question() -> Array:
	if tab == "find": return ["sq_" + ask]
	return ["whatshape", "so_" + cards[0], "so_" + cards[1], "shapeor", "so_" + cards[2]]

func card_rect(i: int) -> Rect2:
	if tab == "find":
		var w := minf(280, (size.x - 100) / 4 - 14)
		return Rect2(size.x / 2 + (i - 2) * (w + 14) + 7, size.y / 2 - 130, w, minf(320, size.y - 330))
	var n := minf(370, (size.x - 80) / 3 - 14)
	return Rect2(size.x / 2 + (i - 1.5) * (n + 14) + 7, size.y - 140, n, 112)

func build_cards() -> void:
	for i in cards.size():
		var k: String = cards[i]
		var r := card_rect(i)
		var hot := state == "right" and k == ask
		var b := Btn.make(r, "", "", Color("8d867b") if tried.has(k) else (Art.CREAM if tab == "find" else (Color("4e7f4b") if hot else Color("2f5d8a"))), pick.bind(i))
		b.picked = hot
		if tab == "find": b.draw_more = func(q: Btn, c: Vector2):
			var told: bool = state == "right" or tried.has(k)
			ShapeKit.draw(q, k, c - Vector2(0, 26 if told else 0), minf(r.size.x, r.size.y - 50) * 0.36, t + i, "", turns[i])
			if told: label(q, ShapeKit.title(k), Vector2(c.x, r.size.y - 44), r.size.x - 24, 28, Art.INK if not tried.has(k) else Art.CREAM, true)
		else: b.draw_more = func(q: Btn, c: Vector2):
			label(q, ShapeKit.title(k), c, r.size.x - 40, 40, Color.WHITE)
		box.add_child(b)
	box.add_child(Btn.make(Rect2(size.x - 136, 24, 88, 88), "voice", "", Color("7a3e5d"), func():
		speak_i = -1
		Sound.say(question())))

func pick(i: int) -> void:
	if state != "ask" or i >= cards.size() or tried.has(cards[i]): return
	var k: String = cards[i]
	var ok := k == ask
	if fresh:
		var had := ShapeKit.known(ask)
		Save.note(ShapeKit.title(ask), ok)
		gold = not had and ShapeKit.known(ask)
	else: gold = false
	fresh = false
	if ok:
		state = "right"
		st = 0
		count += 1
		Save.earn(1)
		Sound.play("plus")
		# The name is always said out loud, then what makes it that shape
		Sound.say(["sn_" + ask, "shapestar" if gold else "sf_" + ask])
		if gold: party(50)
	else:
		slips += 1
		tried.append(k)
		Sound.play("bump")
		Sound.say(["sf_" + k] + (["sq_" + ask] if tab == "find" else []))
	build.call_deferred()

func party(n: int) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})

func done() -> void:
	state = "done"
	st = 0
	Sound.play("win")
	Sound.say(["shapeall" if ShapeKit.known_count() == ShapeKit.ORDER.size() else "shaperound"])
	Save.log_day("levels")
	Save.earn(2)
	party(110)
	for c in box.get_children(): c.queue_free()
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 60), 3 if slips == 0 else (2 if slips < 4 else 1), func(): go("look"), func(): go(tab), func(): go("name" if tab == "find" else "find"))

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.is_echo() and e.keycode >= KEY_1 and e.keycode <= KEY_4 and tab != "look": pick(e.keycode - KEY_1)

func _process(d: float) -> void:
	t += d
	st += d
	if state == "right" and tab != "look" and st > 2.4 and (Sound.quiet() or st > 8):
		if count >= ROUND: done()
		else:
			next()
			Sound.say(question())
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.p.y < size.y + 60)
	if box: for b in box.get_children(): b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	var n := ShapeKit.known_count()
	if tab == "look":
		Art.panel(self, Rect2(size.x - 48 - 160, 30, 160, 76), Art.CREAM)
		Art.star(self, Vector2(size.x - 176, 68), 21)
		Art.text(self, "%d/%d" % [n, ShapeKit.ORDER.size()], Vector2(size.x - 110, 68), 34, Art.INK)
		if open != "":
			var r := Rect2(size.x / 2 - 470, 130, 940, size.y - 280)
			Art.panel(self, r, Art.CREAM)
			ShapeKit.draw(self, open, Vector2(r.position.x + 222, r.get_center().y), minf(172, r.size.y * 0.4), t)
			var x := r.position.x + 670
			label(self, ShapeKit.title(open), Vector2(x, r.position.y + 90), 480, 64, Color("7a3e5d"))
			var facts := facts_for(open)
			for i in facts.size(): label(self, facts[i], Vector2(x, r.position.y + 180 + i * 56), 470, 34)
			if ShapeKit.known(open): Art.star(self, r.position + Vector2(890, 44), 30)
	elif state != "done":
		for i in ROUND:
			var p := Vector2(size.x / 2 + (i - (ROUND - 1) / 2.0) * 40, 136)
			draw_colored_polygon(Art.snipped(p + Vector2(1, 3), 14, 10), Color(0.13, 0.09, 0.12, 0.3))
			draw_colored_polygon(Art.snipped(p, 14, 10), Color("e9b23b") if i < count else Art.CREAM)
		if tab == "find":
			label(self, "Find the " + ShapeKit.title(ask), Vector2(size.x / 2, 188), size.x - 200, 52)
			if state == "right": label(self, "Yes! " + ShapeKit.title(ask).capitalize(), Vector2(size.x / 2, size.y - 70), size.x - 200, 52, Color("4e7f4b"))
		else:
			var r := Rect2(size.x / 2 - 260, 166, 520, size.y - 326)
			Art.panel(self, r, Art.CREAM)
			ShapeKit.draw(self, ask, r.get_center() - Vector2(0, 8), minf(160, r.size.y * 0.4), t)
	if gold and state == "right" and st < 2.6:
		var k := minf(1, st * 3)
		Art.star(self, Vector2(size.x / 2, 300 - 40 * k), 90 * k)
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

## Short things to count, for the big page in the book.
static func facts_for(k: String) -> Array:
	return {circle = ["0 straight sides", "0 corners"], oval = ["0 straight sides", "0 corners"], triangle = ["3 sides", "3 corners"], right_triangle = ["3 sides", "1 square corner"], square = ["4 equal sides", "4 square corners"], rectangle = ["4 sides", "4 square corners"],
		rhombus = ["4 equal sides", "4 corners"], parallelogram = ["4 sides", "2 pairs of parallel sides"], trapezoid = ["4 sides", "Has parallel sides"], kite = ["4 sides", "2 pairs of equal sides"], pentagon = ["5 sides", "5 corners"], hexagon = ["6 sides", "6 corners"], octagon = ["8 sides", "8 corners"],
		half_circle = ["1 straight side", "1/2 of a circle"], quarter_circle = ["2 straight sides", "1/4 of a circle"], star = ["5 points", "10 sides"], heart = ["2 bumps", "1 point"],
		cube = ["6 square faces", "12 edges", "8 corners"], rectangular_prism = ["6 faces", "12 edges", "8 corners"], sphere = ["0 flat faces", "Rolls every way"], cylinder = ["2 circle faces", "1 curved side"], cone = ["1 circle face", "1 point"],
		square_pyramid = ["5 faces", "8 edges", "5 corners"], triangular_pyramid = ["4 faces", "6 edges", "4 corners"], triangular_prism = ["5 faces", "9 edges", "6 corners"], hexagonal_prism = ["8 faces", "18 edges", "12 corners"], hemisphere = ["1 circle face", "1/2 of a sphere"]}[k]
