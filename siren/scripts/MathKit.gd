extends RefCounted
## Questions for the math rescues, with nothing drawn here. Every level practices one Common Core math standard from K to 2.
const TOP := 5
const LEVELS := {
	house = [["Numbers to 5", "K.CC.3"], ["Numbers to 10", "K.CC.3"], ["Numbers to 20", "K.CC.3"], ["Tens and ones", "1.NBT.2"], ["10 more, 10 less", "1.NBT.5"], ["Numbers to 1,000", "2.NBT.3"]],
	tank = [["Count to 5", "K.CC.4"], ["Make ten", "K.OA.4"], ["Two parts", "K.OA.3"], ["The missing number", "1.OA.8"], ["Add tens and ones", "1.NBT.4"], ["Hundreds and tens", "2.NBT.2"]],
	load = [["Count out 5", "K.CC.5"], ["Count out 10", "K.CC.5"], ["Ten and some more", "K.NBT.1"], ["Bags of ten", "1.NBT.2"], ["Fair shares", "2.OA.3"], ["Equal groups", "2.OA.4"]],
	crew = [["On and off to 5", "K.OA.1"], ["On and off to 10", "K.OA.2"], ["Riders to 20", "1.OA.6"], ["Three stops", "1.OA.2"], ["How many more?", "1.OA.1"], ["Two-step stories", "2.OA.1"]],
	ladder = [["What comes next?", "K.CC.2"], ["Count on", "1.OA.5"], ["Up and down", "1.OA.6"], ["Climb by tens", "1.NBT.6"], ["Tens, then ones", "2.MD.6"], ["How many feet?", "2.MD.4"]],
	clock = [["On the hour", "1.MD.3"], ["Half past", "1.MD.3"], ["Read the tower", "2.MD.7"], ["Every five minutes", "2.MD.7"], ["Morning or night", "2.MD.7"], ["Quarter past, quarter to", "2.MD.7"]]}

static func n(v: int) -> Array: return Kit.say_num(v)
static func mix(r: RandomNumberGenerator, a: Array) -> Array: return Kit.mix(r, a)

