extends Control
## Shapes and Fractions. A level is a few short rounds of different paper activities:
## share, fair, find, fill, fold, line, mirror, name, color and compare.
## stage: play, deal, ask, pause, win.
var main
var level := 1
var salt := 0
var place := ""
var boss := false
var rounds: Array = []
var round_i := 0
var q: Dictionary
var stage := "play"
var slips := 0
var t := 0.0
var wait := 0.0
var anim := 0.0            # seconds since the last thing happened
var msg := ""
var msg_t := 0.0
var box: Control
var bits: Array = []
var ground := 0.0
var mid := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var beast: Beast
var beast_at := Vector2.ZERO
var shots: Array = []
var fresh := true         # no slip yet in this round
# share
var cuts := 1
var dealt := 0
var asked := 1            # how many of the parts the question is about
var share_picks: Array = []
# find
var got: Array = []
# fill
var filled := 0
var fly := {}             # a piece on its way to the picture
var held := {}
var press := Vector2.ZERO
var used: Array = []
# fold
var folds := 0
var fold_t := -1.0
var open_t := -1.0
var counting := 0
# line, mirror, fair, compare
var chosen := -1
# color
var on: Array = []

## Other worlds made of short rounds build on this one and change these.
func mode_id() -> String:
	return "frac"

func recipe() -> Array:
	return FracKit.make(level, salt).rounds

func pictured() -> bool:
	return q.kind not in ["fair", "line", "compare", "sizes"]

func ask_lines() -> Array:
	if q.has("lines"): return q.lines
	return [q.line if stage != "ask" else ask_line()]

func _ready() -> void:
	rng.randomize()
	place = Levels.world(mode_id(), level)
	boss = Levels.boss(level)
	if boss: beast = Beast.make(place)
	rounds = recipe()
	Sound.tune(place)
	resized.connect(build)
	begin(0)
	Sound.say((["boss"] if boss else []) + ask_lines())

func to_map() -> void:
	if main.tour: main.open("daily")
	else: main.open("map", {mode = mode_id(), page = (level - 1) / 6})

func begin(i: int) -> void:
	round_i = i
	q = rounds[i]
	stage = "play"
	fresh = true
	anim = 0
	msg_t = 0
	cuts = 1
	dealt = 0
	got = []
	filled = 0
	fly = {}
	held = {}
	used = []
	folds = 0
	fold_t = -1
	open_t = -1
	counting = 0
	chosen = -1
	on = []
	if q.kind == "find": got = q.items.map(func(_x): return 0.0)
	if q.kind == "fill": used = q.tray.map(func(_x): return false)
	if q.kind == "color":
		on.resize(q.parts)
		on.fill(false)
	build()

func build() -> void:
	if stage == "win": return
	for c in get_children(): c.queue_free()
	box = null
	ground = size.y - 150
	mid = Vector2(size.x / 2, (120 + ground) / 2)
	beast_at = Vector2(size.x * 0.085, ground + 4)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), to_map))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(ask_lines())))
	controls()

func clear_box() -> void:
	if box: box.queue_free()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

func ask_line() -> String:
	return "foldask" if q.kind == "fold" else ("whatpart" if asked == 1 else "parts_%d" % asked)

func words() -> String:
	match q.kind:
		"share": return "Share with %d friends" % q.n if stage != "ask" else ("One part is how much?" if asked == 1 else "%d parts are how much?" % asked)
		"fair": return "Which one has equal parts?"
		"find": return "Find every shape with %d sides" % q.sides if q.want == "" else "Find all the %s" % plural(q.want)
		"fill": return "Which shape fits?"
		"fold": return "Fold the paper" if stage == "play" else "How many equal parts?"
		"line": return "Which fold makes matching halves?"
		"mirror": return "What will it look like open?"
		"name": return "What part is colored?"
		"color": return "Color %s" % say_fraction(q.a, q.b)
		"compare": return "Which one is more?"
		"sizes": return "Which one is more?" if not q.tie else "Which is more, or the same?"
		"add": return "Put the parts together"
		"sub": return "Take the parts away"
	return ""

static func plural(k: String) -> String:
	return k + ("es" if k.ends_with("s") else "s")

static func say_fraction(a: int, b: int) -> String:
	var part: String = FracKit.ONE.get(b, "")
	if a > 1: part = "halves" if b == 2 else part + "s"
	return "%s %s" % [["zero", "one", "two", "three", "four", "five", "six", "seven"][a], part]

# ---------------------------------------------------------------- buttons
func controls() -> void:
	clear_box()
	var y := size.y - 124
	match q.kind:
		"share":
			if stage == "ask": fraction_buttons(share_picks)
			elif stage == "play":
				for s in 2: box.add_child(Btn.make(Rect2(size.x / 2 - 330 + s * 250, y, 96, 98), ["minus", "plus"][s], "", Color("d9692a") if s == 0 else Color("2f5d8a"), cut_more.bind(s * 2 - 1)))
				box.add_child(big_button(Rect2(size.x / 2 + 60, y, 270, 98), "check", "Share", share))
		"fair", "line", "mirror", "compare": cards()
		"sizes":
			cards()
			if q.tie and stage == "play":
				var same := big_button(Rect2(size.x / 2 - 170, y, 340, 98), "", "Same size", choose.bind(2))
				same.color = Color("7a3e5d")
				box.add_child(same)
		"name", "add", "sub": if stage == "play": fraction_buttons(q.answers)
		"color": if stage == "play": box.add_child(big_button(Rect2(size.x / 2 - 140, y, 280, 98), "check", "Done", check_color))
		"fold":
			if stage == "play": box.add_child(big_button(Rect2(size.x / 2 - 150, y, 300, 98), "", "Fold", fold))
			elif stage == "ask":
				for i in 3:
					var b := Btn.make(Rect2(size.x / 2 - 288 + i * 196, y, 184, 102), "", str(q.answers[i]), Color("2f5d8a"), choose.bind(i))
					b.size_px = 60
					box.add_child(b)

