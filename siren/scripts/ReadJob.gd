extends "res://siren/scripts/Mission.gd"
## Reading rescues: balloons to pop, mail to bring, trucks to fill, words to build, a word bus, and little stories.
## Everything on the screen can be tapped to hear it.
const ReadKit = preload("res://siren/scripts/ReadKit.gd")
const KINDS := ["sound", "house", "load", "spell", "ride", "read"]
const ABOUT := {sound = ["ambulance", "Letter Balloons"], house = ["mail_truck", "Word Mail"], load = ["dump_truck", "Sort the Words"], spell = ["crane", "Build a Word"], ride = ["police_car", "Word Bus"], read = ["fire_truck", "Story Time"]}
const LEVELS := ReadKit.LEVELS
const PACK := "read"
const PICK := "rr_pick"
const DONE := "rr_done"
const TINTS := ReadKit.TINTS

# ---------------------------------------------------------------- the 250 words of My Words
static func data() -> Dictionary: return ReadKit.words()
static func key(w: String) -> String: return ReadKit.key(w)
static func every() -> Array:
	var out: Array = []
	for s in data().steps: out += s
	return out + data().nouns.keys()
static func times_read(w: String) -> int: return Save.cfg.get_value("words", key(w), 0)
## A word counts as learned after it was right the first time, twice.
static func knows(w: String) -> bool: return times_read(w) >= 2
static func learned() -> int: return every().filter(knows).size()
static func sure(w: String) -> void: if w in every(): Save.cfg.set_value("words", key(w), mini(9, times_read(w) + 1))

static func level(kind := "sound") -> int: return next_level(PACK, kind)
static func up_next() -> String: return KINDS[int(Save.cfg.get_value("read", "next", 0)) % KINDS.size()]
static func make(kind: String, l := -1, salt := -1) -> Dictionary:
	if l < 0: l = level(kind)
	return fresh_job(PACK, kind, l, ReadKit.rounds(kind, l, salt if salt >= 0 else randi()))
static func done(j: Dictionary) -> void: finish_job(j, KINDS)
func kinds() -> Array: return KINDS

## The words that were read right the first time, without help. Words in a story that was read aloud do not count.
static func learn(r: Dictionary) -> void:
	if r.slips or r.get("helped", false): return
	var list: Array = []
	match r.toy:
		"drive", "spell": list = [r.word]
		"pick": list = [r.answer] if r.get("hidden", false) or not r.get("pics", false) else []
		"sort": if not r.pics: list = r.items.map(func(x): return x.w)
	var once := {}
	for w in list: once[w] = true
	for w in once: sure(w)

static func pieces(s: String) -> Array:
	var out: Array = []
	for w in s.split(" "):
		var bare := w.rstrip(".,?!")
		out.append(bare if bare == "I" else bare.to_lower())
	return out

# ---------------------------------------------------------------- pictures shared with the map and the menu
static func badge(on: CanvasItem, at: Vector2, k: float) -> void:
	for i in 3:
		var p := at + Vector2((i - 1) * 38, -6 if i == 1 else 4) * k
		on.draw_colored_polygon(Art.snipped(p, 27 * k, 14), CREAM)
		Art.text(on, "abc"[i], p, int(44 * k), Color(["c4472d", "2f5d8a", "4e7f4b"][i]))

static func tag(on: CanvasItem, r: Rect2, w: String, px: int, back := CREAM) -> void:
	Art.panel(on, r, back)
	while px > 16 and Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x * 0.9: px -= 1
	Art.text(on, w, r.get_center(), px, INK if back.get_luminance() > 0.5 else CREAM)

static func sample(on: CanvasItem, kind: String, c: Vector2) -> void:
	match kind:
		"sound": for i in 3: balloon(on, c + Vector2((i - 1) * 54, [6, -26, 10][i]), 30, "bat"[i], Color(["c4472d", "e9b23b", "2f5d8a"][i]), 0.0)
		"house": house(on, c, 1.0, "cat", Color("8fc0c4"))
		"load": for i in 3: crate(on, Rect2(c + [Vector2(-74, 6), Vector2(2, 6), Vector2(-36, -52)][i], Vector2(72, 54)), ["cat", "hat", "bat"][i], 30)
		"spell": for i in 3: tag(on, Rect2(c + Vector2(-78 + i * 52, [-6, -26, -6][i]), Vector2(48, 60)), "dog"[i], 40, [CREAM, CREAM, Color("f6d68a")][i])
		"ride":
			tag(on, Rect2(c + Vector2(-74, -56), Vector2(148, 52)), "hot", 34)
			tag(on, Rect2(c + Vector2(-74, 8), Vector2(148, 52)), "cold", 34, Color("8fc0c4"))
		"read":
			Fam.fit(on, picture("read"), c + Vector2(0, 6), Vector2(130, 120))

## What to do, across the top while driving.
static func banner(m) -> void:
	badge(m.ui, Vector2(452, 60), 0.8)
	var j: Dictionary = m.math
	if j.kind != "house":
		m.label(ABOUT[j.kind][1], 506, 76, 376, 32)
		return
	# The first ones show the word. Later it has to be found by ear, and shows after a miss.
	m.label("Find  " + j.word if shows(j) else "Which word?", 500, 78, 300, 38)

