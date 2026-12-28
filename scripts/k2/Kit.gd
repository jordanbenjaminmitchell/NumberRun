class_name Kit
## Questions for the K-2 activities, with nothing drawn here. Levels run from 1 to 6 in every place.
## Every round has kind, key (two rounds are never the same), std (the standards it practices) and lines (what the voice asks).

## A number said out loud, however big.
static func say_num(n: int) -> Array:
	return ["n_%d" % n] if n <= 100 else load("res://scripts/Mega.gd").say_number(n)

static func rng(name: String, level: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d-%d" % [name, level, salt])
	return r

static func one(r: RandomNumberGenerator, a: Array) -> Variant:
	return a[r.randi() % a.size()]

static func mix(r: RandomNumberGenerator, a: Array) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var x: Variant = b[i]
		b[i] = b[j]
		b[j] = x
	return b

## Makes many rounds that are all different.
static func rounds(name: String, level: int, salt: int, many: int, how: Callable) -> Array:
	var r := rng(name, level, salt)
	var out: Array = []
	for i in many:
		var q := {}
		for attempt in 60:
			q = how.call(r, i)
			if out.all(func(o): return o.key != q.key): break
		out.append(q)
	return out

## The right answer with two or three others, mixed or in order. bad may hold repeats and nonsense: those are skipped.
static func answers(r: RandomNumberGenerator, right: Variant, bad: Array, many := 3, sorted := true) -> Array:
	var out: Array = [right]
	for v in bad:
		if out.size() >= many: break
		if v is int and v < 0 or out.has(v): continue
		out.append(v)
	if sorted and right is int: out.sort()
	else: out = mix(r, out)
	return out

# ---------------------------------------------------------------- Crocodile River
static func croc(level: int, salt := 0) -> Array:
	return rounds("croc", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var a := 0
		var b := 0
		match level:
			1:
				a = r.randi_range(11, 50)
				b = r.randi_range(11, 50)
				if a / 10 == b / 10: b = (b + 10 - 11) % 40 + 11
			2, 3:
				a = r.randi_range(11, 98)
				match i % 3:
					0: b = a / 10 * 10 + (a % 10 + r.randi_range(1, 9)) % 10
					1: b = (a / 10 + r.randi_range(0, 7)) % 9 * 10 + 10 + a % 10
					2: b = a % 10 * 10 + a / 10 if a % 10 > 0 else a
			4:
				a = r.randi_range(100, 999)
				b = r.randi_range(100, 999)
				if i % 2: b = a % 10 * 100 + r.randi_range(0, 99) if a % 10 else r.randi_range(100, 999)
			5:
				a = r.randi_range(1, 9) * 100 + r.randi_range(1, 98)
				b = a / 100 * 100 + (a % 10 * 10 + a / 10 % 10 if i % 2 else r.randi_range(1, 98))
			6:
				a = r.randi_range(1, 9) * 100 + r.randi_range(1, 9) * 10
				b = a / 100 * 100 + a / 10 % 10
				if r.randf() < 0.4: b = a
				if r.randf() < 0.5:
					var x := a
					a = b
					b = x
		# Now and then they are the same, but not in the first round of the first level
		if level in [2, 3, 5] and i == 3 or level == 1 and i == 4: b = a
		var q := {kind = "croc", a = a, b = b, key = "%d %d" % [a, b], std = ["1.NBT.3" if maxi(a, b) < 100 else "2.NBT.4"], sign = "=" if a == b else (">" if a > b else "<"), by_sign = level >= 3, blocks = level in [1, 2, 4], forms = ["", ""]}
		if level == 6: q.forms = [parts(a), str(b)] if r.randf() < 0.5 else [str(a), parts(b)]
		q.lines = ["cr_sign" if q.by_sign else "cr_ask"]
		return q)

## 347 as 300 + 40 + 7. Zeros are left out.
static func parts(n: int) -> String:
	var out: PackedStringArray = []
	for p in [100, 10, 1]: if n / p % 10: out.append(str(n / p % 10 * p))
	return " + ".join(out)

## The place that decides which of two numbers is bigger: 100, 10 or 1, or 0 when they are the same.
static func deciding(a: int, b: int) -> int:
	for p in [100, 10, 1]: if a / p % 10 != b / p % 10: return p
	return 0

# ---------------------------------------------------------------- Dance Floor
const DANCERS := ["pig", "cow", "sheep", "duck", "dog", "cat", "rabbit", "mouse", "horse", "monkey", "turtle", "squirrel", "goat", "rooster", "elephant", "tiger", "giraffe", "dino", "trex", "hedgehog"]
static func dance(level: int, salt := 0) -> Array:
	return rounds("dance", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var kind: String = ["pair", "pair", "first", "num", "double", "one"][level - 1]
		var top: int = [9, 16, 18, 20, 20, 19][level - 1]
		var n := r.randi_range(3 if level == 1 else 5, top)
		# Odd and even take turns, but not in a way that can be guessed
		var want := (i + r.randi() % 2) % 2
		if n % 2 != want: n += 1 if n < top else -1
		if kind == "double": n = r.randi_range(2, 10) * 2
		if level == 6 and i % 2 == 0: kind = "num"
		var q := {kind = kind, n = n, key = "%s %d" % [kind, n], std = ["2.OA.3"], odd = n % 2 == 1, who = mix(r, DANCERS).slice(0, n)}
		match kind:
			"pair": q.lines = ["da_pair"]
			"first", "num": q.lines = ["n_%d" % n, "da_oddeven"] if kind == "num" else ["da_look", "da_oddeven"]
			"double":
				q.answers = answers(r, n / 2, mix(r, [n / 2 - 1, n / 2 + 1, n / 2 + 2, n / 2 - 2, n]))
				q.right = q.answers.find(n / 2)
				q.lines = ["n_%d" % n, "da_double"]
			"one": q.lines = ["n_%d" % n, "da_isodd" if q.odd else "da_iseven", "da_onemore"]
		return q)

# ---------------------------------------------------------------- Hundreds Harbor
static func harbor(level: int, salt := 0) -> Array:
	return rounds("harbor", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var kind: String = [["merge", "skip", "build", "skip"], ["build"], ["build"], ["skip"], ["forms"], ["worth", "regroup"]][level - 1][i % [4, 1, 1, 1, 1, 2][level - 1]]
		match kind:
			"merge": return {kind = kind, key = kind, std = ["2.NBT.1"], n = 100, lines = ["hb_merge"]}
			"build":
				var d: Array = [r.randi_range(1, 4), r.randi_range(1, 5), r.randi_range(1, 5)]
				if level == 1: d = [r.randi_range(2, 6), 0, 0]
				if level == 3: d[1 + r.randi() % 2] = 0
				var n: int = d[0] * 100 + d[1] * 10 + d[2]
				return {kind = kind, key = "b%d" % n, std = ["2.NBT.1", "2.NBT.3"], n = n, lines = ["hb_load"] + say_num(n)}
			"skip":
				var by: int = 100 if level == 1 else [5, 10, 100, 10][i % 4]
				var start: int = r.randi_range(0, 4) * 100 if by == 100 else r.randi_range(1, (980 - by * 5) / by) * by
				if level > 1 and by == 100 and r.randf() < 0.6: start += r.randi_range(1, 9) * 10
				# Going over a hundred is the hard part, so it comes up often
				if level > 1 and by < 100 and r.randf() < 0.6: start = r.randi_range(1, 9) * 100 - by * r.randi_range(1, 3)
				var gap := r.randi_range(2, 4)
				var list: Array = range(5).map(func(k): return start + k * by)
				var ans: int = list[gap]
				var out := answers(r, ans, mix(r, [ans + by, ans - by * 2, ans + 1, ans + (10 if by != 10 else 100), ans - 1]))
				return {kind = kind, key = "s%d-%d" % [start, by], std = ["2.NBT.2"], by = by, list = list, gap = gap, answers = out, right = out.find(ans), lines = ["hb_skip_%d" % by]}
			"forms":
				var n := r.randi_range(1, 9) * 100 + r.randi_range(0, 9) * 10 + r.randi_range(0, 9)
				if i % 2: n = n / 100 * 100 + (n % 10 if r.randf() < 0.5 else n / 10 % 10 * 10)
				if n % 100 == 0: n += r.randi_range(2, 9)
				var h := n / 100 * 100
				var bad: Array = [h + n % 10 * 10 + n / 10 % 10, n % 10 * 100 + n / 10 % 10 * 10 + n / 100 if n % 10 else h / 10 + n % 100, h + (n % 100 + 10) % 100]
				bad = bad.filter(func(x): return x != n and x >= 100 and x <= 999)
				while bad.size() < 3: bad.append(clampi(n + [10, 100, -100, 1][bad.size() + r.randi() % 2], 100, 999) if n < 890 else n - 10 - bad.size() * 90)
				var show: String = ["num", "parts", "words"][(i + r.randi() % 2) % 3]
				var pick: String = {num = "parts", parts = "num", words = "num"}[show]
				var out := answers(r, n, bad, 3, false)
				return {kind = kind, key = "f%d" % n, std = ["2.NBT.3"], n = n, show = show, pick = pick, answers = out, right = out.find(n), lines = ["hb_same"] + (say_num(n) if show != "num" else [])}
			"worth":
				var d: Array = mix(r, [1, 2, 3, 4, 5, 6, 7, 8, 9]).slice(0, 3)
				var at := r.randi() % 3
				var v: int = d[at] * [100, 10, 1][at]
				var out: Array = [d[at], d[at] * 10, d[at] * 100]
				return {kind = kind, key = "w%s%d" % [d, at], std = ["2.NBT.1"], n = d[0] * 100 + d[1] * 10 + d[2], at = at, answers = out, right = out.find(v), lines = ["hb_worth"]}
		var h := r.randi_range(2, 7)
		var tn := r.randi_range(11, 17)
		var n := h * 100 + tn * 10
		var out := answers(r, n, [h * 100 + tn, (h * 100 + tn * 10) - 100, h * 1000 + tn * 10, h * 100 + tn % 10 * 10])
		return {kind = "regroup", key = "r%d" % n, std = ["2.NBT.1"], h = h, tn = tn, n = n, answers = out, right = out.find(n), lines = ["hb_crates", "n_%d" % h, "hb_boxes", "n_%d" % tn, "hb_howmany"]})

# ---------------------------------------------------------------- Trading Post
static func digit(n: int, place: int) -> int:
	return n / [1, 10, 100][place] % 10

## How many trades adding these takes.
static func carries(nums: Array) -> int:
	var carry := 0
	var many := 0
	for p in 3:
		var s := carry
		for n in nums: s += digit(n, p)
		carry = s / 10
		if carry: many += 1
	return many

static func trade(level: int, salt := 0) -> Array:
	return rounds("trade", level, salt, 3, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		for attempt in 3000:
			var nums: Array = []
			var op := "+"
			match level:
				1: nums = [r.randi_range(11, 78), r.randi_range(11, 78)]
				2: nums = [r.randi_range(14, 79), r.randi_range(13, 69)]
				3:
					op = "-"
					nums = [r.randi_range(31, 96), r.randi_range(13, 78)]
				4: for k in 3 if i == 0 else 4: nums.append(r.randi_range(11, 38))
				5: nums = [r.randi_range(112, 688), r.randi_range(112, 588)]
				6:
					op = "-"
					nums = [r.randi_range(210, 940), r.randi_range(112, 688)]
					if i == 2: nums[0] = r.randi_range(3, 8) * 100 + r.randi_range(1, 7)
			var n: int = nums.reduce(func(x, y): return x + y) if op == "+" else nums[0] - nums[1]
			if op == "+":
				if n > (99 if level < 5 else 999): continue
				var c := carries(nums)
				if c != [0, 1, 0, 1, 1 + mini(i, 1), 0][level - 1]: continue
			else:
				if n < (5 if level == 3 else 40): continue
				if digit(nums[0], 0) >= digit(nums[1], 0): continue
				if level == 6 and i < 2 and digit(nums[0], 1) == 0: continue
				if level == 6 and i == 0 and digit(nums[0], 1) - 1 < digit(nums[1], 1): continue
				if level == 6 and i == 1 and digit(nums[0], 1) - 1 >= digit(nums[1], 1): continue
			var bad := traps(nums, op, n)
			var out := answers(r, n, bad, 3, false)
			var code: String = {1: "2.NBT.5", 2: "2.NBT.5", 3: "2.NBT.5", 4: "2.NBT.6"}.get(level, "2.NBT.7")
			var q := {kind = "add" if op == "+" else "sub", op = op, nums = nums, n = n, key = "%s%s" % [op, nums], std = [code], answers = out, right = out.find(n), places = 3 if maxi(n, nums.max()) > 99 else 2, why = i == 1 and level in [2, 3, 5, 6]}
			if q.why: q.std = [code, "2.NBT.9"]
			q.lines = ["tr_add" if op == "+" else "tr_sub"]
			for k in nums.size(): q.lines += (["ui_plus" if op == "+" else "ui_minus"] if k else []) + say_num(nums[k])
			return q
		push_error("no sum for trade %d" % level)
		return {})

## The mistakes children really make, best ones first.
static func traps(nums: Array, op: String, n: int) -> Array:
	var out: Array = []
	var top := nums.max() as int
	if op == "+":
		# Forgot the new ten
		var no_carry := 0
		for p in 3:
			var s := 0
			for x in nums: s += digit(x, p)
			no_carry += s % 10 * [1, 10, 100][p]
		out.append(no_carry)
		# Wrote the whole column next to the others: 38 + 25 is 513
		var side := ""
		for p in range(2 if top > 99 else 1, -1, -1):
			var s := 0
			for x in nums: s += digit(x, p)
			side += str(s)
		out.append(int(side))
	else:
		# Took the small digit from the big one, whichever was on top
		var flip := 0
		for p in 3: flip += absi(digit(nums[0], p) - digit(nums[1], p)) * [1, 10, 100][p]
		out.append(flip)
		# Traded, but forgot that a ten was used up
		out.append(n + 10)
	return (out + [n + 10, n - 10, n + 1, n - 1, n + 2]).filter(func(x): return x != n and x > 0 and x < 2000)

# ---------------------------------------------------------------- Graph Garden
const FLOWERS := ["sunflower", "tulip", "daisy", "rose"]
## What the voice calls them.
const PLURAL := {apple = "apples", banana = "bananas", orange = "oranges", strawberry = "strawberries", pig = "pigs", cow = "cows", duck = "ducks", sheep = "sheep", car = "cars", bus = "buses", train = "trains", plane = "planes", soccer = "soccer balls", basketball = "basketballs", baseball = "baseballs", yoyo = "yo-yos", butterfly = "butterflies", bee = "bees", ladybug = "ladybugs", snail = "snails"}
const SORTS := [["apple", "banana", "orange", "strawberry"], ["pig", "cow", "duck", "sheep"], ["car", "bus", "train", "plane"], ["soccer", "basketball", "baseball", "yoyo"], ["butterfly", "bee", "ladybug", "snail"]]
static func garden(level: int, salt := 0) -> Array:
	return rounds("garden", level, salt, 4 if level in [3, 4] else 3, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		if level >= 5:
			# Lengths in whole inches, close enough together to pile up
			var lo := r.randi_range(2, 4)
			var many := 6 if level == 5 else 5
			var list: Array = []
			while list.is_empty() or range(lo, lo + 5).filter(func(v): return list.has(v)).size() < 3:
				list = []
				for k in many: list.append(lo + r.randi_range(0, 4))
				list[1] = list[0]
			var q := {kind = "plot" if level == 5 else "measure", lo = lo, hi = lo + 4, lengths = mix(r, list), key = str(list), std = ["2.MD.9"], lines = ["gg_plot" if level == 5 else "gg_measure"], pic = one(r, ["carrot", "crayon", "pencil"])}
			var tally := {}
			for v in q.lengths: tally[v] = tally.get(v, 0) + 1
			var best: int = tally.values().max()
			var winners: Array = tally.keys().filter(func(k): return tally[k] == best)
			q.ask = {}
			if winners.size() == 1:
				var out := answers(r, winners[0], mix(r, range(lo, lo + 5)))
				q.ask = {how = "most", lines = ["gg_common"], words = "Which length came up the most?", answers = out, right = out.find(winners[0])}
			else:
				var v: int = q.lengths[0]
				var out := answers(r, tally[v], mix(r, [tally[v] + 1, tally[v] - 1, tally[v] + 2]).filter(func(x): return x > 0))
				q.ask = {how = "count", lines = ["gg_howlong", "in_%d" % v], words = "How many are %d inches long?" % v, answers = out, right = out.find(tally[v])}
			return q
		var kinds := 3 if level < 3 else 4
		var top := 4 if level == 1 else 7 if level == 2 else 6
		var counts: Array = []
		while counts.size() < kinds:
			var v := r.randi_range(1, top)
			if not counts.has(v): counts.append(v)
		var set_of: Array = one(r, SORTS)
		var q := {kind = "pict" if level == 1 else "bar", things = set_of.slice(0, kinds), counts = counts, key = "%s%s" % [set_of[0], counts], std = ["1.MD.4" if kinds == 3 else "2.MD.10"], lines = ["gg_pict" if level == 1 else "gg_bar"], ask = {}}
		if level == 1: q.ask = {how = "top", lines = ["gg_top"], words = "Which has the most?"}
		if level == 3 or level == 2:
			var a := 0
			var b := 1
			if level == 3 and i % 2:
				var n: int = counts.reduce(func(x, y): return x + y)
				var out := answers(r, n, mix(r, [n - 1, n + 1, n - counts[0], n + 2]))
				q.ask = {how = "all", lines = ["gg_all"], words = "How many in all?", answers = out, right = out.find(n), on = range(kinds)}
			else:
				var n: int = counts[a] + counts[b]
				var out := answers(r, n, mix(r, [n - 1, n + 1, maxi(counts[a], counts[b]), n + 2]))
				q.ask = {how = "both", lines = ["gg_two"], words = "How many are these two together?", answers = out, right = out.find(n), on = [a, b]}
		elif level == 4:
			var two := mix(r, range(kinds)).slice(0, 2)
			var big: int = two[0] if counts[two[0]] > counts[two[1]] else two[1]
			var small: int = two[1] if big == two[0] else two[0]
			var n: int = counts[big] - counts[small]
			var fewer := i % 2 == 1
			var out := answers(r, n, mix(r, [counts[big], counts[small], n + 1, n - 1 if n > 1 else n + 2, counts[big] + counts[small]]))
			q.ask = {how = "fewer" if fewer else "more", lines = ["gg_fewer" if fewer else "gg_more"], words = "How many %s?" % ("fewer" if fewer else "more"), answers = out, right = out.find(n), on = [big, small]}
		return q)

# ---------------------------------------------------------------- Story Theater
static var tales: Array = []
static func story(level: int, salt := 0) -> Array:
	if tales.is_empty(): tales = JSON.parse_string(FileAccess.get_file_as_string("res://data/stories.json"))
	# All 24 stories of a level come up before any of them comes back
	var r := rng("story", level, salt / 6)
	var deck := mix(r, tales.filter(func(s): return int(s.level) == level))
	var hand: Array = []
	for turn in salt % 6 + 1:
		hand = []
		while hand.size() < 4 and not deck.is_empty():
			var at := 0
			for i in deck.size():
				if hand.all(func(h): return h.kind + h.unknown != deck[i].kind + deck[i].unknown):
					at = i
					break
			hand.append(deck.pop_at(at))
	return hand.map(func(s): return tale(s, r))

static func tale(s: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var n := int(s.n)
	var nums: Array = s.nums.map(func(v): return int(v))
	var q := {kind = "tale", how = s.kind, key = " ".join(s.text), text = s.text, lines = s.say.map(func(i): return "sm_%d" % int(i)), eq = s.eq, n = n, nums = nums, unknown = s.unknown, pics = s.pics, who = s.get("who", []), std = [s.std], big = int(s.level) >= 5}
	if s.kind == "split":
		var a := r.randi_range(1, n - 1)
		var out: Array = [[a, n - a]]
		for w in mix(r, [[a, n - a + 1], [a + 1, n - a + 1], [maxi(1, a - 1), n - a - 1 if n - a > 1 else n + 1], [n, 1]]):
			if out.size() < 3 and w[0] + w[1] != n: out.append(w)
		out = mix(r, out)
		q.right = 0
		for i in out.size(): if out[i][0] + out[i][1] == n: q.right = i
		q.nums = [out[q.right][0], out[q.right][1], n]
		q.answers = out.map(func(w): return "%d + %d" % w)
		return q
	# The numbers in the story, put together the wrong way, are the best wrong answers
	var known: Array = nums.duplicate()
	known.erase(n)
	var bad: Array = [known[0] + known[1], absi(known[0] - known[1])]
	if s.kind == "three": bad = [n - known[2], n - known[0], n - known[1]]
	elif known.size() > 2: bad = [n + 2 * known[2] if s.unknown[1] == "-" else n - 2 * known[2], known[0] + known[1] if s.unknown[0] == "+" else known[0] - known[1]]
	bad += mix(r, [n + 1, n - 1, n + 10 if q.big else n + 2])
	q.answers = answers(r, n, bad.filter(func(v): return v > 0 and v <= 120))
	q.right = q.answers.find(n)
	return q

# ---------------------------------------------------------------- Counting Meadow
const TALLY := ["duck", "ladybug", "apple", "frog", "fish", "balloon", "acorn", "chick", "star", "butterfly", "mushroom", "strawberry"]
static func tally(level: int, salt := 0) -> Array:
	return rounds("tally", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var lo: int = [1, 4, 3, 8, 10, 5][level - 1]
		var hi: int = [5, 10, 10, 15, 20, 12][level - 1]
		var n := r.randi_range(lo, hi)
		var q := {kind = "give" if level == 6 else "tap", n = n, pic = one(r, TALLY), layout = ["line", "line", "scatter", "rows", "circle", "scatter"][level - 1], std = ["K.CC.4", "K.CC.5"]}
		q.key = str(n)
		if q.kind == "give":
			q.more = 3 + r.randi() % 3
			q.lines = ["ta_give", "n_%d" % n]
			q.answers = answers(r, n + 1, mix(r, [n, n + 2, n - 1, n + 3]))
			q.right = q.answers.find(n + 1)
		else:
			q.lines = ["ta_tap"]
			q.answers = answers(r, n, mix(r, [n + 1, n - 1, n + 2, n - 2]).filter(func(v): return v > 0))
			q.right = q.answers.find(n)
		return q)

# ---------------------------------------------------------------- Snow Writing
## How each number is written: strokes from top to bottom, in a box 1 wide and 1.5 tall.
const PEN := {
	0: [[[0.5, 0.05], [0.24, 0.16], [0.09, 0.45], [0.07, 0.8], [0.14, 1.15], [0.33, 1.42], [0.55, 1.45], [0.78, 1.32], [0.91, 1.0], [0.93, 0.65], [0.85, 0.3], [0.68, 0.1], [0.5, 0.05]]],
	1: [[[0.5, 0.05], [0.5, 0.5], [0.5, 1.0], [0.5, 1.45]]],
	2: [[[0.1, 0.4], [0.18, 0.18], [0.4, 0.05], [0.66, 0.08], [0.86, 0.26], [0.86, 0.52], [0.68, 0.82], [0.4, 1.12], [0.08, 1.44], [0.5, 1.44], [0.94, 1.44]]],
	3: [[[0.12, 0.22], [0.32, 0.07], [0.6, 0.06], [0.82, 0.22], [0.82, 0.46], [0.66, 0.64], [0.42, 0.7], [0.7, 0.76], [0.89, 0.96], [0.88, 1.22], [0.68, 1.42], [0.38, 1.45], [0.1, 1.28]]],
	4: [[[0.3, 0.06], [0.2, 0.42], [0.08, 0.88], [0.5, 0.88], [0.95, 0.88]], [[0.68, 0.06], [0.68, 0.5], [0.68, 1.0], [0.68, 1.45]]],
	5: [[[0.2, 0.07], [0.18, 0.36], [0.16, 0.64], [0.42, 0.56], [0.7, 0.62], [0.88, 0.84], [0.88, 1.14], [0.7, 1.38], [0.42, 1.45], [0.12, 1.32]], [[0.2, 0.07], [0.5, 0.07], [0.86, 0.07]]],
	6: [[[0.72, 0.06], [0.42, 0.28], [0.2, 0.6], [0.09, 0.98], [0.16, 1.28], [0.42, 1.45], [0.7, 1.38], [0.88, 1.14], [0.82, 0.88], [0.58, 0.74], [0.32, 0.8], [0.12, 1.02]]],
	7: [[[0.08, 0.07], [0.5, 0.07], [0.93, 0.07], [0.74, 0.5], [0.54, 0.98], [0.36, 1.45]]],
	8: [[[0.76, 0.2], [0.52, 0.05], [0.24, 0.14], [0.17, 0.4], [0.36, 0.62], [0.66, 0.8], [0.87, 1.06], [0.8, 1.34], [0.52, 1.46], [0.22, 1.36], [0.12, 1.08], [0.32, 0.8], [0.64, 0.62], [0.84, 0.4], [0.76, 0.2]]],
	9: [[[0.84, 0.3], [0.64, 0.08], [0.36, 0.07], [0.14, 0.26], [0.13, 0.54], [0.34, 0.76], [0.62, 0.72], [0.84, 0.5], [0.84, 0.3], [0.82, 0.8], [0.74, 1.45]]]}
static func trace(level: int, salt := 0) -> Array:
	return rounds("trace", level, salt, 3, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var n := r.randi_range([0, 3, 7, 0, 10, 4][level - 1], [3, 6, 9, 9, 20, 19][level - 1])
		if level == 3 and r.randf() < 0.25: n = 6
		return {kind = "trace", n = n, key = str(n), arrows = level <= 3, blind = level == 6, std = ["K.CC.3"], lines = ["tc_count"] if level == 6 else ["tc_write", "n_%d" % n]})

# ---------------------------------------------------------------- Party Plates
static func plates(level: int, salt := 0) -> Array:
	return rounds("plates", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var top: int = [5, 10, 10, 10, 10, 10][level - 1]
		var a := r.randi_range(1, top)
		var b := r.randi_range(1, top)
		if level == 1: b = clampi(a + (3 if a < 3 else -3) + (r.randi() % 2 if a < 3 else 0), 1, 5)
		if level == 2: # big things against small things: size does not win
			a = r.randi_range(2, 5)
			b = a + r.randi_range(2, 5)
			if i % 3 == 2: b = maxi(1, a - 1 - r.randi() % 2)
		if level == 3: b = a if i % 3 == 1 else clampi(a + (1 if r.randf() < 0.5 else -1), 1, 10)
		if a == b and level != 3: b = a + 1 if a < top else a - 1
		var flip := r.randf() < 0.5
		if flip:
			var x := a
			a = b
			b = x
		var ask := "more" if i % 2 == 0 or level < 2 else "fewer"
		if level == 6: ask = "less" if i % 2 == 0 else "gap"
		if level == 5: ask = "bigger" if i % 2 == 0 else "less"
		var big_ones := ["cupcake", "donut", "pizza"]
		var small_ones := ["strawberry", "cookie", "cherry"]
		var two: Array = [one(r, big_ones), one(r, small_ones)] if level == 2 else [one(r, big_ones + small_ones), ""]
		if two[1] == "": two[1] = one(r, (big_ones + small_ones).filter(func(x): return x != two[0]))
		if level == 2 and flip: two.reverse()
		var q := {kind = "plates", a = a, b = b, ask = ask, pics = two, size = [1.0, 1.0], cards = [level >= 5, level >= 5], key = "%d %d %s" % [a, b, ask], std = ["K.CC.6"] if level < 5 else ["K.CC.7"]}
		if level == 2: q.size = [1.0, 0.62] if not flip else [0.62, 1.0]
		if level == 4:
			q.cards[r.randi() % 2] = true
			q.std = ["K.CC.6", "K.CC.7"]
		q.lines = ["pl_" + ask]
		# -1 left, 1 right, 0 the same
		q.right = 0 if a == b else (-1 if (a > b) == (ask in ["more", "bigger"]) else 1)
		if ask == "gap":
			var g := absi(a - b)
			q.answers = answers(r, g, mix(r, [g + 1, g - 1, g - 2, maxi(a, b)]).filter(func(v): return v > 0))
			q.right = q.answers.find(g)
		return q)

# ---------------------------------------------------------------- Stepping Stones
static func road(level: int, salt := 0) -> Array:
	return rounds("road", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var by := 1
		var a := 1
		match level:
			1: a = [1, r.randi_range(2, 8), r.randi_range(9, 12), r.randi_range(12, 16)][i]
			2: a = r.randi_range(3, 25)
			3:
				by = 10
				a = r.randi_range(0, 5) * 10
				if a == 0: a = 10
			4: a = r.randi_range(2, 9) * 10 - r.randi_range(1, 4)
			5: a = [r.randi_range(96, 99), r.randi_range(97, 105), r.randi_range(105, 108), r.randi_range(108, 115)][i]
			6:
				a = r.randi_range(20, 114)
				if i == 3:
					by = -1
					a = r.randi_range(2, 9) * 10 + r.randi_range(1, 3)
		var row: Array = range(5).map(func(k): return a + k * by)
		var gaps: Array = [r.randi_range(2, 4)]
		# The hard spot is just after a ten
		if level in [4, 5]: for k in range(2, 5): if row[k] % 10 == 0 or row[k] == 101: gaps = [k]
		if level == 6 and by == 1: gaps = [2, 3]
		var q := {kind = "road", row = row, gaps = gaps, by = by, key = str(a) + str(by), std = ["K.CC.1"] if level in [1, 3] else ["K.CC.2"] if level < 5 else ["1.NBT.1"]}
		q.sets = gaps.map(func(g):
			var v: int = row[g]
			var flip := v % 10 * 10 + v / 10 if v > 10 and v < 100 and v % 10 else v + 2
			var bad: Array = [v + 1, v - 1, v + 10, flip, v - 10] if by != 10 else [v + 1, v + 10, v - 10 if v > 10 else v + 5, row[g - 1] + 1]
			return answers(r, v, mix(r, bad.filter(func(x): return x > 0 and x != row[g - 1] and x <= 120))))
		q.lines = [{1: "ro_next", 10: "ro_tens", -1: "ro_back"}[by]]
		return q)

# ---------------------------------------------------------------- Shell Cartons
static func tens(level: int, salt := 0) -> Array:
	return rounds("tens", level, salt, 4, func(r: RandomNumberGenerator, _i: int) -> Dictionary:
		var q := {kind = "fill", std = ["K.NBT.1"]}
		var n := 0
		match level:
			1: n = r.randi_range(11, 15)
			2: n = r.randi_range(11, 19)
			3:
				n = r.randi_range(11, 19)
				q.kind = "part"
			4:
				n = r.randi_range(2, 9) * 10
				q.kind = "count"
				q.std = ["1.NBT.2", "K.CC.1"]
			5:
				n = r.randi_range(2, 8) * 10 + r.randi_range(1, 9)
				q.kind = "make"
				q.std = ["1.NBT.2"]
			6:
				q.t = r.randi_range(1, 6)
				q.o = r.randi_range(11, 18)
				n = q.t * 10 + q.o
				q.kind = "pack"
				q.std = ["1.NBT.2"]
		q.n = n
		q.key = str(n)
		if q.kind == "part":
			q.answers = answers(r, n - 10, mix(r, [n - 9, n - 11, n, n - 12]).filter(func(v): return v > 0))
			q.right = q.answers.find(n - 10)
		elif q.kind != "make":
			var bad: Array = [n - 10, n / 10 + n % 10 if n < 20 else n % 10 * 10 + n / 10, n + 1, n + 10] if q.kind != "pack" else [q.t * 10 + q.o % 10, n - 1, n + 1, n + 10]
			if q.kind == "count": bad = [n / 10, n + 10, n + 20, n - 10]
			q.answers = answers(r, n, mix(r, bad.filter(func(v): return v > 0)))
			q.right = q.answers.find(n)
		q.lines = {fill = ["te_fill"], part = ["te_part", "n_%d" % n], count = ["te_count"], make = ["te_make", "n_%d" % n], pack = ["te_pack"]}[q.kind]
		return q)

# ---------------------------------------------------------------- Hen House
static func eggs(level: int, salt := 0) -> Array:
	return rounds("eggs", level, salt, 2 if level < 4 else 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "ways" if level < 4 else "hide", std = ["K.OA.3"] if level < 5 else ["K.OA.4"]}
		if level < 4:
			q.n = [r.randi_range(4, 5), r.randi_range(5, 7), r.randi_range(8, 10)][level - 1]
			q.ways = mini(3, q.n / 2)
			q.key = str(q.n)
			q.lines = ["eg_ways", "n_%d" % q.n]
			return q
		q.n = r.randi_range(5, 9) if level == 4 else 10
		q.see = r.randi_range(1, q.n - 1)
		q.frame = level == 5
		q.bare = level == 6
		q.key = "%d-%d" % [q.n, q.see]
		var h: int = q.n - q.see
		q.answers = answers(r, h, mix(r, [h + 1, h - 1, q.see, h + 2]).filter(func(v): return v > 0))
		q.right = q.answers.find(h)
		q.lines = ["eg_hide", "n_%d" % q.n, "eg_see", "n_%d" % q.see, "eg_many"] if level == 4 else ["n_%d" % q.see, "eg_ten"]
		return q)

# ---------------------------------------------------------------- Clean Up Time
const TOYS := ["car", "teddy", "ball", "drum", "robot", "kite", "book", "rocket", "crayon", "yoyo", "duck", "train"]
const HUES := {red = ["apple", "strawberry", "heart", "ladybug", "crab"], yellow = ["banana", "lemon", "star", "chick", "cheese"], green = ["frog", "broccoli", "leaf", "turtle", "tree"]}
static func clean(level: int, salt := 0) -> Array:
	return rounds("clean", level, salt, 3 if level < 5 else 2, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var many: int = 2 if level == 1 or level == 4 and i == 1 else 3
		var counts: Array = []
		var top: int = [4, 4, 4, 4, 5, 6][level - 1]
		while counts.size() < many:
			var v := r.randi_range(1, top)
			if not counts.has(v) or level < 4 and counts.count(v) < 2: counts.append(v)
		if level == 1: counts = counts.map(func(v): return maxi(2, v))
		var q := {kind = "clean", by = "kind", counts = counts, std = ["K.MD.3"]}
		var toys: Array = []
		if level == 3:
			q.by = "color"
			q.bins = mix(r, HUES.keys())
			for b in many: for k in counts[b]: toys.append({pic = one(r, HUES[q.bins[b]]), bin = b, size = 1.0})
		elif level == 4 and i == 1:
			q.by = "size"
			q.bins = ["big", "little"]
			var p: String = one(r, TOYS)
			q.toy = p
			for b in 2: for k in counts[b]: toys.append({pic = p, bin = b, size = [1.25, 0.6][b]})
		else:
			q.bins = mix(r, TOYS).slice(0, many)
			for b in many: for k in counts[b]: toys.append({pic = q.bins[b], bin = b, size = 1.0})
		q.toys = mix(r, toys)
		q.key = str(q.bins) + str(counts)
		q.lines = ["cu_" + q.by]
		q.then = ""
		if level == 4:
			var b := r.randi() % many
			q.then = "many"
			q.about = b
			q.answers = answers(r, counts[b], mix(r, [counts[b] + 1, counts[b] - 1, counts[b] + 2, counts[b] - 2]).filter(func(v): return v > 0))
			q.right = q.answers.find(counts[b])
		elif level == 5: q.then = "order"
		elif level == 6:
			q.std = ["1.MD.4", "K.MD.3"]
			q.then = "all" if i == 0 else "gap"
			var s: int = counts.reduce(func(x, y): return x + y, 0)
			var hi: int = counts.max()
			var lo: int = counts.min()
			q.two = [counts.find(hi), counts.find(lo)]
			var v := s if q.then == "all" else hi - lo
			q.answers = answers(r, v, mix(r, [v + 1, v - 1, hi, v + 2]).filter(func(x): return x > 0))
			q.right = q.answers.find(v)
		return q)

# ---------------------------------------------------------------- Hide and Seek
const SPOTS := ["above", "below", "front", "behind", "beside"]
static func where(level: int, salt := 0) -> Array:
	return rounds("where", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var pool: Array = [["above", "below"], ["front", "behind"], ["beside", "above", "behind"], SPOTS, SPOTS, ["above", "below", "beside", "front"]][level - 1]
		var at: String = pool[i % pool.size()] if level < 4 else one(r, pool)
		if level < 4 and r.randf() < 0.5: at = one(r, pool)
		var thing: String = one(r, ["table", "shelf"]) if at in ["below"] or level == 1 else one(r, ["barrel", "bush", "table"] if at != "behind" and at != "front" else ["barrel", "bush"])
		if level == 5: thing = one(r, ["cube", "ball", "cylinder"])
		if level == 5 and at == "below": at = "above"
		var side := 1 if r.randf() < 0.5 else -1
		var q := {kind = "where", at = at, thing = thing, side = side, move = level >= 4, std = ["K.G.1"], key = "%s %s %d" % [at, thing, side]}
		if level == 6:
			q.two = true
			q.thing = "shelf"
			q.at = one(r, ["above", "below"])
			q.other = one(r, ["ball", "barrel"])
			q.key = "%s %s %d %s" % [q.at, q.other, side, i]
			q.lines = ["wb_put", "wb_%s_shelf" % q.at, "wb_and", "wb_beside_" + q.other]
			return q
		if q.move: q.lines = ["wb_put", "wb_%s_%s" % [q.at, thing]]
		else:
			q.lines = ["wb_ask"]
			q.answers = answers(r, at, mix(r, SPOTS.filter(func(x): return x != at)))
			q.right = q.answers.find(at)
		return q)

# ---------------------------------------------------------------- Fact Birds
static func flash_card(r: RandomNumberGenerator, a: int, d: int, std: Array) -> Dictionary:
	var n := a + d
	var q := {kind = "flash", a = a, d = d, n = n, back = false, std = std, key = "%d%+d" % [a, d], lines = ["ask_%d_%s%d" % [a, "p" if d > 0 else "m", absi(d)]]}
	# One hop off, or the other sign, because those are the slips that can be explained.
	# How many of them are smaller is picked first, so the right one is not always in the same place.
	var other := absi(a - d)
	var near := mix(r, [n - 1, n + 1] + ([other] if other != n and absi(other - n) > 1 else [])) + [n - 2, n + 2, n + 3]
	var low := near.filter(func(v): return v < n and v >= 0)
	var place := mini(r.randi() % 3, low.size())
	q.answers = answers(r, n, low.slice(0, place) + near.filter(func(v): return v > n).slice(0, 2 - place))
	q.right = q.answers.find(n)
	return q

## Every fact a level can ask.
static func flash_facts(level: int) -> Array:
	var out: Array = []
	var add := func(top: int): for a in range(1, top): for b in range(1, mini(10, top - a) + 1): out.append([a, b])
	var sub := func(top: int): for a in range(1, top + 1): for b in range(1, mini(a, 10) + 1): out.append([a, -b])
	match level:
		1: add.call(5)
		2: sub.call(5)
		3:
			add.call(10)
			sub.call(10)
			out = out.filter(func(f): return f[0] > 2 and maxi(f[0], f[0] + f[1]) > 5)
		4: for n in range(1, 11):
			out.append([n, n])
			if n < 10: out.append([n, n + 1])
		5:
			for a in range(2, 10): for b in range(2, 10): if a + b > 10: out.append([a, b])
			for a in range(11, 19): for b in range(2, 10): if a - b < 10: out.append([a, -b])
		6:
			for a in range(2, 10): for b in range(2, 10): out.append([a, b])
			for a in range(6, 21): for b in range(2, 10): if a - b in range(1, 11): out.append([a, -b])
	return out

static func flash(level: int, salt := 0, first: Array = []) -> Array:
	var r := rng("flash", level, salt)
	var all := flash_facts(level)
	var pick: Array = mix(r, first.filter(func(f): return all.has(f))).slice(0, 4)
	for f in mix(r, all): if pick.size() < 10 and not pick.has(f): pick.append(f)
	return mix(r, pick).map(func(f): return flash_card(r, f[0], f[1], [["K.OA.5"], ["K.OA.5"], ["1.OA.6"], ["1.OA.6"], ["1.OA.6"], ["2.OA.2"]][level - 1]))

# ---------------------------------------------------------------- Mystery Box
## left and right are what stands on each side of the beam. "?" is the box.
static func box(level: int, salt := 0) -> Array:
	return rounds("box", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var top: int = [10, 10, 10, 20, 20, 20][level - 1]
		var minus: bool = level in [3, 5] or level in [4, 6] and i % 2 == 1
		var b := r.randi_range(2, 5 if level < 3 else 9)
		var a := r.randi_range(1, top - b)
		if level > 3: a = r.randi_range(maxi(2, 11 - b), top - b)
		if level == 5: a = r.randi_range(4, top - b)
		# whole = a + b
		var n := a + b
		var q := {kind = "box", std = ["1.OA.8"], minus = minus}
		match level:
			1: q.merge({lhs = [a, "+", "?"], rhs = [n], v = b, from = a, to = n, land = false, lines = ["n_%d" % a, "bx_plus", "n_%d" % n]})
			2: q.merge({lhs = ["?", "+", b], rhs = [n], v = a, from = b, to = n, land = false, lines = ["bx_someplus", "n_%d" % b, "te_makes1", "n_%d" % n]})
			3:
				q.merge({lhs = [n, "\u2212", a], rhs = ["?"], v = b, from = a, to = n, land = false, lines = ["n_%d" % n, "ui_take_away", "n_%d" % a, "bx_think", "n_%d" % a, "bx_howmore", "n_%d" % n]})
				q.std = ["1.OA.4"]
			4:
				if minus: q.merge({lhs = [n, "\u2212", "?"], rhs = [a], v = b, from = a, to = n, land = false, lines = ["n_%d" % n, "bx_minus", "n_%d" % a]})
				else: q.merge({lhs = [a, "+", "?"], rhs = [n], v = b, from = a, to = n, land = false, lines = ["n_%d" % a, "bx_plus", "n_%d" % n]})
			5: q.merge({lhs = ["?", "\u2212", b], rhs = [a], v = n, from = a, to = n, land = true, lines = ["bx_someminus", "n_%d" % b, "bx_leaves", "n_%d" % a]})
			6:
				if minus: q.merge({lhs = [a], rhs = ["?", "\u2212", b], v = n, from = a, to = n, land = true, lines = ["n_%d" % a, "bx_sameminus", "n_%d" % b]})
				else: q.merge({lhs = [n], rhs = ["?", "+", b], v = a, from = b, to = n, land = false, lines = ["n_%d" % n, "bx_sameplus", "n_%d" % b]})
		q.lines.append("bx_whatin")
		q.key = " ".join((q.lhs + ["="] + q.rhs).map(func(x): return str(x)))
		var bad: Array = [q.v + 1, q.v - 1, q.v + 2, q.v - 2]
		if q.v != a: bad.push_front(a)
		elif q.v != n and n <= 20: bad.push_front(n)
		q.answers = answers(r, q.v, mix(r, bad.filter(func(x): return x > 0)))
		q.right = q.answers.find(q.v)
		return q)

# ---------------------------------------------------------------- Stick and Clay
static func sticks(level: int, salt := 0) -> Array:
	if level == 4: return [
		{kind = "cube", from = 8, key = "half", ask = {answers = [6, 8, 12], right = 1, lines = ["sc_howcorners"]}, lines = ["sc_cube"], std = ["K.G.5", "K.G.4"]},
		{kind = "cube", from = 0, key = "whole", ask = {answers = [8, 10, 12], right = 2, lines = ["sc_howsticks"]}, lines = ["sc_cubeall"], std = ["K.G.5", "K.G.4"]}]
	var tri := {want = "triangle", sides = 3}
	var four := {want = "four", sides = 4}
	var list: Array = [
		[tri, {want = "square", sides = 4, equal = true, square = true}, tri.merged({differ = true}), {want = "square", sides = 4, equal = true, square = true, differ = true}],
		[{want = "rectangle", sides = 4, square = true}, {want = "hexagon", sides = 6}, {want = "rectangle", sides = 4, square = true, differ = true}],
		[four, four.merged({differ = true}), {want = "three", sides = 3}], [],
		[tri, tri.merged({differ = true}), tri.merged({differ = true, third = true})],
		[{want = "five", sides = 5}, {want = "same", sides = 4, equal = true}, {want = "six", sides = 6}, {want = "same", sides = 4, equal = true, differ = true}]][level - 1]
	# Another order every time. A "make a different one" always comes after the first of its kind
	if salt % 2:
		match level:
			1: list = [list[1], list[0], list[3], list[2]]
			2: list = [list[1], {want = "square", sides = 4, equal = true, square = true}, list[0]]
			3: list = [list[2], list[0], list[1]]
			6: list = [list[2], list[1], list[0], list[3]]
	return range(list.size()).map(func(i):
		var q: Dictionary = {kind = "draw", equal = false, square = false, differ = false, key = "%d %s" % [i, list[i].want], std = ["K.G.5"] if level < 3 else ["1.G.1"] if level < 5 else ["2.G.1"]}
		q.merge(list[i], true)
		q.lines = ["sc_differ_" + ("tri" if q.sides == 3 else "four")] if q.differ else ["sc_" + q.want]
		return q)

# ---------------------------------------------------------------- Block City
## Outlines are made of small cells, and a piece covers cells that touch. So every way to fill a shape is right.
static func cells(name: String) -> Array:
	var out: Array = []
	var k := sqrt(3.0) / 2
	var tri := func(a: Vector2, b: Vector2, c: Vector2, g := 0): out.append({kind = "tri", pts = [a, b, c].map(func(p): return Vector2(p.x * 0.5, p.y * k)), unit = -1, group = g})
	var fan := func(c: Vector2, g := 0):
		var v: Array = [Vector2(-2, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(2, 0), Vector2(1, 1), Vector2(-1, 1)]
		for i in 6: tri.call(c, c + v[i], c + v[(i + 1) % 6], g)
	# A square cut by both diagonals: top, right, bottom, left
	var unit := func(p: Vector2, id: int, parts := [0, 1, 2, 3], g := 0):
		var v: Array = [p, p + Vector2(1, 0), p + Vector2(1, 1), p + Vector2(0, 1)]
		for i in parts: out.append({kind = "sq", pts = [p + Vector2(0.5, 0.5), v[i], v[(i + 1) % 4]], unit = id, at = p, group = g})
	var arc := func(c: Vector2, rad: float, i: int):
		var pts: Array = [c]
		for j in 13: pts.append(c + Vector2.from_angle(PI / 2 * (i + j / 12.0)) * rad)
		out.append({kind = "arc", pts = pts, unit = -2, group = 0})
	match name:
		"square": unit.call(Vector2.ZERO, 0)
		"rectangle": for i in 2: unit.call(Vector2(i, 0), i)
		"wall": for i in 4: unit.call(Vector2(i % 2, i / 2), i)
		"triangle":
			tri.call(Vector2(2, 0), Vector2(1, 1), Vector2(3, 1))
			tri.call(Vector2(1, 1), Vector2(0, 2), Vector2(2, 2))
			tri.call(Vector2(3, 1), Vector2(2, 2), Vector2(4, 2))
			tri.call(Vector2(1, 1), Vector2(3, 1), Vector2(2, 2))
		"hexagon": fan.call(Vector2(2, 1))
		"trapezoid":
			tri.call(Vector2(1, 0), Vector2(0, 1), Vector2(2, 1))
			tri.call(Vector2(1, 0), Vector2(3, 0), Vector2(2, 1))
			tri.call(Vector2(3, 0), Vector2(2, 1), Vector2(4, 1))
		"star":
			fan.call(Vector2.ZERO)
			var v: Array = [Vector2(-2, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(2, 0), Vector2(1, 1), Vector2(-1, 1)]
			for i in 6: tri.call(v[i], v[(i + 1) % 6], v[i] + v[(i + 1) % 6])
		"honeycomb": for g in 3: fan.call([Vector2(0, 0), Vector2(3, 1), Vector2(6, 0)][g], g)
		"half_circle": for i in [2, 3]: arc.call(Vector2.ZERO, 1.0, i)
		"circle": for i in 4: arc.call(Vector2.ZERO, 1.0, i)
		"window":
			for i in 2: unit.call(Vector2(i - 1, 0), i)
			for i in [2, 3]: arc.call(Vector2.ZERO, 1.0, i)
		"house", "street":
			for g in (3 if name == "street" else 1):
				var o := Vector2(g * 2.2, 0)
				unit.call(o, g * 4, [1, 2], g)
				unit.call(o + Vector2(1, 0), g * 4 + 1, [2, 3], g)
				for i in 2: unit.call(o + Vector2(i, 1), g * 4 + 2 + i, [0, 1, 2, 3], g)
	return out

static func touching(a: Dictionary, b: Dictionary) -> bool:
	var same := 0
	for p in a.pts: for o in b.pts: if (p as Vector2).distance_to(o) < 0.01: same += 1
	return same >= 2

## Every place where a piece can go, as lists of cell numbers.
static func places(list: Array, piece: String) -> Array:
	var out: Array = []
	var near := func(i: int, kind: String) -> Array: return range(list.size()).filter(func(j): return j != i and list[j].kind == kind and touching(list[i], list[j]))
	var keep := func(s: Array):
		s.sort()
		if not out.has(s): out.append(s)
	for i in list.size():
		var c: Dictionary = list[i]
		match piece:
			"tri": if c.kind == "tri": keep.call([i])
			"rhombus": if c.kind == "tri": for j in near.call(i, "tri"): keep.call([i, j])
			"trap": if c.kind == "tri":
				var n: Array = near.call(i, "tri")
				for a in n.size(): for b in a: keep.call([i, n[a], n[b]])
			"quarter": if c.kind == "arc": keep.call([i])
			"half": if c.kind == "arc": for j in near.call(i, "arc"): keep.call([i, j])
			"corner": if c.kind == "sq": for j in near.call(i, "sq"): if list[j].unit == c.unit: keep.call([i, j])
			"square", "rect": if c.kind == "sq":
				var mine: Array = range(list.size()).filter(func(j): return list[j].unit == c.unit)
				if mine.size() < 4: continue
				if piece == "square": keep.call(mine)
				else: for j in list.size():
					if list[j].kind == "sq" and list[j].at.distance_to(c.at) < 1.01 and list[j].unit > c.unit:
						var two: Array = range(list.size()).filter(func(m): return list[m].unit == list[j].unit)
						if two.size() == 4: keep.call(mine + two)
			"house", "hex":
				if (c.kind == "sq") == (piece == "house"): keep.call(range(list.size()).filter(func(j): return list[j].group == c.group))
	return out

const SOLIDS := ["cube", "box", "cylinder", "cone"]
static func city(level: int, salt := 0) -> Array:
	var r := rng("city", level, salt)
	var fill := func(name: String, tray: Array, no: String, more := {}) -> Dictionary:
		var q := {kind = "fill", shape = name, tray = mix(r, tray + [no]), no = no, other = false, key = name, std = ["K.G.6"], lines = ["ci_fill", "ci_" + name]}
		q.merge(more, true)
		return q
	var g1 := {std = ["1.G.2"]}
	var again := {other = true, key = "again", lines = ["ci_another"], std = ["1.G.2"]}
	match level:
		1: return mix(r, [fill.call("square", ["corner"], "quarter"), fill.call("rectangle", ["square", "corner"], "quarter"), fill.call("triangle", ["tri"], "square"), fill.call("wall", ["square", "corner"], "half")])
		2: return mix(r, [fill.call("hexagon", ["tri", "rhombus", "trap"], "square"), fill.call("trapezoid", ["tri", "rhombus"], "quarter"), fill.call("star", ["tri", "rhombus", "trap"], "square")])
		3: return [fill.call("half_circle", ["quarter"], "tri", g1), fill.call("circle", ["quarter", "half"], "square", g1), fill.call("window", ["quarter", "half", "square"], "tri", g1)]
		4:
			var out: Array = []
			for n in mix(r, [["hexagon", ["tri", "rhombus", "trap"], "square"], ["wall", ["corner", "square", "rect"], "half"], ["circle", ["quarter", "half"], "tri"]]).slice(0, 2):
				out.append(fill.call(n[0], n[1], n[2], g1))
				var q: Dictionary = fill.call(n[0], n[1], n[2], again)
				q.key = n[0] + " again"
				out.append(q)
			return out
		5:
			return rounds("city", level, salt, 4, func(r2: RandomNumberGenerator, i: int) -> Dictionary:
				var plan: Array = []
				for k in i / 2 + 2: plan.append(one(r2, ["cube", "box", "cylinder"].filter(func(x): return plan.is_empty() or x != plan[-1])))
				plan.append("cone" if r2.randf() < 0.6 else one(r2, ["cube", "cylinder", "box"].filter(func(x): return x != plan[-1])))
				return {kind = "tower", plan = plan, tray = SOLIDS, key = str(plan), std = ["1.G.2"], lines = ["ci_tower"]})
	return [fill.call("house", ["square", "corner"], "quarter", g1), fill.call("street", ["house", "square", "corner"], "quarter", {std = ["1.G.2"], lines = ["ci_street"]}),
		fill.call("hexagon", ["tri", "rhombus", "trap"], "square", g1), fill.call("honeycomb", ["hex", "tri", "rhombus", "trap"], "square", {std = ["1.G.2"], lines = ["ci_honey"]})]

# ---------------------------------------------------------------- Dollar Store
const COINS := {quarter = 25, dime = 10, nickel = 5, penny = 1}
const BILLS := {bill20 = 20, bill10 = 10, bill5 = 5, bill1 = 1}
const GOODS := ["kite", "ball", "car", "teddy", "drum", "robot", "rocket", "yoyo", "train", "book"]
static func money(n: int, dollars: bool) -> String: return "$%d" % n if dollars else "%d\u00a2" % n
static func say_money(n: int, dollars: bool) -> Array:
	return [("dl_%d" if dollars else "ct_%d") % n] if n > 0 else ["n_0"]

static func store(level: int, salt := 0) -> Array:
	var out: Array = rounds("store", level, salt, 5 if level != 3 else 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "pay", std = ["2.MD.8"], toy = one(r, GOODS), dollars = level == 4, other = false}
		match level:
			1:
				q.kind = "coins"
				var names: Array = mix(r, COINS.keys())
				q.coins = names
				var c: String = names[0]
				if i < 2:
					q.merge({ask = "find", want = c, lines = ["mo_find_" + c]})
				elif i < 4:
					q.merge({ask = "worth", want = c, answers = [1, 5, 10, 25], right = [1, 5, 10, 25].find(COINS[c]), lines = ["mo_worth_" + c]})
				else:
					# The nickel is bigger, and the dime is worth more
					q.coins = mix(r, ["nickel", "dime"])
					q.merge({ask = "more", want = "dime", lines = ["mo_more"]})
				q.key = q.ask + q.want
				return q
			2: q.price = [r.randi_range(6, 14), r.randi_range(3, 9) * 5, r.randi_range(16, 39), r.randi_range(25, 50), r.randi_range(26, 49)][i]
			3: q.price = r.randi_range(11, 19) * 5 if i < 2 else r.randi_range(31, 99)
			4: q.price = [r.randi_range(2, 9), r.randi_range(11, 19), r.randi_range(21, 39), r.randi_range(41, 69), r.randi_range(60, 100)][i]
			5:
				q.dollars = r.randf() < 0.5
				q.kind = "tale"
				q.how = ["both", "left", "both", "left", "more"][i]
				var a := r.randi_range(12, 48)
				var b := r.randi_range(11, 45)
				if q.how != "both":
					a = r.randi_range(30, 90)
					b = r.randi_range(11, a - 6)
				q.toy2 = one(r, GOODS.filter(func(g): return g != q.toy))
				q.nums = [a, b]
				var n: int = a + b if q.how == "both" else a - b
				var bad: Array = [n + 10, n - 10, n + 1, n - 1, a - b if q.how == "both" else a + b]
				q.answers = answers(r, n, mix(r, bad.filter(func(v): return v > 0)))
				q.right = q.answers.find(n)
				q.n = n
				var pa := say_money(a, q.dollars)
				var pb := say_money(b, q.dollars)
				match q.how:
					"both": q.lines = ["mo_t_" + q.toy] + pa + ["mo_t_" + q.toy2] + pb + ["mo_two"]
					"left": q.lines = ["mo_have"] + pa + ["mo_t_" + q.toy] + pb + ["mo_left"]
					"more": q.lines = ["mo_t_" + q.toy] + pa + ["mo_have"] + pb + ["mo_need"]
				q.key = "%s %d %d" % [q.how, a, b]
				return q
			6:
				q.kind = "enough"
				q.dollars = i % 2 == 1
				var price := r.randi_range(20, 80)
				var have: int = price + ([r.randi_range(1, 19), -r.randi_range(1, 15)][int(r.randf() < 0.45)])
				if i == 4: have = price
				q.price = price
				q.have = have
				q.yes = have >= price
				# The money in the purse, biggest first
				q.purse = change(have, q.dollars)
				var n := absi(have - price)
				q.n = n
				q.lines = ["mo_t_" + q.toy] + say_money(price, q.dollars) + ["mo_purse", "mo_enough"]
				q.ask = {answers = answers(r, n, mix(r, [n + 1, n - 1, n + 10, n + 5, n - 2]).filter(func(v): return v >= 0)), lines = ["mo_left" if q.yes else "mo_need"]}
				q.ask.right = q.ask.answers.find(n)
				q.key = "%d %d" % [price, have]
				return q
		q.key = str(q.price)
		q.lines = ["mo_pay"] + say_money(q.price, q.dollars)
		return q)
	if level == 3:
		# Each price twice, with other coins the second time
		var two: Array = []
		for k in [0, 2]:
			two.append(out[k])
			var again: Dictionary = out[k].duplicate()
			again.other = true
			again.key += " again"
			again.lines = ["mo_another"] + say_money(out[k].price, false)
			two.append(again)
		return two
	return out

## Money for an amount, with the fewest coins or bills.
static func change(n: int, dollars: bool) -> Array:
	var out: Array = []
	var set_: Dictionary = BILLS if dollars else COINS
	for k in set_:
		while n >= set_[k]:
			out.append(k)
			n -= set_[k]
	return out

# ---------------------------------------------------------------- Worm Line-Up
const LONG := ["pencil", "crayon", "spoon", "brush", "feather", "worm"]
static func worms(level: int, salt := 0) -> Array:
	return rounds("worms", level, salt, 3 if level != 6 else 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "order", std = ["1.MD.1"], down = false}
		match level:
			1, 2, 3:
				var gap := 0.26 if level == 1 else 0.12
				var a := r.randf_range(0.36, 0.5)
				q.long = mix(r, [a, a + gap, a + gap * 2])
				q.shift = [0.0, 0.0, 0.0] if level == 1 else mix(r, [0.0, 0.1, 0.2])
				# The curliest one looks shorter than it is
				q.curl = mix(r, [0.9, 0.5, 0.3])
				if level > 1: q.curl[q.long.find(q.long.max())] = 1.0
				q.down = level == 3 and i != 1
				q.lines = ["wo_lay", "wo_down" if q.down else "wo_up"]
				q.key = str(q.long)
			4, 5:
				q.kind = "cord"
				var pool: Array = mix(r, [["door", true], ["couch", false], ["bed", false], ["giraffe", true], ["bus", false], ["tree", true], ["ladder", true], ["train", false]])
				var tall: Array = pool.filter(func(p): return p[1])
				var flat: Array = pool.filter(func(p): return not p[1])
				q.things = mix(r, [tall[0], flat[0]] if level == 4 else [tall[0], flat[0], one(r, [tall[1], flat[1]])])
				var a := r.randf_range(0.5, 0.72)
				q.long = mix(r, [a, a + 0.12] if level == 4 else [a, a + 0.12, a + 0.24])
				q.lines = ["wo_string", "wo_longer" if level == 4 else "wo_longest"]
				q.key = str(q.things)
			6:
				q.kind = "clues"
				var t: Array = mix(r, LONG).slice(0, 3)
				# t[0] is the longest
				q.items = mix(r, t)
				q.order = [t[2], t[1], t[0]]
				q.down = i % 2 == 1
				var one_ := [[t[0], "longer", t[1]], [t[2], "shorter", t[1]] if i > 1 else [t[1], "longer", t[2]]]
				q.clues = mix(r, one_)
				q.lines = []
				for c in q.clues: q.lines += ["wo_a_" + c[0], "wo_is_" + c[1], "wo_b_" + c[2]]
				q.lines.append("wo_down" if q.down else "wo_up")
				q.key = str(q.items)
		return q)

# ---------------------------------------------------------------- Guess, Then Measure
const REAL := [["door", 7, "ft"], ["key", 2, "in"], ["bed", 6, "ft"], ["banana", 8, "in"], ["bus", 40, "ft"], ["shoe", 9, "in"], ["giraffe", 16, "ft"], ["spoon", 6, "in"], ["couch", 7, "ft"], ["crayon", 4, "in"], ["bike", 5, "ft"], ["book", 10, "in"], ["firetruck", 30, "ft"], ["toothbrush", 7, "in"]]
static func guess(level: int, salt := 0) -> Array:
	return rounds("guess", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "guess", unit = "in", std = ["2.MD.3"]}
		match level:
			1, 2:
				q.unit = "in" if level == 1 else "ft"
				q.top = 12 if level == 1 else 10
				q.n = [r.randi_range(3, 5), r.randi_range(6, 8), r.randi_range(9, 11), r.randi_range(4, 10)][i]
				if q.n > q.top - 1: q.n = q.top - 1
				q.pic = one(r, ["pencil", "crayon", "spoon", "brush", "feather", "worm"] if level == 1 else ["canoe", "croc", "board", "fish"])
				q.lines = ["gu_guess_" + q.unit]
				q.key = "%d %s" % [q.n, q.pic]
			3:
				q.kind = "sense"
				var t: Array = one(r, REAL)
				q.thing = t[0]
				var word: String = {"in": "%d inches", "ft": "%d feet"}[t[2]] % t[1]
				var off: String = {"in": "%d feet", "ft": "%d inches"}[t[2]] % t[1]
				var far: String = {"in": "%d inches", "ft": "%d feet"}[t[2]] % (t[1] * 10 if t[1] < 11 else t[1] / 10)
				q.answers = answers(r, word, [off, far])
				q.right = q.answers.find(word)
				q.lines = ["gu_sense_" + q.thing]
				q.key = q.thing
			4:
				q.kind = "units"
				q.std = ["2.MD.2"]
				q.n = r.randi_range(2, 4)
				q.pic = one(r, ["canoe", "croc", "board", "fish"])
				q.answers = ["bigger", "smaller", "the same"]
				q.right = 0
				if i % 2:
					# Now from inches to feet
					q.right = 1
				q.from = "ft" if i % 2 == 0 else "in"
				q.lines = ["gu_units_" + q.from]
				q.key = "%d %s %s" % [q.n, q.pic, q.from]
			5, 6:
				q.kind = "longer"
				q.std = ["2.MD.4"]
				var a := r.randi_range(5, 10 if level == 5 else 7)
				var b := r.randi_range(2, a - 1)
				q.pics = mix(r, ["pencil", "crayon", "spoon", "brush", "feather", "worm"]).slice(0, 2)
				q.long = [a, b]
				q.from = [0, 0] if level == 5 else [r.randi_range(1, 4), r.randi_range(1, 5)]
				q.n = a - b
				q.answers = answers(r, q.n, mix(r, [a, b, q.n + 1, q.n - 1]).filter(func(v): return v > 0))
				q.right = q.answers.find(q.n)
				q.lines = ["gu_longer", "wo_b_" + q.pics[0]]
				q.key = "%d %d %s" % [a, b, q.from]
		return q)

