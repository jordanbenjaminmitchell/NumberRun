class_name Focus
## Three questions about one skill, for My Garden. Any activity that can ask about the skill may be used,
## and it takes turns between them, so that a child has to know the skill and not just the game.
const MANY := 3
## Skills that can be asked in a short quiz: which questions fit, as [maker, page].
const QUIZ := {"K.OA.1": [["num", 0]], "K.OA.5": [["num", 0]], "1.OA.5": [["count", 1], ["num", 0]], "1.OA.6": [["num", 1]], "2.OA.2": [["num", 1]], "K.OA.4": [["part", 10]], "1.OA.8": [["puz", 1]], "1.OA.4": [["puz", 2]],
	"K.CC.2": [["count", 0]], "K.CC.7": [["count", 2]], "K.NBT.1": [["count", 4]], "1.NBT.3": [["tens", 0]], "1.NBT.5": [["ten", 0]], "2.NBT.3": [["thou", 0]], "2.OA.3": [["lab", 3]], "2.OA.4": [["rows", 0]],
	"K.MD.1": [["tool", 0]], "K.MD.2": [["heavy", 0]], "K.G.2": [["frac", 1]], "1.MD.2": [["squares", 0]], "1.MD.3": [["clock", 0]], "1.G.3": [["parts", 1]], "2.G.3": [["parts", 2]], "2.MD.1": [["meas", 0]], "2.MD.7": [["five", 0]], "2.MD.8": [["big", 3]], "2.MD.10": [["meas", 4]],
	"RF.K.1d": [["abc", 0]], "RF.K.2a": [["ear", 1]], "RF.K.2b": [["ear", 2]], "RF.K.2d": [["ear", 0]], "RF.K.3c": [["word", 1]], "L.K.5b": [["tale", 0]]}
## Activities with rounds that only make sense as a whole.
const WHOLE := ["Flash"]

static var places := {}
## Every level that can ask about a skill: {code: [[mode, level], ...]}
static func levels(code: String) -> Array:
	if places.is_empty():
		for mode in Levels.PLACES: for level in range(1, Levels.count(mode) + 1):
			var a := Levels.act(mode, level)
			if a == "" or a in WHOLE: continue
			for c in Way.standards(mode, level):
				if not places.has(c): places[c] = []
				places[c].append([mode, level])
	return places.get(code, [])

static func can(code: String) -> bool: return QUIZ.has(code) or not levels(code).is_empty()

## Where a skill is asked this time. Not where it was asked the last time, if there is another way.
static func pick(c: ConfigFile, code: String) -> Dictionary:
	var ways: Array = []
	if QUIZ.has(code): ways.append({screen = "water", mode = "num", level = 1})
	for q in levels(code): ways.append({screen = "act", mode = q[0], level = q[1]})
	if ways.is_empty(): return {}
	var last := str(c.get_value("path", "asked", {}).get(code, ""))
	var other := ways.filter(func(w): return name_of(w) != last)
	if not other.is_empty(): ways = other
	var w: Dictionary = ways[randi() % ways.size()]
	w.focus = code
	w.salt = randi_range(100, 90000)
	return w

static func name_of(w: Dictionary) -> String: return "quiz" if w.screen == "water" else Levels.act(w.mode, w.level)

static func remember(c: ConfigFile, w: Dictionary) -> void:
	var all: Dictionary = c.get_value("path", "asked", {}).duplicate()
	all[w.focus] = name_of(w)
	c.set_value("path", "asked", all)

## Which skill would do the most good to ask now: first what is waiting for a check, then what is nearly known, then what was missed.
static func next(c: ConfigFile, shun := "") -> String:
	for code in Know.waiting(c): if can(code) and code != shun: return code
	if not c.has_section(Know.SKILLS): return ""
	var today := Know.now()
	var best := ""
	var top := 0.0
	for code in c.get_section_keys(Know.SKILLS):
		if code == shun or not can(code): continue
		var s := Know.state(c, code)
		if not s in ["close", "shaky", "new"]: continue
		var a: Array = Know.card(c, code).a
		# Another day of proof is worth more than more of the same
		var score := {close = 3.0, shaky = 2.0, new = 1.0}[s] as float + (1.5 if int(a[-1][1]) < today else 0.0) + a.size() * 0.05
		if score > top:
			top = score
			best = code
	return best

## Three rounds of an activity that are all about one skill.
static func gather(host: Control, code: String) -> Array:
	var out: Array = []
	var from: int = host.salt
	for k in 60:
		host.salt = from + k * 131
		for r in host.recipe():
			if out.size() < MANY and code in r.get("std", []) and out.all(func(o): return str(o.get("key", "")) != str(r.get("key", "x"))): out.append(r)
		if out.size() >= MANY: break
	host.salt = from
	return out

