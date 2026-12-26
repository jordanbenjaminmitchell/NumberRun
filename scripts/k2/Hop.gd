extends "res://scripts/Act.gd"
## Hundred Chart Hop: down is ten more, up is ten less, and sideways is one. Later most of the chart is folded away.
var tried: Array = []
var frog := 1                # the number it sits on
var from_n := 1
var hop_t := 1.0
var trail: Array = []
var wrong := 0
var open := false            # the folded chart opens after a miss

func recipe() -> Array: return Kit.hop((level - 1) % 6 + 1, salt)
func fact() -> String: return "ten more, ten less"
func words() -> String:
	if stage in ["pause", "win"]: return "%d %s %d = %d" % [q.a, "+" if q.by > 0 else "\u2212", absi(q.by), q.n]
	if q.kind == "hops": return "%d %s %d. Hop there!" % [q.a, "+" if q.by > 0 else "\u2212", absi(q.by)]
	return "%d %s than %d?" % [absi(q.by), "more" if q.by > 0 else "less", q.a]

func begin(i: int) -> void:
	setup(i)
	tried = []
	trail = []
	wrong = 0
	open = false
	frog = q.a if q.kind != "blocks" else 1
	from_n = frog
	hop_t = 1
	build()

func grid() -> Rect2:
	var h := (size.y - 34 if q.kind == "tap" else ground) - 184.0
	var w := minf(h * 1.7, size.x * 0.62)
	return Rect2(size.x / 2 - w / 2 + (60 if beast else 0), 172, w, h)
func cell(n: int) -> Rect2:
	var r := grid()
	var s := Vector2(r.size.x / 10, r.size.y / 10)
	return Rect2(r.position + Vector2((n - 1) % 10, (n - 1) / 10) * s, s)

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.kind in ["blind", "blocks"]: answers(q.answers, choose, 220, Callable(), 62, tried)
	elif q.kind == "hops":
		for i in 4:
			var b := Btn.make(Rect2(size.x / 2 - 446 + i * 146, size.y - 138, 138, 120), "", "", Color(["2f5d8a", "2f5d8a", "2a7f7a", "2a7f7a"][i]), step.bind([10, -10, -1, 1][i]))
			b.set_meta("read", ["10 more", "10 less", "1 less", "1 more"][i])
			b.draw_more = func(k: Btn, c: Vector2):
				var d: Vector2 = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][i]
				var n := Vector2(-d.y, d.x)
				k.draw_colored_polygon(PackedVector2Array([c - Vector2(0, 16) + d * 26, c - Vector2(0, 16) - d * 12 + n * 26, c - Vector2(0, 16) - d * 12 - n * 26]), Art.CREAM)
				Art.text(k, ["+10", "\u221210", "\u22121", "+1"][i], c + Vector2(0, 32), 28, Art.CREAM)
			box.add_child(b)
		box.add_child(big_button(Rect2(size.x / 2 + 146, size.y - 138, 280, 120), "check", "Done", done))

func go(n: int) -> void:
	from_n = frog
	frog = n
	hop_t = 0
	Sound.play("jump", 1.2)

func step(by: int) -> void:
	if stage != "play" or hop_t < 0.6: return
	var to := frog + by
	# Sideways stays in the row, except at its end, where the next number starts a new row
	if to < 1 or to > 100:
		Sound.play("squeak")
		return
	trail.append(frog)
	go(to)
	Sound.say(["n_%d" % to])

func done() -> void:
	if stage != "play": return
	if frog == q.n:
		won()
		return
	wrong = frog
	miss(["hc_at", "n_%d" % frog] + (["hc_back", "n_%d" % q.a]), "Start at %d. Tens go down, ones go across." % q.a if q.by > 0 else "Start at %d. Taking tens goes up." % q.a, "chart")
	trail = []
	go(q.a)

