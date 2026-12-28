class_name MeasKit
## Measuring recipes, all in inches, feet, ounces, pounds, cups and degrees Fahrenheit.
## Lengths first, then weight, then how much things hold, then weather, graphs and a mix of everything.
const LIST := [
	[["longer", {}], ["longer", {}], ["longer", {small = true}]],
	[["tile", {top = 6}], ["tile", {top = 9}]],
	[["read", {top = 6}], ["read", {top = 9}], ["read", {top = 11}]],
	[["lineup", {top = 7}], ["lineup", {top = 9}], ["read", {top = 11}]],
	[["cut", {top = 6}], ["cut", {top = 9}], ["cut", {top = 12}]],
	[["lineup", {top = 9}], ["read", {top = 7, from = true}], ["cut", {top = 12}], ["read", {top = 7, from = true}]],
	[["heavier", {}], ["heavier", {}], ["heavier", {light = true}]],
	[["weigh", {top = 5, sizes = [1]}], ["weigh", {top = 8, sizes = [1, 2]}]],
	[["dial", {top = 10}], ["dial", {top = 10}], ["dial", {top = 20}]],
	[["weigh", {top = 12, sizes = [1, 2, 5]}], ["weigh", {top = 20, sizes = [1, 5, 10]}]],
	[["best", {of = ["berry", "mallow", "bread"]}], ["best", {of = ["bread", "cat", "berry", "bowl"]}], ["best", {of = ["elephant", "bowl", "cat", "mallow"]}]],
	[["heavier", {}], ["dial", {oz = true}], ["weigh", {top = 15, sizes = [1, 2, 5]}], ["dial", {top = 20}]],
	[["more", {}], ["more", {}], ["more", {least = true}]],
	[["pour", {top = 4}], ["pour", {top = 6}], ["pour", {top = 8}]],
	[["level", {top = 5}], ["level", {top = 8}], ["level", {top = 8}]],
	[["trade", {of = ["cp"]}], ["trade", {of = ["pq"]}], ["trade", {of = ["cq", "qg"]}]],
	[["pour", {top = 4, half = true}], ["level", {top = 4, half = true}], ["pour", {top = 4, half = true}]],
	[["more", {}], ["trade", {of = ["qg", "cq"]}], ["level", {top = 4, half = true}], ["pour", {top = 8}]],
	[["tool", {}], ["tool", {}], ["tool", {}], ["tool", {}]],
	[["feet", {top = 5}], ["feet", {top = 8}], ["read", {top = 9, half = true}]],
	[["temp", {step = 10}], ["wear", {}], ["set", {}], ["temp", {step = 5}]],
	[["graph", {ask = "count"}], ["graph", {ask = "most"}], ["graph", {ask = "more"}]],
	[["best", {of = ["pencil", "croc", "crayon", "door", "car"]}], ["best", {of = ["tub", "milk", "mug"]}], ["best", {of = ["snowday", "beach"]}], ["best", {of = ["elephant", "bread", "cat"]}]],
	[["read", {top = 9, half = true}], ["dial", {top = 20}], ["graph", {ask = "more"}], ["temp", {step = 5}], ["trade", {of = ["cp", "pq", "cq", "qg"]}]],
]
## Long things: the shortest and longest they get, in inches.
const LONG := {pencil = [3, 8], crayon = [2, 5], worm = [2, 7], fish = [5, 12], spoon = [5, 9], brush = [5, 8], feather = [3, 11]}
const FEET := {croc = [4, 10], canoe = [6, 10], board = [2, 8]}
## Real weights, in pounds. Size on the screen says nothing about weight, and that is the point.
const POUNDS := {feather = 0.01, mallow = 0.02, berry = 0.06, bread = 1.0, book = 3.0, brick = 5.0, cat = 10.0, pumpkin = 12.0, melon = 20.0, truck = 5000.0, elephant = 10000.0}
## Sensible whole pounds for the scales.
const SCALE := {bread = [1, 2], book = [2, 4], brick = [4, 6], cat = [7, 12], pumpkin = [5, 18], melon = [8, 20], bowl = [8, 16], rock = [3, 20]}
const OUNCES := {berry = [1, 2], mallow = [1, 2], book = [8, 15], bread = [10, 16], rock = [4, 16]}
const VESSELS := ["cup", "pint", "quart", "gallon"]
const TRADE := {cp = ["cup", "pint", 2], pq = ["pint", "quart", 2], qg = ["quart", "gallon", 4], cq = ["cup", "quart", 4]}
const TOOLS := {long = "ruler", heavy = "scale", hold = "cup", hot = "thermo"}
const TOOL_WORDS := {long = "How long is it?", heavy = "How heavy is it?", hold = "How much does it hold?", hot = "How hot is it?"}
## Picture, the sensible answer, the silly one.
const BEST := {pencil = ["long_pencil", "7 inches", "7 feet"], croc = ["long_croc", "12 feet", "12 inches"], crayon = ["long_crayon", "3 inches", "3 feet"], door = ["door", "7 feet", "7 inches"], car = ["w_truck", "15 feet", "15 inches"],
	berry = ["w_berry", "1 ounce", "1 pound"], bread = ["w_bread", "1 pound", "1 ounce"], cat = ["w_cat", "10 pounds", "10 ounces"], elephant = ["w_elephant", "5 tons", "5 pounds"], bowl = ["w_bowl", "12 pounds", "12 ounces"], mallow = ["w_mallow", "Under 1 ounce", "1 pound"],
	tub = ["tub", "40 gallons", "40 cups"], milk = ["gallon", "1 gallon", "1 cup"], mug = ["cup", "1 cup", "1 gallon"], snowday = ["sticker_snowman", "25\u00b0F", "85\u00b0F"], beach = ["sticker_sun", "85\u00b0F", "25\u00b0F"]}
