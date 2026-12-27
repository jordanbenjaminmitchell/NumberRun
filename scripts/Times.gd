extends Control
## The times table world. Build equal groups, rows or hops, watch them get counted, then say how many.
## States: build, count, ask, pause, win.
const MINUS := "\u2212"
const TIMES := "\u00d7"
var main
var level := 1
var salt := 0
var q: Dictionary
var kind := ""
var place := ""
var boss := false
var beast: Beast
var beast_at := Vector2.ZERO
var shots: Array = []     # every right answer tosses an egg at the beast
var state := "build"
var a := 1
var b := 1
var n := 1
var slips := 0
var noted := -1
var round_i := 0
var t := 0.0
var wait := 0.0
var lit := 0              # groups counted so far
var msg := ""
var msg_t := 0.0
var answers: Array = []
var box: Control
var bits: Array = []
var pops: Array = []      # little drop-in bounces
var rng := RandomNumberGenerator.new()
var ground := 0.0
# groups
var eggs: Array = []
# array
var rows := 1
var cols := 1
# hops
var size_b := 0
var hops := 0
var frog := 0.0
var from := 0.0
var hop_t := -1.0
# facts
var peek := false

func _ready() -> void:
	rng.randomize()
	q = TimesKit.make(level, salt, Save.shaky())
	kind = q.kind
	place = Levels.world("times", level)
	boss = Levels.boss(level)
	if boss: beast = Beast.make(place)
	Sound.tune(place)
	set_fact(q.a, q.b)
	eggs.resize(a)
	eggs.fill(0)
	if q.ask == "rows": rows = a
	resized.connect(build)
	build()
	Sound.say((["boss"] if boss else []) + [task_line()])
	if kind == "facts": ask()

func set_fact(x: int, y: int) -> void:
	a = x
	b = y
	n = x * y

func task_line() -> String:
	match kind:
		"groups": return "gr_%d_%d" % [a, b]
		"array": return {both = "ar_%d_%d" % [a, b], rows = "rows_%d_%d" % [a, b], any = "any_%d" % n}[q.ask]
		"hops": return "hop_%d" % n
	return "tq_%d_%d" % [a, b]

func task_words() -> String:
	match kind:
		"groups": return "%d groups of %d" % [a, b]
		"array": return {both = "%d rows of %d" % [a, b], rows = "%d carrots in %d rows" % [n, a], any = "%d carrots in rows" % n}[q.ask]
		"hops": return "Hop to %d" % n
	return "%d %s %d = ?" % [a, TIMES, b]

func to_map() -> void:
	if main.tour: main.tour_home()
	else: main.open("map", {mode = "times", page = (level - 1) / 6})

func clear_box() -> void:
	if box: box.queue_free()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

func build() -> void:
	if state == "win": return
	for c in get_children(): c.queue_free()
	box = null
	ground = size.y - 150
	beast_at = Vector2(size.x * (0.1 if kind != "array" else 0.09), ground + 4)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), to_map))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say([task_line()])))
	if state == "build": controls()
	elif state == "ask": show_answers()

func controls() -> void:
	clear_box()
	match kind:
		"groups":
			for i in a:
				var c := basket(i)
				var w := minf(76, c.size.x * 0.42)
				for s in 2:
					box.add_child(Btn.make(Rect2(c.get_center().x + (s - 1) * (w + 6) + 3, ground + 40, w, 84), ["minus", "plus"][s], "", Color("d9692a") if s == 0 else Color("2f5d8a"), change.bind(i, s * 2 - 1)))
		"array":
			var y := ground - 280
			if q.ask != "rows": stepper(Rect2(48, y, 190, 220), "Rows", func(d: int): resize_field(d, 0))
			stepper(Rect2(size.x - 238, y, 190, 220), "In each row", func(d: int): resize_field(0, d))
			box.add_child(Btn.make(Rect2(size.x / 2 - 130, size.y - 120, 260, 98), "check", "Plant", Color("4e7f4b"), plant))
		"hops":
			var many: int = q.cards.size()
			for i in many:
				var v: int = q.cards[i]
				var btn := Btn.make(Rect2(size.x / 2 - many * 120 + i * 240 + 8 - 60, size.y - 122, 224, 100), "jump", "Hop %d" % v, Color("4e7f4b"), hop.bind(v))
				btn.size_px = 38
				btn.modulate.a = 0.45 if size_b and size_b != v else 1.0
				box.add_child(btn)
			box.add_child(Btn.make(Rect2(size.x / 2 + many * 120 + 8 - 52, size.y - 122, 100, 100), "undo", "", Color("d9692a"), restart_hops))

