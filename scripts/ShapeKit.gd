class_name ShapeKit
## The shapes to know by the end of grade 4: 17 flat ones and 10 solid ones, and how to draw each.
const FLAT := ["circle", "square", "triangle", "rectangle", "oval", "star", "heart", "hexagon", "rhombus", "pentagon", "half_circle", "trapezoid", "octagon", "right_triangle", "parallelogram", "kite", "quarter_circle"]
const SOLID := ["cube", "sphere", "cone", "cylinder", "square_pyramid", "rectangular_prism", "hemisphere", "triangular_prism", "triangular_pyramid", "hexagonal_prism"]
## New shapes join in this order, a few at a time.
const ORDER := ["circle", "square", "triangle", "rectangle", "cube", "sphere", "oval", "star", "heart", "cone", "hexagon", "cylinder", "rhombus", "pentagon", "half_circle", "square_pyramid", "trapezoid", "octagon", "rectangular_prism",
	"right_triangle", "hemisphere", "parallelogram", "triangular_prism", "kite", "quarter_circle", "triangular_pyramid", "hexagonal_prism"]
const TINT := {circle = "c4472d", square = "2f5d8a", triangle = "4e7f4b", rectangle = "e07a2f", oval = "7a3e5d", star = "e9b23b", heart = "b0476a", hexagon = "d99a2b", rhombus = "2a7f7a", pentagon = "4a4e8a", half_circle = "d9692a", trapezoid = "5d8a50",
	octagon = "c4472d", right_triangle = "2f6f8f", parallelogram = "b0476a", kite = "e07a2f", quarter_circle = "8a5a3a", cube = "2f5d8a", sphere = "c4472d", cone = "e07a2f", cylinder = "2a7f7a", square_pyramid = "d99a2b", rectangular_prism = "8a5a3a",
	hemisphere = "7a3e5d", triangular_prism = "4e7f4b", triangular_pyramid = "b0476a", hexagonal_prism = "e9b23b"}
## Every bigger family a shape also belongs to. A square really is a rectangle, so it is never a wrong answer for one.
const ALSO := {circle = ["oval"], square = ["rectangle", "rhombus", "parallelogram", "trapezoid", "kite"], rectangle = ["parallelogram", "trapezoid"], rhombus = ["parallelogram", "trapezoid", "kite"], parallelogram = ["trapezoid"],
	right_triangle = ["triangle"], cube = ["rectangular_prism"], heart = [], star = []}

static func title(k: String) -> String:
	return k.replace("_", " ")

static func is_a(k: String, family: String) -> bool:
	return k == family or ALSO.get(k, []).has(family)

static func is_solid(k: String) -> bool:
	return SOLID.has(k)

## Shapes answered right three times in a row have a gold star.
static func known(k: String) -> bool:
	return Save.grade(Save.facts().get(title(k), [])) == "solid"

static func known_count() -> int:
	var all := Save.facts()
	return ORDER.filter(func(k): return Save.grade(all.get(title(k), [])) == "solid").size()

## Six shapes to begin with. Two more join for every two that are known.
static func open_set() -> Array:
	var n := known_count()
	return ORDER.slice(0, mini(ORDER.size(), 6 + n / 2 * 2 + (2 if n >= 4 else 0)))

## The next shape to ask about: shaky ones first, then ones without a star.
static func choose(r: RandomNumberGenerator, from: Array, last := "") -> String:
	var all := Save.facts()
	var weigh := {}
	var sum := 0.0
	for k in from:
		if k == last: continue
		var g: String = Save.grade(all.get(title(k), []))
		weigh[k] = {shaky = 4.0, new = 3.0, solid = 0.8}[g]
		sum += weigh[k]
	var x := r.randf() * sum
	for k in weigh:
		x -= weigh[k]
		if x <= 0: return k
	return weigh.keys()[0]

## Other shapes that are clearly not this one. finding: the child looks for the name, so none of them may also have that name.
static func others(k: String, from: Array, many: int, finding: bool, r: RandomNumberGenerator) -> Array:
	var ok := func(o: String) -> bool: return o != k and not (is_a(o, k) if finding else is_a(k, o))
	var out: Array = FracKit.mix(r, from.filter(ok))
	# Same kind first: flat with flat and solid with solid makes a better question
	out.sort_custom(func(x, y): return int(is_solid(x) == is_solid(k)) > int(is_solid(y) == is_solid(k)))
	out = out.slice(0, many + 1)
	out = FracKit.mix(r, out).slice(0, many)
	for o in ORDER: if out.size() < many and ok.call(o) and not out.has(o): out.append(o)
	return out

