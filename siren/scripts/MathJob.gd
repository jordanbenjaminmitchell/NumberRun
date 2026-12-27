extends "res://siren/scripts/Mission.gd"
## Math rescues: fires to put out, trucks to load, buses to fill, ladders to climb and clocks to set.
const MathKit = preload("res://siren/scripts/MathKit.gd")
const KINDS := ["house", "tank", "load", "crew", "ladder", "clock"]
const ABOUT := {house = ["police_car", "Find the House"], tank = ["fire_truck", "Put Out the Fire"], load = ["dump_truck", "Load the Truck"], crew = ["ambulance", "Give a Ride"], ladder = ["fire_truck", "Ladder Rescue"], clock = ["mail_truck", "Mail on Time"]}
const LEVELS := MathKit.LEVELS
const PACK := "math"
const PICK := "mr_pick"
const DONE := "mr_done"
const PEOPLE := ["128102", "128103", "128104", "128105", "128116", "128117", "129490", "129489"]
const WATER := Color("57879a")

static func level(kind := "house") -> int: return next_level(PACK, kind)
static func up_next() -> String: return KINDS[int(Save.cfg.get_value("math", "next", 0)) % KINDS.size()]
static func make(kind: String, l := -1, salt := -1) -> Dictionary:
	if l < 0: l = level(kind)
	return fresh_job(PACK, kind, l, MathKit.rounds(kind, l, salt if salt >= 0 else randi()))
static func done(j: Dictionary) -> void: finish_job(j, KINDS)
func kinds() -> Array: return KINDS

# ---------------------------------------------------------------- pictures shared with the map and the menu
static func badge(on: CanvasItem, at: Vector2, k: float) -> void:
	for i in 3:
		var p := at + Vector2((i - 1) * 38, -6 if i == 1 else 4) * k
		on.draw_colored_polygon(Art.snipped(p, 27 * k, 14), Color("fbf3e0"))
		Art.number(on, i + 1, p + Vector2(0, 17) * k, 34 * k)

static func sample(on: CanvasItem, kind: String, c: Vector2) -> void:
	match kind:
		"house": house(on, c, 1.0, "7", Color("8fc0c4"))
		"tank":
			on.draw_rect(Rect2(c + Vector2(-58, -52), Vector2(116, 104)), Color("a8553f"))
			for i in 4:
				var p := c + Vector2(-26 + (i % 2) * 52, -24 + (i / 2) * 48)
				on.draw_rect(Rect2(p - Vector2(18, 18), Vector2(36, 36)), Color("4a4e5c"))
				if i != 2: Fam.fit(on, Fam.pic("res://art/e_fire.png"), p - Vector2(0, 6), Vector2(38, 42))
		"load": for i in 5: Fam.fit(on, Art.pic("w_rock"), c + Vector2((i % 3 - 1) * 50 + (25 if i > 2 else 0), 26 - (i / 3) * 44), Vector2(56, 56))
		"crew": for i in 4: Fam.fit(on, _person(i), c + Vector2((i % 2 - 0.5) * 66, (i / 2 - 0.5) * 66), Vector2(60, 60), Color.WHITE if i < 3 else Color(1, 1, 1, 0.35))
		"ladder":
			Art.ladder(on, c + Vector2(-52, 40), c + Vector2(34, -38), 30, 5, 8)
			Fam.fit(on, Fam.pic("res://siren/art/128008.png"), c + Vector2(52, -52), Vector2(54, 54))
		"clock": Art.clock(on, c, 58, 180.0)

static func _person(i: int) -> Texture2D:
	return Fam.pic("res://siren/art/%s.png" % PEOPLE[i % PEOPLE.size()])

## What to do, across the top while driving.
static func banner(m) -> void:
	badge(m.ui, Vector2(452, 60), 0.8)
	var j: Dictionary = m.math
	m.label(j.rounds[j.at].words if j.kind == "house" else ABOUT[j.kind][1], 506, 76, 310 if j.kind == "house" else 376, 34)

static func call_out(j: Dictionary) -> Array:
	return j.rounds[j.at].ask if j.kind == "house" else ["mr_call_" + j.kind]

static func not_here(j: Dictionary, n) -> Array:
	# Tens and ones the wrong way round are worth a word
	var why := Why.digits(int(j.rounds[j.at].answer), int(n), {})
	return ["mk_this"] + Kit.say_num(int(n)) + (why.lines if why.get("key", "") == "turned" else []) + j.rounds[j.at].ask

# ---------------------------------------------------------------- put out the fire
var level_now := 0.0
var now := 0
var poured: Array = []
var used := {}
var spray := 0.0

func backdrop() -> String: return "farm" if job.kind == "load" else "town"

func start_tank() -> void:
	now = q.start
	level_now = now
	poured = []
	used = {}
	spray = 0

func build_tank() -> void:
	if state != "play" and tosses.is_empty(): pass
	if q.once: row(q.steps, pour, 230, func(on: Btn, c: Vector2, v: int): bucket(on, c, v))
	else:
		var list: Array = q.steps.duplicate()
		row(list, pour, 250, func(on: Btn, c: Vector2, v: int): bucket(on, c, v))
		if q.get("each_once", false): for i in list.size(): if used.has(list[i]): btns["pick%d" % i].hide()
		if poured.size(): add("undo", Rect2(size.x - 140, size.y - 140, 108, 112), "undo", "", Color("d9692a"), empty)

func bucket(on: CanvasItem, c: Vector2, v: int) -> void:
	Fam.fit(on, Act_pic("e_bucket"), c - Vector2(56, 0), Vector2(84, 84))
	Art.text(on, "+%d" % v, c + Vector2(44, 0), 58 if v < 100 else 46, CREAM)

static func Act_pic(n: String) -> Texture2D: return Art.pic(n)

func empty() -> void:
	if not ready_now() or poured.is_empty(): return
	var v: int = poured.pop_back()
	now -= v
	used.erase(v)
	Sound.play("splash", 1.2)
	build()

func pour(v: int) -> void:
	if not ready_now(): return
	Sound.play("splash", 0.9 + randf() * 0.2)
	now += v
	poured.append(v)
	if q.get("each_once", false): used[v] = true
	burst(tank().position + Vector2(tank().size.x / 2, 20), 10, ["8fc0c4", "57879a", "fbf3e0"], 0.6)
	if now == q.goal:
		good(q.won, 3.4)
		spray = 0.01
		return
	if now > q.goal or q.once:
		var got := now
		var wrong: Variant = v if q.once else null
		bad(wrong, ["mk_toomuch" if got > q.goal else "mk_notenough"] + Kit.say_num(got), "%d is too much!" % got if got > q.goal else "%d is not enough." % got, 1.7)
		then = func():
			now = q.start
			poured = []
			used = {}
			state = "play"
			build()
		return
	Sound.say(Kit.say_num(now))
	if q.get("each_once", false) and not reach(q.goal - now, q.steps.filter(func(s): return not used.has(s))):
		bad(null, ["mk_stuck"], "Those can't make %d. Try again!" % q.goal, 1.7)
		then = func():
			now = q.start
			poured = []
			used = {}
			state = "play"
			build()
		return
	build()

