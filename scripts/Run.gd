extends Control
## One level. Run into a piece to grab it, tap to jump over it, land on the target at the gate.
const FAST := 340.0
const NEAR := 390.0      # the runner slows down this far before a piece
const HIT := 112.0       # and grabs it at this distance
const GAP := 760.0
const MINUS := "\u2212"
var main
var mode := "num"
var level := 1
var salt := 0
var lv: Dictionary
var value := 1
var shown := 1.0
var items: Array = []    # {x, d, state} state: 0 ahead, 1 grabbed, 2 jumped, 3 bounced
var idx := 0
var gate := 0.0
var gate_drawn := 0.0
var px := 0.0
var state := "run"
var clock_t := 0.0
var phase := 0.0
var jump := -1.0
var jump_len := 0.75
var jump_a := 0.0
var jump_b := 0.0
var jump_over := false
var laps := 0
var hint := 0
var sum := ""
var sum_t := 0.0
var pop := 0.0
var bits: Array = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	lv = Levels.make(mode, level, salt)
	value = lv.start
	shown = value
	lay(lv.items, 500)
	add_child(Btn.make(Rect2(48, 28, 88, 88), "grid", "", Color("18b8c4"), func(): main.open("map")))
	var lines: Array = [goal_line()]
	if level <= 2 and salt == 0: lines.append("how")
	Sound.say(lines)

func goal_line() -> String:
	return "get_%d" % lv.target if mode == "num" else "tget_%d" % (int(lv.target) % 720)

func lay(list: Array, from: float) -> void:
	items.clear()
	idx = 0
	var x := from
	for d in list:
		x += GAP
		items.append({x = x, d = d, state = 0})
	gate = x + GAP
	if laps == 0: gate_drawn = gate

func think_speed() -> float:
	return 135.0 if Save.on("fast", false) else 62.0

func ahead() -> float:
	return items[idx].x - px if idx < items.size() else INF

func tap() -> void:
	if state != "run" or jump >= 0: return
	Sound.play("jump")
	jump = 0
	jump_a = px
	jump_over = ahead() < NEAR + 60
	if jump_over:
		jump_b = items[idx].x + 125
		jump_len = 0.8
	else:
		jump_b = px + 170
		jump_len = 0.5

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: tap()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_up"): tap()

func _process(d: float) -> void:
	clock_t += d
	sum_t = maxf(0, sum_t - d)
	pop = maxf(0, pop - d * 3)
	shown = lerpf(shown, value, minf(1, d * 7))
	if state == "run": step(d)
	elif state == "miss":
		if clock_t > 1.6: gate_drawn = lerpf(gate_drawn, gate, minf(1, d * 5))
		if clock_t > 3.0:
			gate_drawn = gate
			state = "run"
	elif state == "win":
		phase += d * 9
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	queue_redraw()

func step(d: float) -> void:
	if jump >= 0:
		jump += d / jump_len
		px = lerpf(jump_a, jump_b, minf(jump, 1))
		if jump >= 1:
			jump = -1
			if jump_over:
				items[idx].state = 2
				idx += 1
		return
	var a := ahead()
	var speed := think_speed() if a < NEAR else FAST
	px += speed * d
	phase += d * (4.5 + speed / 50)
	if ahead() <= HIT: grab()
	elif idx >= items.size() and px + 120 >= gate: arrive()

func grab() -> void:
	var it: Dictionary = items[idx]
	idx += 1
	var to: int = value + it.d
	if to < lv.lo or to > lv.hi:
		it.state = 3
		Sound.play("bump")
		sum = ""
		Sound.say(["tfar" if mode == "clock" else ("toobig" if it.d > 0 else "toosmall")])
		return
	it.state = 1
	sum = "%s %s %s = %s" % [Levels.show(mode, value), "+" if it.d > 0 else MINUS, piece(it.d), Levels.show(mode, to)]
	sum_t = 2.4
	pop = 1
	var sgn := "p" if it.d > 0 else "m"
	Sound.play("plus" if it.d > 0 else "minus")
	if mode == "num": Sound.say(["eq_%d_%s%d" % [value, sgn, absi(it.d)]])
	else: Sound.say(["t_%s%d" % [sgn, absi(it.d)], "tis_%d" % (to % 720)])
	value = to

func piece(d: int) -> String:
	if mode == "num": return str(absi(d))
	return "1 hour" if absi(d) == 60 else "%d min" % absi(d)

