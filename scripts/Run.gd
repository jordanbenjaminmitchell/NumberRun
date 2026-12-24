extends Control
## One level. Grab a piece or jump over it, and land on the target at the gate.
## States: run, stop (waiting for a choice), guess (three answers), ten (showing the split), miss, win.
const FAST := 340.0
const NEAR := 390.0      # the runner slows down this far before a piece
const HIT := 112.0       # and grabs it at this distance
const STOP := 235.0      # in Wait for me mode it stops here until a button is picked
const GAP := 760.0
const MINUS := "\u2212"
var main
var mode := "num"
var level := 1
var salt := 0
var read := ""
var committed := false
var asked := -1
var choice_box: Control
var answers: Array = []
var pending := {}
var dots := 1.0
var dot_path: Array = []
var dot_wait := 0.0
var bonus_t := 0.0
var split: Array = []
var goal_rect := Rect2()
var now_rect := Rect2()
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
	lv = Levels.make(mode, level, salt, Save.shaky())
	read = lv.read
	value = lv.start
	shown = value
	dots = value
	lay(lv.items, 500)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("18b8c4"), func(): main.open("map")))
	resized.connect(func(): if choice_box: rebuild())
	var lines: Array = [goal_line()]
	if Levels.boss(level): lines.push_front("boss")
	if level <= 2 and salt == 0 and not waits(): lines.append("how")
	Sound.say(lines)

func waits() -> bool:
	return Save.pace() == "wait"

func goal_line() -> String:
	if read != "": return "gate"
	return "get_%d" % lv.target if mode == "num" else "tget_%d" % (int(lv.target) % 720)

func now_line() -> String:
	return "have_%d" % value if mode == "num" else "tis_%d" % (value % 720)

func lay(list: Array, from: float) -> void:
	items.clear()
	idx = 0
	asked = -1
	var x := from
	for d in list:
		x += GAP
		items.append({x = x, d = d, state = 0})
	gate = x + GAP
	if laps == 0: gate_drawn = gate

func think_speed() -> float:
	return 135.0 if Save.pace() == "fast" else 62.0

func ahead() -> float:
	return items[idx].x - px if idx < items.size() else INF

func fits(d: int) -> bool:
	return value + d >= lv.lo and value + d <= lv.hi

func step_line(d: int) -> String:
	return "%s%d" % ["p" if d > 0 else "m", absi(d)]

func tap() -> void:
	if state == "stop":
		close_box()
		state = "run"
	if state != "run" or jump >= 0 or committed: return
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

## The Grab button in Wait for me mode.
func take() -> void:
	if state != "stop": return
	close_box()
	committed = true
	state = "run"

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if goal_rect.has_point(e.position): Sound.say([goal_line()])
		elif now_rect.has_point(e.position) and read == "": Sound.say([now_line()])
		elif not waits(): tap()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	match e.keycode:
		KEY_SPACE, KEY_UP: tap()
		KEY_ENTER, KEY_RIGHT: take()
		KEY_1, KEY_2, KEY_3:
			if state == "guess" and e.keycode - KEY_1 < answers.size(): answer(answers[e.keycode - KEY_1])

func close_box() -> void:
	if choice_box:
		choice_box.queue_free()
		choice_box = null

func rebuild() -> void:
	close_box()
	if state == "stop": show_choice()
	elif state == "guess": show_answers()

func new_box() -> void:
	close_box()
	choice_box = Control.new()
	choice_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(choice_box)

func show_choice() -> void:
	new_box()
	var x := size.x - 48 - 2 * 270
	var y := size.y - 430
	var g := Btn.make(Rect2(x, y, 250, 140), "grab", "Grab", Color("1f9e55"), take)
	var j := Btn.make(Rect2(x + 270, y, 250, 140), "jump", "Jump", Color("8a45d6"), tap)
	for b in [g, j]:
		b.size_px = 48
		choice_box.add_child(b)