const GRAPH := {apple = "apples", fish = "fish", star = "stars", flower = "flowers", frog = "frogs", kite = "kites"}

static func make(level: int, salt := 0) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("meas-%d-%d" % [level, salt])
	var rounds: Array = []
	for q in LIST[level - 1]:
		var made := {}
		for attempt in 60:
			made = round_for(q[0], q[1], r)
			if rounds.all(func(o): return o.key != made.key): break
		rounds.append(made)
	# Trading cups has only a few questions, so at least they come in another order
	if level == 16: rounds = FracKit.mix(r, rounds)
	return {rounds = rounds}

static func one(r: RandomNumberGenerator, a: Array) -> Variant:
	return a[r.randi() % a.size()]

## Three whole numbers in order, with the usual slip in there when there is one.
static func near(n: int, lo: int, hi: int, r: RandomNumberGenerator, step := 1, trap := -1) -> Array:
	var out: Array = [n]
	if trap >= lo and trap <= hi and trap != n: out.append(trap)
	for v in FracKit.mix(r, [n - step, n + step, n + step * 2, n - step * 2]) + [n + step * 3, n - step * 3, n + step * 4]:
		if out.size() < 3 and v >= lo and v <= hi and not out.has(v): out.append(v)
	out.sort()
	return out

## Lengths and cups may come in halves, so they are kept as a count of halves: 9 is 4 and a half.
static func halves(n: int) -> String:
	return str(n / 2) if n % 2 == 0 else (("%d " % (n / 2) if n > 1 else "") + "1/2")

