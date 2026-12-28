extends Control
## One level. Grab a piece or jump over it, and land on the target at the gate.
## States: run, stop (waiting for a choice), guess (three answers), ten (showing the split), miss, win.
const FAST := 340.0
const NEAR := 390.0      # the runner slows down this far before a piece
const STOP := 120.0      # in Wait for me mode it stops this far from touching
const BODY := 160.0      # runner height
const GAP := 760.0
const MINUS := "\u2212"
const Fam := preload("res://scripts/Fam.gd")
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
var toys := Toys.new()
var place := ""
var custom := {}        # a level from Build your own
var custom_i := -1
var boss := false
var beast: Beast
var kb := 0.0            # knockback speed
var sq := 0.0            # squash (minus) and stretch (plus), a little spring
var sqv := 0.0
var lap_ids := 0
# Two-player games
var duel := 0
var team := false
var team_goal := 0
var frozen := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	boss = Levels.boss(level)
	if custom.is_empty(): lv = Levels.make(mode, level, salt, Save.shaky())
	else:
		mode = "num"
		level = 17
		boss = custom.boss
		place = custom.world
		lv = {start = custom.start, items = custom.pieces.duplicate(), target = custom.target, lo = 0, hi = 20, read = "", coin = false}
	if place == "": place = Levels.world(mode, level)
	if boss and not duel: beast = Beast.make(place)
	add_child(toys)
	toys.setup(place, duel)
	read = lv.read
	value = lv.start
	shown = value
	dots = value
	lay(lv.items, 500)
	if duel:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	Sound.tune(place)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), to_map))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), hear_again))
	resized.connect(func(): if choice_box: rebuild())
	var lines: Array = [goal_line()]
	if boss: lines.push_front("boss")
	if level <= 2 and salt == 0 and not waits(): lines.append("how")
	talk(lines)

func to_map() -> void:
	if main.tour: main.tour_home()
	elif not custom.is_empty(): main.open("make", {edit = custom_i})
	else: main.open("map", {mode = mode, page = (level - 1) / 6})

## Says the goal once more.
func hear_again() -> void: talk([goal_line()])

## In two-player games the host does the talking.
func talk(lines: Array, after := false) -> void:
	if duel: return
	if after: Sound.add(lines)
	else: Sound.say(lines)

func amount(v: int) -> String:
	return Levels.show(mode, v) + ("\u00a2" if lv.coin else "")

## Half the runner's real width, so wide numbers touch things sooner.
func half() -> float:
	return BODY * 0.48 if mode == "clock" else Art.number_width(value, BODY) / 2

func piece_size() -> float:
	return 130 * minf(Art.big(), 1.2)

## Distance between centers when the runner and a piece touch.
func hit() -> float:
	return half() + piece_size() / 2

func waits() -> bool:
	return Save.pace() == "wait"

func goal_line() -> String:
	if read != "": return "gate"
	if mode == "clock": return "tget_%d" % (int(lv.target) % 720)
	return ("cget_%d" if lv.coin else "get_%d") % lv.target

func now_line() -> String:
	if mode == "clock": return "tis_%d" % (value % 720)
	return ("cnow_%d" if lv.coin else "have_%d") % value

func lay(list: Array, from: float) -> void:
	items.clear()
	idx = 0
	asked = -1
	toys.clear_blocks()
	var x := from
	for d in list:
		x += GAP
		items.append({x = x, d = d, state = 0})
		toys.add_block(items.size() - 1, x, piece_size())
		if not Art.calm(): toys.toys_at(x - GAP * 0.42, rng)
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
	sqv = 5
	toys.puff(Vector2(px, 0), 5, 0.8)
	jump_over = ahead() < NEAR + 60
	if jump_over:
		jump_b = items[idx].x + hit() + 105
		jump_len = 1.0 if place in ["space", "ocean"] else 0.85
	else:
		jump_b = px + 170
		jump_len = 0.5

## The Grab button in Wait for me mode.
func take() -> void:
	if state != "stop": return
	close_box()
	committed = true
	state = "run"

