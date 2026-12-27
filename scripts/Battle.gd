class_name Battle
extends Control
## A beast battle. Every right answer is a cannon ball, and every hit makes the beast dizzier.
## A wrong answer only fizzles, shows a picture that helps, and asks again. Nobody can lose.
## state: intro, ask, load, fly, hit, fizzle, look, fall, win.
var main
var mode := "num"
var level := 6
var salt := 0
var stars := 3            # from the level that led here
var arena := ""           # the beast, when picked from the arena
var place := "meadow"
var beast: Beast
var need := 5
var hits := 0
var misses := 0
var state := "intro"
var q: Dictionary
var out: Array = []       # choices already tried for this question
var fresh := true
var box: Control
var t := 0.0
var st := 0.0             # seconds in this state
var ground := 0.0
var gun := Vector2.ZERO
var ball := Vector2.ZERO
var ball_from := Vector2.ZERO
var ball_v: Variant = null
var kick := 0.0
var shake := 0.0
var creep := 0.0          # how far the beast has walked toward the cannon
var warned := false
var knock := 0.0
var lob := {}             # something silly the beast throws. It never does any harm.
var next_lob := 5.0
var duck := 0.0
var bump := 0.0
var bits: Array = []
var puffs: Array = []
var trail: Array = []
var spot := 0             # where Longshanks pops up next
var last_fact := ""
var mode_now := "num"
var rng := RandomNumberGenerator.new()
var opened := false

# ---------------------------------------------------------------- how battles join the levels
## Does this boss level lead into a battle? Today's Journey stays short, and home-made levels have no story.
static func fights(host: Control) -> bool:
	var custom: Variant = host.get("custom")
	return host.boss and not host.main.tour and (not custom is Dictionary or custom.is_empty())

## What to say when a boss level is won, and who is freed.
static func ending(host: Control) -> Array:
	var custom: Variant = host.get("custom")
	if not host.boss or custom is Dictionary and not custom.is_empty(): return []
	if fights(host): return ["getup"]
	Save.set_buddy(host.place)
	return ["saved"]

## Goes to the battle and returns true, or returns false when there is none.
static func follows(host: Control, from: String, won: int) -> bool:
	if not fights(host): return false
	host.main.open("battle", {mode = from, level = host.level, salt = host.salt, stars = won})
	return true

func _ready() -> void:
	rng.randomize()
	place = arena if arena != "" else Levels.world(mode, level)
	need = 7 if arena != "" else 5
	beast = Beast.make(place)
	Sound.tune(place)
	resized.connect(build)
	build()
	Sound.say(["vs_" + place, "battle"])

func home() -> void:
	if arena != "": main.open("arena")
	else: main.open("map", {mode = mode, page = (level - 1) / 6})

func build() -> void:
	for c in get_children(): c.queue_free()
	box = null
	ground = size.y - 150
	gun = Vector2(size.x * 0.235, ground - 62)
	if state == "win": return
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), home))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): if not q.is_empty(): Sound.say(q.lines)))
	if state == "ask": show_choices()

# ---------------------------------------------------------------- questions
func ask() -> void:
	state = "ask"
	st = 0
	out = []
	fresh = true
	var m := mode
	var page := (level - 1) / 6
	if arena != "":
		var known: Array = Quiz.MODES.filter(func(k): return Save.stars(k, 1) > 0)
		if known.is_empty(): known = ["num"]
		m = known[rng.randi() % known.size()]
		page = (Save.frontier(m) - 1) / 6
	for attempt in 12:
		q = Quiz.make(m, page, rng, Save.shaky())
		if q.text + str(q.pic) + str(q.right) != last_fact: break
	mode_now = m
	last_fact = q.text + str(q.pic) + str(q.right)
	show_choices()
	Sound.add((["super"] if hits == need - 1 else []) + q.lines)

func show_choices() -> void:
	if box: box.queue_free()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var n: int = q.choices.size()
	for i in n:
		var b := Btn.make(Rect2(size.x / 2 - n * 108 + i * 216 + 6, size.y - 142, 204, 130), "", "", Color("8d867b") if out.has(i) else Color("2f5d8a"), pick.bind(i))
		b.draw_more = func(k: Btn, c: Vector2): Quiz.paint(k, c, q.draw, q.choices[i], 55)
		box.add_child(b)

func choice_at(i: int) -> Vector2:
	return Vector2(size.x / 2 - q.choices.size() * 108 + i * 216 + 108, size.y - 80)

