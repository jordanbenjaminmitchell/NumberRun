extends Control
## A number job at the end of a rescue. The question is said out loud, shown as a big number, and drawn as something to count.
## A miss never ends the job: it shows what happened and lets the child try again.
const Fam = preload("res://scripts/Fam.gd")
const KINDS := ["house", "tank", "load", "crew", "ladder", "clock"]
const ABOUT := {house = ["police_car", "Find the House"], tank = ["fire_truck", "Fill the Tank"], load = ["dump_truck", "Load the Truck"], crew = ["ambulance", "Give a Ride"], ladder = ["fire_truck", "Climb to the Cat"], clock = ["mail_truck", "Mail on Time"]}
const TOP := 5
const PEOPLE := ["128102", "128103", "128104", "128105", "128116", "128117", "129490", "129489"]
const INK := Color("2a2622")
const WATER := Color("57879a")
const GREEN := Color("4e7f4b")
const RED := Color("c4472d")
var game
var job := {}
var t := 0.0
var idle := 0.0
var state := "play"          # play, busy, won
var shown := 0.0             # the water or the climber, on the way to its new place
var wait := 0.0
var then := Callable()
var btns := {}
var counting := -1.0         # counts the rocks out loud, one by one
var wrong := {}              # answers that were tried

# ---------------------------------------------------------------- making a job
static func level() -> int:
	var known: int = Save.cfg.get_value("math", "level", -1)
	if known >= 0: return mini(known, TOP)
	# The first guess comes from how far the player is in Number Journey
	var at := Save.frontier("num")
	return 0 if at <= 4 else 1 if at <= 9 else 2 if at <= 16 else 3

static func shift(by: int) -> void:
	Save.cfg.set_value("math", "level", clampi(level() + by, 0, TOP))
	Save.write()

static func up_next() -> String:
	return KINDS[int(Save.cfg.get_value("math", "next", 0)) % KINDS.size()]

static func make(kind: String, l := -1) -> Dictionary:
	if l < 0: l = level()
	var j := {kind = kind, level = l, slips = 0, right = false, fact = ""}
	match kind:
		"house":
			var lo: int = [1, 1, 10, 10, 20, 20][l]
			var hi: int = [6, 10, 20, 50, 99, 99][l]
			j.answer = randi_range(lo, hi)
			var near: Array = []
			# The hard ones look alike: 27 and 72, or 34 and 44
			if l >= 3:
				var flip: int = (j.answer % 10) * 10 + j.answer / 10
				near = [flip, j.answer + 10, j.answer - 10, j.answer + 1]
			else: near = [j.answer + 1, j.answer - 1, j.answer + 2, j.answer + 3, j.answer - 2]
			near = near.filter(func(n): return n >= 1 and n <= 100 and n != j.answer)
			if l < 3: near.shuffle()
			j.choices = [j.answer, near[0], near[1] if near[1] != near[0] else near[2]]
			j.choices.shuffle()
		"tank":
			j.top = [10, 10, 20, 20, 50, 100][l]
			j.steps = [[1, 2], [1, 2, 3], [1, 2, 5], [1, 2, 5], [1, 5, 10], [1, 5, 10, 20]][l]
			var gap := randi_range([2, 3, 4, 6, 8, 15][l], [4, 6, 9, 12, 26, 45][l])
			j.goal = randi_range(gap + 1, j.top)
			j.start = j.goal - gap
			j.now = j.start
			j.poured = []
			if j.goal <= 20: j.fact = "%d+%d" % [j.start, gap]
		"load":
			if l < 3: j.goal = randi_range([3, 5, 10][l], [5, 10, 18][l])
			else:
				j.groups = randi_range(2, [3, 4, 5][l - 3])
				j.each = [2, 3, 4, 5].slice(0, l - 1).pick_random()
				j.goal = j.groups * j.each
				j.fact = "%dx%d" % [j.groups, j.each]
			j.beds = []
			for i in j.get("groups", 1): j.beds.append(0)
		"crew":
			j.all = randi_range([3, 5, 8, 11, 13, 15][l], [5, 10, 14, 18, 20, 20][l])
			j.ride = randi_range(1, mini(j.all - 1, [2, 4, 6, 8, 9, 10][l]))
			j.answer = j.all - j.ride
			j.fact = "%d-%d" % [j.all, j.ride]
			j.choices = _around(j.answer, 1, 20)
		"ladder":
			j.goal = randi_range([4, 6, 10, 13, 18, 22][l], [6, 10, 18, 20, 25, 30][l])
			j.answer = randi_range([1, 2, 3, 4, 5, 6][l], mini(j.goal - 1, [3, 5, 8, 9, 12, 15][l]))
			j.start = j.goal - j.answer
			j.choices = _around(j.answer, 1, 20)
			if j.goal <= 20: j.fact = "%d+%d" % [j.start, j.answer]
		"clock":
			j.step = [60, 30, 15, 15, 5, 5][l]
			j.goal = randi_range(1, 11) * 60 + (randi_range(1 if l else 0, 60 / j.step - 1) * j.step if l else 0)
			j.now = 0
	return j

