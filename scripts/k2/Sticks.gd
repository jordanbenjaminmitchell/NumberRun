extends "res://scripts/Act.gd"
## Stick and Clay: balls of clay are corners, sticks are sides. Any right shape wins, long and thin ones too.
const COLS := 8
const ROWS := 4
var pts: Array = []          # dots with clay on them, in order
var shut := false            # the shape is closed
var ghost := Vector2.ZERO    # where the finger is
var pulling := false
var counted := 0             # sides counted out loud so far
var count_t := 0.0
var made: Array = []         # side lengths of every shape so far, sorted
var on: Array = []           # the cube: which of 8 balls and 12 sticks are there
var tried: Array = []
var bump := 0.0

func recipe() -> Array: return Kit.sticks((level - 1) % 6 + 1, salt)
func fact() -> String: return "building shapes"
func words() -> String:
	if stage == "ask": return "How many corners?" if q.from == 8 else "How many sticks?"
	if q.kind == "cube": return "Build a cube"
	if stage == "count": return "%d side%s" % [counted, "" if counted == 1 else "s"]
	if q.differ: return "Make a different one"
	return {triangle = "Make a triangle", square = "Make a square", rectangle = "Make a rectangle", hexagon = "Make a shape with 6 sides", four = "Any shape with 4 sides", three = "Any shape with 3 sides", five = "Make 5 corners", six = "Make 6 corners", same = "4 sides, all the same"}[q.want]
func ask_lines() -> Array: return q.ask.lines if stage == "ask" else q.lines

func begin(i: int) -> void:
	setup(i)
	pts = []
	shut = false
	pulling = false
	counted = 0
	tried = []
	if q.kind == "cube":
		on.clear()
		for k in 20: on.append(q.from == 8 and (k < 4 or k in range(8, 12)))
	build()

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.ask.answers, choose, 200, Callable(), 62, tried)
	elif stage == "play" and q.kind == "draw": box.add_child(big_button(Rect2(size.x / 2 - 170, size.y - 136, 340, 116), "undo", "Start over", clear))

func clear() -> void:
	pts = []
	shut = false
	Sound.play("minus")

# ---------------------------------------------------------------- the dot board
func step() -> float: return minf(104, (ground - 262) / (ROWS - 1))
func dot(p: Vector2i) -> Vector2:
	var s := step()
	return Vector2(size.x / 2 + (p.x - (COLS - 1) / 2.0) * s + (40 if beast else 0), 206 + p.y * s)

func near(p: Vector2) -> Vector2i:
	for y in ROWS: for x in COLS: if dot(Vector2i(x, y)).distance_to(p) < step() * 0.5: return Vector2i(x, y)
	return Vector2i(-1, -1)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: ghost = e.position
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	ghost = e.position
	if not e.pressed:
		# Pulling a stick from ball to ball works too
		if pulling and stage == "play" and pts.size():
			var d := near(e.position)
			if d.x >= 0 and d != pts[-1]: put(d)
		pulling = false
		return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	if q.kind == "cube": return poke(e.position)
	var d := near(e.position)
	if d.x < 0: return
	pulling = true
	if pts.is_empty() or d != pts[-1]: put(d)

func put(d: Vector2i) -> void:
	if pts.size() >= 3 and d == pts[0]:
		if crosses(pts[-1], d): return no_cross()
		close()
		return
	if pts.has(d):
		if pts.size() > 1 and d == pts[-2]:
			# Back to the ball before: that takes the last one off
			pts.pop_back()
			Sound.play("minus")
		else: Sound.play("squeak")
		return
	if pts.size() and crosses(pts[-1], d): return no_cross()
	if pts.size() >= 10: return no_cross()
	pts.append(d)
	Sound.play("pop", 0.8 + pts.size() * 0.06)
	burst(dot(d), 4, 0.4, ["c4472d", "e07a2f"])

func no_cross() -> void:
	bump = 0.4
	Sound.play("squeak")
	Sound.say(["sc_cross"])

static func turn(a: Vector2i, b: Vector2i, c: Vector2i) -> int:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)

static func between(a: Vector2i, b: Vector2i, c: Vector2i) -> bool:
	return turn(a, b, c) == 0 and c.x >= mini(a.x, b.x) and c.x <= maxi(a.x, b.x) and c.y >= mini(a.y, b.y) and c.y <= maxi(a.y, b.y)

## Would a stick from a to b run into another stick or ball?
func crosses(a: Vector2i, b: Vector2i) -> bool:
	for p in pts: if p != a and p != b and between(a, b, p): return true
	for i in range(1, pts.size()):
		var c: Vector2i = pts[i - 1]
		var d: Vector2i = pts[i]
		if between(c, d, b) and b != c and b != d: return true
		if a in [c, d] or b in [c, d]: continue
		if signi(turn(a, b, c)) * signi(turn(a, b, d)) < 0 and signi(turn(c, d, a)) * signi(turn(c, d, b)) < 0: return true
	return false