func pick(i: int) -> void:
	if state != "ask" or i >= q.choices.size() or out.has(i): return
	var right: bool = i == q.right
	if fresh and q.fact != "": Save.note(q.fact, right)
	if fresh and right: Save.earn(1)
	fresh = false
	if box: box.queue_free()
	box = null
	ball_from = choice_at(i)
	ball = ball_from
	ball_v = q.choices[i]
	st = 0
	Sound.play("tap")
	if right: state = "load"
	else:
		misses += 1
		out.append(i)
		state = "fizzle"

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.is_echo() and e.keycode >= KEY_1 and e.keycode <= KEY_3: pick(e.keycode - KEY_1)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and beast.touches(e.position, 0, beast_at(), tall()): beast.tickle()

# ---------------------------------------------------------------- the beast
func tall() -> float:
	return minf(300, (ground - 230) * 0.9)

## Every beast has its own way of dodging about. The dizzier it is, the more it staggers instead.
func moves() -> Vector2:
	if state in ["fall", "win"]: return Vector2.ZERO
	var k := (0.25 if Art.calm() else 1.0) * clampf(1.0 - hits * 0.14, 0.3, 1)
	var v := Vector2.ZERO
	match place:
		"meadow": v = Vector2(sin(t * 1.7) * 44, 0)
		"ocean": v = Vector2(sin(t * 2.1) * 92, 0)
		"candy": v = Vector2(sin(t * 1.1) * 24, -absf(sin(t * 3.4)) * 56)
		"space": v = Vector2([-70, 60, 0][spot % 3], 0)
		"town": v = Vector2(roundf(sin(t * 1.3) * 3) / 3 * 72, 0)
		"snow": v = Vector2(sin(t * 0.9) * 40, -maxf(0, sin(t * 2.6)) * 40)
		"farm": v = Vector2(sin(t * 1.4) * 60, -64 - sin(t * 3.0) * 30)
	return v * k + Vector2(sin(t * 2.3) * hits * 7 * (0.3 if Art.calm() else 1.0), 0)

func beast_at() -> Vector2:
	var v := moves()
	# Lying down, it rests on its side a little to the left, clear of the cage
	var down := clampf(beast.lean / 1.42, 0, 1)
	var wide: float = 0.47 if place == "ocean" else (Beast.BODY[place][2] - Beast.BODY[place][0]) / 840.0
	return Vector2(size.x * 0.72 - creep + knock + v.x - down * tall() * 0.5, ground + 4 + v.y - down * tall() * (wide - 0.05))

func hit() -> void:
	hits += 1
	var last := hits >= need
	beast.daze = mini(6, int(ceil(hits * 5.0 / need)))
	beast.since = 9
	beast.bonk(1.25 if not last else 1.5, -1, false)
	Sound.play("knock", 0.7)
	knock = 90 if not last else 40
	creep = maxf(0, creep - 170)
	warned = creep > 180
	shake = 0.0 if Art.calm() else (0.35 if not last else 0.8)
	trail.clear()
	st = 0
	state = "hit"
	puff(ball, 14 if last else 8)
	if last:
		Sound.play("win")
		Sound.say(["bwin"])
	else: Sound.say(q.why_lines)

func puff(at: Vector2, n: int) -> void:
	for i in n: puffs.append({p = at, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(90, 240), t = 0.0, r = rng.randf_range(16, 34)})

func confetti(n: int) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 400), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})

