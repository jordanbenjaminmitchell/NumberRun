class_name Quiz
## Questions for beast battles, taken from the same ideas as the levels just played.
## draw says how the choices look: num, cents, clock, face, frac, shape or line.
const MODES := ["num", "clock", "big", "times", "puz", "frac", "meas", "count", "lab", "story", "thou", "spot", "abc", "ear", "word", "tale"]

static func make(mode: String, page: int, r: RandomNumberGenerator, shaky := {}) -> Dictionary:
	match mode:
		"clock": return clock(page, r) if page < 4 else day(r)
		"big": return big(page, r)
		"times": return times(page, r, shaky)
		"puz": return missing(page, r)
		"frac": return frac(page, r)
		"meas": return measure(page, r) if page < 4 else graphs(r) if page < 6 else measure(0, r)
		"count": return [nexts, nexts, bigger, nexts, teen, bigger][page].call(page, r)
		"lab": return missing(0, r) if page == 0 else num(r.randi_range(0, 1), r, shaky) if page == 1 else missing(r.randi_range(1, 2), r) if page == 2 else pairs(r) if page == 3 else missing(0, r) if page == 4 else num(1, r, shaky)
		"spot": return frac(1, r)
		"abc": return letter(page, r)
		"ear": return sound(page, r)
		"word": return reading(page, r)
		"tale": return meaning(page, r)
		"story": return missing(r.randi_range(0, 2), r) if page == 0 else big(3, r)
		"thou": return harbor(r) if page == 0 else trade(r) if page == 1 else big(1 if page == 2 else 0, r)
	return num(page, r, shaky)

static func pack(text: String, lines: Array, choices: Array, right: Variant, draw: String, fact: String, why: String, why_lines: Array) -> Dictionary:
	return {text = text, lines = lines, choices = choices, right = choices.find(right), draw = draw, fact = fact, why = why, why_lines = why_lines, pic = {}}

static func sum_quiz(a: int, d: int, r: RandomNumberGenerator, mode := "num") -> Dictionary:
	var sign_text := "+" if d > 0 else "\u2212"
	var side := "p" if d > 0 else "m"
	var lines: Array = ["ask_%d_%s%d" % [a, side, absi(d)]] if mode == "num" else ["wi_%d" % a, ("pl_%d" if d > 0 else "mi_%d") % absi(d)]
	var why: Array = ["eq_%d_%s%d" % [a, side, absi(d)]] if mode == "num" else ["now_%d" % (a + d)]
	var q := pack("%d %s %d = ?" % [a, sign_text, absi(d)], lines, Levels.choices(mode, a, d, r), a + d, "num", Levels.fact(mode, a, d), "%d %s %d = %d" % [a, sign_text, absi(d), a + d], why)
	q.pic = {hint = "frames" if mode == "num" else "rods", a = a, d = d}
	q.why_op = "sum"
	return q

static func num(page: int, r: RandomNumberGenerator, shaky: Dictionary) -> Dictionary:
	# Facts that were missed lately come first, some of the time
	if r.randf() < 0.45:
		var weak: Array = []
		for k in shaky:
			for s in ["+", "-"]:
				var two: PackedStringArray = k.split(s)
				if two.size() == 2 and two[0].is_valid_int() and two[1].is_valid_int():
					var a := int(two[0])
					var d := int(two[1]) * (1 if s == "+" else -1)
					var top := maxi(a, a + d)
					if a >= 1 and absi(d) in range(1, 11) and a + d >= 0 and top <= (10 if page == 0 else 20): weak.append([a, d])
		if not weak.is_empty():
			var w: Array = weak[r.randi() % weak.size()]
			return sum_quiz(w[0], w[1], r)
	for attempt in 200:
		var rec: Dictionary = Levels.NUM[clampi(page, 0, 3) * 6 + r.randi() % 6]
		var d: int = rec.d[r.randi() % rec.d.size()]
		var a := r.randi_range(1, rec.hi)
		if a + d < 0 or a + d > rec.hi or absi(d) > 10: continue
		if rec.has("ten") and page > 0 and (a - 10) * (a + d - 10) > 0 and r.randf() < 0.8: continue
		return sum_quiz(a, d, r)
	return sum_quiz(3, 2, r)

