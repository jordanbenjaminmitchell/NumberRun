extends "res://tests/world.gd"
## Math and reading rescues: thousands of questions at all 72 levels, every line recorded, and every level played with a finger.
## Run with: godot --headless --fixed-fps 60 --script tests/jobs.gd [-- questions|play] [WxH] [kind=tank]
var MJ: GDScript
var RJ: GDScript
var MK: GDScript
var RK: GDScript
const SCREENS := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]

func have(l: String) -> bool:
	return ResourceLoader.exists("res://voice/%s.mp3" % l) or ResourceLoader.exists("res://voice/%s_liam.mp3" % l)

func must(ok: bool, what: String) -> void:
	if not ok: check(false, what)

func has_pic(w: String) -> bool: return ResourceLoader.exists("res://art/e_%s.png" % w)

func questions() -> void:
	var lines := {}
	for pack in [[MK, MJ], [RK, RJ]]:
		for kind in pack[0].LEVELS:
			check(pack[0].LEVELS[kind].size() == 6, kind + " has six levels")
			for l in 6:
				var id := "%s %d" % [kind, l]
				var seen := {}
				var spots := {}
				for salt in 700:
					var three: Array = pack[0].rounds(kind, l, salt)
					must(three.size() == 3, id + " has three rounds")
					var keys := {}
					for q in three:
						done += 1
						if keys.has(q.key): check(false, "%s: %s comes twice" % [id, q.key])
						keys[q.key] = 1
						seen[q.key] = 1
						must(q.std == pack[0].LEVELS[kind][l][1] and q.std.count(".") >= 2, id + " has a standard")
						for v in q.ask + q.won + q.get("no", []): lines[v] = id
						if q.has("choices"):
							must(q.choices.size() >= 2, id + " has choices")
							for i in q.choices.size(): for k in i: must(str(q.choices[i]) != str(q.choices[k]), "%s offers %s twice" % [id, q.choices[i]])
							if q.toy != "read" or not q.has("scenes"):
								must(q.choices.count(q.answer) == 1, "%s: %s is one of %s" % [id, q.answer, q.choices])
								var at: int = q.choices.find(q.answer)
								spots[at] = spots.get(at, 0) + 1
						call("true_" + q.toy, id, l, q)
				check(seen.size() >= 4, "%s has only %d different questions" % [id, seen.size()])
				if spots.size() and not (kind == "sound" and l == 3): check(spots.size() >= 2 and spots.values().max() < 2100 * 0.72, "%s: the answer moves around, %s" % [id, spots])
				check(ResourceLoader.exists("res://voice/ui_%s.mp3" % app_slug(pack[0].LEVELS[kind][l][0])), "%s has a spoken name" % id)
	for l in lines: check(have(l), "no recording for %s, in %s" % [l, lines[l]])
	var find := RegEx.create_from_string("\"((?:mk|mr|rr|rs2|tr|rd)_[a-z0-9_]+)\"")
	for f in ["MathJob", "ReadJob", "Mission", "Main", "ReadKit", "MathKit"]:
		for m in find.search_all(FileAccess.get_file_as_string("res://siren/scripts/%s.gd" % f)):
			if not m.get_string(1).ends_with("_"): check(have(m.get_string(1)), "no recording for %s, in %s" % [m.get_string(1), f])
	for k in ["tank", "load", "crew", "ladder", "clock"]: check(have("mr_call_" + k), "call " + k)
	for k in ["sound", "load", "spell", "ride", "read"]: check(have("rr_call_" + k), "call " + k)
	# Every word in every story can be tapped
	var d: Dictionary = RK.data()
	for k in ["who", "why", "order"]: for q in d[k]:
		for s in q.lines: for w in RJ.pieces(s): check(have("wd_" + RK.key(w)), "word %s in a story" % w)
		if k == "who": for w in [q.right] + q.wrong: check(has_pic(w), "picture of " + w)
	print(done, " questions checked")

func app_slug(s: String) -> String: return load("res://scripts/Reader.gd").slug(s)