static func shows(j: Dictionary) -> bool:
	return j.level < 1 or j.rounds[j.at].slips > 0 or not Save.on("voice")

static func call_out(j: Dictionary) -> Array:
	return j.rounds[j.at].ask if j.kind == "house" else ["rr_call_" + j.kind]

static func not_here(j: Dictionary, n) -> Array:
	return ["rr_that", ReadKit.say(str(n)), ReadKit.where(str(j.word), str(n)), "rr_find", ReadKit.say(j.word)]

static func crate(on: CanvasItem, r: Rect2, w: String, px := 54, c := Color("b98147")) -> void:
	Art.panel(on, r, c)
	for y in 2: on.draw_rect(Rect2(r.position + Vector2(8, 7 + y * (r.size.y - 26)), Vector2(r.size.x - 16, 7)), c.darkened(0.22))
	if w != "":
		var edge := r.size.x * 0.05
		tag(on, Rect2(r.position + Vector2(edge, r.size.y * 0.2), Vector2(r.size.x - edge * 2, r.size.y * 0.56)), w, px)

static func round_done(j: Dictionary) -> void:
	learn(j.rounds[j.at])
	if j.rounds[j.at].slips or not j.rounds[j.at].get("helped", false): Save.note_std([j.rounds[j.at].std], j.rounds[j.at].slips == 0)

func good(lines: Array, secs := 2.6) -> void:
	learn(q)
	super(lines, secs)

func say_word(w: String) -> void:
	if state in ["won", "end"]: return
	idle = 0
	Sound.say([ReadKit.say(w)])

## A little speaker, on things that talk when they are tapped.
func ear(at: Vector2) -> void:
	draw_circle(at, 24, Color("7a3e5d"), true, -1, true)
	for z in [[-11, -5, 6, 10], [-5, -10, 6, 20]]: draw_rect(Rect2(at + Vector2(z[0], z[1]), Vector2(z[2], z[3])), CREAM)
	draw_arc(at + Vector2(3, 0), 11, -0.8, 0.8, 10, CREAM, 3, true)

## An invisible button over a word or a picture, so a tap reads it.
func hear(r: Rect2, act: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.set_meta("quiet", true)
	b.pressed.connect(act)
	add_child(b)

# ---------------------------------------------------------------- balloons with letters
var popped := ""
var pop_t := 0.0
const HUES := ["c4472d", "e9b23b", "2f5d8a", "4e7f4b", "7a3e5d"]

static func balloon(on: CanvasItem, p: Vector2, r: float, w: String, c: Color, sway: float) -> void:
	var foot := p + Vector2(sway * 0.4, r * 2.1)
	on.draw_polyline(PackedVector2Array([p + Vector2(0, r * 1.14), p + Vector2(sway * 0.5 + 4, r * 1.6), foot]), Color("6b6257"), 3, true)
	var pts := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * 1.12 + (r * 0.1 if sin(a) > 0.6 else 0.0)))
	var low := PackedVector2Array()
	for v in pts: low.append(v + Vector2(3, 8))
	on.draw_colored_polygon(low, Color(0.13, 0.09, 0.12, 0.26))
	on.draw_colored_polygon(pts, c)
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, r * 1.08), p + Vector2(-r * 0.16, r * 1.3), p + Vector2(r * 0.16, r * 1.3)]), c.darkened(0.15))
	on.draw_colored_polygon(Art.snipped(p + Vector2(-r * 0.42, -r * 0.5), r * 0.16, 10), Color(1, 1, 1, 0.5))
	Art.text(on, w, p, int(r * (1.15 if w.length() == 1 else 0.86 if w.length() == 2 else 0.66)), CREAM if c.get_luminance() < 0.5 else INK)

func backdrop() -> String: return {sound = "meadow", load = "farm", read = "meadow"}.get(job.kind, "town")

func start_pop() -> void:
	popped = ""
	pop_t = 0

func balloon_at(i: int) -> Vector2:
	var n: int = q.choices.size()
	var left := size.x * (0.44 if q.has("word") else 0.42)
	var room := size.x - left - 40
	var up := 0.0 if Art.calm() else sin(t * 1.3 + i * 1.7) * 12
	var enter_up := pow(maxf(0, 1 - anim * 1.2 + i * 0.12), 2) * 500 if state == "play" and tried.is_empty() else 0.0
	return Vector2(left + (i + 0.5) * room / n, floor_y() * 0.5 + 40 + (i % 2) * 74 + up + enter_up)

func balloon_r() -> float: return minf(84, (size.x * 0.56 - 40) / q.choices.size() * 0.46)

func build_pop() -> void:
	if q.has("word") and state in ["play", "busy"]: hear(Rect2(40, 160, size.x * 0.36, 300), say_word.bind(q.word))
	if state != "play": return
	for i in q.choices.size():
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.size = Vector2.ONE * balloon_r() * 2.2
		b.set_meta("quiet", true)
		b.pressed.connect(pop.bind(q.choices[i]))
		add_child(b)
		btns["pop%d" % i] = b
	move_pop(0)