static func big(page: int, r: RandomNumberGenerator) -> Dictionary:
	if page == 3:   # coins
		var c: Array = [1, 5, 10, 25]
		var d: int = c[r.randi() % 4]
		var a: int = c[1 + r.randi() % 3] * r.randi_range(1, 3)
		if a + d > 100: a = 25
		var q := pack("%d\u00a2 + %d\u00a2 = ?" % [a, d], ["wi_%d" % a, "cpl_%d" % d], Levels.choices("big", a, d, r), a + d, "cents", Levels.fact("big", a, d), "%d\u00a2 + %d\u00a2 = %d\u00a2" % [a, d, a + d], ["cnow_%d" % (a + d)])
		q.pic = {hint = "rods", a = a, d = d}
		return q
	for attempt in 200:
		var d: int = [[10, 20, 30, -10, -20, 40], [10, 20, 1, 2, 3, 5, -10, -1, -2], [10, 5, 5, 10, 2]][page][r.randi() % [6, 9, 5][page]]
		var a: int = r.randi_range(1, 9) * 10 if page == 0 else r.randi_range(11, 89)
		if page == 2: a = r.randi_range(1, 95 / absi(d)) * absi(d)
		if a + d < 1 or a + d > 100 or not ResourceLoader.exists("res://voice/%s_%d.mp3" % ["pl" if d > 0 else "mi", absi(d)]): continue
		return sum_quiz(a, d, r, "big")
	return sum_quiz(20, 10, r, "big")

static func times(page: int, r: RandomNumberGenerator, shaky: Dictionary) -> Dictionary:
	var a := r.randi_range(2, [3, 4, 5, 6][page])
	var b: int = [[2, 3, 5], [2, 3, 4, 5], [2, 3, 5, 10], [2, 3, 4, 5, 6, 10]][page][r.randi() % [3, 4, 4, 6][page]]
	if r.randf() < 0.45:
		for k in shaky:
			var two: PackedStringArray = k.split("\u00d7")
			if two.size() == 2 and int(two[0]) in range(2, 7) and int(two[1]) in [2, 3, 4, 5, 6, 10]:
				a = int(two[0])
				b = int(two[1])
				if r.randf() < 0.5: break
	var q := pack("%d \u00d7 %d = ?" % [a, b], ["tq_%d_%d" % [a, b]], TimesKit.choices(a, b, r), a * b, "num", TimesKit.fact(a, b), "%d \u00d7 %d = %d" % [a, b, a * b], ["tm_%d_%d" % [a, b]])
	q.pic = {hint = "rows", a = a, d = b}
	q.why_op = "times"
	return q

## "7 + ? = 12": the thinking behind the scale, the tower and the tank.
static func missing(page: int, r: RandomNumberGenerator) -> Dictionary:
	var top: int = [10, 15, 20, 20][page]
	var n := r.randi_range(4 if page == 0 else 8, top)
	var b := r.randi_range(1, mini(10, n - 1))
	var a := n - b
	var out: Array = [b]
	for v in FracKit.mix(r, [b - 1, b + 1, b + 2, b - 2, a, b + 3]):
		if out.size() < 3 and v > 0 and v <= 20 and not out.has(v): out.append(v)
	out.sort()
	var q := pack("%d + ? = %d" % [a, n], ["mw_%d" % a, "mk_%d" % n], out, b, "num", Levels.fact("num", a, b), "%d + %d = %d" % [a, b, n], ["eq_%d_p%d" % [a, b]])
	q.pic = {hint = "frames", a = a, d = b}
	q.why_op = "missing"
	return q

## Which of three numbers is the biggest?
static func bigger(page: int, r: RandomNumberGenerator) -> Dictionary:
	if page == 2:
		var few: Array = FracKit.mix(r, range(1, 11)).slice(0, 3)
		return pack("Which is the biggest?", ["cr_which"], few, few.max(), "num", "comparing numbers", "%d is the biggest" % few.max(), ["n_%d" % few.max()])
	var top := 99 if r.randf() < 0.6 else 999
	var a := r.randi_range(top / 9, top)
	var out: Array = [a]
	# The same digits in another order, and the same first digit
	for v in [int(str(a).reverse()), a / 10 * 10 + (a + r.randi_range(1, 8)) % 10, r.randi_range(top / 9, top), r.randi_range(top / 9, top)]:
		if out.size() < 3 and not out.has(v) and v >= top / 9: out.append(v)
	var best: int = out.max()
	return pack("Which is the biggest?", ["cr_which"], FracKit.mix(r, out), best, "num", "comparing numbers", "%d is the biggest" % best, Kit.say_num(best))

