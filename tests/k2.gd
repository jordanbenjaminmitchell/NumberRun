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
	for m in Lv.ACTS: for i in Lv.ACTS[m].size(): if Lv.ACTS[m][i] != "": out.append([Lv.ACTS[m][i], m, i])
	return out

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
				if not check(rounds.size() >= 3, "%s %d has rounds" % [act, level]): return
				for r in rounds:
					many += 1
					var id := "%s %d %s" % [act, level, r.key]
					if keys.has(r.key) and not r.kind in ["merge"]: check(false, id + " comes twice in one level")
					keys[r.key] = true
					for l in r.lines: lines[l] = id
					if r.has("ask"): for l in r.ask.get("lines", []): lines[l] = id
					if not r.std.all(func(c): return c.length() >= 5): check(false, id + " has no standard")
					if r.has("answers"):
						spots[r.right] = spots.get(r.right, 0) + 1
						fair(id, r.answers, r.right)
					if r.has("ask") and r.ask.has("answers"): fair(id + " ask", r.ask.answers, r.ask.right)
					call("true_" + act.to_lower(), id, level, r)
			done += many
			if spots.size(): check(spots.size() >= 3 and spots.values().max() < many * 0.7, "%s %d: the answer moves around %s" % [act, level, spots])
	for l in lines: check(have(l), "no recording for %s, in %s" % [l, lines[l]])
	# Every line named in the code
	var find := RegEx.create_from_string("\"((?:cr|da|hb|tr|gg|st|wy|tw|cw|cn|tc|wm2|eg|tn|cu|wb)_[a-z0-9_]+)\"")
	for f in DirAccess.get_files_at("res://scripts/k2"):
		if not f.ends_with(".gd"): continue
		for m in find.search_all(FileAccess.get_file_as_string("res://scripts/k2/" + f)):
			var l := m.get_string(1)
			if not l.ends_with("_"): check(have(l), "no recording for %s, in %s" % [l, f])
	for k in load("res://scripts/Tip.gd").SAY: check(have("tip_" + k), "no recording for tip " + k)
	for m in Lv.PLACES: for i in Lv.PLACES[m].size(): check(have("story_%s_%d" % [m, i + 1]) or have("story_" + Lv.act(m, i * 6 + 1).to_lower()), "no recording for place %s %d" % [m, i + 1])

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
	for i in a.rounds.size():
		if not await hold(func(): return a.stage in ["play", "ask", "tell"] and a.round_i == i, name + " gets to round %d, not %s" % [i, a.stage]): return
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
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	Kit = load("res://scripts/k2/Kit.gd")
	Lv = load("res://scripts/Levels.gd")
	var args := OS.get_cmdline_user_args()
	if not "play" in args: questions()
	if "questions" in args: return finish()
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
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
	check(known.size() == 69 + 31, "%d standards" % known.size())
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	finish()

func finish() -> void:
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