func big_button(r: Rect2, icon: String, label: String, act: Callable) -> Btn:
	var b := Btn.make(r, icon, label, Color("4e7f4b"), act)
	b.size_px = 44
	return b

var offered: Array = []

func fraction_buttons(list: Array) -> void:
	offered = list.duplicate() if q.kind == "share" else list
	if q.kind == "share": offered.sort_custom(func(x, y): return x[0] * y[1] < y[0] * x[1])
	for i in offered.size():
		var f: Array = offered[i]
		var b := Btn.make(Rect2(size.x / 2 - 318 + i * 216, size.y - 144, 204, 132), "", "", Color("2f5d8a"), choose_fraction.bind(i))
		b.draw_more = func(k: Btn, c: Vector2): Geo.fraction(k, f[0], f[1], c, 48, Color.WHITE)
		box.add_child(b)

func card_rect(i: int) -> Rect2:
	if q.kind == "sizes":
		var h := (ground - 184) / 2
		return Rect2(190 if beast else 90, 178 + i * h, size.x - (250 if beast else 180), h - 10)
	var n: int = q.cards.size()
	var side := (110.0 if beast else 0.0) + (250.0 if q.kind == "mirror" else 0.0)
	var room := size.x - 80 - side
	var w := minf(400.0 if n == 2 else 330.0, room / n - 22)
	var top := 184.0
	return Rect2(size.x / 2 + side / 2 + (i - n / 2.0) * (w + 22) + 11, top, w, minf(ground - top - 6, 390))

func cards() -> void:
	for i in q.cards.size():
		var b := Btn.make(card_rect(i), "", "", Art.CREAM, choose.bind(i))
		b.draw_more = draw_card.bind(i)
		b.picked = chosen == i
		box.add_child(b)

# ---------------------------------------------------------------- right and wrong
func tell(s: String, secs := 3.0) -> void:
	msg = s
	msg_t = secs

func right(line: String, text: String, secs := 2.4) -> void:
	stage = "pause"
	anim = 0
	wait = secs
	tell(text, 9.0)
	Sound.play("plus")
	Sound.say([line])
	Save.earn(1)
	if beast: shots.append({t = 0.0, from = Vector2(size.x / 2, ground - 160), back = false})
	note(true)

func wrong(line: String, text: String) -> void:
	slips += 1
	Sound.play("bump")
	Sound.say([line])
	tell(text)
	note(false)
	# The first miss brings a short reminder of the idea. After that, just the quick word.
	var id := Tip.for_round(q, stage == "ask")
	var now := round_i
	var slow: float = {share = 0.8 if stage == "ask" else 2.0, fold = 2.6, line = 2.4, heavier = 1.8}.get(q.kind, 1.1)
	Tip.after(self, id, slow, func(): return stage in ["play", "ask"] and round_i == now, Tip.shows_answer(id, {a = asked, b = cuts} if q.kind == "share" else q))

## Each round counts once in the practice notes: right only when the first try was right.
func note(ok: bool) -> void:
	if not fresh: return
	fresh = false
	Save.note(fact(), ok)

func fact() -> String:
	match q.kind:
		"share", "fair": return "equal parts"
		"find": return q.want if q.want != "" else "%d sides" % q.sides
		"fill": return "fitting shapes"
		"fold": return "folding"
		"line", "mirror": return "matching halves"
		"compare", "sizes": return "comparing fractions"
		"add": return "adding fractions"
		"sub": return "taking away fractions"
	return "%d/%d" % [q.a, q.b]

func next() -> void:
	if round_i + 1 < rounds.size():
		begin(round_i + 1)
		Sound.say(ask_lines())
	else: win()

func win() -> void:
	stage = "win"
	wait = 0
	anim = 0
	clear_box()
	var stars := 3 if slips == 0 else (2 if slips < 3 else 1)
	Save.add_stars(mode_id(), level, stars)
	Sound.play("win")
	Sound.say(["win%d" % (rng.randi() % 4)] + Battle.ending(self))
	if not Art.calm():
		for i in 90: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})
	get_tree().create_timer(3.0).timeout.connect(finish.bind(stars))

func finish(stars: int) -> void:
	if Battle.follows(self, mode_id(), stars): return
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 190), stars, to_map, func(): main.open(mode_id(), {level = level, salt = salt + 1}), func():
		if level % 6: main.open(mode_id(), {level = level + 1})
		else: to_map())

# ---------------------------------------------------------------- share
func cut_more(by: int) -> void:
	if stage != "play": return
	cuts = clampi(cuts + by, 1, 8)
	Sound.play("knock", 0.8 + cuts * 0.06)
	anim = 0

func share() -> void:
	if stage != "play": return
	if cuts == 1:
		wrong("notfair", "Cut it into parts first.")
		return
	stage = "deal"
	anim = 0
	dealt = 0
	clear_box()

func fair_share() -> bool:
	return cuts >= q.n and cuts % int(q.n) == 0