static func round_for(kind: String, o: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var q := {kind = kind, key = "", line = "", unit = "", answers = [], right = 0}
	match kind:
		"longer":
			# Everyday sizes: crayons are short and fish can be long
			q.cards = FracKit.mix(r, [[one(r, ["crayon", "worm"]), r.randi_range(3, 4)], [one(r, ["spoon", "brush", "pencil"]), r.randi_range(6, 7)], [one(r, ["fish", "feather"]), r.randi_range(9, 11)]])
			var sizes: Array = q.cards.map(func(c): return c[1])
			var names: Array = q.cards.map(func(c): return c[0])
			q.small = o.has("small") or r.randf() < 0.3
			q.right = sizes.find(sizes.min() if q.small else sizes.max())
			# They do not start at the same place, so the whole length has to be looked at
			q.push = [0.0, r.randf_range(0.0, 0.12), r.randf_range(0.0, 0.2)]
			q.line = "shortest" if q.small else "longest"
			q.key = "longer %s %s" % [names, q.small]
		"tile":
			long_thing(q, LONG, 3, o.top, r)
			q.line = "tileq"
			q.key = "tile %d" % q.n
		"feet":
			long_thing(q, FEET, 2, o.top, r)
			q.line = "feetq"
			q.key = "feet %d" % q.n
		"read":
			long_thing(q, LONG, 2, o.top, r)
			q.from = r.randi_range(1, 12 - q.n if q.n > 9 else 3) if o.has("from") else 0
			q.h = q.n * 2
			if o.has("half"): q.h -= 1
			if o.has("half"): q.answers = FracKit.mix(r, [q.h, q.h - 1, q.h + 1])
			else: q.answers = near(q.n, 1, 12, r, 1, q.from + q.n if q.from else -1).map(func(v): return v * 2)
			q.answers.sort()
			q.right = q.answers.find(q.h)
			q.unit = "in"
			q.line = "howlong"
			q.key = "read %d %d" % [q.h, q.from]
		"lineup":
			long_thing(q, LONG, 3, o.top, r)
			q.start = [-2.0, -1.5, -1.0, 1.0, 1.5, 2.0][r.randi() % 6]
			q.h = q.n * 2
			q.answers = near(q.n, 1, 12, r).map(func(v): return v * 2)
			q.right = q.answers.find(q.h)
			q.unit = "in"
			q.line = "lineup"
			q.key = "lineup %d" % q.n
		"cut":
			q.n = r.randi_range(2, o.top)
			q.tint = ["c4472d", "2a7f7a", "b0476a", "e07a2f"][r.randi() % 4]
			q.line = "cutr_%d" % q.n
			q.key = q.line
		"heavier":
			var names: Array = POUNDS.keys()
			var a: String = names[r.randi() % names.size()]
			var b := a
			while maxf(POUNDS[a], POUNDS[b]) < minf(POUNDS[a], POUNDS[b]) * 4: b = names[r.randi() % names.size()]
			q.cards = [a, b]
			q.light = o.has("light") or r.randf() < 0.25
			q.right = 0 if (POUNDS[a] > POUNDS[b]) != q.light else 1
			q.line = "lighterq" if q.light else "heavierq"
			q.key = "heavier %s %s" % [a, b]
		"weigh":
			weight_for(q, SCALE, 3 if o.sizes.size() > 1 else 2, o.top, r)
			q.sizes = o.sizes
			q.unit = "lb"
			q.line = "weighq"
			q.key = "weigh %d" % q.n
		"dial":
			q.unit = "oz" if o.has("oz") else "lb"
			q.top = 16 if o.has("oz") else o.top
			weight_for(q, OUNCES if o.has("oz") else SCALE, 1, q.top, r)
			q.answers = near(q.n, 1, q.top, r)
			q.right = q.answers.find(q.n)
			q.line = "dialoz" if o.has("oz") else "dialq"
			q.key = "dial %d %s" % [q.n, q.unit]
		"best":
			q.of = o.of[r.randi() % o.of.size()]
			var b: Array = BEST[q.of]
			q.right = r.randi() % 2
			q.cards = [b[1], b[2]] if q.right == 0 else [b[2], b[1]]
			q.pic = b[0]
			q.line = "best_" + q.of
			q.key = q.line
		"more":
			q.cards = FracKit.mix(r, VESSELS).slice(0, 3)
			q.least = o.has("least") or r.randf() < 0.3
			var size: Array = q.cards.map(func(k): return VESSELS.find(k))
			q.right = size.find(size.min() if q.least else size.max())
			q.line = "holdless" if q.least else "holdmore"
			q.key = "more %s %s" % [q.cards, q.least]
		"pour", "level":
			q.top = o.top
			q.half = o.has("half")
			q.h = r.randi_range(0, o.top - 1) * 2 + 1 if q.half else r.randi_range(1, o.top) * 2
			q.unit = "cups"
			if kind == "pour": q.line = ("pourh_%d" % q.h) if q.half else ("pour_%d" % (q.h / 2))
			else:
				q.answers = near(q.h, 1, o.top * 2, r) if q.half else near(q.h / 2, 1, o.top, r).map(func(v): return v * 2)
				q.right = q.answers.find(q.h)
				q.line = "levelq"
			q.key = "%s %d" % [kind, q.h]
		"trade":
			q.of = o.of[r.randi() % o.of.size()]
			q.n = TRADE[q.of][2]
			q.answers = near(q.n, 2, 6, r, 1, 4 if q.n == 2 else 2)
			q.right = q.answers.find(q.n)
			q.line = "trade_" + q.of
			q.key = q.line
		"tool":
			q.ask = TOOLS.keys()[r.randi() % 4]
			var names := FracKit.mix(r, TOOLS.values().filter(func(t): return t != TOOLS[q.ask])).slice(0, 2)
			names.append(TOOLS[q.ask])
			q.cards = FracKit.mix(r, names)
			q.right = q.cards.find(TOOLS[q.ask])
			q.line = "tool_" + q.ask
			q.key = q.line
		"temp":
			q.n = r.randi_range(1, 10) * 10 if o.step == 10 else r.randi_range(1, 9) * 10 + 5
			q.answers = near(q.n, 0, 100, r, o.step if o.step == 10 else 5)
			q.right = q.answers.find(q.n)
			q.unit = "\u00b0F"
			q.line = "tempq"
			q.key = "temp %d" % q.n
		"set":
			q.n = r.randi_range(2, 10) * 10
			q.line = "set_%d" % q.n
			q.key = q.line
		"wear":
			var cold := r.randf() < 0.5
			q.n = r.randi_range(2, 6) * 5 if cold else r.randi_range(17, 20) * 5
			q.cards = FracKit.mix(r, ["hat_beanie", "face_shades"])
			q.right = q.cards.find("hat_beanie" if cold else "face_shades")
			q.line = "wearq"
			q.key = "wear %s" % cold
		"graph":
			var names := FracKit.mix(r, GRAPH.keys()).slice(0, 4)
			var many := FracKit.mix(r, range(1, 9)).slice(0, 4)
			q.items = names
			q.counts = many
			q.ask = o.ask
			q.bars = r.randf() < 0.5
			var a := r.randi() % 4
			var b := (a + r.randi_range(1, 3)) % 4
			match o.ask:
				"count":
					q.answers = near(many[a], 1, 9, r)
					q.right = q.answers.find(many[a])
					q.lines = ["gc_" + names[a]]
					q.words = "How many %s?" % GRAPH[names[a]]
				"more":
					if many[a] < many[b]:
						var t := a
						a = b
						b = t
					q.answers = near(many[a] - many[b], 1, 9, r, 1, many[a])
					q.right = q.answers.find(many[a] - many[b])
					q.lines = ["gm_" + names[a], "gt_" + names[b]]
					q.words = "How many more %s than %s?" % [GRAPH[names[a]], GRAPH[names[b]]]
				_:
					q.least = r.randf() < 0.4
					q.answers = names
					q.right = many.find(many.min() if q.least else many.max())
					q.lines = ["gleast" if q.least else "gmost"]
					q.words = "Which has the fewest?" if q.least else "Which has the most?"
			q.line = q.lines[0]
			q.key = "graph %s %s" % [names, q.words]
	return q

static func long_thing(q: Dictionary, from: Dictionary, lo: int, hi: int, r: RandomNumberGenerator) -> void:
	for attempt in 100:
		q.pic = from.keys()[r.randi() % from.size()]
		var a: int = maxi(lo, from[q.pic][0])
		var b: int = mini(hi, from[q.pic][1])
		if a <= b:
			q.n = r.randi_range(a, b)
			return

static func weight_for(q: Dictionary, from: Dictionary, lo: int, hi: int, r: RandomNumberGenerator) -> void:
	for attempt in 100:
		q.pic = from.keys()[r.randi() % from.size()]
		var a: int = maxi(lo, from[q.pic][0])
		var b: int = mini(hi, from[q.pic][1])
		if a <= b:
			q.n = r.randi_range(a, b)
			return
