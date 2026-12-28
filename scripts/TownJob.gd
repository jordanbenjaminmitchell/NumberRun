extends "res://siren/scripts/Mission.gd"
## A day of work in Our Town: bake, bring the mail, or help at the fire station.
## Every round starts with something to read, and what it says has to be worked out with your hands.
## All the rounds come from data/jobs.json, which tools/town_jobs.py writes.
const PACK := "town"
const KINDS := ["bakery", "post", "fire"]
const FAIR := ["winter", "spring", "summer", "fall"]
const HAT := {bakery = "chef", post = "cap", fire = "fire", winter = "beanie", spring = "flowers", summer = "straw", fall = "cowboy"}
const ASK := {box = "tj_box", post = "tj_post", drive = "tj_drive", stamps = "tj_stamps", climb = "tj_climb", hose = "tj_hose", tale = "tj_tale", snow = "tj_snow", rows = "tj_plant", mix = "tj_mix", coins = "tj_coins", weigh = "tj_weigh"}
const TITLE := {box = "Read it, then fill the box", post = "Who gets this letter?", drive = "Read the way, then drive", stamps = "Put on the stamps", climb = "Where does the ladder go?", hose = "How many hoses?", snow = "Dress the snowman", rows = "Plant the garden", mix = "Fill the pitcher", coins = "Pay with coins", weigh = "Make both sides the same"}
const COLORS := {red = "c4472d", blue = "2f5d8a", green = "4e7f4b", yellow = "e9b23b", pink = "e4848e"}
const PAL := ["meadow", "farm", "ocean", "candy", "snow", "town", "space"]
static var _days := {}
var cells: Array = []        # what can be taken back by tapping it: [rect, what]
var inside: Array = []       # what was put in the box, or the stamps on a letter
var asking := false          # the box is right, and now the question is how many in all
var picks: Array = []
var at := Vector2i.ZERO      # where the truck is
var trail: Array = []
var shown := Vector2.ZERO
var n := 0                   # the floor, or how many hoses
var rise := 0.0
var rise_v := 0.0
var water: Slosh

## Heavy things swing past and settle, they do not stop dead.
func swing(d: float, want: float, pull: float, drag: float) -> void:
	for k in 2:
		rise_v += ((want - rise) * pull - rise_v * drag) * minf(d, 0.05) / 2
		rise += rise_v * minf(d, 0.05) / 2


static func days(kind: String) -> Array:
	if _days.is_empty(): _days = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json"))
	return _days[kind]

## Where to go on: the first day without two stars, and not far below what the child can do on My Path.
static func up_next(kind: String) -> int:
	var c: ConfigFile = Save.cfg
	var from := clampi(int(minf(Way.skill(c, "add"), Way.skill(c, "read")) / 2.3), 0, 5) if Way.started(c) else 0
	for l in range(from, 6): if stars_for(PACK, kind, l) < 2: return l
	return next_level(PACK, kind)

## Three rounds, and other ones the next time.
static func make(kind: String, l: int, from := -1) -> Dictionary:
	var all: Array = days(kind)[l].rounds
	var k := "at_" + star_key(PACK, kind, l)
	if from < 0:
		from = int(Save.cfg.get_value("jobs", k, 0)) % all.size()
		Save.cfg.set_value("jobs", k, (from + 3) % all.size())
		Save.write()
	var rounds: Array = []
	for i in 3:
		var r: Dictionary = all[(from + i) % all.size()].duplicate(true)
		r.std = days(kind)[l].std
		r.slips = 0
		rounds.append(r)
	return fresh_job(PACK, kind, l, rounds)

func kinds() -> Array: return FAIR if job.kind in FAIR else KINDS
func backdrop() -> String: return Season.WORLD.get(job.kind, "town")
func title() -> String:
	if asking: return "How many in all?"
	if q.toy == "tale": return q.ask
	if q.toy == "box" and q.has("wear"): return "Read it, then get it all"
	if q.toy == "box" and q.has("have"): return "How many more go in?"
	if q.get("look", "") == "door": return "Which house is it?"
	if q.get("look", "") == "house": return "Find the house"
	return TITLE[q.toy]

func say_ask() -> void:
	if asking: Sound.say(["tj_total"])
	elif q.toy == "tale": Sound.say(["tj_tale"])
	elif q.has("wear"): Sound.say(["tj_gear"])
	elif q.has("have"): Sound.say(["tj_rest"])
	elif q.has("tens"): Sound.say(["tj_ten"])
	elif q.get("look", "") == "door": Sound.say(["tj_door"])
	else: Sound.say([ASK[q.toy]])

func read_it() -> void:
	idle = 0
	Sound.say([q.say] + ([q.say + "q"] if q.has("ask") else []))

func build() -> void:
	super()
	var r := card_at()
	var b := add("read", Rect2(r.end.x - 92, r.get_center().y - 38, 76, 76), "voice", "", Color("7a3e5d"), read_it)
	b.set_meta("read", q.text)

## A miss reads the words again, out loud this time.
func miss(what: Variant, first: String) -> void:
	bad(what, [first, "tj_again", q.say], "", 0.9)

func pick3(right: int, wrong: Array) -> Array:
	var l := [right]
	for w in wrong + [right + 1, right - 1, right + 2, right + 10]:
		if l.size() < 3 and int(w) >= 0 and not int(w) in l: l.append(int(w))
	l.shuffle()
	return l

# ---------------------------------------------------------------- the place and the people
func place() -> void:
	var gy := floor_y()
	match job.kind:
		"bakery": walls(Color("f6e3c0"), Color("efd4a4"), Color("a8713f"))
		"fire" when q.toy == "box": walls(Color("e9c7b5"), Color("dfb39d"), Color("7b8088"))
		"post" when q.toy == "stamps": walls(Color("d3e2e6"), Color("c2d6db"), Color("8a5a3a"))
		_: return
	draw_rect(Rect2(0, gy - 14, size.x, 18), Color("fbf3e0"))

func walls(a: Color, b: Color, ground: Color) -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), a)
	var x := 0.0
	while x < size.x:
		draw_rect(Rect2(x, 0, 40, size.y), b)
		x += 80
	draw_rect(Rect2(0, floor_y(), size.x, size.y), ground)

func me(foot: Vector2, h := 150.0) -> void:
	Art.shadow(self, foot, h)
	Art.outfit = {hat = HAT[job.kind], face = Save.wearing("face"), back = "", shoes = Save.wearing("shoes"), trail = ""}
	var happy: bool = state in ["won", "end"]
	var up := 0.0 if Art.calm() or not happy else absf(sin(anim * 6)) * 26 * maxf(0, 1 - anim * 0.4)
	Art.runner(self, "num", Save.face(Save.who), foot - Vector2(0, up), h, t * 2, up > 4, happy)
	Art.outfit = {}

func guest(foot: Vector2, h := 150.0) -> void:
	Art.shadow(self, foot, h * 0.8)
	var up := 0.0 if Art.calm() else absf(sin(t * (7 if state in ["won", "end"] else 1.6))) * (16 if state in ["won", "end"] else 4)
	Fam.stand(self, "res://art/buddy_%s.png" % PAL[(job.level * 3 + job.at) % PAL.size()], foot - Vector2(0, up), h)

func card_at() -> Rect2:
	match q.toy:
		"climb": return Rect2(40, 126, size.x / 2 - 110, 190)
		"tale": return Rect2(170, 124, size.x - 340, 226)
	return Rect2(170, 118, size.x - 340, 108)