# ---------------------------------------------------------------- Number Line Leap
static func leap(level: int, salt := 0) -> Array:
	return rounds("leap", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "find", top = 100, std = ["2.MD.6"], feet = false}
		match level:
			1:
				q.top = 20
				q.n = [r.randi_range(1, 9), r.randi_range(11, 14), r.randi_range(16, 19), r.randi_range(2, 19)][i]
				if q.n % 5 == 0: q.n += 1
			2: q.n = r.randi_range(1, 9) * 10 if i < 2 else r.randi_range(1, 8) * 10 + 5
			3, 4, 6:
				var b := r.randi_range(1, 4) * 10 + r.randi_range(1, 6)
				if i == 0: b = r.randi_range(1, 4) * 10
				var minus: bool = level == 4 or level == 6 and i % 2 == 0
				var a := r.randi_range(b + 8, 98) if minus else r.randi_range(8, 98 - b)
				q.merge({kind = "jump", a = a, b = b, sign = -1 if minus else 1, n = a - b if minus else a + b}, true)
				q.feet = level == 6
				var n: int = q.n
				q.answers = answers(r, n, mix(r, [n + 10, n - 10, n + 1, n - 1]).filter(func(v): return v > 0 and v <= 100))
				q.right = q.answers.find(n)
				if level == 6: q.std = ["2.MD.5"]
			5:
				var a := r.randi_range(4, 60)
				var d := r.randi_range(1, 3) * 10 + r.randi_range(1, 6)
				if i == 0: d = r.randi_range(2, 4) * 10
				q.merge({kind = "far", a = a, b = d, sign = 1, n = a + d}, true)
				q.answers = answers(r, d, mix(r, [d + 10, d - 10, d + 1, d - 1]).filter(func(v): return v > 0))
				q.right = q.answers.find(d)
		match q.kind:
			"find":
				q.lines = ["le_find", "n_%d" % q.n]
				q.key = str(q.n)
			"jump":
				q.lines = ["le_rope" if q.sign < 0 else "le_road", "n_%d" % q.a, "le_cut" if q.sign < 0 else "le_more", "n_%d" % q.b, "le_feet"] if q.feet else ["le_start", "n_%d" % q.a, "le_fwd" if q.sign > 0 else "le_back", "n_%d" % q.b]
				q.key = "%d%+d" % [q.a, q.b * q.sign]
			"far":
				q.lines = ["le_far", "n_%d" % q.a, "le_to", "n_%d" % q.n]
				q.key = "%d %d" % [q.a, q.n]
		return q)