func show_answers() -> void:
	new_box()
	var w := 172.0
	var x := size.x - 48 - answers.size() * (w + 14)
	var y := size.y - 430
	for i in answers.size():
		var n: int = answers[i]
		var b := Btn.make(Rect2(x + i * (w + 14), y, w, 160), "", "", Color("1f6fe5"), answer.bind(n))
		if read == "face":
			b.draw_more = func(q: Btn, c: Vector2): Art.clock(q, c, 66, n, true, false)
		else:
			b.label = Levels.show(mode, n)
			b.size_px = 76 if mode == "num" else 58
		choice_box.add_child(b)

func _process(d: float) -> void:
	clock_t += d
	sum_t = maxf(0, sum_t - d)
	bonus_t = maxf(0, bonus_t - d)
	pop = maxf(0, pop - d * 3)
	shown = lerpf(shown, value, minf(1, d * 7))
	move_dots(d)
	if state == "run": step(d)
	elif state == "ten":
		if clock_t > (5.6 if Save.on("voice") else 3.4): state = "run"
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

## The dots fill one at a time, and rest for a moment when a ten is made.
func move_dots(d: float) -> void:
	if dot_wait > 0:
		dot_wait -= d
		return
	if dot_path.is_empty(): return
	dots = move_toward(dots, dot_path[0], d * 9)
	if dots == dot_path[0]:
		dot_path.pop_front()
		if not dot_path.is_empty(): dot_wait = 2.0 if state == "ten" else 0.45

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
	var speed := FAST
	if a < NEAR:
		if asked != idx:
			asked = idx
			Sound.add(["ask_%d_%s" % [value, step_line(items[idx].d)] if mode == "num" and fits(items[idx].d) else ("choose" if mode == "num" else "t_" + step_line(items[idx].d))])
		if waits():
			if not committed and a <= STOP:
				state = "stop"
				show_choice()
				return
		else: speed = think_speed()
	px += speed * d
	phase += d * (4.5 + speed / 50)
	if ahead() <= HIT: grab()
	elif idx >= items.size() and px + 120 >= gate: arrive()

func grab() -> void:
	committed = false
	pending = items[idx]
	idx += 1
	if not fits(pending.d):
		pending.state = 3
		Sound.play("bump")
		sum = ""
		Sound.say(["tfar" if mode == "clock" else ("toobig" if pending.d > 0 else "toosmall")])
		return
	if Save.on("guess"):
		state = "guess"
		answers = Levels.choices(mode, value, pending.d, rng)
		show_answers()
		if mode == "clock": Sound.add(["asktime"])
	else: apply([])

func answer(n: int) -> void:
	if state != "guess": return
	close_box()
	state = "run"
	var right: bool = n == value + pending.d
	Save.note(Levels.fact(mode, value, pending.d), right)
	if right:
		Save.earn(1)
		bonus_t = 1.6
	apply(["yes%d" % (rng.randi() % 3)] if right else ["almost"], right)

func apply(first: Array, right := false) -> void:
	var d: int = pending.d
	var to := value + d
	pending.state = 1
	sum = "%s %s %s = %s" % [Levels.show(mode, value), "+" if d > 0 else MINUS, piece(d), Levels.show(mode, to)]
	if read != "": sum = ""
	sum_t = 2.4
	pop = 1
	Sound.play("plus" if d > 0 else "minus")
	var lines := first.duplicate()
	var crosses: bool = mode == "num" and (value - 10) * (to - 10) < 0
	dot_path = [10.0, float(to)] if crosses else [float(to)]
	if mode == "num":
		if crosses and level > 18:
			state = "ten"
			clock_t = 0
			split = [value, 10 - value, to - 10]
			lines = ["eq_%d_%s" % [value, step_line(10 - value)], "eq_10_%s" % step_line(to - 10), "eq_%d_%s" % [value, step_line(d)]]
		else: lines.append("eq_%d_%s" % [value, step_line(d)])
	elif read == "" or not right: lines.append("tis_%d" % (to % 720))
	Sound.say(lines)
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
		if not Sound.play_cheer():
			var lines: Array = ["bosswin" if Levels.boss(level) else "win%d" % (rng.randi() % 4)]
			if read != "": lines.push_front(now_line())
			Sound.say(lines)
		if not Art.calm():
			for i in 90:
				bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color.from_hsv(rng.randf(), 0.7, 1), r = rng.randf_range(6, 13)})
		get_tree().create_timer(3.0 if Levels.boss(level) else 1.7).timeout.connect(finish.bind(stars))
	else:
		state = "miss"
		laps += 1
		Sound.play("bump")
		Sound.say([goal_line(), "again"] if read != "" else [now_line(), goal_line(), "again"])
		lay(Levels.fix(mode, level, value, lv.target, lv.lo, lv.hi, rng), gate - 100)