## A real arc: up fast, slower at the top, down fast.
func lift() -> float:
	if jump < 0: return 0
	var j := minf(jump, 1)
	return 4 * j * (1 - j) * (piece_size() + 130 if jump_over else 85.0)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if goal_rect.has_point(e.position): talk([goal_line()])
		elif now_rect.has_point(e.position) and read == "": talk([now_line()])
		elif not waits(): tap()

func _unhandled_key_input(e: InputEvent) -> void:
	if duel or not e.pressed or e.is_echo(): return
	match e.keycode:
		KEY_SPACE, KEY_UP: tap()
		KEY_ENTER, KEY_RIGHT: take()
		KEY_1, KEY_2, KEY_3:
			pick(e.keycode - KEY_1)

func pick(i: int) -> void:
	if state == "guess" and i < answers.size(): answer(answers[i])

## One finger in a two-player game.
func finger(p: Vector2) -> void:
	if choice_box:
		for b in choice_box.get_children():
			if Rect2(b.position, b.size).grow(8).has_point(p):
				b.pressed.emit()
				return
	if not waits() and state == "run": tap()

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
	var y := size.y - 430 if not duel else maxf(232, size.y - 545)
	var g := Btn.make(Rect2(x, y, 250, 140), "grab", "Grab", Color("4e7f4b"), take)
	var j := Btn.make(Rect2(x + 270, y, 250, 140), "jump", "Jump", Color("7a3e5d"), tap)
	for b in [g, j]:
		b.size_px = 48
		if duel: b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choice_box.add_child(b)

func show_answers() -> void:
	new_box()
	var w := 172.0
	var x := size.x - 48 - answers.size() * (w + 14)
	var y := size.y - 430 if not duel else maxf(232, size.y - 545)
	for i in answers.size():
		var n: int = answers[i]
		var b := Btn.make(Rect2(x + i * (w + 14), y, w, 160), "", "", Color("2f5d8a"), answer.bind(n))
		if read == "face":
			b.draw_more = func(q: Btn, c: Vector2): Art.clock(q, c, 66, n, true, false)
		else:
			b.label = amount(n)
			b.size_px = 76 if mode == "num" else 58
		if duel: b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choice_box.add_child(b)

func _process(d: float) -> void:
	clock_t += d
	if beast: beast.tick(d)
	sum_t = maxf(0, sum_t - d)
	bonus_t = maxf(0, bonus_t - d)
	pop = maxf(0, pop - d * 3)
	shown = lerpf(shown, value, minf(1, d * 7))
	move_dots(d)
	sqv += (-sq * 320 - sqv * 13) * d
	sq = clampf(sq + sqv * d, -0.3, 0.3)
	px += kb * d
	kb = move_toward(kb, 0, 800 * d)
	if frozen: pass
	elif state == "run": step(d)
	elif state == "ten":
		if clock_t > (5.6 if Save.on("voice") else 3.4): state = "run"
	elif state == "miss":
		if clock_t > 1.6: gate_drawn = lerpf(gate_drawn, gate, minf(1, d * 5))
		if clock_t > 3.0:
			gate_drawn = gate
			state = "run"
	elif state == "win":
		phase += d * 9
	toys.tick(d, Vector2(px, -lift()), half() * 2, BODY)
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
	dots = move_toward(dots, dot_path[0], d * maxf(9, absf(dot_path[0] - value) * 3))
	if dots == dot_path[0]:
		dot_path.pop_front()
		if not dot_path.is_empty(): dot_wait = 2.0 if state == "ten" else 0.45

func step(d: float) -> void:
	if jump >= 0:
		jump += d / jump_len
		var to := lerpf(jump_a, jump_b, minf(jump, 1))
		if jump_over:
			# Solid block: the feet must be above it before any part of the runner crosses its edge
			var edge: float = items[idx].x
			if lift() < piece_size() + 6 and absf(to - edge) < hit(): to = edge - hit() if jump < 0.5 else edge + hit()
		px = to
		if jump >= 1:
			jump = -1
			sqv = -6
			toys.puff(Vector2(px, 0), 7)
			Sound.play("thud")
			if jump_over:
				items[idx].state = 2
				idx += 1
		return
	var a := ahead()
	var speed := FAST
	if a < NEAR:
		if asked != idx:
			asked = idx
			ask(items[idx].d)
		if waits():
			if not committed and a <= hit() + STOP:
				state = "stop"
				show_choice()
				return
		else: speed = think_speed()
	px += speed * d
	phase += d * (4.5 + speed / 50)
	if ahead() <= hit():
		px = items[idx].x - hit()
		grab()
	elif idx >= items.size() and px + half() + 104 >= gate: arrive()