# ---------------------------------------------------------------- Day and Night Clock
## What we do, when, and its picture. Times are minutes since midnight. Only things that every family does on the same side of noon.
const DAILY := [["rooster", 360, "rooster"], ["sunup", 390, "sun"], ["wake", 420, "bed"], ["breakfast", 450, "pancake"], ["schoolbus", 480, "bus"], ["school", 510, "school"],
	["busback", 930, "bus"], ["play", 960, "ball"], ["dinner", 1080, "pizza"], ["teeth", 1170, "toothbrush"], ["story", 1185, "book"], ["bed", 1200, "asleep"], ["stars", 1260, "star"], ["owl", 1290, "owl"]]
static func day(level: int, salt := 0) -> Array:
	return rounds("day", level, salt, [5, 5, 4, 4, 3, 5][level - 1], func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "half", std = ["2.MD.7"]}
		match level:
			1, 2:
				var pool: Array = (DAILY.filter(func(d): return d[1] < 720) if r.randf() < 0.5 else DAILY.filter(func(d): return d[1] >= 720))
				var d: Array = one(r, pool)
				q.merge({v = d[1], id = d[0], pic = d[2], pm = d[1] >= 720, sky = level == 1, lines = ["dy_%s" % d[0], "tis_%d" % (d[1] % 720), "dy_half"]})
				q.key = d[0]
			3:
				var d: Array = one(r, DAILY)
				var v: int = clampi(d[1] + r.randi_range(-2, 2) * 5, 300, 1410)
				q.merge({kind = "set", v = v, id = d[0], pic = d[2], pm = v >= 720, lines = ["dy_%s" % d[0], "dy_set", "tis_%d" % (v % 720), "dy_pm" if v >= 720 else "dy_am"]}, true)
				q.key = str(v)
			4:
				q.kind = "noon"
				var noon: bool = (i + salt) % 2 == 0
				if i > 1:
					# The other way round: which time is it at noon?
					q.answers = mix(r, ["12:00 a.m.", "12:00 p.m."])
					q.right = q.answers.find("12:00 p.m." if noon else "12:00 a.m.")
					q.lines = ["dy_when_noon" if noon else "dy_when_mid"]
				else:
					q.answers = mix(r, ["noon", "midnight"])
					q.right = q.answers.find("noon" if noon else "midnight")
					q.lines = ["dy_twelve", "dy_pm" if noon else "dy_am", "dy_which"]
				q.v = 720 if noon else 0
				q.pm = noon
				q.turned = i > 1
				q.key = "%s %d" % [noon, i]
			5:
				q.kind = "order"
				var four: Array = mix(r, range(DAILY.size())).filter(func(k): return not DAILY[k][0] in ["busback", "rooster", "sunup", "story"]).slice(0, 4)
				q.items = four
				q.order = four.duplicate()
				q.order.sort()
				q.lines = ["dy_order"]
				q.key = str(q.order)
			6:
				q.kind = "later"
				var hours := 1 if i < 3 else 2
				var v: int = [one(r, [660, 675, 705]), r.randi_range(8, 10) * 60 + 30, r.randi_range(1, 9) * 60 + 720, r.randi_range(0, 3) * 15 + 630, r.randi_range(1, 3) * 60 + 720][i]
				if i % 2 and i < 3: v = 690
				var to := v + hours * 60
				q.v = v
				q.to = to
				q.hours = hours
				var bad: Array = [to + 720 if to < 720 else to - 720, v - hours * 60, to + 60]
				q.answers = answers(r, when(to), bad.map(func(x): return when(x)))
				q.right = q.answers.find(when(to))
				q.lines = ["tis_%d" % (v % 720), "dy_pm" if v >= 720 else "dy_am", "dy_later_%d" % hours]
				q.key = "%d %d" % [v, hours]
		return q)

