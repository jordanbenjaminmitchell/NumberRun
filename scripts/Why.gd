class_name Why
## What probably happened when a math answer was wrong, in one short sentence, so the child hears about their own answer.
## Every reason is {key, text, lines, mine, sign, a, b}. key picks the picture on the card, text is written, lines are spoken.
## No reason ever says the right answer. When nothing fits, the reason is empty and the game says what it always said.
const TIMES := "\u00d7"
const MINUS := "\u2212"

static func num(n: int) -> Array: return Kit.say_num(n)
static func turned(n: int) -> int: return n % 10 * 10 + n / 10
static func make(key: String, text: String, lines: Array, more := {}) -> Dictionary:
	var out := {key = key, text = text, lines = lines}
	out.merge(more)
	return out

## a + b or a - b, and the answer that was given.
static func sum(a: int, op: String, b: int, said: int) -> Dictionary:
	var plus := op == "+"
	var n := a + b if plus else a - b
	if said == n: return {}
	var about := {a = a, b = b, sign = "+" if plus else MINUS}
	var from := maxi(a, b) if plus else a
	var small := mini(a, b) if plus else b
	# One off: the number they stand on was counted as the first hop
	# With a hop of only one, saying where it goes would be the answer
	if small > 1 and small <= 10 and said == (n - 1 if plus else n + 1):
		var first := from + (1 if plus else -1)
		return make("close", "So close! You are on %d. The first hop goes to %d." % [from, first], ["wh_close"] + num(from) + ["wh_hop"] + num(first), about.merged({from = from, by = small, way = 1 if plus else -1}))
	if small > 0 and small <= 10 and said == (n + 1 if plus else n - 1):
		return make("over", "So close! That is one hop too many.", ["wh_over"], about.merged({from = from, by = small, way = 1 if plus else -1}))
	if plus:
		if b > 0 and said == absi(a - b): return make("op", "You took away. This sign says add.", ["wh_took"], about.merged({mine = "%d %s %d = %d" % [maxi(a, b), MINUS, mini(a, b), said]}))
		if said == a or said == b: return make("part", "That is only one part. Put both parts together.", ["wh_onepart"], about)
	else:
		if said == a + b: return make("op", "You added. This sign says take away.", ["wh_plus"], about.merged({mine = "%d + %d = %d" % [a, b, said]}))
		if said == b: return make("gone", "%d went away. How many are left?" % b, ["wh_gone"], about)
		if said == a: return make("gone", "Nothing went away yet. Take away %d." % b, ["wh_none"], about)
		if a >= 20 and b % 10 > a % 10 and said == (a / 10 - b / 10) * 10 + b % 10 - a % 10: return make("trade", "%d ones are not enough. Open a ten first." % (a % 10), ["wh_trade"], about)
	return digits(n, said, about)

## The right digits in the wrong place, or one ten too many or too few.
static func digits(n: int, said: int, about: Dictionary) -> Dictionary:
	if n >= 10 and n < 100 and said >= 10 and said < 100 and said == turned(n): return make("turned", "The numbers got turned around. Tens come first.", ["wh_turned"], about.merged({said = said}))
	if said == n - 10 and n >= 10: return make("tens", "The ones are right! There is one more ten.", ["wh_ten_less"], about)
	if said == n + 10: return make("tens", "The ones are right! That is one ten too many.", ["wh_ten_more"], about)
	return {}