func finish(stars: int) -> void:
	var c := size / 2
	var box := Control.new()
	box.size = Vector2(700, 380)
	box.position = Vector2(maxf(c.x - 350, size.x * 0.24 + 130), c.y - 180)
	box.draw.connect(func():
		Art.panel(box, Rect2(Vector2.ZERO, box.size), Color("fff6df"), 44, 8)
		for i in 3:
			var p := Btn.star(Vector2(350 + (i - 1) * 150, 134 - (12 if i == 1 else 0)), 72 if i == 1 else 62)
			box.draw_colored_polygon(p, Color("ffc21f") if i < stars else Color("d9d2bd"))
			p.append(p[0])
			box.draw_polyline(p, Art.INK, 6, true)
		box.draw_colored_polygon(Btn.star(Vector2(590, 36), 17), Color("ffc21f"))
		Art.text(box, str(Save.wallet()), Vector2(640, 36), 32, Art.INK))
	add_child(box)
	box.add_child(Btn.make(Rect2(50, 234, 130, 116), "grid", "", Color("18b8c4"), func(): main.open("map")))
	box.add_child(Btn.make(Rect2(206, 234, 130, 116), "again", "", Color("ff9f1c"), func(): main.open("run", {mode = mode, level = level, salt = salt + 1})))
	box.add_child(Btn.make(Rect2(362, 234, 288, 116), "next", "", Color("2ec46d"), func():
		if level < Levels.COUNT: main.open("run", {mode = mode, level = level + 1})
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
	if jump >= 0: y = sin(PI * minf(jump, 1)) * (245 if jump_over else 85)
	if state == "win" and not Art.calm(): y = absf(sin(clock_t * 6)) * 60
	var h := 160 * (1 + sin(pop * PI) * (0.0 if Art.calm() else 0.18))
	var foot := Vector2(home, g - y)
	Art.trail(self, foot, h, phase)
	var look := "digital" if read == "face" else mode
	Art.runner(self, look, shown if mode == "clock" else float(roundi(dots)), foot, h, phase, y > 6, state == "win")
	if bonus_t > 0:
		var p := Vector2(home + 20, g - 250 - (1.6 - bonus_t) * 50)
		draw_colored_polygon(Btn.star(p, 34), Art.INK)
		draw_colored_polygon(Btn.star(p, 26), Color("ffe14d"))
		Art.text(self, "+1", p + Vector2(60, 0), 44, Color("ffe14d"), 16)
	draw_chips()
	draw_hud()
	for b in bits: draw_rect(Rect2(b.p, Vector2(b.r, b.r * 1.5)), b.c)

func draw_piece(i: int, cam: float, g: float) -> void:
	var it: Dictionary = items[i]
	var x: float = it.x - cam
	if x < -150 or x > size.x + 150 or it.state == 1: return
	var k := minf(Art.big(), 1.2)
	var r := Rect2(x - 65 * k, g - 6 - 130 * k, 130 * k, 130 * k)
	if laps > 0 and it.state == 0 and hint_mask() & (1 << i):
		var beat := 0.0 if Art.calm() else sin(Time.get_ticks_msec() * 0.006) * 8
		draw_circle(r.get_center(), 100 * k + beat, Color(1, 0.88, 0.25, 0.75), true, -1, true)
		draw_arc(r.get_center(), 100 * k + beat, 0, TAU, 48, Art.INK, 5, true)
	Art.piece(self, r, it.d > 0, it.state >= 2)
	var n := absi(it.d)
	var c := r.get_center()
	Art.text(self, ("+" if it.d > 0 else MINUS) + str(1 if n == 60 else n), c + Vector2(0, -18) * k, int(62 * k), Color.WHITE, 14)
	if mode == "clock":
		Art.text(self, "hour" if n == 60 else "min", c + Vector2(0, 33) * k, int(33 * k), Color.WHITE, 10)
	else:
		for q in n:
			var in_row := mini(5, n - (q / 5) * 5)
			var p := c + Vector2((q % 5 - (in_row - 1) / 2.0) * 18, (30 if n <= 5 else 25) + (q / 5) * 19) * k
			draw_circle(p, 7 * k, Color.WHITE, true, -1, true)

## Once a child has missed, the pieces that work from here glow.
func hint_mask() -> int:
	var left_over: Array = []
	for i in range(idx, items.size()): left_over.append(items[i].d)
	return Levels.solve(value, left_over, lv.target, lv.lo, lv.hi) << idx

func draw_gate(x: float, g: float) -> void:
	if x > size.x + 260 or x < -300: return
	var open := clampf(clock_t * 2, 0, 1) if state == "win" else 0.0
	for i in 5:
		draw_line(Vector2(x - 56 + i * 28, g - 6 - open * 190), Vector2(x - 56 + i * 28, g - 190), Color("fff6df"), 11)
	for s in [-1, 1]:
		var r := Rect2(x + s * 84 - 18, g - 250, 36, 250)
		Art.panel(self, r, Color("ffc21f") if value == lv.target and read == "" or state == "win" else Color("b05cff"), 10, 6)
	if read == "face": Art.clock(self, Vector2(x, g - 262), 74, lv.target, true, false)
	else:
		Art.panel(self, Rect2(x - 118, g - 330, 236, 128), Color("fff6df"), 30, 7)
		Art.text(self, Levels.show(mode, lv.target), Vector2(x, g - 266), 92 if mode == "num" else 80, Art.INK)
	if Levels.boss(level):
		Art.monster(self, Vector2(x + 70 + open * 120, g), level, (clock_t * (0.4 if Art.calm() else 1.0)) if state == "win" else 0.0)

func draw_chips() -> void:
	var n := items.size()
	var k := Art.big()
	var w := minf(112.0 * k, (size.x - 60) / n)
	for i in n:
		var it: Dictionary = items[i]
		var hh := 56 * k
		var r := Rect2(size.x / 2 - n * w / 2 + i * w + 5, size.y - 48 - hh / 2, w - 10, hh)
		var faded: bool = it.state >= 2
		if i == (idx - 1 if state == "guess" else idx) and state != "win": Art.panel(self, r.grow(6), Color("ffe14d"), 30, 0)
		Art.piece(self, r, it.d > 0, faded, 4)
		var s: String = ("+" if it.d > 0 else MINUS) + ("1h" if absi(it.d) == 60 else str(absi(it.d)))
		Art.text(self, s, r.get_center(), int(32 * k), Color(1, 1, 1, 0.6 if faded else 1.0), 8)

func draw_hud() -> void:
	var tall := 196.0 if read == "face" else 150.0
	goal_rect = Rect2(size.x - 48 - 210, 24, 210, tall)
	Art.panel(self, goal_rect, Color("fff6df"), 30, 7)
	Art.text(self, "Get to", goal_rect.position + Vector2(105, 34), 32, Art.INK)
	if read == "face": Art.clock(self, goal_rect.position + Vector2(105, 120), 66, lv.target, true, false)
	else: Art.text(self, Levels.show(mode, lv.target), goal_rect.position + Vector2(105, 95), 84 if mode == "num" else 72, Color("8a45d6"), 12, Color.WHITE)
	var mid := size.x / 2 - 30
	var eq := Vector2(mid, 190)
	if mode == "num":
		var frames := 1 if lv.hi <= 10 else 2
		var cell := 44.0
		var fw := cell * 5 + 16
		var x0 := mid - (fw * frames + 20 * (frames - 1)) / 2
		now_rect = Rect2(x0, 28, fw * frames + 20 * (frames - 1), cell * 2 + 16)
		for f in frames:
			var o := Vector2(x0 + f * (fw + 20), 28)
			var full := dots >= f * 10 + 10
			Art.panel(self, Rect2(o, Vector2(fw, cell * 2 + 16)), Color("ffe14d") if full else Color("fff6df"), 18, 6)
			for k in 10:
				var id := f * 10 + k
				var p := o + Vector2(8 + cell * (k % 5) + cell / 2, 8 + cell * (k / 5) + cell / 2)
				draw_circle(p, 18, Color(0, 0, 0, 0.09), true, -1, true)
				if id < roundi(dots): draw_circle(p, 17, Color("e8590c") if f == 0 else Color("1f6fe5"), true, -1, true)
				if id == lv.target - 1:
					draw_arc(p, 18, 0, TAU, 28, Art.INK, 9, true)
					draw_arc(p, 18, 0, TAU, 28, Color("c58bff"), 4, true)
	elif read == "face":
		now_rect = Rect2(mid - 130, 40, 260, 120)
		Art.panel(self, now_rect, Color("fff6df"), 30, 7)
		Art.text(self, Levels.show(mode, value), Vector2(mid, 100), 92, Art.INK)
		eq.y = 205
	elif read == "digits":
		now_rect = Rect2(mid - 230, 24, 220, 220)
		Art.clock(self, Vector2(mid - 120, 138), 96, shown, true)
		eq = Vector2(mid + 130, 138)
	else:
		now_rect = Rect2(mid - 350, 20, 480, 230)
		Art.clock(self, Vector2(mid - 235, 138), 96, shown, true)
		Art.panel(self, Rect2(mid - 70, 40, 190, 96), Color("fff6df"), 26, 7)
		Art.text(self, Levels.show(mode, value), Vector2(mid + 25, 88), 66, Art.INK)
		eq = Vector2(mid + 120, 190)
	var s := ""
	var thinking: bool = state == "stop" or state == "run" and jump < 0 and ahead() < NEAR and sum_t < 0.6
	if thinking or state == "guess":
		var d: int = pending.d if state == "guess" else items[idx].d
		s = "%s %s %s = ?" % [Levels.show(mode, value), "+" if d > 0 else MINUS, piece(d)]
		if read != "": s = "%s %s" % ["+" if d > 0 else MINUS, piece(d)]
	elif state == "ten":
		var up: bool = split[1] > 0
		s = "%d %s %d = 10" % [split[0], "+" if up else MINUS, absi(split[1])]
		if clock_t > (2.0 if Save.on("voice") else 1.7): s = "10 %s %d = %d" % ["+" if up else MINUS, absi(split[2]), 10 + split[2]]
	elif sum_t > 0: s = sum
	if state == "miss": s = "Not yet!" if read != "" else "%s is not %s" % [Levels.show(mode, value), Levels.show(mode, lv.target)]
	if s != "": Art.text(self, s, eq, int((60 if mode == "num" else 50) * (Art.big() if mode == "num" else minf(Art.big(), 1.1))), Color.WHITE, 20)
	if not waits() and level == 1 and state == "run" and laps == 0 and ahead() < NEAR and jump < 0:
		var p := Vector2(size.x * 0.24, size.y - 400)
		Art.panel(self, Rect2(p - Vector2(140, 34), Vector2(280, 68)), Color("ffe14d"), 28, 6)
		Art.text(self, "Tap to jump!", p, 38, Art.INK)
