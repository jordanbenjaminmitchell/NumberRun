extends "res://scripts/Act.gd"
## Dance Floor: everybody finds a partner. Nobody left over is even. One left over is odd, and Bramble dances with that one.
var crowd: Array = []       # {pic, p, to, pair, spin}
var picked := -1
var pairs := 0
var leftover := -1
var auto := -1.0            # partners find each other by themselves
var lights := 0.0
var partner := Vector2.ZERO # where Bramble goes to dance
const TILES := ["7a3e5d", "2f5d8a", "2a7f7a", "4a4e8a", "b0476a", "4e7f4b"]

func recipe() -> Array: return Kit.dance((level - 1) % 6 + 1, salt)
func fact() -> String: return "odd and even"

func _ready() -> void:
	super()
	if beast == null: beast = Beast.make(place)
	Sound.tune("disco")

func words() -> String:
	if stage == "ask": return "Did everybody get a partner?" if q.kind == "pair" else words_for()
	return "Find partners" if q.kind == "pair" else words_for()

func words_for() -> String:
	match q.kind:
		"double": return "%d = ? + ?" % q.n
		"one": return "%d is %s. One more is...?" % [q.n, "odd" if q.odd else "even"]
		"num": return "Is %d odd or even?" % q.n
	return "Odd or even?"

func begin(i: int) -> void:
	picked = -1
	pairs = 0
	leftover = -1
	auto = -1
	crowd.clear()
	setup(i)
	stage = "play" if q.kind == "pair" else "ask"
	build()
	fill()

func floor_rect() -> Rect2:
	var w := minf(size.x - 330, 1120)
	return Rect2(size.x / 2 - w / 2 + 90, 170, w, ground - 176)

func home(i: int, many: int) -> Vector2:
	# Scattered, but never on top of each other
	var r := floor_rect().grow(-54)
	var rows := 2 if many <= 10 else 3
	var cols := int(ceil(many / float(rows)))
	var x := (i % cols + 0.5 + sin(i * 7.7 + salt) * 0.16) / cols
	var y := (i / cols + 0.5 + cos(i * 5.3 + salt) * 0.12) / rows
	return r.position + Vector2(x, y) * r.size + Vector2(0, 40)

func slot(k: int, side: int) -> Vector2:
	var r := floor_rect().grow(-30)
	var many: int = q.n / 2 + q.n % 2
	var cols: int = {1: 1, 2: 2, 3: 3, 4: 2, 5: 3, 6: 3, 7: 4, 8: 4}.get(many, 5)
	var rows := maxi(1, int(ceil(many / float(cols))))
	var c := r.position + Vector2((k % cols + 0.5) / cols * r.size.x, (k / cols + 0.5) / rows * r.size.y + 44)
	return c + Vector2(side * minf(tall() * 0.4, r.size.x / cols * 0.23), 0)

func tall() -> float:
	return 96.0 if q.n <= 10 else 78.0

func fill() -> void:
	var hidden: bool = q.kind in ["num", "one"]
	for i in q.n:
		var h := home(i, q.n)
		crowd.append({pic = q.who[i % q.who.size()], p = Vector2(-80 - i * 46, h.y) if not hidden else Vector2(h.x, -120 - i * 30), to = h if not hidden else Vector2(h.x, -160), pair = -1, spin = 0.0, i = i})

func controls() -> void:
	clear_box()
	if stage == "ask":
		if q.kind == "double": answers(q.answers.map(func(v): return "%d + %d" % [v, v]), choose, 270)
		else: answers(["Even", "Odd"], choose, 300, paint_answer)
	elif stage == "play" and crowd.size() and picked < 0: pass

## Even is two and two. Odd has one sticking out.
func paint_answer(k: Btn, c: Vector2, v: String) -> void:
	for i in 4 if v == "Even" else 5: Art.ball(k, c + Vector2(-104 + (i / 2) * 30, (i % 2) * 30 - 15 if i < 4 else 0), 13, Color("e9b23b") if i < 4 else Color("e07a2f"))
	Art.text(k, v, c + Vector2(48, 0), 58, Art.CREAM)