## Can these buckets still make that much?
static func reach(left: int, list: Array) -> bool:
	if left == 0: return true
	for i in list.size(): if list[i] <= left and reach(left - list[i], list.slice(i + 1)): return true
	return false

func tank() -> Rect2:
	return Rect2(size.x / 2 - minf(size.x * 0.42, 560), 168, 190, floor_y() - 186)

func window_at(i: int) -> Vector2:
	return Vector2(size.x / 2 + minf(size.x * 0.27, 390) + (i - 1) * 124, 262 + (i % 2) * 96)

func move_tank(d: float) -> void:
	level_now = lerpf(level_now, now, 1 - pow(0.002, d))
	if spray > 0 and state in ["won", "end"]:
		spray += d
		if spray < 2.2 and not Art.calm():
			var from := nozzle()
			var to := window_at(job.at)
			for i in 3:
				var v := (to - from) / 0.6 + Vector2(randf_range(-30, 30), -270 + randf_range(-20, 20))
				bits.append({p = from, v = v, c = Color(["8fc0c4", "57879a", "c9e2e4"][randi() % 3]), r = randf_range(6, 11), g = 900.0})

func nozzle() -> Vector2:
	return Vector2(size.x / 2 + 70, floor_y() - 128)

func draw_tank() -> void:
	var gy := floor_y()
	# The burning house
	var hx := window_at(1).x
	draw_rect(Rect2(hx - 212, 200, 424, gy - 200), Color("a8553f"))
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 240, 204), Vector2(hx, 128), Vector2(hx + 240, 204)]), Color("5b3f4a"))
	for y in 9: draw_line(Vector2(hx - 212, 236 + y * 40), Vector2(hx + 212, 236 + y * 40), Color(0, 0, 0, 0.1), 3)
	draw_rect(Rect2(hx - 40, gy - 104, 80, 104), Color("6b3a2a"))
	for i in 3:
		var p := window_at(i)
		draw_rect(Rect2(p - Vector2(46, 42), Vector2(92, 84)), CREAM)
		draw_rect(Rect2(p - Vector2(38, 34), Vector2(76, 68)), Color("3b3a48") if i > job.at or i == job.at and state not in ["won", "end"] else Color("8fc0c4"))
		var z := 1.0
		if i < job.at: z = 0
		elif i == job.at and spray > 0: z = clampf(1.5 - spray * 0.75, 0, 1)
		if z > 0:
			var flick := 1.0 if Art.calm() else 1.0 + sin(t * 11 + i * 2) * 0.08
			Fam.fit(self, Fam.pic("res://art/e_fire.png"), p - Vector2(0, 22 * z), Vector2(110, 128) * z * flick)
		elif i < job.at or spray > 2.0: Fam.fit(self, _person(i * 2), p + Vector2(0, 6 - (0.0 if Art.calm() else absf(sin(t * 5 + i)) * 8)), Vector2(62, 62))
	vehicle("fire_truck", Vector2(size.x / 2 - 60, gy + 12), 320)
	# The tank, with a line for every number that matters
	var r := tank()
	var top: float = q.top
	Art.panel(self, r.grow(12), Color("59606e"))
	draw_rect(r, CREAM)
	var y := func(v: float) -> float: return r.end.y - r.size.y * v / (top * 1.06)
	var wave := 0.0 if Art.calm() else sin(t * 3) * 3
	var ly: float = minf(r.end.y, y.call(level_now) + wave)
	draw_rect(Rect2(r.position.x, ly, r.size.x, r.end.y - ly), WATER)
	draw_rect(Rect2(r.position.x, ly, r.size.x, minf(7, r.end.y - ly)), Color("8fc0c4"))
	var each: int = {5: 1, 10: 1, 20: 1, 100: 10, 1000: 100}[int(top)]
	var named: int = {5: 1, 10: 1, 20: 5, 100: 10, 1000: 100}[int(top)]
	for v in range(0, int(top) + 1, each):
		var big: bool = v % named == 0
		draw_line(Vector2(r.end.x - (40 if big else 20), y.call(v)), Vector2(r.end.x, y.call(v)), INK, 4 if big else 2)
		if big and v > 0 and absf(y.call(v) - y.call(q.goal)) > 26: Art.text(self, MathKit.Kit_commas(v), Vector2(r.end.x + 46, y.call(v)), 24 if top > 20 else 28, INK, 8)
	var gy2: float = y.call(q.goal)
	draw_line(Vector2(r.position.x - 20, gy2), Vector2(r.end.x + 12, gy2), RED, 7)
	Art.panel(self, Rect2(r.end.x + 10, gy2 - 28, 88, 56), RED)
	Art.text(self, str(q.goal), Vector2(r.end.x + 54, gy2), 36 if q.goal < 1000 else 28, CREAM)
	Art.text(self, str(roundi(level_now)) if state != "play" or absf(level_now - now) > 0.5 else str(now), Vector2(r.position.x + 78, clampf(ly + 38, r.position.y + 34, r.end.y - 30)), 52, CREAM if (r.end.y - ly) > 60 else INK)
	# The sum so far
	if poured.size() or q.start:
		var s := str(q.start) if q.start else ""
		for v in poured: s += (" + " if s != "" else "") + str(v)
		if q.top == 100 or q.top == 1000 or q.steps == [1]:
			var by := {}
			for v in poured: by[v] = by.get(v, 0) + 1
			s = str(q.start) if q.start else ""
			for v in [100, 10, 1]: if by.has(v): s += (" + " if s != "" else "") + str(v * by[v])
		if q.steps == [1]: s = " + ".join(poured.map(func(_v): return "1"))
		if s != "": sum_at(s + " = %d" % now if poured.size() > 1 or q.start else s + " + ? = %d" % q.goal, Rect2(size.x / 2 - 250, 190, 370, 88), GREEN if state in ["won", "end"] else CREAM)
	if state == "play":
		if q.once: help("pick%d" % q.steps.find(q.goal - q.start))
		elif not q.get("each_once", false):
			var best := 0
			for i in q.steps.size(): if now + q.steps[i] <= q.goal: best = i
			help("pick%d" % best)
		elif q.slips:
			for i in q.steps.size(): if not used.has(q.steps[i]) and reach(q.goal - now - q.steps[i], q.steps.filter(func(s): return not used.has(s) and s != q.steps[i])):
				help("pick%d" % i)
				break

# ---------------------------------------------------------------- rocks in a truck
var bed: Array = []          # 1 for a rock, 10 for a bag
var landing := 0
var leave := 0.0
var beds: Array = []

func start_rocks() -> void:
	bed = []
	landing = 0
	leave = 0