func stepper(r: Rect2, _label: String, act: Callable) -> void:
	for s in 2: box.add_child(Btn.make(Rect2(r.position.x + s * 100, r.end.y - 92, 90, 88), ["minus", "plus"][s], "", Color("d9692a") if s == 0 else Color("2f5d8a"), act.bind(s * 2 - 1)))

# ---------------------------------------------------------------- groups
func basket(i: int) -> Rect2:
	var gap := minf(270, (size.x - 120) / a)
	var w := minf(220, gap - 18)
	return Rect2(size.x / 2 + (i - (a - 1) / 2.0) * gap - w / 2, ground - w * 0.62 + 6, w, w * 0.64)

func egg_at(i: int, k: int) -> Vector2:
	var r := basket(i)
	var per := 4
	var e := r.size.x * 0.21
	var row := k / per
	var here := mini(per, eggs[i] - row * per)
	return Vector2(r.get_center().x + (k % per - (here - 1) / 2.0) * e * 1.04, r.position.y + r.size.y * 0.16 - row * e * 0.86)

func change(i: int, by: int) -> void:
	if state != "build": return
	var was: int = eggs[i]
	eggs[i] = clampi(was + by, 0, 10)
	if eggs[i] == was: return
	if by > 0: pops.append({i = i, k = eggs[i] - 1, t = 0.0})
	Sound.play("knock", 1.0 + eggs[i] * 0.05)
	if eggs.all(func(v): return v == b): count()

# ---------------------------------------------------------------- array
func resize_field(dr: int, dc: int) -> void:
	if state != "build": return
	rows = clampi(rows + dr, 1, 10)
	cols = clampi(cols + dc, 1, 10)
	Sound.play("knock", 0.8 + rows * cols * 0.01)

func field() -> Rect2:
	return Rect2(size.x / 2 - 330, 214, 660, ground - 214 - 14)

func plant() -> void:
	if state != "build": return
	var right: bool = rows * cols == n
	if q.ask != "any": right = right and rows == a
	elif right and rows < 2:
		tell("Use more than one row.")
		Sound.say(["onemore"])
		return
	if right:
		if q.ask == "any": set_fact(rows, cols)
		count()
	else:
		slips += 1
		tell("%d rows of %d makes %d" % [rows, cols, rows * cols])
		Sound.play("bump")
		Sound.say(["notyet"])

# ---------------------------------------------------------------- hops
func hop(v: int) -> void:
	if state != "build" or hop_t >= 0: return
	if size_b and v != size_b: return
	if size_b == 0:
		size_b = v
		controls()
	from = frog
	hops += 1
	hop_t = 0
	Sound.play("jump", 1.1)

func restart_hops() -> void:
	if state != "build": return
	size_b = 0
	hops = 0
	frog = 0
	hop_t = -1
	controls()

func line_max() -> int:
	return n + maxi(4, n / 6)

func on_line(v: float) -> Vector2:
	return Vector2(lerpf(110, size.x - 90, v / line_max()), ground - 34)

# ---------------------------------------------------------------- count, ask, win
func count() -> void:
	state = "count"
	lit = 0
	wait = 0.5
	clear_box()

func groups() -> int:
	return hops if kind == "hops" else a

func each() -> int:
	return size_b if kind == "hops" else b

func ask() -> void:
	state = "ask"
	answers = TimesKit.choices(groups() if kind == "hops" else a, each(), rng)
	show_answers()
	if kind != "facts": Sound.add(["howmany"])

