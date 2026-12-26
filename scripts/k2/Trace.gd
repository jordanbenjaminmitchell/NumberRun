extends "res://scripts/Act.gd"
## Snow Writing: a number is hidden under the snow. The finger pushes the snow off, stroke by stroke. Then that many snowballs roll in.
var paths: Array = []        # every stroke as points on the screen
var stroke := 0
var reached := 0.0           # how far along the stroke, in pixels
var down_now := false
var rolls := 0               # snowballs that rolled in
var roll_t := 0.0
var lost := 0.0              # how long the finger has been away from the path
var shake := 0.0
var show := false            # the hidden number shows after a miss
# What is drawn on, the groove, what the finger leaves, and what stays when it is right
var skin := ["8fb3bd", "6f97a3", "f4f8f9", "c4472d", "4e7f4b"]

## The signs to write, and the strokes of each. The letters in the sand change these.
func signs() -> Array: return Array(str(q.n).split(""))
func strokes(c: String) -> Array: return Kit.PEN[int(c)]

func recipe() -> Array: return Kit.trace((level - 1) % 6 + 1, salt)
func fact() -> String: return "writing numbers"
func words() -> String:
	return "How many snowballs? Write it!" if q.blind and stage == "play" else "Write %d" % q.n if stage == "play" else "%d!" % q.n
func ask_lines() -> Array: return q.lines + (["n_%d" % q.n] if q.blind and show else [])

func begin(i: int) -> void:
	setup(i)
	stroke = 0
	reached = 0
	down_now = false
	rolls = q.n if q.blind else 0
	roll_t = 0
	show = false
	build()

func build() -> void:
	super()
	if not q.is_empty(): lay_out()

func tall() -> float: return minf(ground - 190, 520)

func lay_out() -> void:
	paths.clear()
	var digits := signs()
	var h := tall()
	var w := h / 1.5
	var x := left_edge()
	for k in digits.size():
		for s in strokes(digits[k]):
			var c := Curve2D.new()
			var pts: Array = s.map(func(p): return Vector2(x + p[0] * w, 176 + p[1] / 1.5 * h))
			for j in pts.size():
				# Soft bends through the points, sharp where the pen turns hard
				var a: Vector2 = pts[maxi(0, j - 1)]
				var b: Vector2 = pts[mini(pts.size() - 1, j + 1)]
				var hand := (b - a) * 0.17
				if j > 0 and j < pts.size() - 1 and absf((pts[j] - a).angle_to(b - pts[j])) > 1.15: hand = Vector2.ZERO
				c.add_point(pts[j], -hand, hand)
			paths.append(c.tessellate_even_length(5, 9))
		x += w * 1.24

func left_edge() -> float:
	var w := tall() / 1.5
	var n := signs().size()
	return size.x * (0.4 if n == 1 else 0.36) - (w * (n + (n - 1) * 0.24)) / 2

func long(k: int) -> float:
	var s := 0.0
	for i in range(1, paths[k].size()): s += paths[k][i - 1].distance_to(paths[k][i])
	return s

func at(k: int, far: float) -> Vector2:
	var s := 0.0
	for i in range(1, paths[k].size()):
		var step: float = paths[k][i - 1].distance_to(paths[k][i])
		if s + step >= far: return paths[k][i - 1].lerp(paths[k][i], (far - s) / maxf(0.01, step))
		s += step
	return paths[k][paths[k].size() - 1]

func pen() -> float: return tall() * 0.15
func sleeve() -> float: return maxf(64.0, tall() * (0.17 if slips < 2 else 0.24))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		else: down_now = false
	elif e is InputEventMouseMotion and down_now: follow(e.position)