func arrive() -> void:
	clock_t = 0
	if value == lv.target:
		state = "win"
		var stars := maxi(1, 3 - laps)
		Save.add_stars(mode, level, stars)
		Sound.play("win")
		Sound.say(["win%d" % (rng.randi() % 4)])
		for i in 90:
			bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color.from_hsv(rng.randf(), 0.7, 1), r = rng.randf_range(6, 13)})
		get_tree().create_timer(1.7).timeout.connect(finish.bind(stars))
	else:
		state = "miss"
		laps += 1
		Sound.play("bump")
		var v := value % 720
		Sound.say(["have_%d" % value if mode == "num" else "tis_%d" % v, goal_line(), "again"])
		var fix := Levels.fix(mode, level, value, lv.target, lv.lo, lv.hi, rng)
		lay(fix, gate - 100)

func finish(stars: int) -> void:
	var c := size / 2
	var box := Control.new()
	box.size = Vector2(700, 360)
	box.position = Vector2(maxf(c.x - 350, size.x * 0.24 + 130), c.y - 180)
	box.draw.connect(func():
		Art.panel(box, Rect2(Vector2.ZERO, box.size), Color("fff6df"), 44, 8)
		for i in 3:
			var p := Btn.star(Vector2(350 + (i - 1) * 150, 110 - (12 if i == 1 else 0)), 72 if i == 1 else 62)
			box.draw_colored_polygon(p, Color("ffc21f") if i < stars else Color("d9d2bd"))
			p.append(p[0])
			box.draw_polyline(p, Art.INK, 6, true))
	add_child(box)
	box.add_child(Btn.make(Rect2(50, 214, 130, 116), "grid", "", Color("18b8c4"), func(): main.open("map")))
	box.add_child(Btn.make(Rect2(206, 214, 130, 116), "again", "", Color("ff9f1c"), func(): main.open("run", {mode = mode, level = level, salt = salt + 1})))
	box.add_child(Btn.make(Rect2(362, 214, 288, 116), "next", "", Color("2ec46d"), func():
		if level < 18: main.open("run", {mode = mode, level = level + 1})
		else: main.open("map")))

func _draw() -> void:
	var g := size.y - 150
	var home := size.x * 0.24
	var cam := px - home
	Art.scenery(self, size, cam, mode, g)
	for i in items.size():
		if state != "miss" or clock_t > 1.6: draw_piece(i, cam, g)
	draw_gate(gate_drawn - cam, g)
	var y := 0.0
	if jump >= 0: y = sin(PI * minf(jump, 1)) * (235 if jump_over else 85)
	if state == "win": y = absf(sin(clock_t * 6)) * 60
	var h := 160 * (1 + sin(pop * PI) * 0.18)
	Art.runner(self, mode, shown if mode == "clock" else float(value), Vector2(home, g - y), h, phase, y > 6, state == "win")
	draw_chips()
	draw_hud()
	for b in bits: draw_rect(Rect2(b.p, Vector2(b.r, b.r * 1.5)), b.c)

func draw_piece(i: int, cam: float, g: float) -> void:
	var it: Dictionary = items[i]
	var x: float = it.x - cam
	if x < -150 or x > size.x + 150 or it.state == 1: return
	var r := Rect2(x - 62, g - 136, 124, 130)
	if laps > 0 and it.state == 0 and hint_mask() & (1 << i):
		draw_circle(r.get_center(), 100 + sin(Time.get_ticks_msec() * 0.006) * 8, Color(1, 0.93, 0.4, 0.65), true, -1, true)
	var c := Color("2e86ff") if it.d > 0 else Color("ff5c5c")
	if it.state >= 2: c.a = 0.4
	Art.panel(self, r, c, 28, 6)
	var n := absi(it.d)
	var big := ("+" if it.d > 0 else MINUS) + str(1 if n == 60 else n)
	Art.text(self, big, r.position + Vector2(62, 46), 62, Color.WHITE, 14)
	if mode == "clock":
		Art.text(self, "hour" if n == 60 else "min", r.position + Vector2(62, 98), 34, Color.WHITE, 10)
	else:
		var per := 5
		for k in n:
			var in_row := mini(per, n - (k / per) * per)
			var p := r.position + Vector2(62 + (k % per - (in_row - 1) / 2.0) * 21, (98 if n <= per else 88) + (k / per) * 21)
			draw_circle(p, 8, Color.WHITE, true, -1, true)

## Once a child has missed, the pieces that work from here glow.
func hint_mask() -> int:
	var left: Array = []
	for i in range(idx, items.size()): left.append(items[i].d)
	return Levels.solve(value, left, lv.target, lv.lo, lv.hi) << idx

