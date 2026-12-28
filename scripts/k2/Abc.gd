class_name Abc
## Questions for the reading world, with nothing drawn here. Levels run from 1 to 6 in every place, on the K to 2 reading standards.
## The words, sentences and stories are made by tools/abc_words.py.
const ABC := "abcdefghijklmnopqrstuvwxyz"
static func rk() -> GDScript: return load("res://siren/scripts/ReadKit.gd")
static var _data := {}
static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/abc.json"))
		for part in [_data.slide, _data.more]: for l in part: for w in l: w.step = int(w.step)
	return _data

static func say(w: String) -> String: return rk().say(w)
static func has_pic(w: String) -> bool: return ResourceLoader.exists("res://art/e_%s.png" % w)
static func letters() -> Array: return Array(ABC.split(""))
static func mix(r: RandomNumberGenerator, a: Array) -> Array: return Kit.mix(r, a)
static func one(r: RandomNumberGenerator, a: Array) -> Variant: return Kit.one(r, a)
static func std(codes: Array) -> Array: return codes

## Adds the answers, and where the right one landed.
static func ask(r: RandomNumberGenerator, q: Dictionary, right: Variant, wrong: Array, many := 3) -> Dictionary:
	q.answers = Kit.answers(r, right, wrong, many, false)
	q.right = q.answers.find(right)
	return q

## Letters that a child can mix up, by look.
const TWINS := {b = "dph", d = "bqa", p = "qbg", q = "pgd", m = "nw", n = "mhu", u = "nv", v = "uwy", w = "vm", i = "lj", l = "it", j = "ig", h = "nb", e = "ac", a = "eo", c = "oe", o = "ca", g = "qy", y = "vg", s = "z", z = "s", t = "fl", f = "tk", k = "xh", x = "k", r = "n"}
## Letters that sound alike never stand side by side when the only clue is a sound.
const EARS := ["ckqgxsz", "eiau", "aou", "mnl", "bdptgk", "fvthsz", "jg", "wry", "ouw"]
static func far(a: String, b: String) -> bool: return a != b and not EARS.any(func(s): return s.contains(a) and s.contains(b))
## Letter names that are told apart easily.
static func clear_name(a: String, b: String) -> bool: return a != b and not ["bcdegptvz", "ajk", "iy", "mn", "fsx", "quw", "hajk"].any(func(s): return s.contains(a) and s.contains(b))

# ---------------------------------------------------------------- Alphabet Train
static func train(level: int, salt := 0) -> Array:
	return Kit.rounds("train", level, salt, 5 if level < 6 else 3, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var c: String = one(r, letters())
		var q := {kind = "train", std = ["RF.K.1d"], key = c, how = "find", up = level in [1, 4], lines = ["tn_find", "lt_" + c], want = c, row = []}
		match level:
			1: return ask(r, q, c, mix(r, letters().filter(func(x): return clear_name(x, c))))
			2:
				q.lines = ["tn_little", "lt_" + c]
				return ask(r, q, c, mix(r, Array(TWINS[c].split("")).filter(func(x): return clear_name(x, c))).slice(0, 1) + mix(r, letters().filter(func(x): return clear_name(x, c))), 4)
			3:
				q.how = "match"
				q.lines = ["tn_match", "lt_" + c]
				return ask(r, q, c, mix(r, Array(TWINS[c].split(""))) + mix(r, letters()), 4)
			4, 5:
				var from := r.randi_range(0, 21)
				var gap := 4 if level == 4 else r.randi_range(1, 3)
				q.how = "row"
				q.row = letters().slice(from, from + 5)
				q.gap = gap
				q.want = q.row[gap]
				q.key = "%d-%d" % [from, gap]
				q.lines = (range(0, 4).map(func(k): return "lt_" + q.row[k]) if level == 4 else []) + ["tn_next" if level == 4 else "tn_miss"]
				var near := mix(r, letters().filter(func(x): return not x in q.row and absi(ABC.find(x) - ABC.find(q.want)) < 8))
				return ask(r, q, q.want, near)
		var many := 5
		var from := r.randi_range(0, 26 - many)
		q.how = "order"
		q.up = r.randf() < 0.5
		# Next door letters, or with a few left out
		var pool := letters().slice(from, from + many) if r.randf() < 0.5 else letters()
		q.row = mix(r, pool).slice(0, many)
		q.row.sort()
		q.pile = mix(r, q.row)
		if q.pile == q.row: q.pile.reverse()
		q.key = "".join(q.row)
		q.lines = ["tn_order"]
		return q)

# ---------------------------------------------------------------- Sand Letters
## How to write every letter: strokes of points in a box one wide. Big letters stand from 0.05 to 1.45.
## Little letters sit on 1.0, with tall ones up to 0.05 and tails down to 1.45.
static func arc(x: float, y: float, w: float, h: float, a: float, b: float, n := 10) -> Array:
	var out: Array = []
	for i in n + 1:
		var t := deg_to_rad(lerpf(a, b, float(i) / n))
		out.append([x + cos(t) * w, y + sin(t) * h])
	return out
