class_name FracKit
## Shapes and Fractions recipes: fair shares, shapes, folding, then fractions. Each level is a few short rounds.
const DENS := [2, 3, 4, 5, 6, 8]
const ONE := {2: "half", 3: "third", 4: "fourth", 5: "fifth", 6: "sixth", 8: "eighth"}
const SIDES := {circle = 0, oval = 0, triangle = 3, right = 3, lean = 3, square = 4, rectangle = 4, rhombus = 4, trapezoid = 4, pentagon = 5, hexagon = 6}
## The drawn shape, and what it is called.
const CALLED := {right = "triangle", lean = "triangle"}
const LIST := [
	[["share", {n = [2], food = 1}], ["share", {n = [2, 4], food = 2}]],
	[["share", {n = [3], food = 1}], ["share", {n = [4], food = 2}]],
	[["fair", {n = [2]}], ["fair", {n = [3]}], ["fair", {n = [4]}]],
	[["share", {n = [2, 3], name = true}], ["share", {n = [4], name = true}]],
	[["fair", {n = [4, 6]}], ["share", {n = [5, 6], name = true}], ["fair", {n = [5, 6]}]],
	[["fair", {n = [3, 4]}], ["share", {n = [3, 4], name = true}], ["fair", {n = [6]}], ["share", {n = [5, 6], name = true}]],
	[["find", {want = ["circle"]}], ["find", {want = ["triangle"]}], ["find", {want = ["square"]}]],
	[["find", {want = ["rectangle"]}], ["find", {want = ["triangle"], turn = true}], ["find", {want = ["hexagon", "pentagon"], turn = true}]],
	[["fill", {hard = 0}], ["fill", {hard = 0}]],
	[["find", {sides = [3]}], ["find", {sides = [4]}], ["find", {sides = [5, 6]}]],
	[["fill", {hard = 1}], ["fill", {hard = 1}]],
	[["find", {sides = [4], turn = true}], ["fill", {hard = 2}], ["find", {want = ["rhombus", "trapezoid"], turn = true}]],
	[["fold", {n = 1}], ["fold", {n = 2}]],
	[["line", {hard = 0}], ["line", {hard = 0}], ["line", {hard = 1}]],
	[["fold", {n = 2}], ["fold", {n = 3}]],
	[["mirror", {}], ["mirror", {}], ["mirror", {}]],
	[["line", {hard = 1}], ["mirror", {}], ["fold", {n = 3}]],
	[["mirror", {}], ["line", {hard = 1}], ["fold", {n = 3}], ["mirror", {}]],
	[["name", {unit = true, d = [2, 3, 4]}], ["name", {d = [3, 4]}], ["name", {d = [4, 5, 6]}]],
	[["color", {d = [3, 4]}], ["color", {d = [4, 5, 6]}], ["color", {d = [5, 6, 8]}]],
	[["name", {d = [3, 4]}], ["name", {d = [4, 5]}], ["name", {d = [5, 6]}], ["name", {d = [6, 8]}]],
	[["compare", {same = true}], ["compare", {}], ["compare", {same = true}], ["compare", {}]],
	[["color", {d = [2], parts = [4, 6, 8]}], ["color", {d = [3], parts = [6]}], ["color", {d = [4], parts = [8]}]],
	[["name", {d = [4, 6]}], ["compare", {}], ["color", {d = [4], parts = [8]}], ["compare", {same = true}], ["name", {d = [5, 8]}]],
	[["add", {d = [4, 5]}], ["add", {d = [5, 6]}], ["add", {d = [6, 8]}]],
	[["sub", {d = [4, 5]}], ["sub", {d = [5, 6]}], ["sub", {d = [6, 8]}]],
	[["add", {d = [5, 6, 8]}], ["sub", {d = [5, 6, 8]}], ["add", {d = [3, 5, 6, 8], whole = true}], ["sub", {d = [6, 8]}]],
	[["sizes", {}], ["sizes", {}], ["sizes", {}], ["sizes", {}]],
	[["sizes", {tie = true}], ["sizes", {tie = true}], ["sizes", {tie = true}], ["sizes", {tie = true}]],
	[["add", {d = [6, 8]}], ["sizes", {tie = true}], ["sub", {d = [6, 8]}], ["add", {d = [5, 6, 8], whole = true}], ["sizes", {}]],
]
## Different numbers, exactly the same size.
const TWINS := [[[1, 2], [2, 4]], [[1, 2], [3, 6]], [[1, 2], [4, 8]], [[2, 3], [4, 6]], [[3, 4], [6, 8]], [[1, 3], [2, 6]], [[2, 4], [4, 8]], [[2, 4], [3, 6]]]
## Pictures made of shapes, on a 100 by 100 sheet: shape, middle, size, turn in degrees, color.
const PICTURES := {
	house = {hard = 0, eyes = [50, 60, 11], bits = [["square", 50, 66, 52, 52, 0, "e07a2f"], ["triangle", 50, 24, 68, 32, 0, "c4472d"], ["rectangle", 50, 81, 16, 22, 0, "7a3e5d"]]},
	cone = {hard = 0, eyes = [50, 36, 9], bits = [["triangle", 50, 72, 40, 52, 180, "d9a441"], ["half", 50, 34, 54, 26, 0, "e4848e"], ["circle", 50, 14, 17, 17, 0, "c4472d"]]},
	tree = {hard = 0, eyes = [50, 60, 9], bits = [["rectangle", 50, 90, 14, 18, 0, "6f4526"], ["triangle", 50, 63, 70, 36, 0, "3f6b4c"], ["triangle", 50, 38, 54, 32, 0, "5d8a50"], ["triangle", 50, 16, 36, 26, 0, "7c9a4b"]]},
	truck = {hard = 0, eyes = [84, 52, 6], bits = [["rectangle", 36, 48, 64, 40, 0, "2a7f7a"], ["square", 83, 56, 26, 26, 0, "c4472d"], ["circle", 24, 76, 20, 20, 0, "3a3532"], ["circle", 78, 76, 20, 20, 0, "3a3532"]]},
	boat = {hard = 1, eyes = [50, 80, 10], bits = [["hull", 50, 81, 84, 24, 0, "c4472d"], ["right", 68, 41, 34, 52, 0, "fbf3e0"], ["rectangle", 47, 40, 6, 58, 0, "6f4526"], ["circle", 20, 20, 20, 20, 0, "e9b23b"]]},
	robot = {hard = 1, eyes = [50, 25, 9], bits = [["square", 50, 24, 34, 34, 0, "8aa29a"], ["rectangle", 50, 63, 44, 40, 0, "2f5d8a"], ["square", 38, 92, 15, 15, 0, "44505e"], ["square", 62, 92, 15, 15, 0, "44505e"], ["triangle", 50, 3, 16, 12, 0, "c4472d"]]},
	rocket = {hard = 1, eyes = [50, 40, 7], bits = [["rectangle", 50, 52, 32, 48, 0, "fbf3e0"], ["triangle", 50, 14, 32, 28, 0, "c4472d"], ["circle", 50, 60, 17, 17, 0, "2f5d8a"], ["right", 75, 68, 18, 26, 0, "c4472d"], ["triangle", 50, 88, 20, 22, 180, "e9b23b"]]},
	fish = {hard = 1, eyes = [70, 44, 0], bits = [["hexagon", 58, 50, 62, 52, 0, "e07a2f"], ["triangle", 17, 50, 44, 26, 90, "c4472d"], ["triangle", 56, 17, 26, 18, 0, "c4472d"], ["circle", 90, 14, 11, 11, 0, "a9d3c4"]]},
	gift = {hard = 2, eyes = [50, 66, 12], bits = [["right", 50, 66, 58, 58, 0, "2a7f7a"], ["right", 50, 66, 58, 58, 180, "57a69a"], ["triangle", 34, 24, 24, 28, 90, "c4472d"], ["triangle", 66, 24, 24, 28, -90, "c4472d"]]},
	gem = {hard = 2, eyes = [50, 50, 13], bits = [["triangle", 50, 67.32, 40, 34.64, 0, "2f5d8a"], ["triangle", 70, 67.32, 40, 34.64, 180, "2a7f7a"], ["triangle", 70, 32.68, 40, 34.64, 0, "7a3e5d"], ["triangle", 50, 32.68, 40, 34.64, 180, "b0476a"], ["triangle", 30, 32.68, 40, 34.64, 0, "e07a2f"], ["triangle", 30, 67.32, 40, 34.64, 180, "e9b23b"]]}}