func move_pop(d: float) -> void:
	pop_t += d
	for i in q.choices.size(): if btns.has("pop%d" % i) and is_instance_valid(btns["pop%d" % i]): btns["pop%d" % i].position = balloon_at(i) - Vector2.ONE * balloon_r() * 1.1

func pop(c: String) -> void:
	if not ready_now() or tried.has(c): return
	var i: int = q.choices.find(c)
	if c == q.answer:
		popped = c
		pop_t = 0
		Sound.play("pop", 0.8)
		burst(balloon_at(i), 22, [HUES[i % 5]], 1.1)
		var to := slot_at() if q.has("word") else Vector2(size.x * 0.21, 330)
		toss(func(p, _k): Art.text(self, c, p, 90, RED, 14), balloon_at(i), to, 0.6)
		good(q.won, 3.0)
		return
	Sound.play("squeak")
	# What this balloon says, and then the word once more, to compare
	var says := ["bb_says", "sd_" + c] if q.has("word") and Reader.have("sd_" + c) and c != "x" else []
	bad(c, ["rr_thats"] + letters(c) + says + ([ReadKit.say(q.word)] if q.has("word") else ["rs2_little", "lt_" + q.answer]))

## Letter teams are spelled out: s, h.
func letters(c: String) -> Array:
	var out: Array = []
	for x in c: out.append("lt_" + x)
	return out

func slot_at() -> Vector2:
	return Vector2(slot_x, floor_y() - 74)
var slot_x := 0.0

func draw_pop() -> void:
	var cx := size.x * 0.21
	if q.has("word"):
		Art.panel(self, Rect2(cx - 180, 164, 360, 296), CREAM)
		pin(q.word, Vector2(cx, 312), 240 + (0.0 if state != "won" or Art.calm() else absf(sin(anim * 6)) * 24))
		ear(Vector2(cx + 146, 200))
		# The word, with a gap for the letters that are asked for
		var parts := [q.before, q.gap, q.after]
		var px := 92
		var wide := func() -> float:
			var w := 0.0
			for s in parts: w += Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			return w
		while px > 40 and wide.call() > 380: px -= 2
		var x: float = cx - wide.call() / 2 - 14
		var y := floor_y() - 74
		Art.panel(self, Rect2(x - 26, y - 62, wide.call() + 80, 124), CREAM)
		for i in 3:
			if parts[i] == "": continue
			var w := Art.font.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if i == 1:
				w = maxf(w, 46)
				slot_x = x + w / 2 + 4
				draw_rect(Rect2(x + 4, y + px * 0.42, w, 9), RED)
				if state in ["won", "end"] and pop_t > 0.55: Art.text(self, parts[i], Vector2(x + w / 2 + 4, y), px, RED)
				w += 8
			else: Art.text(self, parts[i], Vector2(x + w / 2, y), px, INK)
			x += w
	else:
		Art.panel(self, Rect2(cx - 150, 180, 300, 320), GREEN if state in ["won", "end"] else CREAM)
		Art.text(self, q.big, Vector2(cx - (70 if state in ["won", "end"] else 0), 336), 210, CREAM if state in ["won", "end"] else INK)
		if state in ["won", "end"]: Art.text(self, q.answer, Vector2(cx + 78, 346), 170, CREAM)
	for i in q.choices.size():
		var c: String = q.choices[i]
		if c == popped: continue
		var sway := 0.0 if Art.calm() else sin(t * 1.7 + i) * 16
		balloon(self, balloon_at(i) - Vector2(0, (anim * 380 if state in ["won", "end"] and popped != "" else 0.0)), balloon_r(), c, Color(HUES[i % 5]) if not tried.has(c) else Color("b9ae98"), sway)
	if state == "play" and idle > (4.0 if q.slips else 9.0): hand(balloon_at(q.choices.find(q.answer)) - Vector2(0, balloon_r()))

# ---------------------------------------------------------------- crates that belong, or do not
var aboard: Array = []
var leave := 0.0
var shake := {}

func start_belong() -> void:
	aboard = []
	leave = 0
	shake = {}

func item_at(i: int) -> Rect2:
	var n: int = q.items.size()
	var w := minf(210, (size.x - 60) / n - 14)
	return Rect2(size.x / 2 + (i - n / 2.0) * (w + 14) + 7, size.y - 186, w, 168)

func build_belong() -> void:
	if q.get("sign_pic", false): hear(Rect2(size.x / 2 - 420, 150, 220, 200), say_word.bind(q.sign))
	if state not in ["play", "busy"]: return
	for i in q.items.size():
		var w: String = q.items[i]
		if aboard.has(w): continue
		var b := add("item%d" % i, item_at(i), "", "", Color("b9ae98") if tried.has(w) else Color("c99a55"), board.bind(w))
		b.set_meta("quiet", true)
		b.draw_more = func(on: Btn, c: Vector2):
			Fam.fit(on, picture(w), c, on.size - Vector2(34, 34), Color.WHITE if not tried.has(w) else Color(1, 1, 1, 0.5))