func true_drive(id: String, l: int, q: Dictionary) -> void:
	if id.begins_with("house") and q.has("word"):
		for a in q.choices: for b in q.choices: must(a == b or not RK.same_sound(a, b), id + " sounds the same " + a + b)
		for a in q.choices: must(have("wd_" + RK.key(a)), "no recording of " + a)
	else:
		must(q.answer >= 1 and q.answer <= [5, 10, 20, 99, 99, 999][l], "%s range %s" % [id, q.answer])
		if l == 3: must(q.words == "%d tens and %d ones" % [q.answer / 10, q.answer % 10], id + " clue")
		if l == 4: must(absi(int(q.words.get_slice("than ", 1)) - q.answer) == 10, id + " ten more")

func true_tank(id: String, l: int, q: Dictionary) -> void:
	must(q.goal > q.start and q.goal <= q.top, id + " fits")
	if q.once: must(q.steps.count(q.goal - q.start) == 1 and q.steps.size() == 3, "%s has the bucket %s" % [id, q])
	elif q.get("each_once", false): must(MJ.reach(q.goal, q.steps), "%s can be filled %s" % [id, q])
	else: must((q.goal - q.start) % int(q.steps.min()) == 0, id + " can be filled")
	if l == 1: must(q.goal == 10, id)

func true_rocks(id: String, l: int, q: Dictionary) -> void:
	must(q.goal >= [2, 6, 11, 21][l] and q.goal <= [5, 10, 19, 59][l], id + " range")
func true_share(id: String, _l: int, q: Dictionary) -> void: must(q.goal >= 5 and q.goal <= 16, id)
func true_groups(id: String, _l: int, q: Dictionary) -> void: must(q.groups * q.each == q.goal and q.goal <= 20, id)
func true_crew(id: String, l: int, q: Dictionary) -> void:
	var n: int = q.start
	for s in q.steps:
		n += s
		must(n >= 0 and s != 0, id + " nobody is missing %s" % q)
	must(n == q.answer and n <= [5, 10, 20, 20, 0, 100][l] and q.start <= [5, 10, 20, 20, 0, 100][l], "%s adds up %s" % [id, q])
func true_compare(id: String, _l: int, q: Dictionary) -> void: must(q.big - q.small == q.answer and q.big <= 20, id)
func true_floors(id: String, _l: int, q: Dictionary) -> void: must(q.first + q.gap == q.answer and q.first >= 1, id)
func true_feet(id: String, _l: int, q: Dictionary) -> void: must(q.long - q.short == q.answer and q.short > 0 and q.long <= 100, "%s %s" % [id, q])
func true_climb(id: String, _l: int, q: Dictionary) -> void:
	must(q.goal != q.start and mini(q.goal, q.start) >= q.lo and maxi(q.goal, q.start) <= q.hi and absi(q.answer) % int(q.steps.min()) == 0, "%s %s" % [id, q])
	# Every number that is written has a rung of its own, evenly spaced, and the ladder is steep enough to be one
	var j = MJ.new(); j.q = q; j.size = Vector2(1280, 720)
	var step: int = j.rung_step(); var parts: int = (q.hi - q.lo) / step
	var a: Vector2 = j.line_at(q.lo); var b: Vector2 = j.line_at(q.hi)
	for v in range(q.lo, q.hi + 1, 10 if step == 5 else 1): must(j.line_at(v).distance_to(a.lerp(b, (v - q.lo) / step / float(parts))) < 0.01, "%s rung for %d" % [id, v])
	must((a.y - b.y) / (b.x - a.x) > 0.45, id + " leans up"); j.free()
func true_clock(id: String, l: int, q: Dictionary) -> void:
	must(q.goal % int(q.step) == 0 and q.goal >= 60 and q.goal < 780 and (l > 0 or q.goal % 60 == 0), "%s %s" % [id, q])
func true_tower(id: String, _l: int, q: Dictionary) -> void: must(q.answer == q.time % 720, id)
func true_ampm(_id: String, _l: int, q: Dictionary) -> void: must(has_pic(q.pic), "picture of " + q.pic)

func true_pop(id: String, _l: int, q: Dictionary) -> void:
	if q.has("word"): must(q.before + q.gap + q.after == q.word and q.answer == q.gap and has_pic(q.word), "%s %s" % [id, q])
	else: must(q.big.to_lower() == q.answer, id)
