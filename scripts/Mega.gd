extends Control
## Big Number: keep growing until 999,999,999. Every stop has a low block to run into and a high block
## to jump for. One adds and one multiplies, and picking the one that makes more gets there in fewer blocks.
const CAP := 999999999
const GAP := 900.0
const NEAR := 420.0
const STOP := 130.0
const SIZE := 122.0
const WORLDS := [[1, "meadow"], [100, "ocean"], [1000, "candy"], [10000, "town"], [100000, "snow"], [1000000, "space"], [100000000, "candy"]]
const STEPS := [[100, "m_100"], [1000, "m_1000"], [10000, "m_10000"], [100000, "m_100000"], [1000000, "m_million"], [10000000, "m_10million"], [100000000, "m_100million"]]
const MINUS := "\u2212"
const TIMES := "\u00d7"
var main
var value := 1
var shown := 1.0
var picks := 0
var state := "run"       # run, stop, pause, win
var pair: Array = []     # low and high: {op, n}
var spot_x := 0.0
var px := 0.0
var jump := -1.0
var jump_a := 0.0
var jump_b := 0.0
var going_high := false
var committed := false
var asked := false
var phase := 0.0
var t := 0.0
var pause_t := 0.0
var talk_t := 0.0        # how long the runner may wait for a long number to be read
var msg := ""
var msg2 := ""
var msg_good := true
var clones := 0
var clone_t := 0.0
var clone_v := 1
var sq := 0.0
var sqv := 0.0
var flash := 0.0
var box: Control
var bits: Array = []
var toys := Toys.new()
var rng := RandomNumberGenerator.new()
var place := "meadow"
var fresh := false       # fewer blocks than ever before

func _ready() -> void:
	rng.randomize()
	value = clampi(Save.cfg.get_value("mega", "value", 1), 1, CAP - 1)
	picks = Save.cfg.get_value("mega", "picks", 0)
	shown = value
	place = world_for(value)
	Sound.tune(place)
	add_child(toys)
	toys.setup(place, 0)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "again", "", Color("e07a2f"), func():
		store(1, 0)
		main.open("mega")))
	resized.connect(func(): if state == "stop": show_box())
	next_pair()
	Sound.say(["mega", "which"])

static func world_for(v: int) -> String:
	var w := "meadow"
	for q in WORLDS: if v >= q[0]: w = q[1]
	return w

func store(v: int, n: int) -> void:
	Save.cfg.set_value("mega", "value", v)
	Save.cfg.set_value("mega", "picks", n)
	Save.cfg.set_value("mega", "best", maxi(value, Save.cfg.get_value("mega", "best", 1)))
	Save.write()

static func does(v: int, p: Dictionary) -> int:
	return mini(CAP, v * p.n if p.op == "x" else v + p.n)

## Keep the first two digits, so big numbers stay readable.
static func neat(n: int) -> int:
	if n < 20: return maxi(1, n)
	var k := 1
	while n / k >= 100: k *= 10
	n = n / k * k
	return n if k > 1 else n / 5 * 5

## One adds and one multiplies. The adding block is sized so either one might be the better pick.
static func offer(v: int, r: RandomNumberGenerator) -> Array:
	var k: int = ([2, 2, 3] if v < 10 else [2, 2, 3, 3, 4, 5, 10])[r.randi() % (3 if v < 10 else 7)]
	var gain := v * (k - 1)
	var share: float = [0.25, 0.5, 0.7, 1.5, 2.0, 3.0][r.randi() % 6]
	var plus := neat(int(round(gain * share)))
	if plus == gain: plus = gain + (1 if gain < 20 else neat(gain / 4))
	var a := [{op = "+", n = plus}, {op = "x", n = k}]
	if r.randf() < 0.5: a.reverse()
	return a

func next_pair() -> void:
	pair = offer(value, rng)
	spot_x = px + GAP
	asked = false
	committed = false
	if not Art.calm(): toys.toys_at(px + GAP * 0.5, rng)

func high() -> float:
	return 160.0

## Long numbers shrink to fit, and grow a little with every pick on the way.
func tall() -> float:
	return minf(165, 165 * 400 / Art.number_width(int(shown), 165))

func half() -> float:
	return Art.number_width(int(shown), tall()) / 2

func lift() -> float:
	if jump < 0: return 0
	var j := minf(jump, 1)
	return 4 * j * (1 - j) * 215