# ---------------------------------------------------------------- flat shapes
static func outline(k: String) -> PackedVector2Array:
	var p := PackedVector2Array()
	match k:
		"triangle": p = Geo._v([[0, -.46], [.52, .44], [-.52, .44]])
		"square": p = Geo._v([[-.42, -.42], [.42, -.42], [.42, .42], [-.42, .42]])
		"rectangle": p = Geo._v([[-.56, -.32], [.56, -.32], [.56, .32], [-.56, .32]])
		"right_triangle": p = Geo._v([[-.44, -.46], [.5, .42], [-.44, .42]])
		"rhombus": p = Geo._v([[0, -.54], [.38, 0], [0, .54], [-.38, 0]])
		"parallelogram": p = Geo._v([[-.3, -.32], [.6, -.32], [.3, .32], [-.6, .32]])
		"trapezoid": p = Geo._v([[-.3, -.34], [.3, -.34], [.56, .34], [-.56, .34]])
		"kite": p = Geo._v([[0, -.5], [.36, -.16], [0, .56], [-.36, -.16]])
		"octagon": for i in 8: p.append(Vector2.from_angle(TAU * (i + 0.5) / 8) * 0.52)
		"pentagon": for i in 5: p.append(Vector2.from_angle(TAU * i / 5 - PI / 2) * 0.52)
		"hexagon": for i in 6: p.append(Vector2.from_angle(TAU * i / 6) * 0.54)
		"circle": for i in 40: p.append(Vector2.from_angle(TAU * i / 40) * 0.48)
		"oval": for i in 40: p.append(Vector2.from_angle(TAU * i / 40) * Vector2(0.58, 0.36))
		"half_circle": for i in 21: p.append(Vector2(-cos(PI * i / 20) * 0.56, 0.28 - sin(PI * i / 20) * 0.56))
		"quarter_circle":
			p.append(Vector2(-.4, .4))
			for i in 13: p.append(Vector2(-.4, .4) + Vector2.from_angle(-PI / 2 * i / 12) * 0.84)
		"star": p = Btn.star(Vector2.ZERO, 0.54)
		"heart": for i in 40:
			var t := TAU * i / 40
			p.append(Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) / 32.0)
	return p

# ---------------------------------------------------------------- solid shapes
## Corners and faces, with y pointing up and faces turning so that outsides can be told from insides.
static func mesh(k: String) -> Dictionary:
	var v: Array = []
	var f: Array = []
	match k:
		"cube", "rectangular_prism":
			var s := Vector3(.38, .38, .38) if k == "cube" else Vector3(.52, .34, .24)
			for y in [-1, 1]: for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: v.append(Vector3(q[0] * s.x, y * s.y, q[1] * s.z))
			f = [[0, 1, 2, 3], [4, 5, 6, 7]]
			for i in 4: f.append([i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4])
		"triangular_prism":   # lying down like a tent
			for x in [-.5, .5]: for q in [[-.36, -.36], [-.36, .36], [.4, 0]]: v.append(Vector3(x, q[0], q[1]))
			f = [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]]
		"hexagonal_prism":
			for y in [-.48, .48]: for i in 6: v.append(Vector3(cos(TAU * i / 6) * .38, y, sin(TAU * i / 6) * .38))
			f = [range(6), range(6, 12)]
			for i in 6: f.append([i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6])
		"square_pyramid", "triangular_pyramid":
			var n := 4 if k == "square_pyramid" else 3
			for i in n: v.append(Vector3(cos(TAU * i / n) * .54, -.36, sin(TAU * i / n) * .54))
			v.append(Vector3(0, .5, 0))
			f = [range(n)]
			for i in n: f.append([i, (i + 1) % n, n])
	return {v = v, f = f}

static func turn_point(p: Vector3, spin: float, tilt: float) -> Vector3:
	return p.rotated(Vector3.UP, spin).rotated(Vector3.RIGHT, tilt)