func build_rocks() -> void:
	var x := size.x / 2
	if state != "play" and state != "busy": return
	if q.get("bags", false): add("bag", Rect2(x - 560, size.y - 146, 220, 128), "", "", Color("8a5a3a"), drop.bind(10)).draw_more = func(on: Btn, c: Vector2):
		bag(on, c - Vector2(48, 0), 82)
		Art.text(on, "10", c + Vector2(50, 0), 56, CREAM)
	var b := add("rock", Rect2(x - 326, size.y - 146, 220, 128), "", "", Color("8a5a3a"), drop.bind(1))
	b.set_meta("read", "Rock")
	b.draw_more = func(on: Btn, c: Vector2):
		Fam.fit(on, Art.pic("w_rock"), c - Vector2(44, 0), Vector2(82, 82))
		Art.text(on, "1", c + Vector2(50, 0), 56, CREAM)
	add("undo", Rect2(x - 92, size.y - 140, 116, 116), "undo", "", Color("d9692a"), take_off)
	add("go", Rect2(x + 200, size.y - 146, 300, 128), "check", "Go!", GREEN, check_rocks, 56)

func total() -> int:
	return bed.reduce(func(a, b): return a + b, 0)

static func bag(on: CanvasItem, c: Vector2, s: float) -> void:
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.44, 0.46) * s, c + Vector2(-0.36, -0.16) * s, c + Vector2(-0.12, -0.34) * s, c + Vector2(0.12, -0.34) * s, c + Vector2(0.36, -0.16) * s, c + Vector2(0.44, 0.46) * s]), Color("c99a55"))
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.3) * s, c + Vector2(-0.24, -0.5) * s, c + Vector2(0.24, -0.5) * s, c + Vector2(0.12, -0.3) * s]), Color("a8713f"))
	Art.text(on, "10", c + Vector2(0, 0.14) * s, int(s * 0.42), Color("2a2622"))

func drop(v: int) -> void:
	if not ready_now() or total() + v > (99 if q.get("bags", false) else 20): return
	if v == 1 and bed.count(1) >= (10 if q.get("bags", false) else 20): return
	var i := bed.count(v)
	bed.append(v)
	landing += 1
	Sound.play("whoosh", 1.4)
	var spot := seat_rock(v, i)
	var from := Vector2(btns["rock" if v == 1 else "bag"].position.x + 110, size.y - 150)
	toss(func(p, _k):
		if v == 10: bag(self, p, 78)
		else: Fam.fit(self, Art.pic("w_rock"), p, Vector2(46, 46)), from, spot, 0.42, func():
		landing -= 1
		Sound.play("thud", 1.3 if v == 1 else 0.8)
		burst(spot, 4, ["8d867b", "c9c1b0"], 0.4))
	Sound.say(["n_%d" % total()])

func take_off() -> void:
	if not ready_now() or bed.is_empty(): return
	bed.pop_back()
	Sound.play("minus")
	Sound.say(["n_%d" % total()])

func truck_x() -> float:
	return size.x / 2 + 60 + pow(leave, 2) * size.x + pow(maxf(0, 1 - anim * 1.4), 2) * (-size.x * 0.8 if state == "play" and bed.is_empty() else 0.0)

## Rocks sit in boxes of ten above the truck, two rows of five. Bags stand next to them.
func seat_rock(v: int, i: int) -> Vector2:
	var x := truck_x()
	var y := floor_y() - 236
	if q.get("bags", false):
		if v == 10: return Vector2(x - 330 + (i % 5) * 74, y - 40 - (i / 5) * 86)
		return Vector2(x + 110 + (i % 5) * 54, y - 66 + (i / 5) * 54)
	return Vector2(x - (316 if q.goal > 10 else 150) + (i % 5) * 60 + (i / 10) * 326, y - 66 + (i % 10 / 5) * 58)

func check_rocks() -> void:
	if not ready_now() or landing > 0: return
	if total() == q.goal:
		good(q.won, 3.0)
		return
	if total() == 0:
		say_ask()
		return
	bad(null, ["mk_yougot", "n_%d" % total()] + (["mk_moreplease"] if total() < q.goal else ["mk_takesome"]) + ["mk_ineed", "n_%d" % q.goal], "That is %d. We need %d." % [total(), q.goal], 1.0)

func move_rocks(d: float) -> void:
	if state in ["won", "end"] and anim > 1.5 and leave < 1:
		if leave == 0: Sound.play("toot")
		leave = minf(1, leave + d * 0.8)

func draw_rocks() -> void:
	var gy := floor_y()
	var x := truck_x()
	vehicle("dump_truck", Vector2(x, gy + 14), 380)
	# The open boxes
	var many := 10 if q.get("bags", false) or q.goal <= 10 else 20
	for i in many:
		var p := seat_rock(1, i)
		draw_rect(Rect2(p - Vector2(29, 28), Vector2(58, 56)) if not q.get("bags", false) else Rect2(p - Vector2(26, 26), Vector2(52, 52)), CREAM)
		draw_rect(Rect2(p - Vector2(29, 28), Vector2(58, 56)) if not q.get("bags", false) else Rect2(p - Vector2(26, 26), Vector2(52, 52)), Color("8a5a3a"), false, 4)
	if q.get("bags", false):
		var r := Rect2(seat_rock(10, 0) - Vector2(48, 50), Vector2(74 * 5 + 22, 104))
		draw_rect(r, CREAM)
		draw_rect(r, Color("8a5a3a"), false, 4)
	var flying := landing
	for k in [10, 1]:
		var n := bed.count(k)
		for i in n:
			if flying > 0 and k == bed.back() and i >= n - flying: continue
			if k == 10: bag(self, seat_rock(10, i), 78)
			else: Fam.fit(self, Art.pic("w_rock"), seat_rock(1, i), Vector2(48, 48))
	# What is asked for, on a sign
	Art.panel(self, Rect2(70, 190, 170, 150), CREAM)
	Art.text(self, str(q.goal), Vector2(155, 264), 96, INK)
	draw_rect(Rect2(148, 338, 14, gy - 338), Color("8a5a3a"))
	if state in ["won", "end"]: sum_at("%d tens + %d = %d" % [q.goal / 10, q.goal % 10, q.goal] if q.goal > 20 else "10 + %d = %d" % [q.goal - 10, q.goal] if q.goal > 10 else "%d rocks!" % q.goal, Rect2(size.x / 2 - 300, size.y - 132, 600, 104), GREEN)
	elif state == "play": help("go" if total() == q.goal else "undo" if total() > q.goal else "bag" if q.goal - total() >= 10 and btns.has("bag") else "rock")

# ---- the same for everybody
func start_share() -> void:
	beds = [0, 0]
	leave = 0

func build_share() -> void:
	if state != "play" and state != "busy": return
	for i in 2: add("put%d" % i, Rect2(size.x / 2 + [-520, 280][i], size.y - 146, 240, 128), "", "", Color(["c4472d", "2f5d8a"][i]), give.bind(i)).draw_more = func(on: Btn, c: Vector2):
		Fam.fit(on, Art.pic("w_rock"), c - Vector2(46, 0), Vector2(76, 76))
		Art.text(on, "+1", c + Vector2(48, 0), 52, CREAM)
	add("undo", Rect2(size.x / 2 - 250, size.y - 140, 112, 112), "undo", "", Color("d9692a"), func():
		if not ready_now(): return
		var i := 0 if beds[0] >= beds[1] else 1
		if beds[i]:
			beds[i] -= 1
			Sound.play("minus"))
	add("go", Rect2(size.x / 2 - 110, size.y - 146, 290, 128), "check", "Go!", GREEN, check_share, 56)

