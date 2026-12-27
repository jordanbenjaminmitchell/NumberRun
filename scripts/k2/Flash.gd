extends "res://scripts/Act.gd"
## Fact Birds: ten cards, no hurry. Each fact that is known turns into a paper bird on the wire, and the ones known by heart turn gold.
var birds: Array = []        # {gold, t}
var peek := false            # the picture is showing
var tried: Array = []

func recipe() -> Array:
	# Facts that were shaky lately come first
	var first: Array = []
	for k in Save.shaky():
		for s in ["+", "-"]:
			var two: PackedStringArray = k.split(s)
			if two.size() == 2 and two[0].is_valid_int() and two[1].is_valid_int(): first.append([int(two[0]), int(two[1]) * (1 if s == "+" else -1)])
	return Kit.flash((level - 1) % 6 + 1, salt, first)

func fact() -> String: return Levels.fact("num", q.a, q.d)
func sum() -> String: return "%d %s %d" % [q.a, "+" if q.d > 0 else "\u2212", absi(q.d)]
func words() -> String: return "%s = %s" % [sum(), "?" if stage == "play" else str(q.n)]

func begin(i: int) -> void:
	setup(i)
	tried = []
	peek = q.back
	build()

func controls() -> void:
	clear_box()
	if stage != "play": return
	answers(q.answers, choose, 200, Callable(), 62, tried)
	if not peek:
		var b := Btn.make(Rect2(size.x - 330, ground - 170, 280, 110), "", "Show me", Color("7a3e5d"), look)
		b.size_px = 44
		box.add_child(b)

func look() -> void:
	peek = true
	Sound.play("whoosh")
	Sound.say(["fl_look"])
	controls()

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	if i == q.right:
		clear_box()
		birds.append({gold = not peek, t = 0.0})
		burst(card().get_center(), 14, 0.8)
		right("yes%d" % (round_i % 3), "", 1.7)
		Sound.say(["eq_%d_%s%d" % [q.a, "p" if q.d > 0 else "m", absi(q.d)]])
		return
	tried.append(i)
	if not q.back and rounds.size() < 13:
		# It comes back once more at the end, with its picture
		var again: Dictionary = q.duplicate()
		again.back = true
		rounds.append(again)
	peek = true
	explain(Why.sum(q.a, "+" if q.d > 0 else "-", absi(q.d), q.answers[i]), ["fl_picture"], "Count the picture.", "more" if q.d > 0 else "less")
	controls()

func win() -> void:
	super()
	var gold := birds.filter(func(b): return b.gold).size()
	if gold: Sound.add(["fl_knew", "n_%d" % gold, "fl_heart"])

func _process(d: float) -> void:
	super(d)
	for b in birds: b.t += d

func card() -> Rect2: return Rect2(size.x / 2 - 250 + (40 if beast else 0), 296, 500, ground - 316)

func perch(i: int) -> Vector2:
	var u := (i + 0.5) / maxf(10, rounds.size())
	return Vector2(lerpf(90, size.x - 90, u), 214 + sin(u * PI) * 34)

func draw_flash() -> void:
	var wire := PackedVector2Array()
	for i in 33: wire.append(Vector2(size.x * i / 32.0, 214 + sin(clampf((size.x * i / 32.0 - 90) / (size.x - 180), 0, 1) * PI) * 34))
	draw_polyline(wire, Color("3b3a48"), 6, true)
	for i in birds.size():
		var b: Dictionary = birds[i]
		var u := minf(1, b.t * 1.4)
		var p := card().get_center().lerp(perch(i) - Vector2(0, 32), ease(u, -1.8)) - Vector2(0, sin(u * PI) * 60)
		if stage == "win": p += Vector2(wait * 60, -wait * 210) * (0.0 if Art.calm() else 1.0) + Vector2(0, sin(wait * 14 + i) * 12)
		var hop := 0.0 if Art.calm() or u < 1 else absf(sin(t * 3 + i * 2)) * 5
		if b.gold: draw_circle(p - Vector2(0, hop), 40, Color(0.91, 0.7, 0.23, 0.75), true, -1, true)
		pin(self, "e_bird", p - Vector2(0, hop), 66)
	if stage == "win": return
	var r := card()
	var left: int = rounds.size() - round_i - 1
	for k in mini(3, left): Art.panel(self, Rect2(r.position + Vector2(14, 12) * (k + 1), r.size), Color("e7dcc2"))
	var f := minf(1, anim * 3.5) if stage == "play" and tried.is_empty() else 1.0
	if stage != "play": r.position.y -= ease(minf(1, anim), 2) * 60
	var c := r.get_center()
	draw_set_transform(Vector2(c.x * (1 - f), 0), 0, Vector2(maxf(0.02, f), 1))
	Art.panel(self, r, Art.CREAM)
	draw_set_transform(Vector2.ZERO)
	if f < 1: return
	if peek:
		Art.text(self, sum(), Vector2(c.x, r.position.y + 52), 72, Art.INK)
		frames(Vector2(c.x, r.position.y + 166))
	else: Art.text(self, sum() if stage == "play" else words(), c, 124 if stage == "play" else 96, Art.INK)

## Ten frames: the start in orange, then what is added in blue, or what goes away crossed out.
func frames(c: Vector2) -> void:
	var top := maxi(q.a, q.n)
	var many := 1 if top <= 10 else 2
	var cell := 44.0
	for f in many:
		var o := c + Vector2((f - many / 2.0) * (cell * 5 + 18) + 9, -cell)
		draw_rect(Rect2(o, Vector2(cell * 5, cell * 2)), Color("efe3c6"))
		for i in 10:
			var p := o + Vector2(i % 5 + 0.5, i / 5 + 0.5) * cell
			var n := f * 10 + i
			draw_rect(Rect2(p - Vector2(cell, cell) / 2, Vector2(cell, cell)), Color("a8713f"), false, 3)
			if n < mini(q.a, q.n): Art.ball(self, p, cell * 0.38, Color("e07a2f"))
			elif n < top:
				Art.ball(self, p, cell * 0.38, Color("3f74a3") if q.d > 0 else Color("d8cfbd"))
				if q.d < 0: for s in [-1, 1]: draw_line(p + Vector2(-12, -12 * s), p + Vector2(12, 12 * s), Color("c4472d"), 6, true)