func dealt_all() -> void:
	if fair_share():
		if q.name and FracKit.DENS.has(cuts):
			stage = "ask"
			anim = 0
			# Usually about more than one part: 2 of the 5 parts are two fifths
			asked = 1 if cuts == 2 or rng.randf() < 0.15 else rng.randi_range(2, cuts - 1)
			share_picks = FracKit.fractions_near(asked, cuts, rng)
			tell("Fair shares!", 2.5)
			Sound.play("plus")
			Sound.say(["shared", ask_line()])
			controls()
		else: right("shared", "Fair! Everyone gets %d." % (cuts / int(q.n)) if cuts > q.n else "Fair! Everyone gets the same.")
	else:
		var none: int = q.n - cuts
		wrong("notfair", ("%d %s no part." % [none, "friend has" if none == 1 else "friends have"]) if none > 0 else "Some friends got more.")
		stage = "back"
		anim = 0

func friend_at(i: int) -> Vector2:
	var gap := minf(150, (size.x - 420) / q.n)
	return Vector2(size.x / 2 + (i - (q.n - 1) / 2.0) * gap, ground)

func food_at() -> Vector2:
	return Vector2(size.x / 2, 292 if Geo.round_food(q.food) else 270)

func food_r() -> float:
	return 118.0 if Geo.round_food(q.food) else 130.0

func choose_fraction(i: int) -> void:
	var f: Array = offered[i]
	if q.kind == "share":
		if stage != "ask": return
		if f == [asked, cuts]: right("fn_%d_%d" % [asked, cuts], "%d of %d equal parts: %s" % [asked, cuts, say_fraction(asked, cuts)])
		else: wrong("nameno", "%d outlined parts out of %d." % [asked, cuts])
		return
	if q.kind in ["add", "sub"]:
		if stage != "play": return
		var sum := "%d/%d %s %d/%d = %d/%d" % [q.a, q.b, "+" if q.kind == "add" else "\u2212", q.c, q.b, q.n, q.b]
		if f == [q.n, q.b]:
			clear_box()
			right("fwhole" if q.n == q.b else "fn_%d_%d" % [q.n, q.b], sum + (", one whole!" if q.n == q.b else ""), 3.6)
		elif f[1] != q.b: wrong("samebottom", "The parts are still %s." % (FracKit.ONE[q.b] + "s"))
		else: wrong("countparts", "Count the parts again.")
		return
	if q.kind != "name" or stage != "play": return
	if f == [q.a, q.b]: right("fn_%d_%d" % [q.a, q.b], "%d of %d equal parts: %s" % [q.a, q.b, say_fraction(q.a, q.b)])
	else: wrong("nameno", "%d equal parts. %d colored." % [q.b, q.a])

# ---------------------------------------------------------------- picking a card
func choose(i: int) -> void:
	if q.kind == "fold":
		answer_fold(i)
		return
	if stage != "play" or anim < 0.3: return
	chosen = i
	anim = 0
	var ok: bool = i == q.right
	match q.kind:
		"fair":
			if ok: right("shared", "%d equal parts!" % q.n)
			else: wrong("unequal", "Those parts are not the same size.")
		"line":
			if ok: right("lineyes", "They match!", 3.0)
			else: wrong("lineno", "Those halves do not match.")
		"mirror":
			if ok: right("lineyes", "Both sides match!", 3.0)
			else: wrong("openno", "Both sides have to match.")
		"sizes":
			var x: Array = q.cards[0]
			var z: Array = q.cards[1]
			if ok and i == 2: right("samesize", "%d/%d and %d/%d are the same size!" % [x[0], x[1], z[0], z[1]], 3.4)
			elif ok:
				var best: Array = q.cards[i]
				var low: Array = q.cards[1 - i]
				right("fn_%d_%d" % best, "%d/%d is more than %d/%d" % [best[0], best[1], low[0], low[1]], 3.0)
			else: wrong("cmplook", "Look where the color ends.")
		"compare":
			var a: Array = q.cards[q.right]
			var b: Array = q.cards[1 - q.right]
			if ok: right("fn_%d_%d" % a, "%d/%d is more than %d/%d" % [a[0], a[1], b[0], b[1]])
			else: wrong("cmpsame" if q.same else "cmpparts", "Look at how much is colored.")

# ---------------------------------------------------------------- fold
func fold() -> void:
	if stage != "play" or fold_t >= 0: return
	fold_t = 0
	Sound.play("tap", 0.8)
	clear_box()

func answer_fold(i: int) -> void:
	if stage != "ask": return
	chosen = i
	stage = "open"
	open_t = 0
	counting = 0
	clear_box()
	Sound.play("tap")

## The folded sheet after n folds: how wide and how tall it is.
func folded(n: int) -> Vector2:
	var s := Vector2(300, 300)
	for k in n:
		if (k % 2 == 0) == bool(q.down): s.y /= 2
		else: s.x /= 2
	return s

# ---------------------------------------------------------------- color
func check_color() -> void:
	if stage != "play": return
	var n := on.count(true)
	if n * int(q.b) == int(q.a) * int(q.parts):
		right("fn_%d_%d" % [q.a, q.b], "%d of %d is %s" % [n, q.parts, say_fraction(q.a, q.b)])
		clear_box()
	else: wrong("colorno", "%d of %d is not %s yet." % [n, q.parts, say_fraction(q.a, q.b)] if n else "Tap the parts to color them.")

func model_at() -> Array:
	return [mid + Vector2(40.0 if beast else 0.0, 22), minf(170, (ground - 190) / 2) if q.food == "circle" else minf(200, (size.x - 340) / 3.3)]

# ---------------------------------------------------------------- find
func item_at(i: int) -> Vector2:
	var gap := minf(230, (size.x - 260) / 4)
	return Vector2(size.x / 2 + (40.0 if beast else 0.0) + (i % 4 - 1.5) * gap, lerpf(266, ground - 88, i / 4) + (12 if i % 2 else -6))