func true_belong(id: String, l: int, q: Dictionary) -> void:
	must(q.items.size() >= 4 and q.good.all(func(w): return q.items.has(w)) and q.items.all(has_pic), "%s %s" % [id, q])
	for w in q.items: must(have("wd_" + w) and q.items.count(w) == 1, id + " " + w)
	if id.begins_with("load"): for f in RK.data().rhymes: if f.has(q.sign): for w in q.items: must(f.has(w) == q.good.has(w), "%s: %s rhymes with %s" % [id, w, q.sign])
	if l == 0 and id.begins_with("ride"): for g2 in RK.data().groups: if g2.name == q.sign: for w in q.items: must(g2.words.has(w) == q.good.has(w), "%s: %s in %s" % [id, w, q.sign])
func true_sort(id: String, _l: int, q: Dictionary) -> void:
	must(q.items.size() >= 4 and q.items.all(func(x): return x.to >= 0 and x.to < q.signs.size()), "%s %s" % [id, q])
	for x in q.items: must(have("wd_" + x.w) and (not q.pics or has_pic(x.w)), "%s word %s" % [id, x.w])
	for i in q.signs.size(): must(q.items.any(func(x): return x.to == i), "%s has something for %s" % [id, q.signs[i]])
func true_spell(id: String, l: int, q: Dictionary) -> void:
	must("".join(q.parts) == q.word and have("wd_" + q.word) and (not q.pic or has_pic(q.word)), "%s %s" % [id, q])
	if q.has("from"):
		must(q.tray.count(q.parts[q.at]) == 1 and q.tray.size() == 4, "%s %s" % [id, q])
		var off := range(3).filter(func(i): return q.from[i] != q.word[i])
		must(off == [q.at], "%s changes one letter: %s to %s" % [id, q.from, q.word])
	else:
		var left: Array = q.tray.duplicate()
		for p in q.parts:
			must(left.has(p), "%s tray %s" % [id, q])
			left.erase(p)
		must(q.tray.size() <= 8, id + " tray")
	if l < 2: must(not RK.SAME.any(func(z): return q.word in z), "can not be told by ear: " + q.word)
func true_pick(id: String, _l: int, q: Dictionary) -> void:
	for w in q.choices: must(have("wd_" + RK.key(w)) and (not q.get("pics", false) or has_pic(w)), "%s choice %s" % [id, w])
func true_read(id: String, _l: int, q: Dictionary) -> void:
	must(q.lines.size() == q.says.size(), id)
	if q.has("scenes"):
		must(q.scenes.size() == 3 and q.scenes.count(q.answer) == 1, id)
		for a in 3: for b in a: must(str(q.scenes[a]) != str(q.scenes[b]), "two pictures are the same: " + str(q))
	else: for w in q.choices: must(q.pics or have(q.voices[w]), "%s: %s has a voice" % [id, w])

# ---------------------------------------------------------------- playing with a finger
func the_job():
	for c in g.ui.get_children(): if c.get("job") != null and not c.is_queued_for_deletion(): return c
	return null

func hold(what: Callable, name: String, secs := 16.0) -> bool:
	for i in int(secs * 60):
		if what.call(): return true
		await process_frame
	return check(false, name)

func push(j, k: String) -> void:
	if not is_instance_valid(j): return
	if not await hold(func(): return not is_instance_valid(j) or j.state in ["play", "move"] and j.btns.has(k) and is_instance_valid(j.btns[k]), "%s has a %s button, %s" % [j.q.key, k, j.state]): return
	if is_instance_valid(j): await tap(middle(j.btns[k]))

func at(j, p: Vector2) -> void: await tap(j.get_global_transform_with_canvas() * p)

func tidy(j, name: String) -> void:
	var all := Rect2(Vector2.ZERO, j.size).grow(4)
	var list: Array = []
	for k in j.btns:
		var b = j.btns[k]
		if not is_instance_valid(b) or b.is_queued_for_deletion() or not b.visible: continue
		var r := Rect2(b.position, b.size)
		if not k.begins_with("pop"): check(all.encloses(r), "%s: %s hangs over the edge, %s of %s" % [name, k, r, j.size])
		check(minf(r.size.x, r.size.y) >= 70, "%s: %s is small, %s" % [name, k, r.size])
		for o in list: check(not o.grow(-4).intersects(r), "%s: %s overlaps another button" % [name, k])
		list.append(r)

