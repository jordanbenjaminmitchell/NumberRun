extends "res://tests/fingers.gd"
## The K-2 activities: thousands of questions, every spoken line, and every level played with a finger, with a miss first and without.
## Run with: godot --headless --fixed-fps 60 --script tests/k2.gd [-- questions|play] [WxH] [act=Croc]
var Kit: GDScript
var Lv: GDScript
var snd
var main
const SIZES := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]

func acts() -> Array:
	var out: Array = []
	for m in Lv.ACTS: if mine(m): for i in Lv.ACTS[m].size(): if Lv.ACTS[m][i] != "": out.append([Lv.ACTS[m][i], m, i])
	return out

## The reading world has a test of its own, tests/abc.gd.
func mine(m: String) -> bool: return not m in Lv.READING
func seen_words() -> void: pass

func have(line: String) -> bool:
	return ResourceLoader.exists("res://voice/%s.mp3" % line) or ResourceLoader.exists("res://voice/%s_liam.mp3" % line)

# ---------------------------------------------------------------- questions
func sum(a: Array) -> int:
	return a.reduce(func(x, y): return x + y, 0)

func questions() -> void:
	var lines := {}
	for q in acts():
		var act: String = q[0]
		for level in range(1, 7):
			var many := 0
			var spots := {}
			var salt := 0
			while many < 2000:
				var rounds: Array = Kit.call(act.to_lower(), level, salt)
				salt += 1
				var keys := {}
				if not check(rounds.size() >= 2, "%s %d has rounds" % [act, level]): return
				for r in rounds:
					many += 1
					var id := "%s %d %s" % [act, level, r.key]
					if keys.has(r.key) and not r.kind in ["merge"]: check(false, id + " comes twice in one level")
					keys[r.key] = true
					for l in r.lines: lines[l] = id
					if r.get("ask") is Dictionary: for l in r.ask.get("lines", []): lines[l] = id
					if not r.std.all(func(c): return c.length() >= 5): check(false, id + " has no standard")
					if r.has("answers"):
						spots[r.right] = spots.get(r.right, 0) + 1
						fair(id, r.answers, r.right)
					if r.get("ask") is Dictionary and r.ask.has("answers"): fair(id + " ask", r.ask.answers, r.ask.right)
					call("true_" + act.to_lower(), id, level, r)
			done += many
			if spots.size(): check(spots.size() >= (3 if not act in ["Day", "Guess", "Silly"] else 2) and spots.values().max() < many * 0.7, "%s %d: the answer moves around %s" % [act, level, spots])
	for l in lines: check(have(l), "no recording for %s, in %s" % [l, lines[l]])
	# Every line named in the code
	var find := RegEx.create_from_string("\"((?:mo|wo|gu|le|dy|fl|bx|sc|ci|ta|pl|ro|te|cr|da|hb|tr|gg|st|wy|tw|cw|cn|tc|wm2|eg|tn|sw|bb|ry|dr|gl|ck|gw|sp|sl|mn|ty|cu|wb|tf|fg|hc|cl|tl)_[a-z0-9_]+)\"")
	for f in DirAccess.get_files_at("res://scripts/k2"):
		if not f.ends_with(".gd"): continue
		for m in find.search_all(FileAccess.get_file_as_string("res://scripts/k2/" + f)):
			var l := m.get_string(1)
			if not l.ends_with("_"): check(have(l), "no recording for %s, in %s" % [l, f])
	for k in load("res://scripts/Tip.gd").SAY: check(have("tip_" + k), "no recording for tip " + k)
	for m in Lv.PLACES: for i in Lv.PLACES[m].size(): check(have("story_" + Lv.act(m, i * 6 + 1).to_lower() if Lv.act(m, i * 6 + 1) != "" else "story_%s_%d" % [m, i + 1]), "no recording for place %s %d" % [m, i + 1])

func fair(id: String, answers: Array, right: int) -> void:
	if not (answers.size() >= 2 and right >= 0 and right < answers.size()): check(false, id + " has a right answer")
	for i in answers.size(): for j in i: if str(answers[i]) == str(answers[j]): check(false, id + " offers %s twice" % answers[i])

func must(ok: bool, what: String) -> void:
	if not ok: check(false, what)

func true_croc(id: String, level: int, r: Dictionary) -> void:
	must(r.sign == ("=" if r.a == r.b else ">" if r.a > r.b else "<"), id + " sign")
	must(mini(r.a, r.b) > 0 and maxi(r.a, r.b) <= (99 if level < 4 else 999), id + " range")
	for i in 2: if r.forms[i] != "" and "+" in r.forms[i]: must(sum(Array(r.forms[i].split(" + ")).map(func(x): return int(x))) == [r.a, r.b][i], id + " parts")

func true_dance(id: String, _level: int, r: Dictionary) -> void:
	must(r.odd == (r.n % 2 == 1) and r.n >= 2 and r.n <= 20, id + " odd")
	if r.kind == "double":
		must(r.answers[r.right] * 2 == r.n, id + " double")
		for i in r.answers.size(): must(i == r.right or r.answers[i] * 2 != r.n, id + " only one")

func true_harbor(id: String, _level: int, r: Dictionary) -> void:
	match r.kind:
		"skip":
			for i in 4: must(r.list[i + 1] - r.list[i] == r.by, id + " steps")
			must(r.list[4] <= 1000 and r.answers[r.right] == r.list[r.gap], id + " gap")
		"forms": must(r.answers[r.right] == r.n and r.answers.all(func(v): return v >= 100 and v <= 999), id + " forms")
		"worth": must(r.answers[r.right] == int(str(r.n)[r.at]) * [100, 10, 1][r.at] and str(r.n).count(str(r.n)[r.at]) == 1, id + " worth")
		"regroup": must(r.h * 100 + r.tn * 10 == r.n and r.answers[r.right] == r.n and r.n < 1000, id + " regroup")
		"build": must(r.n >= 100 and r.n <= 999, id + " build")

func true_trade(id: String, level: int, r: Dictionary) -> void:
	must(r.n == (sum(r.nums) if r.op == "+" else r.nums[0] - r.nums[1]) and r.answers[r.right] == r.n, id + " sum")
	must(r.n > 0 and maxi(r.n, r.nums.max()) <= (99 if level < 5 else 999), id + " range")
	if r.op == "+": must((Kit.carries(r.nums) > 0) == (level != 1), id + " trades")
	else: must(r.nums[0] % 10 < r.nums[1] % 10, id + " breaks one")

func true_garden(id: String, level: int, r: Dictionary) -> void:
	if r.has("lengths"):
		must(r.lengths.all(func(v): return v >= r.lo and v <= r.hi) and r.hi <= 9, id + " on the line")
		var v: int = r.ask.answers[r.ask.right]
		if r.ask.how == "most": for k in range(r.lo, r.hi + 1): must(k == v or r.lengths.count(k) < r.lengths.count(v), id + " most")
		else: must(r.lengths.count(int(r.ask.lines[1].trim_prefix("in_"))) == v, id + " count")
		must(range(r.lo, r.hi + 1).all(func(k): return r.lengths.count(k) <= 4 or level == 5), id + " stack")
		return
	must(r.counts.all(func(v): return v >= 1 and v <= 7) and r.counts.size() == r.things.size(), id + " counts")
	if r.ask.has("on"):
		var on: Array = r.ask.on.map(func(k): return r.counts[k])
		must(r.ask.answers[r.ask.right] == (sum(on) if r.ask.how in ["all", "both"] else on[0] - on[1]), id + " answer")
		if r.ask.how in ["more", "fewer"]: must(on[0] > on[1], id + " bigger first")