static func pen(c: String) -> Array:
	match c:
		"A": return [[[0.5, 0.05], [0.28, 0.75], [0.06, 1.45]], [[0.5, 0.05], [0.72, 0.75], [0.94, 1.45]], [[0.22, 0.95], [0.5, 0.95], [0.78, 0.95]]]
		"B": return [[[0.16, 0.05], [0.16, 0.7], [0.16, 1.45]], [[0.16, 0.05]] + arc(0.48, 0.39, 0.32, 0.34, -90, 90) + [[0.16, 0.73]], [[0.16, 0.73]] + arc(0.5, 1.09, 0.38, 0.36, -90, 90) + [[0.16, 1.45]]]
		"C": return [arc(0.54, 0.75, 0.46, 0.7, -42, -318, 16)]
		"D": return [[[0.14, 0.05], [0.14, 0.7], [0.14, 1.45]], [[0.14, 0.05]] + arc(0.36, 0.75, 0.56, 0.7, -90, 90, 14) + [[0.14, 1.45]]]
		"E": return [[[0.18, 0.05], [0.18, 0.7], [0.18, 1.45]], [[0.18, 0.05], [0.5, 0.05], [0.86, 0.05]], [[0.18, 0.73], [0.5, 0.73], [0.76, 0.73]], [[0.18, 1.45], [0.5, 1.45], [0.86, 1.45]]]
		"F": return [[[0.2, 0.05], [0.2, 0.7], [0.2, 1.45]], [[0.2, 0.05], [0.5, 0.05], [0.86, 0.05]], [[0.2, 0.73], [0.5, 0.73], [0.76, 0.73]]]
		"G": return [arc(0.52, 0.75, 0.46, 0.7, -42, -360, 18) + [[0.6, 0.75]]]
		"H": return [[[0.12, 0.05], [0.12, 0.7], [0.12, 1.45]], [[0.88, 0.05], [0.88, 0.7], [0.88, 1.45]], [[0.12, 0.75], [0.5, 0.75], [0.88, 0.75]]]
		"I": return [[[0.5, 0.05], [0.5, 0.7], [0.5, 1.45]], [[0.2, 0.05], [0.5, 0.05], [0.8, 0.05]], [[0.2, 1.45], [0.5, 1.45], [0.8, 1.45]]]
		"J": return [[[0.7, 0.05], [0.7, 0.6], [0.7, 1.08]] + arc(0.4, 1.12, 0.3, 0.33, 8, 165)]
		"K": return [[[0.16, 0.05], [0.16, 0.7], [0.16, 1.45]], [[0.86, 0.05], [0.52, 0.4], [0.18, 0.78]], [[0.18, 0.78], [0.54, 1.1], [0.9, 1.45]]]
		"L": return [[[0.2, 0.05], [0.2, 0.7], [0.2, 1.45], [0.5, 1.45], [0.86, 1.45]]]
		"M": return [[[0.08, 0.05], [0.08, 0.7], [0.08, 1.45]], [[0.08, 0.05], [0.29, 0.5], [0.5, 0.95], [0.71, 0.5], [0.92, 0.05], [0.92, 0.7], [0.92, 1.45]]]
		"N": return [[[0.12, 0.05], [0.12, 0.7], [0.12, 1.45]], [[0.12, 0.05], [0.5, 0.75], [0.88, 1.45], [0.88, 0.75], [0.88, 0.05]]]
		"O": return [arc(0.5, 0.75, 0.46, 0.7, -90, -450, 20)]
		"P": return [[[0.18, 0.05], [0.18, 0.7], [0.18, 1.45]], [[0.18, 0.05]] + arc(0.5, 0.43, 0.38, 0.38, -90, 90) + [[0.18, 0.81]]]
		"Q": return [arc(0.5, 0.72, 0.45, 0.67, -90, -450, 20), [[0.58, 1.02], [0.76, 1.24], [0.94, 1.47]]]
		"R": return [[[0.18, 0.05], [0.18, 0.7], [0.18, 1.45]], [[0.18, 0.05]] + arc(0.5, 0.41, 0.38, 0.36, -90, 90) + [[0.18, 0.77]], [[0.46, 0.77], [0.68, 1.1], [0.9, 1.45]]]
		"S": return [arc(0.5, 0.41, 0.38, 0.36, -30, -270, 12) + arc(0.5, 1.09, 0.4, 0.36, -90, 150, 12)]
		"T": return [[[0.5, 0.05], [0.5, 0.7], [0.5, 1.45]], [[0.08, 0.05], [0.5, 0.05], [0.92, 0.05]]]
		"U": return [[[0.12, 0.05], [0.12, 0.6]] + arc(0.5, 1.02, 0.38, 0.43, 180, 0, 12) + [[0.88, 0.6], [0.88, 0.05]]]
		"V": return [[[0.08, 0.05], [0.29, 0.75], [0.5, 1.45], [0.71, 0.75], [0.92, 0.05]]]
		"W": return [[[0.04, 0.05], [0.15, 0.75], [0.27, 1.45], [0.38, 0.9], [0.5, 0.35], [0.62, 0.9], [0.73, 1.45], [0.85, 0.75], [0.96, 0.05]]]
		"X": return [[[0.1, 0.05], [0.5, 0.75], [0.9, 1.45]], [[0.9, 0.05], [0.5, 0.75], [0.1, 1.45]]]
		"Y": return [[[0.08, 0.05], [0.3, 0.4], [0.5, 0.74]], [[0.92, 0.05], [0.7, 0.4], [0.5, 0.74], [0.5, 1.1], [0.5, 1.45]]]
		"Z": return [[[0.1, 0.05], [0.5, 0.05], [0.9, 0.05], [0.5, 0.75], [0.1, 1.45], [0.5, 1.45], [0.9, 1.45]]]
		"a": return [arc(0.46, 0.7, 0.34, 0.3, -30, -330, 14), [[0.8, 0.4], [0.8, 0.7], [0.8, 1.0]]]
		"b": return [[[0.2, 0.05], [0.2, 0.5], [0.2, 1.0]], arc(0.52, 0.7, 0.32, 0.3, -150, 150, 14)]
		"c": return [arc(0.52, 0.7, 0.36, 0.3, -42, -318, 14)]
		"d": return [arc(0.46, 0.7, 0.32, 0.3, -30, -330, 14), [[0.78, 0.05], [0.78, 0.5], [0.78, 1.0]]]
		"e": return [[[0.18, 0.7], [0.5, 0.7], [0.84, 0.7]] + arc(0.5, 0.7, 0.34, 0.3, -20, -318, 14)]
		"f": return [arc(0.62, 0.28, 0.2, 0.23, -40, -180, 7) + [[0.42, 0.6], [0.42, 1.0]], [[0.18, 0.44], [0.42, 0.44], [0.7, 0.44]]]
		"g": return [arc(0.46, 0.7, 0.32, 0.3, -30, -330, 14), [[0.78, 0.4], [0.78, 0.8], [0.78, 1.15]] + arc(0.47, 1.17, 0.31, 0.28, 0, 150, 9)]
		"h": return [[[0.2, 0.05], [0.2, 0.5], [0.2, 1.0]], arc(0.5, 0.68, 0.3, 0.27, -170, 0, 10) + [[0.8, 0.85], [0.8, 1.0]]]
		"i": return [[[0.5, 0.42], [0.5, 0.7], [0.5, 1.0]], [[0.5, 0.12], [0.5, 0.2]]]
		"j": return [[[0.6, 0.42], [0.6, 0.8], [0.6, 1.15]] + arc(0.36, 1.17, 0.24, 0.28, 0, 130, 8), [[0.6, 0.12], [0.6, 0.2]]]
		"k": return [[[0.22, 0.05], [0.22, 0.5], [0.22, 1.0]], [[0.76, 0.42], [0.5, 0.58], [0.25, 0.74]], [[0.4, 0.66], [0.6, 0.84], [0.8, 1.0]]]
		"l": return [[[0.5, 0.05], [0.5, 0.5], [0.5, 1.0]]]
		"m": return [[[0.08, 0.42], [0.08, 0.7], [0.08, 1.0]], arc(0.29, 0.66, 0.21, 0.25, -170, 0, 8) + [[0.5, 0.85], [0.5, 1.0]], arc(0.71, 0.66, 0.21, 0.25, -170, 0, 8) + [[0.92, 0.85], [0.92, 1.0]]]
		"n": return [[[0.2, 0.42], [0.2, 0.7], [0.2, 1.0]], arc(0.5, 0.68, 0.3, 0.27, -170, 0, 10) + [[0.8, 0.85], [0.8, 1.0]]]
		"o": return [arc(0.5, 0.7, 0.35, 0.3, -90, -450, 18)]
		"p": return [[[0.2, 0.42], [0.2, 0.9], [0.2, 1.45]], arc(0.52, 0.7, 0.32, 0.3, -150, 150, 14)]
		"q": return [arc(0.46, 0.7, 0.32, 0.3, -30, -330, 14), [[0.78, 0.4], [0.78, 0.9], [0.78, 1.45]]]
		"r": return [[[0.28, 0.42], [0.28, 0.7], [0.28, 1.0]], arc(0.54, 0.66, 0.26, 0.25, -170, -40, 8)]
		"s": return [arc(0.5, 0.55, 0.28, 0.15, -30, -270, 10) + arc(0.5, 0.85, 0.3, 0.15, -90, 150, 10)]
		"t": return [[[0.46, 0.14], [0.46, 0.5], [0.46, 0.84]] + arc(0.62, 0.84, 0.16, 0.16, 180, 60, 6), [[0.2, 0.42], [0.46, 0.42], [0.74, 0.42]]]
		"u": return [[[0.2, 0.42], [0.2, 0.68]] + arc(0.5, 0.73, 0.3, 0.27, 180, 0, 10) + [[0.8, 0.42]], [[0.8, 0.42], [0.8, 0.7], [0.8, 1.0]]]
		"v": return [[[0.16, 0.42], [0.33, 0.7], [0.5, 1.0], [0.67, 0.7], [0.84, 0.42]]]
		"w": return [[[0.06, 0.42], [0.17, 0.7], [0.28, 1.0], [0.39, 0.74], [0.5, 0.48], [0.61, 0.74], [0.72, 1.0], [0.83, 0.7], [0.94, 0.42]]]
		"x": return [[[0.2, 0.42], [0.5, 0.7], [0.8, 1.0]], [[0.8, 0.42], [0.5, 0.7], [0.2, 1.0]]]
		"y": return [[[0.18, 0.42], [0.34, 0.72], [0.5, 1.0]], [[0.82, 0.42], [0.66, 0.72], [0.5, 1.0], [0.38, 1.24], [0.24, 1.45]]]
		"z": return [[[0.2, 0.42], [0.5, 0.42], [0.8, 0.42], [0.5, 0.7], [0.2, 1.0], [0.5, 1.0], [0.8, 1.0]]]
	return []

