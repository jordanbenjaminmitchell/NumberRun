extends "res://scripts/Act.gd"
## Guess, Then Measure: look first and guess, then the ruler comes out. Close is good.
var guess_ := 0
var show_t := 0.0            # the ruler lays itself out
var out := false
var tried: Array = []

func recipe() -> Array: return Kit.guess((level - 1) % 6 + 1, salt)
func fact() -> String: return "measuring"
func unit(n: int) -> String: return ("inch" if n == 1 else "inches") if q.unit == "in" else ("foot" if n == 1 else "feet")
func words() -> String:
	var done := stage in ["pause", "win"]
	match q.kind:
		"guess": return "%d %s!" % [q.n, unit(q.n)] if done else "How long is it? Measure it now!" if out else "Guess! About how many %s long?" % ("inches" if q.unit == "in" else "feet")
		"sense": return "About how long is a real %s?" % {firetruck = "fire truck", door = "door"}.get(q.thing, q.thing) if q.thing not in ["door", "giraffe"] else "About how tall is a real %s?" % q.thing
		"units":
			if done: return "%d feet = %d inches" % [q.n, q.n * 12]
			return ("It is %d feet long. In inches, the number is..." % q.n) if q.from == "ft" else ("It is %d inches long. In feet, the number is..." % (q.n * 12))
	return "%d \u2212 %d = %d" % [q.long[0], q.long[1], q.n] if done else "How much longer is the %s?" % q.pics[0]

func begin(i: int) -> void:
	setup(i)
	guess_ = 0
	out = false
	show_t = 0
	tried = []
	build()

func px() -> float: return minf(size.x * 0.76, 1100) / (q.top if q.kind == "guess" else 13)
func left() -> float: return size.x / 2 - minf(size.x * 0.76, 1100) / 2 + (40 if beast else 0)

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.kind == "guess":
		var n: int = q.top
		var w := minf(96, (size.x - 40) / n - 6)
		for i in n:
			var b := Btn.make(Rect2(size.x / 2 - n * (w + 6) / 2 + i * (w + 6) + 3, size.y - 132, w, 112), "", str(i + 1), Color("8d867b") if tried.has(i + 1) else Color("2f5d8a"), choose_n.bind(i + 1))
			b.size_px = 46
			box.add_child(b)
	else: answers(q.answers.map(func(a): return str(a)), choose, 300 if q.kind != "longer" else 200, Callable(), 48 if q.kind != "longer" else 62, tried)

func choose_n(v: int) -> void:
	if stage != "play" or tried.has(v): return
	guess_ = v
	if not out:
		out = true
		show_t = 0
		Sound.play("whoosh")
	if absi(v - q.n) <= 1:
		# One off is a good guess. The ruler shows the rest.
		clear_box()
		stage = "measure"
		anim = 0
		return
	tried.append(v)
	miss(["gu_toolong" if v > q.n else "gu_tooshort"], "Look at the ruler, and try again.", "ruler", 2.4)
	controls()

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	if i == q.right:
		clear_box()
		out = true
		burst(Vector2(size.x / 2, 330), 18, 0.9)
		right("yes%d" % (round_i % 3), "", 4.6 if q.kind == "units" else 3.0)
		Sound.say(["yes%d" % (round_i % 3)] + ({units = ["gu_why_" + ("ft" if str(q.get("from", "")) == "ft" else "in")], sense = ["ba_" + Reader.slug(str(q.answers[i])) if Reader.have("ba_" + Reader.slug(str(q.answers[i]))) else "gu_right"]}.get(q.kind, ["n_%d" % q.get("n", 0), "gu_inchlonger"])))
		return
	tried.append(i)
	match q.kind:
		"sense": miss(["gu_nosense_in" if str(q.answers[i]).ends_with("inches") else "gu_nosense_ft"], "An inch is short, like a bottle cap. A foot is long, like a ruler.", "units")
		"units": miss(["gu_nounits"], "An inch is much smaller than a foot.", "units")
		_: miss(["gu_nolonger"], "Count from where the short one ends." if level % 6 == 5 else "Measure each one first.", "ruler")
	controls()

func _process(d: float) -> void:
	super(d)
	if out: show_t += d
	if stage == "measure" and anim > 1.9:
		burst(Vector2(size.x / 2, 330), 18, 0.9)
		right("yes%d" % (round_i % 3), "Exactly right!" if guess_ == q.n else "So close! Good guess.", 3.4)
		Sound.say(["gu_exact" if guess_ == q.n else "gu_close", ("in_%d" if q.unit == "in" else "ft_%d") % q.n])