func tap_item(i: int) -> void:
	if stage != "play" or got[i] > 0: return
	var it: Dictionary = q.items[i]
	if it.ok:
		got[i] = 0.01
		Sound.play("coin", 1.0 + 0.1 * got.count(0.0))
		var left := 0
		for k in q.items.size(): if q.items[k].ok and got[k] == 0: left += 1
		if left == 0: right("found", "You found them all!")
	else:
		q.items[i].shake = 1.0
		var sort := FracKit.name_of(it.shape)
		var said: String = "it_" + sort if ResourceLoader.exists("res://voice/it_%s.mp3" % sort) else "lineno"
		if it.shape == "half": said = "it_half"
		var sides: int = FracKit.SIDES.get(it.shape, 1)
		wrong(said, "That is a half circle." if it.shape == "half" else "That is %s %s: %s." % ["an" if sort == "oval" else "a", sort, "no straight sides" if sides == 0 else "%d sides" % sides])

# ---------------------------------------------------------------- fill
func scale_up() -> float:
	return (ground - 206) / 100.0

func sheet() -> Vector2:
	return Vector2(size.x / 2 - scale_up() * 50, 192)

func slot_shape(b: Array) -> PackedVector2Array:
	return Geo.shape(b[0], sheet() + Vector2(b[1], b[2]) * scale_up(), Vector2(b[3], b[4]) * scale_up(), deg_to_rad(b[5]))

func pieces() -> Array:
	return FracKit.PICTURES[q.picture].bits

func tray_at(i: int) -> Vector2:
	var n: int = q.tray.size()
	return Vector2(size.x / 2 + (i - (n - 1) / 2.0) * minf(128, (size.x - 60) / n), size.y - 74)

func tray_scale(i: int) -> float:
	var e: Array = q.tray[i]
	return clampf(scale_up() * 0.52, 34.0 / minf(e[1], e[2]), 96.0 / maxf(e[1], e[2])) if 34.0 / minf(e[1], e[2]) < 96.0 / maxf(e[1], e[2]) else 96.0 / maxf(e[1], e[2])

func fits(e: Array, b: Array) -> bool:
	return e[0] == b[0] and is_equal_approx(e[1], b[3]) and is_equal_approx(e[2], b[4]) and e[3] == b[5]

func place_piece(i: int, from: Vector2) -> void:
	if stage != "play" or not fly.is_empty() or used[i]: return
	var b: Array = pieces()[filled]
	var e: Array = q.tray[i]
	if fits(e, b):
		used[i] = true
		fly = {i = i, from = from, t = 0.0, b = b, k = tray_scale(i)}
		Sound.play("jump", 1.2)
	else: wrong("fillno", "That one does not fit.")

# ---------------------------------------------------------------- touch
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		else: up(e.position)
	elif e is InputEventMouseMotion and not held.is_empty(): held.p = e.position

func down(p: Vector2) -> void:
	press = p
	if beast and beast.touches(p, 0, beast_at, 200):
		beast.tickle()
		return
	if stage != "play": return
	match q.kind:
		"find": for i in q.items.size(): if item_at(i).distance_to(p) < 82: tap_item(i)
		"fill": for i in q.tray.size():
			if not used[i] and Rect2(tray_at(i) - Vector2(62, 66), Vector2(124, 132)).has_point(p):
				held = {i = i, p = p}
				return
		"color":
			var m := model_at()
			var w := FracKit.even(q.parts)
			for i in int(q.parts): if Geometry2D.is_point_in_polygon(p, Geo.part(q.food, m[0], m[1], w, i)): toggle(i)

func toggle(i: int) -> void:
	if stage != "play" or i >= on.size(): return
	on[i] = not on[i]
	Sound.play("tap", 1.2 if on[i] else 0.9)

func up(p: Vector2) -> void:
	if held.is_empty(): return
	var h := held
	held = {}
	if p.distance_to(press) < 24: place_piece(h.i, tray_at(h.i))
	elif p.y < ground: place_piece(h.i, p)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	var i: int = e.keycode - KEY_1
	if e.keycode in [KEY_ENTER, KEY_SPACE]:
		match q.kind:
			"share": share()
			"fold": fold()
			"color": check_color()
	if q.kind == "share" and stage == "play" and e.keycode in [KEY_LEFT, KEY_RIGHT]: cut_more(1 if e.keycode == KEY_RIGHT else -1)
	if i < 0 or i > 8: return
	match q.kind:
		"fair", "line", "mirror", "compare": if i < q.cards.size(): choose(i)
		"sizes": if i < (3 if q.tie else 2): choose(i)
		"fold": if i < 3: choose(i)
		"name", "share", "add", "sub": if i < offered.size() and (stage == "ask" or q.kind in ["name", "add", "sub"]): choose_fraction(i)
		"find": if i < q.items.size(): tap_item(i)
		"fill": if i < q.tray.size(): place_piece(i, tray_at(i))
		"color": toggle(i)