## a groups of b.
static func times(a: int, b: int, said: int) -> Dictionary:
	var n := a * b
	if said == n: return {}
	var about := {a = a, b = b, sign = TIMES}
	if said == a + b: return make("groups", "You added %d and %d. Make %d groups of %d." % [a, b, a, b], ["ya_%d_%d" % [a, b], "wh_times", "gr_%d_%d" % [a, b]], about.merged({mine = "%d + %d = %d" % [a, b, said], show = [a, b]}))
	for d in [-1, 1]:
		if said == (a + d) * b and a + d > 0: return make("groups", "That is %d %s of %d. We need %d." % [a + d, "group" if a + d == 1 else "groups", b, a], ["tg_%d_%d" % [a + d, b], "wh_need"] + num(a), about.merged({show = [a + d, b]}))
	for d in [-1, 1]:
		if said == a * (b + d) and b + d > 0: return make("groups", "That is %d groups of %d. Every group has %d." % [a, b + d, b], ["tg_%d_%d" % [a, b + d], "wh_every"] + num(b), about.merged({show = [a, b + d]}))
	if absi(said - n) == 1: return make("groups", "So close! Count by %ds, %d times." % [b, a], ["wh_near", "gr_%d_%d" % [a, b]], about.merged({show = [a, b]}))
	if said == a or said == b: return make("groups", "That is one number. Make %d groups of %d." % [a, b], ["wh_onenumber", "gr_%d_%d" % [a, b]], about.merged({show = [a, b]}))
	return digits(n, said, about.merged({show = [a, b]}))

## a + ? = n.
static func missing(a: int, n: int, said: int) -> Dictionary:
	var v := n - a
	if said == v: return {}
	var about := {a = a, b = v, n = n, sign = "?"}
	if said == a + n: return make("whole", "You added them. %d is already everything." % n, ["wh_all"], about)
	if said == n: return make("whole", "%d is everything. How much is still missing?" % n, ["wh_whole"], about)
	if v <= 10 and said == v + 1: return make("close", "So close! You are on %d. The first hop goes to %d." % [a, a + 1], ["wh_close"] + num(a) + ["wh_hop"] + num(a + 1), about.merged({from = a, by = v, way = 1}))
	if said == a: return make("whole", "We know that part already. How much is still missing?", ["wh_known"], about)
	if v <= 10 and said == v - 1: return make("whole", "So close! One more hop to get to %d." % n, ["wh_onehop"], about)
	return digits(v, said, about)

## A story problem, by what happened in it. how and unknown come from data/stories.json.
static func story(q: Dictionary, said: int) -> Dictionary:
	if q.how == "split" or said == q.n: return {}
	var known: Array = q.nums.duplicate()
	known.erase(q.n)
	if known.size() > 2:
		if said in known: return {}
		return make("story", "One part of the story is left out.", ["wh_left_out"]) if skipped(q, known, said) else digits(q.n, said, {})
	var x: int = known[0]
	var y: int = known[1]
	var plus: bool = q.n == x + y
	if plus and said == absi(x - y):
		match q.how + q.unknown:
			"suba": return make("story", "You took away. Before that, there were more.", ["wh_s_before"])
			"compbig": return make("story", "You took away. But this one has more.", ["wh_s_more"])
		return make("story", "You took away. In this story, they go together.", ["wh_s_join"])
	if not plus and said == x + y:
		match q.how + q.unknown:
			"subc": return make("story", "You added. In this story, some went away.", ["wh_s_away"])
			"compd": return make("story", "You added. How big is the gap between them?", ["wh_s_gap"])
			"compsmall": return make("story", "You added. But this one has fewer.", ["wh_s_fewer"])
		return make("story", "You added. The big number is already everything.", ["wh_all"])
	if absi(said - q.n) == 1: return make("story", "So close! Only one away.", ["wh_one_away"])
	return digits(q.n, said, {})

## True when the answer comes out by forgetting one number, or by turning one sign around.
static func skipped(q: Dictionary, known: Array, said: int) -> bool:
	var signs: Array = [1, 1, 1]
	if q.how == "two": signs = [1, 1 if q.unknown[0] == "+" else -1, 1 if q.unknown[1] == "+" else -1]
	for k in 3:
		var got := 0
		for j in 3: if j != k: got += signs[j] * known[j]
		if got == said: return true
	return false