## The answer with two close ones, in order from small to big.
static func _around(n: int, lo: int, hi: int) -> Array:
	var pool: Array = [n - 1, n + 1, n + 2, n - 2].filter(func(x): return x >= lo and x <= hi)
	pool.shuffle()
	var out := [n, pool[0], pool[1]]
	out.sort()
	return out

## Two clean jobs in a row make the next ones harder. Two or more slips make them easier.
static func done(j: Dictionary) -> void:
	Save.cfg.set_value("math", "next", (KINDS.find(j.kind) + 1) % KINDS.size())
	var run: int = Save.cfg.get_value("math", "run", 0)
	run = run + 1 if j.slips == 0 else 0
	var l := level()
	if run >= 2 and l < TOP:
		l += 1
		run = 0
	elif j.slips >= 2 and l > 0: l -= 1
	Save.cfg.set_value("math", "level", l)
	Save.cfg.set_value("math", "run", run)
	if j.fact != "": Save.note(j.fact, j.slips == 0)
	Save.fam_add("math")

# ---------------------------------------------------------------- pictures shared with the map and the menu
## The sign that means numbers are coming: 1 2 3 on three little cards.
static func badge(q: CanvasItem, at: Vector2, k: float) -> void:
	for i in 3:
		var p := at + Vector2((i - 1) * 38, -6 if i == 1 else 4) * k
		q.draw_colored_polygon(Art.snipped(p, 27 * k, 14), Color("fbf3e0"))
		Art.number(q, i + 1, p + Vector2(0, 17) * k, 34 * k)

static func house(q: CanvasItem, at: Vector2, k: float, n: String, wall: Color) -> void:
	q.draw_colored_polygon(PackedVector2Array([at + Vector2(-66, -20) * k, at + Vector2(0, -76) * k, at + Vector2(66, -20) * k]), Color("7a3e5d"))
	q.draw_rect(Rect2(at + Vector2(-52, -22) * k, Vector2(104, 84) * k), wall)
	q.draw_rect(Rect2(at + Vector2(-40, -10) * k, Vector2(80, 58) * k), Color("fbf3e0"))
	Art.text(q, n, at + Vector2(0, 19) * k, int(48 * k), INK)

static func sample(q: CanvasItem, kind: String, c: Vector2) -> void:
	match kind:
		"house": house(q, c, 1.0, "7", Color("8fc0c4"))
		"tank":
			var r := Rect2(c + Vector2(-34, -58), Vector2(68, 116))
			q.draw_rect(r.grow(6), Color("59606e"))
			q.draw_rect(r, Color("fbf3e0"))
			q.draw_rect(Rect2(r.position + Vector2(0, 58), Vector2(68, 58)), WATER)
			q.draw_line(r.position + Vector2(-14, 24), r.position + Vector2(82, 24), RED, 6)
			Art.text(q, "+", c + Vector2(0, 28), 44, Color("fbf3e0"))
		"load": for i in 5: Fam.fit(q, Art.pic("w_rock"), c + Vector2((i % 3 - 1) * 50 + (25 if i > 2 else 0), 26 - (i / 3) * 44), Vector2(56, 56))
		"crew": for i in 4: Fam.fit(q, _person(i), c + Vector2((i % 2 - 0.5) * 66, (i / 2 - 0.5) * 66), Vector2(60, 60), Color.WHITE if i < 3 else Color(1, 1, 1, 0.35))
		"ladder":
			for i in 4: q.draw_rect(Rect2(c + Vector2(-72 + i * 36, 50 - i * 26), Vector2(36, 12 + i * 26)), Color("d9692a"))
			Fam.fit(q, Fam.pic("res://siren/art/128008.png"), c + Vector2(50, -56), Vector2(50, 50))
		"clock": Art.clock(q, c, 58, 180.0)