## One round. wrong makes a mistake first.
func one_round(j, wrong: bool) -> void:
	var q: Dictionary = j.q
	var other := func() -> String: return "pick%d" % ((q.choices.find(q.answer) + 1) % q.choices.size())
	match q.toy:
		"tank":
			if wrong:
				if q.once: await push(j, "pick%d" % ((q.steps.find(q.goal - q.start) + 1) % 3))
				elif q.get("each_once", false):
					var tries := 0
					while j.q.slips == 0 and tries < 6:
						tries += 1
						for i in q.steps.size(): if not j.used.has(q.steps[i]):
							await push(j, "pick%d" % (q.steps.size() - 1 if not j.used.has(q.steps.back()) else i))
							break
						if j.state == "won": return
				else: for i in 80:
					if j.q.slips: break
					if j.now + q.steps.back() == q.goal and q.steps.size() > 1: await push(j, "pick0")
					elif j.now + q.steps.back() == q.goal: break
					else: await push(j, "pick%d" % (q.steps.size() - 1))
				if j.q.slips: await hold(func(): return j.state == "play" and j.now == q.start, "the tank starts over")
			for i in 80:
				if j.state != "play": break
				if q.once: await push(j, "pick%d" % q.steps.find(q.goal - q.start))
				elif q.get("each_once", false):
					for k in q.steps.size():
						var s: int = q.steps[k]
						if not j.used.has(s) and s <= q.goal - j.now and MJ.reach(q.goal - j.now - s, q.steps.filter(func(x): return not j.used.has(x) and x != s)):
							await push(j, "pick%d" % k)
							break
				else: await push(j, "pick%d" % (1 if q.steps.size() > 1 and j.now + q.steps[1] <= q.goal else 0))
		"rocks":
			if wrong:
				await push(j, "rock")
				await frames(40)
				await push(j, "go")
				await hold(func(): return j.state == "play", "rocks go on")
			while j.total() < q.goal and j.state == "play": await push(j, "bag" if q.goal - j.total() >= 10 and j.btns.has("bag") else "rock")
			if q.goal < 19 and not wrong:
				await push(j, "rock")
				await push(j, "undo")
			await frames(40)
			await push(j, "go")
		"share":
			if wrong:
				await push(j, "put0")
				await push(j, "go")
				await hold(func(): return j.state == "play", "share goes on")
			for i in 30:
				if j.beds[0] == j.beds[1] and j.left_over() < 2: break
				await push(j, "put0" if j.beds[0] <= j.beds[1] else "put1")
			await push(j, "go")
		"groups":
			if wrong:
				await push(j, "go")
				await hold(func(): return j.state == "play", "groups go on")
			for i in q.groups: for k in q.each: await push(j, "more%d" % i)
			await push(j, "go")
		"crew":
			for i in 1500:
				if j.state == "play": break
				if j.state == "move" and j.hop_on > 0 and j.tosses.is_empty(): await at(j, j.bus_seat(j.riders - 1) if j.moving_n < 0 else j.stop_at(0))
				await process_frame
			check(j.riders == q.answer, "%d on the bus, not %d" % [j.riders, q.answer])
			if wrong: await push(j, other.call())
			await push(j, "pick%d" % q.choices.find(q.answer))
		"clock":
			if wrong: await push(j, "go")
			var c: Vector2 = j.face_at()
			for i in 40:
				if int(j.time) / 60 % 12 == q.goal / 60 % 12: break
				await push(j, "hour1")
			for i in 14:
				if int(j.time) % 60 == q.goal % 60: break
				if i == 0 and q.goal % 60 and j.state == "play":
					# The first try is with a finger on the long hand
					var m: float = fmod(j.time, 60) / 60.0 * TAU - PI / 2
					var h := int(j.time) / 60
					var g1: Transform2D = j.get_global_transform_with_canvas()
					down(g1 * (c + Vector2.from_angle(m) * j.face_r() * 0.9))
					for k in 13:
						move(g1 * (c + Vector2.from_angle(lerp_angle(m, q.goal % 60 / 60.0 * TAU - PI / 2, k / 12.0)) * j.face_r() * 0.9))
						await process_frame
					up(g1 * c)
					check(int(j.time) % 60 == q.goal % 60, "the long hand follows a finger to %d, not %d" % [q.goal % 60, int(j.time) % 60])
					if int(j.time) / 60 != h: for z in (h - int(j.time) / 60 + 12) % 12: await push(j, "hour1")
				else: await push(j, "min1")
			await push(j, "go")
		"climb":
			if wrong:
				await push(j, "more%d" % q.steps[0])
				if j.planned() == absi(q.answer): await push(j, "more%d" % q.steps[0])
				await push(j, "go")
				if not await hold(func(): return j.state == "play" and j.q.slips, "back to the start"): return
				while j.planned() > 0: await push(j, "less%d" % (q.steps.filter(func(s): return j.plan[s] > 0)[0]))
			for s in q.steps: while absi(q.answer) - j.planned() >= s: await push(j, "more%d" % s)
			await push(j, "go")
		"pop":
			await frames(60)
			if wrong: await push(j, "pop%d" % ((q.choices.find(q.answer) + 1) % q.choices.size()))
			await push(j, "pop%d" % q.choices.find(q.answer))
		"belong":
			if wrong: await push(j, "item%d" % q.items.find(q.items.filter(func(w): return not q.good.has(w))[0]))
			for w in q.good: await push(j, "item%d" % q.items.find(w))
		"sort":
			if wrong: await push(j, "bin%d" % ((j.line[0].to + 1) % q.signs.size()))
			while j.line.size() and j.state != "won": await push(j, "bin%d" % j.line[0].to)
		"spell":
			var want := func() -> String: return q.parts[q.at if q.has("from") else j.placed.size()]
			if wrong: for i in q.tray.size(): if q.tray[i] != want.call():
				await push(j, "tile%d" % i)
				break
			for z in 8:
				await hold(func(): return j.state in ["play", "won", "end"], "the crane is ready")
				if j.state != "play": break
				for i in q.tray.size(): if not i in j.placed and q.tray[i] == want.call():
					await push(j, "tile%d" % i)
					break
		"read":
			if q.has("scenes"):
				if wrong: await push(j, "pick%d" % ((q.scenes.find(q.answer) + 1) % 3))
				await push(j, "pick%d" % q.scenes.find(q.answer))
			else:
				# A tap on a word stops the story and brings the answers
				await frames(4)
				await at(j, j.spots[1].at.get_center())
				check(snd.now == "wd_" + RK.key(j.spots[1].say), "tapping %s says it, not %s" % [j.spots[1].say, snd.now])
				if wrong: await push(j, other.call())
				await push(j, "pick%d" % q.choices.find(q.answer))
		_:
			if wrong: await push(j, other.call())
			await push(j, "pick%d" % q.choices.find(q.answer))