## Which number comes next?
static func nexts(page: int, r: RandomNumberGenerator) -> Dictionary:
	var n := r.randi_range(3, 10 if page == 0 else 20 if page == 1 else 100)
	var out: Array = [n]
	for v in FracKit.mix(r, [n + 1, n - 4, n + 2, n + 10]): if out.size() < 3 and v > 0: out.append(v)
	return pack("%d, %d, ?" % [n - 2, n - 1], ["ro_next", "n_%d" % (n - 2), "n_%d" % (n - 1)], FracKit.mix(r, out), n, "num", "counting on", "%d, %d, %d" % [n - 2, n - 1, n], ["n_%d" % n])

## Ten and some more.
static func teen(_page: int, r: RandomNumberGenerator) -> Dictionary:
	var b := r.randi_range(1, 9)
	var out: Array = [b]
	for v in FracKit.mix(r, [b + 1, b - 1, b + 10, b + 2]): if out.size() < 3 and v > 0: out.append(v)
	var q := pack("10 + ? = %d" % (10 + b), ["te_part", "n_%d" % (10 + b)], FracKit.mix(r, out), b, "num", "ten and some more", "10 + %d = %d" % [b, 10 + b], ["n_10", "ui_and", "n_%d" % b, "te_makes", "n_%d" % (10 + b)])
	q.pic = {hint = "frames", a = 10, d = b}
	q.why_op = "missing"
	return q

## An hour later, over noon or not.
static func day(r: RandomNumberGenerator) -> Dictionary:
	var o: Dictionary = Kit.one(r, Kit.day(6, r.randi() % 100000))
	return pack("%s, %s later?" % [Kit.when(o.v), "1 hour" if o.hours == 1 else "2 hours"], o.lines, o.answers, o.answers[o.right], "num", "a.m. and p.m.", "It is " + Kit.when(o.to), Kit.say_when(o.to))

static func pairs(r: RandomNumberGenerator) -> Dictionary:
	var odd := r.randf() < 0.5
	var out: Array = []
	while out.size() < 3:
		var v := r.randi_range(1, 10) * 2 - (1 if (out.size() == 0) == odd else 0)
		if not out.has(v): out.append(v)
	var n: int = out[0]
	return pack("Which one is %s?" % ("odd" if odd else "even"), ["da_whichodd" if odd else "da_whicheven"], FracKit.mix(r, out), n, "num", "odd and even", "%d is %s" % [n, "odd" if odd else "even"], ["n_%d" % n, "da_odd" if odd else "da_even"])

static func harbor(r: RandomNumberGenerator) -> Dictionary:
	var h := r.randi_range(1, 9)
	var tn := r.randi_range(0, 9)
	var o := r.randi_range(1, 9)
	var n := h * 100 + tn * 10 + o
	var out: Array = [n]
	for v in [h * 100 + o * 10 + tn, o * 100 + tn * 10 + h, h * 100 + (tn + 1) % 10 * 10 + o, h * 100 + tn * 10 + o % 9 + 1]:
		if out.size() < 3 and not out.has(v): out.append(v)
	return pack(Kit.parts(n) + " = ?", ["hb_put"] + Kit.say_num(h * 100) + (["ui_plus", "n_%d" % (tn * 10)] if tn else []) + ["ui_plus", "n_%d" % o], FracKit.mix(r, out), n, "num", "hundreds, tens and ones", "%s = %d" % [Kit.parts(n), n], Kit.say_num(n))

static func trade(r: RandomNumberGenerator) -> Dictionary:
	var o: Dictionary = Kit.trade(2, r.randi() % 100000)[0]
	var q := pack("%d + %d = ?" % o.nums, o.lines, o.answers, o.n, "num", "trading tens", "%d + %d = %d" % [o.nums[0], o.nums[1], o.n], ["now_%d" % o.n])
	q.pic = {hint = "rods", a = o.nums[0], d = o.nums[1]}
	return q