func true_story(id: String, level: int, r: Dictionary) -> void:
	var n: Array = r.nums
	var want := 0
	match r.how:
		"add", "part": want = {a = n[2] - n[1], b = n[2] - n[0], c = n[0] + n[1]}[r.unknown]
		"sub": want = {a = n[1] + n[2], b = n[0] - n[2], c = n[0] - n[1]}[r.unknown]
		"comp": want = {big = n[1] + n[2], small = n[0] - n[2], d = n[0] - n[1]}[r.unknown]
		"three": want = n[0] + n[1] + n[2]
		"two": want = n[0] + (n[1] if r.unknown[0] == "+" else -n[1]) + (n[2] if r.unknown[1] == "+" else -n[2])
		"split":
			must(n[0] + n[1] == n[2], id + " split")
			for i in r.answers.size(): must((sum(Array(r.answers[i].split(" + ")).map(func(x): return int(x))) == r.n) == (i == r.right), id + " only one split")
			return
	must(want == r.n and r.answers[r.right] == r.n, "%s: %d, not %d" % [id, r.n, want])
	must(n.max() <= [0, 10, 10, 20, 20, 100, 100][level] and n.min() > 0, id + " range")
	# What the numbers in the words say has to be what is on the stage
	for w in " ".join(r.text).replace(".", " ").replace(",", " ").split(" ", false): if w.is_valid_int(): must(n.has(int(w)), id + " says a number that is not there")
	must(not (" %d " % r.n in " ".join(r.text)) or n.count(r.n) > 1 or r.text.all(func(x): return true) and r.how == "two", id + " gives its answer away")

func true_tally(id: String, level: int, r: Dictionary) -> void:
	must(r.n >= 1 and r.n <= 20, id + " range")
	must(r.answers[r.right] == r.n + int(r.kind == "give"), id + " how many")
	if r.kind == "give": must(r.get("more", 0) >= 1, id + " has some to leave behind")
	must((r.kind == "give") == (level == 6), id + " kind")

func true_trace(id: String, level: int, r: Dictionary) -> void:
	must(r.n >= 0 and r.n <= 20, id + " range")
	must(r.blind == (level == 6), id + " blind")
	for d in str(r.n): must(Kit.PEN[int(d)].size() in [1, 2], id + " has strokes")

func true_plates(id: String, _level: int, r: Dictionary) -> void:
	must(mini(r.a, r.b) >= 1 and maxi(r.a, r.b) <= 10, id + " range")
	if r.ask == "gap": must(r.answers[r.right] == absi(r.a - r.b) and r.a != r.b, id + " gap")
	else: must(r.right == (0 if r.a == r.b else (-1 if (r.a > r.b) == (r.ask in ["more", "bigger"]) else 1)), id + " side")

func true_road(id: String, _level: int, r: Dictionary) -> void:
	for i in 4: must(r.row[i + 1] - r.row[i] == r.by, id + " steps")
	must(r.row.min() >= 1 and r.row.max() <= 120, id + " range")
	for g in r.gaps.size():
		must(r.gaps[g] >= 2 and r.sets[g].count(r.row[r.gaps[g]]) == 1 and r.sets[g].size() == 3, id + " set")
		for i in 3: for j in i: must(r.sets[g][i] != r.sets[g][j], id + " offers twice")

func true_tens(id: String, level: int, r: Dictionary) -> void:
	must(r.n >= 11 and r.n <= 99 and (level > 3 or r.n <= 19), id + " range")
	if r.kind != "make": must(r.answers[r.right] == (r.n - 10 if r.kind == "part" else r.n), id + " answer")
	if r.kind == "pack": must(r.o >= 11 and r.o <= 19, id + " ones")

func true_eggs(id: String, level: int, r: Dictionary) -> void:
	must(r.n <= 10 and r.n >= 4, id + " range")
	if r.kind == "ways": must(r.ways >= 2 and r.ways <= r.n / 2, id + " has that many ways")
	else: must(r.answers[r.right] + r.see == r.n and r.answers[r.right] > 0 and (level == 4 or r.n == 10), id + " hidden")

func true_clean(id: String, _level: int, r: Dictionary) -> void:
	for b in r.bins.size(): must(r.toys.filter(func(o): return o.bin == b).size() == r.counts[b], id + " counts")
	must(r.toys.size() == sum(r.counts), id + " toys")
	if r.by == "kind": for o in r.toys: must(o.pic == r.bins[o.bin], id + " kind")
	if r.by == "color": for o in r.toys: must(Kit.HUES[r.bins[o.bin]].has(o.pic), id + " color")
	match r.then:
		"many": must(r.answers[r.right] == r.counts[r.about], id + " many")
		"all": must(r.answers[r.right] == sum(r.counts), id + " all")
		"gap": must(r.answers[r.right] == r.counts.max() - r.counts.min(), id + " gap")
		"order": for i in r.counts.size(): must(r.counts.count(r.counts[i]) == 1, id + " no ties")

func true_where(id: String, _level: int, r: Dictionary) -> void:
	must(Kit.SPOTS.has(r.at), id + " spot")
	must(not (r.at == "below" and r.thing in ["cube", "ball", "cylinder", "barrel", "bush"]), id + " cannot be under it")
	must(not (r.at == "behind" and r.thing in ["table", "shelf"]), id + " would hide nothing")
	if not r.move: must(r.answers[r.right] == r.at, id + " answer")
	for s in Kit.SPOTS: must(have("wb_%s_%s" % [s, r.thing]), id + " can be said")

func true_flash(id: String, level: int, r: Dictionary) -> void:
	must(r.answers[r.right] == r.a + r.d and r.n >= 0 and maxi(r.a, r.n) <= [0, 5, 5, 10, 20, 20, 20][level], id + " fact")
	must(have("eq_%d_%s%d" % [r.a, "p" if r.d > 0 else "m", absi(r.d)]), id + " can be said")

func side(list: Array, v: int) -> int:
	var n: Array = list.map(func(x): return v if str(x) == "?" else x)
	return n[0] if n.size() == 1 else n[0] + (n[2] if n[1] == "+" else -n[2])

func true_box(id: String, level: int, r: Dictionary) -> void:
	must(r.answers[r.right] == r.v and side(r.lhs, r.v) == side(r.rhs, r.v), id + " balances")
	for v in range(0, 25): must(v == r.v or side(r.lhs, v) != side(r.rhs, v), id + " only one number")
	must(r.to - r.from in [r.v, r.to - r.v, r.v - r.from] and r.to > r.from, id + " hops")
	must(maxi(r.to, r.v) <= (10 if level < 4 else 20), id + " range")
	must((r.lhs + r.rhs).map(func(x): return str(x)).count("?") == 1, id + " one box")

