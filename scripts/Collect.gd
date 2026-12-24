extends "res://scripts/Mega.gd"
## Add It Up: a run where everything adds. Scoop up the loose pieces, pick one of two blocks at every stop,
## and see how big a number you can make. There is no target and no way to lose, only a best number to beat.
const STOPS := 12
const LANDS := ["meadow", "farm", "ocean", "candy", "town", "snow", "space"]
## Smallest block, biggest block, counting step, and what each loose piece is worth. A new row every four stops.
const ROWS := [[1, 5, 1, 1], [2, 9, 1, 1], [5, 12, 1, 1], [10, 30, 5, 5], [10, 50, 10, 10], [10, 90, 10, 10], [50, 200, 50, 50], [100, 500, 100, 100], [100, 900, 100, 100]]
var snacks: Array = []    # places of the loose pieces on the track
var worth := 1
var start := 1            # where this round began
var start_picks := 0
var good := 0
var ending := false
var finish_x := 0.0
var pending := {}
var answers: Array = []
var beast: Beast
var record := false
var best := 1

func _ready() -> void:
	rng.randomize()
	value = clampi(Save.cfg.get_value("add", "value", 1), 1, CAP - 1)
	picks = Save.cfg.get_value("add", "picks", 0) / STOPS * STOPS
	best = Save.cfg.get_value("add", "best", 1)
	start = value
	start_picks = picks
	shown = value
	place = land()
	Sound.tune(place)
	add_child(toys)
	toys.setup(place, 0)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "again", "", Color("e07a2f"), restart))
	resized.connect(func():
		if state == "stop": show_box()
		elif state == "guess": show_answers())
	next_pair()
	Sound.say(["add_go" if picks else "addup"])

func restart() -> void:
	store(1, 0)
	main.open("collect")

## A round is saved only when it is finished, so leaving early never loses a finished number.
func store(v: int, n: int) -> void:
	Save.cfg.set_value("add", "value", v)
	Save.cfg.set_value("add", "picks", n)
	Save.write()

func keep_best() -> void:
	if value <= best: return
	if best > 1: record = true
	best = value
	Save.cfg.set_value("add", "best", best)

static func row(stage: int) -> Array:
	if stage < ROWS.size(): return ROWS[stage]
	var k := int(pow(10, mini(5, (stage - 6) / 3)))
	return ROWS[6 + stage % 3].map(func(v): return v * k)

func land() -> String:
	return LANDS[(picks / 4) % LANDS.size()]

## Two different adding blocks. Sometimes one of them is two blocks stuck together, so it has to be worked out.
static func blocks_for(stage: int, r: RandomNumberGenerator) -> Array:
	var q := row(stage)
	var lo: int = q[0] / q[2]
	var hi: int = q[1] / q[2]
	var x := r.randi_range(lo, hi)
	var y := x
	while y == x: y = r.randi_range(lo, hi)
	var a := [{op = "+", n = x * q[2]}, {op = "+", n = y * q[2]}]
	if stage > 0 and r.randf() < 0.35:
		var p: Dictionary = a[r.randi() % 2]
		var parts: int = p.n / q[2]
		if parts > 1:
			var one := r.randi_range(1, parts - 1)
			p.parts = [one * q[2], (parts - one) * q[2]]
	return a

func next_pair() -> void:
	asked = false
	committed = false
	pending = {}
	snacks.clear()
	pair = []
	if picks - start_picks >= STOPS or value >= CAP:
		ending = true
		finish_x = px + 800
		beast = Beast.make(place)
		return
	pair = blocks_for(picks / 4, rng)
	worth = row(picks / 4)[3]
	spot_x = px + GAP
	for i in 3: snacks.append(px + half() + 70 + i * 84)

func label(p: Dictionary) -> String:
	if p.has("parts"): return "+%s +%s" % [commas(p.parts[0]), commas(p.parts[1])]
	return "+" + commas(p.n)

func _process(d: float) -> void:
	super(d)
	if beast: beast.tick(d)
	if state == "guess" and jump >= 0: fly(d)

func step(d: float) -> void:
	while not snacks.is_empty() and snacks[0] - px <= half() + 14:
		var x: float = snacks.pop_front()
		value = mini(CAP, value + worth)
		sqv = 3
		flash = 0.25
		Sound.play("coin", 1.3 - snacks.size() * 0.15)
		toys.puff(Vector2(x, -40), 3, 0.7)
	if not ending:
		super(d)
		return
	if jump >= 0:
		fly(d)
		return
	px += 380 * d
	phase += d * 12
	if px + half() + 104 >= finish_x: finish()