# ---------------------------------------------------------------- the reading world
## Letters by name: the little one for a big one, or the one that comes next.
static func letter(page: int, r: RandomNumberGenerator) -> Dictionary:
	var o: Dictionary = Kit.one(r, Kit.train(3 if page == 1 or r.randf() < 0.5 else 4, r.randi() % 100000))
	var out: Array = o.answers.slice(0, 3)
	if not o.answers[o.right] in out: out[r.randi() % 3] = o.answers[o.right]
	var next: bool = o.how == "row"
	var w: String = o.want
	return pack("%s, ?" % ", ".join(o.row.slice(0, 4).map(func(c): return c.to_upper())) if next else "Little %s?" % w.to_upper(), o.lines, out.map(func(c): return c.to_upper()) if next else out, w.to_upper() if next else w, "word", "letters", "That is %s" % (w.to_upper() if next else w), ["lt_" + w])

## The first sound of a word, a rhyme, or how many beats.
static func sound(page: int, r: RandomNumberGenerator) -> Dictionary:
	if page == 1:
		var o: Dictionary = Kit.one(r, Kit.rhyme(1, r.randi() % 100000))
		return pack("Rhymes with %s?" % o.sign, o.lines, o.answers, o.answers[o.right], "pic", "rhymes", "%s, %s" % [o.sign, o.answers[o.right]], o.won)
	if page == 2:
		var o: Dictionary = Kit.one(r, Kit.drum(6, r.randi() % 100000))
		return pack("%d beat%s?" % [o.n, "" if o.n == 1 else "s"], o.lines, o.answers, o.answers[o.right], "pic", "beats in words", o.word, [Abc.say(o.word), "n_%d" % o.n])
	var o: Dictionary = Kit.one(r, Kit.bubbles(3, r.randi() % 100000))
	var out: Array = o.answers.slice(0, 3)
	var c: String = o.answers[o.right]
	if not c in out: out[r.randi() % 3] = c
	var q := pack("_" + o.word.substr(c.length()), o.lines, out, c, "word", "letter sounds", o.word, ["bb_says", "sd_" + o.sound, Abc.say(o.word)])
	q.why_lines = [Abc.say(o.word)]
	return q

## Read a word and find its picture, or hear a word and find it written.
static func reading(page: int, r: RandomNumberGenerator) -> Dictionary:
	if page == 0:
		var o: Dictionary = Kit.one(r, Kit.slide(r.randi_range(1, 4), r.randi() % 100000))
		return pack(o.word, ["rs2_readit"], o.answers, o.word, "pic", "reading words", o.word, [Abc.say(o.word)])
	var o: Dictionary = Kit.one(r, Kit.glow([1, 2, 3, 4][page], r.randi() % 100000))
	var out: Array = o.answers.slice(0, 3)
	if not o.word in out: out[r.randi() % 3] = o.word
	return pack("Which word?", o.lines, out, o.word, "word", "sight words", o.word, [Abc.say(o.word)])

## Opposites, riddles, and words that mean the same.
static func meaning(page: int, r: RandomNumberGenerator) -> Dictionary:
	var l: int = [2, 3, 4, 3][page]
	var o: Dictionary = Kit.one(r, Kit.monster(l, r.randi() % 100000))
	var w: String = o.answers[o.right]
	return pack(o.sign if l == 3 else ("Opposite of %s?" if l == 2 else "Same as %s?") % o.sign, o.lines, o.answers, w, "pic" if l == 3 else "word", "what words mean", w, o.won)

## Reading a bar graph.
static func graphs(r: RandomNumberGenerator) -> Dictionary:
	var o := Kit.garden(4, r.randi() % 100000)[0] as Dictionary
	var a: int = o.counts[o.ask.on[0]]
	var b: int = o.counts[o.ask.on[1]]
	var out: Array = o.ask.answers
	var who := "%s and %s: how many more?" % [Kit.PLURAL[o.things[o.ask.on[0]]].left(1).to_upper() + Kit.PLURAL[o.things[o.ask.on[0]]].substr(1), Kit.PLURAL[o.things[o.ask.on[1]]]]
	var q := pack(who if who.length() < 36 else "How many more?", ["gg_more"], out, a - b, "num", "bar graphs", "%d \u2212 %d = %d" % [a, b, a - b], ["n_%d" % (a - b)])
	q.pic = {show = "bars", a = a, b = b, things = [o.things[o.ask.on[0]], o.things[o.ask.on[1]]]}
	return q

static func two_bars(ci: CanvasItem, p: Dictionary, c: Vector2) -> void:
	for i in 2:
		var n: int = [p.a, p.b][i]
		var y := c.y - 44 + i * 74
		load("res://scripts/Act.gd").pin(ci, "e_" + p.things[i], Vector2(c.x - 190, y), 58)
		for k in n: ci.draw_rect(Rect2(c.x - 148 + k * 52, y - 25, 49, 50), Color(["c4472d", "2f5d8a"][i]))
	for k in 9: ci.draw_line(Vector2(c.x - 149 + k * 52, c.y - 76), Vector2(c.x - 149 + k * 52, c.y + 62), Color(Art.INK, 0.2), 2)