static func when(v: int) -> String:
	v = posmod(v, 1440)
	return "%d:%02d %s" % [(v / 60 + 11) % 12 + 1, v % 60, "p.m." if v >= 720 else "a.m."]

static func say_when(v: int) -> Array:
	v = posmod(v, 1440)
	return ["tis_%d" % (v % 720), "dy_pm" if v >= 720 else "dy_am"]

# ---------------------------------------------------------------- True or False Machine
static func side_value(s: Array) -> int: return s[0] if s.size() == 1 else s[0] + (s[2] if s[1] == "+" else -s[2])
static func say_side(s: Array) -> Array:
	return s.map(func(x): return "n_%d" % x if x is int else ("tf_plus" if x == "+" else "tf_minus"))

static func truth(level: int, salt := 0) -> Array:
	return rounds("truth", level, salt, 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var top: int = [6, 10, 10, 10, 20, 20][level - 1]
		var yes := r.randf() < 0.5
		var a := r.randi_range(1, top - 2)
		var b := r.randi_range(1, mini(9, top - a))
		var n := a + b
		var off: int = one(r, [1, -1, 2] if level < 5 else [1, -1, 10, -10])
		if n + off < 1 or n + off > 20: off = 1 if n < 20 else -1
		var wrong := 0 if yes else off
		var q := {kind = "judge", std = ["1.OA.7"], yes = yes}
		match level:
			1:
				q.lhs = [a, "+", b]
				q.rhs = [n + wrong]
			2:
				if i % 3 == 1:
					q.lhs = [n]
					q.rhs = [n + wrong]
				else:
					q.lhs = [n + wrong]
					q.rhs = [a, "+", b]
			3:
				if i % 2:
					q.lhs = [n, "\u2212", b]
					q.rhs = [maxi(0, a + wrong)]
				else:
					q.lhs = [maxi(0, a + wrong)]
					q.rhs = [n, "\u2212", b]
				if a + wrong < 0: q.yes = false
			4, 5, 6:
				if level > 4:
					a = r.randi_range(5, 9)
					b = r.randi_range(4, 9)
					n = a + b
				elif n < 4:
					a += 2
					n = a + b
				var c := r.randi_range(1, n - 1)
				if level > 4 and i % 2 == 0 and n > 10: c = 10
				if c == a or c == b: c = a - 1 if a > 1 else a + 1
				var d: int = n - c + (0 if yes else one(r, [1, -1]) if n - c > 1 else 1)
				if level == 6: d = n - c + (one(r, [1, -1, 2]) if n - c > 1 else 1)
				q.lhs = [a, "+", b]
				q.rhs = [c, "+", d]
		q.yes = side_value(q.lhs) == side_value(q.rhs)
		q.key = " ".join((q.lhs + ["="] + q.rhs).map(func(x): return str(x)))
		q.lines = say_side(q.lhs) + ["tf_same"] + say_side(q.rhs) + ["tf_ask"]
		if level == 6:
			# The last number is wrong. Which one makes both sides the same?
			q.kind = "fix"
			q.n = side_value(q.lhs) - q.rhs[0]
			q.answers = answers(r, q.n, mix(r, [q.n + 1, q.n - 1, side_value(q.lhs), q.lhs[2]]).filter(func(v): return v > 0 and v != q.rhs[2]))
			q.right = q.answers.find(q.n)
			q.lines = ["tf_fix"] + say_side(q.lhs) + ["tf_same", "n_%d" % q.rhs[0], "tf_plus", "tf_what"]
		return q)