func left_over() -> int: return q.goal - beds[0] - beds[1]

func give(i: int) -> void:
	if not ready_now() or left_over() < 1 or beds[i] >= 10: return
	beds[i] += 1
	Sound.play("thud", 1.2)
	Sound.say(["n_%d" % beds[i]])

func check_share() -> void:
	if not ready_now(): return
	if beds[0] == beds[1] and left_over() == q.goal % 2: good(q.won, 3.8)
	elif beds[0] != beds[1]: bad(null, ["mk_notfair"], "Not the same yet.")
	else: bad(null, ["mk_stillleft"], "There are still rocks to share.")

func move_share(d: float) -> void: move_rocks(d)

func draw_share() -> void:
	var gy := floor_y()
	for i in 2:
		var x = size.x / 2 + [-340, 340][i] + (i * 2 - 1) * pow(leave, 2) * size.x * 0.7
		vehicle("dump_truck", Vector2(x, gy + 14), 330, i == 0)
		tray(Rect2(x - 142, gy - 326, 284, 124))
		for k in beds[i]: Fam.fit(self, Art.pic("w_rock"), Vector2(x - 108 + (k % 5) * 54, gy - 236 - (k / 5) * 54), Vector2(54, 54))
		Art.panel(self, Rect2(x - 40, 176, 80, 66), GREEN if beds[0] == beds[1] and beds[0] else CREAM)
		Art.text(self, str(beds[i]), Vector2(x, 208), 44, CREAM if beds[0] == beds[1] and beds[0] else INK)
	tray(Rect2(size.x / 2 - 118, gy - 262, 236, 262))
	for k in left_over(): Fam.fit(self, Art.pic("w_rock"), Vector2(size.x / 2 - 78 + (k % 4) * 52, gy - 36 - (k / 4) * 50), Vector2(54, 54))
	if state in ["won", "end"]:
		sum_at("%d is %s" % [q.goal, "odd. One is left!" if q.goal % 2 else "even!"], Rect2(size.x / 2 - 300, size.y - 132, 600, 104), GREEN)
		if q.goal % 2: Art.halo(self, Vector2(size.x / 2 - 72, gy - 40), 44)
	elif state == "play": help("go" if left_over() == q.goal % 2 and beds[0] == beds[1] else "put0" if beds[0] <= beds[1] else "put1")

# ---- equal groups
func start_groups() -> void:
	beds = []
	leave = 0
	for i in q.groups: beds.append(0)

func group_w() -> float: return minf(300, (size.x - 80) / q.groups)
func group_x(i: int) -> float: return size.x / 2 + (i - (q.groups - 1) / 2.0) * group_w() + pow(leave, 2) * size.x * 1.2

func build_groups() -> void:
	if state != "play" and state != "busy": return
	for i in q.groups:
		var x: float = size.x / 2 + (i - (q.groups - 1) / 2.0) * group_w()
		var y := floor_y() - 32
		add("more%d" % i, Rect2(x + 6, y, 104, 88), "plus", "", BLUE, func():
			if not ready_now() or beds[i] >= 9: return
			beds[i] += 1
			Sound.play("thud", 1.2)
			Sound.say(["n_%d" % beds[i]]))
		add("less%d" % i, Rect2(x - 110, y, 104, 88), "", "-", Color("d9692a"), func():
			if not ready_now() or beds[i] < 1: return
			beds[i] -= 1
			Sound.play("minus"), 60)
	add("go", Rect2(size.x - 236, size.y - 96, 208, 84), "check", "Go!", GREEN, func():
		if not ready_now(): return
		if beds.all(func(v): return v == q.each): good(q.won, 3.6)
		else: bad(null, ["mk_everytruck", "n_%d" % q.each], "Every truck needs %d." % q.each), 44)

func move_groups(d: float) -> void: move_rocks(d)

func draw_groups() -> void:
	var gy := floor_y() - 44
	for i in q.groups:
		var x := group_x(i)
		var w := group_w() - 14
		vehicle("dump_truck", Vector2(x, gy), w)
		tray(Rect2(x - 86, gy - w * 0.72 - 148, 172, 156))
		for k in beds[i]: Fam.fit(self, Art.pic("w_rock"), Vector2(x - 52 + (k % 3) * 52, gy - w * 0.72 - 22 - (k / 3) * 48), Vector2(52, 52))
		var ok: bool = beds[i] == q.each and (state in ["won", "end"] or q.slips > 0)
		Art.panel(self, Rect2(x - 38, 142, 76, 62), GREEN if ok else CREAM)
		Art.text(self, str(beds[i]), Vector2(x, 172), 42, CREAM if ok else INK)
	if state in ["won", "end"]: sum_at("%d x %d = %d" % [q.groups, q.each, q.goal], Rect2(size.x / 2 - 220, size.y - 122, 440, 96), GREEN)
	elif state == "play":
		for i in q.groups:
			if beds[i] != q.each:
				help("more%d" % i if beds[i] < q.each else "less%d" % i)
				return
		help("go")

# ---------------------------------------------------------------- the bus
var riders := 0
var bus_step := -1           # -1: arriving, then one for every stop, then the question
var bus_t := 0.0
var hop_on := 0              # how many the child still has to move
var moving_n := 0

func start_crew() -> void:
	riders = q.start
	bus_step = -1
	bus_t = 0
	hop_on = 0
	state = "tell"

func say_ask() -> void:
	if q.toy != "crew" or state == "tell": super()
	else:
		# Tells the whole ride again
		start_crew()
		build()
		super()

func build_crew() -> void:
	pass

func build() -> void:
	super()
	if q.is_empty(): return
	if q.toy == "crew" and state in ["ask", "play", "busy"] and hop_on == 0 and bus_step >= q.steps.size(): row(q.choices, answer_n)

func answer_n(v: int) -> void:
	if not ready_now(): return
	if v == q.answer:
		good(q.won, 3.2)
		leave = 0
		return
	# What this answer says about the ride or the two things, when there is a reason for it
	var why := {}
	if q.has("start") and q.steps.size():
		var ride := str(q.start)
		var end: int = q.start
		for s in q.steps:
			ride += (" + " if s > 0 else " - ") + str(absi(s))
			end += int(s)
		if end == q.answer: why = Why.steps("%s = %d" % [ride, end], v)
	else:
		var two: Array = [q.big, q.small] if q.has("big") and q.has("small") else [q.long, q.short] if q.has("long") else []
		if two.size() and int(two[0]) - int(two[1]) == int(q.answer): why = Why.story({how = "comp", unknown = "d", n = int(q.answer), nums = [int(two[0]), int(q.answer), int(two[1])]}, v)
	if why.is_empty(): bad(v, ["mk_countthem"], "Let's count them.")
	else: bad(v, why.lines, why.text, 1.6)