## The real corners: a ball in the middle of a straight side is not one.
func corners() -> Array:
	var n := pts.size()
	return range(n).filter(func(i): return turn(pts[(i + n - 1) % n], pts[i], pts[(i + 1) % n]) != 0).map(func(i): return pts[i])

func close() -> void:
	shut = true
	pulling = false
	pts = corners()
	stage = "count"
	counted = 0
	count_t = 0.2
	clear_box()
	Sound.play("sparkle")
	Sound.hush()

static func sides(c: Array) -> Array:
	return range(c.size()).map(func(i): return (c[i] as Vector2i).distance_squared_to(c[(i + 1) % c.size()]))

static func square_corners(c: Array) -> bool:
	for i in c.size():
		var a: Vector2i = c[(i + 1) % c.size()] - c[i]
		var b: Vector2i = c[(i + 2) % c.size()] - c[(i + 1) % c.size()]
		if a.x * b.x + a.y * b.y != 0: return false
	return true

func name_of() -> Array:
	var s := sides(pts)
	var same: bool = s.min() == s.max()
	match pts.size():
		3: return ["sc_made", "sn_triangle"]
		4:
			if square_corners(pts): return ["sc_made", "sn_square"] if same else ["sc_made", "sn_rectangle"]
			return ["sc_made", "sn_rhombus"] if same else ["sc_yesfour"]
		5: return ["sc_made", "sn_pentagon"]
		6: return ["sc_made", "sn_hexagon"]
	return ["sc_made"]

## What is wrong with it, or nothing at all.
func trouble() -> Array:
	var s := sides(pts)
	if pts.size() != q.sides: return [["sc_need", "n_%d" % q.sides, "sc_sides"], "We need %d sides." % q.sides]
	if q.equal and s.min() != s.max(): return [["sc_equal"], "The sides are not all the same."]
	if q.square and not square_corners(pts): return [["sc_corner"], "The corners have to be square."]
	s.sort()
	if q.differ and made.has(s): return [["sc_samesame"], "You made that one already."]
	return []

func judge() -> void:
	var bad := trouble()
	stage = "play"
	if bad.size():
		miss(bad[0], bad[1], "sides", 2.6)
		wait_clear = 2.4
		controls()
		return
	var s := sides(pts)
	s.sort()
	made.append(s)
	burst(middle(), 26, 1.0)
	right("yes%d" % (round_i % 3), "", 3.4)
	Sound.say(["yes%d" % (round_i % 3)] + name_of() + (["sc_special"] if q.get("want", "") == "rectangle" and s.min() == s.max() else []))
var wait_clear := 0.0

func middle() -> Vector2:
	var c := Vector2.ZERO
	for p in pts: c += dot(p)
	return c / maxi(1, pts.size())

# ---------------------------------------------------------------- the cube
func ball(k: int) -> Vector2:
	var s := minf(236, (ground - 300) * 0.98)
	var o := Vector2(size.x / 2 - s / 2 - 50 + (40 if beast else 0), ground - 24 - s)
	return o + [Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)][k % 4] + (Vector2(120, -86) if k >= 4 else Vector2.ZERO)

static func ends(k: int) -> Array:
	var i := k - 8
	return [i, (i + 1) % 4] if i < 4 else [i, 4 + (i + 1) % 4] if i < 8 else [i - 8, i - 4]

func slot(k: int) -> Vector2: return ball(k) if k < 8 else (ball(ends(k)[0]) + ball(ends(k)[1])) / 2

func poke(p: Vector2) -> void:
	var best := -1
	var far := 54.0
	for k in 20:
		var d := slot(k).distance_to(p) + (12.0 if on[k] else 0.0)
		if d < far:
			far = d
			best = k
	if best < 0 or on[best]: return
	if best >= 8 and not (on[ends(best)[0]] and on[ends(best)[1]]):
		Sound.play("squeak")
		Sound.say(["sc_clayfirst"])
		return
	on[best] = true
	var many: int = on.slice(0, 8).count(true) if best < 8 else on.slice(8).count(true)
	Sound.play("pop" if best < 8 else "tap", 0.8 + many * 0.04)
	Sound.say(["n_%d" % many])
	burst(slot(best), 5, 0.4)
	if on.all(func(x): return x):
		stage = "ask"
		anim = 0
		Sound.play("sparkle")
		Sound.add(["sc_cubedone"] + ask_lines())
		controls()

func choose(i: int) -> void:
	if stage != "ask" or tried.has(i): return
	if i == q.ask.right:
		clear_box()
		right("yes%d" % (round_i % 3), "", 3.2)
		Sound.say(["yes%d" % (round_i % 3), "sc_cubefacts"])
		return
	tried.append(i)
	miss(["sc_countballs" if q.from == 8 else "sc_countsticks"], "Count them on the cube.", "sides")
	controls()

func _process(d: float) -> void:
	super(d)
	bump = maxf(0, bump - d)
	if wait_clear > 0:
		wait_clear -= d
		if wait_clear <= 0 and stage == "play":
			pts = []
			shut = false
	if stage == "count":
		count_t -= d
		if count_t <= 0:
			if counted < pts.size():
				counted += 1
				count_t = 0.5
				Sound.play("tap", 0.8 + counted * 0.07)
				Sound.say(["n_%d" % counted])
			else: judge()