func true_sticks(id: String, level: int, r: Dictionary) -> void:
	must((r.kind == "cube") == (level == 4), id + " kind")
	if r.kind == "draw": must(r.sides in [3, 4, 5, 6], id + " sides")

## Fills a shape by hand, trying every piece, to be sure that it can be done.
func fill(list: Array, places: Array, used: Array, want: Array) -> Array:
	var hole := used.find(false)
	if hole < 0: return want
	for p in places:
		if not p[1].has(hole) or p[1].any(func(i): return used[i]): continue
		var now := used.duplicate()
		for i in p[1]: now[i] = true
		var got := fill(list, places, now, want + [p])
		if got.size(): return got
	return []

func true_city(id: String, _level: int, r: Dictionary) -> void:
	if r.kind == "tower":
		must(r.plan.size() >= 3 and r.plan.slice(0, -1).all(func(k): return k != "cone"), id + " stands")
		for i in range(1, r.plan.size()): must(r.plan[i] != r.plan[i - 1], id + " changes")
		return
	if city_seen.has(r.key): return
	city_seen[r.key] = true
	var c: Array = Kit.cells(r.shape)
	must(Kit.places(c, r.no).is_empty(), id + ": %s never fits" % r.no)
	var ways := 0
	for t in r.tray:
		if t == r.no: continue
		must(Kit.places(c, t).size() > 0, id + ": %s fits somewhere" % t)
		var got := fill(c, Kit.places(c, t).map(func(p): return [t, p]), c.map(func(_x): return false), [])
		if got.size(): ways += 1
	if r.other: must(ways >= 2, id + " has two ways, not %d" % ways)
var city_seen := {}

func coins_for(list: Array) -> int: return sum(list.map(func(k): return Kit.COINS.get(k, Kit.BILLS.get(k, 0))))

func true_store(id: String, level: int, r: Dictionary) -> void:
	match r.kind:
		"coins":
			must(r.coins.has(r.want), id + " has the coin")
			if r.ask == "worth": must(r.answers[r.right] == Kit.COINS[r.want], id + " worth")
		"pay":
			must(r.price > 0 and r.price <= (50 if level == 2 else 99 if level == 3 else 100), id + " price")
			var list: Array = Kit.change(r.price, r.dollars)
			must(coins_for(list) == r.price and list.size() <= (10 if r.dollars else 9), id + " can be paid, %s" % [list])
			if r.other: must(list.any(func(k): return k != "penny") and list.size() < 13, id + " another way")
		"tale": must(r.n == r.nums[0] + (r.nums[1] if r.how == "both" else -r.nums[1]) and r.answers[r.right] == r.n and r.n > 0 and r.n <= 100, id + " sum")
		"enough":
			must(coins_for(r.purse) == r.have and r.yes == (r.have >= r.price) and r.n == absi(r.have - r.price), id + " purse")
			must(r.ask.answers[r.ask.right] == r.n and r.purse.size() <= 16, id + " left, %d" % r.purse.size())

func true_worms(id: String, _level: int, r: Dictionary) -> void:
	if r.kind == "clues":
		# The clues put all three in order, and there is only one way
		var ways := 0
		for a in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
			var o: Array = a.map(func(k): return r.order[k])
			if r.clues.all(func(c): return (o.find(c[0]) > o.find(c[2])) == (c[1] == "longer")):
				ways += 1
				must(o == r.order, id + " order")
		must(ways == 1, id + " has one order, %d" % ways)
		return
	var l: Array = r.long.duplicate()
	l.sort()
	for i in range(1, l.size()): must(l[i] - l[i - 1] > 0.1 and l[-1] <= 1.03, id + " can be told apart")

func true_guess(id: String, level: int, r: Dictionary) -> void:
	match r.kind:
		"guess": must(r.n >= 2 and r.n < r.top, id + " fits")
		"units": must(r.answers[r.right] == ("bigger" if r.from == "ft" else "smaller"), id + " units")
		"longer": must(r.answers[r.right] == r.long[0] - r.long[1] and r.n > 0 and r.from[0] + r.long[0] <= 12 and r.from[1] + r.long[1] <= 12, id + " on the ruler")
		"sense": must(have("ba_" + r.answers[r.right].replace(" ", "_")) and r.answers.size() == 3, id + " can be said")

func true_leap(id: String, level: int, r: Dictionary) -> void:
	must(r.n > 0 and r.n <= r.top, id + " on the line")
	if r.kind != "find": must(r.n == r.a + r.b * r.sign and r.answers[r.right] == (r.b if r.kind == "far" else r.n), id + " jump")

func true_day(id: String, _level: int, r: Dictionary) -> void:
	match r.kind:
		"half", "set": must(r.pm == (r.v >= 720) and r.v % 5 == 0, id + " half")
		"later": must(r.answers[r.right] == Kit.when(r.v + r.hours * 60), id + " later")
		"order": for i in range(1, 4): must(Kit.DAILY[r.order[i]][1] > Kit.DAILY[r.order[i - 1]][1], id + " order")

func true_truth(id: String, level: int, r: Dictionary) -> void:
	var a: int = Kit.side_value(r.lhs)
	var b: int = Kit.side_value(r.rhs)
	must(r.yes == (a == b) and maxi(a, b) <= 20 and mini(a, b) >= 0, id + " truth")
	if r.kind == "fix": must(a != b and r.rhs[0] + r.answers[r.right] == a and not r.answers.has(r.rhs[2]), id + " fix")
	for x in r.lhs + r.rhs: if x is int: must(x >= 0 and x <= 20, id + " numbers")

func true_flip(id: String, level: int, r: Dictionary) -> void:
	must(sum(r.nums) == r.n and r.answers[r.right] == r.n and r.n <= (10 if level == 1 else 20) and r.nums.min() > 0, id + " sum")
	if level == 2 or level == 3: must(r.nums[0] != r.nums[1], id + " one is bigger")
	if r.kind == "three":
		var easy := 0
		for i in 3: for j in i: if r.nums[i] == r.nums[j] or r.nums[i] + r.nums[j] == 10: easy += 1
		must(easy == 1, id + " has one easy pair, not %d" % easy)

func true_hop(id: String, level: int, r: Dictionary) -> void:
	must(r.n == r.a + r.by and (not r.has("answers") or r.answers[r.right] == r.n) and r.a > 0 and r.n > 0 and maxi(r.a, r.n) <= (100 if level < 6 else 999), id + " hop")
	if level == 3: must(r.n / 10 > r.a / 10, id + " crosses a ten")

func true_clue(id: String, _level: int, r: Dictionary) -> void:
	if r.kind == "help": return
	var fit: Array = r.set_.filter(func(k): return r.clues.all(func(c): return Kit.fits(c, k)))
	must(fit == [r.target], id + " leaves %s, not only %s" % [fit, r.target])
	for c in r.clues: must(Kit.clue_text(c).length() > 5 and have("cl_" + c.replace(" ", "_")), id + " clue " + c)
	must(have("sn_" + r.target), id + " name")