## The words to read, as big as they fit, and always in the letters children learn to write.
func letter(r: Rect2, back := CREAM) -> void:
	Art.panel(self, r, back)
	var left := 84.0 if q.toy == "post" else 24.0
	var room := r.size.x - 116 - left
	var sz := 46
	var lines: Array = lines_of(q.text, room, sz)
	while (lines.size() * sz * 1.24 > r.size.y - 14 or lines.size() > (4 if r.size.y > 150 else 2)) and sz > 24:
		sz -= 1
		lines = lines_of(q.text, room, sz)
	# Lines of about the same length, so that no word stands alone
	var tight := room
	while lines.size() > 1 and tight > 200 and lines_of(q.text, tight - 12, sz).size() == lines.size(): tight -= 12
	lines = lines_of(q.text, tight, sz)
	var step := sz * 1.24
	var y: float = r.get_center().y - (lines.size() - 1) * step / 2 + sz * 0.34
	for s in lines:
		var w := Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(Art.read, Vector2(r.position.x + left + (room - w) / 2, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, INK)
		y += step

static func lines_of(s: String, room: float, sz: int) -> Array:
	var out: Array = []
	var now := ""
	for w in s.split(" "):
		var more := w if now == "" else now + " " + w
		if now != "" and Art.read.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room:
			out.append(now)
			now = w
		else: now = more
	return out + [now]

## Something from the shelf: a picture, or a cookie with colored icing.
static func thing(on: CanvasItem, w: String, p: Vector2, s: float, tint := Color.WHITE) -> void:
	if COLORS.has(w):
		on.draw_colored_polygon(Art.snipped(p + Vector2(2, 4), s * 0.47, 20), Color(INK, 0.25 * tint.a))
		on.draw_colored_polygon(Art.snipped(p, s * 0.47, 20), Color("c98a45", tint.a))
		on.draw_colored_polygon(Art.snipped(p, s * 0.38, 16), Color(Color(COLORS[w]), tint.a))
		for i in 5: on.draw_circle(p + Vector2.from_angle(i * 1.26 + 0.4) * s * 0.21, s * 0.035, Color(CREAM, tint.a))
		return
	Fam.fit(on, Fam.pic("res://art/hat_fire.png" if w == "hat" else "res://art/e_%s.png" % w), p, Vector2(s, s), tint)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or state != "play" or asking: return
	for c in cells: if c[0].has_point(e.position):
		take_out(c[1])
		return

func take_out(what: Variant) -> void:
	if not ready_now() or not what in inside: return
	inside.remove_at(inside.rfind(what))
	Sound.play("minus")
	build()

# ---------------------------------------------------------------- fill a box
func start_box() -> void:
	inside = []
	cells = []
	asking = false
	if q.has("total"):
		var v: Array = q.want.values()
		picks = pick3(int(q.total), [absi(int(v[0]) - int(v[1])), int(q.total) + 1])

func count_of(w: String) -> int: return inside.count(w) + inside.count("ten") * 10 * int(q.has("tens"))
func most() -> int: return int(q.room) - int(q.have) + 4 if q.has("have") else 20

func build_box() -> void:
	if asking:
		row(picks, answer_total)
		return
	var list: Array = (["ten"] if q.has("tens") else []) + q.shelf
	var wide := minf(168, (size.x - 330) / list.size() - 12)
	var x := (size.x - (list.size() * (wide + 12) + 268)) / 2
	for w in list:
		var b := add("get_" + w, Rect2(x, size.y - 146, wide, 128), "", "", Color("e8d9b5") if not COLORS.has(w) else Color("cfe0dc"), put_in.bind(w))
		b.draw_more = func(on: Btn, c: Vector2):
			if w == "ten": tray_of(on, Rect2(c.x - wide * 0.43, c.y - 36, wide * 0.86, 72), q.shelf[0])
			else: thing(on, w, c, 104)
		b.set_meta("read", "ten" if w == "ten" else {hat = "hat"}.get(w, w))
		x += wide + 12
	add("go", Rect2(x + 10, size.y - 146, 248, 128), "check", "Done", GREEN, check_box, 44)
	btns["go"].disabled = inside.is_empty()

func put_in(w: String) -> void:
	if not ready_now() or asking: return
	if inside.size() >= most():
		Sound.play("bump")
		return
	inside.append(w)
	Sound.play("pop", 0.8 + inside.count(w) * 0.04)
	Sound.say(["n_%d" % (inside.count(w) * (10 if w == "ten" else 1))])
	build()

func check_box() -> void:
	if not ready_now() or asking: return
	var over_by := 0
	var under := 0
	for w in q.shelf:
		var gap: int = count_of(w) - int(q.want.get(w, 0))
		if gap > 0: over_by += gap
		if gap < 0: under -= gap
	if over_by + under == 0:
		if q.has("total"):
			asking = true
			tried = {}
			Sound.play("plus")
			Sound.say(["yes%d" % (job.at % 3), "tj_total"])
			build()
		elif q.toy == "mix": good([q.say], 3.0)
		else: good([q.say] if not q.has("sum") else ["n_%d" % (int(q.want[q.shelf[0]]) + int(q.get("have", 0)))], 3.0)
	else: miss(null, "tj_many" if over_by >= under else "tj_few")

func answer_total(v: int) -> void:
	if not ready_now(): return
	if v == int(q.total): good(["n_%d" % v], 3.0)
	else: bad(v, ["mk_countthem"], "Count all of them.")

func tray_of(on: CanvasItem, r: Rect2, w: String) -> void:
	Art.panel(on, r, Color("b9d0d4"))
	var s := minf(r.size.x / 5.0 * 1.5, r.size.y / 2.1)
	for i in 10: thing(on, w, Vector2(r.position.x + r.size.x * (i % 5 + 0.5) / 5, r.position.y + r.size.y * (i / 5 + 0.5) / 2), s)

func draw_box() -> void:
	place()
	var gy := floor_y()
	letter(card_at())
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var r := Rect2(size.x / 2 - 360, 244, 720, gy - 262)
	Art.panel(self, r, Color("b98a55"))
	var hole := r.grow(-18)
	draw_rect(hole, Color("7a5230"))
	draw_rect(Rect2(hole.position + Vector2(0, 10), hole.size - Vector2(0, 10)), Color("8f6339"))
	cells = []
	if q.has("tens"):
		var tens := inside.count("ten")
		var w := minf(118, hole.size.x / maxi(5, tens) - 6)
		for i in tens:
			var c := Rect2(hole.position.x + 6 + i * (w + 6), hole.position.y + 22, w, 96)
			tray_of(self, c, q.shelf[0])
			cells.append([c, "ten"])
		var ones := inside.size() - tens
		var s := minf(66, (hole.size.x - 8) / 10)
		for i in ones: spot(q.shelf[0], Vector2(hole.position.x + 8 + (i % 10 + 0.5) * s, hole.end.y - (2 - i / 10 if ones > 10 else 1) * s + s * 0.42), s)
	else:
		var have := int(q.get("have", 0))
		var all: Array = []
		for w in q.shelf: for i in inside.count(w): all.append(w)
		var slots := maxi(have + all.size(), int(q.get("room", 0)))
		var few: bool = not q.has("room") and int(q.want.values().reduce(func(a, b): return a + b)) <= 7 and all.size() <= 14
		var wide := 7 if few else 10
		var s := minf(92, hole.size.x / wide)
		var rows := maxi(2, ceili(slots / float(wide)))
		s = minf(s, (hole.size.y - 20) / rows)
		var o := Vector2(hole.get_center().x - s * mini(wide, maxi(5, slots)) / 2.0, hole.get_center().y + 5 - rows * s / 2)
		for i in slots:
			var p := o + Vector2((i % wide + 0.5) * s, (i / wide + 0.5) * s)
			if q.has("have") and i < int(q.room): draw_arc(p, s * 0.42, 0, TAU, 24, Color(CREAM, 0.55), 3, true)
			if i < have: thing(self, q.shelf[0], p, s * 0.92)
			elif i < have + all.size(): spot(all[i - have], p, s)
	if state in ["won", "end"]:
		var v: Array = q.want.values()
		sum_at(q.sum if q.has("sum") else "%d + %d = %d" % [v[0], v[1], q.total] if q.has("total") else "Thank you!", Rect2(size.x / 2 - 300, size.y - 138, 600, 104), GREEN)
	elif state == "play" and not asking and (q.slips or idle > 14):
		for w in q.shelf:
			var gap: int = int(q.want.get(w, 0)) - count_of(w)
			if q.has("tens") and gap >= 10:
				help("get_ten")
				return
			if gap > 0:
				help("get_" + w)
				return
		help("go")
	elif asking and q.slips: help("pick%d" % picks.find(int(q.total)))

func spot(w: String, p: Vector2, s: float) -> void:
	thing(self, w, p, s * 0.92)
	cells.append([Rect2(p - Vector2(s, s) / 2, Vector2(s, s)), w])

# ---------------------------------------------------------------- a story to work out
func start_tale() -> void:
	picks = q.choices.map(func(v): return int(v))
	picks.shuffle()

func build_tale() -> void: row(picks, answer_tale)

func answer_tale(v: int) -> void:
	if not ready_now(): return
	if v == int(q.answer): good(["n_%d" % v], 3.4)
	else:
		var why := Why.steps(q.sum, v)
		if why.is_empty(): miss(v, "tj_no")
		else: bad(v, why.lines + ["tj_again", q.say], why.text, 0.9)

func draw_tale() -> void:
	place()
	var gy := floor_y()
	letter(card_at())
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var c := Vector2(size.x / 2, (card_at().end.y + gy) / 2)
	if state in ["won", "end"]:
		sum_at(q.sum, Rect2(size.x / 2 - 340, c.y - 62, 680, 116), GREEN)
		return
	var tx := Fam.pic("res://art/%s.png" % q.pic)
	if not q.slips:
		Art.shadow(self, Vector2(c.x, gy - 4), 200)
		Fam.fit(self, tx, c + Vector2(0, 4 if Art.calm() else 4 + sin(t * 2) * 3), Vector2(178, 178))
	else:
		# After a miss the sum helps, with the answer left out
		var l: PackedStringArray = q.sum.split(" = ")
		var hid: String = "%s = ?" % l[0] if int(l[1]) == int(q.answer) else q.sum.replace(str(int(q.answer)), "?")
		Fam.fit(self, tx, c - Vector2(320, 0), Vector2(130, 130))
		sum_at(hid, Rect2(size.x / 2 - 230, c.y - 56, 560, 106), GOLD)
		help("pick%d" % picks.find(int(q.answer)))

# ---------------------------------------------------------------- bring a letter to the right house
func start_post() -> void:
	picks = range(4)
	picks.shuffle()

func build_post() -> void:
	var w := minf(250, (size.x - 230) / 4 - 14)
	var x := size.x / 2 + 70 - (w + 14) * 2
	for i in 4:
		var d: Variant = q.doors[picks[i]]
		var b := add("pick%d" % i, Rect2(x + i * (w + 14), 256, w, size.y - 292), "", "", GRAY if tried.has(picks[i]) else GOLD if picks[i] == 0 and q.slips > 1 else Color("bcdcd8"), answer_post.bind(picks[i]))
		b.draw_more = func(on: Btn, c: Vector2): home(on, c, w, d)
		b.set_meta("read", "%s. House %d." % [d[0], int(d[1])] if d is Array else str(int(d)) if not d is Dictionary else str(d.c))

func home(on: Btn, c: Vector2, w: float, d: Variant) -> void:
	var tall := on.size.y - 60
	var foot := c.y + tall / 2
	var col: Color = Color(COLORS[d.c]) if d is Dictionary else [Color("e9b98a"), Color("9cc0cf"), Color("d9a7b0"), Color("a9c79a")][q.doors.find(d)]
	on.draw_rect(Rect2(6, foot - 4, w - 12, 22), Color("7a9a5a"))
	var wall := Rect2(c.x - w * 0.36, foot - tall * 0.7, w * 0.72, tall * 0.7)
	on.draw_rect(Rect2(wall.position + Vector2(5, 7), wall.size), Color(INK, 0.22))
	on.draw_rect(wall, col)
	var top := wall.position.y
	on.draw_colored_polygon(PackedVector2Array([Vector2(c.x - w * 0.43, top + 8), Vector2(c.x, top - tall * 0.25), Vector2(c.x + w * 0.43, top + 8)]), Color("6b3a4c") if not d is Dictionary or d.c != "red" else Color("4a4e5c"))
	if d is Dictionary:
		var many := int(d.w)
		var side := wall.size.x / 3
		var h := minf(side * 0.72, wall.size.y * 0.24)
		for i in many:
			var across := mini(3, many - (i / 3) * 3)
			var p := Vector2(c.x + (i % 3 - (across - 1) / 2.0) * side, top + 34 + h / 2 + (i / 3) * (h + 16))
			on.draw_rect(Rect2(p - Vector2(side * 0.36, h / 2), Vector2(side * 0.72, h)), CREAM)
			on.draw_rect(Rect2(p - Vector2(side * 0.36 - 5, h / 2 - 5), Vector2(side * 0.72 - 10, h - 10)), Color("6aa8ba"))
		on.draw_rect(Rect2(c.x - 22, foot - 70, 44, 70), Color("7a4e2c"))
		on.draw_circle(Vector2(c.x + 12, foot - 34), 4, GOLD)
		if d.has != "": Fam.fit(on, Fam.pic("res://art/e_%s.png" % d.has), Vector2(c.x + w * 0.32, foot - 40), Vector2(86, 96))
		return
	on.draw_rect(Rect2(c.x - 26, foot - 84, 52, 84), Color("7a4e2c"))
	on.draw_circle(Vector2(c.x + 15, foot - 42), 4, GOLD)
	var number := int(d[1]) if d is Array else int(d)
	var plate := Rect2(c.x - 52, top + 14, 104, 66)
	Art.panel(on, plate, CREAM)
	Art.text(on, str(number), plate.get_center(), 50, INK)
	if d is Array:
		var tag := Rect2(c.x - wall.size.x * 0.44, top + 94, wall.size.x * 0.88, 52)
		Art.panel(on, tag, Color("f3e2bd"))
		var ww := Art.read.get_string_size(d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		on.draw_string(Art.read, Vector2(tag.get_center().x - ww / 2, tag.get_center().y + 13), d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 38, INK)
		on.drawn(d[0])

func answer_post(i: int) -> void:
	if not ready_now(): return
	if i == 0:
		var to: Vector2 = btns["pick%d" % picks.find(0)].get_rect().get_center()
		toss(func(p: Vector2, f: float): Fam.fit(self, Fam.pic("res://art/e_mail.png"), p, Vector2.ONE * lerpf(120, 60, f)), Vector2(110, size.y - 200), to, 0.8, func(): Sound.play("ding"))
		good([q.say], 3.2)
	else: miss(i, "tj_no")

func draw_post() -> void:
	letter(card_at(), Color("f3e2bd"))
	var r := card_at()
	# A stamp in the corner, so that it looks like a letter
	Art.panel(self, Rect2(r.position.x + 12, r.position.y + 10, 52, 60), RED)
	Art.star(self, Vector2(r.position.x + 38, r.position.y + 40), 17)
	me(Vector2(104, size.y - 60), 170)
	if state in ["won", "end"]:
		var w := minf(250, (size.x - 230) / 4 - 14)
		var x := size.x / 2 + 70 - (w + 14) * 2
		var c := Rect2(x + picks.find(0) * (w + 14), 256, w, size.y - 292)
		Art.panel(self, c.grow(10), GOLD)
		Art.panel(self, c, Color("bcdcd8"))
		Fam.fit(self, Fam.pic("res://art/e_mailbox.png"), c.get_center() - Vector2(0, 40), Vector2(w * 0.8, 240))
		Art.text(self, "Thank you!", Vector2(c.get_center().x, c.end.y - 60), 40, INK)

# ---------------------------------------------------------------- drive the way it says
const COLS := 7
const ROWS := 4
func start_drive() -> void:
	at = Vector2i.ZERO
	trail = [at]
	shown = Vector2.ZERO

func block() -> float: return minf((size.x - 560) / (COLS - 1), (size.y - 330) / (ROWS - 1))
func corner(p: Vector2) -> Vector2: return Vector2(100 + p.x * block(), size.y - 74 + p.y * block())
func goal_at() -> Vector2i:
	var p := Vector2i.ZERO
	for s in q.steps: p += Vector2i(int(s[0]), int(s[1]))
	return p

func build_drive() -> void:
	var x := corner(Vector2(COLS - 1, 0)).x + 90
	x = maxf(x, size.x - 360)
	var y := size.y - 340.0
	for s in [["up", 1, 0, Vector2i(0, -1), -PI / 2], ["left", 0, 1, Vector2i(-1, 0), PI], ["down", 1, 1, Vector2i(0, 1), PI / 2], ["right", 2, 1, Vector2i(1, 0), 0.0]]:
		var b := add(s[0], Rect2(x + s[1] * 106, y + s[2] * 102, 100, 96), "", "", BLUE, step_to.bind(s[3]))
		b.draw_more = func(on: Btn, c: Vector2):
			var u := Vector2.from_angle(s[4])
			var side := u.orthogonal()
			on.draw_colored_polygon(PackedVector2Array([c + u * 32, c + side * 28, c + side * 11, c - u * 28 + side * 11, c - u * 28 - side * 11, c - side * 11, c - side * 28]), CREAM)
		b.set_meta("read", s[0])
	add("go", Rect2(x, size.y - 124, 312, 104), "check", "Deliver", GREEN, check_drive, 46)
	btns["go"].disabled = at == Vector2i.ZERO

func step_to(d: Vector2i) -> void:
	if not ready_now(): return
	var to := at + d
	if to.x < 0 or to.x >= COLS or to.y > 0 or to.y <= -ROWS:
		Sound.play("bump")
		return
	at = to
	trail.append(at)
	# Counts the blocks out loud for as long as it goes the same way
	var many := 0
	for i in range(trail.size() - 1, 0, -1):
		if trail[i] - trail[i - 1] != d: break
		many += 1
	Sound.play("tap", 1.2)
	Sound.say(["n_%d" % many])
	build()

func move_drive(d: float) -> void: shown = shown.move_toward(Vector2(at), d * 5)

func check_drive() -> void:
	if not ready_now(): return
	if at == goal_at(): good([q.say], 3.2)
	else:
		bad(null, ["tj_start", q.say], "Let's try that again.", 1.4)
		then = func():
			start_drive()
			state = "play"
			build()

func draw_drive() -> void:
	letter(card_at())
	var b := block()
	var a := corner(Vector2(0, -(ROWS - 1)))
	var z := corner(Vector2(COLS - 1, 0))
	Art.panel(self, Rect2(a - Vector2(50, 40), z - a + Vector2(100, 86)), Color("59606e"))
	for x in COLS - 1: for y in ROWS - 1:
		var r := Rect2(corner(Vector2(x, -y - 1)) + Vector2(15, 15), Vector2(b - 30, b - 30))
		Art.panel(self, r, Color("86aa66") if (x + y) % 2 else Color("9dbb75"))
		var what: String = ["tree", "house", "pine", "house", "flower"][(x * 3 + y * 2) % 5]
		if what == "house": house(self, r.get_center() + Vector2(0, 4), minf(0.5, b / 230), "", Color(["f6d68a", "8fc0c4", "e4848e"][(x + y * 2) % 3]))
		else: Fam.fit(self, Fam.pic("res://art/e_%s.png" % {tree = "tree", pine = "pine", flower = "sunflower"}[what]), r.get_center(), r.size * 0.8)
	for x in COLS: draw_dashed_line(corner(Vector2(x, 0)), corner(Vector2(x, -(ROWS - 1))), Color("f3e2bd", 0.6), 3, 12)
	for y in ROWS: draw_dashed_line(corner(Vector2(0, -y)), corner(Vector2(COLS - 1, -y)), Color("f3e2bd", 0.6), 3, 12)
	for p in trail.size() - 1: draw_line(corner(trail[p]), corner(trail[p + 1]), GOLD, 9, true)
	Art.star(self, corner(Vector2.ZERO), 19)
	if state in ["won", "end"]: Fam.fit(self, Fam.pic("res://art/e_mailbox.png"), corner(goal_at()) - Vector2(0, 56), Vector2(84, 84))
	var tx := Fam.pic("res://siren/art/mail_truck.png")
	var way := 1 if trail.size() < 2 or trail[-1].x >= trail[-2].x else -1
	draw_set_transform(corner(shown) + Vector2(0, 8), 0, Vector2(-way, 1))
	var w := minf(b * 0.92, 112)
	draw_texture_rect(tx, Rect2(-w / 2, -w * 0.62, w, w * tx.get_height() / tx.get_width()), false)
	draw_set_transform(Vector2.ZERO)
	if state == "play" and q.slips:
		# Point at the next arrow for as long as the way is right
		var plan: Array = [Vector2i.ZERO]
		for s in q.steps: for i in maxi(absi(int(s[0])), absi(int(s[1]))): plan.append(plan[-1] + Vector2i(signi(int(s[0])), signi(int(s[1]))))
		if plan.slice(0, trail.size()) == trail:
			if plan.size() == trail.size(): help("go")
			else: help({Vector2i(1, 0): "right", Vector2i(-1, 0): "left", Vector2i(0, -1): "up", Vector2i(0, 1): "down"}[plan[trail.size()] - trail[-1]])

# ---------------------------------------------------------------- stamps
func start_stamps() -> void:
	inside = []
	cells = []

func worth() -> int:
	var v := 0
	for s in inside: v += int(s)
	return v

func build_stamps() -> void:
	var list: Array = q.stamps
	var x := (size.x - (list.size() * 142 + 316)) / 2
	for s in list:
		var b := add("get_%d" % int(s), Rect2(x, size.y - 146, 130, 128), "", "", Color("cfe0dc"), stick.bind(int(s)))
		b.draw_more = func(on: Btn, c: Vector2): stamp(on, c, int(s), 1.0)
		b.set_meta("read", "%d cents" % int(s) if int(s) > 1 else "1 cent")
		x += 142
	add("go", Rect2(x + 10, size.y - 146, 296, 128), "check", "Mail it!", GREEN, check_stamps, 42)
	btns["go"].disabled = inside.is_empty()

static func stamp(on: CanvasItem, c: Vector2, v: int, k: float) -> void:
	var col := Color({1: "4e7f4b", 2: "7a3e5d", 5: "2f5d8a", 10: "c4472d"}[v])
	var r := Rect2(c - Vector2(38, 46) * k, Vector2(76, 92) * k)
	on.draw_rect(Rect2(r.position + Vector2(3, 5) * k, r.size), Color(INK, 0.22))
	on.draw_rect(r, CREAM)
	# The little teeth around the edge
	for i in 7:
		for y in [r.position.y, r.end.y]: on.draw_circle(Vector2(r.position.x + r.size.x * (i + 0.5) / 7, y), 4 * k, CREAM)
		for x in [r.position.x, r.end.x]: on.draw_circle(Vector2(x, r.position.y + r.size.y * (i + 0.5) / 7), 4 * k, CREAM)
	on.draw_rect(r.grow(-7 * k), col)
	Art.text(on, "%d\u00a2" % v, c, int(38 * k), CREAM)

func stick(v: int) -> void:
	if not ready_now(): return
	if inside.size() >= 20:
		Sound.play("bump")
		return
	inside.append(v)
	inside.sort()
	inside.reverse()
	Sound.play("thud", 1.4)
	Sound.say(["n_%d" % v])
	build()

func check_stamps() -> void:
	if not ready_now(): return
	if worth() == int(q.goal): good(["n_%d" % int(q.goal)], 3.0)
	else: miss(null, "tj_many" if worth() > int(q.goal) else "tj_few")

func draw_stamps() -> void:
	place()
	var gy := floor_y()
	letter(card_at())
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var r := Rect2(size.x / 2 - 350, 246, 700, gy - 270)
	Art.panel(self, r, Color("f3e2bd"))
	draw_line(r.position + Vector2(16, 14), Vector2(r.get_center().x, r.position.y + r.size.y * 0.42), Color("d8c08d"), 4, true)
	draw_line(Vector2(r.end.x - 16, r.position.y + 14), Vector2(r.get_center().x, r.position.y + r.size.y * 0.42), Color("d8c08d"), 4, true)
	cells = []
	var k := minf(1.0, 2.0 * 7 / maxi(14, inside.size() + 4))
	var cols := int((r.size.x - 40) / (86 * k))
	for i in inside.size():
		var c := r.position + Vector2(20 + (i % cols + 0.5) * 86 * k, 20 + (i / cols + 0.5) * 104 * k)
		stamp(self, c, inside[i], k)
		cells.append([Rect2(c - Vector2(43, 52) * k, Vector2(86, 104) * k), inside[i]])
	if state in ["won", "end"]: sum_at("%s = %d" % [" + ".join(inside.map(func(v): return str(v))), worth()], Rect2(size.x / 2 - 340, size.y - 138, 680, 104), GREEN)
	elif q.slips:
		Art.panel(self, Rect2(r.end.x - 156, r.end.y - 76, 140, 60), RED if worth() > int(q.goal) else BLUE)
		Art.text(self, "%d\u00a2" % worth(), Vector2(r.end.x - 86, r.end.y - 46), 40, CREAM)
		var left := int(q.goal) - worth()
		if left == 0: help("go")
		else: for s in q.stamps: if int(s) <= left:
			help("get_%d" % int(s))
			break

# ---------------------------------------------------------------- raise the ladder
func start_climb() -> void:
	n = int(q.start)
	rise = n

func build_climb() -> void:
	var x := 60.0
	for s in [["down", -1, PI / 2], ["up", 1, -PI / 2]]:
		var b := add(s[0], Rect2(x, size.y - 146, 150, 128), "", "", BLUE if s[1] > 0 else Color("d9692a"), floor_by.bind(s[1]))
		b.draw_more = func(on: Btn, c: Vector2):
			var u := Vector2.from_angle(s[2])
			var side := u.orthogonal()
			on.draw_colored_polygon(PackedVector2Array([c + u * 38, c + side * 34, c + side * 13, c - u * 34 + side * 13, c - u * 34 - side * 13, c - side * 13, c - side * 34]), CREAM)
		b.set_meta("read", s[0])
		x += 162
	add("go", Rect2(x + 10, size.y - 146, 220, 128), "check", "Go!", GREEN, check_climb, 50)

func floor_by(d: int) -> void:
	if not ready_now(): return
	if n + d < 1 or n + d > 10:
		Sound.play("bump")
		return
	n += d
	Sound.play("tap", 0.9 + n * 0.05)
	Sound.say(["n_%d" % n])

func move_climb(d: float) -> void: swing(d, n, 60, 11)

func check_climb() -> void:
	if not ready_now(): return
	if n == int(q.goal): good(["n_%d" % n], 3.2)
	else: miss(null, "tj_no")

func draw_climb() -> void:
	letter(card_at())
	var gy := floor_y()
	var tall := (gy - 128) / 10.0
	var x := size.x - 430
	Art.panel(self, Rect2(x - 12, gy - tall * 10 - 12, 332, tall * 10 + 12), Color("7a3e5d"))
	for i in 10:
		var y: float = gy - (i + 1) * tall
		draw_rect(Rect2(x, y + 2, 308, tall - 4), Color("c9a27a") if i % 2 else Color("d8b48c"))
		Art.text(self, str(i + 1), Vector2(x + 36, y + tall / 2), int(minf(32, tall * 0.74)), INK)
		for w in 3: draw_rect(Rect2(x + 78 + w * 76, y + 7, 60, tall - 14), Color("8fc0c4"))
	if state in ["won", "end"] or q.slips > 1: Fam.fit(self, Fam.pic("res://art/%s.png" % ("e_" + q.pic)), Vector2(x + 184, gy - (int(q.goal) - 0.5) * tall), Vector2(tall, tall) * 1.5)
	var foot := Vector2(x - 250, gy - 50)
	var top := Vector2(x - 2, gy - (rise - 0.5) * tall)
	Art.ladder(self, foot, top, 40, maxi(4, roundi(foot.distance_to(top) / 28)), 10)
	vehicle("fire_truck", Vector2(x - 330, gy + 14), 230)
	me(top + Vector2(-26, 14), 84)
	if state in ["won", "end"]: sum_at("Floor %d!" % n, Rect2(60, size.y - 142, 540, 108), GREEN)
	elif q.slips: help("go" if n == int(q.goal) else "up" if n < int(q.goal) else "down")

# ---------------------------------------------------------------- hoses, one after the other
func start_hose() -> void:
	n = 0
	rise = 0

func build_hose() -> void:
	var x := size.x / 2 - 360
	add("less", Rect2(x, size.y - 146, 130, 128), "", "-", Color("d9692a"), hose_by.bind(-1), 64)
	add("more", Rect2(x + 290, size.y - 146, 130, 128), "plus", "", BLUE, hose_by.bind(1))
	add("go", Rect2(x + 470, size.y - 146, 250, 128), "check", "Go!", GREEN, check_hose, 50)
	btns["go"].disabled = n == 0

func hose_by(d: int) -> void:
	if not ready_now(): return
	if n + d < 0 or n + d > int(q.far) / int(q.each) + 2:
		Sound.play("bump")
		return
	n += d
	Sound.play("pop", 0.8 + n * 0.04)
	if n: Sound.say(["n_%d" % (n * int(q.each))])
	build()

func move_hose(d: float) -> void: swing(d, n, 70, 11)

func check_hose() -> void:
	if not ready_now() or n == 0: return
	if n * int(q.each) == int(q.far): good(["n_%d" % int(q.far), "ui_feet"], 3.2)
	else: miss(null, "tj_many" if n * int(q.each) > int(q.far) else "tj_few")

func draw_hose() -> void:
	letter(card_at())
	var gy := floor_y()
	var from := 270.0
	var ft := (size.x - from - 60) / float(int(q.far) + 2 * int(q.each))
	var y := gy - 34
	draw_rect(Rect2(0, gy - 12, size.x, 60), Color("b9b1a3"))
	vehicle("fire_truck", Vector2(140, gy + 6), 250)
	var fx := from + int(q.far) * ft
	# The burning shed
	draw_rect(Rect2(fx - 6, gy - 150, 130, 144), Color("8a5a3a"))
	draw_colored_polygon(PackedVector2Array([Vector2(fx - 22, gy - 146), Vector2(fx + 59, gy - 214), Vector2(fx + 140, gy - 146)]), Color("6b3a4c"))
	draw_rect(Rect2(fx + 34, gy - 92, 50, 86), INK)
	if not state in ["won", "end"] or anim < 1.2:
		for i in 3: Fam.fit(self, Fam.pic("res://art/e_fire.png"), Vector2(fx + 18 + i * 42, gy - 168 + (i % 2) * 40 + (0.0 if Art.calm() else sin(t * 7 + i) * 4)), Vector2(64, 74))
	else: Fam.fit(self, Fam.pic("res://art/e_happy.png"), Vector2(fx + 59, gy - 60), Vector2(60, 60))
	for i in ceili(rise):
		var part := clampf(rise - i, 0, 1)
		var a := from + i * int(q.each) * ft
		var b := a + int(q.each) * ft * part
		draw_line(Vector2(a, y + 5), Vector2(b, y + 5), Color(INK, 0.25), 18)
		draw_line(Vector2(a, y), Vector2(b, y), GOLD if i % 2 else Color("d9692a"), 17)
		for e in [a, b]: draw_rect(Rect2(e - 5, y - 13, 10, 26), Color("59606e"))
		if part == 1 and int(q.each) * ft > 34: Art.text(self, str(int(q.each)), Vector2((a + b) / 2, y - 32), 28, INK, 10)
	if state in ["won", "end"]:
		if anim < 1.4 and not Art.calm(): for i in 12: draw_circle(Vector2(fx - 8, y).lerp(Vector2(fx + 60, gy - 150), i / 11.0) - Vector2(0, sin(i / 11.0 * PI) * 70), 9, Color("6aa8ba"))
		var parts: Array = []
		for i in n: parts.append(str(int(q.each)))
		sum_at(" + ".join(parts) + " = %d feet" % int(q.far) if n < 8 else "%d hoses = %d feet" % [n, int(q.far)], Rect2(size.x / 2 - 360, size.y - 138, 720, 104), GREEN)
		return
	Art.panel(self, Rect2(size.x / 2 - 218, size.y - 146, 136, 124), CREAM)
	Art.text(self, str(n), Vector2(size.x / 2 - 150, size.y - 84), 62, INK)
	if q.slips:
		draw_dashed_line(Vector2(fx, gy - 230), Vector2(fx, gy + 4), RED, 4, 12)
		var tag := Rect2(from - 10, gy - 196, 330, 66)
		Art.panel(self, tag, CREAM)
		Art.text(self, "%d of %d feet" % [n * int(q.each), int(q.far)], tag.get_center(), 38, INK)
		help("go" if n * int(q.each) == int(q.far) else "more" if n * int(q.each) < int(q.far) else "less")

# ---------------------------------------------------------------- the winter fair: dress a snowman
const WOOL := ["red", "blue", "green"]
var hat_on := ""
var scarf_on := ""

func start_snow() -> void:
	hat_on = ""
	scarf_on = ""
	n = int(q.have)
	cells = []

func build_snow() -> void:
	var w := minf(118, (size.x - 60 - 230) / 8 - 10)
	var x := (size.x - (8 * (w + 10) + 230)) / 2
	for what in ["hat", "scarf"]: for c in WOOL:
		var on_him: bool = (hat_on if what == "hat" else scarf_on) == c
		var b := add("%s_%s" % [what, c], Rect2(x, size.y - 146, w, 128), "", "", Color("cfe0dc") if what == "hat" else Color("e8d9b5"), wear.bind(what, c))
		b.picked = on_him
		b.draw_more = func(on: Btn, m: Vector2):
			if what == "hat": wool_hat(on, m + Vector2(0, 26), w * 0.36, Color(COLORS[c]))
			else: wool_scarf(on, m - Vector2(0, 12), w * 0.36, Color(COLORS[c]))
		b.set_meta("read", "%s %s" % [c, what])
		x += w + 10
	add("less", Rect2(x, size.y - 146, w, 128), "", "\u2212", Color("d9692a"), button_by.bind(-1), 60)
	var more := add("more", Rect2(x + w + 10, size.y - 146, w, 128), "", "", BLUE, button_by.bind(1))
	more.set_meta("read", "button")
	more.draw_more = func(on: Btn, m: Vector2):
		button(on, m - Vector2(0, 16), w * 0.2)
		Art.text(on, "+", m + Vector2(0, 30), 50, CREAM)
	add("go", Rect2(x + 2 * w + 24, size.y - 146, 206, 128), "check", "Done", GREEN, check_snow, 34)

func wear(what: String, c: String) -> void:
	if not ready_now(): return
	if what == "hat": hat_on = "" if hat_on == c else c
	else: scarf_on = "" if scarf_on == c else c
	Sound.play("pop")
	if c in [hat_on, scarf_on]: Sound.say(["wd_" + c])
	build()

func button_by(d: int) -> void:
	if not ready_now(): return
	if n + d < 0 or n + d > 14:
		Sound.play("bump")
		return
	n += d
	Sound.play("tap", 0.9 + n * 0.04)
	Sound.say(["n_%d" % n])

func check_snow() -> void:
	if not ready_now(): return
	if n != int(q.goal): miss(null, "tj_many" if n > int(q.goal) else "tj_few")
	elif hat_on != q.hat: miss(null, "tj_hat")
	elif scarf_on != q.scarf: miss(null, "tj_scarf")
	else: good([q.say], 3.2)

static func button(on: CanvasItem, p: Vector2, r: float) -> void:
	on.draw_circle(p + Vector2(1, 2), r, Color(INK, 0.25), true, -1, true)
	on.draw_circle(p, r, Color("3a3532"), true, -1, true)
	for s in [-1, 1]: on.draw_circle(p + Vector2(s * r * 0.3, 0), r * 0.16, CREAM, true, -1, true)

## A knitted hat standing on the point p, and a scarf around it. r is half as wide.
static func wool_hat(on: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var dome := PackedVector2Array()
	for i in 13: dome.append(p + Vector2(cos(PI + i * PI / 12) * r * 0.9, sin(PI + i * PI / 12) * r * 1.35 - r * 0.2))
	on.draw_colored_polygon(dome, c)
	for i in 3: on.draw_line(p + Vector2((i - 1) * r * 0.45, -r * 0.3), p + Vector2((i - 1) * r * 0.24, -r * 1.35), c.darkened(0.2), maxf(2, r * 0.07), true)
	Art.panel(on, Rect2(p + Vector2(-r, -r * 0.42), Vector2(r * 2, r * 0.46)), c.lightened(0.28))
	on.draw_colored_polygon(Art.snipped(p + Vector2(0, -r * 1.6), r * 0.32, 12), CREAM)

static func wool_scarf(on: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.6, 0), p + Vector2(r * 1.0, 0), p + Vector2(r * 1.14, r * 1.05), p + Vector2(r * 0.72, r * 1.1)]), c.darkened(0.14))
	for i in 3: on.draw_line(p + Vector2(r * (0.76 + i * 0.13), r * 1.06), p + Vector2(r * (0.77 + i * 0.13), r * 1.28), c, maxf(2, r * 0.08), true)
	Art.panel(on, Rect2(p + Vector2(-r, -r * 0.24), Vector2(r * 2, r * 0.5)), c)
	for i in 3: on.draw_line(p + Vector2(r * (-0.6 + i * 0.42), -r * 0.2), p + Vector2(r * (-0.6 + i * 0.42), r * 0.22), c.lightened(0.35), maxf(2, r * 0.1), true)