func show_answers() -> void:
	clear_box()
	for i in answers.size():
		var v: int = answers[i]
		var btn := Btn.make(Rect2(size.x / 2 - 288 + i * 196, size.y - 128, 184, 108), "", str(v), Color("2f5d8a"), answer.bind(v))
		btn.size_px = 62
		box.add_child(btn)
	if kind == "facts" and not peek: box.add_child(Btn.make(Rect2(size.x - 48 - 200, size.y - 128, 200, 108), "hint", "Peek", Color("7a3e5d"), func():
		peek = true
		show_answers()))

func answer(v: int) -> void:
	if state != "ask": return
	var x := groups()
	var y := each()
	var right := v == x * y
	# Only the first answer says something about knowing it, and only without a peek
	if noted != round_i and not peek: Save.note(TimesKit.fact(x, y), right)
	noted = round_i
	if not right:
		slips += 1
		Sound.play("bump")
		var why := Why.times(x, y, v)
		tell(why.get("text", "%d is not it. Count again!" % v))
		if not Tip.why(self, why, 0.6, func(): return state in ["count", "ask"]): Sound.say(why.get("lines", ["countagain"]))
		if why.is_empty(): Tip.after(self, "groups", 0.6, func(): return state in ["count", "ask"], Tip.shows_answer("groups", {a = x, b = y}))
		peek = true
		count()
		return
	Save.earn(1)
	Sound.play("plus")
	msg = "%d %s %d = %d" % [x, TIMES, y, v]
	if beast: shots.append({t = 0.0, from = Vector2(size.x / 2, ground - 160), back = false})
	msg_t = 9.0
	clear_box()
	var line := "tm_%d_%d" % [x, y]
	Sound.say([line if ResourceLoader.exists("res://voice/%s.mp3" % line) else "now_%d" % v])
	if kind == "facts" and round_i + 1 < q.rounds.size():
		state = "pause"
		wait = 2.6
	else: win()

func next_round() -> void:
	round_i += 1
	set_fact(q.rounds[round_i][0], q.rounds[round_i][1])
	peek = false
	msg_t = 0
	Sound.say([task_line()])
	ask()

func win() -> void:
	state = "win"
	wait = 0
	var stars := 3 if slips == 0 else (2 if slips < 3 else 1)
	Save.add_stars("times", level, stars)
	var after := Battle.ending(self)
	Sound.play("win")
	if not Art.calm():
		for i in 90: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})
	get_tree().create_timer(3.2).timeout.connect(finish.bind(stars))

	if not after.is_empty(): Sound.add(after)

func finish(stars: int) -> void:
	if Battle.follows(self, "times", stars): return
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 190), stars, to_map, func(): main.open("times", {level = level, salt = salt + 1}), func():
		if level % 6: main.open("times", {level = level + 1})
		else: to_map())

func tell(s: String) -> void:
	msg = s
	msg_t = 3.0