func bus_x() -> float:
	var x := size.x / 2 - 30
	if bus_step < 0: x -= pow(maxf(0, 1 - bus_t / 1.1), 2) * size.x
	if state in ["won", "end"] and anim > 1.7: x += pow(anim - 1.7, 2) * 900
	return x

func bus_seat(i: int) -> Vector2:
	var w := bus_w()
	var row_n := 10
	return Vector2(bus_x() - w * 0.4 + (i % row_n) * w * 0.083, floor_y() - 206 + (i / row_n) * 66)

func bus_w() -> float: return minf(900, size.x * 0.66)

func move_crew(d: float) -> void:
	bus_t += d
	match state:
		"tell":
			if bus_step < 0 and bus_t > 1.6 and (Sound.quiet() or bus_t > 5):
				bus_step = 0
				next_stop()
			elif bus_step >= 0 and hop_on == 0 and bus_t > 2.2 and (Sound.quiet() or bus_t > 6): next_stop()

func next_stop() -> void:
	if bus_step >= q.steps.size():
		state = "play"
		idle = 0
		build()
		Sound.say(["mk_howmany"])
		return
	var v: int = q.steps[bus_step]
	bus_step += 1
	bus_t = 0
	moving_n = v
	Sound.say(["n_%d" % absi(v), "mk_geton" if v > 0 else "mk_getoff"])
	if q.get("act", false):
		# The smallest ones move the riders themselves
		hop_on = absi(v)
		state = "move"
		return
	move_riders(v)

func move_riders(v: int) -> void:
	var from := riders
	riders += v
	Sound.play("whoosh")
	if q.get("numbers", false): return
	for i in mini(absi(v), 20):
		var seat := bus_seat(from + i if v > 0 else from - 1 - i)
		var out := Vector2(bus_x() + bus_w() * 0.5 + 70 + (i % 5) * 44, floor_y() - 6 - (i / 5) * 40)
		var who := from + i if v > 0 else from - 1 - i
		toss(func(p, _k): Fam.fit(self, _person(who), p, Vector2(58, 58)), out if v > 0 else seat, seat if v > 0 else out, 0.7 + i * 0.06)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: touched(e.position)
		else: let_go()
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: dragged(e.position)

func touched(p: Vector2) -> void:
	if q.toy == "clock": return grab_hand(p)
	if q.toy != "crew" or state != "move" or hop_on == 0: return
	# Off: tap somebody on the bus. On: tap somebody at the stop.
	var on := moving_n > 0
	var many: int = riders if not on else hop_on
	for i in many:
		var at := bus_seat(i) if not on else stop_at(i)
		if at.distance_to(p) > 48: continue
		hop_on -= 1
		var done: int = absi(moving_n) - hop_on
		var who := riders if on else riders - 1
		var a := stop_at(hop_on) if on else bus_seat(riders - 1)
		var b := bus_seat(riders) if on else stop_at(done - 1)
		riders += 1 if on else -1
		Sound.play("pop", 0.9 + done * 0.08)
		Sound.say(["n_%d" % done])
		toss(func(z, _k): Fam.fit(self, _person(who), z, Vector2(64, 64)), a, b, 0.5)
		if hop_on == 0:
			state = "tell"
			bus_t = 0.6
		return

func stop_at(i: int) -> Vector2:
	return Vector2(size.x - 60 - (i % 3) * 66, floor_y() - 40 - (i / 3) * 70)

func dragged(p: Vector2) -> void:
	if q.toy == "clock": pull_hand(p)
func let_go() -> void: held = ""

func draw_crew() -> void:
	var gy := floor_y()
	# The bus stop
	draw_rect(Rect2(size.x - 40, gy - 230, 10, 230), Color("59606e"))
	Art.panel(self, Rect2(size.x - 96, gy - 296, 84, 70), BLUE)
	Fam.fit(self, Art.pic("e_bus"), Vector2(size.x - 54, gy - 262), Vector2(56, 56))
	var x := bus_x()
	var w := bus_w()
	var r := Rect2(x - w / 2, gy - 262, w, 212)
	var bob := 0.0 if Art.calm() else sin(t * 6) * 2
	for i in 2:
		var c := Vector2(r.position.x + w * (0.2 + i * 0.58), gy - 40)
		draw_colored_polygon(Art.snipped(c, 48, 18), INK)
		draw_colored_polygon(Art.snipped(c, 22, 12), Color("cbbfa9"))
	r.position.y += bob
	Art.panel(self, r, Color("e9b23b"))
	draw_rect(Rect2(r.position.x + 8, r.end.y - 52, r.size.x - 16, 12), INK)
	var glass := Rect2(r.position.x + w * 0.05, r.position.y + 22, w * 0.83, 134)
	draw_rect(glass, Color("cfe3e2"))
	draw_rect(Rect2(r.end.x - w * 0.09, r.position.y + 30, w * 0.07, 150), Color("8fc0c4"))
	if q.get("numbers", false):
		var shown := str(q.start)
		for i in bus_step: shown += (" + " if q.steps[i] > 0 else " \u2212 ") + str(absi(q.steps[i]))
		if state in ["won", "end"]: shown += " = %d" % q.answer
		Art.text(self, shown, glass.get_center(), 60, INK)
	else:
		var flying := tosses.size() if moving_n > 0 else 0
		for i in riders - flying:
			var p := bus_seat(i) + Vector2(0, bob)
			Fam.fit(self, _person(i), p, Vector2(58, 58))
			if tried.size() and state != "won" or state in ["won", "end"]:
				draw_colored_polygon(Art.snipped(p + Vector2(18, 20), 15, 12), RED if state not in ["won", "end"] else GREEN)
				Art.text(self, str(i + 1), p + Vector2(18, 20), 18, CREAM)
		if hop_on > 0 and moving_n > 0: for i in hop_on: Fam.fit(self, _person(riders + i), stop_at(i), Vector2(64, 64))
		if q.get("act", false) and moving_n < 0: for i in absi(moving_n) - hop_on - tosses.size(): Fam.fit(self, _person(i + 3), stop_at(i), Vector2(64, 64))
		if hop_on > 0 and bus_t > 1.4: hand((bus_seat(riders - 1) if moving_n < 0 else stop_at(hop_on - 1)) - Vector2(0, 20))
	# The story in numbers, as it goes
	var s := str(q.start)
	for i in maxi(0, bus_step): s += (" + " if q.steps[i] > 0 else " \u2212 ") + str(absi(q.steps[i]))
	if state in ["won", "end"]: sum_at(s + " = %d" % q.answer, Rect2(size.x / 2 - 280, 150, 560, 88), GREEN)
	elif bus_step >= 0 and not q.get("numbers", false): sum_at(s + (" = ?" if state == "play" else ""), Rect2(size.x / 2 - 230, 154, 460, 80), CREAM)
	if state == "play" and q.slips: help("pick%d" % q.choices.find(q.answer))