## Shape, size, where the line goes through, its angle. The first list folds to match and the second does not.
const FOLDS := {
	yes = [["triangle", 200, 180, 0, 0, 90], ["square", 180, 180, 0, 0, 45], ["square", 180, 180, 0, 0, 90], ["rectangle", 220, 130, 0, 0, 90], ["rectangle", 220, 130, 0, 0, 0], ["heart", 210, 210, 0, 0, 90], ["hexagon", 210, 182, 0, 0, 90],
		["rhombus", 150, 210, 0, 0, 90], ["butterfly", 220, 210, 0, 0, 90], ["half", 210, 110, 0, 0, 90], ["trapezoid", 210, 140, 0, 0, 90], ["circle", 190, 190, 0, 0, 30], ["star", 220, 220, 0, 0, 90], ["bell", 210, 210, 0, 0, 90]],
	easy = [["square", 180, 180, 0.24, 0, 90], ["triangle", 200, 180, 0, 0.1, 0], ["heart", 210, 210, 0, 0, 0], ["trapezoid", 210, 140, 0, 0, 0], ["circle", 190, 190, 0, 0.26, 0], ["bell", 210, 210, 0, 0, 0], ["triangle", 200, 180, 0.2, 0, 90], ["star", 220, 220, 0, 0, 0]],
	tricky = [["rectangle", 220, 130, 0, 0, 30.58], ["para", 230, 130, 0, 0, 90], ["para", 230, 130, 0, 0, 0], ["right", 190, 180, 0, 0, 90], ["rectangle", 220, 130, 0.18, 0, 90], ["trapezoid", 210, 140, 0, 0, 34], ["lean", 200, 180, 0, 0, 90]]}