func _process(d: float) -> void:
	d = minf(d, 0.1)
	t += d
	st += d
	beast.tick(d)
	kick = maxf(0, kick - d * 4)
	shake = maxf(0, shake - d)
	bump = maxf(0, bump - d)
	knock = lerpf(knock, 0, minf(1, d * 3))
	if place == "space" and fmod(t, 2.2) < d and state in ["ask", "intro", "look"]:
		spot += 1
		beast.sqv = 5
	throw_things(d)
	match state:
		"intro": if st > 2.2: ask()
		"ask": walk(d)
		"load":
			var f := clampf(st / 0.42, 0, 1)
			ball = ball_from.lerp(gun, f) - Vector2(0, sin(f * PI) * 110)
			if st > 0.62:
				state = "fly"
				st = 0
				kick = 1
				Sound.play("jump", 0.6)
				Sound.play("thud")
				puff(muzzle(), 5)
		"fly":
			var f := clampf(st / flight(), 0, 1)
			var to := beast.area(beast_at(), tall()).get_center() - Vector2(0, tall() * 0.16)
			ball = muzzle().lerp(to, f) - Vector2(0, sin(f * PI) * (150 if hits < need - 1 else 210))
			trail.append(ball)
			if trail.size() > 16: trail.pop_front()
			if f >= 1: hit()
		"hit":
			if hits >= need:
				if st > 0.9:
					state = "fall"
					st = 0
			elif st > 2.3: ask()
		"fizzle":
			var f := clampf(st / 0.42, 0, 1)
			if st < 0.6: ball = ball_from.lerp(gun, f) - Vector2(0, sin(f * PI) * 110)
			elif kick == 0 and st < 0.7:
				kick = 0.5
				puff(muzzle(), 9)
				Sound.play("bump")
				beast.tickle()
			else:
				var g := st - 0.7
				ball = muzzle() + Vector2(110 * g, -60 * g + 620 * g * g)
			if st > 1.35:
				state = "look"
				st = 0
				var why := Why.quiz(q, ball_v)
				if Tip.why(self, why, 0.9, func(): return state == "look"): Sound.say(["fizzle"])
				else: Sound.say(["fizzle"] + why.get("lines", []))
				var id := Tip.for_quiz(q, mode_now)
				var peek: Dictionary = q.pic
				if why.is_empty(): Tip.after(self, id, 2.0, func(): return state == "look", Tip.shows_answer(id, peek))
		"look":
			if st > 2.8 and not Tip.coming(self):
				state = "ask"
				st = 0
				show_choices()
				Sound.add(q.lines)
		"fall":
			beast.lean = move_toward(beast.lean, 1.42, d * 2.6)
			if st > 0.55 and not opened:
				opened = true
				shake = 0.0 if Art.calm() else 0.4
				Sound.play("thud", 0.6)
				confetti(150)
			if st > 1.6: win()
		"win":
			# No hard feelings: it gets up again and waves
			if st > 2.2:
				beast.lean = move_toward(beast.lean, 0, d * 2.4)
				beast.daze = 0
				beast.dizzy = 0
	for i in range(puffs.size() - 1, -1, -1):
		var p: Dictionary = puffs[i]
		p.t += d * 2
		p.p += p.v * d
		p.v *= 1 - d * 3
		if p.t > 1: puffs.remove_at(i)
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.p.y < size.y + 60)
	queue_redraw()

func flight() -> float:
	return 0.55 if hits < need - 1 else 1.0

func muzzle() -> Vector2:
	return gun + Vector2(80, -52)

## In Turtle and Rabbit speed the beast tiptoes closer. If it gets there it says boo and runs back.
func walk(d: float) -> void:
	if Save.pace() == "wait": return
	var far := size.x * 0.72 - gun.x - 230
	creep += d * (9.0 if Save.pace() == "slow" else 20.0)
	if creep > far * 0.6 and not warned:
		warned = true
		if Sound.quiet(): Sound.say(["near"])
	if creep > far:
		creep = 0
		warned = false
		bump = 0.8
		beast.since = 9
		beast.tickle()
		Sound.play("bump")
		puff(Vector2(size.x * 0.1, ground - 60), 8)

## Now and then it lobs something silly. The number hops over it every time.
func throw_things(d: float) -> void:
	duck = maxf(0, duck - d / 0.6)
	if not lob.is_empty():
		lob.t += d / 1.1
		if lob.t > 0.62 and not lob.jumped:
			lob.jumped = true
			duck = 1
			Sound.play("jump", 1.3)
		if lob.t > 1.7: lob = {}
	elif state == "ask" and not Art.calm():
		next_lob -= d
		if next_lob <= 0:
			next_lob = rng.randf_range(6, 10)
			lob = {t = 0.0, from = beast_at() - Vector2(60, tall() * 0.6), jumped = false}
			beast.sqv = 4

func win() -> void:
	state = "win"
	st = 0
	if arena == "":
		Save.set_buddy(place)
		Sound.add(["saved", "friends"])
	else: Sound.add(["friends"])
	var wins: int = Save.cfg.get_value("arena", place, 0) + 1
	Save.cfg.set_value("arena", place, wins)
	Save.earn(5 if misses == 0 else 3)
	if arena != "": stars = 3 if misses == 0 else (2 if misses < 3 else 1)
	Save.log_day("battles")
	Save.write()
	build()
	get_tree().create_timer(5.2).timeout.connect(finish)