static func _person(i: int) -> Texture2D:
	return Fam.pic("res://siren/art/%s.png" % PEOPLE[i % PEOPLE.size()])

## Six stars that fill up as the jobs get harder.
static func stars(q: CanvasItem, at: Vector2) -> void:
	for i in TOP + 1: Art.star(q, at + Vector2((i - TOP / 2.0) * 34, 0), 15, i <= level())

## What to do, across the top while driving.
static func banner(m) -> void:
	badge(m.ui, Vector2(452, 60), 0.8)
	var j: Dictionary = m.math
	m.label("Find house %d" % j.answer if j.kind == "house" else ABOUT[j.kind][1], 506, 76, 376, 38 if j.kind == "house" else 32)

## Every numbered house shows where it is, also from far away.
static func paint_houses(m) -> void:
	for i in m.math_sites.size():
		var q: Dictionary = m.math_sites[i]
		var at: Vector2 = m.on_ui(Vector3(q.at.x, 2.6, q.at.z))
		var side := at.clamp(Vector2(96, 206), Vector2(1030 if m.hud_retract < 0.5 and m.gm.profile.get("minimap", true) else 1184, 474))
		var far := side.distance_to(at) > 4
		var bob := 0.0 if Art.calm() else sin(m.clock * 4 + i) * 5
		if far:
			var d := (at - side).normalized()
			var tip := side + d * 92
			var n := Vector2(-d.y, d.x) * 26
			m.ui.draw_colored_polygon(PackedVector2Array([tip, side + d * 56 + n, side + d * 56 - n]), RED)
		house(m.ui, side + Vector2(0, bob), 0.95 if far else 1.25, str(q.n), Color(["f6d68a", "8fc0c4", "e4848e"][i]))

# ---------------------------------------------------------------- the job itself
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	shown = job.get("now", job.get("start", 0))
	build()
	Sound.say(ask())

func ask() -> Array:
	match job.kind:
		"tank": return ["mr_tank", "have_%d" % job.now, "get_%d" % job.goal]
		"load": return ["mr_trucks", "gr_%d_%d" % [job.groups, job.each]] if job.has("groups") else ["mr_load_%d" % job.goal]
		"crew": return ["mr_people_%d" % job.all, "mr_ride_%d" % job.ride, "mr_left"]
		"ladder": return ["mr_step_%d" % job.goal, "mr_climb"]
		"clock": return ["mr_clock", "tget_%d" % (job.goal % 720)]
	return []

func words() -> String:
	match job.kind:
		"tank": return "Fill the tank to %d" % job.goal
		"load": return "Put %d in each truck" % job.each if job.has("groups") else "Load %d rocks" % job.goal
		"crew": return "%d people. %d get a ride. How many are left?" % [job.all, job.ride]
		"ladder": return "The cat is on step %d. How many more?" % job.goal
		"clock": return "Set the clock to %s" % Levels.show("clock", job.goal)
	return ""

func mid() -> float: return size.x / 2

func add(key: String, r: Rect2, icon: String, label: String, c: Color, act: Callable, px := 44) -> Btn:
	var b := Btn.make(r, icon, label, c, act)
	b.size_px = px
	add_child(b)
	btns[key] = b
	return b