func down(p: Vector2) -> void:
	if beast and beast.touches(p, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or stroke >= paths.size(): return
	if p.distance_to(at(stroke, reached)) < sleeve() * 1.25:
		down_now = true
		lost = 0
		follow(p)
	elif reached < 1 and p.distance_to(at(stroke, long(stroke))) < sleeve():
		# Started at the other end: just point at the start
		shake = 0.6
		Sound.play("squeak")
		Sound.say(["tc_start"])

func follow(p: Vector2) -> void:
	if stage != "play" or stroke >= paths.size(): return
	var end := long(stroke)
	# The nearest spot a little further on
	var best := -1.0
	var near := sleeve()
	var f := reached
	while f <= minf(end, reached + sleeve() * 1.5):
		var d := p.distance_to(at(stroke, f))
		if d < near:
			near = d
			best = f
		f += 7
	if best < 0:
		lost += 1
		if lost > 9 and p.distance_to(at(stroke, reached)) > sleeve() * 1.8: slip()
		return
	lost = 0
	# A dot is one touch
	if end < tall() * 0.12: best = end + 1
	if best > reached:
		if int(best / 40) != int(reached / 40):
			Sound.play("tap", 0.8 + randf() * 0.2)
			burst(at(stroke, best), 2, 0.5, ["ffffff", "dcecee", "f2f6f7"])
		reached = best
	if reached > end - tall() * 0.05:
		stroke += 1
		reached = 0
		Sound.play("sparkle")
		buzz()
		if stroke >= paths.size(): written()
		else: down_now = p.distance_to(at(stroke, 0)) < sleeve()

func slip() -> void:
	down_now = false
	reached = 0
	lost = 0
	show = true
	shake = 0.5
	miss(["tc_off"], "Start at the dot again.", "")

func written() -> void:
	down_now = false
	burst(Vector2(size.x * 0.4, 380), 24, 1.0)
	if q.blind:
		done()
		return
	stage = "roll"
	anim = 0
	roll_t = 0
	if q.n == 0: done()

func done() -> void:
	right("yes%d" % (round_i % 3), "", 2.8)
	Sound.say(["yes%d" % (round_i % 3)] + (["tc_zero"] if q.n == 0 else ["n_%d" % q.n]))

func ball_at(i: int) -> Vector2:
	var s := ball()
	return Vector2((panel_end() + size.x) / 2 + (i % 5 - 2) * s, ground - s * 0.5 - (i / 5) * s * 0.98)

func ball() -> float:
	return minf(82, (size.x - panel_end() - 40) / 5.2)

func panel_end() -> float: return left_edge() + tall() / 1.5 * (signs().size() * 1.24 - 0.24) + pen() * 1.3

func _process(d: float) -> void:
	super(d)
	shake = maxf(0, shake - d)
	if stage == "roll":
		roll_t += d
		if roll_t > (0.42 if q.n < 11 else 0.28):
			roll_t = 0
			rolls += 1
			Sound.play("thud", 1.4)
			Sound.say(["n_%d" % rolls])
			if rolls >= q.n:
				stage = "wait"
				get_tree().create_timer(0.5).timeout.connect(func(): if is_instance_valid(self) and stage == "wait": done())

func draw_trace() -> void:
	var w := pen()
	var r := Rect2(left_edge() - w * 1.3, 176 - w * 0.9, tall() / 1.5 * (signs().size() * 1.24 - 0.24) + w * 2.6, tall() + w * 1.6)
	Art.panel(self, r, Color(skin[0]))
	var off := Vector2(sin(shake * 50) * 8, 0) if shake > 0 else Vector2.ZERO
	var see: bool = not q.blind or show or stage != "play"
	guides(r)
	for k in paths.size():
		if see:
			line(paths[k], w + 14, Color(skin[1]), off)
			line(paths[k], w, Color(skin[2]), off)
	for k in paths.size():
		if k > stroke and stage == "play": continue
		var pts: PackedVector2Array = paths[k]
		if k == stroke and stage == "play":
			if reached < 2: continue
			pts = PackedVector2Array()
			var f := 0.0
			while f < reached:
				pts.append(at(k, f))
				f += 8
			pts.append(at(k, reached))
		line(pts, w * 0.86, Color(skin[3]) if stage == "play" else Color(skin[4]), off)
	if stage == "play" and stroke < paths.size() and (see or reached > 1 or stroke > 0 or anim > 6):
		# Dots to follow, an arrow for the way, and a big dot to begin
		var f := reached + 60
		var end := long(stroke)
		while f < end and see:
			draw_circle(at(stroke, f), 6, Color("2f5d8a"), true, -1, true)
			f += 34
		var a := at(stroke, reached)
		var b := at(stroke, minf(end, reached + 46))
		var beat := 1.0 if Art.calm() else 1.0 + sin(t * 6) * 0.1
		draw_circle(a, w * 0.42 * beat, Color("e9b23b"), true, -1, true)
		if q.arrows or show or reached < 1:
			var u := (b - a).normalized()
			var n := Vector2(-u.y, u.x)
			var tip := a + u * w * 0.98
			draw_line(a, tip - u * 14, Art.INK, 9, true)
			draw_colored_polygon(PackedVector2Array([tip + u * 10, tip - u * 20 + n * 20, tip - u * 20 - n * 20]), Art.INK)
	for i in rolls:
		var p := ball_at(i)
		var s := ball()
		if stage == "roll" and i == rolls - 1: p.x += pow(maxf(0, 1 - roll_t * 4), 2) * 200
		Art.shadow(self, Vector2(p.x, p.y + s * 0.5), s * 0.6)
		pin(self, "k_snowball", p, s * 1.02)

func line(pts: PackedVector2Array, w: float, c: Color, off: Vector2) -> void:
	if pts.size() < 2: return
	var moved := PackedVector2Array()
	for p in pts: moved.append(p + off)
	draw_polyline(moved, c, w, true)
	for p in moved: draw_circle(p, w / 2, c)

## Lines to write on.
func guides(_r: Rect2) -> void: pass