const SANDS := ["LTIHFEVXO", "CJUDPBGQOS", "AKMNRWYZS", "ocadgqeiltu", "bhkmnprsvwxyzfj", "abcdefghijklmnopqrstuvwxyz"]
static func sand(level: int, salt := 0) -> Array:
	return Kit.rounds("sand", level, salt, 3, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var c: String = one(r, Array(SANDS[level - 1].split("")))
		# X and Q do not start a word that is easy to hear
		if level == 6 and c in ["x", "q"]: c = "m"
		var low := c.to_lower()
		return {kind = "trace", c = c, key = c, n = 1, arrows = level in [1, 2, 4], blind = level == 6, std = ["L.K.1a" if level < 6 else "L.1.1a"] + (["RF.K.3a"] if level == 6 else []), word = data().key[low],
			lines = ["sw_big" if level < 4 else "sw_little", "lt_" + low] if level < 6 else ["sw_hear", "sd_" + low, "bb_like", say(data().key[low])]})

# ---------------------------------------------------------------- Sound Bubbles
static func bubbles(level: int, salt := 0) -> Array:
	return Kit.rounds("bubbles", level, salt, 5, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var d := data()
		var q := {kind = "bubbles", std = ["RF.K.3a"], word = "", at = -1}
		match level:
			1, 2, 6:
				# Letters come in the order they are taught. X has two sounds, so it is only heard inside words.
				var from: Array = ["sh", "ch", "th", "ng"]
				if level < 6: from = Phonics.letters(Phonics.top(level)).filter(func(x): return x.length() == 1 and x != "x")
				var c: String = one(r, from)
				q.step = Phonics.step_of(c)
				# Half of the time it is one of the newest
				if level < 6 and r.randf() < 0.5:
					var new_ones := from.filter(func(x): return Phonics.step_of(x) == Phonics.top(level))
					if new_ones.size(): c = one(r, new_ones)
					q.step = Phonics.step_of(c)
				q.key = c
				q.word = d.key[c]
				q.sound = c
				q.lines = ["bb_team" if level == 6 else "bb_which", "sd_" + c, "bb_like", say(q.word)]
				if level == 6:
					q.std = ["RF.1.3a"]
					q.word = one(r, {sh = ["ship", "fish", "shell", "brush"], ch = ["cheese", "chick", "chair", "peach"], th = ["tooth", "three", "teeth"], ng = ["king", "ring", "wing"]}[c])
					q.key = q.word
					q.lines[3] = say(q.word)
				q.teach = c
				return ask(r, q, c, mix(r, from.filter(func(x): return level == 6 or far(x, c))) + mix(r, Array("bfmsrl".split("")).filter(func(x): return level < 6 and far(x, c))), 3 if level == 1 else 4)
			3, 4:
				var pool := all_slide([0, 1, 3])
				if level == 4: pool = pool.filter(func(w): return not w.word in ["fox", "box"])
				var w: Dictionary = one(r, pool)
				var part: Array = w.parts[0 if level == 3 else -1]
				if level == 4: while part[0].length() > 1 or part[0] == "x":
					w = one(r, pool)
					part = w.parts[-1]
				q.key = w.word
				q.word = w.word
				q.at = 0 if level == 3 else w.word.length() - 1
				q.std = ["RF.K.2d", "RF.K.3a"]
				q.sound = part[1]
				q.teach = part[0]
				q.lines = ["bb_first" if level == 3 else "bb_last", say(w.word)]
				return ask(r, q, part[0], mix(r, letters().filter(func(x): return far(x, part[0]) and not x in ["q", "x", "y"] and not (x == "k" and part[0] == "c"))), 4)
			5:
				var v: String = one(r, ["a", "e", "i", "o", "u"])
				var w: Dictionary = one(r, all_slide([0, 1]).filter(func(x): return x.parts[1][0] == v))
				q.key = w.word
				q.word = w.word
				q.at = 1
				q.sound = v
				q.teach = v
				q.std = ["RF.K.2d", "RF.K.3b"]
				q.lines = ["bb_mid", say(w.word)]
				return ask(r, q, v, mix(r, ["a", "e", "i", "o", "u"].filter(func(x): return x != v)), 4)
		return q)