static func name_of(k: String) -> String:
	return CALLED.get(k, k)

static func one(r: RandomNumberGenerator, a: Array) -> Variant:
	return a[r.randi() % a.size()]

static func mix(r: RandomNumberGenerator, a: Array) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b

static func make(level: int, salt := 0) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("frac-%d-%d" % [level, salt])
	var rounds: Array = []
	for q in LIST[level - 1]:
		var made := {}
		# Not the same thing twice in one level
		for attempt in 40:
			made = round_for(q[0], q[1], r)
			if rounds.all(func(o): return o.key != made.key): break
		rounds.append(made)
	return {rounds = rounds}

static func round_for(kind: String, o: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var q := {kind = kind, key = "", line = ""}
	match kind:
		"share":
			q.n = one(r, o.n)
			q.food = one(r, {1: ["pizza", "pie"], 2: ["choc", "cake"], 0: ["pizza", "pie", "choc", "cake"]}[o.get("food", 0)])
			q.name = o.has("name")
			q.friends = mix(r, ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]).slice(0, q.n)
			q.line = "share_%d" % q.n
			q.key = "share %d" % q.n
		"fair":
			q.n = one(r, o.n)
			q.food = one(r, ["pizza", "pie", "choc", "cake"])
			var cards: Array = [even(q.n), uneven(q.n, r), uneven(q.n, r)]
			var order := mix(r, [0, 1, 2])
			q.cards = order.map(func(i): return cards[i])
			q.right = order.find(0)
			q.line = "fairq"
			q.key = "fair %s %d" % [q.food, q.n]
		"find": find_round(q, o, r)
		"fill":
			var names: Array = PICTURES.keys().filter(func(k): return PICTURES[k].hard == o.hard)
			q.picture = one(r, names)
			var bits: Array = PICTURES[q.picture].bits
			q.tray = []
			for b in bits: q.tray.append([b[0], b[3], b[4], b[5], b[6]])
			var extra: Array = [["circle", 30, 30, 0, "57a69a"], ["pentagon", 34, 34, 0, "b98147"], ["square", 30, 30, 0, "b0476a"], ["triangle", 36, 32, 0, "4a4e8a"], ["half", 40, 20, 0, "8a5a3a"], ["hexagon", 36, 31, 0, "4e7f4b"]]
			extra = mix(r, extra.filter(func(e): return bits.all(func(b): return b[0] != e[0])))
			q.tray.append_array(extra.slice(0, 1 + o.hard))
			q.tray = mix(r, q.tray)
			q.line = "fillgo"
			q.key = "fill " + q.picture
		"fold":
			q.n = o.n
			q.parts = 1 << int(o.n)
			q.answers = {2: [2, 3, 4], 4: [3, 4, 5], 8: [4, 6, 8]}[q.parts]
			if r.randf() < 0.5 and q.parts == 4: q.answers = [2, 4, 8]
			q.right = q.answers.find(q.parts)
			q.down = r.randf() < 0.5
			q.tint = one(r, ["e07a2f", "57a69a", "b0476a", "e9b23b", "5d8a50"])
			q.line = "foldgo"
			q.key = "fold %d" % o.n
		"line":
			var bad: Array = FOLDS.easy if o.hard == 0 else FOLDS.tricky
			var good: Array = one(r, FOLDS.yes)
			var wrong: Array = mix(r, bad if o.hard == 0 else bad + FOLDS.easy.slice(0, 3)).slice(0, 2)
			var order := mix(r, [0, 1, 2])
			q.cards = order.map(func(i): return ([good] + wrong)[i])
			q.right = order.find(0)
			q.line = "lineq"
			q.key = "line " + str(good)
		"mirror":
			var names := mix(r, Geo.HALVES.keys())
			q.shape = names[0]
			var order := mix(r, [0, 1, 2])
			q.cards = order.map(func(i): return [[names[0], true], [names[0], false], [names[1], true]][i])
			q.right = order.find(0)
			q.line = "openask"
			q.key = "mirror " + q.shape
		"name":
			q.b = one(r, o.d)
			q.a = 1 if o.has("unit") else r.randi_range(1 if q.b == 3 else 2, q.b - 1)
			q.food = one(r, ["circle", "bar"])
			q.answers = fractions_near(q.a, q.b, r)
			q.right = q.answers.find([q.a, q.b])
			q.from = r.randi_range(0, q.b - 1)
			q.line = "nameq"
			q.key = "name %d/%d" % [q.a, q.b]
		"color":
			q.b = one(r, o.d)
			q.parts = one(r, o.parts) if o.has("parts") else q.b
			q.a = 1 if q.b == 2 else r.randi_range(2, q.b - 1)
			if o.has("parts"): while q.parts % int(q.b) != 0: q.b = one(r, o.d)
			q.food = one(r, ["circle", "bar"])
			q.line = "color_%d_%d" % [q.a, q.b]
			q.key = "color %d/%d of %d" % [q.a, q.b, q.parts]
		"add", "sub":
			# The bottoms always match and the tops never do
			q.b = one(r, o.d)
			for attempt in 200:
				q.a = r.randi_range(1, q.b - 1)
				q.c = r.randi_range(1, q.b - 1)
				var n: int = q.a + q.c if kind == "add" else q.a - q.c
				if q.a == q.c or n < 1: continue
				if kind == "add" and (n != q.b if o.has("whole") else n >= q.b): continue
				# Mostly answers with more than 1 on top
				if kind == "sub" and n == 1 and q.b > 3 and r.randf() < 0.85: continue
				if q.a == 1 and q.b > 4 and r.randf() < 0.6: continue
				q.n = n
				break
			q.answers = sum_answers(q, r)
			q.right = q.answers.find([q.n, q.b])
			q.food = one(r, ["circle", "bar"])
			q.lines = ["fw_%d_%d" % [q.a, q.b], ("fp_%d_%d" if kind == "add" else "fm_%d_%d") % [q.c, q.b]]
			q.line = q.lines[0]
			q.key = "%s %d %d %d" % [kind, q.a, q.c, q.b]
		"sizes":
			q.tie = o.has("tie")
			if q.tie and r.randf() < 0.4: q.cards = mix(r, one(r, TWINS))
			else:
				for attempt in 300:
					var pair := mix(r, DENS)
					q.cards = [[r.randi_range(1, pair[0] - 1), pair[0]], [r.randi_range(1, pair[1] - 1), pair[1]]]
					var tops := [q.cards[0][0], q.cards[1][0]]
					var gap := absf(float(tops[0]) / pair[0] - float(tops[1]) / pair[1])
					# Tops and bottoms both differ, and the difference can be seen
					if tops[0] != tops[1] and gap > 0.07 and (tops.min() > 1 or r.randf() < 0.25): break
			var cross: int = q.cards[0][0] * q.cards[1][1] - q.cards[1][0] * q.cards[0][1]
			q.right = 2 if cross == 0 else (0 if cross > 0 else 1)
			q.line = "cmptie" if q.tie else "cmpq"
			q.key = "sizes %s" % [q.cards]
		"compare":
			var x: Array
			var y: Array
			if o.has("same"):
				var b: int = one(r, [4, 5, 6, 8])
				x = [r.randi_range(1, b - 1), b]
				y = x
				while y == x: y = [r.randi_range(1, b - 1), b]
			else:
				# The same number of parts, but the parts are different sizes: 2/3 or 2/5
				var top := 1 if r.randf() < 0.2 else r.randi_range(2, 4)
				var pair := mix(r, DENS.filter(func(d): return d > top))
				x = [top, pair[0]]
				y = [top, pair[1]]
			q.cards = [x, y]
			q.right = 0 if x[0] * y[1] > y[0] * x[1] else 1
			q.blind = o.has("blind")
			q.same = x[1] == y[1]
			q.food = one(r, ["circle", "bar"])
			q.line = "cmpq"
			q.key = "compare %s" % [q.cards]
	return q