func true_tile(id: String, _level: int, r: Dictionary) -> void:
	must(r.n == r.rows * r.cols, id + " tiles")
	if r.kind == "two":
		var b: int = r.other[0] * r.other[1]
		must(b != r.n and (r.big == 0) == (r.n > b), id + " bigger floor")
	else: must(r.answers[r.right] == r.n, id + " answer")
	if r.kind == "rug": must(r.rug[0] > 0 and r.rug[1] > 0 and r.rug[0] + r.rug[2] <= r.cols and r.rug[1] + r.rug[3] <= r.rows, id + " rug")

# ---------------------------------------------------------------- playing with a finger
func act_now():
	for c in main.get_children(): if c.get("stage") != null and not c.is_queued_for_deletion(): return c
	return null

func press(a, i: int) -> bool:
	if not is_instance_valid(a) or a.box == null: return check(false, "nothing to press")
	var list: Array = a.box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion())
	if not check(i < list.size(), "button %d of %d in %s" % [i, list.size(), a.q.kind]): return false
	await tap(middle(list[i]))
	return true

func named(a, label: String) -> bool:
	for c in a.box.get_children(): if c is Button and not c.is_queued_for_deletion() and c.label == label:
		await tap(middle(c))
		return true
	return check(false, "no %s button in %s" % [label, a.q.key])

## Waits until something is true, and says so when it never is.
func hold(what: Callable, name: String, secs := 14.0) -> bool:
	for i in int(secs * 60):
		if what.call(): return true
		await process_frame
		if i % 60 == 0: await put_away()
	return check(false, name)

## Taps a Remember card that came late.
func put_away() -> void:
	var a = act_now()
	if a == null: return
	for c in a.get_children(): if c is Control and c.get("up") == true and c.t > 0.5:
		await tap(root.get_visible_rect().size / 2)
		return

func at(a, p: Vector2) -> void:
	await tap(a.get_global_transform_with_canvas() * p)

