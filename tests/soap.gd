extends SceneTree
## Soap bubbles: they stay in the room, bump instead of passing through, wobble and calm down, burst from the finger, and two small ones keep their soap.
var done := 0
var bad := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("WRONG: ", what)
		if bad > 30: quit(1)
func fine(s) -> bool: return s.list.all(func(b): return is_finite(b.p.x) and is_finite(b.p.y) and is_finite(b.r) and b.jelly.length() <= 0.271)
func run() -> void:
	await process_frame
	var S = load("res://scripts/Soapy.gd")
	# Two that meet: they bounce, they are pressed together, and they get round again
	var s = S.new(); s.gust = 0.0; s.lift = 0.0; s.room = Rect2(0, 0, 2000, 1000)
	var a = s.add(Vector2(600, 500), 60, Vector2(320, 0), 0, true); var b = s.add(Vector2(800, 500), 60, Vector2.ZERO, 1, true)
	var far := 999.0; var most := 0.0
	for i in 90:
		s.step(1 / 60.0); far = minf(far, a.p.distance_to(b.p)); most = maxf(most, a.jelly.length())
	check(far > 84 and far < 121, "they meet and give way a little, %d" % far)
	check(b.v.x > 1 or b.p.x > 815, "the second one is pushed on")
	check(most > 0.03, "and both wobble, %.3f" % most)
	for i in 300: s.step(1 / 60.0)
	check(a.jelly.length() < 0.01, "until they are round again")
	# Rising, against the ceiling, and big ones first
	s = S.new(); s.gust = 0.0; s.room = Rect2(0, 0, 900, 700)
	var little = s.add(Vector2(200, 600), 16, Vector2.ZERO, null, true); var big = s.add(Vector2(600, 600), 70, Vector2.ZERO, null, true)
	for i in 60: s.step(1 / 60.0)
	check(big.p.y < little.p.y and little.p.y < 600, "both rise, and the big one is faster")
	for i in 1500: s.step(1 / 60.0)
	check(little.p.y > 8 and big.p.y > 50 and big.p.y < 90, "and stay under the ceiling")
	# A burst: it opens at the finger, and the neighbors feel it
	s = S.new(); s.gust = 0.0; s.lift = 0.0; s.room = Rect2(0, 0, 2000, 1000)
	a = s.add(Vector2(600, 500), 60, Vector2.ZERO, 0, true); b = s.add(Vector2(730, 500), 60, Vector2.ZERO, 1, true)
	check(is_same(s.at(Vector2(610, 520)), a) and s.at(Vector2(1500, 100)).is_empty(), "the finger finds it")
	s.pop(a, Vector2(560, 500))
	check(s.list.size() == 1 and absf(absf(s.bursts[0].a) - PI) < 0.01 and s.drops.size() > 9, "the hole is where the finger was")
	check(b.v.x > 40, "and the neighbor is pushed away")
	for i in 60: s.step(1 / 60.0)
	check(s.bursts.is_empty() and s.drops.is_empty(), "nothing stays behind")
	# A finger blows it along
	b.v = Vector2.ZERO; s.breeze(b.p + Vector2(-90, 0), Vector2(900, 0)); check(b.v.x > 30, "breeze")
	# Clinging, and melting with the same amount of soap
	s = S.new(); s.gust = 0.0; s.lift = 0.0; s.sticky = true; s.melt = true
	a = s.add(Vector2(500, 300), 20, Vector2(20, 0), null, true); b = s.add(Vector2(536, 300), 24, Vector2.ZERO, null, true)
	var flat := 0.0
	for i in 200:
		s.step(1 / 60.0)
		if s.list.size() == 2: flat = maxf(flat, a.r + b.r - a.p.distance_to(b.p))
	check(flat > 1.0, "they share a piece of film")
	check(s.list.size() == 1 and absf(s.list[0].want - sqrt(20.0 * 20 + 24 * 24)) < 0.1, "two become one, with all of the soap")
	# A crowd with fingers in it, on a slow phone too
	for rate in [60.0, 30.0, 12.0]:
		s = S.new(); s.room = Rect2(100, 100, 900, 500); s.sticky = rate == 30.0; s.gust = 110.0
		for i in 60: s.add(Vector2(randf_range(150, 950), randf_range(150, 550)), randf_range(12, 60), Vector2(randf_range(-600, 600), randf_range(-600, 600)))
		check(s.list.size() == 48, "never more than 48")
		for i in 400:
			s.step(1 / rate)
			if i % 7 == 0: s.breeze(Vector2(randf_range(100, 1000), randf_range(100, 600)), Vector2(randf_range(-2000, 2000), randf_range(-2000, 2000)))
			if i % 60 == 0: s.pop(s.list[0])
			s.shove(Vector2(500, 350), 50)
			check(fine(s), "sane numbers at %d" % rate)
		check(s.list.all(func(q): return s.room.grow(q.r * 1.2).has_point(q.p)), "in the room at %d" % rate)
		for q in s.list: check(s.outline(q).size() >= 16 and not Geometry2D.triangulate_polygon(s.outline(q)).is_empty(), "an outline that can be painted")
	var from := Time.get_ticks_usec()
	for i in 120: s.step(1 / 60.0)
	print("a step with %d bubbles: %.2f ms" % [s.list.size(), (Time.get_ticks_usec() - from) / 120000.0])
	print(done, " checks, ", bad, " wrong")
	quit(1 if bad else 0)