func table() -> float: return ground - 150
func bench() -> void:
	draw_rect(Rect2(60 + (100 if beast else 0), table() + 2, size.x - 120 - (100 if beast else 0), 150), Color("a8713f"))
	draw_rect(Rect2(60 + (100 if beast else 0), table() + 2, size.x - 120 - (100 if beast else 0), 9), Color("c99a55"))

func draw_guess() -> void:
	bench()
	var u := px()
	Gauge.lying(self, q.pic, left(), table(), u * q.n, 150)
	if not out:
		# One inch, or one foot, to compare with
		var c := Vector2(size.x / 2 + (40 if beast else 0), 236)
		Art.panel(self, Rect2(c.x - 230, c.y - 56, 460, 112), Art.CREAM)
		if q.unit == "in": Gauge.tile(self, c.x - 200, c.y - u / 2 if u < 100 else c.y - 48, minf(u, 96), 0)
		else: Gauge.foot(self, c.x - 200, c.y - 27, u, 0)
		Art.text(self, "This is one %s" % ("inch" if q.unit == "in" else "foot"), Vector2(c.x + 60, c.y), 34, Art.INK)
		return
	if q.unit == "in": Gauge.ruler(self, left(), table() + 16, u, 12)
	else: for i in q.top: Gauge.foot(self, left() + i * u, table() + 16, u, i)
	var n := mini(q.n, int(show_t * 5.0))
	for i in n: Art.text(self, str(i + 1), Vector2(left() + (i + 0.5) * u if q.unit == "ft" else left() + (i + 1) * u, table() - 128), 34, Art.CREAM, 12)
	if show_t > 1.2: draw_dashed_line(Vector2(left() + q.n * u, table() - 110), Vector2(left() + q.n * u, table() + 80), Color("c4472d"), 5, 10)
	if guess_:
		var g := Vector2(left() + guess_ * u, table() + 118)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -26), g + Vector2(20, 4), g + Vector2(-20, 4)]), Color("2f5d8a"))
		Art.text(self, "your guess", g + Vector2(0, 22), 24, Art.CREAM, 10)

func draw_sense() -> void:
	bench()
	var c := Vector2(size.x / 2 + (40 if beast else 0), table())
	Art.shadow(self, c, 240)
	stand(self, "e_" + q.thing, c, 270, 0.0 if Art.calm() else sin(t * 2) * 0.02)
	# An inch and a foot, next to each other
	var y := table() + 74
	Gauge.tile(self, c.x - 330, y - 16, 32, 0)
	Art.text(self, "1 inch", Vector2(c.x - 230, y), 30, Art.CREAM, 10)
	Gauge.foot(self, c.x - 90, y - 27, 384, 0)

func draw_units() -> void:
	bench()
	var u := minf(size.x * 0.76, 1100) / 4.4
	var x: float = size.x / 2 - u * q.n / 2 + (40 if beast else 0)
	var both := stage in ["pause", "win"]
	Gauge.lying(self, q.pic, x, table(), u * q.n, 150)
	if q.from == "ft" or both: for i in q.n: Gauge.foot(self, x + i * u, table() + 14, u, i)
	if q.from == "in" or both:
		var y := table() + (74 if both else 16)
		var w := u / 12
		for i in q.n * 12:
			draw_rect(Rect2(x + i * w + 1, y, w - 2, 40), Color("57a69a") if i % 2 == 0 else Color("2a7f7a"))
			if i % 12 == 11: Art.text(self, str(i + 1), Vector2(x + (i + 0.5) * w - 4, y + 58), 26, Art.CREAM, 10)

func draw_longer() -> void:
	bench()
	var u := px()
	var x := left()
	Gauge.ruler(self, x, table() + 16, u, 12)
	for i in 2:
		var a: float = x + q.from[i] * u
		var y: float = table() - (0 if i == 0 else 132)
		Gauge.lying(self, q.pics[i], a, y, q.long[i] * u, 100)
		for e in [a, a + q.long[i] * u]: draw_dashed_line(Vector2(e, y - 60), Vector2(e, table() + 60), Color(["c4472d", "2f5d8a"][i]), 4, 9)
		if stage != "play" or slips > 0: Art.text(self, "%d in" % q.long[i], Vector2(a + q.long[i] * u / 2, y - 100), 32, Art.CREAM, 12)