func draw_snow() -> void:
	letter(card_at())
	var gy := floor_y()
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var x := size.x / 2
	var k := (gy - 250) / 366.0
	var balls := [[gy - 72 * k, 92 * k], [gy - 186 * k, 68 * k], [gy - 272 * k, 46 * k]]
	Art.shadow(self, Vector2(x, gy + 4), 230 * k)
	for s in [-1, 1]:
		var a := Vector2(x + s * 58 * k, balls[1][0] - 12 * k)
		var b := a + Vector2(s * 84, -46 - (0.0 if Art.calm() or not state in ["won", "end"] else 18 * sin(t * 9))) * k
		draw_line(a, b, Color("7a4e2c"), 9 * k, true)
		for f in [-0.7, 0.4]: draw_line(b, b + Vector2(s * 24, -16).rotated(f) * k, Color("7a4e2c"), 6 * k, true)
	for b in balls:
		draw_colored_polygon(Art.snipped(Vector2(x + 3, b[0] + 5), b[1], 30), Color(INK, 0.16))
		draw_colored_polygon(Art.snipped(Vector2(x, b[0]), b[1], 30), Color("f7f5ee"))
	var face := Vector2(x, balls[2][0])
	for s in [-1, 1]: draw_circle(face + Vector2(s * 16, -4) * k, 5.5 * k, INK, true, -1, true)
	draw_colored_polygon(PackedVector2Array([face + Vector2(-2, 2) * k, face + Vector2(38, 11) * k, face + Vector2(-2, 15) * k]), Color("e07a2f"))
	draw_arc(face + Vector2(0, 14) * k, 17 * k, 0.5, 2.4, 10, INK, 4 * k, true)
	# Buttons in two rows down the front, so that they are easy to count
	for i in n:
		var row := i / 2
		var y: float = balls[1][0] - 16 * k + row * 25.5 * k + (0.0 if row < 3 else 10 * k)
		var last := i == n - 1 and n % 2 == 1
		button(self, Vector2(x + (0.0 if last else (-17.0 if i % 2 == 0 else 17.0) * k), y), 9.5 * k)
	if scarf_on != "": wool_scarf(self, Vector2(x, (balls[1][0] + balls[2][0]) / 2 - 2 * k), 52 * k, Color(COLORS[scarf_on]))
	if hat_on != "": wool_hat(self, face - Vector2(0, 22 * k), 46 * k, Color(COLORS[hat_on]))
	if state in ["won", "end"]: sum_at(q.get("sum", "Thank you!"), Rect2(x - 300, size.y - 138, 600, 104), GREEN)
	elif q.slips:
		var tag := Rect2(x + 150 * k, gy - 96, 96, 72)
		Art.panel(self, tag, CREAM)
		button(self, tag.position + Vector2(26, 36), 12)
		Art.text(self, str(n), tag.position + Vector2(64, 37), 36, INK)
		if n != int(q.goal): help("more" if n < int(q.goal) else "less")
		elif hat_on != q.hat: help("hat_" + (q.hat if q.hat != "" else hat_on))
		elif scarf_on != q.scarf: help("scarf_" + (q.scarf if q.scarf != "" else scarf_on))
		else: help("go")