func board(w: String) -> void:
	if not ready_now() or tried.has(w): return
	var i: int = q.items.find(w)
	if not q.good.has(w):
		Sound.play("squeak")
		bad(w, [ReadKit.say(w)] + q.no)
		return
	aboard.append(w)
	var k := aboard.size() - 1
	Sound.play("whoosh", 1.2)
	Sound.say([ReadKit.say(w)])
	build()
	toss(func(p, _z): pin(w, p, 110), item_at(i).get_center(), seat(k), 0.6, func():
		Sound.play("thud", 1.2)
		burst(seat(k), 6, ["c99a55"], 0.5))
	if aboard.size() == q.good.size(): good(q.won, 3.4)

func ride_x() -> float: return size.x / 2 + 110 + pow(leave, 2) * size.x

func seat(k: int) -> Vector2:
	return Vector2(ride_x() + (-150 + k * 120 if q.get("bus", false) else -110 + k * 120), floor_y() - (188 if q.get("bus", false) else 214))

func move_belong(d: float) -> void:
	if state in ["won", "end"] and anim > 1.5: leave = minf(1, leave + d * 0.7)

func draw_belong() -> void:
	var gy := floor_y() - 24
	if q.get("sign_pic", false):
		Art.panel(self, Rect2(size.x / 2 - 440, 156, 230, 220), CREAM)
		pin(q.sign, Vector2(size.x / 2 - 325, 266), 180)
		ear(Vector2(size.x / 2 - 236, 184))
	else: card(Rect2(size.x / 2 - 520, 200, 300, 120), q.sign.left(1).to_upper() + q.sign.substr(1), 48)
	var x := ride_x()
	if q.get("bus", false):
		for i in 2: draw_colored_polygon(Art.snipped(Vector2(x - 140 + i * 290, gy - 18), 44, 18), INK)
		Art.panel(self, Rect2(x - 250, gy - 248, 520, 214), GOLD)
		draw_rect(Rect2(x - 226, gy - 226, 400, 124), Color("cfe3e2"))
		draw_rect(Rect2(x + 190, gy - 220, 60, 150), Color("8fc0c4"))
	else: vehicle("dump_truck", Vector2(x, gy), 440)
	for k in aboard.size():
		if k >= aboard.size() - tosses.size(): continue
		pin(aboard[k], seat(k) - Vector2(0, 0.0 if Art.calm() or state == "play" else absf(sin(t * 7 + k)) * 12), 110)
	for i in q.good.size(): Art.star(self, Vector2(size.x / 2 - 360 + i * 60, 414), 24, i < aboard.size())
	if state == "play" and idle > (4.0 if q.slips else 9.0):
		for w in q.good: if not aboard.has(w): return hand(item_at(q.items.find(w)).position + Vector2(item_at(0).size.x / 2, 6))

# ---------------------------------------------------------------- one truck for each kind
var line: Array = []         # who is waiting
var bins: Array = []         # words in each truck

func start_sort() -> void:
	line = q.items.duplicate()
	bins = q.signs.map(func(_s): return [])
	leave = 0

func bin_x(i: int) -> float: return size.x / 2 + (i - (q.signs.size() - 1) / 2.0) * bin_w() + pow(leave, 2) * size.x * (1 if i else -1)
func bin_w() -> float: return minf(430, (size.x - 40) / q.signs.size())

func build_sort() -> void:
	if state in ["play", "busy"]:
		if line.size(): hear(front_box(), func(): say_word(line[0].w) if line.size() else null)
		for i in q.signs.size():
			var s: String = q.signs[i]
			var b := add("bin%d" % i, Rect2(size.x / 2 + (i - (q.signs.size() - 1) / 2.0) * bin_w() - bin_w() / 2 + 10, size.y - 142, bin_w() - 20, 124), "", "", Color([RED, BLUE, GREEN][i]), put.bind(i))
			b.set_meta("read", s.trim_prefix("-"))
			b.draw_more = func(on: Btn, c: Vector2):
				if q.get("sign_pics", false):
					Fam.fit(on, picture(s), c - Vector2(90, 0), Vector2(96, 96))
					Art.text(on, s, c + Vector2(66, 0), 54, CREAM)
				elif q.get("beats", false):
					for k in int(s): on.draw_colored_polygon(Art.snipped(c + Vector2((k - (int(s) - 1) / 2.0) * 56 + 40, 0), 22, 14), GOLD)
					Art.text(on, s, c - Vector2(100, 0), 64, CREAM)
				else: Art.text(on, s, c, 60 if s.length() < 6 else 42, CREAM)

func front_box() -> Rect2:
	return Rect2(size.x / 2 - 170, 156, 340, 176)

