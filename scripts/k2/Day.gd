extends "res://scripts/Act.gd"
## Day and Night Clock: the sky turns behind the clock. a.m. is from midnight to noon, p.m. is from noon to midnight.
var tried: Array = []
var sky_v := 720.0           # the time that the sky shows
var set_v := 720             # the clock the child sets
var pm := false
var drag := false
var last_a := 0.0
var picked: Array = []
const NAMES := {rooster = "The rooster crows", sunup = "The sun comes up", wake = "Time to wake up", breakfast = "Breakfast", schoolbus = "The bus to school", school = "School starts", busback = "The bus home from school", play = "Play after school", dinner = "Dinner", teeth = "Brush teeth for bed", story = "Bedtime story", bed = "Go to sleep", stars = "Look at the stars", owl = "The owl hoots"}

func recipe() -> Array: return Kit.day((level - 1) % 6 + 1, salt)
func fact() -> String: return "a.m. and p.m."
func words() -> String:
	var done := stage in ["pause", "win"]
	match q.kind:
		"half": return "%s, %s" % [NAMES[q.id], Kit.when(q.v)] if done else "%s, %s" % [NAMES[q.id], Kit.when(q.v).left(-5)]
		"set": return "%s, %s" % [NAMES[q.id], Kit.when(q.v)]
		"noon":
			if done: return "12:00 p.m. is noon" if q.pm else "12:00 a.m. is midnight"
			return "When is %s?" % ("noon" if q.pm else "midnight") if q.turned else "12:00 %s is..." % ("p.m." if q.pm else "a.m.")
		"order": return "Tap them in order, from morning to night" if not done else "What a day!"
	return "%s, and %s later: %s" % [Kit.when(q.v), "1 hour" if q.hours == 1 else "2 hours", Kit.when(q.to)] if done else "It is %s What time is it in %s?" % [Kit.when(q.v), "1 hour" if q.hours == 1 else "2 hours"]

func begin(i: int) -> void:
	setup(i)
	tried = []
	picked = []
	set_v = 0
	pm = false
	sky_v = 720 if q.kind != "later" else float(q.v)
	if q.kind == "half" and q.sky: sky_v = q.v
	build()

func mid_c() -> Vector2: return Vector2(size.x / 2 + (40 if beast else 0) + (-170 if q.kind == "set" else 0), 164 + rad())
func rad() -> float: return (ground - 176) / 2

func controls() -> void:
	clear_box()
	if stage != "play": return
	match q.kind:
		"half":
			for i in 2:
				var b := Btn.make(Rect2(size.x / 2 - 290 + i * 296, size.y - 140, 284, 124), "", "", Color("8d867b") if tried.has(i) else Color(["e9b23b", "4a4e8a"][i]), half.bind(i == 1))
				b.set_meta("read", ["a.m.", "p.m."][i])
				b.draw_more = func(n: Btn, c: Vector2):
					pin(n, ["e_sun", "e_moon"][i], c - Vector2(82, 0), 76)
					Art.text(n, ["a.m.", "p.m."][i], c + Vector2(42, 0), 56, [Art.INK, Art.CREAM][i])
				box.add_child(b)
		"set":
			var x := size.x / 2 - 430
			for i in 2:
				var b := Btn.make(Rect2(x + i * 206, size.y - 140, 196, 124), "", ["+1 hour", "+5 min"][i], Color(["c4472d", "2f5d8a"][i]), add.bind([60, 5][i]))
				b.size_px = 42
				box.add_child(b)
			var h := Btn.make(Rect2(x + 412, size.y - 140, 190, 124), "", "p.m." if pm else "a.m.", Color("4a4e8a") if pm else Color("d9692a"), func():
				if stage != "play": return
				pm = not pm
				Sound.say(["dy_pm" if pm else "dy_am"])
				controls())
			h.size_px = 52
			box.add_child(h)
			box.add_child(big_button(Rect2(x + 612, size.y - 140, 250, 124), "check", "Done", check))
		"noon", "later": answers(q.answers, choose, 290, Callable(), 46, tried)

func add(by: int) -> void:
	if stage != "play": return
	set_v = posmod(set_v + by, 720)
	Sound.play("tap", 1.1)
	Sound.say(["tis_%d" % set_v])