func waits() -> bool:
	return Save.pace() == "wait"

func label(p: Dictionary) -> String:
	return (TIMES if p.op == "x" else "+") + commas(p.n)

static func commas(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: out += ","
		out += s[i]
	return out

## 4250000 is "4 million 250 thousand".
static func words(n: int) -> String:
	var a: Array = []
	if n >= 1000000: a.append("%d million" % (n / 1000000))
	if n / 1000 % 1000: a.append("%d thousand" % (n / 1000 % 1000))
	if n % 1000 or n == 0: a.append(str(n % 1000))
	return " ".join(a)

## Part of a long number, up to 999, with "million" or "thousand" after it. unit is "m", "k" or "". last is true at the very end.
static func part(v: int, unit: String, last: bool) -> Array:
	var a: Array = []
	var h := v / 100
	var r := v % 100
	if h: a.append(("whe_%d" if unit == "" and r == 0 and last else "wh_%d") % h)
	if r: a.append({m = "wm_%d", k = "wk_%d"}.get(unit, "we_%d") % r)
	elif unit != "": a.append({m = "wm", k = "wk"}[unit] + "e" if last else {m = "w_million", k = "w_thousand"}[unit])
	return a

## The whole number, however long it is. When full is off, very long numbers are cut short: "More than 4 million".
static func say_number(n: int, full := true) -> Array:
	var m := n / 1000000
	var k := n / 1000 % 1000
	var r := n % 1000
	if not full and m > 0 and k > 0 and r > 0: return ["w_morethan"] + part(m, "m", true)
	var a: Array = []
	if m: a += part(m, "m", k == 0 and r == 0)
	if k: a += part(k, "k", r == 0)
	if r: a += part(r, "", true)
	return a

static func reads_all() -> bool:
	return Save.on("fullnum", true)

## Move on without waiting for the voice.
func skip() -> void:
	talk_t = 0
	pause_t = minf(pause_t, 0.15)

func take(up: bool) -> void:
	if state == "stop":
		close_box()
		state = "run"
	if state != "run" or committed or jump >= 0: return
	committed = true
	going_high = up
	if up:
		Sound.play("jump")
		jump = 0
		jump_a = px
		jump_b = spot_x + minf(half(), 90) + 90
		sqv = 5

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if e.position.y < 210 and e.position.x > 260: Sound.say(say_number(value))
		elif state == "pause": skip()
		elif not waits() and spot_x - px < NEAR + 60: take(true)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	if state == "pause": skip()
	match e.keycode:
		KEY_SPACE, KEY_UP: take(true)
		KEY_ENTER, KEY_RIGHT: take(false)

func close_box() -> void:
	if box: box.queue_free()
	box = null

func show_box() -> void:
	close_box()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	for i in 2:
		var p: Dictionary = pair[i]
		var b := Btn.make(Rect2(size.x - 48 - 330, size.y - 300 - i * 142, 330, 128), "", "", Color("2f5d8a") if p.op == "+" else Color("b0476a"), take.bind(i == 1))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.text(q, label(p), c + Vector2(24, 0), 56 if p.n < 100000 else 40, Color.WHITE, 12)
			var tip := Vector2(44, c.y)
			var d := Vector2(0, -1) if i == 1 else Vector2(1, 0)
			q.draw_line(tip - d * 22, tip + d * 6, Color.WHITE, 11)
			var n := Vector2(-d.y, d.x)
			q.draw_colored_polygon(PackedVector2Array([tip + d * 28, tip + d * 4 + n * 19, tip + d * 4 - n * 19]), Color.WHITE)
		box.add_child(b)

func _process(d: float) -> void:
	t += d
	sqv += (-sq * 320 - sqv * 13) * d
	sq = clampf(sq + sqv * d, -0.3, 0.3)
	flash = maxf(0, flash - d)
	clone_t = maxf(0, clone_t - d)
	if clone_t <= 0.15: shown = value if absf(shown - value) < 1 else lerpf(shown, value, minf(1, d * 9))
	match state:
		"run": step(d)
		"pause":
			pause_t -= d
			if jump >= 0: fly(d)
			talk_t -= d
			if pause_t <= 0 and (talk_t <= 0 or Sound.quiet()):
				state = "run"
				next_pair()
		"win": phase += d * 9
	toys.tick(d, Vector2(px, -lift()), half() * 2, tall())
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	if not bits.is_empty(): bits = bits.filter(func(b): return b.p.y < size.y + 60)
	queue_redraw()

func fly(d: float) -> void:
	jump += d / 0.85
	px = lerpf(jump_a, jump_b, minf(jump, 1))
	if jump >= 1:
		jump = -1
		sqv = -6
		Sound.play("thud")
		toys.puff(Vector2(px, 0), 7)

func reach() -> float:
	return minf(half(), 200) + SIZE / 2

func step(d: float) -> void:
	if jump >= 0:
		fly(d)
		# Head meets the high block near the top of the arc
		if px >= spot_x - minf(half(), 90) - 30 or jump >= 0.5 or jump < 0: hit(pair[1])
		return
	var a := spot_x - px
	var speed := 380.0
	if a < NEAR + half():
		if not asked:
			asked = true
			if picks > 0: Sound.add(["which"])
		if waits():
			if not committed and a <= reach() + STOP:
				state = "stop"
				show_box()
				return
		elif not committed: speed = 150.0 if Save.pace() == "fast" else 70.0
	px += speed * d
	phase += d * (4.5 + speed / 50)
	if spot_x - px <= reach():
		px = spot_x - reach()
		hit(pair[0])

func hit(p: Dictionary) -> void:
	var other: Dictionary = pair[0] if p == pair[1] else pair[1]
	var was := value
	value = does(value, p)
	var alt := does(was, other)
	picks += 1
	state = "pause"
	pause_t = 2.6
	sqv = 6
	flash = 0.4
	msg = "%s %s %s = %s" % [commas(was), TIMES if p.op == "x" else "+", commas(p.n), commas(value)]
	msg_good = value >= alt
	msg2 = "That makes more!" if msg_good else "%s makes %s" % [label(other), commas(alt)]
	if value == alt: msg2 = "Both make the same!"
	if msg_good: Save.earn(1)
	Sound.play("plus", 1.0 + minf(0.6, picks * 0.03))
	Sound.play("knock", 0.7)
	if p.op == "x":
		clones = mini(p.n - 1, 5)
		clone_v = was
		clone_t = 0.9
	var up := -230.0 if p == pair[1] else -70.0
	for i in mini(22, 6 + picks):
		var c := Color("4f86b5") if p.op == "+" else Color("b0476a")
		toys.body(Vector2(spot_x + rng.randf_range(-40, 40), up + rng.randf_range(-30, 30)), Vector2(rng.randf_range(-260, 420), rng.randf_range(-620, -160)), rng.randf_range(12, 19), "ball", c, {fly = i % 2 == 0})
	toys.puff(Vector2(spot_x, up), 8)
	store(value, picks)
	var lines: Array = say_number(value, reads_all())
	for s in STEPS: if was < s[0] and value >= s[0]: lines = [s[1]] + (lines if reads_all() and value != s[0] else [])
	talk_t = 10.0 if reads_all() else 0.0
	if value >= CAP: win()
	else: Sound.say(lines)
	var w := world_for(value)
	if w != place:
		place = w
		toys.world = w
		Sound.tune(w)
		confetti(60)

func confetti(n: int) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 400), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})