func ask(d: int) -> void:
	var side := "pl" if d > 0 else "mi"
	if mode == "clock": talk(["t_" + step_line(d)], true)
	elif not fits(d): talk(["choose"], true)
	elif lv.coin: talk(["c%s_%d" % [side, absi(d)]], true)
	elif mode == "big": talk(["wi_%d" % value, "%s_%d" % [side, absi(d)]], true)
	else: talk(["ask_%d_%s" % [value, step_line(d)]], true)

func grab() -> void:
	committed = false
	pending = items[idx]
	idx += 1
	if not fits(pending.d):
		pending.state = 3
		Sound.play("bump")
		toys.drop_block(idx - 1)
		var s := piece_size() / 2
		toys.body(Vector2(pending.x, -s - 6), Vector2(520, -560), s, "piece", Color.WHITE, {plus = pending.d > 0})
		kb = -160
		sqv = -5
		sum = ""
		talk(["tfar" if mode == "clock" else ("toobig" if pending.d > 0 else "toosmall")])
		return
	if Save.on("guess"):
		state = "guess"
		answers = Levels.choices(mode, value, pending.d, rng)
		show_answers()
		if mode == "clock": talk(["asktime"], true)
	else: apply([])

func answer(n: int) -> void:
	if state != "guess": return
	close_box()
	state = "run"
	var right: bool = n == value + pending.d
	if not duel: Save.note(Levels.fact(mode, value, pending.d), right)
	if right:
		if not duel: Save.earn(1)
		bonus_t = 1.6
	var was := value
	apply(["yes%d" % (rng.randi() % 3)] if right else ["almost"], right)
	if right or duel: return
	var id: String = "clock" if mode == "clock" else ("tens" if mode == "big" else ("more" if pending.d > 0 else "less"))
	Tip.after(self, id, 3.2, func(): return state in ["run", "stop"] and jump < 0, Tip.shows_answer(id, {a = was, d = pending.d, v = was}))

func apply(first: Array, right := false) -> void:
	var d: int = pending.d
	var to := value + d
	pending.state = 1
	toys.drop_block(idx - 1)
	burst(d)
	sqv = 4 if d > 0 else -4
	sum = "%s %s %s = %s" % [amount(value), "+" if d > 0 else MINUS, piece(d), amount(to)]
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
	elif mode == "big": lines.append(("cnow_%d" if lv.coin else "now_%d") % to)
	elif read == "" or not right: lines.append("tis_%d" % (to % 720))
	talk(lines)
	value = to

## The piece breaks into what it is worth. Added parts fly up to be counted. Taken parts tumble away.
func burst(d: int) -> void:
	var plus := d > 0
	var at := Vector2(pending.x, -70) if plus else Vector2(px - half() * 0.5, -100)
	var parts: Array = []
	if lv.coin: parts = [["coin", 34.0 if absi(d) == 25 else 27.0, 1.0]]
	elif mode == "clock": for i in mini(12, absi(d) / 5): parts.append(["ball", 13.0, 1.0])
	else:
		for i in absi(d) / 10 if mode == "big" else 0: parts.append(["rod", 9.0, 5.5])
		for i in absi(d) % 10 if mode == "big" else absi(d): parts.append(["ball", 15.0, 1.0])
	for q in parts:
		var v := Vector2(rng.randf_range(-40, 380), rng.randf_range(-620, -260)) if plus else Vector2(rng.randf_range(-520, -120), rng.randf_range(-520, -200))
		var c := Color("4f86b5") if plus else Color("e07a2f")
		if q[0] == "coin": c = Color("b9683a") if absi(d) == 1 else Color("b8b7ac")
		toys.body(at + Vector2(rng.randf_range(-34, 34), rng.randf_range(-30, 30)), v, q[1], q[0], c, {fly = plus, tall = q[2]})
	toys.puff(Vector2(pending.x if plus else px, -50), 6)