static func clock(page: int, r: RandomNumberGenerator) -> Dictionary:
	var step: int = [30, 15, 5, 5][page] if page < 3 else [30, 15, 5][r.randi() % 3]
	var v: int = r.randi_range(0, 720 / step - 1) * step
	var d := 0
	if page == 1 and r.randf() < 0.6: d = [30, 60, 15][r.randi() % 3]
	if page == 2 and r.randf() < 0.6: d = [-30, -60, -15, 30][r.randi() % 4]
	var to := posmod(v + d, 720)
	var out: Array = [to]
	for w in FracKit.mix(r, [to + 60, to - 60, to + 30, to + 15 if step < 30 else to + 90, to - 30, to + 5 if step < 15 else to + 60]):
		if out.size() < 3 and not out.has(posmod(w, 720)): out.append(posmod(w, 720))
	out.sort()
	var faces := page == 3
	var lines: Array = ["whattime"] if d == 0 else ["tis_%d" % v, "t_%s%d" % ["p" if d > 0 else "m", absi(d)], "asktime"]
	if faces: lines = ["tget_%d" % v]
	var text: String = "What time is it?" if d == 0 else "%s %s" % ["+" if d > 0 else "\u2212", "1 hour" if absi(d) == 60 else "%d min" % absi(d)]
	if faces: text = Levels.show("clock", v)
	var q := pack(text, lines, out, to, "face" if faces else "clock", "", "It is %s" % Levels.show("clock", to), ["tis_%d" % to])
	if d: q.fact = Levels.fact("clock", v, d)
	if not faces: q.pic = {show = "clock", v = v}
	return q

static func frac(page: int, r: RandomNumberGenerator) -> Dictionary:
	match page:
		1:
			# Flat and solid shapes, the ones already met in Shape Names and a few more
			var from: Array = ShapeKit.ORDER.slice(0, 18)
			var want: String = from[r.randi() % from.size()]
			var cards: Array = ShapeKit.others(want, from, 2, true, r)
			cards.append(want)
			return pack("Find the %s" % ShapeKit.title(want), ["sq_" + want], FracKit.mix(r, cards), want, "shape", ShapeKit.title(want), "That is the %s" % ShapeKit.title(want), ["sn_" + want])
		2:
			var o := FracKit.round_for("line", {hard = r.randi() % 2}, r)
			return pack("Which fold matches?", ["lineq"], o.cards, o.cards[o.right], "line", "matching halves", "Both halves match", ["lineyes"])
	if page == 4 and r.randf() < 0.66:
		var o := FracKit.round_for("add" if r.randf() < 0.5 else "sub", {d = [5, 6, 8]}, r)
		var sum := "%d/%d %s %d/%d = %d/%d" % [o.a, o.b, "+" if o.kind == "add" else "\u2212", o.c, o.b, o.n, o.b]
		var s := pack(sum.get_slice("=", 0) + "= ?", o.lines, o.answers, [o.n, o.b], "frac", "adding fractions" if o.kind == "add" else "taking away fractions", sum, ["fn_%d_%d" % [o.n, o.b]])
		s.pic = {show = "fsum", kind = o.kind, a = o.a, b = o.b, c = o.c, n = o.n, food = o.food}
		return s
	if page == 4 or page == 3 and r.randf() < 0.4:
		var o := FracKit.round_for("sizes", {}, r) if page == 4 else FracKit.round_for("compare", {same = true} if r.randf() < 0.5 else {}, r)
		var best: Array = o.cards[o.right]
		var low: Array = o.cards[1 - o.right]
		var s := pack("Which is more?", ["cmpq"], o.cards, best, "frac", "comparing fractions", "%d/%d is more than %d/%d" % [best[0], best[1], low[0], low[1]], ["fn_%d_%d" % best])
		s.pic = {show = "fpair", cards = o.cards}
		return s
	var n := FracKit.round_for("name", {d = [3, 4]} if page == 0 else {d = [3, 4, 5, 6, 8]}, r)
	var q := pack("What part is colored?", ["nameq"], n.answers, [n.a, n.b], "frac", "%d/%d" % [n.a, n.b], "%d of %d equal parts" % [n.a, n.b], ["fn_%d_%d" % [n.a, n.b]])
	q.pic = {show = "model", food = n.food, a = n.a, b = n.b}
	return q