# ---------------------------------------------------------------- the spring fair: plant rows
const BED := Vector2i(8, 6)
var each := 1
func start_rows() -> void:
	n = 1
	each = 1

func build_rows() -> void:
	var u := minf(1.0, (size.x - 40) / 1060.0)
	var x := (size.x - 1060 * u) / 2
	for s in [["r", "Rows"], ["e", "In each row"]]:
		add(s[0] + "_less", Rect2(x, size.y - 146, 104 * u, 128), "", "\u2212", Color("d9692a"), bed_by.bind(s[0], -1), 60)
		add(s[0] + "_more", Rect2(x + 290 * u, size.y - 146, 104 * u, 128), "plus", "", BLUE, bed_by.bind(s[0], 1))
		x += 412 * u
	add("go", Rect2(x, size.y - 146, 236 * u, 128), "check", "Done", GREEN, check_rows, 38)

func bed_by(which: String, d: int) -> void:
	if not ready_now(): return
	var v := (n if which == "r" else each) + d
	if v < 1 or v > (BED.y if which == "r" else BED.x):
		Sound.play("bump")
		return
	if which == "r": n = v
	else: each = v
	Sound.play("pop", 0.8 + v * 0.05)
	Sound.say(["n_%d" % v])

func check_rows() -> void:
	if not ready_now(): return
	var goal := int(q.rows) * int(q.each)
	if n == int(q.rows) and each == int(q.each): good(["n_%d" % goal], 3.4)
	elif n * each == goal or n != int(q.rows) and each == int(q.each) or n == int(q.each): miss(null, "tj_rows")
	else: miss(null, "tj_many" if n * each > goal else "tj_few" if n * each < goal else "tj_rows")