func draw_gate(x: float, g: float) -> void:
	if x > size.x + 260 or x < -300: return
	var open := clampf(clock_t * 2, 0, 1) if state == "win" else 0.0
	for i in 5:
		draw_line(Vector2(x - 56 + i * 28, g - 6 - open * 190), Vector2(x - 56 + i * 28, g - 190), Color("fff6df"), 11)
	for s in [-1, 1]:
		var r := Rect2(x + s * 84 - 18, g - 250, 36, 250)
		Art.panel(self, r, Color("ffc21f") if value == lv.target else Color("b05cff"), 10, 6)
	Art.panel(self, Rect2(x - 118, g - 330, 236, 128), Color("fff6df"), 30, 7)
	Art.text(self, Levels.show(mode, lv.target), Vector2(x, g - 266), 92 if mode == "num" else 80, Art.INK)

func draw_chips() -> void:
	var n := items.size()
	var w := 112.0
	for i in n:
		var it: Dictionary = items[i]
		var r := Rect2(size.x / 2 - n * w / 2 + i * w + 5, size.y - 76, w - 10, 56)
		var c := Color("2e86ff") if it.d > 0 else Color("ff5c5c")
		if it.state >= 2: c = Color("8a8799")
		Art.panel(self, r, c, 18, 8 if i == idx else 4)
		var s := ("+" if it.d > 0 else MINUS) + ("1h" if absi(it.d) == 60 else str(absi(it.d)))
		Art.text(self, s, r.get_center(), 32, Color(1, 1, 1, 0.5 if it.state >= 2 else 1.0), 8)

func draw_hud() -> void:
	# Goal, top right
	var gr := Rect2(size.x - 48 - 210, 24, 210, 150)
	Art.panel(self, gr, Color("fff6df"), 30, 7)
	Art.text(self, "Get to", gr.position + Vector2(105, 34), 32, Art.INK)
	Art.text(self, Levels.show(mode, lv.target), gr.position + Vector2(105, 95), 84 if mode == "num" else 72, Color("b05cff"), 12)
	var mid := size.x / 2 - 30
	var eq_y := 216.0
	var eq_x := mid
	if mode == "num":
		var frames := 1 if lv.hi <= 10 else 2
		var cell := 44.0
		var fw := cell * 5 + 16
		var x0 := mid - (fw * frames + 20 * (frames - 1)) / 2
		for f in frames:
			var o := Vector2(x0 + f * (fw + 20), 28)
			Art.panel(self, Rect2(o, Vector2(fw, cell * 2 + 16)), Color("fff6df"), 18, 6)
			for k in 10:
				var id := f * 10 + k
				var p := o + Vector2(8 + cell * (k % 5) + cell / 2, 8 + cell * (k / 5) + cell / 2)
				draw_circle(p, 18, Color(0, 0, 0, 0.09), true, -1, true)
				if id < value: draw_circle(p, 17, Color("ff5c5c") if f == 0 else Color("2e86ff"), true, -1, true)
				if id == lv.target - 1: draw_arc(p, 18, 0, TAU, 28, Color("b05cff"), 6, true)
		eq_y = 184
	else:
		Art.clock(self, Vector2(mid - 235, 138), 96, shown, true)
		Art.panel(self, Rect2(mid - 70, 40, 190, 96), Color("fff6df"), 26, 7)
		Art.text(self, Levels.show(mode, value), Vector2(mid + 25, 88), 66, Art.INK)
		eq_y = 190
		eq_x = mid + 120
	var s := ""
	if state == "run" and jump < 0 and ahead() < NEAR and sum_t < 0.6:
		var d: int = items[idx].d
		s = "%s %s %s = ?" % [Levels.show(mode, value), "+" if d > 0 else MINUS, piece(d)]
	elif sum_t > 0: s = sum
	if state == "miss": s = "%s is not %s" % [Levels.show(mode, value), Levels.show(mode, lv.target)]
	if s != "": Art.text(self, s, Vector2(eq_x, eq_y), 60 if mode == "num" else 50, Color.WHITE, 20)
	if level == 1 and state == "run" and laps == 0 and ahead() < NEAR and jump < 0:
		var p := Vector2(size.x * 0.24, size.y - 400)
		Art.panel(self, Rect2(p - Vector2(140, 34), Vector2(280, 68)), Color("ffe14d"), 28, 6)
		Art.text(self, "Tap to jump!", p, 38, Art.INK)