func piece(d: int) -> String:
	if lv.coin: return "%d\u00a2" % absi(d)
	if mode != "clock": return str(absi(d))
	return "1 hour" if absi(d) == 60 else "%d min" % absi(d)

func win_now() -> void:
	clock_t = 0
	state = "win"
	gate_drawn = gate
	confetti()

func confetti() -> void:
	if Art.calm(): return
	for i in 90:
		bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})

func retry(goal: int) -> void:
	lv.target = goal
	miss()

func miss() -> void:
	clock_t = 0
	state = "miss"
	laps += 1
	kb = -300
	sqv = -5
	Sound.play("bump")
	toys.puff(Vector2(px + half(), -60), 6)
	lay(Levels.fix(mode, level, value, lv.target, lv.lo, lv.hi, rng), gate - 100)

func arrive() -> void:
	clock_t = 0
	if team:
		state = "hold"
		main.arrived(self)
	elif value == lv.target and duel: main.arrived(self)
	elif value == lv.target:
		state = "win"
		var stars := maxi(1, 3 - laps)
		if custom.is_empty(): Save.add_stars(mode, level, stars)
		else: Save.earn(1)
		Sound.play("win")
		var after := Battle.ending(self)
		if not Sound.play_cheer():
			var lines: Array = ["bosswin" if boss else "win%d" % (rng.randi() % 4)]
			lines.append_array(after)
			if read != "": lines.push_front(now_line())
			talk(lines)
		confetti()
		get_tree().create_timer(3.0 if boss else 1.7).timeout.connect(finish.bind(stars))
	else:
		talk([goal_line(), "again"] if read != "" else [now_line(), goal_line(), "again"])
		miss()

func finish(stars: int) -> void:
	if Battle.follows(self, mode, stars): return
	Result.open(self, Vector2(maxf(size.x / 2 - 350, size.x * 0.24 + 130), size.y / 2 - 190), stars, to_map, func(): main.open("run", {mode = mode, level = level, salt = salt + 1, custom = custom, custom_i = custom_i}), func():
		if level % 6 != 0: main.open("run", {mode = mode, level = level + 1})
		else: to_map())

func _draw() -> void:
	if duel: Art.outfit = {} if duel == 1 else {hat = "crown" if Save.wearing("hat") != "crown" else "cap", shoes = "blue" if Save.wearing("shoes") != "blue" else "gold", trail = "", face = "shades" if Save.wearing("face") != "shades" else "glasses", back = "cape" if Save.wearing("back") != "cape" else "pack"}
	var g := size.y - 150
	var home := size.x * 0.24
	var cam := px - home - kb * 0.05
	home = px - cam
	Art.scenery(self, size, cam, place, g)
	draw_gate(gate_drawn - cam, g)
	for i in items.size():
		if state != "miss" or clock_t > 1.6: draw_piece(i, cam, g)
	var y := lift()
	if state in ["win", "hold"] and not Art.calm(): y = absf(sin(clock_t * 6)) * (60 if state == "win" else 14)
	var pal := Save.buddy()
	if pal != "" and not duel:
		var hop := absf(sin(phase * 0.8)) * 16 + y * 0.8
		var bx := home - half() - 62
		Art.shadow(self, Vector2(bx, g + 5), 84 - hop * 0.1, 0.8)
		Art.buddy(self, Vector2(bx, g - hop), pal, 78, sin(phase * 0.8) * 0.1)
	# A rescue truck drives by to celebrate
	if state == "win" and not duel: Fam.parade(self, clock_t, g + 4, size.x, 104)
	Art.shadow(self, Vector2(home, g + 5), half() * 2 + 60 - y * 0.25, clampf(1 - y / 420, 0.3, 1))
	Art.trail(self, Vector2(home, g - y), BODY, phase)
	var look := "digital" if read == "face" else mode
	var soft := 0.0 if Art.calm() else sq
	var tip := 0.0
	if jump >= 0 and not Art.calm(): tip = (minf(jump, 1) - 0.5) * 0.28
	draw_set_transform(Vector2(home, g - y), tip, Vector2(1 - soft, 1 + soft))
	Art.runner(self, look, shown if mode == "clock" else float(roundi(dots)), Vector2.ZERO, BODY, phase, y > 6, state == "win")
	draw_set_transform(Vector2.ZERO)
	toys.paint(self, cam, g, now_rect.get_center())
	if boss and state == "win" and not duel and clock_t > 0.7 and not Battle.fights(self):
		var bx2 := gate_drawn - cam + 330 + sin(clock_t * 3) * 14
		Art.shadow(self, Vector2(bx2, g + 5), 90)
		Art.buddy(self, Vector2(bx2, g - absf(sin(clock_t * 6)) * 50), place, 100)
	if bonus_t > 0:
		var p := Vector2(home + 20, g - 250 - (1.6 - bonus_t) * 50)
		Art.star(self, p, 30)
		if not duel: Art.text(self, "+1", p + Vector2(60, 0), 44, Color("e9b23b"), 16)
	draw_chips()
	draw_hud()
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)
	Art.outfit = {}