func title() -> String:
	if q.toy == "crew":
		if state == "move": return "Tap %d to get %s" % [absi(moving_n), "on" if moving_n > 0 else "off"]
		if state == "tell" and bus_step > 0: return "%d %s" % [absi(moving_n), "get on" if moving_n > 0 else "get off"]
		if state == "tell": return "%d on the bus" % q.start
	return super()

# ---- two buses
func start_compare() -> void: pass
func build_compare() -> void:
	if state in ["play", "busy"]: row(q.choices, answer_n)

func draw_compare() -> void:
	var gy := floor_y()
	var s := minf(56, (size.x - 360) / float(q.big))
	for b in 2:
		var n: int = [q.big, q.small][b]
		var y := gy - 210 + b * 150.0
		var r := Rect2(180, y - 46, maxf(n * s + 150, 260), 98)
		for k in 2: draw_colored_polygon(Art.snipped(Vector2(r.position.x + 60 + k * (r.size.x - 130), y + 54), 24, 14), INK)
		Art.panel(self, r, Color(["c4472d", "2f5d8a"][b]))
		draw_rect(Rect2(r.end.x - 48, r.position.y + 14, 34, 54), Color("cfe3e2"))
		draw_rect(Rect2(r.position.x + 74, r.position.y + 12, n * s + 8, 62), Color("cfe3e2"))
		Art.text(self, str(n), Vector2(r.position.x + 40, y - 2), 44, CREAM)
		for i in n:
			var p := Vector2(r.position.x + 80 + (i + 0.5) * s, y - 2)
			Fam.fit(self, _person(i + b), p, Vector2.ONE * (s - 4))
			if b == 0 and i >= q.small and (state in ["won", "end"] or q.slips): draw_arc(p, s * 0.5, 0, TAU, 24, GOLD, 6, true)
	if state in ["won", "end"]: sum_at("%d \u2212 %d = %d" % [q.big, q.small, q.answer], Rect2(size.x / 2 - 220, 146, 440, 80), GREEN)
	elif q.slips: help("pick%d" % q.choices.find(q.answer))

# ---------------------------------------------------------------- somebody, or something, high up on the building
var plan := {}
var walk := 0.0
var going := false

func start_floors() -> void: pass
func build_floors() -> void:
	if state in ["play", "busy"]: row(q.choices, answer_floor)

func answer_floor(v: int) -> void:
	if not ready_now(): return
	if v == q.answer: good(q.won, 3.0)
	else: bad(v, ["mk_countup"] + range(q.gap).map(func(k): return "n_%d" % (q.first + k)), "Count up with me.", 1.4)

func draw_floors() -> void:
	var gy := floor_y()
	var tall := (gy - 176) / 5.0
	var x := size.x / 2 + 40
	draw_rect(Rect2(x - 200, gy - tall * 5 - 6, 400, tall * 5 + 6), Color("7a3e5d"))
	for i in 5:
		var y := gy - (i + 1) * tall
		draw_rect(Rect2(x - 190, y + 4, 380, tall - 6), Color("c9a27a") if i % 2 else Color("d8b48c"))
		var hole: bool = i == q.gap
		var open: bool = hole and state not in ["won", "end"]
		Art.panel(self, Rect2(x - 180, y + 10, 108, tall - 18), GOLD if hole else CREAM)
		Art.text(self, "?" if open else str(q.first + i), Vector2(x - 126, y + tall / 2), 44, INK)
		for k in 2: draw_rect(Rect2(x - 40 + k * 112, y + 14, 88, tall - 28), Color("8fc0c4"))
		if hole: Fam.fit(self, Fam.pic("res://art/e_%s.png" % q.who), Vector2(x + 60, y + tall / 2 + (0.0 if Art.calm() else sin(t * 5) * 3)), Vector2(tall, tall) * 0.9)
	# The ladder goes up when the floor is found
	var up := clampf(anim * 0.9, 0, 1) if state in ["won", "end"] else 0.0
	var foot := Vector2(x - 330, gy - 60)
	var top := foot.lerp(Vector2(x - 200, gy - (q.gap + 0.5) * tall), 0.2 + 0.8 * up)
	Art.ladder(self, foot, top, 38, maxi(4, roundi(foot.distance_to(top) / 30)), 8)
	vehicle("fire_truck", Vector2(x - 390, gy + 14), 300)
	if up > 0.1: Fam.stand(self, "res://blocky/assets/art/pilot_%d.png" % Fam.kid_pilot(), foot.lerp(top, up) + Vector2(0, 10), 86)
	if state == "play" and q.slips: help("pick%d" % q.choices.find(q.answer))

# ---- walking along the ladder
func start_climb() -> void:
	plan = {}
	for s in q.steps: plan[s] = 0
	walk = q.start
	going = false

func planned() -> int:
	var n := 0
	for s in plan: n += s * plan[s]
	return n

func build_climb() -> void:
	if state != "play" and state != "busy": return
	var up: bool = q.goal > q.start
	var x := size.x / 2 - (310 if q.steps.size() == 1 else 500)
	for i in q.steps.size():
		var s: int = q.steps[i]
		add("less%d" % s, Rect2(x, size.y - 140, 104, 116), "", "-", Color("d9692a"), set_plan.bind(s, -1), 64)
		add("more%d" % s, Rect2(x + 252, size.y - 140, 104, 116), "plus", "", BLUE, set_plan.bind(s, 1))
		x += 380
	add("go", Rect2(x + 10, size.y - 146, 250, 128), "check", "Go!", GREEN, climb, 50)
	btns["go"].disabled = planned() == 0
	if up: pass

func set_plan(s: int, by: int) -> void:
	if not ready_now() or going: return
	var room: int = q.hi - q.start if q.goal > q.start else q.start - q.lo
	if plan[s] + by < 0 or planned() + s * by > room: return
	plan[s] += by
	Sound.play("pop", 0.8 + plan[s] * 0.05)
	Sound.say(["n_%d" % (plan[s] * s)] if plan[s] else [])
	build()

func climb() -> void:
	if not ready_now() or planned() == 0: return
	going = true
	state = "busy"
	wait = 0
	Sound.play("jump")

func move_climb(d: float) -> void:
	if not going: return
	var way := 1 if q.goal > q.start else -1
	var to: float = q.start + way * planned()
	var speed := maxf(3.0, planned() / 1.6)
	var was := int(walk / (10 if q.steps[0] == 10 else 1))
	walk = move_toward(walk, to, d * speed)
	if int(walk / (10 if q.steps[0] == 10 else 1)) != was: Sound.play("tap", 1.2)
	if is_equal_approx(walk, to):
		going = false
		if int(to) == q.goal: good(q.won, 3.2)
		else:
			var far: bool = absi(int(to) - q.start) > absi(q.goal - q.start)
			bad(null, ["mk_landed", "n_%d" % int(to)] + (["mr_over"] if far else ["mr_short"]), "%d is too far!" % int(to) if far else "%d is not far enough." % int(to), 1.6)
			then = func():
				walk = q.start
				state = "play"
				build()