# ---------------------------------------------------------------- Flip and Group
static func flip(level: int, salt := 0) -> Array:
	return rounds("flip", level, salt, 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "spin", std = ["1.OA.3"]}
		var a := 0
		var b := 0
		match level:
			1:
				a = r.randi_range(1, 6)
				b = r.randi_range(1, 10 - a)
				if a == b: b = b + 1 if a + b < 10 else b - 1
				q.lines = ["fg_spin"]
			2:
				q.kind = "big"
				a = r.randi_range(1, 4)
				b = r.randi_range(7, 9 if i else 8)
				if r.randf() < 0.3:
					a = r.randi_range(8, 9)
					b = r.randi_range(2, 5)
				q.lines = ["n_%d" % a, "tf_plus", "n_%d" % b, "fg_start"]
			3:
				q.kind = "know"
				a = r.randi_range(6, 9)
				b = r.randi_range(2, 5)
				q.lines = ["n_%d" % a, "tf_plus", "n_%d" % b, "fg_is", "n_%d" % (a + b), "fg_so", "n_%d" % b, "tf_plus", "n_%d" % a, "fg_whatis"]
			4, 5, 6:
				q.kind = "three"
				q.std = ["1.OA.2", "1.OA.3"]
				a = r.randi_range(2, 8)
				var c := r.randi_range(1, 9)
				b = 10 - a
				q.easy = "ten"
				if level == 5 or level == 6 and i % 2:
					a = r.randi_range(2, 5)
					b = a
					q.easy = "double"
				while c == a or c == b or a + c == 10 or b + c == 10 or a + b + c > 20: c = r.randi_range(1, 9)
				q.nums = mix(r, [a, b, c])
				q.n = a + b + c
				q.lines = (["fg_story"] if level == 6 else ["fg_three"]) + ["n_%d" % q.nums[0], "tf_plus", "n_%d" % q.nums[1], "tf_plus", "n_%d" % q.nums[2], "fg_pick"]
				q.key = str(q.nums)
		if level < 4:
			q.nums = [a, b]
			q.n = a + b
			q.key = "%d %d" % [a, b]
		var n: int = q.n
		q.answers = answers(r, n, mix(r, [n + 1, n - 1, n + 2, n - 2]).filter(func(v): return v > 0))
		q.right = q.answers.find(n)
		return q)