func draw_piece(i: int, cam: float, g: float) -> void:
	var it: Dictionary = items[i]
	var x: float = it.x - cam
	if x < -150 or x > size.x + 150 or it.state == 1 or it.state == 3: return
	var k := minf(Art.big(), 1.2)
	var r := Rect2(x - 65 * k, g - 6 - 130 * k, 130 * k, 130 * k)
	if laps > 0 and it.state == 0 and hint_mask() & (1 << i):
		var beat := 0.0 if Art.calm() else sin(Time.get_ticks_msec() * 0.006) * 8
		Art.halo(self, r.get_center(), 104 * k + beat)
	Art.shadow(self, Vector2(r.get_center().x, g + 4), 190 * k)
	Art.piece(self, r, it.d > 0, it.state >= 2)
	var n := absi(it.d)
	var c := r.get_center()
	if lv.coin:
		var cr := (52.0 if n == 25 else (46.0 if n == 5 else 40.0)) * k
		draw_texture_rect(Art.pic("penny" if n == 1 else "silver"), Rect2(c - Vector2(cr, cr) + Vector2(0, 8 * k), Vector2(cr, cr) * 2), false, Color(1, 1, 1, 0.5 if it.state >= 2 else 1.0))
		Art.text(self, "%d\u00a2" % n, c + Vector2(0, 8 * k), int(34 * k), Art.INK, 6, Color.WHITE)
		Art.text(self, "+" if it.d > 0 else MINUS, r.position + Vector2(24, 20) * k, int(48 * k), Color.WHITE, 12)
		return
	Art.text(self, ("+" if it.d > 0 else MINUS) + str(1 if n == 60 else n), c + Vector2(0, -18) * k, int(62 * k), Color.WHITE, 14)
	if mode == "clock":
		Art.text(self, "hour" if n == 60 else "min", c + Vector2(0, 33) * k, int(33 * k), Color.WHITE, 10)
	elif mode == "big" and n >= 10:
		for q in n / 10:
			var o := c + Vector2((q - (n / 10 - 1) / 2.0) * 15 - 5, 14) * k
			draw_rect(Rect2(o, Vector2(10, 38) * k), Art.CREAM)
			for w in range(1, 5): draw_line(o + Vector2(0, w * 7.6) * k, o + Vector2(10, w * 7.6) * k, Color(Art.INK, 0.6), 1.5)
	else:
		for q in n:
			var in_row := mini(5, n - (q / 5) * 5)
			var p := c + Vector2((q % 5 - (in_row - 1) / 2.0) * 18, (30 if n <= 5 else 25) + (q / 5) * 19) * k
			draw_circle(p, 7 * k, Art.CREAM, true, -1, true)

## Once a child has missed, the pieces that work from here glow.
func hint_mask() -> int:
	var left_over: Array = []
	for i in range(idx, items.size()): left_over.append(items[i].d)
	return Levels.solve(value, left_over, lv.target, lv.lo, lv.hi) << idx