# ---------------------------------------------------------------- time
func _process(d: float) -> void:
	t += d
	anim += d
	msg_t = maxf(0, msg_t - d)
	if beast:
		beast.tick(d)
		for i in range(shots.size() - 1, -1, -1):
			var s: Dictionary = shots[i]
			s.t += d * 1.7
			if s.t >= 1 and not s.back:
				s.back = true
				beast.bonk(1.1, 1, false)
			if s.t > 1.9: shots.remove_at(i)
	match stage:
		"deal":
			if anim > 0.34 * (dealt + 1) and dealt < cuts:
				dealt += 1
				Sound.play("knock", 0.9 + dealt * 0.07)
			if dealt >= cuts and anim > 0.34 * cuts + 0.7: dealt_all()
		"back":
			if anim > 1.9:
				stage = "play"
				dealt = 0
				anim = 0
				controls()
		"open":
			open_t += d / 0.55
			var steps: int = q.n
			if open_t >= steps:
				var after := (open_t - steps) * 0.55
				var n := mini(q.parts, int(after / (0.3 if q.parts > 4 else 0.42)))
				if n > counting:
					counting = n
					Sound.play("coin", 0.9 + n * 0.06)
				if counting >= q.parts and after > (0.3 if q.parts > 4 else 0.42) * q.parts + 0.4:
					if chosen == q.right: right("w_%d" % q.parts, "%d folds make %d equal parts" % [q.n, q.parts] if q.n > 1 else "1 fold makes 2 equal parts")
					else:
						wrong("foldno", "Count them: %d equal parts." % q.parts)
						stage = "shut"
						anim = 0
		"shut":
			if anim > 2.4:
				stage = "ask"
				open_t = -1
				counting = 0
				chosen = -1
				controls()
		"pause":
			wait -= d
			if wait <= 0: next()
		"win": wait += d
	if fold_t >= 0:
		fold_t += d / 0.6
		if fold_t >= 1:
			fold_t = -1
			folds += 1
			Sound.play("thud", 1.3)
			if folds >= q.n:
				stage = "ask"
				Sound.say(["foldask"])
			controls()
	if not fly.is_empty():
		fly.t += d * 2.6
		if fly.t >= 1:
			fly = {}
			filled += 1
			Sound.play("knock", 0.9 + filled * 0.08)
			if filled >= pieces().size(): right("filldone", "You made a %s!" % ("ice cream" if q.picture == "cone" else q.picture), 3.0)
	if q.kind == "find":
		for i in got.size():
			if got[i] > 0: got[i] = minf(1, got[i] + d * 3)
			if q.items[i].get("shake", 0.0) > 0: q.items[i].shake = maxf(0, q.items[i].shake - d * 1.8)
	for x in bits:
		x.v.y += 900 * d
		x.p += x.v * d
	if box: for b in box.get_children(): b.queue_redraw()
	queue_redraw()

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	Art.scenery(self, size, level * 260.0, place, ground)
	var happy := stage == "win"
	if beast: beast.paint(self, beast_at, 0.0, 200)
	if pictured(): call("draw_" + q.kind)
	for s in shots:
		var top := Vector2(beast.area(beast_at, 200).get_center().x, beast.area(beast_at, 200).position.y)
		var p: Vector2 = (s.from as Vector2).lerp(top, s.t) - Vector2(0, sin(s.t * PI) * 170) if not s.back else top + Vector2(-70 * (s.t - 1), -260 * (s.t - 1) + 900 * (s.t - 1) * (s.t - 1))
		Geo.cut(self, Geo.shape("star", p, Vector2(62, 62), s.t * 9), Color("e9b23b"))
	if happy:
		var hop := 0.0 if Art.calm() else absf(sin(wait * 6)) * 40
		Art.shadow(self, Vector2(size.x / 2, ground + 4), 140 - hop)
		Art.runner(self, "num", rounds.size(), Vector2(size.x / 2, ground - hop), 150, t * 5, hop > 6, true)
	head()
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

func head() -> void:
	var s := words()
	var sz := int(46 * minf(Art.big(), 1.12))
	var room := size.x - 270 - 64 - rounds.size() * 44
	while sz > 24 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - 64: sz -= 2
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 64
	var c := Vector2(clampf(size.x / 2, 262 + w / 2, size.x - 60 - rounds.size() * 44 - w / 2), 67)
	Art.panel(self, Rect2(c.x - w / 2, 26, w, 82), Art.CREAM)
	Art.text(self, s, c, sz, Art.INK)
	for i in rounds.size(): Art.star(self, Vector2(size.x - 60 - (rounds.size() - 1 - i) * 44, 62), 18, i < round_i or i == round_i and stage in ["pause", "win"])
	if msg_t > 0: Art.text(self, msg, Vector2(size.x / 2, 146), 36, Art.INK, 16)

