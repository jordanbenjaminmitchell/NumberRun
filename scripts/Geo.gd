class_name Geo
## Paper shapes as plain outlines, and the folding and cutting that goes with them. No drawing here except cut().
const TAU12 := TAU / 12

## An outline that fits a box from -0.5 to 0.5, before it is stretched to size.
static func unit(kind: String) -> PackedVector2Array:
	var p := PackedVector2Array()
	match kind:
		"circle", "oval": for i in 32: p.append(Vector2.from_angle(TAU * i / 32) * 0.5)
		"triangle": p = _v([[0, -.5], [.5, .5], [-.5, .5]])
		"right": p = _v([[-.5, -.5], [.5, .5], [-.5, .5]])
		"lean": p = _v([[.3, -.5], [.5, .5], [-.5, .5]])
		"square", "rectangle": p = _v([[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]])
		"rhombus": p = _v([[0, -.5], [.5, 0], [0, .5], [-.5, 0]])
		"trapezoid": p = _v([[-.28, -.5], [.28, -.5], [.5, .5], [-.5, .5]])
		"hull": p = _v([[-.5, -.5], [.5, -.5], [.32, .5], [-.32, .5]])
		"para": p = _v([[-.22, -.5], [.5, -.5], [.22, .5], [-.5, .5]])
		"pentagon": for i in 5: p.append(Vector2.from_angle(TAU * i / 5 - PI / 2) * 0.5)
		"hexagon": for i in 6: p.append(Vector2(Vector2.from_angle(TAU * i / 6).x * 0.5, Vector2.from_angle(TAU * i / 6).y * 0.5 / 0.8660254))
		"half":
			for i in 17: p.append(Vector2(-cos(PI * i / 16) * 0.5, 0.5 - sin(PI * i / 16)))
		_: p = whole(kind)
	return p