func draw_gate(x: float, g: float) -> void:
	if x > size.x + 260 or x < -300: return
	var open := clampf(clock_t * 2, 0, 1) if state == "win" else 0.0
	for i in 5:
		draw_line(Vector2(x - 56 + i * 28, g - 6 - open * 190), Vector2(x - 56 + i * 28, g - 190), Color("6f4526"), 8)
	Art.shadow(self, Vector2(x, g + 4), 300)
	var ready: bool = state == "win" or value == lv.target and read == "" and not team
	draw_texture_rect(Art.pic("gate_open" if ready else "gate"), Rect2(x - 118, g - 334, 236, 337), false)
	if read == "face": Art.clock(self, Vector2(x, g - 262), 74, lv.target, true, false)
	else:
		Art.panel(self, Rect2(x - 118, g - 340, 236, 128), Color("fbf3e0"), 30, 7)
		Art.text(self, str(team_goal) if team else amount(lv.target), Vector2(x, g - 276), 92 if mode == "num" else 78, Art.INK)
	if beast:
		# The gate swings open and bonks whoever was leaning on it
		if state == "win" and clock_t > 0.16 and beast.hits == 0: beast.bonk(1.25, -1, false)
		beast.paint(self, Vector2(x + 76 + open * 130, g + 4), maxf(0, clock_t - 1.3) * (0.4 if Art.calm() else 1.0) if state == "win" else 0.0)

func draw_chips() -> void:
	var n := items.size()
	var k := Art.big()
	var w := minf(112.0 * k, (size.x - 60) / n)
	for i in n:
		var it: Dictionary = items[i]
		var hh := 56 * k
		var r := Rect2(size.x / 2 - n * w / 2 + i * w + 5, size.y - 52 - hh / 2, w - 10, hh)
		var faded: bool = it.state >= 2
		if i == (idx - 1 if state == "guess" else idx) and state != "win": Art.panel(self, r.grow(8), Color("e9b23b"))
		Art.piece(self, r, it.d > 0, faded, 4)
		var s: String = ("+" if it.d > 0 else MINUS) + ("1h" if absi(it.d) == 60 else str(absi(it.d)))
		Art.text(self, s, r.get_center(), int(32 * k), Color(1, 1, 1, 0.6 if faded else 1.0), 8)