## Small sums are worked out before the block is added, when Guess first is on.
func hit(p: Dictionary) -> void:
	if Save.on("guess") and value + p.n <= 20:
		pending = p
		state = "guess"
		answers = Levels.choices("num", value, p.n, rng)
		show_answers()
		Sound.say(["wi_%d" % value, "pl_%d" % p.n] if p.n > 10 or not ResourceLoader.exists("res://voice/ask_%d_p%d.mp3" % [value, p.n]) else ["ask_%d_p%d" % [value, p.n]])
		return
	add_it(p)

func show_answers() -> void:
	close_box()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	for i in answers.size():
		var b := Btn.make(Rect2(size.x - 48 - (answers.size() - i) * 186 + 14, size.y - 430, 172, 160), "", str(answers[i]), Color("2f5d8a"), answer.bind(answers[i]))
		b.size_px = 76
		box.add_child(b)

func answer(v: int) -> void:
	if state != "guess": return
	close_box()
	var right: bool = v == value + pending.n
	if pending.n <= 10: Save.note(Levels.fact("num", value, pending.n), right)
	if right: Save.earn(1)
	add_it(pending)

func add_it(p: Dictionary) -> void:
	var other: Dictionary = pair[0] if p == pair[1] else pair[1]
	var was := value
	value = mini(CAP, value + p.n)
	picks += 1
	state = "pause"
	pause_t = 2.3
	sqv = 6
	flash = 0.4
	msg = "%s + %s = %s" % [commas(was), commas(p.n), commas(value)]
	msg_good = p.n > other.n
	msg2 = "You picked the bigger one!" if msg_good else "%s was bigger" % label(other)
	if msg_good:
		good += 1
		Save.earn(1)
	Sound.play("plus", 1.0 + (picks % STOPS) * 0.04)
	Sound.play("knock", 0.7)
	var up := -230.0 if p == pair[1] else -70.0
	var balls: int = clampi(p.n / worth, 2, 14)
	for i in balls: toys.body(Vector2(spot_x + rng.randf_range(-40, 40), up + rng.randf_range(-30, 30)), Vector2(rng.randf_range(-120, 420), rng.randf_range(-620, -200)), 15, "ball", Color("4f86b5"), {fly = true})
	toys.puff(Vector2(spot_x, up), 8)
	keep_best()
	var line := "eq_%d_p%d" % [was, p.n]
	Sound.say([line] if value <= 20 and ResourceLoader.exists("res://voice/%s.mp3" % line) else (["now_%d" % value] if value <= 100 else say_number(value, reads_all())))
	talk_t = 10.0 if reads_all() else 0.0
	var w := land()
	if w != place and picks - start_picks < STOPS:
		place = w
		toys.world = w
		Sound.tune(w)
		confetti(40)

func finish() -> void:
	state = "win"
	keep_best()
	var top := value >= CAP
	store(1 if top else value, 0 if top else picks)
	Sound.play("win")
	Sound.say(["add_made"] + say_number(value) + (["add_best"] if record else []))
	confetti(120)
	beast.bonk(1.2, -1, false)
	get_tree().create_timer(4.2).timeout.connect(func():
		var stars := 3 if good >= STOPS - 1 else (2 if good >= STOPS * 2 / 3 else 1)
		Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 54), stars, func(): main.open("menu"), func():
			store(start, start_picks)
			main.open("collect"), func(): main.open("collect")))

func _unhandled_key_input(e: InputEvent) -> void:
	super(e)
	if state == "guess" and e.pressed and not e.is_echo():
		var i: int = e.keycode - KEY_1
		if i >= 0 and i < answers.size(): answer(answers[i])