func put(i: int) -> void:
	if not ready_now() or line.is_empty(): return
	var it: Dictionary = line[0]
	if it.to != i:
		Sound.play("squeak")
		bad(null, [ReadKit.say(it.w)] + q.no, "", 0.7)
		return
	line.pop_front()
	bins[i].append(it.w)
	Sound.play("whoosh", 1.2)
	var to := in_bin(i, bins[i].size() - 1)
	toss(func(p, k): crate(self, Rect2(p - Vector2(80, 45) * (1.2 - k * 0.2), Vector2(160, 90) * (1.2 - k * 0.2)), it.w, 40), front_box().get_center(), to.get_center(), 0.5, func(): Sound.play("thud", 1.1))
	if line.is_empty(): good(q.won, 3.0)
	else:
		build()
		Sound.say([ReadKit.say(line[0].w)])

func in_bin(i: int, k: int) -> Rect2:
	var w := minf(132, bin_w() / 3.1)
	return Rect2(bin_x(i) - w * 1.1 + (k % 2) * (w + 6), floor_y() - 178 - (k / 2) * 66 - (24 if q.signs.size() < 3 else 0), w, 62)

func say_ask() -> void:
	if q.toy == "sort" and line.size(): Sound.say(q.ask + [ReadKit.say(line[0].w)])
	elif q.toy == "read" and q.has("question"):
		page = 0
		telling = true
		Sound.say([q.says[0]])
	else: super()

func move_sort(d: float) -> void: move_belong(d)

func draw_sort() -> void:
	var gy := floor_y() + 4
	for i in q.signs.size():
		vehicle("dump_truck", Vector2(bin_x(i), gy), minf(370, bin_w() - 20), i == 0 and q.signs.size() == 2)
		for k in bins[i].size():
			if k == bins[i].size() - 1 and tosses.size(): continue
			crate(self, in_bin(i, k), bins[i][k], 32)
	if line.size() and state != "won":
		var r := front_box()
		var w: String = line[0].w
		var pic: bool = q.pics and picture(w) != null
		Art.panel(self, r, Color("c99a55"))
		if pic:
			pin(w, r.get_center() - Vector2(0, 14 if q.get("words_too", false) else 0), 124 if q.get("words_too", false) else 150)
			if q.get("words_too", false): Art.text(self, w, Vector2(r.get_center().x, r.end.y - 24), 36, INK, 10)
		else: card(r.grow(-20), w, 84)
		ear(Vector2(r.end.x - 26, r.position.y + 26))
		for i in range(1, mini(line.size(), 4)): crate(self, Rect2(r.position.x - 40 - i * 104, r.position.y + 80, 94, 72), "", 20)
		if state == "play": help("bin%d" % line[0].to)

# ---------------------------------------------------------------- the crane
var placed: Array = []       # which tiles are up
var swapped := false

func start_spell() -> void:
	placed = []
	swapped = false

func build_spell() -> void:
	if state not in ["play", "busy"]: return
	hear(Rect2(size.x / 2 - 200, 150, 400, 170), say_word.bind(q.word))
	var n: int = q.tray.size()
	var w := minf(190 if job.level == 5 else 140, (size.x - 80) / n - 14)
	for i in n:
		if i in placed: continue
		var b := add("tile%d" % i, Rect2(size.x / 2 - n * (w + 14) / 2 + i * (w + 14) + 7, size.y - 150, w, 134), "", q.tray[i], Color("b9ae98") if tried.has(i) else Color("f6d68a"), lift.bind(i), 88 if q.tray[i].length() < 3 else 60)
		while b.size_px > 26 and Art.font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > w - 20: b.size_px -= 2
		b.set_meta("quiet", true)

func slot_box(i: int) -> Rect2:
	var n: int = q.parts.size()
	var w := minf(230 if job.level == 5 else 150, (size.x - 200) / n - 12)
	return Rect2(size.x / 2 - n * (w + 12) / 2 + i * (w + 12) + 6, floor_y() - 196, w, 156)

func lift(i: int) -> void:
	if not ready_now(): return
	var c: String = q.tray[i]
	var at: int = q.at if q.has("from") else placed.size()
	if c != q.parts[at]:
		tried[i] = true
		bad(null, (["rr_thats"] + tile_name(c) if c.length() < 3 else []) + (["rr_need"] + tile_name(q.parts[at]) if q.slips and c.length() < 3 else ["rr_build" if not q.has("from") else "rs2_listen", ReadKit.say(q.word)]))
		tried.erase(i)
		return
	placed.append(i)
	Sound.play("thud")
	var from := Vector2(btns["tile%d" % i].position.x + 60, size.y - 90)
	toss(func(p, _k):
		draw_line(Vector2(p.x, 120), p, Color("59606e"), 5)
		card(Rect2(p - Vector2(60, 60), Vector2(120, 120)), c, 88, Color("f6d68a")), from, slot_box(at).get_center(), 0.45)
	idle = 0
	if q.has("from") or placed.size() == q.parts.size():
		swapped = true
		good(tile_name(c) + q.won if c.length() < 3 else q.won, 3.4)
	else:
		build()
		Sound.say(tile_name(c))

func tile_name(c: String) -> Array:
	if c.length() > 2: return []
	return letters(c)