func draw_hud() -> void:
	var tall := 196.0 if read == "face" else 150.0
	goal_rect = Rect2(size.x - 48 - 210, 24, 210, tall)
	Art.panel(self, goal_rect, Color("fbf3e0"), 30, 7)
	Art.text(self, "Team" if team else "Get to", goal_rect.position + Vector2(105, 34), 32, Art.INK)
	if read == "face": Art.clock(self, goal_rect.position + Vector2(105, 120), 66, lv.target, true, false)
	else: Art.text(self, str(team_goal) if team else amount(lv.target), goal_rect.position + Vector2(105, 95), 84 if mode == "num" else 70, Color("7a3e5d"), 12, Color.WHITE)
	if duel:
		var tag := Rect2(24, 24, 74, 74)
		Art.panel(self, tag, Color("2f5d8a") if duel == 1 else Color("d9692a"), 24, 6)
		Art.text(self, str(duel), tag.get_center(), 50, Color.WHITE, 12)
	var mid := size.x / 2 - 30 if not duel else (110 + goal_rect.position.x) / 2
	var eq := Vector2(mid, 190)
	if mode == "num":
		var frames := 1 if lv.hi <= 10 else 2
		var cell := 44.0 if not duel else 38.0
		var fw := cell * 5 + 16
		var x0 := mid - (fw * frames + 20 * (frames - 1)) / 2
		now_rect = Rect2(x0, 28, fw * frames + 20 * (frames - 1), cell * 2 + 16)
		for f in frames:
			var o := Vector2(x0 + f * (fw + 20), 28)
			var full := dots >= f * 10 + 10
			Art.panel(self, Rect2(o, Vector2(fw, cell * 2 + 16)), Color("e9b23b") if full else Color("fbf3e0"), 18, 6)
			for k in 10:
				var id := f * 10 + k
				var p := o + Vector2(8 + cell * (k % 5) + cell / 2, 8 + cell * (k / 5) + cell / 2)
				draw_circle(p, cell * 0.4, Color(0, 0, 0, 0.09), true, -1, true)
				if id < roundi(dots): Art.ball(self, p, cell * 0.38, Color("e07a2f") if f == 0 else Color("3f74a3"))
				if id == lv.target - 1 and not team:
					draw_arc(p, cell * 0.44, 0, TAU, 28, Color("c4472d"), 5, true)
	elif mode == "big":
		var wide := 440.0 if not duel else 400.0
		now_rect = Rect2(mid - wide / 2, 24, wide, 116)
		Art.panel(self, now_rect, Color("fbf3e0"), 24, 6)
		var v := roundi(dots)
		var o := now_rect.position + Vector2(18, 14)
		if lv.coin:
			Art.text(self, amount(v), o + Vector2(70, 44), 64, Art.INK)
			var left_c := v
			var cx := o.x + 172
			for coin in [25, 10, 5, 1]:
				while left_c >= coin and cx < now_rect.end.x - 22:
					left_c -= coin
					var cr := 26.0 if coin == 25 else (22.0 if coin == 5 else 18.0)
					draw_texture_rect(Art.pic("penny" if coin == 1 else "silver"), Rect2(cx - cr, o.y + 44 - cr, cr * 2, cr * 2), false)
					Art.text(self, str(coin), Vector2(cx, o.y + 44), 17, Art.INK, 4, Color.WHITE)
					cx += 27
		else:
			for q in 10:
				var bar := Rect2(o + Vector2(q * 25, 0), Vector2(19, 88))
				draw_rect(bar, Color(0, 0, 0, 0.08))
				if q < v / 10:
					draw_rect(bar, Color("e07a2f"))
					for w in range(1, 10): draw_line(bar.position + Vector2(0, w * 8.8), bar.position + Vector2(19, w * 8.8), Color(Art.INK, 0.45), 1.5)
			for q in 9:
				var c := o + Vector2(278 + (q % 3) * 32, 14 + (q / 3) * 30)
				draw_circle(c, 13, Color(0, 0, 0, 0.08), true, -1, true)
				if q < v % 10: Art.ball(self, c, 13, Color("3f74a3"))
	elif read == "face":
		now_rect = Rect2(mid - 130, 40, 260, 120)
		Art.panel(self, now_rect, Color("fbf3e0"), 30, 7)
		Art.text(self, Levels.show(mode, value), Vector2(mid, 100), 92, Art.INK)
		eq.y = 205
	elif read == "digits":
		now_rect = Rect2(mid - 230, 24, 220, 220)
		Art.clock(self, Vector2(mid - 120, 138), 96, shown, true)
		eq = Vector2(mid + 130, 138)
	else:
		now_rect = Rect2(mid - 350, 20, 480, 230)
		Art.clock(self, Vector2(mid - 235, 138), 96, shown, true)
		Art.panel(self, Rect2(mid - 70, 40, 190, 96), Color("fbf3e0"), 26, 7)
		Art.text(self, Levels.show(mode, value), Vector2(mid + 25, 88), 66, Art.INK)
		eq = Vector2(mid + 120, 190)
	var s := ""
	var thinking: bool = state == "stop" or state == "run" and jump < 0 and ahead() < NEAR and sum_t < 0.6
	if thinking or state == "guess":
		var d: int = pending.d if state == "guess" else items[idx].d
		s = "%s %s %s = ?" % [amount(value), "+" if d > 0 else MINUS, piece(d)]
		if read != "": s = "%s %s" % ["+" if d > 0 else MINUS, piece(d)]
	elif state == "ten":
		var up: bool = split[1] > 0
		s = "%d %s %d = 10" % [split[0], "+" if up else MINUS, absi(split[1])]
		if clock_t > (2.0 if Save.on("voice") else 1.7): s = "10 %s %d = %d" % ["+" if up else MINUS, absi(split[2]), 10 + split[2]]
	elif sum_t > 0: s = sum
	if state == "miss": s = "Not yet!" if read != "" else ("Keep going!" if team else "%s is not %s" % [amount(value), amount(lv.target)])
	if state == "hold": s = "Waiting..."
	if s != "": Art.text(self, s, eq, int((60 if mode != "clock" else 50) * (Art.big() if mode != "clock" else minf(Art.big(), 1.1))), Color.WHITE, 20)
	if not waits() and not duel and level == 1 and state == "run" and laps == 0 and ahead() < NEAR and jump < 0:
		var p := Vector2(size.x * 0.24, size.y - 400)
		Art.panel(self, Rect2(p - Vector2(140, 34), Vector2(280, 68)), Color("e9b23b"), 28, 6)
		Art.text(self, "Tap to jump!", p, 38, Art.INK)