## Nothing hangs over the edge, and no two buttons touch.
func tidy(a, name: String) -> void:
	var all := Rect2(Vector2.ZERO, a.size).grow(2)
	var list: Array = []
	for c in a.find_children("*", "BaseButton", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree(): continue
		var r := Rect2(c.global_position - a.global_position, c.size)
		check(all.encloses(r), "%s: a button hangs over the edge at %s" % [name, r])
		check(minf(r.size.x, r.size.y) >= 84, "%s: a button is too small, %s" % [name, r.size])
		for o in list: check(not o.grow(-3).intersects(r), "%s: buttons overlap at %s and %s" % [name, o, r])
		list.append(r)

func play() -> void:
	var only := ""
	for x in OS.get_cmdline_user_args(): if x.begins_with("act="): only = x.trim_prefix("act=")
	var turn := 0
	for q in acts():
		if only != "" and q[0] != only: continue
		for level in range(1, 7):
			for wrong in [true, false]:
				turn += 1
				root.size = SIZES[turn % 4]
				await frames(3)
				await one_level(q[0], q[1], q[2] * 6 + level, wrong)

func one_level(act: String, mode: String, level: int, wrong: bool) -> void:
	var name := "%s %d at %s%s" % [act, level, root.size, " with a miss" if wrong else ""]
	if OS.has_environment("LOUD"): print(name)
	save.cfg.set_value("stars", Lv.star_key(mode, level), 0)
	main.open("act", {mode = mode, level = level, salt = level + (7 if wrong else 0)})
	await frames(5)
	var a = act_now()
	if not check(a != null, name + " opens"): return
	var i := -1
	while i + 1 < a.rounds.size():
		i += 1
		if not await hold(func(): return a.stage in ["play", "ask", "tell", "lay"] and a.round_i == i, name + " gets to round %d, not %s" % [i, a.stage]): return
		await frames(20)
		tidy(a, name)
		var before: int = a.slips
		await call("do_" + act.to_lower(), a, wrong and i == 0)
		if wrong and i == 0: check(a.slips > before, name + ": a miss counts")
		elif not wrong: check(a.slips == before, "%s round %d: no miss, %s" % [name, i, a.q])
		# A Remember card may be up. A tap puts it away.
		if not await hold(func(): return a.stage in ["pause", "win"] or a.round_i > i, "%s: round %d is won, stage %s, %s" % [name, i, a.stage, a.q]): return
	if not await hold(func(): return a.stage == "win", name + " is won", 20): return
	check(save.stars(mode, level) == (2 if wrong else 3), "%s: %d stars" % [name, save.stars(mode, level)])
	if act_now() != null: main.open("map", {mode = mode, page = (level - 1) / 6})
	await frames(3)

## After a miss: lets the card come, closes it, and waits for the next try.
func calm(a, stages := ["play", "ask"]) -> void:
	for i in 700:
		await process_frame
		for c in a.get_children(): if c is Control and c.get("up") == true and c.t > 0.5:
			await tap(root.get_visible_rect().size / 2)
			await frames(4)
			break
		if a.stage in stages and i > 100 and not a.get_children().any(func(c): return c.get("up") == true): return

func do_tally(a, wrong: bool) -> void:
	await frames(50)
	if a.q.kind == "give":
		if wrong:
			await at(a, a.things[0].p)
			await frames(6)
			await named(a, "Done")
			await calm(a, ["play"])
		for k in a.things.size():
			if a.many >= a.q.n: break
			if not a.things[k].take: await at(a, a.things[k].p)
			await frames(3)
		check(a.many == a.q.n, "%d in the basket, not %d" % [a.many, a.q.n])
		await named(a, "Done")
	else:
		await at(a, a.things[0].p)
		await at(a, a.things[0].p)
		check(a.many == 1, "a second tap does not count twice, %d" % a.many)
		for k in range(1, a.things.size()):
			await at(a, a.things[k].p)
			await frames(2)
		check(a.many == a.q.n, "all of them are counted, %d of %d" % [a.many, a.q.n])
	if not await hold(func(): return a.stage == "ask", "the question comes"): return
	await frames(6)
	tidy(a, "tally answers")
	if wrong and a.q.kind != "give":
		await press(a, (a.q.right + 1) % 3)
		await calm(a, ["ask"])
	await press(a, a.q.right)

func touch(a, p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	e.position = a.get_global_transform_with_canvas() * p
	e.global_position = e.position
	root.push_input(e, true)
	await process_frame

func slide(a, p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = a.get_global_transform_with_canvas() * p
	e.global_position = e.position
	root.push_input(e, true)
	await process_frame

func do_trace(a, wrong: bool) -> void:
	if wrong:
		await touch(a, a.at(0, 0), true)
		for i in 14: await slide(a, a.at(0, 0) + Vector2(0, 30).rotated(0.4) + Vector2(a.size.x * 0.05 * i, 30 * i))
		await touch(a, Vector2(900, 600), false)
		await calm(a, ["play"])
	for s in a.paths.size():
		await touch(a, a.at(s, 0) + Vector2(12, -9), true)
		var f := 0.0
		while f <= a.long(s) and a.stroke == s:
			await slide(a, a.at(s, f) + Vector2(sin(f * 0.1), cos(f * 0.13)) * 16)
			f += 22
		await slide(a, a.at(s, a.long(s)))
		await touch(a, a.at(s, a.long(s)), false)
		check(a.stroke == s + 1 or a.stage != "play", "%d: stroke %d is done, at %d" % [a.q.n, s, a.stroke])

func do_plates(a, wrong: bool) -> void:
	if a.q.ask == "gap":
		if wrong:
			await press(a, (a.q.right + 1) % 3)
			await calm(a)
		await press(a, a.q.right)
		return
	if wrong:
		await at(a, a.plate(-a.q.right if a.q.right else 1) - Vector2(0, 120))
		await calm(a)
	if a.q.right == 0: await press(a, 2)
	else: await at(a, a.plate(a.q.right) - Vector2(0, 120))

func do_road(a, wrong: bool) -> void:
	for g in a.q.gaps.size():
		var ok: int = a.q.sets[g].find(a.q.row[a.q.gaps[g]])
		if wrong and g == 0:
			await press(a, (ok + 1) % 3)
			await calm(a)
		await press(a, ok)
		await frames(8)

func do_tens(a, wrong: bool) -> void:
	await frames(50)
	if a.q.kind == "make":
		if wrong:
			await press(a, 0)
			await named(a, "Done")
			await calm(a)
			await press(a, 2)
		for i in a.q.n / 10:
			await press(a, 0)
			await frames(2)
		for i in a.q.n % 10:
			await press(a, 1)
			await frames(2)
		check(a.total() == a.q.n, "%d shells, not %d" % [a.total(), a.q.n])
		await named(a, "Done")
		return
	if a.q.kind in ["fill", "pack"]:
		for i in 40:
			if a.filling + a.flying.size() >= 10 or a.stage != "play": break
			await at(a, a.loose[-1].p)
			await frames(3)
		if not await hold(func(): return a.stage == "ask", "the lid closes"): return
		await frames(8)
		check(a.total() == a.q.n, "still %d shells, not %d" % [a.total(), a.q.n])
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a)
	await press(a, a.q.right)

func do_eggs(a, wrong: bool) -> void:
	await frames(50)
	if a.q.kind == "hide":
		if wrong:
			await press(a, (a.q.right + 1) % 3)
			await calm(a)
		await press(a, a.q.right)
		return
	for w in a.q.ways:
		await at(a, a.nest(1) - Vector2(0, 150))
		await frames(20)
		check(a.left() == a.q.n - w - 1, "one egg moves over, %d of %d left" % [a.left(), a.q.n])
		await press(a, 0)
		await frames(4)
		if wrong and w == 0:
			await press(a, 0)
			await calm(a)

func do_clean(a, wrong: bool) -> void:
	await frames(60)
	for k in a.toys.size():
		var o: Dictionary = a.toys[k]
		var to: Vector2 = a.bin(o.bin).get_center()
		if wrong and k == 0:
			await at(a, o.p)
			await at(a, a.bin((o.bin + 1) % a.q.bins.size()).get_center())
			await calm(a)
			check(not o.done, "the wrong bin does not take it")
		if k % 2:
			await touch(a, o.p, true)
			for i in 5: await slide(a, (o.p as Vector2).lerp(to, i / 4.0))
			await touch(a, to, false)
		else:
			await at(a, o.p)
			await at(a, to)
		await frames(2)
		check(o.done, "toy %d of %d is in its bin" % [k, a.toys.size()])
		if a.held >= 0: return
	if a.q.then == "": return
	if not await hold(func(): return a.stage == "ask", "the question comes"): return
	await frames(6)
	if a.q.then == "order":
		var list: Array = range(a.q.bins.size())
		list.sort_custom(func(x, y): return a.q.counts[x] < a.q.counts[y])
		for b in list:
			await at(a, a.bin(b).get_center())
			await frames(3)
		return
	tidy(a, "clean answers")
	await press(a, a.q.right)

func do_where(a, wrong: bool) -> void:
	await frames(20)
	if not a.q.move:
		if wrong:
			await press(a, (a.q.right + 1) % 3)
			await calm(a)
		await press(a, a.q.right)
		return
	if wrong:
		for id in a.choices(): if id != a.wanted():
			await at(a, a.corner(id) - Vector2(0, 74 if id != "behind" else 96))
			break
		await calm(a)
	await at(a, a.corner(a.wanted()) - Vector2(0, 74 if a.wanted() != "behind" else 96))

func do_flash(a, wrong: bool) -> void:
	var many: int = a.rounds.size()
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		check(a.rounds.size() == many + 1 and a.peek, "a missed card comes back, with a picture now")
		await calm(a, ["play"])
	elif a.round_i == 1:
		await named(a, "Show me")
		check(a.peek and a.slips <= 1, "looking is free")
	await press(a, a.q.right)

func do_box(a, wrong: bool) -> void:
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a, ["play"])
	await press(a, a.q.right)

## Shapes on the dots that answer each kind of question.
const DRAWN := {triangle = [[0, 3], [3, 3], [1, 0]], square = [[1, 0], [3, 0], [3, 2], [1, 2]], rectangle = [[0, 1], [4, 1], [4, 3], [0, 3]], hexagon = [[1, 0], [3, 0], [4, 1], [3, 3], [1, 3], [0, 1]],
	four = [[1, 0], [4, 0], [5, 3], [0, 3]], three = [[2, 0], [5, 3], [2, 3]], five = [[2, 0], [4, 1], [3, 3], [1, 3], [0, 1]], six = [[1, 0], [3, 0], [4, 1], [3, 3], [1, 3], [0, 1]], same = [[2, 0], [3, 1], [2, 2], [1, 1]]}
const OTHER := {triangle = [[0, 3], [6, 3], [6, 0]], square = [[0, 0], [3, 0], [3, 3], [0, 3]], rectangle = [[0, 0], [6, 0], [6, 1], [0, 1]], four = [[0, 0], [2, 0], [2, 2], [0, 2]], same = [[0, 0], [2, 0], [2, 2], [0, 2]]}

func tap_dots(a, list: Array) -> void:
	for p in list + [list[0]]:
		await at(a, a.dot(Vector2i(p[0], p[1])))
		await frames(2)

func do_sticks(a, wrong: bool) -> void:
	if a.q.kind == "cube":
		await at(a, a.slot(19))
		check(a.q.from == 8 or not a.on[19], "no sticks in the air")
		for k in 20:
			if not a.on[k]: await at(a, a.slot(k))
			await frames(2)
			check(a.on[k] or a.stage == "ask", "piece %d of the cube" % k)
		await hold(func(): return a.stage == "ask", "the question comes")
		await frames(4)
		tidy(a, "cube answers")
		if wrong:
			await press(a, (a.q.ask.right + 1) % 3)
			await calm(a, ["ask"])
		await press(a, a.q.ask.right)
		return
	if wrong:
		await tap_dots(a, [[0, 0], [2, 0], [2, 2], [0, 2]] if a.q.sides != 4 else [[0, 0], [2, 0], [2, 2]])
		await hold(func(): return a.stage == "play", "the sides are counted")
		await calm(a, ["play"])
		await hold(func(): return a.pts.is_empty(), "the board is clean again")
	# A stick may not cross another one
	await at(a, a.dot(Vector2i(0, 0)))
	await at(a, a.dot(Vector2i(2, 0)))
	await at(a, a.dot(Vector2i(2, 2)))
	await at(a, a.dot(Vector2i(1, 0)))
	check(a.pts.size() == 3, "sticks do not cross, %s" % [a.pts])
	await press(a, 0)
	check(a.pts.is_empty(), "start over")
	var list: Array = OTHER[a.q.want] if a.q.differ and a.made.size() < 2 or a.q.differ and a.q.want != "triangle" else [[0, 0], [1, 0], [0, 3]] if a.q.differ else DRAWN[a.q.want]
	await tap_dots(a, list)
	check(a.stage == "count" and a.pts.size() == a.q.sides, "%s closes with %d corners, %s" % [a.q.want, a.pts.size(), a.stage])

func do_city(a, wrong: bool) -> void:
	if a.q.kind == "tower":
		for i in a.q.plan.size():
			var ok: int = a.q.tray.find(a.q.plan[i])
			if wrong and i == 0:
				await at(a, a.tray((ok + 1) % 4).get_center())
				await at(a, a.room().get_center())
				await calm(a)
			if i % 2:
				await touch(a, a.tray(ok).get_center(), true)
				await slide(a, a.room().get_center())
				await touch(a, a.room().get_center(), false)
			else:
				await at(a, a.tray(ok).get_center())
				await at(a, a.room().get_center())
			await frames(4)
			check(a.tower.size() == i + 1, "solid %d of %s stands, %d" % [i, a.q.plan, a.tower.size()])
		return
	if wrong:
		await at(a, a.tray(a.q.tray.find(a.q.no)).get_center())
		await at(a, a.spot(a.center_of([0])))
		await calm(a)
	# One kind of piece fills it all. The second time, a different kind does.
	var way: Array = []
	for t in a.q.tray:
		if t == a.q.no: continue
		way = fill(a.cells, Kit.places(a.cells, t).map(func(p): return [t, p]), a.cells.map(func(_x): return false), [])
		if way.size() and not (a.q.other and way.map(func(w): return w[0]) == a.last_way): break
		way = []
	if way.is_empty():
		for t in a.q.tray: if t != a.q.no: way.append_array(Kit.places(a.cells, t).map(func(p): return [t, p]))
		way = fill(a.cells, way, a.cells.map(func(_x): return false), [])
	var n := 0
	for w in way:
		var to: Vector2 = a.spot(a.center_of(w[1]))
		if n % 2 == 0:
			await touch(a, a.tray(a.q.tray.find(w[0])).get_center(), true)
			await slide(a, to)
			await touch(a, to, false)
		else:
			if a.held != w[0]: await at(a, a.tray(a.q.tray.find(w[0])).get_center())
			await at(a, to)
		await frames(3)
		n += 1
		check(a.laid.size() == n or a.stage != "play", "%s in %s: piece %d goes in, %d" % [w[0], a.q.shape, n, a.laid.size()])

## A Remember card may still be on its way. Waits for it and puts it away.
func no_card(a) -> void:
	for i in 900:
		var up: Array = a.get_children().filter(func(c): return c.get("up") != null and c.get("host") != null and not c.is_queued_for_deletion())
		if up.is_empty(): return
		if up[0].up and up[0].t > 0.5: await tap(root.get_visible_rect().size / 2)
		await process_frame

func do_store(a, wrong: bool) -> void:
	match a.q.kind:
		"coins":
			var k: int = a.q.coins.find(a.q.want)
			if a.q.ask == "worth":
				if wrong:
					await press(a, (a.q.right + 1) % 4)
					await calm(a, ["play"])
				await press(a, a.q.right)
				return
			if wrong:
				await at(a, a.spot((k + 1) % a.q.coins.size()))
				await calm(a, ["play"])
			await at(a, a.spot(k))
		"pay":
			var list: Array = Kit.change(a.q.price, a.q.dollars).map(func(x): return str(x))
			if wrong:
				await press(a, 3)
				if a.total() == a.q.price: await press(a, 3)
				await named(a, "Pay")
				await calm(a, ["play"])
				while a.paid.size(): await at(a, a.seat(a.paid.size() - 1))
			if a.q.other:
				# Break one coin into smaller ones
				var big: String = list.filter(func(c): return c != "penny")[0]
				list.erase(big)
				list.append_array({quarter = ["dime", "dime", "nickel"], dime = ["nickel", "nickel"], nickel = ["penny", "penny", "penny", "penny", "penny"]}[big])
			for c in list:
				await press(a, a.money_set().find(c))
				await frames(2)
			check(a.total() == a.q.price, "%d on the counter, not %d, %s for %s" % [a.total(), a.q.price, a.paid.map(func(p): return p.k), list])
			for i in a.paid.size(): check(a.counter().has_point(a.seat(i)), "coin %d of %d is on the counter" % [i, a.paid.size()])
			await named(a, "Pay")
		"tale":
			if wrong:
				await press(a, (a.q.right + 1) % 3)
				await calm(a, ["play"])
			await press(a, a.q.right)
		"enough":
			if wrong:
				await named(a, "No" if a.q.yes else "Yes")
				await calm(a, ["play"])
			await named(a, "Yes" if a.q.yes else "No")
			if a.stage != "ask": return
			await frames(4)
			tidy(a, "store answers")
			await press(a, a.q.ask.right)

func do_worms(a, wrong: bool) -> void:
	if a.q.kind == "cord":
		await at(a, a.zone(0).get_center())
		await hold(func(): return a.string >= 1, "the string is cut")
		for i in range(1, a.q.long.size()):
			await at(a, a.zone(i).get_center())
			await frames(4)
		check(a.stage == "ask", "everything is measured")
		if wrong:
			await at(a, a.zone((a.best() + 1) % a.q.long.size()).get_center())
			await calm(a, ["ask"])
		await at(a, a.zone(a.best()).get_center())
		return
	if a.stage == "lay": for i in 3:
		await at(a, a.zone(i).get_center())
		await frames(3)
	check(a.stage == "play", "all of them lie straight")
	var o: Array = range(3)
	o.sort_custom(func(x, y): return (a.q.long[x] < a.q.long[y]) != a.q.down)
	if wrong:
		await at(a, a.zone(o[1]).get_center())
		await calm(a, ["play"])
	for i in o:
		await at(a, a.zone(i).get_center())
		await frames(3)

func do_guess(a, wrong: bool) -> void:
	if a.q.kind == "guess":
		if wrong:
			await named(a, str(a.q.n + 3 if a.q.n + 3 <= a.q.top else a.q.n - 3))
			await calm(a, ["play"])
		await named(a, str(a.q.n - 1 if a.round_i % 2 else a.q.n))
		return
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a, ["play"])
	await press(a, a.q.right)

