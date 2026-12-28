class_name TimesKit
## Times table recipes: egg baskets, carrot rows, frog hops, then the facts themselves.
## a is how many groups, rows or hops. b is how many are in each one.
const LIST := [
	{kind = "groups", a = [2, 3], b = [2, 4]},
	{kind = "groups", a = [2, 4], b = [3, 4]},
	{kind = "groups", a = [3, 4], b = [2, 4]},
	{kind = "groups", a = [2, 6], b = [5]},
	{kind = "groups", a = [3, 5], b = [3, 5]},
	{kind = "groups", a = [4, 6], b = [3, 6]},
	{kind = "array", a = [2, 3], b = [2, 4], ask = "both"},
	{kind = "array", a = [3, 4], b = [3, 5], ask = "both"},
	{kind = "array", a = [2, 3], b = [3, 5], ask = "rows"},
	{kind = "array", a = [3, 5], b = [2, 6], ask = "rows"},
	{kind = "array", a = [2, 4], b = [3, 6], ask = "any"},
	{kind = "array", a = [4, 6], b = [4, 6], ask = "any"},
	{kind = "hops", a = [2, 4], b = [2, 3], cards = 2},
	{kind = "hops", a = [2, 5], b = [5], cards = 2},
	{kind = "hops", a = [3, 5], b = [3, 4], cards = 3},
	{kind = "hops", a = [3, 6], b = [10], cards = 3},
	{kind = "hops", a = [3, 6], b = [2, 6], cards = 3},
	{kind = "hops", a = [4, 6], b = [3, 6], cards = 3},
	{kind = "facts", a = [2, 3], b = [2, 4], rounds = 3},
	{kind = "facts", a = [2, 5], b = [5, 10], rounds = 4},
	{kind = "facts", a = [2, 4], b = [2, 4], rounds = 4},
	{kind = "facts", a = [3, 5], b = [3, 5], rounds = 4},
	{kind = "facts", a = [2, 6], b = [2, 6], rounds = 5},
	{kind = "facts", a = [3, 6], b = [3, 6], rounds = 6},
]

static func fact(a: int, b: int) -> String:
	return "%d\u00d7%d" % [a, b]

static func ones(r: Array) -> Array:
	var out: Array = []
	for v in [2, 3, 4, 5, 6, 10]:
		if r.size() == 1 and v == r[0] or r.size() == 2 and (v == r[0] or v == r[1] or v > r[0] and v < r[1] and v != 10): out.append(v)
	return out

static func make(level: int, salt := 0, shaky := {}) -> Dictionary:
	var r: Dictionary = LIST[level - 1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("times-%d-%d" % [level, salt])
	var all: Array = []
	var weak: Array = []
	for a in ones(r.a):
		for b in ones(r.b):
			all.append([a, b])
			if shaky.has(fact(a, b)): weak.append([a, b])
	var from: Array = weak if not weak.is_empty() and rng.randf() < 0.7 else all
	var q: Array = from[rng.randi() % from.size()]
	var p := {kind = r.kind, a = q[0], b = q[1], n = q[0] * q[1], ask = r.get("ask", ""), cards = [], rounds = []}
	if r.kind == "hops":
		var c: Array = [p.b]
		# Other sizes should miss the target, so the choice matters
		var bad: Array = [2, 3, 4, 5, 6, 10].filter(func(v): return p.n % v != 0 and v < p.n)
		if bad.is_empty(): bad = [7]
		while c.size() < mini(r.cards, bad.size() + 1):
			var v: int = bad[rng.randi() % bad.size()]
			if not c.has(v): c.append(v)
		c.sort()
		p.cards = c
	if r.kind == "facts":
		var last: Array = []
		for i in int(r.rounds):
			# A fact comes once in a level, as long as there are others
			var left := func(l: Array) -> Array: return l.filter(func(x): return not x in p.rounds)
			var pool: Array = left.call(weak) if rng.randf() < 0.5 else []
			if pool.is_empty(): pool = left.call(all)
			if pool.is_empty(): pool = all.filter(func(x): return x != last)
			var f: Array = pool[rng.randi() % pool.size()]
			p.rounds.append(f)
			last = f
		p.a = p.rounds[0][0]
		p.b = p.rounds[0][1]
		p.n = p.a * p.b
	return p

## Three answers. The usual slips are one group too many or too few, and adding instead of multiplying.
static func choices(a: int, b: int, rng: RandomNumberGenerator) -> Array:
	var n := a * b
	var near: Array = [n - b, n + b, a + b, n - 1, n + 1, n + a]
	var out: Array = [n]
	for t in 80:
		var v: int = near[rng.randi() % near.size()]
		if out.size() < 3 and v > 0 and not out.has(v): out.append(v)
	out.sort()
	return out
