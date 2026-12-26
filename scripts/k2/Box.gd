extends "res://scripts/Act.gd"
## Mystery Box: a number hides in the box. Both sides of the beam have to be the same, so a wrong guess tips it.
var tried: Array = []
var guess := 0               # what is on the beam after a miss
var tip_t := 0.0
var tilt := 0.0
var hops := 0.0              # how far along the number line
var line := false
var open := 0.0

func recipe() -> Array: return Kit.box((level - 1) % 6 + 1, salt)
func fact() -> String: return "missing numbers"
func words() -> String:
	return " ".join((q.lhs + ["="] + q.rhs).map(func(x): return str(x) if str(x) != "?" or stage == "play" else str(q.v)))

func begin(i: int) -> void:
	setup(i)
	tried = []
	line = false
	hops = 0
	open = 0
	tip_t = 0
	build()

func controls() -> void:
	clear_box()
	if stage == "play": answers(q.answers, choose, 200, Callable(), 62, tried)

func value(side: Array, v: int) -> int:
	var n: Array = side.map(func(x): return v if str(x) == "?" else x)
	return n[0] if n.size() == 1 else n[0] + (n[2] if n[1] == "+" else -n[2])

func hop_lines() -> Array:
	return ["eg_counton", "n_%d" % q.from] + range(q.from + 1, q.to + 1).map(func(v): return "n_%d" % v)

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	var v: int = q.answers[i]
	if v == q.v:
		clear_box()
		Sound.play("sparkle")
		burst(Vector2(size.x / 2, ground - 230), 22, 1.0)
		right("yes%d" % (round_i % 3), "", 3.2)
		Sound.say(["yes%d" % (round_i % 3), "bx_itis", "n_%d" % q.v])
		tip_t = 0
		return
	tried.append(i)
	guess = v
	tip_t = 3.0
	line = true
	hops = 0
	var over := value(q.lhs, v) > value(q.rhs, v)
	miss(["bx_left" if over else "bx_right"] + hop_lines(), "%d makes it tip." % v, "same", 3.4)
	controls()

func _process(d: float) -> void:
	super(d)
	tip_t = maxf(0, tip_t - d)
	var to := 0.0
	if tip_t > 0: to = clampf((value(q.rhs, guess) - value(q.lhs, guess)) * 0.05, -0.16, 0.16)
	elif stage == "play" and not Art.calm(): to = sin(t * 1.7) * 0.012
	tilt = lerpf(tilt, to, 1 - pow(0.02, d))
	if line and hops < q.to - q.from: hops = minf(q.to - q.from, hops + d * 1.3)
	if stage in ["pause", "win"]: open = minf(1, open + d * 1.8)

func draw_box() -> void:
	var c := Vector2(size.x / 2 + (50 if beast else 0), ground - 66)
	# The post and the beam
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(64, 74), c + Vector2(-64, 74)]), Color("7a4e2c"))
	var half := minf(size.x * 0.4, 560) - (50 if beast else 0)
	draw_set_transform(c, tilt)
	draw_rect(Rect2(-half, -26, half * 2, 24), Color("a8713f"))
	draw_rect(Rect2(-half, -26, half * 2, 7), Color("c99a55"))
	draw_circle(Vector2(0, -14), 20, Color("e9b23b"), true, -1, true)
	for s in 2:
		var side: Array = [q.lhs, q.rhs][s]
		var x := (s * 2 - 1) * half * 0.54
		var wide := 0.0
		for k in side: wide += 58.0 if str(k) in ["+", "\u2212"] else 136.0
		x -= wide / 2
		for k in side:
			var sign_: bool = str(k) in ["+", "\u2212"]
			var w := 58.0 if sign_ else 136.0
			var m := Vector2(x + w / 2, -96)
			x += w
			if sign_:
				Art.text(self, str(k), m, 84, Art.CREAM, 18)
				continue
			if str(k) != "?":
				Art.panel(self, Rect2(m - Vector2(60, 64), Vector2(120, 132)), Art.CREAM)
				Art.text(self, str(k), m, 80, Art.INK)
				continue
			gift(m)
	draw_set_transform(Vector2.ZERO)
	Art.text(self, "=", c - Vector2(0, 96), 100, Art.CREAM, 20)
	if line and stage == "play": number_line()

## The box, with its lid on until the right number is found.
func gift(m: Vector2) -> void:
	var up := ease(open, 0.4)
	if open > 0:
		Art.panel(self, Rect2(m - Vector2(56, 60 + up * 96), Vector2(112, 116)), Color("f6d68a"))
		Art.text(self, str(q.v), m - Vector2(0, up * 96 + 2), 76, Art.INK)
	draw_rect(Rect2(m + Vector2(-62, -34), Vector2(124, 102)), Color("7a3e5d"))
	draw_rect(Rect2(m + Vector2(-13, -34), Vector2(26, 102)), Color("e9b23b"))
	var shake := sin(t * 34) * 3 if fposmod(t, 3.0) < 0.35 and stage == "play" and not Art.calm() else 0.0
	var lid := m + Vector2(shake + up * 70, -50 - up * 40)
	draw_colored_polygon(PackedVector2Array([lid + Vector2(-70, -16), lid + Vector2(70, -16 - up * 34), lid + Vector2(70, 18 - up * 34), lid + Vector2(-70, 18)]), Color("93506f"))
	if open == 0:
		draw_rect(Rect2(lid + Vector2(-13, -16), Vector2(26, 34)), Color("e9b23b"))
		for s in [-1, 1]: draw_colored_polygon(PackedVector2Array([lid + Vector2(0, -16), lid + Vector2(s * 40, -44), lid + Vector2(s * 42, -14)]), Color("e9b23b"))
		if tip_t > 0: Art.text(self, str(guess), m + Vector2(0, 20), 66, Art.CREAM, 16)
		else: Art.text(self, "?", m + Vector2(0, 20), 74, Art.CREAM, 16)

func number_line() -> void:
	var lo := maxi(0, int(q.from) - 1)
	var hi: int = q.to + 1
	var x0 := size.x / 2 - minf(size.x * 0.4, 520)
	var step := minf(size.x * 0.8, 1040) / (hi - lo)
	var y := 268.0
	Art.panel(self, Rect2(x0 - 40, 176, step * (hi - lo) + 80, 136), Color(Art.CREAM))
	draw_line(Vector2(x0, y), Vector2(x0 + step * (hi - lo), y), Art.INK, 6, true)
	for v in range(lo, hi + 1):
		var x := x0 + (v - lo) * step
		draw_line(Vector2(x, y - 9), Vector2(x, y + 9), Art.INK, 5, true)
		var hot: bool = v == q.from or v == q.to and hops >= q.to - q.from
		Art.text(self, str(v), Vector2(x, y + 27), 30, Color("c4472d") if hot else Art.INK)
	var n: int = q.to - q.from
	for k in n:
		var far := clampf(hops - k, 0, 1)
		if far <= 0: break
		var a: float = x0 + (q.from - lo + k) * step
		var pts := PackedVector2Array()
		for j in 13:
			var u := j / 12.0 * far
			pts.append(Vector2(a + step * u, y - 8 - sin(u * PI) * 44))
		draw_polyline(pts, Color("2f5d8a"), 6, true)
		if far >= 1 and step > 30: Art.text(self, str(k + 1), Vector2(a + step / 2, y - 66), 26, Color("2f5d8a"))