func do_truth(a, wrong: bool) -> void:
	await frames(50)
	tidy(a, "truth answers")
	if a.q.kind == "fix":
		if wrong:
			await press(a, (a.q.right + 1) % 3)
			await calm(a)
		await press(a, a.q.right)
		return
	if wrong:
		await press(a, int(a.q.yes))
		await calm(a)
		check(a.shown, "the scale shows why")
	await press(a, int(not a.q.yes))

func do_flip(a, wrong: bool) -> void:
	match a.q.kind:
		"spin": await press(a, 0)
		"big":
			var i: int = a.q.nums.find(a.q.nums.max())
			if wrong:
				await at(a, a.foot(1 - i) - Vector2(0, 60))
				await calm(a)
			await at(a, a.foot(i) - Vector2(0, 60))
		"three":
			await at(a, a.foot(0) - Vector2(0, 40))
			await at(a, a.foot(0) - Vector2(0, 40))
			check(a.picks.is_empty(), "a second tap puts it back")
			await at(a, a.foot(0) - Vector2(0, 40))
			await at(a, a.foot(2) - Vector2(0, 40))
	if not await hold(func(): return a.stage == "ask", "the blocks are ready"): return
	await frames(4)
	tidy(a, "flip answers")
	if wrong and a.q.kind != "big":
		await press(a, (a.q.right + 1) % 3)
		await calm(a)
	await no_card(a)
	await press(a, a.q.right)