func build() -> void:
	for c in get_children(): c.queue_free()
	btns.clear()
	var cx := mid()
	add("home", Rect2(cx - 614, 20, 88, 88), "home", "", Color("2a7f7a"), func(): game.open_math())
	add("say", Rect2(cx + 526, 20, 88, 88), "voice", "", Color("7a3e5d"), func():
		idle = 0
		Sound.say(ask()))
	if state == "won": return
	match job.kind:
		"tank":
			for i in job.steps.size():
				var n: int = job.steps[i]
				var w: float = 600.0 / job.steps.size()
				add("pick%d" % i, Rect2(cx - 90 + i * w, 470, w - 16, 190), "", "+%d" % n, Color("2f5d8a"), pour.bind(n), 70)
		"load":
			if job.has("groups"):
				var w: float = 1060.0 / job.groups
				for i in job.groups:
					var x: float = cx - 530 + i * w + w / 2
					add("more%d" % i, Rect2(x + 4, 524, 92, 74), "plus", "", Color("2f5d8a"), put.bind(i, 1))
					add("less%d" % i, Rect2(x - 96, 524, 92, 74), "", "-", Color("d9692a"), put.bind(i, -1), 60)
				add("go", Rect2(cx - 150, 612, 300, 88), "check", "Go!", GREEN, check_load)
			else:
				var b := add("more0", Rect2(cx - 520, 440, 300, 230), "", "Rock", Color("8a5a3a"), put.bind(0, 1), 40)
				b.draw_more = func(q: Btn, c: Vector2): for i in 6: Fam.fit(q, Art.pic("w_rock"), c + Vector2([-60, 0, 60, -30, 30, 0][i], [6, 6, 6, -36, -36, -72][i]), Vector2(74, 74))
				b.label = ""
				add("less0", Rect2(cx - 190, 560, 150, 110), "", "-", Color("d9692a"), put.bind(0, -1), 80)
				add("go", Rect2(cx + 240, 560, 290, 110), "check", "Go!", GREEN, check_load, 52)
		"crew", "ladder":
			for i in 3:
				var n: int = job.choices[i]
				add("pick%d" % i, Rect2(cx - 330 + i * 226, 556, 208, 130), "", ("+%d" if job.kind == "ladder" else "%d") % n, Color("8d867b") if wrong.has(n) else Color("2f5d8a"), answer.bind(n), 72)
		"clock":
			var y := 300.0 if job.step < 60 else 380.0
			for r in 1 if job.step == 60 else 2:
				for s in 2: add(["hour", "min"][r] + str(s), Rect2(cx + 60 + s * 330, y + r * 140, 120, 112), ["back", "next"][s], "", [RED, Color("2f5d8a")][r], turn.bind([60, job.step][r] * (s * 2 - 1), r == 1))
			add("go", Rect2(cx + 130, 596, 300, 96), "check", "Go!", GREEN, check_clock, 52)

## Holds everything still for a moment, then goes on.
func later(secs: float, what: Callable) -> void:
	state = "busy"
	wait = secs
	then = what

func ready_now() -> bool:
	idle = 0
	return state == "play"

func slip() -> void:
	job.slips += 1
	GameManager.haptic(20)
	Sound.play("bump")

func win(lines: Array) -> void:
	state = "won"
	build()
	GameManager.haptic(30)
	Sound.play("win")
	Sound.say(lines)
	wait = 2.8
	then = func():
		done(job)
		game.math_solved()

# ---- the water tank
func pour(n: int) -> void:
	if not ready_now(): return
	Sound.play("plus")
	if job.now + n > job.goal:
		var back: int = job.now
		job.now = mini(job.now + n, job.top)
		slip()
		Sound.say(["mr_spill", "have_%d" % back, "get_%d" % job.goal])
		later(1.5, func():
			job.now = back
			state = "play")
		return
	job.now += n
	job.poured.append(n)
	if job.now == job.goal: win(["now_%d" % job.now, "yes0"])
	else: Sound.say(["now_%d" % job.now])

# ---- rocks
func put(bed: int, n: int) -> void:
	if not ready_now(): return
	var most := 10 if job.has("groups") else 20
	var v := clampi(job.beds[bed] + n, 0, most)
	if v == job.beds[bed]: return
	job.beds[bed] = v
	Sound.play("thud" if n > 0 else "minus", 1.1 if n > 0 else 1.0)
	# The youngest hear every rock counted
	if job.level == 0 and v > 0: Sound.say(["now_%d" % v] if n < 0 else ["w_%d" % v])