static func all_slide(levels: Array) -> Array:
	var out: Array = []
	for l in levels: out += data().slide[l]
	return out

# ---------------------------------------------------------------- Rhyme Rockets
static func ends(w: String) -> String:
	for k in data().rimes: if w in data().rimes[k]: return k
	return ""
## Words whose ends sound close, which would not be fair.
static func close_ends(a: String, b: String) -> bool:
	return a == b or [["og", "ock", "ox"], ["un", "oon", "ug", "up", "us"], ["an", "at", "ar"], ["en", "ed", "et", "eg", "eb"], ["ig", "ing"], ["oat", "ot"]].any(func(s): return a in s and b in s)

static func rhyme(level: int, salt := 0) -> Array:
	return Kit.rounds("rhyme", level, salt, 4 if level < 6 else 3, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var rimes: Dictionary = data().rimes
		var q := {kind = "rhyme", std = ["RF.K.2a"], sign = "", how = "pick", signs = []}
		var many: Array = rimes.keys().filter(func(k): return rimes[k].size() >= (3 if level in [2, 6] else 2))
		var k: String = one(r, many)
		var set_of := mix(r, rimes[k])
		var others := mix(r, rimes.keys().filter(func(x): return not close_ends(x, k))).map(func(x): return one(r, rimes[x]))
		match level:
			1, 3:
				q.sign = set_of[0]
				q.key = set_of[0]
				q.rime = k
				q.read = level == 3
				if level == 3: q.std = ["RF.K.2a", "RF.K.3d"]
				q.lines = ["ry_which", say(set_of[0])]
				q.won = [say(set_of[1]), "ry_yes", say(set_of[0])]
				ask(r, q, set_of[1], others, 3 if level == 1 else 4)
				q.lines += q.answers.map(say)
				return q
			2:
				q.how = "odd"
				var odd: String = others[0]
				q.key = odd + k
				q.rime = k
				q.lines = ["ry_not"]
				ask(r, q, odd, set_of.slice(0, 3), 4)
				q.lines += q.answers.map(func(w): return say(w))
				q.won = [say(set_of[0]), "ry_yes", say(set_of[1])]
				return q
			4, 5:
				# One letter or team at the front, then the rest
				var words := all_slide([0, 1, 2]).filter(func(w): return ends(w.word) != "" and w.parts[0][0] + ends(w.word) == w.word)
				var w: Dictionary = one(r, words)
				q.rime = ends(w.word)
				var same: Array = rimes[q.rime].filter(func(x): return x != w.word)
				var bad: Array = same.slice(0, 2) + mix(r, words.filter(func(x): return x.parts[0][0] == w.parts[0][0] and x.word != w.word and not close_ends(ends(x.word), q.rime)).map(func(x): return x.word))
				if level == 4:
					q.how = "put"
					q.std = ["RF.K.2c"]
					q.key = w.word
					q.signs = [w.parts[0][0], q.rime]
					q.lines = ["ry_put", "sd_" + w.parts[0][1], "rm_" + q.rime]
				else:
					var from_ := words.filter(func(x): return ends(x.word) == q.rime and x.word != w.word)
					if from_.is_empty():
						w = one(r, words.filter(func(x): return ends(x.word) == "at"))
						q.rime = "at"
						from_ = words.filter(func(x): return ends(x.word) == "at" and x.word != w.word)
						bad = from_.map(func(x): return x.word)
					var a: Dictionary = one(r, from_)
					q.how = "change"
					q.std = ["RF.K.2e"]
					q.key = a.word + w.word
					q.sign = a.word
					q.signs = [a.parts[0][0], w.parts[0][0]]
					q.lines = ["ry_say", say(a.word), "ry_change", "sd_" + a.parts[0][1], "ry_to", "sd_" + w.parts[0][1]]
					bad = [a.word] + bad
				q.won = [say(w.word)]
				return ask(r, q, w.word, bad + others)
		q.how = "all"
		q.sign = set_of[0]
		q.key = k
		q.rime = k
		q.good = set_of.slice(1, 4)
		q.pile = mix(r, q.good + others.slice(0, 6 - q.good.size()))
		q.lines = ["ry_all", say(set_of[0])]
		q.won = ["ry_ends"]
		return q)