## Two things happened, written as "12 - 5 + 4 = 11". Did the second one get lost?
static func steps(sum_text: String, said: int) -> Dictionary:
	var side := sum_text.split(" = ")
	if side.size() != 2: return {}
	var w := side[0].replace(MINUS, "-").replace("  ", " ").split(" ")
	var got := int(w[0])
	for i in range(1, w.size() - 1, 2):
		if i > 1 and said == got: return make("story", "That is only the first part. Then one more thing happened.", ["wh_first_part"])
		if not w[i] in ["+", "-"]: return {}
		got += int(w[i + 1]) * (1 if w[i] == "+" else -1)
	if w.size() == 3: return story({how = "sub" if w[1] == "-" else "add", unknown = "c", n = got, nums = [int(w[0]), int(w[2]), got]}, said)
	if absi(said - got) == 1: return make("story", "So close! Only one away.", ["wh_one_away"])
	return digits(got, said, {})

## A question in a battle with a beast.
static func quiz(q: Dictionary, said: Variant) -> Dictionary:
	if not said is int or q.get("why_op", "") == "": return {}
	match q.why_op:
		"sum": return sum(q.pic.a, "+" if q.pic.d > 0 else "-", absi(q.pic.d), said)
		"times": return times(q.pic.a, q.pic.d, said)
		"missing": return missing(q.pic.a, q.pic.a + q.pic.d, said)
	return {}

# ---------------------------------------------------------------- the picture on the card
## Drawn on a reminder card (Tip.gd), with its middle on c.
static func paint(ci: CanvasItem, w: Dictionary, c: Vector2, t: float) -> void:
	if w.sign == TIMES and w.key != "turned": return rings(ci, w, c)
	match w.key:
		"close", "over": hops(ci, w, c, t)
		"groups": rings(ci, w, c)
		"op": op(ci, w, c)
		"part", "gone", "whole": dots(ci, w, c)
		"tens", "trade", "turned": tens(ci, w, c)

const ONE := Color("e07a2f")
const TWO := Color("2a7f7a")
const NO := Color("c4472d")

static func ask(ci: CanvasItem, w: Dictionary, at: Vector2, px: int) -> void:
	Art.text(ci, "%d + ? = %d" % [w.a, w.n] if w.sign == "?" else "%d %s %d = ?" % [w.a, w.sign, w.b], at, px, Art.INK)

## Stones on a line. The child stands on the first one, and every hop is counted.
static func hops(ci: CanvasItem, w: Dictionary, c: Vector2, _t: float) -> void:
	var many: int = w.by
	var gap := minf(92, 560.0 / many)
	var x0 := c.x - gap * many / 2
	var y := c.y + 44
	ci.draw_line(Vector2(x0 - 24, y), Vector2(x0 + gap * many + 24, y), Color("d8cbb0"), 8)
	for i in many + 1:
		var p := Vector2(x0 + i * gap, y)
		if i:
			var arch := PackedVector2Array()
			for z in 13: arch.append(p + Vector2(-gap * (1 - z / 12.0), -30 - sin(z / 12.0 * PI) * minf(34, gap * 0.45)))
			ci.draw_polyline(arch, ONE, 5, true)
			Art.text(ci, str(i), p - Vector2(gap / 2, 30 + minf(34, gap * 0.45) + 18), 26, Color("b55a1c"))
		ci.draw_circle(p, minf(24, gap * 0.36), TWO if i == 0 else Color("efe3c6"), true, -1, true)
		# The last stone keeps its secret
		var v: int = w.from + i * w.way
		Art.text(ci, "?" if i == many else str(v), p, int(minf(25, gap * 0.42)), Art.CREAM if i == 0 else Art.INK)