# ---------------------------------------------------------------- drawing
func stick(a: Vector2, b: Vector2, hot := false) -> void:
	draw_line(a + Vector2(2, 5), b + Vector2(2, 5), Color(0.13, 0.09, 0.12, 0.3), 16, true)
	draw_line(a, b, Color("e9b23b") if hot else Color("c99a55"), 15, true)
	draw_line(a - Vector2(0, 3), b - Vector2(0, 3), Color("f6d68a") if hot else Color("e2bd80"), 4, true)

func clay(p: Vector2, r := 21.0, c := Color("c4472d")) -> void:
	draw_circle(p + Vector2(2, 5), r, Color(0.13, 0.09, 0.12, 0.3), true, -1, true)
	Art.ball(self, p, r, c)

func draw_draw() -> void:
	var s := step()
	var a := dot(Vector2i(0, 0))
	Art.panel(self, Rect2(a - Vector2(62, 46), Vector2(s * (COLS - 1) + 124, s * (ROWS - 1) + 92)), Color("4f7f78"))
	for y in ROWS: for x in COLS: draw_circle(dot(Vector2i(x, y)), 8, Color("cfe3dc"), true, -1, true)
	if q.sides != 0 and q.want in ["triangle", "square", "rectangle", "hexagon"] and not q.differ and (level - 1) % 6 < 2:
		var m := Vector2(size.x - 110, 330) if size.x > 1500 else Vector2(size.x - 86, 330)
		Art.panel(self, Rect2(m - Vector2(76, 76), Vector2(152, 152)), Art.CREAM)
		ShapeKit.draw(self, q.want, m, 54)
	var n := pts.size()
	var at := pts.map(func(p): return dot(p))
	if bump > 0: for i in n: at[i] += Vector2(sin(bump * 50) * 5, 0)
	var good := stage in ["pause", "win"]
	if shut and n >= 3:
		if good and not Art.calm():
			var c := middle()
			var k := 1.0 + sin(anim * 11) * 0.06 * maxf(0, 1.6 - anim)
			at = at.map(func(p): return c + (p - c) * k)
		if good or stage == "count":
			var poly := PackedVector2Array(at)
			if not Geometry2D.triangulate_polygon(poly).is_empty(): draw_colored_polygon(poly, Color("e9b23b") if good else Color(1, 1, 1, 0.25))
	for i in range(1, n): stick(at[i - 1], at[i], stage == "count" and i <= counted)
	if shut and n > 2: stick(at[n - 1], at[0], stage == "count" and counted >= n)
	elif n and pulling and ghost.distance_to(at[n - 1]) > 30: draw_line(at[n - 1], ghost, Color(0.91, 0.75, 0.5, 0.7), 12, true)
	for i in n:
		clay(at[i])
		if stage == "count" and i < counted: Art.text(self, str(i + 1), (at[i] + at[(i + 1) % n]) / 2, 42, Art.CREAM, 16)
	if n >= 3 and not shut and stage == "play":
		var beat := 1.0 if Art.calm() else 1.0 + sin(t * 6) * 0.12
		draw_arc(at[0], 34 * beat, 0, TAU, 28, Color("e9b23b"), 7, true)
	if good and n >= 3: smile(inside(PackedVector2Array(at)))

## A spot well inside the shape, for its eyes.
func inside(poly: PackedVector2Array) -> Vector2:
	var c := middle()
	if Geometry2D.is_point_in_polygon(c, poly): return c
	var tris := Geometry2D.triangulate_polygon(poly)
	var best := 0.0
	for i in tris.size() / 3:
		var p := [poly[tris[i * 3]], poly[tris[i * 3 + 1]], poly[tris[i * 3 + 2]]]
		var area := absf((p[1] - p[0]).cross(p[2] - p[0]))
		if area > best:
			best = area
			c = (p[0] + p[1] + p[2]) / 3
	return c

func draw_cube() -> void:
	var o := ball(0)
	Art.panel(self, Rect2(o.x - 70, o.y - 142, ball(1).x - o.x + 260, ball(2).y - o.y + 178), Color("4f7f78"))
	# Far things first
	for k in [12, 13, 14, 15, 16, 17, 18, 19, 8, 9, 10, 11]:
		var e := ends(k)
		var a := ball(e[0])
		var b := ball(e[1])
		if on[k]: stick(a, b)
		else:
			var ready_: bool = on[e[0]] and on[e[1]]
			draw_dashed_line(a, b, Color("f6d68a") if ready_ else Color(1, 1, 1, 0.3), 6, 14)
			if ready_ and stage == "play": draw_circle((a + b) / 2, 17, Color("f6d68a"), true, -1, true)
	for k in [4, 5, 6, 7, 0, 1, 2, 3]:
		if on[k]: clay(ball(k), 25)
		else: draw_arc(ball(k), 27, 0, TAU, 28, Color("e9b23b"), 6, true)