func draw_rows() -> void:
	letter(card_at())
	var gy := floor_y()
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var r := Rect2(size.x / 2 - 380, 240, 760, gy - 250)
	r = r.intersection(Rect2(190, 0, size.x - 380, size.y))
	Art.panel(self, r, Color("a8713f"))
	Art.panel(self, r.grow(-14), Color("6b4430"))
	var s := minf(minf((r.size.x - 50) / maxi(5, each), (r.size.y - 40) / maxi(3, n)), 92)
	var o := r.get_center() - Vector2(each, n) * s / 2
	for i in n:
		draw_rect(Rect2(o.x - 10, o.y + (i + 0.72) * s, each * s + 20, s * 0.2), Color("4f3122"))
		for j in each: Fam.fit(self, Fam.pic("res://art/e_%s.png" % q.plant), o + Vector2(j + 0.5, i + 0.48) * s, Vector2(s, s) * 0.9)
	var parts: Array = []
	for i in n: parts.append(str(each))
	if state in ["won", "end"]:
		sum_at(" + ".join(parts) + (" = %d" % (n * each) if n > 1 else " in 1 row"), Rect2(size.x / 2 - 360, size.y - 138, 720, 104), GREEN)
		return
	var u := minf(1.0, (size.x - 40) / 1060.0)
	var x := (size.x - 1060 * u) / 2
	for w in [["Rows", n], ["In each row", each]]:
		var c := Rect2(x + 112 * u, size.y - 146, 170 * u, 128)
		Art.panel(self, c, CREAM)
		Art.text(self, str(w[1]), c.get_center() - Vector2(0, 16), 62, INK)
		Art.text(self, w[0], Vector2(c.get_center().x, c.end.y - 24), int(27 * u), Color("7a3e5d"))
		x += 412 * u
	if q.slips:
		var tag := Rect2(r.end.x - 150, r.position.y - 6, 150, 58)
		Art.panel(self, tag, GOLD)
		Art.text(self, "%d in all" % (n * each), tag.get_center(), 30, INK)
		if n != int(q.rows): help("r_more" if n < int(q.rows) else "r_less")
		elif each != int(q.each): help("e_more" if each < int(q.each) else "e_less")
		else: help("go")