func half(p: bool) -> void:
	if stage != "play" or tried.has(int(p)): return
	if p == q.pm:
		clear_box()
		won(["dy_%s" % q.id] + Kit.say_when(q.v))
		return
	tried.append(int(p))
	miss(["dy_isam" if not q.pm else "dy_ispm"], "a.m. is before noon. p.m. is after noon.", "ampm")
	controls()

func won(lines: Array) -> void:
	Sound.play("sparkle")
	burst(mid_c(), 18, 0.9)
	right("yes%d" % (round_i % 3), "", 3.6)
	Sound.say(["yes%d" % (round_i % 3)] + lines)

func check() -> void:
	if stage != "play": return
	if set_v != q.v % 720:
		miss(["dy_youset", "tis_%d" % set_v, "dy_need", "tis_%d" % (q.v % 720)], "Your clock says %s." % Kit.when(set_v).left(-5), "clock")
		return
	if pm != q.pm:
		miss(["dy_isam" if not q.pm else "dy_ispm"], "The time is right. Is it a.m. or p.m.?", "ampm")
		return
	clear_box()
	won(["dy_%s" % q.id])

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	if i == q.right:
		clear_box()
		won((["dy_noon"] if q.pm else ["dy_midnight"]) if q.kind == "noon" else Kit.say_when(q.to))
		return
	tried.append(i)
	if q.kind == "noon": miss(["dy_nonoon"], "Noon is lunch time. Midnight is when we sleep.", "ampm")
	else:
		var crosses: bool = (q.v < 720) != (q.to < 720)
		miss(["dy_crosses" if crosses else "dy_onehour"], "Going past 12 changes a.m. to p.m." if crosses else "Only the hour changes.", "ampm")
	controls()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and drag and stage == "play":
		var a: float = (e.position - mid_c()).angle()
		var d := wrapf(a - last_a, -PI, PI)
		var steps := roundi(d / (TAU / 12))
		if steps:
			last_a = wrapf(last_a + steps * TAU / 12, -PI, PI)
			set_v = posmod(set_v + steps * 5, 720)
			Sound.play("tap", 1.2)
		return
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	if not e.pressed:
		if drag: Sound.say(["tis_%d" % set_v])
		drag = false
		return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	if q.kind == "set" and e.position.distance_to(mid_c()) < rad():
		drag = true
		last_a = (e.position - mid_c()).angle()
	elif q.kind == "order":
		for i in 4: if card(i).has_point(e.position): tap_card(i)

func card(i: int) -> Rect2:
	var w := minf(280, (size.x - 180) / 4)
	return Rect2(size.x / 2 + (i - 2) * w + 8 + (50 if beast else 0), 176, w - 16, ground - 196)

func tap_card(i: int) -> void:
	if picked.has(i): return
	if q.items[i] != q.order[picked.size()]:
		miss(["dy_noorder"], "What do we do before that?", "ampm")
		return
	picked.append(i)
	Sound.play("coin", 0.8 + picked.size() * 0.15)
	Sound.say(["dy_%s" % Kit.DAILY[q.items[i]][0]])
	if picked.size() == 4:
		burst(Vector2(size.x / 2, 330), 24, 1.0)
		right("yes%d" % (round_i % 3), "", 3.6)
		Sound.add(["yes%d" % (round_i % 3)])

func _process(d: float) -> void:
	super(d)
	var to := sky_v
	match q.kind:
		"half": if stage != "play": to = q.v
		"set": to = set_v + (720 if pm else 0)
		"noon": if stage != "play" or tried.size(): to = q.v
		"later": to = q.to if stage != "play" else q.v
		"order": to = Kit.DAILY[q.items[picked[-1]]][1] if picked.size() else 380
	sky_v = fposmod(sky_v + wrapf(to - sky_v, -720, 720) * (1 - pow(0.05, d)), 1440)