func draw_spell() -> void:
	var gy := floor_y()
	vehicle("crane", Vector2(size.x / 2 - minf(size.x * 0.38, 500), gy + 16), 270)
	var r := Rect2(size.x / 2 - 150, 156, 300, 170)
	if state in ["won", "end"] and q.pic:
		Art.panel(self, r, CREAM)
		pin(q.word, r.get_center() - Vector2(0, 0.0 if Art.calm() else absf(sin(anim * 5)) * 12), 150)
	elif q.pic and not q.has("from"):
		Art.panel(self, r, CREAM)
		pin(q.word, r.get_center(), 146)
		ear(Vector2(r.end.x - 28, r.position.y + 30))
	else:
		Art.panel(self, r, CREAM)
		ear(r.get_center() - Vector2(0, 24))
		Art.text(self, "Tap to hear it", r.get_center() + Vector2(0, 42), 30, INK)
	for i in q.parts.size():
		var b := slot_box(i)
		var full: bool = i < placed.size() if not q.has("from") else (i != q.at or swapped)
		if i == (q.at if q.has("from") else placed.size() - 1) and tosses.size(): full = false
		if full: card(b, q.parts[i], 116 if q.parts[i].length() < 3 else 74, GREEN if state in ["won", "end"] else Color("f6d68a"))
		else:
			var here: bool = i == q.at if q.has("from") else i == placed.size()
			draw_rect(b, CREAM if here else Color("d9c89c"))
			draw_rect(b, Color("b98147"), false, 7 if here else 3)
			if q.has("from") and not swapped: Art.text(self, q.from[i], b.get_center(), 116, Color(0.77, 0.28, 0.18, 0.45))
			elif q.ghost or here and q.slips: Art.text(self, q.parts[i], b.get_center(), 116 if q.parts[i].length() < 3 else 74, Color(0.16, 0.14, 0.13, 0.24))
	if state == "play":
		var want: String = q.parts[q.at if q.has("from") else placed.size()]
		for i in q.tray.size(): if not i in placed and q.tray[i] == want: return help("tile%d" % i)

# ---------------------------------------------------------------- pick the one that fits
func start_pick() -> void: pass

func build_pick() -> void:
	if state not in ["play", "busy"]: return
	hear(Rect2(size.x / 2 - 400, 150, 800, floor_y() - 180), func(): if state == "play": hint_word())
	if q.get("pics", false):
		for i in q.choices.size():
			var w: String = q.choices[i]
			var wide := minf(250, (size.x - 60) / 3 - 14)
			var b := add("pick%d" % i, Rect2(size.x / 2 + (i - 1.5) * (wide + 14) + 7, size.y - 200, wide, 184), "", "", Color("cbbfa6") if tried.has(w) else CREAM, choose.bind(w))
			b.set_meta("quiet", true)
			b.draw_more = func(on: Btn, c: Vector2): Fam.fit(on, picture(w), c, on.size - Vector2(40, 34), Color.WHITE if not tried.has(w) else Color(1, 1, 1, 0.5))
	else:
		row(q.choices, choose, 330)
		for i in q.choices.size(): btns["pick%d" % i].set_meta("quiet", true)

## Hearing the word would give it away while it has to be read, so then the voice only asks again.
func hint_word() -> void:
	idle = 0
	if q.get("hidden", false) and q.slips == 0: Sound.say(["rs2_sound_it"])
	elif q.prompt.has("text") and not " " in q.prompt.text: say_word(q.prompt.text)
	else: say_ask()

func choose(w: String) -> void:
	if not ready_now(): return
	if w == q.answer: good(q.won, 3.0)
	elif q.get("hidden", false): bad(w, ["rr_this", ReadKit.say(w), ReadKit.where(q.answer, w)], {wr_first = "Look at the first letter.", wr_last = "Look at the end of the word.", wr_mid = "Look at the middle."}[ReadKit.where(q.answer, w)], 1.2)
	else: bad(w, ["rr_that" if not q.get("pics", false) else "rr_this", ReadKit.say(w), "rs2_again"])

func draw_pick() -> void:
	var gy := floor_y()
	var c := Vector2(size.x / 2, (gy + 130) / 2 - (20 if q.get("pics", false) else 0))
	# The word bus carries the question on its side
	var r := Rect2(c.x - 380, c.y - 116, 760, 232)
	var x := pow(maxf(0, 1 - anim * 1.3), 2) * -size.x if state == "play" and tried.is_empty() else 0.0
	if state == "end": x = pow(anim, 2) * 700
	r.position.x += x
	for i in 2: draw_colored_polygon(Art.snipped(Vector2(r.position.x + 150 + i * 460, r.end.y + 8), 46, 18), INK)
	Art.panel(self, r, GOLD)
	draw_rect(Rect2(r.end.x - 74, r.position.y + 24, 56, 120), Color("8fc0c4"))
	var inner := Rect2(r.position + Vector2(24, 24), Vector2(646, 170))
	Art.panel(self, inner, CREAM)
	var won: bool = state in ["won", "end"]
	if q.prompt.has("two") and not won:
		for i in 2:
			var p := inner.position + Vector2(150 + i * 340, 85)
			var w: String = q.prompt.two[i]
			if picture(w) != null and w != "brush":
				pin(w, p - Vector2(0, 20), 112)
				Art.text(self, w, p + Vector2(0, 62), 38, INK)
			else: Art.text(self, w, p, 80, INK)
		Art.text(self, "+", inner.get_center(), 90, RED)
	elif won and picture(q.answer) != null and not (q.prompt.has("text") and not " " in q.prompt.text and not q.get("pics", false)):
		pin(q.answer, inner.position + Vector2(140, 85), 150)
		Art.text(self, q.answer, inner.position + Vector2(400, 85), 84, INK)
	elif won: Art.text(self, "%s, %s" % [q.prompt.text, q.answer] if q.prompt.has("text") and not " " in q.prompt.text else q.answer, inner.get_center(), 78, INK)
	else:
		var s: String = q.prompt.text
		var px := 120 if s.length() < 8 else 76
		if Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x > 610:
			var two := Act.halve(s)
			for i in 2: Art.text(self, two[i], inner.get_center() + Vector2(0, -32 + i * 64), 44, INK)
		else:
			while px > 44 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 610: px -= 2
			Art.text(self, s, inner.get_center(), px, INK)
		ear(Vector2(inner.end.x - 20, inner.position.y + 20))
	if state == "play": help("pick%d" % q.choices.find(q.answer))