# ---------------------------------------------------------------- the summer fair: a pitcher of lemonade
func start_mix() -> void:
	start_box()
	water = Slosh.new()
## How full the pitcher is, from the cups and the lemons.
func full() -> float: return clampf(0.1 + inside.count("cup") * 0.1 + inside.count("lemon") * 0.025, 0.0, 0.92) if inside.size() else 0.0
func move_mix(d: float) -> void:
	water.hit = 0.5
	water.step(d, full(), 0.3)
func build_mix() -> void: build_box()

func draw_mix() -> void:
	letter(card_at())
	var gy := floor_y()
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var wide := minf(860, size.x - 400)
	var left := size.x / 2 - wide / 2
	# The pitcher: every cup of water fills it a little more, and lemons make it yellow
	var h := gy - 270.0
	var p := Vector2(left + 120, gy - 8)
	var w := h * 0.33
	Art.shadow(self, p + Vector2(0, 6), w * 2.4)
	draw_arc(p + Vector2(w + 4, -h * 0.55), h * 0.2, -PI / 2, PI / 2, 16, Color("9fc3c6"), 15, true)
	var glass := PackedVector2Array([p + Vector2(-w * 0.84, 0), p + Vector2(w * 0.84, 0), p + Vector2(w, -h), p + Vector2(-w * 1.18, -h)])
	draw_colored_polygon(glass, Color("dcebe8", 0.85))
	var lemons := inside.count("lemon")
	var up := water.level
	if up > 0:
		var side := lerpf(w * 0.84, w, up)
		var top_line := water.top(p.x - side - 1, p.x + side - 6, p.y - maxf(h * up, 12))
		for i in top_line.size(): top_line[i].y = minf(top_line[i].y, p.y - 7)
		var juice := Color("bfe0e6").lerp(Color("f2d35c"), clampf(lemons / 4.0, 0, 1))
		draw_colored_polygon(PackedVector2Array([p + Vector2(w * 0.8, -5), p + Vector2(-w * 0.8, -5)]) + top_line, juice)
		water.stream(self, p + Vector2(0, -h - 30), p + Vector2(0, -h * up), 9, juice)
		for i in mini(5, lemons): Fam.fit(self, Fam.pic("res://art/e_lemon.png"), p + Vector2((i % 3 - 1) * w * 0.5, -h * up + 8 + (i / 3) * 40 + water.h[4 + (i % 3) * 3] + (0.0 if Art.calm() else sin(t * 2 + i) * 4)), Vector2(46, 46))
	draw_polyline(glass + PackedVector2Array([glass[0]]), Color("8fb4b8"), 6, true)
	# What is in it, in rows that can be counted
	cells = []
	var area := Rect2(left + 260, 246, wide - 260, gy - 262)
	Art.panel(self, area, Color("f3e2bd"))
	var row_h := area.size.y / 3
	for i in 3:
		var what: String = q.shelf[i]
		var many := inside.count(what)
		var y := area.position.y + (i + 0.5) * row_h
		if i: draw_dashed_line(Vector2(area.position.x + 14, y - row_h / 2), Vector2(area.end.x - 14, y - row_h / 2), Color("d8c08d"), 3, 10)
		var s := minf(row_h * 0.86, (area.size.x - 24) / maxi(8, many))
		for j in many: spot(what, Vector2(area.position.x + 12 + (j + 0.5) * s, y), s)
	if state in ["won", "end"]: sum_at(q.get("sum", "Yum!"), Rect2(size.x / 2 - 300, size.y - 138, 600, 104), GREEN)
	elif q.slips or idle > 14:
		for what in q.shelf: if count_of(what) < int(q.want.get(what, 0)):
			help("get_" + what)
			return
		help("go")