func do_hop(a, wrong: bool) -> void:
	match a.q.kind:
		"tap":
			if wrong:
				await at(a, a.cell(a.q.a + (1 if a.q.a % 10 else -1)).get_center())
				await calm(a)
			await at(a, a.cell(a.q.n).get_center())
		"hops":
			tidy(a, "hop buttons")
			if wrong:
				await named(a, "Done")
				await calm(a)
				await hold(func(): return a.hop_t >= 1, "the frog goes back")
			for k in absi(a.q.by) / 10 + absi(a.q.by) % 10:
				await press(a, (0 if a.q.by > 0 else 1) if k < absi(a.q.by) / 10 else 3)
				await hold(func(): return a.hop_t >= 1, "the frog lands")
			check(a.frog == a.q.n, "the frog is at %d, not %d" % [a.frog, a.q.n])
			await no_card(a)
			await named(a, "Done")
		_:
			tidy(a, "hop answers")
			if wrong:
				await press(a, (a.q.right + 1) % 3)
				await calm(a)
			await press(a, a.q.right)

func do_clue(a, wrong: bool) -> void:
	if a.q.kind == "help":
		tidy(a, "clue answers")
		if wrong:
			await press(a, (a.q.right + 1) % 3)
			await calm(a)
		await press(a, a.q.right)
		return
	if wrong:
		await at(a, a.spot(a.q.set_.find(a.q.target)))
		await calm(a)
		check(a.out.is_empty(), "the one who hides is not crossed off")
	for guard in 8:
		if a.stage != "play": break
		var list: Array = a.left(a.at_c)
		if not check(list.size() > 0, "%s: clue %d crosses something off" % [a.q.key, a.at_c]): return
		await at(a, a.spot(list[0]))
		await frames(3)

func do_tile(a, wrong: bool) -> void:
	match a.q.kind:
		"lay":
			var f: Rect2 = a.floor_()
			var s: float = a.side()
			await touch(a, f.position + Vector2(s, s) / 2, true)
			for x in range(1, a.q.cols): await slide(a, f.position + Vector2(x + 0.5, 0.5) * s)
			await touch(a, f.position + Vector2(a.q.cols - 0.5, 0.5) * s, false)
			check(a.laid.size() == a.q.cols, "a finger lays a row of %d, not %d" % [a.q.cols, a.laid.size()])
			for y in range(1, a.q.rows): for x in a.q.cols: await at(a, f.position + Vector2(x + 0.5, y + 0.5) * s)
		"draw": for m in a.marks(): await at(a, m[2])
		"two":
			if wrong:
				await at(a, a.floor_(1 - a.q.big).get_center())
				await calm(a)
			await at(a, a.floor_(a.q.big).get_center())
			return
	if not await hold(func(): return a.stage == "ask", "the floor is done"): return
	await frames(4)
	tidy(a, "tile answers")
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a)
	await press(a, a.q.right)

func do_leap(a, wrong: bool) -> void:
	if a.q.kind == "find":
		if wrong:
			await at(a, Vector2(a.x_of(a.q.n + (5 if a.q.n + 5 <= a.q.top else -5)), a.line_y()))
			await calm(a, ["play"])
			await hold(func(): return a.hop_t >= 1, "the frog lands")
		await at(a, Vector2(a.x_of(a.q.n) + 4, a.line_y() - 10))
		return
	if wrong:
		await press(a, 1)
		await hold(func(): return a.hop_t >= 1, "the frog lands")
		await named(a, "Done")
		await calm(a, ["play"])
		await press(a, 2)
		await hold(func(): return a.hop_t >= 1, "the frog goes back")
		check(int(a.goal) == a.q.a, "undo goes back")
	for k in a.q.b / 10 + a.q.b % 10:
		await press(a, 0 if k < a.q.b / 10 else 1)
		await hold(func(): return a.hop_t >= 1, "the frog lands")
	check(int(a.goal) == a.q.n, "the frog is at %d, not %d" % [int(a.goal), a.q.n])
	await named(a, "Done")
	await frames(4)
	tidy(a, "leap answers")
	await no_card(a)
	await press(a, a.q.right)

func do_day(a, wrong: bool) -> void:
	match a.q.kind:
		"half":
			if wrong:
				await press(a, int(not a.q.pm))
				await calm(a, ["play"])
			await press(a, int(a.q.pm))
		"set":
			if wrong:
				await named(a, "+5 min")
				if a.set_v == a.q.v % 720: await named(a, "+5 min")
				await named(a, "Done")
				await calm(a, ["play"])
			# Drag the long hand first, then the buttons
			var c: Vector2 = a.mid_c()
			await touch(a, c + Vector2(0, -90), true)
			for k in 7: await slide(a, c + Vector2.from_angle(-PI / 2 + k * TAU / 48) * 90)
			await touch(a, c + Vector2.from_angle(-PI / 2 + TAU / 8) * 90, false)
			check(a.set_v % 5 == 0 and a.set_v > 0, "the hand can be pulled, %d" % a.set_v)
			for k in 12: if a.set_v % 60 != a.q.v % 60: await named(a, "+5 min")
			for k in 12: if a.set_v != a.q.v % 720: await named(a, "+1 hour")
			await no_card(a)
			for k in 12: if a.set_v % 60 != a.q.v % 60: await named(a, "+5 min")
			for k in 12: if a.set_v != a.q.v % 720: await named(a, "+1 hour")
			if a.pm != a.q.pm: await press(a, 2)
			await named(a, "Done")
		"order":
			if wrong:
				await at(a, a.card(a.q.items.find(a.q.order[2])).get_center())
				await calm(a, ["play"])
			for k in a.q.order:
				await at(a, a.card(a.q.items.find(k)).get_center())
				await frames(3)
		_:
			if wrong:
				await press(a, (a.q.right + 1) % a.q.answers.size())
				await calm(a, ["play"])
			await press(a, a.q.right)