func win() -> void:
	state = "win"
	jump = -1
	var fewest: int = Save.cfg.get_value("mega", "fewest", 0)
	fresh = picks < fewest
	if fewest == 0 or picks < fewest: Save.cfg.set_value("mega", "fewest", picks)
	Save.cfg.set_value("mega", "wins", Save.cfg.get_value("mega", "wins", 0) + 1)
	Save.earn(20)
	store(1, 0)
	Sound.play("win")
	Sound.say(["m_win"])
	confetti(260)
	get_tree().create_timer(4.0).timeout.connect(func():
		Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 60), 3, func(): main.open("menu"), func(): main.open("mega"), func(): main.open("mega")))

func _draw() -> void:
	var g := size.y - 150
	var home := size.x * 0.27
	var cam := px - home
	Art.scenery(self, size, cam, place, g)
	if state in ["run", "stop"] and not pair.is_empty():
		for i in 2: block(pair[i], Vector2(spot_x - cam, g - 6 - SIZE / 2 - i * (high() + 85)), g)
	extras(cam, g)
	var y := lift()
	if state == "win" and not Art.calm(): y = absf(sin(t * 6)) * 60
	var foot := Vector2(home, g - y)
	Art.shadow(self, Vector2(home, g + 5), half() * 2 + 60 - y * 0.2)
	var pal := Save.buddy()
	if pal != "": Art.buddy(self, Vector2(home - half() - 60, g - absf(sin(phase * 0.8)) * 16 - y * 0.6), pal, 78)
	Art.trail(self, foot, tall(), phase)
	if state == "win": Art.outfit = {hat = "crown"}
	# Times 3 means 3 of the same number: copies slide in and join up
	if clone_t > 0.15:
		var f := (clone_t - 0.15) / 0.75
		var hh := minf(120, 120 * 260 / Art.number_width(clone_v, 120))
		for i in clones:
			var a := -PI * (i + 1) / (clones + 1)
			var c := foot + Vector2(cos(a) * 270, sin(a) * 190 - 20) * f * f
			Art.number(self, clone_v, c, hh)
	var soft := 0.0 if Art.calm() else sq
	draw_set_transform(foot, 0.0, Vector2(1 - soft, 1 + soft))
	Art.runner(self, "num", int(round(shown)), Vector2.ZERO, tall(), phase, y > 6, state == "win")
	draw_set_transform(Vector2.ZERO)
	Art.outfit = {}
	toys.paint(self, cam, g, Vector2(size.x / 2, 90))
	hud()
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