func check_load() -> void:
	if not ready_now(): return
	if job.has("groups"):
		if job.beds.all(func(v): return v == job.each):
			var line := "tm_%d_%d" % [job.groups, job.each]
			win([line if ResourceLoader.exists("res://voice/%s.mp3" % line) else "yes0"])
			return
		slip()
		Sound.say(["mr_trucks", "gr_%d_%d" % [job.groups, job.each]])
		later(1.0, func(): state = "play")
		return
	if job.beds[0] == job.goal:
		win(["now_%d" % job.goal, "yes0"])
		return
	# Count what is there, so the child hears why
	slip()
	if job.beds[0] == 0:
		Sound.say(ask())
		later(0.6, func(): state = "play")
		return
	Sound.say(["mr_count"])
	counting = -1.6
	state = "busy"
	wait = 999

func count_on(d: float) -> void:
	var was := int(floor(counting))
	counting += d / 0.62
	var now := int(floor(counting))
	if now != was and now >= 0:
		if now < job.beds[0]: Sound.say(["w_%d" % (now + 1)])
		elif now == job.beds[0]:
			Sound.say(["have_%d" % job.beds[0], "mr_load_%d" % job.goal])
			wait = 0
			state = "play"
			idle = 0
	if counting > job.beds[0] + 4: counting = -1.0

# ---- people and the ladder
func answer(n: int) -> void:
	if not ready_now(): return
	if job.kind == "ladder":
		job.now = job.start + n
		state = "busy"
		wait = 999
		job.climb = n
		Sound.play("jump")
		return
	if n == job.answer:
		job.right = true
		var line := "eq_%d_m%d" % [job.all, job.ride]
		win([line if ResourceLoader.exists("res://voice/%s.mp3" % line) else "yes0"])
		return
	wrong[n] = true
	slip()
	Sound.say(["mr_count"])
	job.show = true
	build()
	later(0.8, func(): state = "play")

func climbed() -> void:
	if job.now == job.goal:
		var line := "eq_%d_p%d" % [job.start, job.answer]
		win([line if ResourceLoader.exists("res://voice/%s.mp3" % line) else "yes0"])
		return
	wrong[job.climb] = true
	slip()
	Sound.say(["mr_over" if job.now > job.goal else "mr_short"])
	later(1.5, func():
		job.now = job.start
		state = "play"
		build())

# ---- the clock
func turn(by: int, minutes: bool) -> void:
	if not ready_now(): return
	if minutes: job.now = (job.now / 60) * 60 + posmod(job.now % 60 + by, 60)
	else: job.now = posmod(job.now + by, 720)
	Sound.say(["tis_%d" % job.now])

func check_clock() -> void:
	if not ready_now(): return
	if posmod(job.now, 720) == posmod(job.goal, 720):
		win(["tis_%d" % posmod(job.now, 720), "yes0"])
		return
	slip()
	Sound.say(["mr_early", "tget_%d" % (job.goal % 720)])
	later(0.8, func(): state = "play")

# ---------------------------------------------------------------- moving and drawing
func _process(d: float) -> void:
	t += d
	if state == "play" and Sound.quiet(): idle += d
	if state == "busy" and job.kind == "load" and wait > 900: count_on(d)
	elif wait > 0 and wait < 900:
		wait -= d
		if wait <= 0 and then.is_valid():
			var go := then
			then = Callable()
			go.call()
			if not is_inside_tree(): return
	if job.has("now") and job.kind in ["tank", "ladder"]:
		var speed: float = 3.4 if job.kind == "ladder" else maxf(6.0, job.top * 0.5)
		shown = move_toward(shown, job.now, d * speed)
		if job.kind == "ladder" and state == "busy" and wait > 900 and is_equal_approx(shown, job.now): climbed()
	queue_redraw()