# ---------------------------------------------------------------- Beat Band
static func drum(level: int, salt := 0) -> Array:
	return Kit.rounds("drum", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var beats: Dictionary = rk().data().beats
		var q := {kind = "drum", std = ["RF.K.2b"], how = "tap", sounds = []}
		if level <= 3:
			var n: int = [[1, 2], [1, 2, 3], [2, 3]][level - 1][(i + salt + r.randi() % 2) % [2, 3, 2][level - 1]]
			q.word = one(r, beats[str(n)])
			q.key = q.word
			q.n = n
			q.help = level == 1
			q.lines = ["dr_tap", say(q.word)]
		elif level <= 5:
			var w: Dictionary = one(r, all_slide([0, 1, 2] if level == 4 else [3, 5]).filter(func(x): return not "x" in x.word and not x.parts.any(func(p): return p[0] in ["ar", "or"])))
			if level == 4:
				# Three sounds and another number take turns, so tapping three is not always right
				var some: Array = all_slide([0, 1, 2, 3]).filter(func(x): return not "x" in x.word and (x.parts.size() == 3) == ((i + salt) % 2 == 0) and not x.parts.any(func(p): return p[0] in ["ar", "or"]))
				if some.size(): w = one(r, some)
			q.word = w.word
			q.key = w.word
			q.sounds = w.parts.map(func(p): return "sd_" + p[1])
			q.letters = w.parts.map(func(p): return p[0])
			q.n = w.parts.size()
			q.help = false
			q.std = ["RF.1.2d"]
			q.lines = ["dr_sound", say(w.word)]
		else:
			var n := r.randi_range(1, 3)
			q.how = "which"
			q.n = n
			q.word = one(r, beats[str(n)])
			q.key = q.word
			q.std = ["RF.K.2b", "RF.1.3d"]
			q.lines = ["dr_which", "n_%d" % n]
			ask(r, q, q.word, mix(r, [1, 2, 3].filter(func(x): return x != n)).map(func(x): return one(r, beats[str(x)])))
			q.lines += q.answers.map(say)
		return q)

# ---------------------------------------------------------------- Word Slide
static func slide(level: int, salt := 0) -> Array:
	return Kit.rounds("slide", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var pool: Array = data().slide[level - 1]
		var w: Dictionary = Phonics.pick(r, level, Phonics.pool(level))
		var hello := i == 0 and Phonics.fresh(Phonics.top(level))
		if hello: while w.step != Phonics.top(level): w = Phonics.pick(r, level, Phonics.pool(level))
		var q := {kind = "slide", step = w.step, key = w.word, word = w.word, parts = w.parts, lines = ["gl_ride"], std = [["RF.K.3a"], ["RF.K.3b"], ["RF.1.3a"], ["RF.1.2b"], ["RF.1.3c"], ["RF.1.3c", "RF.2.3b"]][level - 1] + (["RF.1.3b"] if level > 2 else [])}
		if level == 5: q.lines = ["gl_ride", "gl_e"]
		# The first time, the new letters are shown and heard before the ride
		q.news = Phonics.news(w) if hello else []
		if q.news.size(): q.hello = ["ph_new1" if q.news.size() == 1 and w.parts[q.news[0]][0].length() == 1 else "ph_new", "sd_" + w.parts[q.news[0]][1]] + (["sd_" + w.parts[q.news[1]][1]] if q.news.size() == 2 and w.parts[q.news[1]][1] != "" else [])
		# The other pictures share a letter with the word, so guessing from the first one is not enough
		var rest := mix(r, pool.map(func(x): return x.word)).filter(func(x): return x != w.word)
		rest.sort_custom(func(a, b): return int(a[0] == w.word[0]) + int(a[-1] == w.word[-1]) > int(b[0] == w.word[0]) + int(b[-1] == w.word[-1]))
		return ask(r, q, w.word, rest))