## Any shape, flat or solid, about 2r wide. Solid ones turn slowly so every side can be seen.
static func draw(ci: CanvasItem, k: String, c: Vector2, r: float, t := 0.0, tint := "", turn := 0.0) -> void:
	var col := Color(tint if tint != "" else TINT[k])
	if not is_solid(k):
		var p := PackedVector2Array()
		for q in outline(k): p.append(c + q.rotated(turn) * r * 1.8)
		Geo.cut(ci, p, col, maxf(3, r * 0.05))
		return
	if Art.calm(): t = 0
	var s := r * 1.75
	var tilt := 0.46 + sin(t * 0.9) * 0.12
	# How round edges squash when seen from a little above
	var flat := sin(tilt)
	var tall := cos(tilt)
	Art.shadow(ci, c + Vector2(0, r * 0.94), r * 1.9, 0.7)
	match k:
		"sphere":
			Geo.cut(ci, ring(c, r * 0.86, r * 0.86, 0, TAU, 40), col.darkened(0.16), 0)
			Geo.cut(ci, ring(c - Vector2(r, r) * 0.07, r * 0.77, r * 0.77, 0, TAU, 40), col, 0)
			Geo.cut(ci, ring(c - Vector2(r, r) * 0.3, r * 0.26, r * 0.2, 0, TAU, 20), col.lightened(0.45), 0)
			ci.draw_polyline(ring(c, r * 0.86, r * 0.86 * flat, 0, PI, 30), Color(Art.INK, 0.35), 2.5, true)
			return
		"hemisphere":
			var at := c - Vector2(0, r * 0.28)
			var w := r * 0.92
			var bowl := ring(at, w, w, 0, PI, 30)
			bowl.append_array(ring(at, w, w * flat, PI, TAU, 30))
			Geo.cut(ci, bowl, col.darkened(0.08), 0)
			Geo.cut(ci, ring(at, w, w * flat, 0, TAU, 40), col.lightened(0.28), 0)
			ci.draw_polyline(ring(at, w, w * flat, 0, TAU, 40), Color(Art.INK, 0.45), 2.5, true)
			return
		"cylinder":
			var w := r * 0.62
			var h := r * 0.74 * tall
			var side := ring(c + Vector2(0, h), w, w * flat, 0, PI, 24)
			side.append_array(ring(c - Vector2(0, h), w, w * flat, PI, TAU, 24))
			Geo.cut(ci, side, col, 0)
			var dark := ring(c + Vector2(0, h), w, w * flat, 0, PI * 0.32, 10)
			dark.append(c + Vector2(cos(PI * 0.32) * w, -h + sin(PI * 0.32) * w * flat))
			dark.append(c + Vector2(w, -h))
			Geo.cut(ci, dark, col.darkened(0.17), 0)
			Geo.cut(ci, ring(c - Vector2(0, h), w, w * flat, 0, TAU, 40), col.lightened(0.28), 0)
			ci.draw_polyline(ring(c - Vector2(0, h), w, w * flat, 0, TAU, 40), Color(Art.INK, 0.45), 2.5, true)
			return
		"cone":
			var w := r * 0.74
			var base := c + Vector2(0, r * 0.62)
			var tip := base - Vector2(0, r * 1.62 * tall)
			# Where the sides just touch the round bottom
			var a := asin(clampf(w * flat / (base.y - tip.y), -1, 1))
			var body := ring(base, w, w * flat, -a, PI + a, 30)
			body.append(tip)
			Geo.cut(ci, body, col, 0)
			var dark := ring(base, w, w * flat, -a, PI * 0.34, 12)
			dark.append(tip)
			Geo.cut(ci, dark, col.darkened(0.17), 0)
			ci.draw_polyline(ring(base, w, w * flat, -a, PI + a, 30), Color(Art.INK, 0.4), 2.5, true)
			return
	var m := mesh(k)
	# Each one swings through its best views and never turns to an angle where it could pass for a flat shape
	var view: Array = {cube = [0.62, 0.34], rectangular_prism = [0.6, 0.34], triangular_prism = [-0.72, 0.26], hexagonal_prism = [0.3, 0.5], square_pyramid = [0.42, 0.3], triangular_pyramid = [0.56, 0.2]}[k]
	var spin: float = view[0] + sin(t * 0.8) * view[1]
	var pts: Array = m.v.map(func(p): return turn_point(p, spin, tilt))
	var light := Vector3(-0.45, 0.75, 0.55).normalized()
	for face in m.f:
		var mid := Vector3.ZERO
		for i in face: mid += pts[i]
		mid /= face.size()
		var n: Vector3 = (pts[face[1]] - pts[face[0]]).cross(pts[face[2]] - pts[face[0]]).normalized()
		if n.dot(mid) < 0: n = -n
		# These are all convex, so a face is seen when it points at us
		if n.z <= 0.01: continue
		var p := PackedVector2Array()
		for i in face: p.append(c + Vector2(pts[i].x, -pts[i].y) * s)
		var lit := n.dot(light)
		Geo.cut(ci, p, col.lightened(lit * 0.32) if lit > 0.35 else col.darkened(0.3 * (0.5 - lit)), 0)
		Geo.edge(ci, p, Color(Art.INK, 0.5), 2.5)

static func ring(c: Vector2, w: float, h: float, a: float, b: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	var whole := absf(b - a) > TAU - 0.01
	for i in n + (0 if whole else 1): p.append(c + Vector2(cos(lerpf(a, b, float(i) / n)) * w, sin(lerpf(a, b, float(i) / n)) * h))
	if whole: p.append(p[0])
	return p
