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
			q.n = [[4, 5], [6, 7], [8, 9]][level - 1][i]
			if level == 3: q.n = r.randi_range(8, 10)
			q.ways = q.n / 2 if level < 3 else 3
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