func hand(at: Vector2) -> void:
	var lift := 0.0 if Art.calm() else absf(sin(t * 4)) * 18
	# The picture points up, so turn it over to point at the button below
	draw_set_transform(at - Vector2(0, 50 + lift), PI)
	Fam.fit(self, Fam.pic("res://siren/art/128070.png"), Vector2.ZERO, Vector2(92, 92))
	draw_set_transform(Vector2.ZERO)

func top_of(key: String) -> Vector2:
	var b: Btn = btns[key]
	return b.position + Vector2(b.size.x / 2, 6)

func rock_at(bed: int, i: int) -> Vector2:
	var cx := mid()
	if job.has("groups"):
		var w: float = 1060.0 / job.groups
		# In the back of the truck, one row on top of the other
		var big := minf(w - 16, 300) / 300.0
		return Vector2(cx - 530 + bed * w + w / 2 + (28 + (i % 5 - 2) * 36) * big, 420 - (62 + (i / 5) * 32) * big)
	return Vector2(cx - 60 + (i % 5) * 56 + (i / 10) * 300, 290 - (i % 10 / 5) * 62)

func _draw() -> void:
	var cx := mid()
	# The town stays in sight around the edges
	Art.panel(self, Rect2(cx - 514, 18, 1028, 92), Color("fbf3e0"))
	badge(self, Vector2(cx - 440, 66), 0.8)
	var say := words()
	var sz := 44
	while sz > 20 and Art.font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 830: sz -= 1
	Art.text(self, say, Vector2(cx + 60, 64), sz, INK)
	Art.panel(self, Rect2(cx - 560, 126, 1120, 584), Color("e8d9b5"))
	call("draw_" + job.kind)
	if state == "won":
		for i in 14:
			var a := i * 2.4 + t
			Art.star(self, Vector2(cx + cos(a) * (420 + i * 9), 420 + sin(a * 1.3) * 230), 15 + i % 3 * 6)

## The whole sum in big numbers once it is solved.
func sum(s: String, y := 640.0) -> void:
	Art.panel(self, Rect2(mid() - 330, y - 56, 660, 112), GREEN)
	Art.text(self, s, Vector2(mid(), y), 76, Color("fbf3e0"))

func draw_tank() -> void:
	var cx := mid()
	var r := Rect2(cx - 440, 170, 230, 500)
	var top: float = job.top
	draw_rect(r.grow(12), Color("59606e"))
	draw_rect(r, Color("fbf3e0"))
	var y := func(v: float): return r.end.y - r.size.y * v / top
	var wave := 0.0 if Art.calm() else sin(t * 3) * 3
	var level_y: float = y.call(shown) + wave
	draw_rect(Rect2(r.position.x, level_y, r.size.x, r.end.y - level_y), WATER)
	draw_rect(Rect2(r.position.x, level_y, r.size.x, 7), Color("8fc0c4"))
	# A line for every one, and a number wherever there is room for it
	var each: int = 1 if top <= 20 else 5 if top <= 50 else 10
	var name_each: int = 1 if top <= 10 else 5 if top <= 20 else 10
	var v := 0
	while v <= top:
		var big := v % name_each == 0
		draw_line(Vector2(r.end.x - (44 if big else 24), y.call(v)), Vector2(r.end.x, y.call(v)), INK, 5 if big else 3)
		if big and absf(v - job.goal) > top * 0.075: Art.text(self, str(v), Vector2(r.end.x + 40, y.call(v)), 30, INK)
		v += each
	var gy: float = y.call(job.goal)
	draw_line(Vector2(r.position.x - 24, gy), Vector2(r.end.x + 14, gy), RED, 8)
	Art.panel(self, Rect2(r.end.x + 12, gy - 32, 96, 64), RED)
	Art.text(self, str(job.goal), Vector2(r.end.x + 60, gy), 42, Color("fbf3e0"))
	var number_y := clampf(level_y + 44, r.position.y + 40, r.end.y - 34)
	Art.text(self, str(roundi(shown)), Vector2(r.position.x + 82, number_y), 64, Color("fbf3e0") if shown / top > 0.16 else INK)
	# What has been poured so far, as a sum
	var s := str(job.start)
	for n in job.poured: s += " + %d" % n
	if state == "won":
		sum_at(s + " = %d" % job.goal, Rect2(cx - 90, 200, 610, 120), GREEN)
		return
	sum_at(s + " + ? = %d" % job.goal, Rect2(cx - 90, 200, 610, 120), Color("fbf3e0"))
	Art.text(self, "Pour some water", Vector2(cx + 215, 366), 36, INK)
	if idle > 6:
		var best := 0
		for i in job.steps.size(): if job.now + job.steps[i] <= job.goal: best = i
		hand(top_of("pick%d" % best))