## The usual slips: adding the bottoms too, being one off, and doing the opposite.
static func sum_answers(q: Dictionary, r: RandomNumberGenerator) -> Array:
	var near: Array = [[q.n, q.b * 2]] if q.kind == "add" else [[q.a + q.c, q.b]] if q.a + q.c <= q.b else [[q.a, q.b]]
	near += mix(r, [[q.n + 1, q.b], [q.n - 1, q.b], [q.a, q.b], [q.c, q.b]]) + [[q.n, q.b + 1], [q.n, q.b + 2]]
	var out: Array = [[q.n, q.b]]
	for f in near:
		if out.size() == 3: break
		if f[0] < 1 or f[0] > f[1]: continue
		if out.all(func(o): return o[0] * f[1] != f[0] * o[1]): out.append(f)
	return mix(r, out)

static func even(n: int) -> Array:
	var w: Array = []
	w.resize(n)
	w.fill(1.0)
	return w

## Parts that are clearly not the same size: the biggest is at least twice the smallest.
static func uneven(n: int, r: RandomNumberGenerator) -> Array:
	var w: Array = []
	for i in n: w.append(r.randf_range(0.8, 1.5))
	var big := r.randi_range(0, n - 1)
	w[big] = r.randf_range(2.0, 2.6)
	w[(big + r.randi_range(1, n - 1)) % n] = r.randf_range(0.6, 0.8)
	return w