static func _v(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in a: p.append(Vector2(q[0], q[1]))
	return p

static func shape(kind: String, c: Vector2, s: Vector2, turn := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in unit(kind): p.append(c + (q * s).rotated(turn))
	return p

# ---------------------------------------------------------------- things cut from folded paper
## The right half of each cut-out, from the top of the fold to the bottom, in a box from -0.5 to 0.5.
const HALVES := {
	heart = [[0, -.22], [.12, -.42], [.34, -.44], [.48, -.24], [.42, .02], [0, .48]],
	tree = [[0, -.48], [.24, -.18], [.12, -.18], [.36, .1], [.18, .1], [.46, .36], [.08, .36], [.08, .48], [0, .48]],
	butterfly = [[0, -.16], [.14, -.4], [.44, -.42], [.48, -.1], [.22, .04], [.42, .18], [.36, .44], [.12, .38], [0, .16]],
	vase = [[0, -.48], [.22, -.48], [.14, -.24], [.4, .08], [.32, .36], [.18, .48], [0, .48]],
	star = [[0, -.5], [.118, -.162], [.476, -.155], [.19, .062], [.294, .405], [0, .2]],
	house = [[0, -.48], [.46, -.08], [.34, -.08], [.34, .46], [.12, .46], [.12, .12], [0, .12]],
	bell = [[0, -.48], [.1, -.42], [.28, -.24], [.32, .14], [.46, .32], [.1, .32], [.1, .46], [0, .46]],
	fish = [[0, -.48], [.26, -.2], [.28, .08], [.08, .26], [.3, .48], [0, .4]]}

static func half(kind: String) -> PackedVector2Array:
	return _v(HALVES[kind])

static func whole(kind: String) -> PackedVector2Array:
	var h := half(kind)
	var p := h.duplicate()
	for i in range(h.size() - 1, -1, -1): if absf(h[i].x) > 0.001: p.append(Vector2(-h[i].x, h[i].y))
	return p

# ---------------------------------------------------------------- food cut into parts
static func round_food(kind: String) -> bool:
	return kind in ["pizza", "pie", "circle"]

static func food_size(kind: String, r: float) -> Vector2:
	return Vector2(r, r) * 2 if round_food(kind) else Vector2(r * 3.3, r * 3.3 * 0.361)

## Part i of a food cut by these weights. Equal weights make equal parts.
static func part(kind: String, c: Vector2, r: float, w: Array, i: int) -> PackedVector2Array:
	var sum := 0.0
	var before := 0.0
	for k in w.size():
		if k < i: before += w[k]
		sum += w[k]
	var a := before / sum
	var b: float = (before + w[i]) / sum
	var p := PackedVector2Array()
	if round_food(kind):
		if w.size() > 1: p.append(c)
		# Equal parts always get the same number of points, so one can slide onto another
		var n := maxi(4, int(ceil(w[i] / sum * 40 - 0.001)))
		for k in n + (1 if w.size() > 1 else 0): p.append(c + Vector2.from_angle(TAU * lerpf(a, b, float(k) / n) - PI / 2) * r)
	else:
		var s := food_size(kind, r)
		var o := c - s / 2
		p = PackedVector2Array([o + Vector2(a * s.x, 0), o + Vector2(b * s.x, 0), o + Vector2(b * s.x, s.y), o + Vector2(a * s.x, s.y)])
	return p

## Which way part i moves when the food is pulled apart.
static func away(kind: String, w: Array, i: int) -> Vector2:
	if w.size() < 2: return Vector2.ZERO
	var m := middle(part(kind, Vector2.ZERO, 1.0, w, i))
	return m.normalized() if round_food(kind) else Vector2((i - (w.size() - 1) / 2.0) * 1.5, 0)

static func middle(p: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for q in p: m += q
	return m / p.size()

static func area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) / 2

# ---------------------------------------------------------------- folding
## Cut a shape in two along the line through o with direction u. Each side may be several pieces.
static func split(p: PackedVector2Array, o: Vector2, u: Vector2) -> Array:
	var n := Vector2(-u.y, u.x)
	var far := 4000.0
	var out: Array = []
	for s in [1.0, -1.0]:
		out.append(Geometry2D.intersect_polygons(p, PackedVector2Array([o - u * far, o + u * far, o + u * far + n * s * far, o - u * far + n * s * far])))
	return out

## Swing a point over the fold line. t = 0 is flat, t = 1 has gone all the way over.
static func swing(q: Vector2, o: Vector2, u: Vector2, t: float) -> Vector2:
	var n := Vector2(-u.y, u.x)
	return q - n * (q - o).dot(n) * (1 - cos(PI * t))

## True when the two sides land exactly on each other.
static func matches(p: PackedVector2Array, o: Vector2, u: Vector2) -> bool:
	var s := split(p, o, u)
	var a := 0.0
	var both := 0.0
	for x in s[0]: a += area(x)
	var b := 0.0
	for y in s[1]:
		b += area(y)
		var over := PackedVector2Array()
		for q in y: over.append(swing(q, o, u, 1))
		for x in s[0]: for z in Geometry2D.intersect_polygons(x, over): both += area(z)
	return a > 1 and absf(a - b) < a * 0.02 and both > a * 0.97

# ---------------------------------------------------------------- drawing
## A piece of paper cut to this outline, with a little shadow under it. pic is a food picture laid over box, or plain paper.
static func cut(ci: CanvasItem, p: PackedVector2Array, c: Color, lift := 4.0, pic := "", box := Rect2()) -> void:
	if p.size() < 3 or area(p) < 4: return
	if lift > 0:
		var sh := PackedVector2Array()
		for q in p: sh.append(q + Vector2(lift * 0.4, lift))
		ci.draw_colored_polygon(sh, Color(0.13, 0.09, 0.12, 0.28))
	var uv := PackedVector2Array()
	if pic != "": for q in p: uv.append((q - box.position) / box.size)
	else:
		var lo := p[0]
		for q in p: lo = lo.min(q)
		for q in p: uv.append((q - lo) / 512.0)
	ci.draw_colored_polygon(p, c, uv, Art.pic("food_" + pic) if pic != "" else Art.pic("paper"))

static func edge(ci: CanvasItem, p: PackedVector2Array, c: Color, w: float) -> void:
	var q := p.duplicate()
	q.append(p[0])
	ci.draw_polyline(q, c, w, true)

static func dashes(ci: CanvasItem, a: Vector2, b: Vector2, c: Color, w := 5.0) -> void:
	ci.draw_dashed_line(a, b, c, w, 14)

## A fraction written the grown-up way: one number over the other.
static func fraction(ci: CanvasItem, a: int, b: int, c: Vector2, s: float, ink: Color) -> void:
	Art.text(ci, str(a), c - Vector2(0, s * 0.56), int(s), ink)
	ci.draw_rect(Rect2(c.x - s * 0.46, c.y - s * 0.045, s * 0.92, s * 0.1), Art.CREAM if ink == Color.WHITE else ink)
	Art.text(ci, str(b), c + Vector2(0, s * 0.6), int(s), ink)

## A whole cut into b equal parts with a of them colored in.
static func model(ci: CanvasItem, kind: String, c: Vector2, r: float, on: Array, tint := Color("e07a2f")) -> void:
	var w: Array = []
	w.resize(on.size())
	w.fill(1.0)
	for i in on.size():
		var p := part(kind, c + away(kind, w, i) * r * 0.035, r, w, i)
		cut(ci, p, tint if on[i] else Art.CREAM, 4)
		edge(ci, p, Color(Art.INK, 0.55), 2.5)

## A long bar cut into b equal parts with no gaps, so two bars can be lined up and compared.
static func strip(ci: CanvasItem, r: Rect2, a: int, b: int, tint: Color) -> void:
	var w := r.size.x / b
	cut(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color("fffaf0"), 4)
	for i in a: cut(ci, PackedVector2Array([r.position + Vector2(i * w, 0), r.position + Vector2((i + 1) * w, 0), r.position + Vector2((i + 1) * w, r.size.y), r.position + Vector2(i * w, r.size.y)]), tint, 0)
	for i in range(1, b): ci.draw_line(r.position + Vector2(i * w, 0), r.position + Vector2(i * w, r.size.y), Color(Art.INK, 0.7), 3)
	ci.draw_rect(r, Color(Art.INK, 0.7), false, 3)

## Adding or taking away with the same size parts. q has a, b, c, n, kind and food.
## go runs from 0 to 1 while the parts slide together or fall away. done shows the answer.
static func sum_scene(ci: CanvasItem, q: Dictionary, cx: float, eq_y: float, sz: float, y: float, r: float, go: float, done: bool) -> void:
	var one := Color("e07a2f")
	var two := Color("2a7f7a")
	var adding: bool = q.kind == "add"
	var s := sz / 50.0
	fraction(ci, q.a, q.b, Vector2(cx - 236 * s, eq_y), sz, Color("b55a1c"))
	Art.text(ci, "+" if adding else "\u2212", Vector2(cx - 142 * s, eq_y), int(sz * 1.25), Art.INK)
	fraction(ci, q.c, q.b, Vector2(cx - 48 * s, eq_y), sz, Color("1f6b67") if adding else Color("b55a1c"))
	Art.text(ci, "=", Vector2(cx + 60 * s, eq_y), int(sz * 1.25), Art.INK)
	if done: fraction(ci, q.n, q.b, Vector2(cx + 166 * s, eq_y), sz, Color("4e7f4b"))
	else: Art.text(ci, "?", Vector2(cx + 166 * s, eq_y), int(sz * 1.7), Color("7a3e5d"))
	var w := FracKit.even(q.b)
	var far := r * 1.35 if q.food == "circle" else food_size(q.food, r).x * 0.5 + r * 0.24
	var m1 := Vector2(cx - far if adding else cx, y)
	var m2 := Vector2(cx + far, y)
	var piece := func(m: Vector2, i: int) -> PackedVector2Array: return part(q.food, m + away(q.food, w, i) * r * 0.035, r, w, i)
	var show_part := func(p: PackedVector2Array, c: Color, lift: float):
		cut(ci, p, c, lift)
		edge(ci, p, Color(Art.INK, 0.6 * c.a), 2.2)
	for i in int(q.b):
		var gone: bool = not adding and i >= q.a - q.c and i < q.a
		show_part.call(piece.call(m1, i), one if i < q.a and not (gone and go > 0) else Color("fffaf0"), 3.0)
		if adding: show_part.call(piece.call(m2, i), two if i < q.c and go <= 0 else Color("fffaf0"), 3.0)
	var f := go * go * (3 - 2 * go)
	for j in int(q.c):
		if adding:
			if go <= 0: continue
			# Every part slides into the next empty place
			var a: PackedVector2Array = piece.call(m2, j)
			var b: PackedVector2Array = piece.call(m1, q.a + j)
			var p := PackedVector2Array()
			for k in a.size(): p.append(a[k].lerp(b[k], f) - Vector2(0, sin(f * PI) * r * 0.5))
			show_part.call(p, two, 5.0)
		else:
			var i: int = q.a - 1 - j
			var p: PackedVector2Array = piece.call(m1, i)
			for k in p.size(): p[k] += Vector2(0, f * r * 1.1)
			if go > 0 and go < 1: show_part.call(p, Color(one, 1 - f), 0.0)
			if go < 1:
				var c := middle(p) if q.food != "circle" else m1 + away("circle", w, i) * r * 0.62 + Vector2(0, f * r * 1.1)
				var x := r * 0.13
				for d in [Vector2(x, x), Vector2(x, -x)]: ci.draw_line(c - d, c + d, Color(0.17, 0.15, 0.13, 1 - f), maxf(3, r * 0.05), true)