func extras(cam: float, g: float) -> void:
	for x in snacks:
		var c := Vector2(x - cam, g - 46 - (0.0 if Art.calm() else absf(sin(t * 4 + x * 0.01)) * 12))
		Art.shadow(self, Vector2(c.x, g + 4), 70, 0.7)
		Art.ball(self, c, 33, Color("2f5d8a"))
		Art.text(self, "+%d" % worth, c, 30 if worth < 10 else (25 if worth < 100 else 18), Color.WHITE, 8)
	if ending:
		var x := finish_x - cam
		if x > size.x + 300: return
		beast.paint(self, Vector2(x + 200, g + 4), maxf(0, 1.4 - beast.dizzy) if state == "win" else 0.0)
		Art.shadow(self, Vector2(x, g + 4), 300)
		draw_texture_rect(Art.pic("gate_open"), Rect2(x - 118, g - 334, 236, 337), false)
		if state == "win": return
		Art.panel(self, Rect2(x - 118, g - 340, 236, 100), Art.CREAM)
		Art.text(self, "Finish", Vector2(x, g - 290), 56, Art.INK)

func hud() -> void:
	var s := commas(int(round(shown)))
	var c := Vector2(260 + (size.x - 310) / 2, 74)
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x + 80
	Art.panel(self, Rect2(c.x - w / 2, 18, w, 112), Art.CREAM.lerp(Color("e9b23b"), clampf(flash * 2.5, 0, 1)))
	Art.text(self, s, c, 84, Color("7a3e5d"), 14, Color.WHITE)
	if value < 1000: worth_strip(c.x, 142)
	else: Art.text(self, words(value), Vector2(c.x, 164), 34, Art.INK, 16)
	var tag := Rect2(size.x - 48 - 190, 24, 190, 96)
	Art.panel(self, tag, Color("e9b23b") if record else Art.CREAM)
	Art.text(self, "New best!" if record else "Best", tag.position + Vector2(95, 26), 28, Art.INK)
	var b := commas(best)
	Art.text(self, b, tag.position + Vector2(95, 64), 44 if b.length() < 6 else 26, Color("7a3e5d"))
	if state == "pause":
		Art.text(self, msg, Vector2(size.x * 0.55, 262), 50 if msg.length() < 24 else 34, Art.INK, 18)
		Art.text(self, msg2, Vector2(size.x * 0.55, 322), 34, Art.INK, 16)
	elif state == "guess": Art.text(self, "%d + %d = ?" % [value, pending.n], Vector2(size.x * 0.55, 262), 60, Art.INK, 18)
	elif state in ["run", "stop"] and asked: Art.text(self, "Which makes more?", Vector2(size.x / 2, size.y - 106), 38, Art.INK, 18)
	elif state == "win": Art.text(self, "You made %s!" % commas(value), Vector2(size.x / 2, 246), 60, Color("7a3e5d"), 22)
	# One bead for every stop on the way to the finish
	for i in STOPS:
		var p := Vector2(size.x / 2 + (i - (STOPS - 1) / 2.0) * 46, size.y - 52)
		var on: bool = i < picks - start_picks
		draw_colored_polygon(Art.snipped(p + Vector2(1, 3), 17, 10), Color(0.13, 0.09, 0.12, 0.3))
		draw_colored_polygon(Art.snipped(p, 17, 10), Color("e9b23b") if on else Art.CREAM)

## Hundreds, tens and ones, so the number can be seen growing.
func worth_strip(mid: float, y: float) -> void:
	var v := int(round(shown))
	var h := v / 100
	var r := v / 10 % 10
	var o := v % 10
	var w := h * 46.0 + r * 15.0 + (52.0 if o else 0.0) + (12.0 if h and (r or o) else 0.0) + (10.0 if r and o else 0.0)
	Art.panel(self, Rect2(mid - w / 2 - 16, y, w + 32, 60), Art.CREAM)
	var x := mid - w / 2
	for i in h:
		draw_rect(Rect2(x, y + 9, 40, 40), Color("4e7f4b"))
		for k in range(1, 5):
			draw_line(Vector2(x + k * 8, y + 9), Vector2(x + k * 8, y + 49), Color(Art.CREAM, 0.5), 1.4)
			draw_line(Vector2(x, y + 9 + k * 8), Vector2(x + 40, y + 9 + k * 8), Color(Art.CREAM, 0.5), 1.4)
		x += 46
	if h and (r or o): x += 12
	for i in r:
		draw_rect(Rect2(x, y + 9, 11, 40), Color("e07a2f"))
		for k in range(1, 10): draw_line(Vector2(x, y + 9 + k * 4), Vector2(x + 11, y + 9 + k * 4), Color(Art.INK, 0.4), 1)
		x += 15
	if r and o: x += 10
	for i in o: Art.ball(self, Vector2(x + 8 + (i % 3) * 16, y + 14 + (i / 3) * 16), 7, Color("3f74a3"))