# ---------------------------------------------------------------- Cookie Words
static func bake(level: int, salt := 0) -> Array:
	return Kit.rounds("bake", level, salt, 3, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var d: Dictionary = rk().data()
		var q := {kind = "bake", ghost = level == 1, from = "", at = 0, lines = [], std = [["RF.K.3a", "L.K.2d"], ["L.K.2d"], ["RF.K.2e", "L.K.2d"], ["L.1.2d", "RF.1.3a"], ["RF.1.3c", "L.1.2d"], ["RF.1.3e"]][level - 1]}
		var few := Array("abcdefghilmnoprstuw".split(""))
		match level:
			1, 2:
				var w: Dictionary = Phonics.pick(r, level, Phonics.pool(level, true))
				q.step = w.step
				q.word = w.word
				q.parts = w.parts.map(func(p): return p[0])
				q.sounds = w.parts.map(func(p): return "sd_" + p[1])
				# The other cookies are letters that were taught too. C and k make one sound, so they are never both there.
				var known := Phonics.letters(maxi(3, Phonics.top(level))).filter(func(c): return c.length() == 1 and c in few)
				q.tray = q.parts + mix(r, known.filter(func(c): return not c in q.parts and not (c == "c" and "k" in q.parts))).slice(0, level)
			3:
				# One chain for the whole level, so every word grows out of the last one
				var can: Array = d.chains.filter(func(ws): return ws.all(func(x): return Phonics.short_step(x) <= Phonics.step()))
				if can.size() < 3: can = d.chains
				var chain: Array = can[Kit.rng("bakechain", level, salt).randi() % can.size()]
				q.from = chain[i]
				q.word = chain[i + 1]
				q.parts = Array(q.word.split(""))
				for k in 3: if q.from[k] != q.word[k]: q.at = k
				q.sounds = q.parts.map(func(c): return "sd_" + c)
				q.tray = [q.word[q.at]] + mix(r, few.filter(func(c): return c != q.from[q.at] and c != q.word[q.at] and (c in "aeiou") == (q.word[q.at] in "aeiou"))).slice(0, 3)
			4:
				var band := 3 if Phonics.step() < Phonics.BANDS[3][0] or r.randf() < 0.4 else 4
				var w: Dictionary = Phonics.pick(r, band, Phonics.pool(band, true))
				q.step = w.step
				q.word = w.word
				q.parts = w.parts.map(func(p): return p[0])
				q.sounds = w.parts.map(func(p): return "sd_" + p[1])
				q.tray = q.parts + mix(r, ["sh", "ch", "ck", "ng", "a", "o", "t", "m", "e"].filter(func(c): return not c in q.parts)).slice(0, 2)
			5:
				var w: Dictionary = Phonics.pick(r, 5, Phonics.pool(5, true))
				q.step = w.step
				q.word = w.word
				q.parts = w.parts.map(func(p): return p[0])
				q.sounds = w.parts.map(func(p): return "sd_" + p[1] if p[1] != "" else "ck_quiet")
				q.tray = q.parts + mix(r, few.filter(func(c): return not c in q.parts)).slice(0, 1)
			6:
				q.parts = one(r, d.parts)
				q.word = "".join(q.parts)
				q.sounds = q.parts.map(func(p): return "pt_" + p)
				q.tray = q.parts + mix(r, d.parts.filter(func(p): return p[0] != q.parts[0]).map(func(p): return p[0])).slice(0, 2)
		q.tray = mix(r, q.tray)
		q.key = q.word
		q.pic = has_pic(q.word)
		q.lines = ["ck_change", say(q.from), "ck_into", say(q.word)] if level == 3 else ["ck_make", say(q.word)]
		return q)

# ---------------------------------------------------------------- Firefly Words
static func glow(level: int, salt := 0) -> Array:
	return Kit.rounds("glow", level, salt, 5, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var pool : Array = rk().pool_for(level - 1).filter(func(w): return w.length() > 1)
		var w: String = one(r, pool)
		var q := {kind = "glow", key = w, word = w, lines = ["gw_catch", say(w)], std = ["RF.K.3c" if level < 3 else "RF.1.3g" if level < 5 else "RF.2.3f"]}
		return ask(r, q, w, rk().others(r, w, 4, level in [4, 6], pool, rk().pool_for(5)), 4 if level < 4 else 5))