## The usual slips: colored over not colored, the parts that are left, and one part too many.
static func fractions_near(a: int, b: int, r: RandomNumberGenerator) -> Array:
	var near: Array = [[b - a, b], [a, b - 1], [a, b + 1], [a + 1, b], [a, b - a], [1, b]]
	var out: Array = [[a, b]]
	for q in mix(r, near):
		if out.size() == 3: break
		if q[0] < 1 or q[1] < 2 or q[0] >= q[1]: continue
		if out.all(func(o): return o[0] * q[1] != q[0] * o[1]): out.append(q)
	for q in [[2, 3], [3, 4], [2, 5], [1, 2], [1, 3], [1, 4]]:
		if out.size() < 3 and out.all(func(o): return o[0] * q[1] != q[0] * o[1]): out.append(q)
	return mix(r, out)

static func find_round(q: Dictionary, o: Dictionary, r: RandomNumberGenerator) -> void:
	var good: Array
	var bad: Array
	var all: Array = SIDES.keys()
	if o.has("sides"):
		q.sides = one(r, o.sides)
		good = all.filter(func(k): return SIDES[k] == q.sides)
		bad = all.filter(func(k): return SIDES[k] != q.sides)
		q.want = ""
		q.line = "side_%d" % q.sides
		q.key = "sides %d" % q.sides
	else:
		q.want = one(r, o.want)
		good = all.filter(func(k): return name_of(k) == q.want)
		bad = all.filter(func(k): return name_of(k) != q.want)
		# A square is also a rectangle and a rhombus, so it never sits in as a wrong answer for those
		var family: Array = {rectangle = ["square"], rhombus = ["square"], trapezoid = ["square", "rectangle", "rhombus"]}.get(q.want, [])
		bad = bad.filter(func(k): return not family.any(func(f): return str(f) == str(k)))
		if q.want == "circle": bad.append("half")
		q.line = "find_" + q.want
		q.key = "find " + q.want
	var many := r.randi_range(3, 4)
	var list: Array = []
	var g := mix(r, good)
	for i in many: list.append(g[i % g.size()])
	var b := mix(r, bad)
	for i in 8 - many: list.append(b[i % b.size()])
	list = mix(r, list)
	q.items = []
	for k in list:
		var s := r.randf_range(0.78, 1.0)
		var turn := 0.0
		if o.has("turn") or o.has("sides"): turn = r.randf_range(-1.2, 1.2) if k not in ["circle"] else 0.0
		elif k not in ["circle", "oval", "square"]: turn = r.randf_range(-0.12, 0.12)
		if k == "square" and absf(absf(turn) - PI / 4) < 0.25: turn = 0.2
		q.items.append({shape = k, size = size_of(k) * s, turn = turn, ok = good.has(k), tint = one(r, ["c4472d", "e9b23b", "2f5d8a", "4e7f4b", "b0476a", "e07a2f", "2a7f7a"])})

static func size_of(k: String) -> Vector2:
	return {circle = Vector2(118, 118), oval = Vector2(150, 88), square = Vector2(110, 110), rectangle = Vector2(150, 82), rhombus = Vector2(100, 146), trapezoid = Vector2(150, 96), triangle = Vector2(128, 114), right = Vector2(118, 118), lean = Vector2(136, 108),
		pentagon = Vector2(134, 134), hexagon = Vector2(136, 118), half = Vector2(144, 74)}[k]