# ---------------------------------------------------------------- Hundred Chart Hop
static func hop(level: int, salt := 0) -> Array:
	return rounds("hop", level, salt, 5 if level < 3 else 4, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "tap", std = ["1.NBT.5"], a = 0, by = 0}
		match level:
			1, 2:
				q.by = 10 if i % 2 == 0 else -10
				q.a = r.randi_range(1, 89) if q.by > 0 else r.randi_range(12, 100)
				if level == 2: q.kind = "blind"
				q.lines = ["hc_more" if q.by > 0 else "hc_less", "n_%d" % q.a]
			3:
				q.kind = "hops"
				q.std = ["1.NBT.4"]
				q.by = r.randi_range(3, 9)
				q.a = r.randi_range(1, 8) * 10 + r.randi_range(11 - q.by, 9)
				q.lines = ["hc_from", "n_%d" % q.a, "hc_add", "n_%d" % q.by]
			4:
				q.kind = "hops"
				q.std = ["1.NBT.4"]
				q.by = r.randi_range(2, 5) * 10
				q.a = r.randi_range(11, 99 - q.by)
				q.lines = ["hc_from", "n_%d" % q.a, "hc_add", "n_%d" % q.by]
			5:
				q.kind = "hops"
				q.std = ["1.NBT.6"]
				q.a = r.randi_range(4, 10) * 10
				q.by = -r.randi_range(2, q.a / 10 - 1) * 10
				q.lines = ["hc_from", "n_%d" % q.a, "hc_take", "n_%d" % -q.by]
			6:
				q.kind = "blocks"
				q.std = ["2.NBT.8"]
				q.by = [10, 100, -10, -100][i]
				q.a = r.randi_range(2, 8) * 100 + r.randi_range(1, 8) * 10 + r.randi_range(0, 9)
				if i == 0 and r.randf() < 0.4: q.a = q.a / 100 * 100 + 90 + q.a % 10
				q.lines = ["hc_%s" % {10: "more", 100: "more100", -10: "less", -100: "less100"}[q.by]] + say_num(q.a)
		q.n = q.a + q.by
		var n: int = q.n
		q.answers = answers(r, n, mix(r, [q.a - q.by, q.a + signi(q.by), q.a + signi(q.by) * (100 if absi(q.by) == 10 else 10)] if q.kind == "blocks" else [n + q.by, q.a - q.by, q.a + signi(q.by), n + 1]).filter(func(v): return v > 0 and v < 1000 and (v <= 100 or q.kind == "blocks")))
		q.right = q.answers.find(n)
		# On the open chart the frog shows the answer, so there is nothing to pick
		if q.kind in ["tap", "hops"]:
			q.erase("answers")
			q.erase("right")
		q.key = "%d%+d" % [q.a, q.by]
		return q)