# ---------------------------------------------------------------- Two Baskets
static func swipe(level: int, salt := 0) -> Array:
	return Kit.rounds("swipe", level, salt, 2, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var d: Dictionary = rk().data()
		var q := {kind = "swipe", pics = false, sign_pics = false, items = []}
		var two: Array = []
		match level:
			1:
				var by := {}
				for w in all_slide([0, 1, 3, 5]) + data().slide[4]:
					var c: String = w.parts[0][0]
					if c.length() == 1: by[c] = by.get(c, []) + [w.word]
				var keys := mix(r, by.keys().filter(func(c): return by[c].size() >= 3))
				var a: String = keys[0]
				var b: String = keys.filter(func(c): return far(a, c))[0]
				q.signs = [a, b]
				two = [by[a], by[b]]
				q.pics = true
				q.line = "sp_first"
				q.std = ["RF.K.2d", "RF.K.3a"]
			2:
				var keys := mix(r, d.families.keys())
				var a: String = keys[0]
				var b: String = keys.filter(func(x): return x[0] != a[0] and x[1] != a[1])[0]
				q.signs = ["-" + a, "-" + b]
				two = [d.families[a], d.families[b]]
				q.line = "sp_family"
				q.std = ["RF.K.2a", "RF.K.3d"]
			4:
				var v: String = one(r, d.vowels.keys())
				q.signs = {a = ["cat", "cake"], e = ["bed", "bee"], i = ["pig", "kite"], o = ["dog", "boat"], u = ["cup", "moon"]}[v]
				two = [d.vowels[v][0], d.vowels[v][1]].map(func(l): return l.filter(func(w): return not w in q.signs))
				q.pics = true
				q.sign_pics = true
				q.line = "sp_vowel"
				q.std = ["RF.1.2a", "RF.2.3a"]
			5:
				two = [d.verbs.map(func(w): return w + "ed"), d.verbs.map(func(w): return w + "ing")]
				q.signs = ["yesterday", "right now"]
				q.line = "sp_when"
				q.std = ["RF.1.3f", "L.1.1e"]
			6:
				two = [data().many.map(func(p): return p[0]), data().many.map(func(p): return p[1])]
				q.signs = ["just one", "more than one"]
				q.line = "sp_many"
				q.std = ["L.1.1c", "L.2.1b"]
			3:
				two = [data().things, data().doings]
				q.signs = ["a thing", "something you do"]
				q.line = "sp_thing"
				q.std = ["L.K.1b"]
		var few := [3, 3, 3, 3, 3, 3]
		for s in 2: for w in mix(r, two[s]).slice(0, few[level - 1]): q.items.append({w = w, to = s})
		q.items = mix(r, q.items)
		q.key = str(q.signs) + q.items[0].w
		q.lines = [q.line] + (q.signs.map(say) if level == 4 else [])
		return q)

# ---------------------------------------------------------------- Silly Sentences
static func silly(level: int, salt := 0) -> Array:
	return Kit.rounds("silly", level, salt, 3 if level in [1, 2, 4] else 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var all: Array = rk().words().sentences
		var q := {kind = "silly", how = "build", std = []}
		match level:
			1, 2, 4:
				var lo: int = {1: 4, 2: 5, 4: 6}[level]
				var hi: int = {1: 4, 2: 6, 4: 9}[level]
				var ok := range(all.size()).filter(func(k): return all[k].text.split(" ").size() in range(lo, hi + 1) and all[k].step <= level)
				var k: int = one(r, ok)
				q.key = str(k)
				q.text = all[k].text
				q.whole = "rs_%d" % k
				q.what = all[k].get("what", "ball")
				q.row = Array(q.text.split(" "))
				q.pile = mix(r, q.row)
				if q.pile == q.row: q.pile.reverse()
				q.lines = ["sl_build", q.whole]
				q.std = ["RF.K.1a", "L.K.1f"] if level < 4 else ["RF.1.1a", "L.1.1j"]
				if level == 1: q.std.append("L.K.2a")
			3:
				var asks: bool = (r.randi() % 2) == 0
				var from: Array = data().asks if asks else data().tells
				var k := r.randi() % from.size()
				q.how = "mark"
				q.key = "%s%d" % [asks, k]
				q.text = from[k].left(-1)
				q.whole = "sl_%s%d" % ["q" if asks else "t", k]
				q.lines = ["sl_mark", q.whole]
				q.std = ["L.K.2b", "L.1.2b"]
				q.answers = [".", "?"]
				q.right = int(asks)
			5:
				var k := r.randi() % (data().join as Array).size()
				var j: Dictionary = data().join[k]
				q.how = "join"
				q.key = str(k)
				q.text = j.a + " __ " + j.b
				q.full = j.a + ("" if j.right == "because" else ",") + " " + j.right + " " + j.b
				q.whole = "sl_j%d" % k
				q.lines = ["sl_join", "sl_b%d" % k]
				q.std = ["L.1.1g"]
				return ask(r, q, j.right, j.wrong)
			6:
				var k: int = one(r, range(all.size()).filter(func(x): return all[x].text.length() < 30))
				var s: String = all[k].text
				q.how = "right"
				q.key = str(k)
				q.text = s
				q.whole = "rs_%d" % k
				q.lines = ["sl_right"]
				q.std = ["RF.1.1a", "L.1.2b"]
				var bad := [s.left(1).to_lower() + s.substr(1), s.left(-1), s.left(-1).to_lower().replace(" i ", " I ")]
				if s.begins_with("I "): bad[2] = s.left(-1).to_lower()
				return ask(r, q, s, mix(r, bad.filter(func(x): return x != s)))
		return q)

# ---------------------------------------------------------------- Read and Do
## Every job is one of: tap this one, tap that many, or put something somewhere.
static func doit(level: int, salt := 0) -> Array:
	return Kit.rounds("doit", level, salt, 4 if level < 6 else 3, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var d: Dictionary = data().do
		var q := {kind = "doit", jobs = [], std = [["RF.K.4", "RF.K.3c"], ["RF.K.4"], ["RF.K.4", "L.K.1e"], ["L.K.1e", "RF.1.4a"], ["RF.1.4a"], ["RF.1.4a"]][level - 1]}
		var w: String = one(r, d.what)
		var put := func(from: Array) -> Dictionary:
			var p: String = one(r, from)
			return {do = "put", what = w, where = p, text = "Put the %s %s the box." % [w, p], say = "dp_%s_%s" % [w, p.replace(" ", "_")]}
		var color := func(then: bool) -> Dictionary:
			var c: String = one(r, d.colors)
			return {do = "ball", color = c, text = ("Then tap the %s ball." if then else "Tap the %s ball.") % c, say = ("dh_" if then else "dt_") + c}
		var size_of := func() -> Dictionary:
			var z: String = one(r, d.sizes)
			return {do = "size", what = w, size = z, text = "Tap the %s %s." % [z, w], say = "dt_%s_%s" % [z, w]}
		var count := func() -> Dictionary:
			var n: String = one(r, d.many.keys())
			return {do = "many", what = w, n = int(n), text = "Tap %s %ss." % [d.many[n], w], say = "dn_%s_%s" % [n, w]}
		match level:
			1: q.jobs = [color.call(false)]
			2: q.jobs = [size_of.call() if i % 2 == 0 else count.call()]
			3: q.jobs = [put.call(["in", "on"])]
			4: q.jobs = [put.call(["under", "next to", "on"])]
			5: q.jobs = [[put.call(d.where), count.call(), size_of.call()][(i + salt) % 3]]
			6: q.jobs = [put.call(d.where), color.call(true)]
		q.key = " ".join(q.jobs.map(func(j): return j.text))
		# What lies in the toy room
		q.balls = mix(r, d.colors).slice(0, 4)
		for j in q.jobs: if j.do == "ball" and not j.color in q.balls: q.balls[r.randi() % 4] = j.color
		q.toys = [w] + mix(r, d.what.filter(func(x): return x != w)).slice(0, 2)
		q.toys = mix(r, q.toys)
		q.lines = ["do_read"]
		return q)