# ---------------------------------------------------------------- coins on the counter
const COIN := {1: ["k_penny", 0.84], 5: ["k_nickel", 0.94], 10: ["k_dime", 0.76], 25: ["k_quarter", 1.08]}
const COIN_NAME := {1: "penny", 5: "nickel", 10: "dime", 25: "quarter"}
static func coin(on: CanvasItem, c: Vector2, v: int, s: float) -> void:
	Fam.fit(on, Fam.pic("res://art/%s.png" % COIN[v][0]), c, Vector2(s, s) * COIN[v][1])

func start_coins() -> void: start_stamps()
func build_coins() -> void: pay_row(func(on: Btn, c: Vector2, v: int): coin(on, c, v, 104), "Pay", COIN_NAME)

func pay_row(paint: Callable, word: String, names: Dictionary) -> void:
	var list: Array = q.stamps
	var x := (size.x - (list.size() * 142 + 256)) / 2
	for s in list:
		var b := add("get_%d" % int(s), Rect2(x, size.y - 146, 130, 128), "", "", Color("cfe0dc"), lay.bind(int(s)))
		b.draw_more = func(on: Btn, c: Vector2): paint.call(on, c, int(s))
		b.set_meta("read", names.get(int(s), "%d pounds" % int(s) if int(s) > 1 else "1 pound"))
		x += 142
	add("go", Rect2(x + 10, size.y - 146, 236, 128), "check", word, GREEN, check_pay, 46)
	btns["go"].disabled = inside.is_empty()