# ---------------------------------------------------------------- the quiz
static func quiz(code: String, salt: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d" % [code, salt])
	var out: Array = []
	for i in MANY:
		var q := {}
		for attempt in 40:
			var w: Array = QUIZ[code][r.randi() % QUIZ[code].size()]
			q = ask(w[0], w[1], r)
			q.key = "%s %s %s" % [q.text, q.pic, q.right]
			if out.all(func(o): return o.key != q.key): break
		q.std = [code]
		out.append(q)
	return out

const HEAVY := ["elephant", "truck", "whale", "bear", "cow", "horse", "house", "bus", "train"]
const LIGHT := ["leaf", "egg", "ant", "mitten", "cookie", "sock", "rose", "bee", "pencil"]
const TOOLS := {ruler = "how long", scale = "how heavy", cup = "how much it holds", thermo = "how hot or cold"}

static func ask(what: String, page: int, r: RandomNumberGenerator) -> Dictionary:
	match what:
		"tool":
			var want: String = TOOLS.keys()[r.randi() % 4]
			var three: Array = [want] + Kit.mix(r, TOOLS.keys().filter(func(k): return k != want)).slice(0, 2)
			return Quiz.pack("Which one tells %s?" % TOOLS[want], ["wq_" + want], Kit.mix(r, three), want, "tool", "", "It tells %s" % TOOLS[want], ["wy_" + want])
		"heavy":
			var up := r.randf() < 0.5
			var two: Array = [HEAVY[r.randi() % HEAVY.size()], LIGHT[r.randi() % LIGHT.size()]]
			var w: String = two[0 if up else 1]
			return Quiz.pack("Which one is %s?" % ("heavier" if up else "lighter"), ["wq_heavier" if up else "wq_lighter"], Kit.mix(r, two), w, "pic", "", w.capitalize(), ["wd_" + w])
		"squares":
			var n := r.randi_range(3, 9)
			var q := Quiz.pack("How many squares long?", ["wq_squares"], Kit.answers(r, n, Kit.mix(r, [n - 1, n + 1, n + 2, n - 2])), n, "num", "", "%d squares long" % n, ["n_%d" % n])
			q.pic = {show = "squares", n = n, pic = ["crayon", "pencil", "fish", "spoon", "canoe"][r.randi() % 5]}
			return q
		"rows":
			var a := r.randi_range(2, 5)
			var b := r.randi_range(2, 5)
			var q := Quiz.pack("How many altogether?", ["howmany"], Kit.answers(r, a * b, Kit.mix(r, [a * b - b, a * b + b, a * b + 1, a + b, a * b - 1])), a * b, "num", "", "%d in all" % (a * b), ["n_%d" % (a * b)])
			q.pic = {show = "rows", a = a, d = b}
			return q
		"part":
			var b := r.randi_range(1, 9)
			var q := Quiz.pack("%d + ? = 10" % (10 - b), ["mw_%d" % (10 - b), "mk_10"], Kit.answers(r, b, Kit.mix(r, [b - 1, b + 1, b + 2, 10 - b]).filter(func(v): return v > 0)), b, "num", "", "%d + %d = 10" % [10 - b, b], ["eq_%d_p%d" % [10 - b, b]])
			q.pic = {hint = "frames", a = 10 - b, d = b}
			return q
		"tens":
			# Two-digit numbers only: the same digits turned around, and the same tens
			var a := r.randi_range(12, 98)
			if a % 11 == 0 or a % 10 == 0: a += 1 if a < 98 else -2
			var three: Array = [a]
			for v in [int(str(a).reverse()), a / 10 * 10 + (a % 10 + r.randi_range(1, 8)) % 10, r.randi_range(11, 99), r.randi_range(11, 99)]: if three.size() < 3 and v > 10 and not three.has(v): three.append(v)
			return Quiz.pack("Which is the biggest?", ["cr_which"], Kit.mix(r, three), three.max(), "num", "", "%d is the biggest" % three.max(), ["n_%d" % three.max()])
		"ten":
			var a := r.randi_range(11, 89)
			return Quiz.sum_quiz(a, 10 if r.randf() < 0.5 or a < 20 else -10, r, "big")
		"parts":
			var n := FracKit.round_for("name", {d = [2, 4] if page == 1 else [2, 3, 4]}, r)
			var q := Quiz.pack("What part is colored?", ["nameq"], n.answers, [n.a, n.b], "frac", "", "%d of %d equal parts" % [n.a, n.b], ["fn_%d_%d" % [n.a, n.b]])
			q.pic = {show = "model", food = n.food, a = n.a, b = n.b}
			return q
		"five":
			var v := r.randi_range(0, 143) * 5
			var three: Array = [v]
			for w in Kit.mix(r, [v + 5, v - 5, v + 60, v - 60, v + 10]): if three.size() < 3: three.append(posmod(w, 720))
			three.sort()
			var q := Quiz.pack("What time is it?", ["whattime"], three, v, "clock", "", "It is %s" % Levels.show("clock", v), ["tis_%d" % v])
			q.pic = {show = "clock", v = v}
			return q
	return Quiz.make(what, page, r)