func won() -> void:
	clear_box()
	burst(cell(q.n).get_center() if q.kind != "blocks" else Vector2(size.x / 2, 330), 20, 0.9)
	right("yes%d" % (round_i % 3), "", 3.0)
	Sound.say(["yes%d" % (round_i % 3)] + say_num(q.n))

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	if i == q.right:
		open = true
		if q.kind == "blind":
			trail.append(q.a)
			go(q.n)
		won()
		return
	tried.append(i)
	wrong = q.answers[i]
	open = true
	miss(["hc_moredown" if q.by > 0 else "hc_lessup"] if q.kind == "blind" else ["hc_hundreds" if absi(q.by) == 100 else "hc_tens"], ("Ten more is one row down." if q.by > 0 else "Ten less is one row up.") if q.kind == "blind" else ("Only the hundreds change." if absi(q.by) == 100 else "Look at the tens."), "chart")
	controls()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or q.kind != "tap" or not grid().has_point(e.position): return
	for n in range(1, 101): if cell(n).has_point(e.position):
		if n == q.a: return
		if n == q.n:
			trail.append(q.a)
			go(n)
			won()
			return
		wrong = n
		miss(["hc_thatis", "n_%d" % n, "hc_moredown" if q.by > 0 else "hc_lessup"], "That is %d. One row %s." % [n, "down" if q.by > 0 else "up"], "chart")
		return

func _process(d: float) -> void:
	super(d)
	hop_t = minf(1, hop_t + d * 2.6)

func draw_tap() -> void: chart()
func draw_blind() -> void: chart()
func draw_hops() -> void: chart()

func chart() -> void:
	var g := grid()
	Art.panel(self, g.grow(12), Color("7a4e2c"))
	Art.panel(self, g.grow(4), Art.CREAM)
	var s := cell(1).size
	var px := int(s.y * 0.62)
	for n in range(1, 101):
		var r := cell(n)
		var near: bool = q.kind != "blind" or open or n == q.a
		if n == q.n and stage != "play": draw_rect(r, Color("8fbf7a"))
		elif n == q.a: draw_rect(r, Color("f6d68a"))
		elif n == wrong and stage == "play": draw_rect(r, Color("eab0a0"))
		elif trail.has(n): draw_rect(r, Color("cfe3dc"))
		elif (n - 1) / 10 % 2: draw_rect(r, Color(0.6, 0.45, 0.25, 0.08))
		draw_rect(r, Color("c9b48a"), false, 1.5)
		if near: Art.text(self, str(n), r.get_center() + Vector2(s.x * 0.22 if n == frog and hop_t >= 1 else 0.0, 0), px, Art.INK)
	for i in trail.size():
		var a := cell(trail[i]).get_center()
		var b := cell(trail[i + 1] if i + 1 < trail.size() else frog).get_center()
		# A hop to the next row starts at its other end, with no line across the chart
		if absf(a.x - b.x) < s.x * 1.5: draw_line(a, b, Color(0.18, 0.36, 0.54, 0.5), 5, true)
	var p := cell(from_n).get_center().lerp(cell(frog).get_center(), hop_t) - Vector2(0, sin(hop_t * PI) * 50) - Vector2(s.x * 0.4 * (1.0 if hop_t >= 1 else hop_t), 0)
	pin(self, "e_frog", p, minf(s.y * 1.3, s.x * 0.8))

func draw_blocks() -> void:
	draw_rect(Rect2(60, ground - 34, size.x - 120, 44), Color("a8713f"))
	var c := Vector2(size.x / 2 + (50 if beast else 0), ground - 170)
	var v: int = q.n if stage != "play" else q.a
	var s := minf(21, (size.x - 260) / blocks_wide(989))
	blocks(self, c, v, s)
	Art.panel(self, Rect2(c.x - 130, 164, 260, 92), Art.CREAM)
	var str_ := str(v)
	var hot: int = 0 if absi(q.by) == 100 else 1
	for i in 3: Art.text(self, str_[i], Vector2(c.x + (i - 1) * 58, 210), 66, Color("c4472d") if i == hot and (tried.size() or stage != "play") else Art.INK)