func draw_share() -> void:
	var c := food_at()
	var r := food_r()
	var round_one := Geo.round_food(q.food)
	# The plate steps aside once the parts are on their way
	var here_now := 1.0
	if stage == "deal": here_now = 1.0 - clampf((anim - 0.34 * cuts) / 0.4, 0, 1)
	elif stage in ["ask", "pause", "win"]: here_now = 0.0
	elif stage == "back": here_now = clampf((anim - 1.4) / 0.4, 0, 1)
	if round_one: draw_texture_rect(Art.pic("plate"), Rect2(c - Vector2(r, r) * 1.3, Vector2(r, r) * 2.64), false, Color(1, 1, 1, here_now))
	elif here_now > 0.5: Art.panel(self, Rect2(c - Vector2(r * 1.8, r * 0.78), Vector2(r * 3.6, r * 1.56)), Color("e8d9b5"))
	var happy: bool = stage in ["ask", "pause"] and fair_share()
	for i in q.friends.size():
		var p := friend_at(i)
		var hop := absf(sin(t * 6 + i)) * 16 if happy and not Art.calm() else 0.0
		Art.shadow(self, p + Vector2(0, 4), 96)
		Art.buddy(self, p - Vector2(0, hop), q.friends[i], 104, sin(t * 2 + i) * 0.03)
		# A small plate for each friend
		if stage in ["back"] and cuts < q.n and i >= cuts: Art.text(self, "?", p - Vector2(0, 122), 44, Art.INK, 16)
	var w := FracKit.even(cuts)
	for i in cuts:
		var f := 0.0
		if stage in ["deal", "ask", "pause", "win", "back"]:
			f = clampf((anim - i * 0.34) / 0.34, 0, 1) if stage == "deal" else 1.0
			if stage == "back": f = 1.0 - clampf((anim - 1.4) / 0.4, 0, 1)
		var home := c + Geo.away(q.food, w, i) * r * 0.05
		var mine: int = i / q.n
		var count: int = cuts / int(q.n) + int(i % int(q.n) < cuts % int(q.n))
		var spot := friend_at(i % int(q.n)) - Vector2(0, 128) + Vector2((mine - (count - 1) / 2.0) * (56.0 if round_one else food_r() * 1.65 / cuts + 10), 0)
		var here := Geo.part(q.food, Vector2.ZERO, r, w, i)
		var m := Geo.middle(here)
		var k := lerpf(1.0, 0.62 if round_one else 0.5, f)
		var at := (home + m).lerp(spot, f * f * (3 - 2 * f)) - Vector2(0, sin(f * PI) * 40)
		var p2 := PackedVector2Array()
		for v in here: p2.append(at + (v - m) * k)
		var s := Geo.food_size(q.food, r) * k
		# The parts in the question are outlined and counted. The rest turn gray but stay easy to count.
		var about: bool = q.name and stage in ["ask", "pause"]
		Geo.cut(self, p2, Color.WHITE if not about or i < asked else Color(0.66, 0.66, 0.68), 5, q.food, Rect2(at - m * k - s / 2, s))
		if about and i < asked:
			Geo.edge(self, p2, Color("fbf3e0"), 9)
			Geo.edge(self, p2, Color("2f5d8a"), 5)
			Art.text(self, str(i + 1), at - Vector2(0, 62), 30, Art.INK, 16)
	if stage == "play":
		var tag := Rect2(size.x / 2 - 224, size.y - 116, 134, 82)
		Art.panel(self, tag, Art.CREAM)
		Art.text(self, str(cuts), tag.get_center() - Vector2(0, 12), 44, Color("7a3e5d"))
		Art.text(self, "part" if cuts == 1 else "parts", tag.get_center() + Vector2(0, 24), 22, Art.INK)

func draw_find() -> void:
	var a := item_at(0)
	var b := item_at(7)
	Art.panel(self, Rect2(a.x - 118, 176, b.x - a.x + 236, ground - 176 - 8), Color("e8d9b5"))
	for i in q.items.size():
		var it: Dictionary = q.items[i]
		var p := item_at(i)
		var f: float = got[i]
		p.x += sin(t * 40) * 9 * it.get("shake", 0.0) * (0.3 if Art.calm() else 1.0)
		if f > 0: Art.halo(self, p, 92 * f)
		Geo.cut(self, Geo.shape(it.shape, p, it.size * (1 + 0.1 * sin(f * PI)), it.turn + (sin(t * 5) * 0.06 if f >= 1 and not Art.calm() else 0.0)), Color(it.tint), 5)
		if f > 0:
			draw_polyline(PackedVector2Array([p + Vector2(34, 34), p + Vector2(46, 48), p + Vector2(70, 18)]), Color("4e7f4b"), 13, true)

func draw_fill() -> void:
	var k := scale_up()
	var o := sheet()
	Art.panel(self, Rect2(o - Vector2(46, 18), Vector2(100 * k + 92, 100 * k + 26)), Art.CREAM)
	var done: bool = filled >= pieces().size()
	var hop := absf(sin(anim * 7)) * 12 if done and stage != "play" and not Art.calm() else 0.0
	var all: Array = pieces()
	for i in range(filled, all.size()): Geo.cut(self, slot_shape(all[i]), Color("cfc3a8"), 0)
	for i in filled:
		var p := slot_shape(all[i])
		if hop > 0: for j in p.size(): p[j].y -= hop
		Geo.cut(self, p, Color(all[i][6]), 4)
	if stage == "play" and filled < all.size() and fly.is_empty():
		var glow := slot_shape(all[filled])
		Geo.cut(self, glow, Color("cfc3a8"), 0)
		Geo.cut(self, glow, Color("f6d68a") if Art.calm() else Color("f6d68a").lerp(Color("e9b23b"), 0.5 + 0.5 * sin(t * 5)), 0)
		Geo.edge(self, glow, Color("c4472d"), 5)
	if done:
		var e: Array = FracKit.PICTURES[q.picture].eyes
		for s in ([-1, 1] if e[2] else [0]): draw_texture_rect(Art.pic("eye_happy"), Rect2(o + Vector2(e[0] + s * e[2], e[1]) * k - Vector2(24, 24 + hop), Vector2(48, 48)), false)
	if stage in ["play"]: for i in q.tray.size():
		var c := tray_at(i)
		Art.panel(self, Rect2(c - Vector2(56, 60), Vector2(112, 118)), Color(1, 1, 1, 0.45))
		if used[i]: continue
		var s := tray_scale(i)
		var at: Vector2 = held.p if held.get("i", -1) == i else c
		var e: Array = q.tray[i]
		Geo.cut(self, Geo.shape(e[0], at, Vector2(e[1], e[2]) * (s if held.get("i", -1) != i or at.distance_to(press) < 24 else k), deg_to_rad(e[3])), Color(e[4]), 4)
	if not fly.is_empty():
		var f: float = clampf(fly.t, 0, 1)
		var b: Array = fly.b
		var to := o + Vector2(b[1], b[2]) * k
		Geo.cut(self, Geo.shape(b[0], (fly.from as Vector2).lerp(to, f) - Vector2(0, sin(f * PI) * 60), Vector2(b[3], b[4]) * lerpf(fly.k, k, f), deg_to_rad(b[5])), Color(q.tray[fly.i][4]).lerp(Color(b[6]), f), 6)