# The ladder leans from the street up to a roof. Every rung is a number: one for each, or one for every five when it goes to 100.
func line_at(v: float) -> Vector2:
	var half := 300.0 if q.hi > 10 else 270.0
	var a := Vector2(size.x / 2 - half, floor_y() - 74)
	var b := Vector2(size.x / 2 + half, 196)
	return a.lerp(b, (v - q.lo) / float(q.hi - q.lo))

func rung_step() -> int: return 5 if q.hi == 100 else 1

func draw_climb() -> void:
	sky()
	var gy := floor_y()
	var a := line_at(q.lo)
	var b := line_at(q.hi)
	var u := (b - a).normalized()
	var side := Vector2(-u.y, u.x)   # away from the climber, down and to the right
	var wide := 58.0
	# The building that holds the ladder up
	var wall := b.x + 62
	var deep := minf(250, size.x - 76 - wall)
	var home := Rect2(wall, b.y + 6, deep, gy - b.y - 6)
	Art.panel(self, home, Color("c9705a"))
	for r in int(home.size.y / 92): for c in 2: draw_rect(Rect2(wall + deep * (0.12 + c * 0.43), home.position.y + 34 + r * 92, deep * 0.33, 54), Color("8fc0c4") if (r + c) % 3 else GOLD)
	Art.panel(self, Rect2(wall - 26, b.y - 18, deep + 52, 34), Color("7a3e5d"))
	vehicle("fire_truck", Vector2(a.x - 178, gy + 10), 220)
	var step := rung_step()
	Art.ladder(self, a, b, wide, (q.hi - q.lo) / step, 58, 2 if step == 5 else (10 if q.hi > 10 else 0))
	for v in range(q.lo, q.hi + 1, 10 if step == 5 else 1):
		if v != q.goal or q.hi > 10: Art.text(self, str(v), line_at(v) + side * (wide / 2 + 28), 24 if q.hi > 10 else 34, INK)
	var goal := line_at(q.goal)
	var far: bool = q.hi > 10
	var tag := goal + side * (wide / 2 + (72 if far else 28))
	if far and q.goal % (10 if step == 5 else 1): draw_line(goal + side * (wide / 2 + 6), tag, RED, 5, true)
	Art.panel(self, Rect2(tag.x - 30, tag.y - 21, 60, 42), RED)
	Art.text(self, str(q.goal), tag, 30, CREAM)
	var over: bool = state in ["won", "end"]
	Fam.fit(self, Fam.pic("res://art/e_%s.png" % q.who), goal + Vector2(54 if over else 0, -40 - (0.0 if Art.calm() else absf(sin(t * 4)) * 6)), Vector2(78, 78))
	# The plan as jumps. The first climbs show them, later ones only after a miss.
	var way := 1 if q.goal > q.start else -1
	if job.level < 2 or q.slips or going or state in ["won", "end"]:
		var v: float = q.start
		for s in q.steps: for k in plan[s]:
			var from := line_at(v)
			v += s * way
			if v < q.lo or v > q.hi: break
			var to := line_at(v)
			var pts := PackedVector2Array()
			for i in 13: pts.append(from.lerp(to, i / 12.0) - side * (wide / 2 + 12 + sin(PI * i / 12.0) * clampf(from.distance_to(to) * 0.5, 12, 56)))
			draw_polyline(pts, GOLD if s == 1 or q.steps.size() == 1 else Color("d9692a"), 6, true)
	var hop := 0.0 if Art.calm() or not going else absf(sin(walk * PI)) * 22
	Fam.stand(self, "res://blocky/assets/art/pilot_%d.png" % Fam.kid_pilot(), line_at(walk) + Vector2(-10 if over else 0, 8 - hop), 96)
	for i in q.steps.size():
		var s: int = q.steps[i]
		if not btns.has("less%d" % s) or not is_instance_valid(btns["less%d" % s]): continue
		var x: float = btns["less%d" % s].position.x
		Art.panel(self, Rect2(x + 110, size.y - 140, 136, 112), CREAM)
		Art.text(self, ("+" if way > 0 else "\u2212") + str(plan[s] * s), Vector2(x + 178, size.y - 86), 50, INK)
	if state in ["won", "end"]: sum_at("%d %s %d = %d" % [q.start, "+" if way > 0 else "\u2212", absi(q.answer), q.goal], Rect2(60, 140, 440, 84), GREEN)
	elif state == "play":
		var left := absi(q.answer) - planned()
		if left == 0: help("go")
		elif left < 0: help("less%d" % q.steps.back())
		else: help("more%d" % (q.steps[0] if left >= q.steps[0] else q.steps.back()))

# ---- two ladders side by side
func start_feet() -> void: pass
func build_feet() -> void:
	if state in ["play", "busy"]: row(q.choices, answer_n)

func draw_feet() -> void:
	sky()
	var gy := floor_y()
	var k: float = (size.x - 330) / float(q.long)
	for i in 2:
		var n: int = [q.long, q.short][i]
		var y := gy - 220 + i * 130.0
		Art.ladder(self, Vector2(170, y), Vector2(170 + n * k, y), 60, n, 0, 10)   # one space between rungs for each foot
		Art.panel(self, Rect2(36, y - 36, 118, 72), Color(["c4472d", "2f5d8a"][i]))
		Art.text(self, "%d ft" % n, Vector2(95, y), 36, CREAM)
	var a := Vector2(170 + q.short * k, gy - 90)
	draw_dashed_line(Vector2(a.x, gy - 264), Vector2(a.x, gy - 40), RED, 5, 12)
	var r := Rect2(a.x + 8, gy - 122, (q.long - q.short) * k - 8, 64)
	draw_rect(r, Color(GOLD, 0.55))
	draw_rect(r, RED, false, 5)
	Art.text(self, "?" if state not in ["won", "end"] else "%d ft" % q.answer, r.get_center(), 44, INK)
	if state in ["won", "end"]: sum_at("%d \u2212 %d = %d" % [q.long, q.short, q.answer], Rect2(size.x / 2 - 220, 146, 440, 80), GREEN)
	elif q.slips: help("pick%d" % q.choices.find(q.answer))

# ---------------------------------------------------------------- clocks
var time := 0.0
var held := ""
func start_clock() -> void:
	time = 0
	held = ""

func face_at() -> Vector2: return Vector2(size.x / 2 - 230, (floor_y() + 130) / 2 + 10)
func face_r() -> float: return minf(210, (floor_y() - 150) / 2) if q.step == 60 else minf(160, (floor_y() - 150) / 2.75)

func build_clock() -> void:
	if state != "play" and state != "busy": return
	var x := size.x / 2 + 60
	var y := 280.0 if q.step < 60 else 350.0
	for r in 1 if q.step == 60 else 2: for s in 2:
		add(["hour", "min"][r] + str(s), Rect2(x + s * 330, y + r * 134, 112, 108), ["back", "next"][s], "", [RED, BLUE][r], turn.bind([60, q.step][r] * (s * 2 - 1), r == 1))
	add("go", Rect2(size.x / 2 - 150, size.y - 146, 300, 128), "check", "Go!", GREEN, check_clock, 56)