func play_all() -> void:
	var only := ""
	for x in OS.get_cmdline_user_args(): if x.begins_with("kind="): only = x.trim_prefix("kind=")
	var turn := 0
	var solved := 0
	for pack in [[MJ, "math"], [RJ, "read"]]:
		for kind in pack[0].KINDS:
			if kind == "house" or only != "" and only != kind: continue
			for l in 6:
				for miss in [true, false]:
					turn += 1
					root.size = SCREENS[turn % 4]
					await frames(4)
					if pack[1] == "math": g.open_math()
					else: g.open_read()
					await frames(2)
					await press_town("open_levels", [kind])
					await frames(2)
					await press_town("start_math", [kind, l])
					var name := "%s %d at %s%s" % [kind, l, root.size, " with a miss" if miss else ""]
					if OS.has_environment("LOUD"): print(name)
					if not check(g.stage == "drive" and not g.math.is_empty(), name + " starts driving"): continue
					g.car.position = g.target
					if not await hold(func(): return g.stage == "math", name + " gets there"): continue
					var j = the_job()
					if not check(j != null, name + " opens"): continue
					var count: int = save.fam_count(pack[1])
					save.cfg.set_value("jobs", "%s_%s_%d" % [pack[1], kind, l], 0)
					for r in 3:
						if not await hold(func(): return not is_instance_valid(j) or j.job.at == r and j.state in ["play", "tell", "move"], "%s gets to round %d" % [name, r]): break
						await frames(8)
						tidy(j, name)
						var slips: int = j.job.slips
						await one_round(j, miss and r == 0)
						if not is_instance_valid(j): break
						if miss and r == 0: check(j.job.slips > slips or j.q.toy == "tank" and (j.q.steps == [1] or j.q.get("each_once", false)), name + ": a miss counts, %s" % j.q)
						elif not miss: check(j.job.slips == slips, "%s: no miss, %s" % [name, j.q])
						if not await hold(func(): return not is_instance_valid(j) or j.state in ["won", "end"] or j.job.at > r, "%s: round %d is won, %s %s" % [name, r, j.state, j.q]): break
					if await hold(func(): return g.stage == "win", name + " is won", 20):
						solved += 1
						check(save.fam_count(pack[1]) == count + 1, name + " counts")
						var won: int = pack[0].stars_for(pack[1], kind, l)
						check(won == 3 if not miss else won >= 2, "%s: %d stars" % [name, won])
	print(solved, " rescues solved by finger")