# ---------------------------------------------------------------- Word Monster
static func monster(level: int, salt := 0) -> Array:
	return Kit.rounds("monster", level, salt, 4 if level > 1 else 3, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var d: Dictionary = rk().data()
		var q := {kind = "monster", how = "one", pics = false, sign = "", std = [["L.K.5a"], ["L.K.5b"], ["L.1.5b"], ["L.1.5d"], ["L.2.4d"], ["L.2.4b"]][level - 1]}
		match level:
			1:
				var g := r.randi() % (d.groups as Array).size()
				var of: Dictionary = d.groups[g]
				# Things that could go in two groups never come together
				var clash := {"things that go": ["things with wheels", "things in the sky"], "things with wheels": ["things that go"], "things in the sky": ["things that go", "animals"], "animals": ["things in the sky"]}
				var bad: Array = []
				for o in mix(r, d.groups):
					if o.name == of.name or o.name in clash.get(of.name, []): continue
					for w in mix(r, o.words): if not w in of.words and not w in bad and bad.size() < 3 and not (of.name == "things in the sky" and w in ["rocket", "bird"]):
						bad.append(w)
						break
				q.how = "all"
				q.sign = of.name
				q.key = of.name
				q.pics = true
				q.good = mix(r, of.words).slice(0, 3)
				q.pile = mix(r, q.good + bad)
				q.lines = ["mg_%d" % g]
				return q
			2, 4:
				var from: Array = d.opposites if level == 2 else data().same
				var p: Array = mix(r, one(r, from))
				q.sign = p[0]
				q.key = p[0]
				q.lines = ["mn_opp" if level == 2 else "mn_same", say(p[0])]
				q.won = [say(p[0]), say(p[1])]
				var rest: Array = []
				for o in mix(r, from): if not p[0] in o and not p[1] in o: rest.append(one(r, o))
				return ask(r, q, p[1], rest.filter(func(w): return not (p[1] in ["cold", "chilly", "hot"] and w in ["hot", "cold", "chilly"])))
			3:
				var x: Dictionary = one(r, d.riddles)
				q.sign = x.text
				q.key = x.text
				q.pics = true
				q.lines = ["rd_%d" % int(x.say), "rs2_whatami"]
				q.won = [say(x.right)]
				return ask(r, q, x.right, x.wrong)
			5:
				var c: Array = one(r, d.compounds)
				var w: String = c[0] + c[1]
				q.sign = c[0] + " + " + c[1]
				q.key = w
				q.lines = [say(c[0]), "ui_plus", say(c[1]), "mn_two"]
				q.won = [say(w)]
				return ask(r, q, w, mix(r, d.compounds.filter(func(o): return o != c)).map(func(o): return o[0] + o[1]))
		var f: Array = one(r, d.fixes)
		var o: Array = one(r, d.fixes.filter(func(x): return x[2] != f[2] and x[1][0] != f[1][0]))
		q.sign = f[0]
		q.key = f[1]
		q.lines = ["rd_%d" % int(f[3])]
		q.won = [say(f[1])]
		return ask(r, q, f[1], [f[2], o[1]]))

# ---------------------------------------------------------------- Story Time
## Two stories in a level. Every page is a round that is only read, and every question is a round of its own.
static func storytime(level: int, salt := 0) -> Array:
	var r: RandomNumberGenerator = Kit.rng("storytime", level, 0)
	var ids: Array = mix(r, range((data().tales as Array).size()).filter(func(n): return int(data().tales[n].level) == level))
	var two := [ids[(salt * 2) % ids.size()], ids[(salt * 2 + 1) % ids.size()]]
	r = Kit.rng("storytime", level, salt)
	var out: Array = []
	for n in two:
		var s: Dictionary = data().tales[n]
		for a in s.asks:
			var q := {kind = "storytime", tale = n, how = "ask", ask_text = a.q, key = a.say, lines = [a.say], std = [a.std] + (["RL.2.1"] if a.std == "RL.2.3" else []), pics = a.pics, voices = {}}
			for k in 3: q.voices[a.answers[k]] = a.voices[k]
			out.append(ask(r, q, a.answers[0], [a.answers[1], a.answers[2]]))
		if s.order.size():
			var pile := mix(r, range(3))
			if pile == [0, 1, 2]: pile = [1, 2, 0]
			out.append({kind = "storytime", tale = n, how = "order", key = "order%d" % n, lines = ["ty_order"], std = ["RL.1.2", "RL.2.5"], pile = pile, ask_text = "What happened first?"})
	return out