func draw_fold() -> void:
	var c := mid + Vector2(40.0 if beast else 0.0, 20)
	Art.panel(self, Rect2(c - Vector2(230, 176), Vector2(460, 352)), Color("e8d9b5"))
	var tint := Color(q.tint)
	var flat := Vector2(300, 300)
	if stage in ["open", "shut", "pause", "win"] and q.n > 0:
		var steps: int = q.n
		if open_t < steps and stage == "open":
			# Unfold the last fold first
			var k := steps - 1 - int(open_t)
			sheet_fold(c, k, 1.0 - fposmod(open_t, 1.0), tint)
			return
		var cols := 1
		var rows := 1
		for k in steps:
			if (k % 2 == 0) == bool(q.down): rows *= 2
			else: cols *= 2
		var s := flat / Vector2(cols, rows)
		for i in cols * rows:
			var at := c - flat / 2 + Vector2(i % cols, i / cols) * s
			var p := PackedVector2Array([at, at + Vector2(s.x, 0), at + s, at + Vector2(0, s.y)])
			var lit: bool = i < counting or stage != "open"
			Geo.cut(self, p, tint.lightened(0.25 if (i % cols + i / cols) % 2 else 0.0) if lit else tint.lightened(0.5), 4 if i == 0 else 0)
			if lit: Art.text(self, str(i + 1), at + s / 2, int(minf(s.x, s.y) * 0.5), Art.INK)
		for x in range(1, cols): Geo.dashes(self, c + Vector2(x * s.x - flat.x / 2, -flat.y / 2), c + Vector2(x * s.x - flat.x / 2, flat.y / 2), Art.INK, 4)
		for y in range(1, rows): Geo.dashes(self, c + Vector2(-flat.x / 2, y * s.y - flat.y / 2), c + Vector2(flat.x / 2, y * s.y - flat.y / 2), Art.INK, 4)
		return
	sheet_fold(c, folds, maxf(0, fold_t), tint)
	if stage == "play": for i in int(q.n): draw_colored_polygon(Art.snipped(c + Vector2((i - (q.n - 1) / 2.0) * 34, 158), 10, 9), Color("4e7f4b") if i < folds else Art.CREAM)

## The sheet after k folds, with the next fold f of the way over. It stays in the middle of the mat.
func sheet_fold(c: Vector2, k: int, f: float, tint: Color) -> void:
	var s := folded(k)
	var flips: bool = (k % 2 == 0) == bool(q.down)
	var u := Vector2(1, 0) if flips else Vector2(0, 1)
	var n := Vector2(-u.y, u.x)
	var half_size := absf(s.dot(n)) / 2
	var o := c + n * half_size * 0.5 * f * f
	if f <= 0:
		Geo.cut(self, PackedVector2Array([c - s / 2, c + Vector2(s.x, -s.y) / 2, c + s / 2, c + Vector2(-s.x, s.y) / 2]), tint, 4 + k * 2)
		if stage == "play" and k < q.n: Geo.dashes(self, c - u * s / 2, c + u * s / 2, Art.INK, 4)
		return
	var wide := u * s.dot(u) / 2
	var base := PackedVector2Array([o - wide, o + wide, o + wide - n * half_size, o - wide - n * half_size])
	Geo.cut(self, base, tint, 4 + k * 2)
	var reach := n * half_size * cos(PI * f)
	var lift := Vector2(0, -sin(PI * f) * 26)
	Geo.cut(self, PackedVector2Array([o - wide, o + wide, o + wide + reach + lift, o - wide + reach + lift]), tint.lightened(0.12) if f < 0.5 else tint.darkened(0.14), 6)

func draw_name() -> void:
	var m := model_at()
	var list: Array = []
	for i in int(q.b): list.append(posmod(i - int(q.from), int(q.b)) < q.a)
	mat(m)
	Geo.model(self, q.food, m[0], m[1], list)
	if stage == "pause" or fresh == false: number_parts(m, q.b)

func draw_add() -> void:
	var cx := size.x / 2 + (50.0 if beast else 0.0)
	Art.panel(self, Rect2(cx - 440, 178, 880, ground - 186), Color("e8d9b5"))
	var won: bool = stage in ["pause", "win"]
	var r := minf(98, (ground - 330) * 0.42) if q.food == "circle" else 104.0
	Geo.sum_scene(self, q, cx, 256, 50, lerpf(340, ground, 0.5) - 4, r, clampf((anim - 0.15) / 1.1, 0.001, 1) if won else 0.0, won)

func draw_sub() -> void:
	draw_add()

func draw_color() -> void:
	var m := model_at()
	mat(m)
	Geo.model(self, q.food, m[0], m[1], on, Color("2a7f7a"))
	if stage == "pause" or fresh == false: number_parts(m, q.parts)

func mat(m: Array) -> void:
	var s := Geo.food_size(q.food, m[1]) + Vector2(60, 50)
	Art.panel(self, Rect2(m[0] - s / 2, s), Color("e8d9b5"))

func number_parts(m: Array, n: int) -> void:
	var w := FracKit.even(n)
	for i in n:
		var p := Geo.part(q.food, m[0], m[1], w, i)
		var c: Vector2 = Geo.middle(p) if q.food != "circle" else m[0] + Geo.away("circle", w, i) * m[1] * 0.66
		Art.text(self, str(i + 1), c, 34, Art.INK)