func _process(d: float) -> void:
	t += d
	msg_t = maxf(0, msg_t - d)
	if beast: beast.tick(d)
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s.t += d * 1.7
		if s.t >= 1 and not s.back:
			s.back = true
			beast.bonk(1.1, 1, false)
			Sound.play("knock", 0.8)
		if s.t > 1.9: shots.remove_at(i)
	for i in range(pops.size() - 1, -1, -1):
		pops[i].t += d * 3
		if pops[i].t > 1: pops.remove_at(i)
	if hop_t >= 0:
		hop_t += d * 2.4
		frog = lerpf(from, from + size_b, clampf(hop_t, 0, 1))
		if hop_t >= 1:
			hop_t = -1
			frog = from + size_b
			Sound.play("thud")
			if is_equal_approx(frog, n): count()
			elif frog > n:
				slips += 1
				tell("%d is too far!" % int(frog))
				Sound.play("bump")
				Sound.say(["toofar"])
				state = "pause"
				wait = 1.7
	match state:
		"count":
			wait -= d
			if wait <= 0:
				if lit < groups():
					lit += 1
					var sofar := lit * each()
					Sound.play("coin", 0.9 + lit * 0.06)
					Sound.say(["w_%d" % sofar] if sofar < 100 else ["w_1", "w_hundred"])
					wait = 1.0
				else: ask()
		"pause":
			wait -= d
			if wait <= 0:
				if kind == "hops":
					state = "build"
					restart_hops()
				else: next_round()
		"win": wait += d
	for x in bits:
		x.v.y += 900 * d
		x.p += x.v * d
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if beast and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and beast.touches(e.position, 0, beast_at, 200):
		beast.tickle()
		return
	if state == "build" and kind == "groups" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in a: if basket(i).grow_individual(4, 60, 4, 4).has_point(e.position): change(i, 1)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	var i: int = e.keycode - KEY_1
	if i < 0 or i > 8: return
	if state == "ask" and i < answers.size(): answer(answers[i])
	elif state == "build" and kind == "groups" and i < a: change(i, 1)
	elif state == "build" and kind == "hops" and i < q.cards.size(): hop(q.cards[i])

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	Art.scenery(self, size, level * 260.0, place, ground)
	var happy := state == "win"
	if beast: beast.paint(self, beast_at, maxf(0, wait - 1.6) if happy else 0.0, 200)
	call("draw_" + kind)
	if boss and happy and not Battle.fights(self): Art.buddy(self, Vector2(size.x * 0.21, ground - absf(sin(wait * 6)) * 40), place, 92)
	for s in shots:
		var top := Vector2(beast.area(beast_at, 200).get_center().x, beast.area(beast_at, 200).position.y)
		var p: Vector2
		if not s.back: p = (s.from as Vector2).lerp(top, s.t) - Vector2(0, sin(s.t * PI) * 170)
		else: p = top + Vector2(-70 * (s.t - 1), -260 * (s.t - 1) + 900 * (s.t - 1) * (s.t - 1))
		draw_set_transform(p, s.t * 9)
		draw_texture_rect(Art.pic("egg"), Rect2(-26, -32, 52, 60), false)
		draw_set_transform(Vector2.ZERO)
	head()
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

func head() -> void:
	var s := task_words()
	var sz := int(48 * minf(Art.big(), 1.15))
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 64
	Art.panel(self, Rect2(size.x / 2 - w / 2, 26, w, 82), Art.CREAM)
	Art.text(self, s, Vector2(size.x / 2, 67), sz, Art.INK)
	var line := ""
	if msg_t > 0: line = msg
	elif state == "count" or state == "ask" and kind != "facts" or state == "ask" and lit > 0:
		var parts: Array = []
		for i in lit: parts.append(str((i + 1) * each()))
		line = "  ".join(parts) if state == "count" else "%d %s %d = ?" % [groups(), TIMES, each()]
	if line != "": Art.text(self, line, Vector2(size.x / 2, 156), 44, Art.INK, 16)
	if kind == "facts":
		for i in q.rounds.size(): Art.star(self, Vector2(size.x - 70 - i * 44, 62), 18, i < round_i or state in ["pause", "win"] and i == round_i)

func glow(i: int) -> bool:
	return state in ["count", "ask", "win", "pause"] and i < lit

func draw_groups() -> void:
	for i in a:
		var r := basket(i)
		var c := r.get_center()
		if glow(i): Art.halo(self, c - Vector2(0, r.size.y * 0.3), r.size.x * 0.5)
		Art.shadow(self, Vector2(c.x, ground + 5), r.size.x * 1.1)
		var e := r.size.x * 0.25
		for k in range(eggs[i] - 1, -1, -1):
			var p := egg_at(i, k)
			for o in pops: if o.i == i and o.k == k: p.y -= (1 - o.t) * (1 - o.t) * 120
			draw_texture_rect(Art.pic("egg"), Rect2(p - Vector2(e / 2, e * 0.62), Vector2(e, e * 1.146)), false)
		draw_texture_rect(Art.pic("basket"), r.grow_individual(4, 0, 4, 0), false)
		var tag := Rect2(c.x - 34, c.y - 14, 68, 52)
		Art.panel(self, tag, Color("cfe0b4") if eggs[i] == b else Art.CREAM)
		Art.text(self, str(eggs[i]), tag.get_center(), 38, Art.INK)