func turn(by: int, minutes: bool) -> void:
	if not ready_now(): return
	if minutes: time = int(time / 60) * 60 + posmod(int(time) % 60 + by, 60)
	else: time = posmod(int(time) + by, 720)
	Sound.play("pop")
	Sound.say(["tis_%d" % int(time)])

## The hands can be pulled around with a finger, too.
func grab_hand(p: Vector2) -> void:
	if state != "play" or p.distance_to(face_at()) > face_r() + 24: return
	idle = 0
	var a := (p - face_at()).angle() + PI / 2
	var h := time / 720.0 * TAU
	var m := fmod(time, 60) / 60.0 * TAU
	held = "hour" if q.step == 60 or absf(angle_difference(a, h)) < absf(angle_difference(a, m)) and p.distance_to(face_at()) < face_r() * 0.72 else "min"
	pull_hand(p)

func pull_hand(p: Vector2) -> void:
	if held == "" or state != "play": return
	var a := fposmod((p - face_at()).angle() + PI / 2, TAU) / TAU
	var was := time
	if held == "hour": time = posmod(roundi(a * 12), 12) * 60 + (int(time) % 60)
	else:
		var m := posmod(roundi(a * 60 / q.step) * q.step, 60)
		# Going past the top moves the hour, like on a real clock
		var old := int(time) % 60
		var h := int(time) / 60
		if old > 40 and m < 20: h += 1
		elif old < 20 and m > 40: h -= 1
		time = posmod(h * 60 + m, 720)
	if int(was) != int(time):
		Sound.play("tap", 1.3)
		Sound.say(["tis_%d" % int(time)])

func check_clock() -> void:
	if not ready_now(): return
	if int(time) == posmod(q.goal, 720): good(q.won, 3.2)
	else:
		var hour_ok := int(time) / 60 == posmod(q.goal, 720) / 60
		bad(null, ["mk_itsays", "tis_%d" % int(time)] + (["mk_minutehand"] if hour_ok else ["mk_hourhand"]), "Look at the long hand." if hour_ok else "Look at the short hand.")

func door(c: Vector2, open: float) -> void:
	draw_rect(Rect2(c.x - 74, c.y - 196, 148, 196), CREAM)
	draw_rect(Rect2(c.x - 62, c.y - 186, 124, 186), Color("3b3a48") if open > 0 else Color("4e7f4b"))
	if open > 0:
		Fam.fit(self, _person(job.at * 3 + 1), c + Vector2(0, -52), Vector2(96, 96))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-62, -186), c + Vector2(lerpf(62, -34, open), -174), c + Vector2(lerpf(62, -34, open), 6), c + Vector2(-62, 0)]), Color("4e7f4b"))
	else: draw_circle(c + Vector2(44, -90), 7, GOLD)

func draw_clock() -> void:
	var c := face_at()
	Art.clock(self, c, face_r(), time, true, q.step < 60)
	mail_door()
	if state in ["won", "end"]: return
	var y := 334.0 if q.step < 60 else 404.0
	var x := size.x / 2 + 281
	card(Rect2(x - 98, y - 38, 196, 76), "Hour", 44)
	if q.step < 60: card(Rect2(x - 98, y + 96, 196, 76), "Minutes", 40)
	Art.panel(self, Rect2(x - 130, 158, 260, 92), CREAM)
	Art.text(self, Levels.show("clock", q.goal) if job.level != 5 or q.slips else "?", Vector2(x, 204), 60, INK)
	var dh: int = posmod(q.goal / 60 - int(time) / 60, 12)
	if dh: help("hour1" if dh <= 6 else "hour0")
	elif int(time) % 60 != q.goal % 60: help("min1")
	else: help("go")

## The letter flies out of the truck and through the door.
func mail_door() -> void:
	if state not in ["won", "end"]: return
	var c := Vector2(size.x / 2 + 330, floor_y())
	door(c, clampf(anim * 2 - 0.6, 0, 1))
	vehicle("mail_truck", Vector2(size.x / 2 + 80, floor_y() + 10), 200)
	var f := clampf(anim * 1.2 - 1.0, 0, 1)
	if f > 0 and f < 1: Fam.fit(self, Art.pic("e_mail"), Vector2(size.x / 2 + 110, floor_y() - 90).lerp(c - Vector2(0, 80), f) - Vector2(0, sin(f * PI) * 90), Vector2(70, 70))

func start_tower() -> void: pass
func build_tower() -> void:
	if state in ["play", "busy"]: row(q.choices, func(v: int):
		if not ready_now(): return
		if v == q.answer: good(q.won, 3.2)
		else: bad(v, ["mk_shortfirst"], "Short hand first, then the long hand.", 1.0), 250, func(on: Btn, c: Vector2, v: int): Art.text(on, Levels.show("clock", v), c, 58, CREAM))
	for i in 3: if btns.has("pick%d" % i): btns["pick%d" % i].set_meta("read", Levels.show("clock", q.choices[i]))

func draw_tower() -> void:
	var gy := floor_y()
	var c := Vector2(size.x / 2, 318)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 190, 190), Vector2(c.x, 116), Vector2(c.x + 190, 190)]), Color("7a3e5d"))
	draw_rect(Rect2(c.x - 160, 188, 320, gy - 188), Color("b98a5f"))
	for i in 7: draw_line(Vector2(c.x - 160, 226 + i * 50), Vector2(c.x + 160, 226 + i * 50), Color(0, 0, 0, 0.1), 3)
	Art.clock(self, c + Vector2(0, 10), 136, q.time, true, true)
	mail_door()
	if state == "play" and q.slips: help("pick%d" % q.choices.find(q.answer))

func start_ampm() -> void: pass
func build_ampm() -> void:
	if state in ["play", "busy"]:
		row(q.choices, func(v: String):
			if not ready_now(): return
			if v == q.answer: good(q.won, 3.4)
			else: bad(v, ["mk_whichday"], "a.m. is before lunch. p.m. is after.", 1.2), 420, func(on: Btn, c: Vector2, v: String):
			Fam.fit(on, Art.pic("e_sun" if v == "a" else "e_moon"), c - Vector2(120, 0), Vector2(90, 90))
			Art.text(on, "a.m." if v == "a" else "p.m.", c + Vector2(50, 0), 60, CREAM))
		for i in 2: btns["pick%d" % i].set_meta("read", ["Morning", "After lunch"][i])

func draw_ampm() -> void:
	var c := Vector2(size.x / 2, (floor_y() + 140) / 2)
	Art.panel(self, Rect2(c.x - 470, c.y - 170, 440, 340), CREAM)
	pin(q.pic, c - Vector2(250, 0), 270)
	Art.clock(self, c + Vector2(230, 0), 168, q.time, true, false)
	if state in ["won", "end"]: sum_at(Levels.show("clock", q.time) + (" a.m." if q.answer == "a" else " p.m."), Rect2(size.x / 2 - 190, size.y - 140, 380, 100), GREEN)
	elif q.slips: help("pick%d" % q.choices.find(q.answer))