# ---------------------------------------------------------------- Shape Detective
## What is true about each shape. Rounded solids have no count of faces here, because books do not agree about them.
const FORMS := {circle = {flat = true, sides = 0}, oval = {flat = true, sides = 0}, triangle = {flat = true, sides = 3}, right_triangle = {flat = true, sides = 3}, square = {flat = true, sides = 4, box = true, same = true}, rectangle = {flat = true, sides = 4, box = true},
	rhombus = {flat = true, sides = 4, same = true}, trapezoid = {flat = true, sides = 4}, parallelogram = {flat = true, sides = 4}, kite = {flat = true, sides = 4}, pentagon = {flat = true, sides = 5, same = true}, hexagon = {flat = true, sides = 6, same = true}, octagon = {flat = true, sides = 8, same = true},
	cube = {faces = 6, edges = 12, corners = 8, squares = true}, rectangular_prism = {faces = 6, edges = 12, corners = 8}, square_pyramid = {faces = 5, edges = 8, corners = 5}, triangular_prism = {faces = 5, edges = 9, corners = 6}, triangular_pyramid = {faces = 4, edges = 6, corners = 4},
	sphere = {roll = true}, cone = {roll = true, point = true}, cylinder = {roll = true}}
## Does a clue fit a shape? Clues look like "sides 4", "flat", "solid", "not square".
static func fits(clue: String, k: String) -> bool:
	var f: Dictionary = FORMS[k]
	var p := clue.split(" ")
	match p[0]:
		"flat": return f.get("flat", false)
		"solid": return not f.get("flat", false)
		"box", "same", "roll", "point", "squares": return f.get(p[0], false)
		"not": return k != p[1]
		"fewer": return f.get("sides", 99) < int(p[1])
	return f.get(p[0], -1) == int(p[1])