## One card in fair, line, mirror and compare. Buttons draw these.
func draw_card(b: Btn, c: Vector2, i: int) -> void:
	if i >= q.cards.size(): return
	var me := chosen == i
	var room := Vector2(b.size.x, b.size.y - 7)
	match q.kind:
		"fair":
			var w: Array = q.cards[i]
			var r := minf(room.x * 0.4, room.y * 0.38) if Geo.round_food(q.food) else room.x * 0.236
			if Geo.round_food(q.food): b.draw_texture_rect(Art.pic("plate"), Rect2(c - Vector2(r, r) * 1.22, Vector2(r, r) * 2.48), false)
			var s := Geo.food_size(q.food, r)
			for k in w.size():
				var o := Geo.away(q.food, w, k) * r * 0.05
				Geo.cut(b, Geo.part(q.food, c + o, r, w, k), Color.WHITE, 4, q.food, Rect2(c + o - s / 2, s))
		"line":
			var e: Array = q.cards[i]
			var k := minf(room.x / 262, room.y / 250)
			var s := Vector2(e[1], e[2]) * k
			var o: Vector2 = c + Vector2(e[3], e[4]) * s
			var u := Vector2.from_angle(deg_to_rad(e[5]))
			var tint := Color(["2f5d8a", "c4472d", "4e7f4b", "e07a2f", "7a3e5d"][(level + i) % 5])
			var p := Geo.shape(e[0], c, s)
			var f := 0.0
			if me: f = clampf((anim - 0.1) / 0.7, 0, 1) if i == q.right else sin(clampf(anim / 2.2, 0, 1) * PI)
			if f <= 0: Geo.cut(b, p, tint, 5)
			else:
				var both := Geo.split(p, o, u)
				for x in both[1]: Geo.cut(b, x, tint, 5)
				for x in both[0]:
					var over := PackedVector2Array()
					for v in x: over.append(Geo.swing(v, o, u, f * 0.985))
					Geo.cut(b, over, tint.lightened(0.28), 5)
			Geo.dashes(b, o - u * 134 * k, o + u * 134 * k, Art.INK, 5)
		"mirror":
			var e: Array = q.cards[i]
			var s := minf(room.x * 0.72, room.y * 0.72)
			cut_out(b, c, s, e[0], e[1], 1.0 if not me else clampf(anim / 0.9, 0, 1))
		"sizes":
			# Both bars start at the same place and are the same length, so the colored ends can be compared
			var f: Array = q.cards[i]
			Geo.fraction(b, f[0], f[1], Vector2(76, c.y), minf(64, room.y * 0.36), Art.INK)
			var r := Rect2(150, room.y * 0.17, room.x - 200, room.y * 0.66)
			Geo.strip(b, r, f[0], f[1], Color("e07a2f") if i == 0 else Color("2a7f7a"))
			if stage == "pause" or not fresh:
				for g in q.cards:
					var x: float = r.position.x + r.size.x * g[0] / g[1]
					b.draw_dashed_line(Vector2(x, 6), Vector2(x, room.y - 6), Color("c4472d"), 5, 10)
		"compare":
			var f: Array = q.cards[i]
			var shown: bool = not q.blind or stage == "pause" or not fresh
			if shown:
				var list: Array = []
				for k in int(f[1]): list.append(k < f[0])
				Geo.model(b, q.food, c + Vector2(0, room.y * 0.17), minf(room.x * 0.34, room.y * 0.27) if q.food == "circle" else room.x * 0.26, list)
				Geo.fraction(b, f[0], f[1], c - Vector2(0, room.y * 0.3), 50, Art.INK)
			else: Geo.fraction(b, f[0], f[1], c, 96, Art.INK)

## The folded cut-out, waiting to be opened. The fold is the dashed side.
func draw_mirror() -> void:
	var r := card_rect(0)
	var s := minf(r.size.y * 0.7, 250)
	var c := Vector2(r.position.x - 146, r.get_center().y)
	Art.panel(self, Rect2(c - Vector2(112, r.size.y / 2), Vector2(224, r.size.y - 7)), Color("e8d9b5"))
	var p := PackedVector2Array()
	for v in Geo.half(q.shape): p.append(c + (v - Vector2(0.24, 0)) * s)
	Geo.cut(self, p, Color("b0476a"), 8)
	Geo.dashes(self, c - Vector2(0.24, 0.56) * s, c + Vector2(-0.24, 0.56) * s, Color(Art.INK, 0.6), 4)
	Art.text(self, "Folded", Vector2(c.x, r.position.y + 26), 26, Art.INK)

## What one card says the paper opens into.
func cut_out(b: Btn, c: Vector2, s: float, kind: String, true_one: bool, f: float) -> void:
	var tint := Color("b0476a")
	Art.panel(b, Rect2(c - Vector2(s, s) * 0.56, Vector2(s, s) * 1.12), Color("e8d9b5"))
	if true_one and f >= 1: Geo.cut(b, Geo.shape(kind, c, Vector2(s, s)), tint, 5)
	else:
		var h := Geo.half(kind)
		var wide := 0.0
		for v in h: wide = maxf(wide, v.x)
		for side in 2:
			var p := PackedVector2Array()
			for v in h:
				var x: float = v.x
				if side == 1: x = v.x * -lerpf(-1.0, 1.0, f) if true_one else v.x - wide
				p.append(c + Vector2(x, v.y) * s)
			Geo.cut(b, p, tint, 5)
	Geo.dashes(b, c - Vector2(0, s * 0.56), c + Vector2(0, s * 0.56), Color(Art.INK, 0.6), 4)