func do_croc(a, wrong: bool) -> void:
	var side: int = 0 if a.q.a == a.q.b else -1 if a.q.a > a.q.b else 1
	var spot := func(s: int) -> int: return {1: 0, 0: 1, -1: 2}[s] if a.q.by_sign else {-1: 0, 1: 1, 0: 2}[s]
	if wrong:
		await press(a, spot.call(-side if side else 1))
		await calm(a)
	await press(a, spot.call(side))

func do_dance(a, wrong: bool) -> void:
	if a.q.kind == "pair":
		await frames(60)
		for i in 30:
			var free: Array = a.crowd.filter(func(c): return c.pair < 0)
			if free.size() < 2 or a.stage != "play": break
			for k in 2:
				await at(a, free[k].p - Vector2(0, a.tall() / 2))
				await frames(2)
			await frames(12)
		if not await hold(func(): return a.stage == "ask", "everybody dances in pairs, %d of %d" % [a.pairs, a.q.n]): return
		await frames(4)
	var ok: int = a.q.right if a.q.kind == "double" else int(not a.q.odd) if a.q.kind == "one" else int(a.q.odd)
	if wrong:
		await press(a, (ok + 1) % 2 if a.q.kind != "double" else (ok + 1) % 3)
		await calm(a)
	await press(a, ok)

func do_harbor(a, wrong: bool) -> void:
	await hold(func(): return a.arrive >= 1, "the ship comes in")
	if a.q.kind == "merge":
		if wrong:
			await press(a, a.box.get_child_count() - 1)
			await calm(a)
		for i in 40:
			if a.load_up[1] >= 10 or a.stage != "play" or not a.merging.is_empty(): break
			await press(a, 0)
			await frames(6)
		return
	if a.q.kind == "build":
		if wrong:
			await press(a, 0)
			await press(a, a.box.get_child_count() - 1)
			await calm(a)
			await press(a, 3)
		for k in 3: for i in a.q.n / [100, 10, 1][k] % 10:
			await press(a, k)
			await frames(3)
		check(a.total() == a.q.n, "the ship has %d, not %d" % [a.total(), a.q.n])
		await press(a, 4)
		return
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a)
	await press(a, a.q.right)

func do_trade(a, wrong: bool) -> void:
	var slips: int = a.slips
	for i in 60:
		if a.phase in ["pick", "why"] or a.stage != "play": break
		if not await hold(func(): return a.fly.is_empty(), "the trade ends"): return
		await frames(4)
		match a.phase:
			"slide": await press(a, 0)
			"trade":
				if wrong and a.slips == slips:
					await named(a, "Keep them" if a.many(a.col) >= 10 else "Trade ten")
					await calm(a)
				await named(a, "Trade ten" if a.many(a.col) >= 10 else "Keep them")
			"take":
				var need: int = Kit.digit(a.q.nums[1], a.col)
				if wrong and a.slips == slips and a.many(a.col) < need:
					await named(a, "Take away %d" % need)
					await calm(a)
				if a.many(a.col) >= need: await named(a, "Take away %d" % need)
				else: await press(a, 0)
	check(a.phase == "pick", "%s gets to the answers, not %s" % [a.q.key, a.phase])
	var total := 0
	for it in a.items: if it.gone < 0: total += [1, 10, 100][it.place]
	check(total == a.q.n, "%s leaves %d in blocks" % [a.q.key, total])
	await frames(3)
	tidy(a, "trade answers")
	await press(a, a.q.right)
	if a.q.why:
		await frames(4)
		tidy(a, "trade reasons")
		await press(a, a.why_list().find(a.why_list().filter(func(w): return w[2])[0]))

func do_garden(a, wrong: bool) -> void:
	if a.q.kind == "pict":
		if wrong:
			await press(a, (a.line[0] + 1) % 3)
			await calm(a)
		while a.line.size():
			await press(a, a.line[0])
			await frames(4)
	elif a.q.kind == "bar":
		if wrong:
			await press(a, 0)
			await calm(a)
		for k in a.q.counts.size():
			var r: Rect2 = a.column(k)
			await at(a, Vector2(r.get_center().x, a.plot().end.y - (a.q.counts[k] - 0.5) * a.cell().y))
		check(a.set_to == a.q.counts, "bars go where the finger is, %s not %s" % [a.set_to, a.q.counts])
		await press(a, 0)
	else:
		if wrong:
			await at(a, Vector2(a.plot_x(a.q.lo + (a.q.lengths[0] - a.q.lo + 1) % 5), a.wide().end.y - 30))
			await calm(a)
		while a.at < a.q.lengths.size():
			await at(a, Vector2(a.plot_x(a.q.lengths[a.at]), a.wide().end.y - 30))
			await frames(3)
	if a.stage == "play" and not await hold(func(): return a.asking or a.stage != "play", "the graph is done"): return
	await frames(4)
	if a.q.ask.how == "top": await at(a, a.column(a.q.counts.find(a.q.counts.max())).get_center())
	else:
		tidy(a, "graph answers")
		await press(a, a.q.ask.right)

## A tap moves the story along.
func listen(a) -> void:
	for i in 40:
		if a.stage == "play": break
		await frames(30)
		if a.stage == "tell": await at(a, Vector2(a.size.x / 2, 300))

func do_story(a, wrong: bool) -> void:
	await listen(a)
	if not await hold(func(): return a.stage == "play", "the story is told"): return
	await frames(3)
	tidy(a, "story answers")
	var seats: Array = a.layout()
	if not a.q.big: for s in seats: check(Rect2(Vector2.ZERO, a.size).has_point(s.p) and s.s >= 30, "%s: an actor of %d at %s" % [a.q.key, s.s, s.p])
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		check(a.stage == "tell", "a miss tells the story again")
		await listen(a)
	await press(a, a.q.right)

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	Kit = load("res://scripts/k2/Kit.gd")
	Lv = load("res://scripts/Levels.gd")
	var args := OS.get_cmdline_user_args()
	if not "play" in args:
		questions()
		seen_words()
	if "questions" in args: return finish()
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	app.play("numbers")
	await until("numbers")
	main = app.screen
	await play()
	# Every standard on the grown-ups page is spelled the way the questions spell it
	var known := {}
	for g2 in load("res://scripts/Grown.gd").STANDARDS: for c in g2: known[c] = true
	for c in save.cfg.get_section_keys("std"): check(known.has(c), "the Standards page knows " + c)
	for m in Lv.STD: for p in Lv.STD[m]: for c in p: check(known.has(c), "the Standards page knows " + c)
	check(known.size() == 69 + 59, "%d standards" % known.size())
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	finish()

func finish() -> void:
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