static func clue_text(c: String) -> String:
	var p := c.split(" ")
	match p[0]:
		"flat": return "I am flat."
		"solid": return "I am solid."
		"box": return "All my corners are square."
		"same": return "All my sides are the same length."
		"roll": return "I can roll."
		"point": return "I have just one point."
		"squares": return "All my faces are squares."
		"fewer": return "I have fewer than %s sides." % p[1]
		"not": return "I am not a %s." % p[1].replace("_", " ")
	return "I have %s %s." % [p[1] if p[1] != "0" else "no", p[0]]

static func clue(level: int, salt := 0) -> Array:
	return rounds("clue", level, salt, 4 if level != 4 else 5, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var q := {kind = "find", std = ["1.G.1"]}
		if level == 4:
			q.kind = "help"
			var k: String = one(r, ["triangle", "square", "rectangle", "hexagon", "pentagon"])
			var tint: String = one(r, ["red", "blue", "green"])
			var bad: String = one(r, ["It is %s." % tint, "It is big.", "It is little.", "It points up." if k == "triangle" else "It is turned."])
			var n: int = FORMS[k].sides
			q.shape = k
			q.tint = tint
			q.answers = answers(r, bad, ["It has %d sides." % n, "It has %d corners." % n])
			q.right = q.answers.find(bad)
			q.lines = ["cl_help_" + k]
			q.key = k + bad
			return q
		var set_: Array = []
		var clues: Array = []
		match level:
			1:
				q.std = ["K.G.4"]
				var n: int = one(r, [3, 4, 5, 6, 0])
				clues = ["sides %d" % n]
				set_ = [one(r, {3: ["triangle", "right_triangle"], 4: ["square", "rectangle", "trapezoid"], 5: ["pentagon"], 6: ["hexagon"], 0: ["circle"]}[n])]
				for m in mix(r, [0, 3, 4, 5, 6, 8]): if m != n and set_.size() < 5: set_.append(one(r, {3: ["triangle"], 4: ["square", "rectangle", "rhombus"], 5: ["pentagon"], 6: ["hexagon"], 8: ["octagon"], 0: ["circle"]}[m]))
			2:
				q.std = ["K.G.4", "K.G.3"]
				var o: Array = one(r, [[["flat", "sides 4"], "rectangle", ["triangle", "circle", "cube", "rectangular_prism", "hexagon"]], [["solid", "roll"], "sphere", ["circle", "oval", "cube", "square_pyramid", "rectangle"]], [["flat", "sides 3"], "triangle", ["square_pyramid", "cone", "square", "circle", "pentagon"]],
					[["solid", "point"], "cone", ["triangle", "kite", "cylinder", "cube", "sphere"]], [["solid", "faces 6"], "cube", ["square", "sphere", "cone", "square_pyramid", "rectangle"]], [["flat", "sides 0"], "circle", ["sphere", "cone", "square", "triangle", "cube"]]])
				clues = o[0]
				set_ = [o[1]] + mix(r, o[2])
			3:
				var o: Array = one(r, [[["sides 4", "same"], "rhombus", ["rectangle", "trapezoid", "triangle", "pentagon", "hexagon"]], [["sides 4", "box"], "rectangle", ["rhombus", "trapezoid", "triangle", "kite", "octagon"]], [["fewer 5", "same"], "square", ["rectangle", "trapezoid", "kite", "pentagon", "hexagon"]],
					[["box", "not square"], "rectangle", ["square", "rhombus", "parallelogram", "triangle", "hexagon"]], [["same", "not square"], "rhombus", ["square", "rectangle", "kite", "trapezoid", "parallelogram"]]])
				clues = o[0]
				set_ = [o[1]] + mix(r, o[2])
			5:
				var o: Array = one(r, [[["faces 6", "squares"], "cube", ["rectangular_prism", "square_pyramid", "triangular_prism", "triangular_pyramid"]], [["faces 5", "corners 5"], "square_pyramid", ["cube", "triangular_prism", "rectangular_prism", "triangular_pyramid"]],
					[["faces 5", "edges 9"], "triangular_prism", ["cube", "square_pyramid", "rectangular_prism", "triangular_pyramid"]], [["corners 4"], "triangular_pyramid", ["cube", "square_pyramid", "rectangular_prism", "triangular_prism"]], [["edges 12", "not cube"], "rectangular_prism", ["cube", "square_pyramid", "triangular_prism", "triangular_pyramid"]]])
				clues = o[0]
				set_ = [o[1]] + mix(r, o[2])
				q.std = ["2.G.1", "K.G.4"]
			6:
				var o: Array = one(r, [[["flat", "sides 4", "box", "not square"], "rectangle", ["cube", "pentagon", "rhombus", "square", "hexagon"]], [["flat", "same", "not square"], "rhombus", ["cube", "square", "rectangle", "kite", "trapezoid"]], [["solid", "faces 6", "squares"], "cube", ["square", "rectangular_prism", "triangular_prism", "hexagon", "sphere"]],
					[["flat", "fewer 6", "sides 5"], "pentagon", ["hexagon", "cube", "square", "octagon", "triangle"]], [["flat", "sides 4", "same", "box"], "square", ["rhombus", "rectangle", "cube", "pentagon", "kite"]], [["flat", "sides 6"], "hexagon", ["pentagon", "octagon", "cube", "square", "rectangular_prism"]]])
				clues = o[0]
				set_ = [o[1]] + mix(r, o[2])
				q.std = ["2.G.1"]
		q.target = set_[0]
		q.set_ = mix(r, set_)
		q.clues = clues
		# Turned and stretched, so that looks do not give it away
		q.turn = q.set_.map(func(k): return 0.0 if level < 3 or not FORMS[k].get("flat", false) else r.randf_range(-0.6, 0.6))
		q.lines = ["cl_who", "cl_" + clues[0].replace(" ", "_"), "cl_tapnot"]
		q.key = str(clues)
		return q)

# ---------------------------------------------------------------- Tile the Floor
static func tile(level: int, salt := 0) -> Array:
	return rounds("tile", level, salt, 4 if level != 1 else 3, func(r: RandomNumberGenerator, i: int) -> Dictionary:
		var rows := r.randi_range(1, 2) if level == 1 else r.randi_range(2, 4)
		var cols := r.randi_range(2, 4) if level == 1 else r.randi_range(3, 5)
		if level == 1 and i > 0: rows = 2
		if level >= 4: rows = r.randi_range(3, 4)
		var n := rows * cols
		var q := {kind = {1: "lay", 2: "lay", 3: "draw", 4: "edge", 5: "rug", 6: "two"}[level], rows = rows, cols = cols, n = n, std = ["2.G.2"], key = "%d %d" % [rows, cols]}
		q.answers = answers(r, n, mix(r, [n + cols, n - cols, rows + cols, n + 1, n - 1]).filter(func(v): return v > 1))
		q.right = q.answers.find(n)
		q.lines = [{lay = "tl_lay", draw = "tl_draw", edge = "tl_edge", rug = "tl_rug", two = "tl_two"}[q.kind]]
		if level == 5:
			# The rug leaves at least one whole row and one whole column to see
			q.rug = [r.randi_range(1, cols - 2), r.randi_range(1, rows - 2), 2, 2] if rows > 3 else [r.randi_range(1, cols - 2), 1, 2, 1]
		if level == 6:
			var r2 := r.randi_range(2, 4)
			var c2 := r.randi_range(2, 6)
			while r2 * c2 == n or absi(r2 * c2 - n) > 6 or r2 == rows and c2 == cols:
				r2 = r.randi_range(2, 4)
				c2 = r.randi_range(2, 6)
			q.other = [r2, c2]
			q.big = 0 if n > r2 * c2 else 1
			q.erase("answers")
			q.erase("right")
			q.key += " %d %d" % [r2, c2]
		return q)

# ---------------------------------------------------------------- the reading world, in Abc.gd
static func train(level: int, salt := 0) -> Array: return Abc.train(level, salt)
static func sand(level: int, salt := 0) -> Array: return Abc.sand(level, salt)
static func bubbles(level: int, salt := 0) -> Array: return Abc.bubbles(level, salt)
static func rhyme(level: int, salt := 0) -> Array: return Abc.rhyme(level, salt)
static func drum(level: int, salt := 0) -> Array: return Abc.drum(level, salt)
static func slide(level: int, salt := 0) -> Array: return Abc.slide(level, salt)
static func bake(level: int, salt := 0) -> Array: return Abc.bake(level, salt)
static func glow(level: int, salt := 0) -> Array: return Abc.glow(level, salt)
static func swipe(level: int, salt := 0) -> Array: return Abc.swipe(level, salt)
static func silly(level: int, salt := 0) -> Array: return Abc.silly(level, salt)
static func doit(level: int, salt := 0) -> Array: return Abc.doit(level, salt)
static func monster(level: int, salt := 0) -> Array: return Abc.monster(level, salt)
static func storytime(level: int, salt := 0) -> Array: return Abc.storytime(level, salt)