# ---------------------------------------------------------------- drawing
## The sky in a round window: the sun is on top at noon, and the moon is on top at midnight.
func sky(c: Vector2, r: float, v: float) -> void:
	var light := clampf(0.5 - cos(v / 1440 * TAU) * 0.9, 0, 1)
	var day_ := Color("8fc7d8")
	var night := Color("2b2f55")
	draw_colored_polygon(Art.snipped(c + Vector2(3, 8), r, 40), Color(0.13, 0.09, 0.12, 0.3))
	draw_colored_polygon(Art.snipped(c, r, 40), night.lerp(day_, light))
	for i in 9: if light < 0.6: draw_circle(c + Vector2.from_angle(i * 2.4 - PI) * r * (0.5 + 0.4 * fposmod(i * 0.37, 1.0)) * Vector2(1, 0.9), 3.5, Color(1, 1, 0.9, 1 - light * 1.6), true, -1, true)
	var a := v / 1440 * TAU + PI / 2
	for s in 2:
		var p := c + Vector2.from_angle(a + s * PI) * r * 0.76
		if p.y < c.y + r * 0.34: pin(self, ["e_sun", "e_moon"][s], p, r * 0.34)
	# The ground hides whatever has gone down
	var g := PackedVector2Array()
	for i in 21:
		var b := lerpf(0.36, PI - 0.36, i / 20.0)
		g.append(c + Vector2(cos(b), sin(b)) * r)
	draw_colored_polygon(g, Color("4e7f4b").darkened(0.45 * (1 - light)))

func draw_half() -> void:
	var r := rad()
	var show: bool = q.sky or stage != "play" or tried.size() > 0
	var c := mid_c()
	if show: sky(c - Vector2(r * 1.15, 0), r, sky_v)
	else:
		draw_colored_polygon(Art.snipped(c - Vector2(r * 1.15, 0), r, 40), Color("6b6257"))
		Art.text(self, "?", c - Vector2(r * 1.15, 0), 150, Art.CREAM)
	Art.clock(self, c + Vector2(r * 1.15, 0), r * 0.92, q.v % 720)
	var p := c + Vector2(0, r * 0.62)
	Art.panel(self, Rect2(p - Vector2(88, 88), Vector2(176, 176)), Art.CREAM)
	pin(self, "e_" + q.pic, p, 138, 0.0 if Art.calm() else sin(t * 2) * 0.04)

func draw_set() -> void:
	var c := mid_c()
	var r := rad()
	Art.clock(self, c, r * 0.8, set_v, true)
	var s := Vector2(c.x + r * 2.0, c.y - r * 0.2)
	sky(s, r * 0.72, sky_v)
	Art.panel(self, Rect2(s.x - 130, c.y + r * 0.62, 260, 76), Art.CREAM)
	Art.text(self, Kit.when(set_v + (720 if pm else 0)), Vector2(s.x, c.y + r * 0.62 + 38), 46, Art.INK)
	Art.panel(self, Rect2(c.x - r - 160, c.y + r - 142, 132, 132), Art.CREAM)
	pin(self, "e_" + q.pic, Vector2(c.x - r - 94, c.y + r - 76), 104)

func draw_noon() -> void:
	var r := rad()
	var c := mid_c()
	if stage != "play" or tried.size(): sky(c - Vector2(r * 1.15, 0), r, sky_v)
	else:
		draw_colored_polygon(Art.snipped(c - Vector2(r * 1.15, 0), r, 40), Color("6b6257"))
		Art.text(self, "?", c - Vector2(r * 1.15, 0), 150, Art.CREAM)
	Art.clock(self, c + Vector2(r * 1.15, 0), r * 0.92, 0)
	if stage != "play": pin(self, "e_pizza" if q.pm else "e_asleep", c + Vector2(0, r * 0.7), 130)

func draw_later() -> void:
	var r := rad()
	var c := mid_c()
	sky(c - Vector2(r * 1.15, 0), r, sky_v)
	var v: float = sky_v if stage != "play" else float(q.v)
	Art.clock(self, c + Vector2(r * 1.15, 0), r * 0.92, fposmod(v, 720))

func draw_order() -> void:
	for i in 4:
		var r := card(i)
		var k := picked.find(i)
		var d: Array = Kit.DAILY[q.items[i]]
		Art.panel(self, r, Color("e9b23b") if k >= 0 else Art.CREAM)
		pin(self, "e_" + d[2], r.get_center() - Vector2(0, 40), minf(170, r.size.x * 0.7))
		var two: Array = halve(NAMES[d[0]]) if NAMES[d[0]].length() > 12 else [NAMES[d[0]]]
		for j in two.size(): Art.text(self, two[j], Vector2(r.get_center().x, r.end.y - 86 + j * 34), 28, Art.INK)
		if k >= 0:
			draw_colored_polygon(Art.snipped(r.position + Vector2(34, 32), 32, 16), Color("4e7f4b"))
			Art.text(self, str(k + 1), r.position + Vector2(34, 32), 38, Art.CREAM)
			Art.text(self, Kit.when(d[1]), Vector2(r.get_center().x + 26, r.position.y + 34), 26, Color("7a3e5d"))