## Reading a ruler, a scale, a jug or a thermometer, or trading one unit for another.
static func measure(page: int, r: RandomNumberGenerator) -> Dictionary:
	if page == 2 and r.randf() < 0.45:
		var id: String = MeasKit.TRADE.keys()[r.randi() % 4]
		var tr: Array = MeasKit.TRADE[id]
		return pack("%ss in a %s?" % [tr[0].capitalize(), tr[1]], ["trade_" + id], MeasKit.near(tr[2], 1, 8, r, 1, 4 if tr[2] == 2 else 2), tr[2], "num", "cups to gallons", "%d %ss = 1 %s" % [tr[2], tr[0], tr[1]], ["did_" + id])
	var kind: String = ["read", "dial", "level", "temp"][page]
	var o := MeasKit.round_for(kind, [{top = 9}, {top = [10, 20][r.randi() % 2]}, {top = 8}, {step = 10}][page], r)
	var n: int = o.h / 2 if kind in ["read", "level"] else o.n
	var ans: Array = o.answers.map(func(v): return v / 2) if kind in ["read", "level"] else o.answers
	var q := pack(["How many inches?", "How many pounds?", "How many cups?", "How warm is it?"][page], [o.line], ans, n, "degrees" if page == 3 else "num", ["inches", "pounds", "cups", "temperature"][page],
		["%d %s" % [n, "inch" if n == 1 else "inches"], "%d %s" % [n, "pound" if n == 1 else "pounds"], "%d %s" % [n, "cup" if n == 1 else "cups"], "%d\u00b0F" % n][page], [["in_%d", "lb_%d", "cup_%d", "deg_%d"][page] % n])
	q.pic = {show = ["ruler", "dial", "jug", "thermo"][page], n = n, pic = o.get("pic", ""), top = o.get("top", 10), unit = "lb"}
	return q

## The picture that goes with a question, on a card of its own.
static func scene(ci: CanvasItem, p: Dictionary, c: Vector2) -> void:
	match p.show:
		"bars", "squares", "rows": Art.panel(ci, Rect2(c - Vector2(330, 120), Vector2(660, 240)), Art.CREAM)
		_: Art.panel(ci, Rect2(c - Vector2(170, 122), Vector2(340, 244)), Art.CREAM)
	match p.show:
		"clock": Art.clock(ci, c, 100, p.v, true, false)
		"bars": two_bars(ci, p, c + Vector2(-30, 8))
		"model": Geo.model(ci, p.food, c, 94.0 if p.food == "circle" else 60.0, range(int(p.b)).map(func(i): return i < p.a))
		"rows":
			var cell: float = minf(46, 208.0 / p.a)
			for y in int(p.a): for k in int(p.d): Art.ball(ci, c + Vector2(k + 0.5 - p.d / 2.0, y + 0.5 - p.a / 2.0) * cell, cell * 0.38, Color(["e07a2f", "3f74a3"][y % 2]))
		"squares":
			var w := 62.0
			var x: float = c.x - w * p.n / 2.0
			Gauge.lying(ci, p.pic, x, c.y - 8, w * p.n, 92)
			for i in int(p.n): Geo.cut(ci, PackedVector2Array([Vector2(x + i * w + 2, c.y + 22), Vector2(x + i * w + w - 2, c.y + 22), Vector2(x + i * w + w - 2, c.y + 78), Vector2(x + i * w + 2, c.y + 78)]), Color("57a69a") if i % 2 == 0 else Color("2a7f7a"), 4)
		_: Gauge.small(ci, p, c)

