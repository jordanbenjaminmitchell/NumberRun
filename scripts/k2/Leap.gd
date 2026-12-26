extends "res://scripts/Act.gd"
## Number Line Leap: a frog on a line that is also a ruler. Big jumps are split into tens and ones.
var tried: Array = []
var at_v := 0.0              # where the frog is
var goal := 0.0
var hops: Array = []         # {from, by}
var hop_t := 1.0
var from_v := 0.0
var wrong_at := -1

func recipe() -> Array: return Kit.leap((level - 1) % 6 + 1, salt)
func fact() -> String: return "the number line"
func jumped() -> int: return hops.reduce(func(s, h): return s + absi(h.by), 0)
func words() -> String:
	var done := stage in ["pause", "win"]
	var sg := "+" if q.get("sign", 1) > 0 else "\u2212"
	match q.kind:
		"find": return "Take the frog to %d" % q.n if not done else "%d!" % q.n
		"jump":
			if done: return "%d %s %d = %d" % [q.a, sg, q.b, q.n] + (" feet" if q.feet else "")
			if stage == "ask": return "Where did the frog land?" if not q.feet else "How long is it now?"
			return "The rope is %d feet. Cut off %d feet." % [q.a, q.b] if q.feet and q.sign < 0 else "The path is %d feet. Add %d more feet." % [q.a, q.b] if q.feet else "Start at %d. Jump %s %d" % [q.a, "ahead" if q.sign > 0 else "back", q.b]
	if done: return "%d to %d is %d" % [q.a, q.n, q.b]
	return "How far did the frog jump?" if stage == "ask" else "Jump from %d to the flag" % q.a

func ask_lines() -> Array:
	if stage != "ask": return q.lines
	return ["le_howfar"] if q.kind == "far" else ["le_howlong"] if q.feet else ["le_where"]

func begin(i: int) -> void:
	setup(i)
	tried = []
	hops = []
	wrong_at = -1
	at_v = 0.0 if q.kind == "find" else float(q.a)
	from_v = at_v
	goal = at_v
	hop_t = 1
	build()

func build() -> void:
	super()
	beast_at = Vector2(size.x * 0.085, line_y() - 14)

func x_of(v: float) -> float:
	var w := size.x - 160
	return 80 + v / q.top * w
func line_y() -> float: return ground - 120

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.answers, choose, 200, Callable(), 62, tried)
	elif stage == "play" and q.kind != "find":
		var sg := "+" if q.sign > 0 else "\u2212"
		for i in 2:
			var by: int = [10, 1][i]
			var b := Btn.make(Rect2(size.x / 2 - 420 + i * 226, size.y - 140, 214, 124), "", "%s%d" % [sg, by], Color(["2f5d8a", "2a7f7a"][i]), jump.bind(by))
			b.size_px = 58
			b.set_meta("read", str(by))
			box.add_child(b)
		box.add_child(Btn.make(Rect2(size.x / 2 + 32, size.y - 134, 112, 112), "undo", "", Color("d9692a"), undo))
		box.add_child(big_button(Rect2(size.x / 2 + 160, size.y - 140, 270, 124), "check", "Done", done_jumping))

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or q.kind != "find" or e.position.y < 170 or hop_t < 1: return
	var each := 1 if q.top == 20 else 5
	var v := clampi(roundi((e.position.x - 80) / (size.x - 160) * q.top / each) * each, 0, q.top)
	go(float(v))
	if v == q.n:
		clear_box()
		burst(Vector2(x_of(v), line_y() - 60), 18, 0.9)
		right("yes%d" % (round_i % 3), "", 2.8)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % v])
	else:
		wrong_at = v
		miss(["le_landed", "n_%d" % v, "le_find", "n_%d" % q.n], "That is %d. Go %s." % [v, "right" if v < q.n else "left"], "line", 2.0)

func go(v: float) -> void:
	from_v = at_v
	goal = v
	hop_t = 0
	Sound.play("jump", 1.1)

func jump(by: int) -> void:
	if stage != "play" or hop_t < 0.7: return
	var to: int = int(goal) + by * q.sign
	if to < 0 or to > 100 or jumped() + by > 99:
		Sound.play("squeak")
		return
	at_v = goal
	hops.append({from = int(goal), by = by * q.sign})
	go(float(to))
	Sound.say(["n_%d" % (jumped() if q.kind == "jump" else to)])

func undo() -> void:
	if stage != "play" or hops.is_empty(): return
	var h: Dictionary = hops.pop_back()
	go(float(h.from))
	Sound.play("minus")

func done_jumping() -> void:
	if stage != "play": return
	if q.kind == "jump" and jumped() != q.b:
		miss(["le_youjumped", "n_%d" % jumped(), "le_need", "n_%d" % q.b], "You jumped %d. Jump %d." % [jumped(), q.b], "line")
		return
	if q.kind == "far" and int(goal) != q.n:
		miss(["le_landed", "n_%d" % int(goal), "le_flag", "n_%d" % q.n], "You are at %d. The flag is at %d." % [int(goal), q.n], "line")
		return
	stage = "ask"
	Sound.play("sparkle")
	Sound.say(ask_lines())
	controls()