func down(p: Vector2) -> void:
	if beast.touches(p, 0, beast_pos(), 190):
		beast.tickle()
		return
	if stage != "play" or auto >= 0: return
	var best := -1
	var far := 70.0
	for i in crowd.size():
		if crowd[i].pair >= 0: continue
		var gap: float = (crowd[i].p - Vector2(0, tall() / 2)).distance_to(p)
		if gap < far:
			far = gap
			best = i
	if best < 0: return
	if picked == best: picked = -1
	elif picked >= 0:
		var a := picked
		picked = -1
		join(a, best)
	else:
		picked = best
		Sound.play("pop", 1.0)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: down(e.position)

func join(a: int, b: int) -> void:
	for s in 2:
		var c: Dictionary = crowd[[a, b][s]]
		c.pair = pairs
		c.to = slot(pairs, [-1, 1][s])
	pairs += 1
	Sound.play("coin", 0.9 + pairs * 0.05)
	Sound.say(["n_%d" % (pairs * 2)])
	burst(slot(pairs - 1, 0) - Vector2(0, 60), 8, 0.6)
	var free := crowd.filter(func(c): return c.pair < 0)
	if free.size() <= 1:
		if free.size() == 1: leftover = free[0].i
		if q.kind == "pair" and stage == "play":
			stage = "ask"
			anim = 0
			controls()
			Sound.add(["da_everybody"])

func choose(i: int) -> void:
	if stage != "ask": return
	var ok := false
	match q.kind:
		"double": ok = i == q.right
		"one": ok = (i == 0) == q.odd
		_: ok = (i == 1) == q.odd
	if ok:
		if q.kind == "pair": celebrate()
		else:
			stage = "show"
			anim = 0
			auto = 0.7
			clear_box()
			if q.kind in ["num", "one"]:
				if q.kind == "one": add_one()
				for c in crowd: c.to = home(c.i, crowd.size())
				Sound.play("clap")
			Sound.say(["yes%d" % (round_i % 3)])
		return
	match q.kind:
		"double": miss(["da_nodouble", "n_%d" % (q.answers[i] * 2)], "%d + %d is %d." % [q.answers[i], q.answers[i], q.answers[i] * 2], "partners")
		"one": miss(["da_oneno"], "One more changes it.", "partners")
		"pair": miss(["da_isleft" if q.odd else "da_noleft"], "Somebody has no partner." if q.odd else "Everybody has a partner.", "partners")
		_: miss(["da_count2"], "Count by twos. Is one left over?", "partners")

func add_one() -> void:
	var i := crowd.size()
	crowd.append({pic = Kit.DANCERS[(i * 7) % Kit.DANCERS.size()], p = Vector2(-90, home(0, 6).y), to = home(i, i + 1), pair = -1, spin = 0.0, i = i})
	q = q.duplicate()
	q.n += 1
	q.odd = not q.odd

func celebrate() -> void:
	leftover = -1
	for c in crowd: if c.pair < 0: leftover = c.i
	if leftover >= 0:
		beast.sqv = 4
		Sound.play("giggle", 0.9)
	clear_box()
	Sound.play("clap")
	var line := "da_odd" if q.odd else "da_even"
	var text := "%d is odd. Bramble needed a partner!" % q.n if q.odd else "%d is even!" % q.n
	if q.kind == "double":
		line = "da_even"
		text = "%d = %d + %d" % [q.n, q.n / 2, q.n / 2]
	right("yes0", text, 4.4)
	Sound.say(["n_%d" % q.n, line])

func beast_pos() -> Vector2:
	return partner if partner != Vector2.ZERO else beast_at

func _process(d: float) -> void:
	super(d)
	lights += d
	for c in crowd:
		c.p = (c.p as Vector2).lerp(c.to, 1 - pow(0.004, d))
		if c.pair >= 0: c.spin += d
	if auto >= 0:
		auto -= d
		if auto < 0:
			var free := crowd.filter(func(c): return c.pair < 0)
			if free.size() >= 2:
				var a: Dictionary = free[0]
				free.remove_at(0)
				free.sort_custom(func(x, y): return x.p.distance_to(a.p) < y.p.distance_to(a.p))
				join(a.i, free[0].i)
				auto = 0.42 if q.n <= 10 else 0.3
			elif stage == "show": celebrate()
	var goal := beast_at
	if leftover >= 0 and stage in ["pause", "win"]:
		var who: Dictionary = crowd[leftover]
		who.to = slot(pairs, -1)
		goal = slot(pairs, 1) + Vector2(58, 14)
	partner = (beast_at if partner == Vector2.ZERO else partner).lerp(goal, 1 - pow(0.01, d))