func sum_at(s: String, r: Rect2, c: Color) -> void:
	Art.panel(self, r, c)
	var sz := 60
	while sz > 24 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 40: sz -= 1
	Art.text(self, s, r.get_center(), sz, INK if c.get_luminance() > 0.5 else Color("fbf3e0"))

func draw_load() -> void:
	var cx := mid()
	if job.has("groups"):
		var w: float = 1060.0 / job.groups
		for b in job.groups:
			var x: float = cx - 530 + b * w + w / 2
			Fam.fit(self, Fam.pic("res://siren/art/dump_truck.png"), Vector2(x, 420), Vector2(minf(w - 16, 300), 230))
			for i in job.beds[b]: Fam.fit(self, Art.pic("w_rock"), rock_at(b, i), Vector2.ONE * minf(48, w / 5.6))
			var good: bool = job.beds[b] == job.each and (job.slips > 0 or state == "won")
			Art.panel(self, Rect2(x - 44, 176, 88, 72), GREEN if good else Color("fbf3e0"))
			Art.text(self, str(job.beds[b]), Vector2(x, 212), 46, Color("fbf3e0") if good else INK)
		if state == "won": sum("%d x %d = %d" % [job.groups, job.each, job.goal])
		elif idle > 6:
			for b in job.groups:
				if job.beds[b] != job.each:
					hand(top_of(("more%d" if job.beds[b] < job.each else "less%d") % b))
					return
			hand(top_of("go"))
		return
	Art.panel(self, Rect2(cx - 520, 160, 300, 250), Color("fbf3e0"))
	Art.text(self, str(job.goal), Vector2(cx - 370, 286), 170, INK)
	# Boxes of ten, so a big number is easy to see
	for f in 2 if job.goal > 10 else 1:
		for i in 10:
			var p := rock_at(0, f * 10 + i)
			draw_rect(Rect2(p - Vector2(27, 30), Vector2(54, 60)), Color("fbf3e0"))
			draw_rect(Rect2(p - Vector2(27, 30), Vector2(54, 60)), Color("8a5a3a"), false, 4)
	var low: int = job.beds[0]
	for i in low:
		var p := rock_at(0, i)
		var on: bool = counting >= 0 and i <= int(counting)
		Fam.fit(self, Art.pic("w_rock"), p, Vector2.ONE * (60 if on and i == int(counting) else 50))
		if on: Art.text(self, str(i + 1), p, 30, Color("fbf3e0"))
	Fam.fit(self, Fam.pic("res://siren/art/dump_truck.png"), Vector2(cx + (60 if job.goal <= 10 else 215), 444), Vector2(300, 200))
	if state == "won": sum("%d rocks!" % job.goal)
	elif idle > 6 and counting < 0: hand(top_of("more0" if job.beds[0] < job.goal else "go" if job.beds[0] == job.goal else "less0"))