func choose(i: int) -> void:
	if stage != "ask" or tried.has(i): return
	if i == q.right:
		clear_box()
		burst(Vector2(x_of(goal), line_y() - 60), 18, 0.9)
		right("yes%d" % (round_i % 3), "", 3.4)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % q.answers[i]] + (["le_feet"] if q.feet else []))
		return
	tried.append(i)
	miss(["le_countjumps"], "Count the big jumps by ten, then the small ones.", "line")
	controls()

func _process(d: float) -> void:
	super(d)
	if hop_t < 1:
		hop_t = minf(1, hop_t + d * (2.6 if absf(goal - from_v) < 12 else 1.5))
		at_v = lerpf(from_v, goal, hop_t)
		if hop_t >= 1: Sound.play("tap", 0.8)

func draw_find() -> void: board()
func draw_jump() -> void: board()
func draw_far() -> void: board()

func board() -> void:
	var y := line_y()
	var a := x_of(0)
	var b := x_of(q.top)
	Art.panel(self, Rect2(a - 44, y - 20, b - a + 88, 118), Color("e9b23b") if q.feet else Art.CREAM)
	if q.feet:
		# The rope, or the path, is as long as it is now
		var was: float = x_of(q.a)
		var now := x_of(at_v)
		draw_line(Vector2(a, y - 34), Vector2(maxf(was, now) if q.sign > 0 else was, y - 34), Color(0.5, 0.35, 0.2, 0.35), 16, true)
		draw_line(Vector2(a, y - 34), Vector2(now, y - 34), Color("8a5a3a"), 16, true)
		for k in int((now - a) / 26): draw_line(Vector2(a + k * 26 + 4, y - 40), Vector2(a + k * 26 + 14, y - 28), Color("c99a55"), 4, true)
	draw_line(Vector2(a, y), Vector2(b, y), Art.INK, 7, true)
	var small: bool = q.top == 20
	for v in range(0, q.top + 1, 1 if small else 5 if level % 6 == 2 or size.x < 1200 else 1):
		var ten := v % 10 == 0
		var five := v % 5 == 0
		draw_line(Vector2(x_of(v), y), Vector2(x_of(v), y + (30 if ten else 22 if five else 12)), Art.INK, 5 if ten else 3, true)
		var tell_: bool = v % 5 == 0 if small else ten and (level % 6 != 2 or v % 50 == 0 or slips > 0 or stage != "play")
		if tell_: Art.text(self, str(v), Vector2(x_of(v), y + 56), 34, Art.INK)
	# Every jump writes itself above the line
	for h in hops:
		var p := PackedVector2Array()
		var x0 := x_of(h.from)
		var x1 := x_of(h.from + h.by)
		var tall := 74.0 if absi(h.by) == 10 else 26.0
		for k in 17: p.append(Vector2(lerpf(x0, x1, k / 16.0), y - 10 - sin(k / 16.0 * PI) * tall))
		draw_polyline(p, Color("2f5d8a") if absi(h.by) == 10 else Color("2a7f7a"), 6, true)
		if absi(h.by) == 10: Art.text(self, "%s10" % ("+" if h.by > 0 else "\u2212"), Vector2((x0 + x1) / 2, y - 104), 28, Art.CREAM, 12)
	if q.kind != "find": mark(q.a, Color("c4472d"))
	if q.kind == "far": stand(self, "e_flag", Vector2(x_of(q.n) + 14, y - 4), 110)
	if stage in ["pause", "win"]: mark(q.n, Color("4e7f4b"))
	elif stage == "ask" and q.kind == "jump": Art.text(self, "?", Vector2(x_of(q.n), y + 56), 44, Color("c4472d"), 14)
	elif wrong_at >= 0: mark(wrong_at, Color("c4472d"))
	var up := sin(hop_t * PI) * minf(120, 30 + absf(goal - from_v) / q.top * 500) if hop_t < 1 else 0.0
	var idle := 0.0 if Art.calm() else absf(sin(t * 2.4)) * 4
	Art.shadow(self, Vector2(x_of(at_v), y - 4), 60)
	pin(self, "e_frog", Vector2(x_of(at_v), y - 42 - up - idle), 84, 0.0 if hop_t >= 1 else sin(hop_t * PI) * 0.2 * signf(goal - from_v))

func mark(v: int, c: Color) -> void:
	var p := Vector2(x_of(v), line_y() + 56)
	draw_colored_polygon(Art.snipped(p, 31, 18), c)
	Art.text(self, str(v), p, 32 if v < 100 else 26, Art.CREAM)