## What a choice looks like. r is about half its height.
static func paint(ci: CanvasItem, c: Vector2, draw: String, v: Variant, r: float) -> void:
	match draw:
		"num": Art.text(ci, str(v), c, int(r * 1.25), Color.WHITE, 8)
		"word":
			var px := int(r * 1.3)
			while px > 16 and Art.read.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r * 3.3: px -= 2
			if ci is Btn: ci.drawn(v)
			ci.draw_string(Art.read, c + Vector2(-Art.read.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, px * 0.34), v, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Art.CREAM)
		"pic":
			if ci is Btn: ci.set_meta("read", v)
			var tx := Art.pic("e_" + v)
			var z := tx.get_size() * r * 1.85 / maxf(tx.get_width(), tx.get_height())
			ci.draw_texture_rect(tx, Rect2(c - z / 2, z), false)
		"tool":
			var tx := Art.pic("tool_" + v)
			var z := tx.get_size() * r * 1.8 / maxf(tx.get_width(), tx.get_height())
			ci.draw_texture_rect(tx, Rect2(c - z / 2, z), false)
		"degrees": Art.text(ci, "%d\u00b0" % v, c, int(r * 1.0), Color.WHITE, 8)
		"cents": Art.text(ci, "%d\u00a2" % v, c, int(r * 1.0), Color.WHITE, 8)
		"clock": Art.text(ci, Levels.show("clock", v), c, int(r * 0.9), Color.WHITE, 8)
		"face": Art.clock(ci, c, r, v, true, false)
		"frac": Geo.fraction(ci, v[0], v[1], c, r * 0.86, Color.WHITE)
		"shape":
			ShapeKit.draw(ci, v, c, r * 0.84, Time.get_ticks_msec() * 0.001, "e9b23b")
		"line":
			var k := r / 128.0
			Geo.cut(ci, Geo.shape(v[0], c, Vector2(v[1], v[2]) * k), Color("e9b23b"), 3)
			var u := Vector2.from_angle(deg_to_rad(v[5]))
			var o := c + Vector2(v[3] * v[1], v[4] * v[2]) * k
			Geo.dashes(ci, o - u * 130 * k, o + u * 130 * k, Art.INK, 4)

## Pictures that help after a miss: ten frames, rods or rows. mid is the middle of the picture.
static func hint(ci: CanvasItem, p: Dictionary, mid: Vector2) -> void:
	match p.get("hint", ""):
		"frames":
			var cell := 30.0
			var top := maxi(p.a, p.a + p.d)
			var frames := 1 if top <= 10 else 2
			for f in frames:
				var o := mid + Vector2((f - frames / 2.0) * (cell * 5 + 24) + 12, -cell)
				Art.panel(ci, Rect2(o - Vector2(8, 8), Vector2(cell * 5 + 16, cell * 2 + 16)), Art.CREAM)
				for i in 10:
					var n: int = f * 10 + i
					var c := o + Vector2(i % 5 + 0.5, i / 5 + 0.5) * cell
					ci.draw_circle(c, cell * 0.38, Color(0, 0, 0, 0.1), true, -1, true)
					if n < mini(p.a, p.a + p.d): Art.ball(ci, c, cell * 0.38, Color("e07a2f"))
					elif n < top:
						Art.ball(ci, c, cell * 0.38, Color("3f74a3") if p.d > 0 else Color("d8cfbd"))
						if p.d < 0: ci.draw_line(c - Vector2(8, 8), c + Vector2(8, 8), Color("c4472d"), 4, true)
		"rods":
			var x := mid.x - 230
			Art.panel(ci, Rect2(mid - Vector2(250, 44), Vector2(500, 88)), Art.CREAM)
			for part in [[mini(p.a, p.a + p.d), Color("e07a2f")], [absi(p.d), Color("3f74a3") if p.d > 0 else Color("cbbfa9")]]:
				for i in part[0] / 10:
					ci.draw_rect(Rect2(x, mid.y - 30, 12, 60), part[1])
					for k in range(1, 10): ci.draw_line(Vector2(x, mid.y - 30 + k * 6), Vector2(x + 12, mid.y - 30 + k * 6), Color(Art.INK, 0.4), 1)
					x += 16
				for i in part[0] % 10: Art.ball(ci, Vector2(x + 8 + (i / 3) * 18, mid.y - 20 + (i % 3) * 20), 8, part[1])
				x += (18 * ((part[0] % 10 + 2) / 3)) + 18
		"rows":
			var cell := minf(30, 130.0 / p.a)
			Art.panel(ci, Rect2(mid - Vector2(p.d, p.a) * cell / 2 - Vector2(12, 12), Vector2(p.d, p.a) * cell + Vector2(24, 24)), Art.CREAM)
			for y in int(p.a): for x in int(p.d): Art.ball(ci, mid + Vector2(x + 0.5 - p.d / 2.0, y + 0.5 - p.a / 2.0) * cell, cell * 0.36, Color(["e07a2f", "3f74a3"][y % 2]))