func finish() -> void:
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 190), stars, home, func(): main.open("battle", {mode = mode, level = level, salt = salt + 1, stars = stars, arena = arena}), home)

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0: off = Vector2(sin(t * 71), cos(t * 83)) * 14 * shake
	Art.scenery(self, size, level * 260.0 + off.x * 2, place, ground + off.y)
	draw_cage()
	draw_runner()
	beast.paint(self, beast_at() + off, st if state == "win" and st > 3.0 else 0.0, tall())
	if hits > 0 and state == "hit" and st < 0.35:
		var s := (150.0 if hits < need else 330.0) * (0.6 + st * 1.6)
		draw_texture_rect(Art.pic("burst"), Rect2(ball - Vector2(s, s) / 2 + off, Vector2(s, s)), false, Color(1, 1, 1, 1 - st * 1.4))
	draw_cannon(off)
	for p in puffs: draw_texture_rect(Art.pic("puff"), Rect2(p.p - Vector2(p.r, p.r), Vector2(p.r, p.r) * 2), false, Color(1, 1, 1, 1 - p.t))
	if not lob.is_empty():
		var f: float = lob.t
		var to := Vector2(size.x * 0.09, ground - 20)
		var p: Vector2 = (lob.from as Vector2).lerp(to, minf(f, 1)) - Vector2(0, sin(minf(f, 1) * PI) * 150)
		if f > 1: p = to + Vector2(-160 * (f - 1), -absf(sin((f - 1) * 6)) * 40)
		Geo.cut(self, Geo.shape({meadow = "hexagon", ocean = "circle", candy = "half", space = "star", town = "hexagon", snow = "circle", farm = "triangle"}[place], p, Vector2(44, 44), t * 7), Color({meadow = "7c9a4b", ocean = "a9d3c4", candy = "e4848e", space = "e9b23b", town = "87867c", snow = "fbf3e0", farm = "e07a2f"}[place]))
	draw_top()
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

func draw_cage() -> void:
	if arena != "": return
	var x := size.x * 0.925
	var lift := 0.0
	if opened: lift = minf(1, (st if state == "fall" else 1.0) * 1.0) if state == "fall" else 1.0
	Art.shadow(self, Vector2(x, ground + 4), 150)
	draw_texture_rect(Art.pic("cage_back"), Rect2(x - 80, ground - 176, 160, 189), false)
	var free: float = clampf((st - 0.4) / 1.6, 0, 1) if state == "win" else 0.0
	var b := Vector2(lerpf(x, size.x * 0.33, free), ground - 8 - absf(sin(t * (7 if state == "win" else 2.4))) * (34.0 if state == "win" else 8.0) * (0.3 if Art.calm() else 1.0))
	Art.buddy(self, b, place, 96)
	draw_texture_rect(Art.pic("cage"), Rect2(x - 80, ground - 176 - lift * 260, 160, 189), false, Color(1, 1, 1, 1 - lift))

func draw_runner() -> void:
	var x := size.x * 0.09
	var j := 1 - duck
	var up := 4 * j * (1 - j) * 110 if duck > 0 else 0.0
	var happy := state in ["win", "fall"] or state == "hit" and st < 1.4
	if happy and not Art.calm(): up = maxf(up, absf(sin(t * 7)) * 34)
	Art.shadow(self, Vector2(x, ground + 4), 130 - up * 0.4)
	draw_set_transform(Vector2(x - bump * 30, ground - up), -bump * 0.7)
	Art.runner(self, "clock" if mode == "clock" and arena == "" else "num", 185.0 if mode == "clock" and arena == "" else float(clampi(hits + 1, 1, 9)), Vector2.ZERO, 132, t * (5.0 if happy else 1.5), up > 6, happy)
	draw_set_transform(Vector2.ZERO)