# ---------------------------------------------------------------- reading
var spots: Array = []        # every word on the page: {at, say, line, i, px}
var lit := -1
var page := 0                # which sentence is being read out loud
var telling := false

func start_read() -> void:
	lit = -1
	page = 0
	telling = q.has("question")

func build_read() -> void:
	lay_out()
	if state not in ["play", "busy"]: return
	for k in spots.size():
		var s: Dictionary = spots[k]
		hear(s.at.grow_individual(6, 0, 6, 0), func():
			idle = 0
			lit = k
			Sound.say([ReadKit.say(s.say)])
			# Whoever reads alone gets the answers right away
			if telling:
				telling = false
				build.call_deferred())
	if q.has("scenes"):
		for i in 3:
			var w := minf(350, (size.x - 60) / 3 - 14)
			var b := add("pick%d" % i, Rect2(size.x / 2 + (i - 1.5) * (w + 14) + 7, 330, w, size.y - 350), "", "", Color("cbbfa6") if tried.has(i) else CREAM, point.bind(i))
			b.set_meta("quiet", true)
			b.draw_more = func(on: Btn, c: Vector2): scene(on, q.scenes[i], c, on.size - Vector2(40, 40))
		return
	if telling: return
	if q.pics:
		for i in 3:
			var w: String = q.choices[i]
			var b := add("pick%d" % i, Rect2(size.x / 2 + (i - 1.5) * 254 + 7, size.y - 200, 240, 184), "", "", Color("cbbfa6") if tried.has(w) else CREAM, tell_answer.bind(w))
			b.set_meta("quiet", true)
			b.draw_more = func(on: Btn, c: Vector2): Fam.fit(on, picture(w), c, on.size - Vector2(40, 34))
	else:
		row(q.choices, tell_answer, 400, Callable(), 40)
		for i in 3: btns["pick%d" % i].set_meta("quiet", true)

func point(i: int) -> void:
	if not ready_now(): return
	if q.scenes[i] == q.answer: good(q.won, 3.6)
	else: bad(i, ["rr_almost"] + q.says)

func tell_answer(w: String) -> void:
	if not ready_now(): return
	if w == q.answer: good(q.won, 3.4)
	else: bad(w, [q.voices[w] if q.voices.has(w) else ReadKit.say(w), "rs2_lookback"], "Look back at the story.", 1.2)

func move_read(_d: float) -> void:
	# The story is read one sentence at a time, then the question
	if telling and state == "play" and Sound.quiet() and anim > 0.8:
		page += 1
		if page < q.says.size(): Sound.say([q.says[page]])
		else:
			telling = false
			Sound.say([q.ask.back()])
			build()

## Puts every word in its place, as big as fits.
func lay_out() -> void:
	spots.clear()
	var n: int = q.lines.size()
	var room := minf(size.x - 160, 1200)
	var top := 150.0
	var high := (170.0 if q.has("scenes") else (floor_y() - (60 if q.pics else 10) - top)) / n
	var px := int(minf(66, high * 0.62))
	for l in n:
		var words: PackedStringArray = q.lines[l].split(" ")
		var fit_px := px
		var gap := 0.0
		var total := 0.0
		while fit_px > 28:
			gap = fit_px * 0.34
			total = -gap
			for w in words: total += Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fit_px).x + gap
			if total <= room: break
			fit_px -= 1
		var x := size.x / 2 - total / 2
		for i in words.size():
			var w := Art.font.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fit_px).x
			spots.append({at = Rect2(x, top + l * high, w, high), say = words[i], line = l, px = fit_px})
			x += w + gap

## Which word the voice is at, by how long the words are.
func reading() -> int:
	if Sound.voice.playing and Sound.voice.stream and Sound.now in q.says:
		var l: int = q.says.find(Sound.now)
		var mine := range(spots.size()).filter(func(k): return spots[k].line == l)
		var part: float = Sound.voice.get_playback_position() / maxf(0.1, Sound.voice.stream.get_length()) * 1.06 - 0.03
		var all := 0.0
		for k in mine: all += spots[k].say.length() + 1.6
		var run := 0.0
		for k in mine:
			run += (spots[k].say.length() + 1.6) / all
			if part <= run: return k
		return mine.back()
	if lit >= 0 and Sound.voice.playing: return lit
	lit = -1
	return -1