## More things on the track, for modes built on this one.
func extras(_cam: float, _g: float) -> void:
	pass

func block(p: Dictionary, c: Vector2, g: float) -> void:
	var s := label(p)
	var w := maxf(SIZE, Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 44)
	Art.shadow(self, Vector2(c.x, g + 4), w * 1.3, 1.0 if c.y > g - 100 else 0.4)
	var r := Rect2(c - Vector2(w, SIZE) / 2, Vector2(w, SIZE))
	Art.panel(self, r, Color("2f5d8a") if p.op == "+" else Color("b0476a"), 28, 6)
	Art.text(self, s, c, 46 if w > SIZE else 60, Color.WHITE, 12)

func hud() -> void:
	var s := commas(int(round(shown)))
	var sz := 84
	var room := size.x - 270 - 40
	var c := Vector2(260 + room / 2, 74)
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 80
	Art.panel(self, Rect2(c.x - w / 2, 18, w, 112), Color("fbf3e0").lerp(Color("e9b23b"), clampf(flash * 2.5, 0, 1)), 34, 7)
	Art.text(self, s, c, sz, Color("7a3e5d"), 14, Color.WHITE)
	# A road of zeros: one more digit each time the number gets ten times bigger
	var bar := Rect2(c.x - 270, 140, 540, 26)
	Art.panel(self, bar, Color("fbf3e0"), 13, 4)
	var f := clampf(log(maxf(1, shown)) / log(float(CAP)), 0, 1)
	draw_rect(Rect2(bar.position + Vector2(4, 5), Vector2(532 * f, 16)), Color("4e7f4b"))
	for i in range(1, 9): draw_line(bar.position + Vector2(60 * i, 5), bar.position + Vector2(60 * i, 21), Color("b98147"), 3)
	Art.text(self, "Goal %s" % commas(CAP), Vector2(c.x, 190), 28, Color.WHITE, 16)
	if value >= 1000 and state != "win": Art.text(self, words(value), Vector2(c.x, 226), 32, Color.WHITE, 16)
	if state == "pause":
		Art.text(self, msg, Vector2(size.x * 0.55, 276), 44 if msg.length() < 30 else 32, Color.WHITE, 18)
		Art.text(self, msg2, Vector2(size.x * 0.55, 326), 36, Color("cfe0b4") if msg_good else Color("fbf3e0"), 16)
	elif state in ["run", "stop"] and asked: Art.text(self, "Which makes more?", Vector2(size.x / 2, size.y - 94), 42, Color.WHITE, 18)
	elif state == "win":
		Art.text(self, "The biggest number!", Vector2(size.x / 2, 270), 76, Color("e9b23b"), 30)
		Art.text(self, "New record: %d blocks!" % picks if fresh else "%d blocks" % picks, Vector2(size.x / 2, 350), 44, Color.WHITE, 18)
	var few: int = Save.cfg.get_value("mega", "fewest", 0)
	Art.text(self, "Blocks: %d" % picks + ("   Best: %d" % few if few else ""), Vector2(size.x / 2, size.y - 38), 30, Color.WHITE, 16)