func draw_cannon(off: Vector2) -> void:
	var a := -0.58
	Art.shadow(self, Vector2(gun.x, ground + 5), 220)
	if state in ["load", "fizzle"] and st < 0.5 or state == "fizzle" and st > 0.7: draw_ball(ball, 1.0)
	draw_set_transform(gun - Vector2.from_angle(a) * kick * 24 + off, a)
	var fat := 1.0 + (0.16 * sin(clampf((st - 0.42) / 0.2, 0, 1) * PI) if state == "load" else 0.0)
	draw_texture_rect(Art.pic("barrel"), Rect2(-54, -52 * fat, 190, 104 * fat), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(Art.pic("wheel"), Rect2(gun.x - 50 + off.x, ground - 92, 96, 96), false)
	if state == "fly":
		var big := hits == need - 1
		for i in trail.size(): draw_colored_polygon(Btn.star(trail[i], (5.0 + i * 0.9) * (1.6 if big else 1.0)), Color("e9b23b", i / 18.0))
		draw_ball(ball, 1.7 if big else 1.0)

func draw_ball(p: Vector2, k: float) -> void:
	var r := 40.0 * k
	Art.ball(self, p, r, Color("2f5d8a") if state != "fizzle" else Color("8d867b"))
	Quiz.paint(self, p, q.draw, ball_v, r * (0.62 if q.draw != "clock" else 0.52))

func draw_top() -> void:
	# One star for every hit, next to the beast's picture
	var w := need * 40.0 + 84
	var tag := Rect2(size.x - 40 - w, 24, w, 72)
	Art.panel(self, tag, Art.CREAM)
	draw_texture_rect(Art.pic("monster_" + place + ("_dizzy" if hits > 2 else "")), Rect2(tag.position + Vector2(8, 2), Vector2(66, 66)), false)
	for i in need: Art.star(self, tag.position + Vector2(96 + i * 40, 36), 17, i < hits)
	var left := 262.0
	var room := tag.position.x - 24 - left
	var c := Vector2(left + room / 2, 0)
	if state == "intro":
		Art.text(self, "Beast battle!", Vector2(size.x / 2, 190), 84, Art.INK, 24)
		return
	if state in ["fall", "win"]:
		if st < 3.2 or state == "fall": Art.text(self, "You won!", Vector2(size.x / 2, 190), 90, Art.INK, 24)
		return
	if q.is_empty(): return
	var s: String = q.text
	if state in ["hit"]: s = q.why
	var pic: bool = q.pic.has("show") and state != "hit"
	var sz := 56 if not pic else 40
	while sz > 24 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - (60 if not pic else 270): sz -= 2
	var tw := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if pic and q.pic.show in ["fsum", "fpair", "bars"]:
		# Fractions to add, take away or compare are always shown as pictures too
		var r := Rect2(c.x - 300, 20, 600, 240)
		Art.panel(self, r, Art.CREAM)
		if q.pic.show == "fsum": Geo.sum_scene(self, q.pic, c.x, 78, 34, 194, 46.0 if q.pic.food == "circle" else 62.0, 0, false)
		elif q.pic.show == "bars":
			Art.text(self, s, Vector2(c.x, 50), 32, Art.INK)
			Quiz.two_bars(self, q.pic, Vector2(c.x - 30, 168))
		else:
			Art.text(self, s, Vector2(c.x, 50), 34, Art.INK)
			for i in 2:
				var f: Array = q.pic.cards[i]
				Geo.fraction(self, f[0], f[1], Vector2(r.position.x + 52, 118 + i * 92), 30, Art.INK)
				Geo.strip(self, Rect2(r.position.x + 96, 84 + i * 92, 470, 70), f[0], f[1], Color("e07a2f") if i == 0 else Color("2a7f7a"))
	elif pic:
		var ww := tw + 290
		Art.panel(self, Rect2(c.x - ww / 2, 20, ww, 226), Art.CREAM)
		var pc := Vector2(c.x - ww / 2 + 124, 130)
		if q.pic.show == "clock": Art.clock(self, pc, 94, q.pic.v, true, false)
		elif q.pic.show != "model": Gauge.small(self, q.pic, pc)
		else:
			var list: Array = []
			for i in int(q.pic.b): list.append(i < q.pic.a)
			Geo.model(self, q.pic.food, pc, 94.0 if q.pic.food == "circle" else 60.0, list)
		Art.text(self, s, Vector2(c.x + ww / 2 - tw / 2 - 28, 130), sz, Art.INK)
	else:
		Art.panel(self, Rect2(c.x - tw / 2 - 34, 22, tw + 68, 96), Art.CREAM)
		Art.text(self, s, Vector2(c.x, 70), sz, Art.INK)
	if state == "look" or state == "ask" and not out.is_empty():
		if q.pic.has("hint"): Quiz.hint(self, q.pic, Vector2(c.x, 200))
		elif q.pic.get("show", "") == "model": Art.text(self, "%d equal parts" % q.pic.b, Vector2(c.x, 282), 34, Art.INK, 16)
		elif q.pic.get("show", "") == "fsum": Art.text(self, "Same size parts, same bottom number.", Vector2(c.x, 296), 32, Art.INK, 16)
		elif q.pic.get("show", "") == "fpair": Art.text(self, "Which one is colored farther?", Vector2(c.x, 296), 32, Art.INK, 16)
		elif q.pic.has("show") and q.pic.show != "clock": Art.text(self, "Look closely at the numbers.", Vector2(c.x, 282), 32, Art.INK, 16)
		elif q.draw == "line": Art.text(self, "Both sides must match.", Vector2(c.x, 160), 34, Art.INK, 16)