func draw_crew() -> void:
	var cx := mid()
	var stay: int = job.all - job.ride
	# Few people are drawn big, many are drawn small enough to fit
	var row := 5 if stay <= 10 else 7
	var step := 96.0 if stay <= 10 else 70.0
	for i in stay:
		var p := Vector2(cx - 270 + (i % row - (row - 1) / 2.0) * step, 220 + (i / row) * (step + 24))
		Fam.fit(self, _person(i), p, Vector2.ONE * (step - 4))
		if job.get("show", false) or state == "won":
			draw_circle(p + Vector2(20, 26), 17, RED if state != "won" else GREEN)
			Art.text(self, str(i + 1), p + Vector2(20, 26), 22, Color("fbf3e0"))
	Art.text(self, "Still waiting", Vector2(cx - 262, 506), 30, INK)
	draw_line(Vector2(cx + 4, 160), Vector2(cx + 4, 520), Color("b98147"), 6)
	# The ones who left sit on the ambulance
	Fam.fit(self, Fam.pic("res://siren/art/ambulance.png"), Vector2(cx + 280, 424), Vector2(330, 200))
	for i in job.ride: Fam.fit(self, _person(stay + i), Vector2(cx + 296 + ((i % 5) - (mini(5, job.ride - i / 5 * 5) - 1) / 2.0) * 58, 332 - (i / 5) * 56), Vector2(60, 60))
	Art.text(self, "%d ride" % job.ride, Vector2(cx + 280, 176), 40, INK)
	if state == "won": sum("%d - %d = %d" % [job.all, job.ride, job.answer])
	elif idle > 6 and job.slips > 0: hand(top_of("pick%d" % job.choices.find(job.answer)))

func draw_ladder() -> void:
	var cx := mid()
	var most: int = maxi(job.goal + 2, 6)
	var w := 1040.0 / (most + 1)
	var rise := minf(300.0 / most, 34.0)
	var base := 530.0
	for i in most + 1:
		var x := cx - 520 + i * w
		var h := 16 + i * rise
		var here: bool = i > job.start and i <= roundi(shown)
		draw_rect(Rect2(x, base - h, w - 3, h), Color("e9b23b") if here else Color("d9692a") if i % 5 else Color("b55a1c"))
		if w >= 44 or i % 5 == 0 or i in [job.start, job.goal]: Art.text(self, str(i), Vector2(x + w / 2, base - 15), int(clampf(w * 0.5, 17, 30)), Color("fbf3e0"))
	var foot := func(v: float): return Vector2(cx - 520 + (v + 0.5) * w, base - 16 - v * rise)
	var cat: Vector2 = foot.call(float(job.goal))
	var hop := 0.0 if Art.calm() or is_equal_approx(shown, job.now if job.has("now") else shown) else absf(sin(fmod(shown, 1.0) * PI)) * 26
	Fam.fit(self, Fam.pic("res://siren/art/128008.png"), cat - Vector2(0, 40), Vector2(78, 78))
	var me: Vector2 = foot.call(shown) - Vector2(0, hop)
	Fam.stand(self, "res://blocky/assets/art/pilot_%d.png" % Fam.kid_pilot(), me, 96)
	if state == "won":
		sum("%d + %d = %d" % [job.start, job.answer, job.goal], 630)
		return
	sum_at("%d + ? = %d" % [job.start, job.goal], Rect2(cx - 500, 150, 430, 104), Color("fbf3e0"))
	if idle > 6 and job.slips > 0: hand(top_of("pick%d" % job.choices.find(job.answer)))

func draw_clock() -> void:
	var cx := mid()
	Art.clock(self, Vector2(cx - 290, 418), 176 if job.level >= 2 else 218, float(job.now), true, job.level >= 2)
	Art.panel(self, Rect2(cx + 90, 156, 380, 118), GREEN if state == "won" else Color("fbf3e0"))
	Fam.fit(self, Fam.pic("res://siren/art/mail_truck.png"), Vector2(cx + 156, 215), Vector2(110, 86))
	Art.text(self, Levels.show("clock", job.goal), Vector2(cx + 336, 215), 76, Color("fbf3e0") if state == "won" else INK)
	if state == "won": return
	var y := 356.0 if job.step < 60 else 436.0
	Art.text(self, "Hour", Vector2(cx + 285, y), 44, RED)
	if job.step < 60: Art.text(self, "Minutes", Vector2(cx + 285, y + 140), 40, Color("2f5d8a"))
	if idle > 6:
		var dh: int = posmod(job.goal / 60 - job.now / 60, 12)
		if dh: hand(top_of("hour1" if dh <= 6 else "hour0"))
		elif job.goal % 60 != job.now % 60: hand(top_of("min1"))
		else: hand(top_of("go"))