func houses_test() -> void:
	# Three houses in a row, a wrong one first
	for pack in [MJ, RJ]:
		for l in [0, 5]:
			root.size = SCREENS[l % 4]
			g.Kit = pack
			g.start_math("house", l)
			await frames(4)
			var name := "%s houses %d" % [pack.PACK, l]
			for r in 3:
				if not await hold(func(): return g.math.get("at", -1) == r and g.math_sites.size() == 3 and g.stage == "drive", name + " round %d" % r): break
				check(not g.beacon.visible, "no arrow gives it away")
				for a in 3:
					check(g.math_sites[a].at.distance_to(g.car.position) > 5, "a new house is a drive away")
					for c in range(a + 1, 3): check(g.math_sites[a].at.distance_to(g.math_sites[c].at) > 9, "houses stand apart")
				if r == 0:
					g.car.position = g.math_sites.filter(func(x): return x.n != g.math.answer)[0].at
					await frames(6)
					check(g.stage == "drive" and g.math.slips == 1 and g.math.rounds[0].slips == 1, name + ": the wrong house says so")
				if r == 1: await drive_to(g.target)
				else: g.car.position = g.target
				await frames(6)
			await hold(func(): return g.stage == "win", name + " all found")
	await frames(30)
	var next: Array = buttons(g.ui).filter(func(b): return b.get_meta("read", "") == "Next call")
	if check(next.size() == 1, "there is a next call"): await tap(middle(next[0]))
	await frames(2)
	check(g.stage == "mathlevels", "Next call goes to the levels, %s" % g.stage)
	g.swipe_back()
	check(g.stage == "mathpick", "and back goes to the jobs")
	# Old players start near where they were
	save.cfg.erase_section("jobs")
	save.cfg.set_value("math", "level", 3)
	check(MJ.level("tank") == 2, "old levels are remembered")
	save.cfg.set_value("jobs", "math_tank_2", 3)
	check(MJ.level("tank") == 3 and MJ.level("clock") == 2, "each job has a level of its own")
	g.open_title()
	await frames(2)
	await press_town("garage", [0])
	check(g.math.is_empty() and g.stage == "garage", "Rescues still opens the garage")

func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	MJ = load("res://siren/scripts/MathJob.gd")
	RJ = load("res://siren/scripts/ReadJob.gd")
	MK = load("res://siren/scripts/MathKit.gd")
	RK = load("res://siren/scripts/ReadKit.gd")
	var args := OS.get_cmdline_user_args()
	if not "play" in args: questions()
	if not "questions" in args:
		save.enlist(1, 1, "Liam")
		save.set_call("liam")
		root.get_node("Save").set_meta("bare", true)  # players of its own
		app = load("res://scenes/App.tscn").instantiate()
		root.add_child(app)
		await until("hub")
		await enter_town()
		await play_all()
		if args.is_empty() or "town" in args: await houses_test()
		var known := {}
		for g2 in load("res://scripts/Grown.gd").STANDARDS: for c in g2: known[c] = true
		if save.cfg.has_section("std"): for c in save.cfg.get_section_keys("std"): check(known.has(c), "the Standards page knows " + c)
		check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	for K in [MK, RK]: for k in K.LEVELS: for l in K.LEVELS[k]:
		var on := false
		for g2 in load("res://scripts/Grown.gd").STANDARDS: on = on or g2.has(l[1])
		check(on, "the Standards page has " + l[1])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