func pictured() -> bool: return true
func draw_pair() -> void: party()
func draw_first() -> void: party()
func draw_num() -> void: party()
func draw_double() -> void: party()
func draw_one() -> void: party()

func party() -> void:
	var r := floor_rect()
	var beat := lights / (60.0 / 116)
	# The floor lights up in time with the music
	var nx := 10
	var ny := 4
	var w := r.size.x / nx
	var h := (r.size.y + 8) / ny
	draw_rect(Rect2(r.position + Vector2(4, 12), r.size), Color(0.13, 0.09, 0.12, 0.3))
	for x in nx: for y in ny:
		var lit: bool = (x * 3 + y * 5 + int(beat)) % 6 == 0 and not Art.calm()
		var c := Color(TILES[(x * 2 + y * 3) % 6])
		draw_rect(Rect2(r.position + Vector2(x * w + 2, y * h + 2), Vector2(w - 4, h - 4)), c.lightened(0.42) if lit else c.darkened(0.12))
	# A mirror ball on a string
	var ball := Vector2(r.position.x + 60, 176 + sin(lights) * 3)
	draw_line(Vector2(ball.x, 118), ball, Art.INK, 3)
	pin(self, "e_mirrorball", ball + Vector2(0, 30), 84, sin(lights * 0.8) * 0.2)
	if q.kind in ["num", "one", "double"] and stage == "ask":
		var c := r.get_center()
		draw_colored_polygon(Art.snipped(c + Vector2(4, 10), 118, 24), Color(0.13, 0.09, 0.12, 0.35))
		draw_colored_polygon(Art.snipped(c, 118, 24), Art.CREAM)
		Art.text(self, str(q.n), c, 130, Art.INK)
	# Every pair dances in its own light
	for k in pairs:
		var p := slot(k, 0)
		draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.34))
		draw_circle(Vector2.ZERO, tall() * 1.02, Color(0.98, 0.85, 0.5, 0.75), true, -1, true)
		draw_set_transform(Vector2.ZERO)
	var order := crowd.duplicate()
	order.sort_custom(func(a, b): return a.p.y < b.p.y)
	var shown := false
	for c in order:
		if not shown and leftover >= 0 and stage in ["pause", "win"] and c.p.y > partner.y:
			beast.paint(self, partner, beat * 0.5, 150)
			shown = true
		dancer(c, beat)
	if not shown and leftover >= 0 and stage in ["pause", "win"]: beast.paint(self, partner, beat * 0.5, 150)

func dancer(c: Dictionary, beat: float) -> void:
	var free: bool = c.pair < 0
	var hop := 0.0
	var lean := 0.0
	var side := 1.0
	if not Art.calm():
		if free: hop = absf(sin(beat * PI + c.i)) * 7
		else:
			hop = absf(sin(beat * PI)) * 22
			lean = sin(beat * PI + (0 if c.i % 2 else PI)) * 0.16
			# Partners turn around now and then
			side = -1.0 if int(beat / 4 + c.pair) % 2 else 1.0
	var moving: bool = c.p.distance_to(c.to) > 12
	if moving: hop += absf(sin(t * 16 + c.i)) * 10
	var p: Vector2 = c.p
	Art.shadow(self, p + Vector2(0, 2), tall() * 0.9 - hop)
	if c.i == picked: Art.halo(self, p - Vector2(0, tall() * 0.5), tall() * 0.66)
	stand(self, "e_" + c.pic, p - Vector2(0, hop), tall(), lean, side)
	if free and leftover == c.i and stage == "ask" and q.kind == "pair": Art.text(self, "?", p - Vector2(0, tall() + 22 + hop), 52, Color("fbf3e0"))

## The beast is drawn by the base scene until he goes to dance.
func shows_beast() -> bool:
	return not (leftover >= 0 and stage in ["pause", "win"])