func draw_read() -> void:
	if spots.is_empty(): return
	var a: Rect2 = spots[0].at
	var b: Rect2 = spots.back().at
	var won: bool = state in ["won", "end"]
	var book := Rect2(60, a.position.y - 14, size.x - 120, b.end.y - a.position.y + 26)
	Art.panel(self, book.grow(8), Color("7a3e5d"))
	Art.panel(self, book, CREAM)
	var on := reading()
	for k in spots.size():
		var s: Dictionary = spots[k]
		var mid_at: Vector2 = s.at.get_center()
		if k == on: draw_rect(Rect2(s.at.position.x - 9, mid_at.y - s.px * 0.62, s.at.size.x + 18, s.px * 1.24), GOLD)
		Art.text(self, s.say, mid_at, s.px, INK)
	if q.has("scenes"):
		if won:
			Art.panel(self, Rect2(size.x / 2 - 240, 336, 480, size.y - 356), CREAM)
			scene(self, q.answer, Vector2(size.x / 2, (336 + size.y - 20) / 2), Vector2(420, size.y - 400))
		else:
			for i in 3: if q.scenes[i] == q.answer: help("pick%d" % i)
	elif won:
		if q.pics: pin(q.answer, Vector2(size.x / 2, size.y - 108), 176)
		else: card(Rect2(size.x / 2 - 300, size.y - 130, 600, 104), q.answer, 50, GREEN)
	elif state == "play" and not telling: help("pick%d" % q.choices.find(q.answer))

static func noun(w: String) -> Texture2D:
	return Fam.pic("res://%s.png" % data().nouns.get(w, data().more.get(w, "")))

## One picture that a sentence can be about.
func scene(on: CanvasItem, s: Dictionary, c: Vector2, box: Vector2) -> void:
	if s.has("ball"):
		var r := minf(box.x, box.y) * 0.36
		on.draw_colored_polygon(Art.snipped(c + Vector2(4, 9), r + 5, 40), Color(0.16, 0.14, 0.13, 0.35))
		on.draw_colored_polygon(Art.snipped(c, r + 5, 40), Color("59606e") if s.ball == "white" else Color("fffaf0"))
		on.draw_colored_polygon(Art.snipped(c, r, 40), Color(TINTS[s.ball]))
		on.draw_colored_polygon(Art.snipped(c - Vector2(r, r) * 0.36, r * 0.2, 14), Color(1, 1, 1, 0.45) if s.ball != "white" else Color("d8cfbd"))
		return
	var tx := noun(s.what)
	if s.has("n"):
		var n: int = s.n
		var row := 1 if n == 1 else 2 if n in [2, 4] else 3
		var z := box.x / maxf(row, 1.6)
		for i in n:
			var here := mini(row, n - i / row * row)
			var rows := (n + row - 1) / row
			Fam.fit(on, tx, c + Vector2((i % row - (here - 1) / 2.0) * z, (i / row - (rows - 1) / 2.0) * z * 1.05), Vector2.ONE * (z - 10))
	elif s.has("size"):
		var z := minf(box.x, box.y) * (1.0 if s.size == "big" else 0.3)
		# The ground shows how big it is
		on.draw_rect(Rect2(c + Vector2(-box.x / 2, box.y * 0.47), Vector2(box.x, 8)), Color("6f9a55"))
		Fam.fit(on, tx, c + Vector2(0, box.y * 0.47 - z / 2), Vector2(z, z))
	elif s.has("where"):
		var w := box.x * 0.62
		var h := box.y * 0.36
		var a := minf(box.x, box.y) * 0.5
		match s.where:
			"in":
				on.draw_rect(Rect2(c + Vector2(-w / 2 + 6, -h * 0.1), Vector2(w - 12, h)), Color("6b4430"))
				Fam.fit(on, tx, c + Vector2(0, -h * 0.2), Vector2(a, a))
				crate(on, Rect2(c + Vector2(-w / 2, h * 0.28), Vector2(w, h)), "")
			"on":
				crate(on, Rect2(c + Vector2(-w / 2, h * 0.32), Vector2(w, h)), "")
				Fam.fit(on, tx, c + Vector2(0, h * 0.36 - a / 2), Vector2(a, a))
			"under":
				# The box stands on four legs, like a table
				for x in [-0.44, 0.4]: on.draw_rect(Rect2(c + Vector2(w * x * 1.3, -h * 0.4), Vector2(16, h * 1.8)), Color("6b4430"))
				crate(on, Rect2(c + Vector2(-w * 0.65, -h * 1.3), Vector2(w * 1.3, h)), "")
				Fam.fit(on, tx, c + Vector2(0, h * 1.36 - a / 2), Vector2(a, a))
	else: Fam.fit(on, tx, c, box * 0.92)