## Says how much it is so far, which is counting on.
func lay(v: int) -> void:
	if not ready_now(): return
	if inside.size() >= 20 or worth() + v > 120:
		Sound.play("bump")
		return
	inside.append(v)
	inside.sort()
	inside.reverse()
	Sound.play("ding" if q.toy == "coins" else "thud", 1.4)
	Sound.say(["n_%d" % worth()])
	build()

func check_pay() -> void:
	if not ready_now(): return
	if worth() == int(q.goal): good(["n_%d" % int(q.goal), "ui_cents" if q.toy == "coins" else "ui_pounds"], 3.0)
	else: miss(null, "tj_many" if worth() > int(q.goal) else "tj_few")

func pay_help() -> void:
	var left := int(q.goal) - worth()
	if left <= 0: help("go")
	else: for s in q.stamps: if int(s) <= left: return help("get_%d" % int(s))

func draw_coins() -> void:
	letter(card_at())
	var gy := floor_y()
	guest(Vector2(104, gy + 8))
	me(Vector2(size.x - 104, gy + 8))
	var wide := minf(860, size.x - 400)
	var left := size.x / 2 - wide / 2
	Art.panel(self, Rect2(left, 246, 230, gy - 262), CREAM)
	var file: String = q.pic
	Fam.fit(self, Fam.pic("res://art/%s.png" % file), Vector2(left + 115, 246 + (gy - 262) / 2 + (0.0 if Art.calm() else sin(t * 2) * 4)), Vector2(180, 180))
	var r := Rect2(left + 250, 246, wide - 250, gy - 262)
	Art.panel(self, r, Color("a8713f"))
	Art.panel(self, r.grow(-12), Color("8f6339"))
	cells = []
	var cols := 5 if inside.size() <= 10 else 7
	var s := minf((r.size.x - 40) / cols, (r.size.y - 30) / ceilf(maxf(inside.size(), cols * 2) / cols))
	for i in inside.size():
		var c := r.position + Vector2(20 + (i % cols + 0.5) * (r.size.x - 40) / cols, 15 + (i / cols + 0.5) * s)
		coin(self, c, inside[i], s * 0.94)
		cells.append([Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), inside[i]])
	if state in ["won", "end"]: sum_at("%s = %d\u00a2" % [" + ".join(inside.map(func(v): return str(v))), worth()] if inside.size() < 9 else "%d\u00a2" % worth(), Rect2(size.x / 2 - 360, size.y - 138, 720, 104), GREEN)
	elif q.slips:
		var tag := Rect2(r.end.x - 150, r.end.y - 70, 140, 60)
		Art.panel(self, tag, RED if worth() > int(q.goal) else BLUE)
		Art.text(self, "%d\u00a2" % worth(), tag.get_center(), 40, CREAM)
		pay_help()

# ---------------------------------------------------------------- the fall fair: a scale that has to be even
static func weight(on: CanvasItem, foot: Vector2, v: int, s: float) -> void:
	var w: float = s * {1: 0.3, 5: 0.4, 10: 0.5}[v]
	var h: float = s * {1: 0.52, 5: 0.7, 10: 0.86}[v]
	on.draw_arc(foot - Vector2(0, h), w * 0.42, PI, TAU, 10, Color("4f5661"), s * 0.08, true)
	on.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(w, 0), foot + Vector2(w * 0.74, -h), foot + Vector2(-w * 0.74, -h)]), Color({1: "8d99a8", 5: "57879a", 10: "7a3e5d"}[v]))
	Art.text(on, str(v), foot - Vector2(0, h * 0.46), int(s * (0.36 if v < 10 else 0.4)), CREAM)

func start_weigh() -> void:
	start_stamps()
	rise = -1

func build_weigh() -> void: pay_row(func(on: Btn, c: Vector2, v: int): weight(on, c + Vector2(0, 42), v, 100), "Done", {})
func move_weigh(d: float) -> void: swing(d, clampf((worth() - int(q.goal)) / maxf(4.0, int(q.goal) * 0.6), -1, 1), 26, 4.4)

func draw_weigh() -> void:
	letter(card_at())
	var gy := floor_y()
	guest(Vector2(90, gy + 8), 130)
	me(Vector2(size.x - 90, gy + 8), 130)
	var c := Vector2(size.x / 2, 300)
	var arm := minf(300, size.x / 2 - 300)
	arm = maxf(arm, 190)
	Art.shadow(self, Vector2(c.x, gy + 4), 220)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 90, gy), Vector2(c.x + 90, gy), Vector2(c.x + 16, gy - 44), Vector2(c.x - 16, gy - 44)]), Color("7a4e2c"))
	draw_rect(Rect2(c.x - 11, c.y, 22, gy - c.y - 20), Color("8a5a3a"))
	var tilt := rise * 0.2 + (0.0 if Art.calm() or absf(rise) > 0.02 or state == "won" else sin(t * 2) * 0.008)
	var u := Vector2.from_angle(tilt)
	draw_line(c - u * arm, c + u * arm, Color("a8713f"), 18, true)
	draw_circle(c, 17, GOLD, true, -1, true)
	cells = []
	for side in [-1, 1]:
		var top: Vector2 = c + u * arm * side
		var pan := top + Vector2(0, 152)
		var half := minf(150, arm * 0.62)
		for e in [-1, 1]: draw_line(top, pan + Vector2(e * half * 0.9, 0), Color("6b5a48"), 4, true)
		if side < 0:
			var list: Array = q.left
			var s := minf(half * 2 / list.size(), 128)
			for i in list.size():
				var big: float = clampf(0.62 + int(list[i]) * 0.035, 0.66, 1.0) * s
				var at_x := pan.x + (i - (list.size() - 1) / 2.0) * s
				Fam.fit(self, Fam.pic("res://art/e_%s.png" % q.pic), Vector2(at_x, pan.y - big * 0.44), Vector2(big, big))
				if q.slips or state in ["won", "end"]:
					Art.panel(self, Rect2(at_x - 32, pan.y + 22, 64, 40), CREAM)
					Art.text(self, "%d lb" % int(list[i]), Vector2(at_x, pan.y + 42), 24, INK)
		else:
			var per := clampi(inside.size(), 4, 7)
			var s := half * 2 / per
			for i in inside.size():
				var foot := pan + Vector2((i % per - (mini(inside.size() - (i / per) * per, per) - 1) / 2.0) * s, -4 - (i / per) * s * 1.0)
				weight(self, foot, inside[i], s * 1.12)
				cells.append([Rect2(foot - Vector2(s / 2, s), Vector2(s, s)), inside[i]])
		draw_colored_polygon(PackedVector2Array([pan + Vector2(-half, 0), pan + Vector2(half, 0), pan + Vector2(half * 0.76, 20), pan + Vector2(-half * 0.76, 20)]), Color("c98a45"))
	if state in ["won", "end"]:
		var l := " + ".join(q.left.map(func(v): return str(int(v))))
		var right := " + ".join(inside.map(func(v): return str(v))) if inside.size() < 7 else str(worth())
		sum_at("%s = %s" % [l, right], Rect2(size.x / 2 - 360, size.y - 138, 720, 104), GREEN)
	elif q.slips:
		var tag := Rect2(c.x + arm - 70, gy - 60, 140, 58)
		Art.panel(self, tag, RED if worth() > int(q.goal) else BLUE)
		Art.text(self, "%d lb" % worth(), tag.get_center(), 36, CREAM)
		pay_help()