## Rings with dots in them. Dashed is a ring that is missing, crossed out is one too many.
static func rings(ci: CanvasItem, w: Dictionary, c: Vector2) -> void:
	var has: int = w.show[0]
	var many := maxi(w.a, has)
	var gap := minf(118, 620.0 / many)
	var r := gap * 0.45
	ask(ci, w, c + Vector2(0, -70), 44)
	for i in many:
		var p := Vector2(c.x + (i - (many - 1) / 2.0) * gap, c.y + 26)
		if i >= has:
			for k in 12: ci.draw_arc(p, r, k * TAU / 12, (k + 0.6) * TAU / 12, 4, NO, 4, true)
			continue
		ci.draw_circle(p, r, Color("efe3c6"), true, -1, true)
		ci.draw_arc(p, r, 0, TAU, 36, NO if i >= w.a else Color("a8713f"), 4, true)
		var each: int = maxi(w.show[1], w.b)
		for k in each:
			var ring := 6 if each > 6 else each
			var q := p if each == 1 else p + Vector2.from_angle(TAU * (k % ring) / (ring if k < ring else each - ring) - PI / 2) * r * (0.62 if k < ring else 0.26)
			var s := r * (0.2 if each < 7 else 0.15)
			if k >= w.show[1]: ci.draw_arc(q, s, 0, TAU, 12, NO, 3, true)
			else: ci.draw_circle(q, s, NO if k >= w.b else ONE, true, -1, true)
		if i >= w.a: ci.draw_line(p + Vector2(-r, r) * 0.75, p + Vector2(r, -r) * 0.75, NO, 6, true)

## What they did, crossed out, and what it asks.
static func op(ci: CanvasItem, w: Dictionary, c: Vector2) -> void:
	Art.text(ci, w.mine, c + Vector2(-30, -48), 46, Color("8d867b"))
	var x := c.x - 30 + Art.font.get_string_size(w.mine, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x / 2 + 40
	for s in [-1, 1]: ci.draw_line(Vector2(x - 15, c.y - 48 - 15 * s), Vector2(x + 15, c.y - 48 + 15 * s), NO, 8, true)
	ask(ci, w, c + Vector2(0, 34), 66)
	# A ring around the sign
	var all: String = "%d %s %d = ?" % [w.a, w.sign, w.b]
	var before := Art.font.get_string_size("%d " % w.a, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x
	var sign_w := Art.font.get_string_size(w.sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x
	ci.draw_arc(Vector2(c.x - Art.font.get_string_size(all, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x / 2 + before + sign_w / 2, c.y + 34), 29, 0, TAU, 40, NO, 6, true)

## Up to twenty dots: two parts, one that went away, or one that is still missing.
static func dots(ci: CanvasItem, w: Dictionary, c: Vector2) -> void:
	ask(ci, w, c + Vector2(0, -70), 44)
	var total: int = w.a + w.b if w.sign != MINUS else w.a
	if total > 20: return tens(ci, w, c + Vector2(0, 16), false)
	var cell := 48.0
	var across := mini(10, total)
	for i in total:
		var p := c + Vector2((i % 10 - (across - 1) / 2.0) * cell, 4 + (i / 10) * cell + (24 if total <= 10 else 0))
		var second: bool = i >= (w.a if w.sign != MINUS else w.a - w.b)
		if w.sign == "?" and second:
			ci.draw_arc(p, 17, 0, TAU, 20, NO, 4, true)
			continue
		ci.draw_circle(p, 18, (TWO if w.sign != MINUS else Color("d8cfbd")) if second else ONE, true, -1, true)
		if second and w.sign == MINUS: for s in [-1, 1]: ci.draw_line(p + Vector2(-11, -11 * s), p + Vector2(11, 11 * s), NO, 5, true)

## Tens and ones as blocks.
static func tens(ci: CanvasItem, w: Dictionary, c: Vector2, title := true) -> void:
	var Act: GDScript = load("res://scripts/Act.gd")
	if w.key == "turned":
		Art.text(ci, str(w.said), c + Vector2(-210, 0), 76, Color("8d867b"))
		Act.blocks(ci, c + Vector2(80, 6), w.said, 13)
		return
	if title: ask(ci, w, c + Vector2(0, -78), 40)
	if w.sign == MINUS or w.sign == TIMES: Act.blocks(ci, c + Vector2(0, 28), w.a if w.sign == MINUS else w.a * w.b % 100, 11)
	else:
		Act.blocks(ci, c + Vector2(-160, 28), w.a, 11)
		Art.text(ci, "+", c + Vector2(0, 28), 50, Art.INK)
		Act.blocks(ci, c + Vector2(160, 28), w.b, 11)