static func rounds(kind: String, l: int, salt: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d-%d" % [kind, l, salt])
	var out: Array = []
	for i in 3:
		var q := {}
		for attempt in 40:
			match kind:
				"house": q = _house(l, r)
				"tank": q = _tank(l, r)
				"load": q = _load(l, r, i)
				"crew": q = _crew(l, r, i)
				"ladder": q = _ladder(l, r, i)
				"clock": q = _clock(l, r)
			if out.all(func(o): return o.key != q.key): break
		q.std = LEVELS[kind][l][1]
		q.slips = 0
		out.append(q)
	return out

static func three(r: RandomNumberGenerator, right: int, bad: Array, lo := 0, sorted := true) -> Array:
	return Kit.answers(r, right, bad.filter(func(v): return v >= lo), 3, sorted)

static func _house(l: int, r: RandomNumberGenerator) -> Dictionary:
	var a := 0
	var clue: Array = []
	var words := ""
	var bad: Array = []
	match l:
		0, 1, 2:
			a = r.randi_range([1, 3, 11][l], [5, 10, 20][l])
			bad = mix(r, [a - 1, a + 1, a + 2, a - 2, a + 3]) if l < 2 else mix(r, [a - 10 if a < 20 else 2, a + 1, a - 1])
			words = "Find house %d" % a
			clue = ["mr_house_%d" % a]
		3:
			a = r.randi_range(2, 9) * 10 + r.randi_range(1, 9)
			if a % 11 == 0: a += 1 if a < 99 else -1
			bad = [a % 10 * 10 + a / 10, a + 10 if a < 90 else a - 10, a + 1 if a % 10 < 9 else a - 1]
			words = "%d tens and %d ones" % [a / 10, a % 10]
			clue = ["mk_find", "n_%d" % (a / 10), "mk_tensand", "n_%d" % (a % 10), "tr_ones"]
		4:
			var more := r.randf() < 0.6
			var b := r.randi_range(1, 8) * 10 + r.randi_range(1, 9) + (0 if more else 10)
			a = b + (10 if more else -10)
			bad = [b + (1 if more else -1), b - (10 if more else -10), b + (100 if more else 20)]
			words = "10 %s than %d" % ["more" if more else "less", b]
			clue = ["mk_find", "mk_tenmore" if more else "mk_tenless", "n_%d" % b]
		5:
			var d := mix(r, [1, 2, 3, 4, 5, 6, 7, 8, 9]).slice(0, 3)
			if r.randf() < 0.35: d[1 + r.randi() % 2] = 0
			a = d[0] * 100 + d[1] * 10 + d[2]
			bad = [d[0] * 100 + d[2] * 10 + d[1], d[2] * 100 + d[1] * 10 + d[0], a + 10, a + 100 if a < 900 else a - 100].filter(func(v): return v >= 100)
			words = Kit.parts(a)
			clue = ["mk_find"] + n(a)
	return {toy = "drive", key = str(a) + words, answer = a, choices = three(r, a, bad, 1, false), words = words, ask = clue, won = n(a)}

static func _tank(l: int, r: RandomNumberGenerator) -> Dictionary:
	var q := {toy = "tank", start = 0, top = 10, once = false, steps = []}
	match l:
		0:
			q.goal = r.randi_range(2, 5)
			q.top = 5
			q.steps = [1]
		1:
			q.start = r.randi_range(2, 9)
			q.goal = 10
		2:
			q.goal = r.randi_range(5, 10)
			var a := r.randi_range(1, q.goal - 1)
			if a * 2 == q.goal: a += 1 if a + 1 < q.goal else -1
			q.steps = [a, q.goal - a]
			for v in mix(r, range(1, q.goal)): if q.steps.size() < 4 and not q.steps.has(v): q.steps.append(v)
			q.steps.sort()
			q.each_once = true
		3:
			q.top = 20
			q.goal = r.randi_range(11, 20)
			q.start = r.randi_range(maxi(2, q.goal - 10), mini(q.goal - 2, 12))
		4:
			q.top = 100
			q.start = r.randi_range(1, 4) * 10 + r.randi_range(1, 5)
			q.goal = q.start + r.randi_range(1, 4) * 10 + r.randi_range(1, 4)
			q.steps = [1, 10]
		5:
			q.top = 1000
			q.start = r.randi_range(0, 3) * 100
			q.goal = q.start + r.randi_range(1, 4) * 100 + r.randi_range(1, 5) * 10
			q.steps = [10, 100]
	if q.steps.is_empty():
		var gap: int = q.goal - q.start
		q.once = true
		q.steps = three(r, gap, mix(r, [gap - 1, gap + 1, gap + 2, gap - 2]), 1)
	q.key = "%d-%d" % [q.start, q.goal]
	q.words = "Fill it to %s" % Kit_commas(q.goal) if q.start == 0 else "%d + ? = %d" % [q.start, q.goal]
	q.ask = (["mk_two"] if l == 2 else ["mk_fill"]) + n(q.goal) if q.start == 0 else ["mk_have"] + n(q.start) + ["mk_tofill"] + n(q.goal)
	q.won = n(q.goal)
	return q

static func Kit_commas(v: int) -> String:
	return "1,000" if v == 1000 else str(v)

static func _load(l: int, r: RandomNumberGenerator, i: int) -> Dictionary:
	var q := {toy = "rocks"}
	match l:
		0, 1, 2: q.goal = r.randi_range([2, 6, 11][l], [5, 10, 19][l])
		3:
			q.goal = r.randi_range(2, 5) * 10 + r.randi_range(1, 9)
			q.bags = true
		4:
			q.goal = r.randi_range(3, 8) * 2 - (1 if i == 1 or i == 2 and r.randf() < 0.5 else 0)
			return {toy = "share", key = str(q.goal), goal = q.goal, words = "Share %d fairly" % q.goal, ask = ["mk_share", "n_%d" % q.goal], won = ["n_%d" % q.goal, "mk_isodd" if q.goal % 2 else "mk_iseven"]}
		5:
			var g := r.randi_range(2, 4)
			var e := r.randi_range(2, 5)
			return {toy = "groups", key = "%dx%d" % [g, e], groups = g, each = e, goal = g * e, words = "Put %d in each truck" % e, ask = ["mr_trucks", "gr_%d_%d" % [g, e]], won = ["tm_%d_%d" % [g, e]]}
	q.key = str(q.goal)
	q.words = "Load %d rocks" % q.goal
	q.ask = ["mk_load", "n_%d" % q.goal]
	q.won = ["n_%d" % q.goal]
	return q

static func _crew(l: int, r: RandomNumberGenerator, i: int) -> Dictionary:
	var q := {toy = "crew", steps = []}
	match l:
		0, 1, 2:
			var top: int = [5, 10, 20][l]
			var off := (i + r.randi() % 2) % 2 == 0
			var a := r.randi_range([2, 4, 8][l], top - (0 if off else [1, 2, 3][l]))
			if off: a = maxi(a, [3, 5, 11][l])
			var b := r.randi_range([1, 1, 3][l], mini(a - 1, [3, 6, 9][l]) if off else mini(top - a, 9))
			q.start = a
			q.steps = [-b if off else b]
			q.act = l == 0      # the child moves the riders
		3:
			var p := mix(r, [1, 2, 3, 4, 5, 6, 7, 8, 9])
			q.start = p[0]
			q.steps = [10 - p[0] if r.randf() < 0.6 and p[0] != 5 else p[1], p[2]]
			if q.start + q.steps[0] + q.steps[1] > 20: q.steps[1] = 2
		4:
			var small := r.randi_range(2, 9)
			var gap := r.randi_range(2, 9)
			q.toy = "compare"
			q.big = small + gap
			q.small = small
			q.answer = gap
			q.key = "%d>%d" % [q.big, small]
			q.choices = three(r, gap, [q.big + small, gap + 1, gap - 1, q.big], 1, false)
			q.words = "How many more are on the red bus?"
			q.ask = ["mk_red", "n_%d" % q.big, "mk_blue", "n_%d" % small, "mk_howmore"]
			q.won = ["n_%d" % gap, "mk_more"]
			return q
		5:
			q.start = r.randi_range(20, 60)
			q.steps = [r.randi_range(5, 30), -r.randi_range(4, 18)]
			if r.randf() < 0.5: q.steps = [-r.randi_range(4, 15), r.randi_range(5, 30)]
			q.numbers = true
	q.answer = q.steps.reduce(func(x, y): return x + y, q.start)
	q.key = "%d%s" % [q.start, q.steps]
	var bad: Array = mix(r, [q.answer + 1, q.answer - 1, q.answer + 2, q.answer - 2])
	if l == 5: bad = [q.start + q.steps[0], q.answer + 10, q.answer - 10]
	elif l == 3: bad = [q.start + q.steps[0]] + mix(r, [q.answer + 1, q.answer - 1, q.answer + 2])
	elif l == 2: bad = mix(r, [q.start - q.steps[0], q.answer + 1, q.answer - 1]).filter(func(v): return v <= 25 and v > 0)
	q.choices = three(r, q.answer, bad, 0, l < 3)
	q.words = "How many are on the bus?"
	q.ask = ["mk_bus", "n_%d" % q.start]
	q.won = ["n_%d" % q.answer]
	return q

## Who needs the ladder. A different one every round.
const HIGH := ["cat", "monkey", "kite", "teddy", "penguin", "balloon", "owl", "robot", "dinosaur", "squirrel"]

static func _ladder(l: int, r: RandomNumberGenerator, i: int) -> Dictionary:
	var who: String = HIGH[(r.randi() % 3 + i * 3) % HIGH.size()]
	match l:
		0:
			var a := r.randi_range(1, 26)
			if i == 1: a = r.randi_range(1, 2) * 10 - 2     # over a ten
			var gap := 3 if i < 2 else 2
			return {toy = "floors", who = who, key = str(a), first = a, gap = gap, answer = a + gap, choices = three(r, a + gap, [a + gap - 1 if gap == 2 else a + gap + 1, a + gap + 10, a + gap + 2], 1), words = "Which floor is the %s on?" % who, ask = ["mk_floor"] + range(gap).map(func(k): return "n_%d" % (a + k)), won = ["n_%d" % (a + gap)]}
		5:
			var a := r.randi_range(4, 9) * 5 + r.randi_range(0, 4) if i else r.randi_range(9, 20)
			var b := r.randi_range(4, a - 3)
			if i: b = r.randi_range(12, a - 6)
			return {toy = "feet", key = "%d-%d" % [a, b], long = a, short = b, answer = a - b, choices = three(r, a - b, [a + b, a - b + 10, a - b - 1, a - b + 1], 1, false), words = "How many feet longer?", ask = ["mk_ladders", "n_%d" % a, "mk_and", "n_%d" % b, "mk_feet"], won = ["n_%d" % (a - b), "ui_feet"]}
	var q := {toy = "climb", who = who, steps = [1]}
	match l:
		1:
			q.goal = r.randi_range(5, 10)
			q.start = r.randi_range(1, q.goal - 2)
			q.lo = 0
			q.hi = 10
		2:
			var up := i % 2 == 1
			var a := r.randi_range(10, 20)
			var b := a - r.randi_range(3, 9)
			q.start = b if up else a
			q.goal = a if up else b
			q.lo = 0
			q.hi = 20
		3:
			var a := r.randi_range(4, 9) * 10
			var b := a - r.randi_range(2, 6) * 10
			if b < 0: b = 0
			q.start = a if i != 1 else b
			q.goal = b if i != 1 else a
			q.lo = 0
			q.hi = 100
			q.steps = [10]
		4:
			q.start = r.randi_range(1, 4) * 10 + r.randi_range(0, 5)
			q.goal = q.start + r.randi_range(1, 4) * 10 + r.randi_range(1, 4)
			q.lo = 0
			q.hi = 100
			q.steps = [10, 1]
	q.answer = q.goal - q.start
	q.key = "%d-%d" % [q.start, q.goal]
	q.words = "Climb from %d to %d" % [q.start, q.goal]
	q.ask = ["mk_you", "n_%d" % q.start, "mk_on_" + who, "n_%d" % q.goal, "mk_up" if q.goal > q.start else "mk_down"]
	q.won = ["n_%d" % absi(q.answer), "mk_got_" + who]
	return q

## What happens when, so morning and night make sense.
const DAY := [["pancake", 7, "a", "breakfast"], ["school", 9, "a", "school"], ["pizza", 12, "p", "lunch"], ["bed", 8, "p", "bedtime"], ["night", 9, "p", "stars"], ["bus", 8, "a", "bus"], ["bike", 4, "p", "bike"], ["egg", 6, "a", "rooster"], ["cake", 3, "p", "party"], ["toothbrush", 7, "a", "teeth"]]

static func _clock(l: int, r: RandomNumberGenerator) -> Dictionary:
	if l == 4:
		var d: Array = DAY[r.randi() % DAY.size()]
		return {toy = "ampm", key = d[3], pic = d[0], time = d[1] * 60 % 720, answer = d[2], choices = ["a", "p"], words = "In the morning, or later?", ask = ["mk_day_" + d[3]], won = ["mk_am" if d[2] == "a" else "mk_pm"]}
	var step: int = [60, 30, 15, 5, 0, 15][l]
	var h := r.randi_range(1, 11)
	var m := 0
	if step < 60: m = r.randi_range(1, 60 / step - 1) * step
	if l == 1 and r.randf() < 0.75: m = 30
	if l == 5: m = [15, 30, 45][r.randi() % 3]
	var t := h * 60 + m
	if l == 2:
		var bad := [t + 60, posmod(t + 30, 720), posmod((m / 5 if m else 12) * 60 + h * 5 % 60, 720)]
		return {toy = "tower", key = str(t), time = t, answer = t % 720, choices = Kit.answers(r, t % 720, mix(r, bad.map(func(v): return posmod(v, 720)).filter(func(v): return v >= 60)), 3, true), words = "What time is it?", ask = ["mk_tower"], won = ["tis_%d" % (t % 720)]}
	var words := "Set the clock to %s" % Levels.show("clock", t)
	var ask: Array = ["mr_clock", "tget_%d" % t]
	if l == 5:
		words = "%s %d" % [{15: "Quarter past", 30: "Half past", 45: "Quarter to"}[m], h if m < 45 else h % 12 + 1]
		ask = ["mk_set", {15: "mk_qpast", 30: "mk_hpast", 45: "mk_qto"}[m], "n_%d" % (h if m < 45 else h % 12 + 1)]
	return {toy = "clock", key = str(t), goal = t, now = 0, step = step, words = words, ask = ask, won = ["tis_%d" % (t % 720)]}