func grid(r: Rect2, rr: int, cc: int, thing: String, soil: bool) -> void:
	var cell := minf(minf(r.size.x / cc, r.size.y / rr), 92)
	var o := r.get_center() - Vector2(cc, rr) * cell / 2
	for y in rr:
		if glow(y): Art.panel(self, Rect2(o + Vector2(-6, y * cell + 2), Vector2(cc * cell + 12, cell - 4)), Color("f6d68a"))
		for x in cc:
			var c := o + Vector2(x + 0.5, y + 0.5) * cell
			if soil: draw_texture_rect(Art.pic("soil"), Rect2(c - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92), false)
			var h := cell * (0.86 if soil else 0.8)
			var tx := Art.pic(thing)
			var w := h * tx.get_width() / tx.get_height()
			draw_texture_rect(tx, Rect2(c - Vector2(w / 2, h * 0.58 if soil else h / 2), Vector2(w, h)), false)

func draw_array() -> void:
	Art.panel(self, field().grow(12), Color("b98147"))
	grid(field(), rows, cols, "carrot", true)
	var y := ground - 280
	for q2 in [[Rect2(48, y, 190, 122), "Rows", rows], [Rect2(size.x - 238, y, 190, 122), "In each row", cols]]:
		if boss and q2[1] == "Rows" and state != "build": continue
		Art.panel(self, q2[0], Art.CREAM)
		Art.text(self, q2[1], q2[0].position + Vector2(95, 28), 26, Art.INK)
		Art.text(self, str(q2[2]), q2[0].position + Vector2(95, 80), 62, Color("7a3e5d"))

func draw_hops() -> void:
	var m := line_max()
	var strip := Rect2(70, ground - 40, size.x - 130, 74)
	Art.panel(self, strip, Art.CREAM)
	for v in m + 1:
		var p := on_line(v)
		var big := v % 5 == 0
		draw_line(p + Vector2(0, 0), p + Vector2(0, 22 if big else 12), Art.INK, 4 if big else 2.5)
		if v == n or big and absi(v - n) > (1 if m < 40 else 3): Art.text(self, str(v), p + Vector2(0, 46), 26 if v != n else 34, Color("c4472d") if v == n else Art.INK)
	# Every hop leaves an arc, so equal jumps can be seen
	for i in hops:
		var x0 := on_line(i * size_b)
		var x1 := on_line((i + 1) * size_b)
		var f := 1.0 if i < hops - 1 or hop_t < 0 else clampf(hop_t, 0, 1)
		var high := minf(150, (x1.x - x0.x) * 0.55)
		var arc := PackedVector2Array()
		for k in 17:
			var u := k / 16.0 * f
			arc.append(x0.lerp(x1, u) - Vector2(0, 4 * u * (1 - u) * high + 6))
		if arc.size() > 1: draw_polyline(arc, Color("c4472d") if glow(i) else Color("e9b23b"), 9 if glow(i) else 7, true)
		if f >= 1: Art.text(self, "+%d" % size_b, (x0 + x1) / 2 - Vector2(0, high + 34), 28 if x1.x - x0.x > 44 else 18, Art.INK, 16)
	var goal := on_line(n)
	draw_line(goal - Vector2(0, 0), goal - Vector2(0, 170), Color("6f4526"), 8)
	draw_colored_polygon(PackedVector2Array([goal - Vector2(-4, 170), goal + Vector2(72, -146), goal - Vector2(-4, 122)]), Color("c4472d"))
	var u2 := clampf(hop_t, 0, 1) if hop_t >= 0 else 0.0
	var fp := on_line(frog) - Vector2(0, 4 * u2 * (1 - u2) * minf(150, size_b * (size.x - 200) / m * 0.55))
	if state == "win" and not Art.calm(): fp.y -= absf(sin(wait * 6)) * 36
	draw_texture_rect(Art.pic("frog"), Rect2(fp - Vector2(62, 92), Vector2(122, 100)), false)

func draw_facts() -> void:
	var r := Rect2(size.x / 2 - 300, 200, 600, ground - 200 - 24)
	var shown := peek or state in ["count", "pause", "win"]
	Art.panel(self, r, Color("8fb36a") if shown else Color("4e7f4b"))
	if shown: grid(r.grow(-22), a, b, "egg", false)
	else: Art.text(self, "%d %s %d" % [a, TIMES, b], r.get_center(), 150, Art.CREAM)
