extends "res://tests/fingers.gd"
## My Path: thousands of picks for pretend children, and the real screens with a finger.
## Run with: godot --headless --fixed-fps 60 --script tests/path.gd
var Lv: GDScript
var W: GDScript

func have(line: String) -> bool:
	return ResourceLoader.exists("res://voice/%s.mp3" % line) or ResourceLoader.exists("res://voice/%s_liam.mp3" % line)

func table() -> void:
	# The list of standards by level is written by a tool. It has to match the questions.
	var kit = load("res://scripts/k2/Kit.gd")
	var levels := 0
	var by := {number = 0, add = 0, shape = 0, read = 0}
	for mode in Lv.PLACES:
		check(W.BANDS.has(mode) and W.BANDS[mode].size() == Lv.pages(mode), "every place in %s sits on the scale" % mode)
		for level in range(1, Lv.count(mode) + 1):
			levels += 1
			by[W.strand(mode, level)] += 1
			var std: Array = W.standards(mode, level)
			var id := "%s %d" % [mode, level]
			check(std.size() > 0, id + " has standards")
			var a: String = Lv.act(mode, level)
			if a == "": check(std.size() == Lv.standards(mode, level).size(), id + " matches Levels")
			else: for r in kit.call(a.to_lower(), (level - 1) % 6 + 1, 31): for c in r.get("std", []): check(c in std, id + " is missing " + c + ", run tools/path_std.gd")
			# The scale agrees with the grades of the standards
			var g: Array = std.map(func(c): return 0 if "K" in c else int(c.split(".")[0]) if c[0].is_valid_int() else int(c.split(".")[1]))
			var d: float = W.hard(mode, level)
			check(d >= g.min() * 4 - 0.6 and d <= g.max() * 4 + 5.1, "%s sits at %.1f but teaches %s" % [id, d, std])
			if level % 6 != 1: check(d > W.hard(mode, level - 1), id + " is harder than the one before")
	check(levels == 420, "all levels are on the path, %d" % levels)
	for s in by: check(by[s] >= 60, "enough levels in %s, %d" % [s, by[s]])

## A pretend child: wins easily below what they know, struggles above it, and learns a little from every level.
func child(start: String, knows: Dictionary, learns: float, seed_n: int, stops: int, breaks: bool) -> Dictionary:
	seed(seed_n)
	var c := ConfigFile.new()
	W.start(c, start)
	var last: Array = []
	var hard := 0
	var easy := 0
	var modes := {}
	var kinds := {}
	for n in stops:
		if W.treat(c): W.next_leg(c)
		var q: Dictionary = W.now(c, breaks)
		if not check(q.has("kind"), "%s: a stop %d" % [start, n]): return {}
		kinds[q.kind] = kinds.get(q.kind, 0) + 1
		if q.kind == "break":
			if q.what == "book": c.set_value("books", str(q.book), 2)
			W.finish(c, 3, "2026-01-%02d" % (n % 28 + 1))
			continue
		var k := "%s %d" % [q.mode, q.level]
		check(not k in last, "%s: %s again right away" % [start, k])
		last.append(k)
		if last.size() > 2: last.pop_front()
		modes[k.split(" ")[0] + str((q.level - 1) / 6)] = true
		var s: String = W.strand(q.mode, q.level)
		var d: float = W.hard(q.mode, q.level)
		var gap: float = d - knows[s]
		if n > 25:
			hard += int(gap > 1.6)
			easy += int(gap < -3.0 and q.kind != "again")
		var got := 3 if gap < 0.3 else 2 if gap < 0.9 else 1
		knows[s] = minf(12, knows[s] + (learns if absf(gap) < 1.2 else learns * 0.2))
		c.set_value("stars", Lv.star_key(q.mode, q.level), maxi(got, W.stars(c, q.mode, q.level)))
		for code in W.standards(q.mode, q.level):
			var a: Array = c.get_value("std", code, []).duplicate()
			a.append_array([1, 1, 1] if got == 3 else [0, 1] if got == 2 else [0, 0])
			c.set_value("std", code, a.slice(-6))
		W.learn(c, q.mode, q.level, got)
		W.finish(c, got, "2026-01-%02d" % (n % 28 + 1))
	return {hard = hard, easy = easy, modes = modes, kinds = kinds, cfg = c, knows = knows}

func children() -> void:
	for sd in 12:
		for q in [["little", 0.6, 0.02], ["little", 4.5, 0.02], ["middle", 1.5, 0.02], ["middle", 5.0, 0.03], ["big", 8.5, 0.03], ["big", 4.0, 0.02], ["little", 9.0, 0.01], ["middle", 5.0, 0.0]]:
			var knows := {number = q[1], add = q[1], shape = q[1], read = q[1]}
			var r := child(q[0], knows, q[2], sd * 77 + 5, 220, sd % 2 == 0)
			if r.is_empty(): return
			var id := "starts %s, knows %.1f" % [q[0], q[1]]
			check(r.hard <= 12, "%s: %d stops were far too hard" % [id, r.hard])
			check(r.easy <= 40, "%s: %d stops were far too easy" % [id, r.easy])
			check(r.modes.size() >= 14, "%s: only %d places" % [id, r.modes.size()])
			if sd % 2 == 0: check(r.kinds.get("break", 0) == 44, "%s: a break in every trip, %s" % [id, r.kinds])
			for s in W.STRANDS: check(absf(W.skill(r.cfg, s) - r.knows[s]) < 2.4, "%s: found the level in %s, %.1f and really %.1f" % [id, s, W.skill(r.cfg, s), r.knows[s]])
			check(W.get_(r.cfg, "log", {}).size() <= 21, "old days are let go")
	# Somebody who has finished everything still gets a stop, and never the same one twice in a row
	var c := ConfigFile.new()
	W.start(c, "big")
	for mode in Lv.PLACES: for l in range(1, Lv.count(mode) + 1): c.set_value("stars", Lv.star_key(mode, l), 3)
	for s in W.STRANDS: W.set_skill(c, s, 12)
	for n in 60:
		if W.treat(c): W.next_leg(c)
		var one: Dictionary = W.now(c, false)
		check(one.has("mode"), "a stop after everything is won")
		var two: Dictionary = W.swap(c)
		check(two.has("mode") and (one.mode != two.mode or one.level != two.level), "something else is really something else")
		W.finish(c, 3, "2026-01-01")
	# What was missed comes back
	c = ConfigFile.new()
	W.start(c, "middle")
	c.set_value("std", "1.OA.3", [1, 0, 0])
	var p: Dictionary = W.practice(c)
	check(p.get("why", "") == "1.OA.3" and "1.OA.3" in W.standards(p.mode, p.level), "a missed standard comes back, %s" % p)
	# Earlier stars show where to begin
	c = ConfigFile.new()
	check(not W.guess(c), "a new player is asked")
	for l in range(1, 19): c.set_value("stars", "num_%d" % l, 3)
	check(W.guess(c) and W.skill(c, "add") > 5.5 and W.skill(c, "shape") < 1, "stars from before count, %s" % W.get_(c, "skill", {}))

func screen_test() -> void:
	await to_hub()
	app.play("numbers", "path")
	await until("numbers")
	var m = app.screen
	await frames(4)
	check(m.where == "path" and m.screen.state == "start", "a new player is asked where to start")
	var cards: Array = buttons(m.screen).filter(func(b): return b.size.y > 300)
	check(cards.size() == 3, "three places to start")
	await tap(middle(cards[1]))
	await frames(4)
	check(m.screen.state == "walk" and W.skill(save.cfg, "number") == 4.0, "the path begins")
	var stars: int = save.wallet()
	for i in 5:
		var s: Dictionary = m.screen.stop
		check(W.at(save.cfg) == i and m.screen.spots.size() == 6, "stop %d" % i)
		check(have("path_" + (s.what if s.kind == "break" else s.kind)), "a line for " + s.kind)
		if s.has("mode"): check(have("ui_" + load("res://scripts/Reader.gd").slug(m.screen.place()[1])), "the name of the place is spoken: " + m.screen.place()[1])
		# Cards that are not next only talk
		var later: Array = buttons(m.screen).filter(func(b): return b.size.x > 160 and b.size.x < 168 and not b.picked)
		check(later.size() >= 4, "the other cards are there, %d" % later.size())
		await tap(middle(later[0]))
		check(m.where == "path", "a later card does not open")
		if i == 1:
			var other: Array = buttons(m.screen).filter(func(b): return b.icon_name == "again" and b.position.y > m.screen.size.y - 150)
			await tap(middle(other[0]))
			await frames(3)
			check(m.screen.stop.level != s.level or m.screen.stop.mode != s.mode, "something else")
			s = m.screen.stop
		var go: Array = buttons(m.screen).filter(func(b): return b.icon_name == "next")
		check(go.size() == 1, "one Go button")
		await tap(middle(go[0]))
		await frames(3)
		if s.kind == "break":
			if s.what == "book":
				await until("books")
				app.screen.open_book(0)
				await frames(6)
				app.screen.finish()
				check(W.at(save.cfg) == i + 1, "a finished book is a stop")
				await frames(30)
				check(app.note != null, "the way back to the path slides in")
				if app.note:
					for w in 240:
						if app.note and app.note.mouse_filter == Control.MOUSE_FILTER_STOP: break
						await process_frame
					await frames(30)
					await tap(middle(app.note))
				await until("numbers")
			m = app.screen
			await frames(4)
			check(m.where == "path", "back on the path, not at " + m.where)
			continue
		check(m.tour and m.trail and m.mode == s.mode and m.screen.level == s.level, "the right level opens")
		if i == 0:
			# Leaving in the middle keeps the stop
			m.screen.to_map()
			await frames(3)
			check(m.where == "path" and W.at(save.cfg) == 0 and m.screen.stop.level == s.level, "leaving keeps the stop")
			m.screen.go()
			await frames(3)
		if i == 3:
			# Winning and leaving before the star card still counts
			save.add_stars(s.mode, s.level, 3)
			m.screen.to_map()
			await frames(3)
		else:
			save.add_stars(s.mode, s.level, 3)
			m.screen.finish(3)
			await frames(3)
			check(W.at(save.cfg) == i + 1, "the stop is done")
			m.tour_home()
			await frames(3)
		check(W.at(save.cfg) == i + 1 and m.where == "path", "on to stop %d, at %d in %s" % [i + 1, W.at(save.cfg), m.where])
	await frames(120)
	check(m.screen.state == "chest" and absf(m.screen.going - 5) < 0.01, "at the present")
	var had: int = save.stickers().size()
	stars = save.wallet()
	await tap(middle(buttons(m.screen).filter(func(b): return b.picked and b.size.y == 180)[0]))
	await frames(4)
	check(m.screen.state == "won" and save.stickers().size() >= had + 1 and save.wallet() == stars + 5, "five stars and a sticker")
	m.screen.open_chest()
	check(save.wallet() == stars + 5, "only once")
	await tap(middle(buttons(m.screen).filter(func(b): return b.icon_name == "next")[0]))
	await frames(4)
	check(m.screen.state == "walk" and W.at(save.cfg) == 0 and W.leg(save.cfg) == 1, "the next trip")
	# The reading rescue in the second trip
	for i in 2:
		W.now(save.cfg, true)
		save.path_stop(2)
	m.open("path")
	await frames(3)
	check(m.screen.stop.what == "read", "a rescue in the second trip, %s" % m.screen.stop)
	m.screen.go()
	await until("siren")
	await frames(20)
	check(app.screen.stage == "mathpick" and app.screen.Kit == app.screen.ReadJob, "reading rescues open")
	save.fam_add("math")
	check(W.at(save.cfg) == 2, "a math rescue is not a reading one")
	save.fam_add("read")
	check(W.at(save.cfg) == 3, "the rescue counts")
	app.play("numbers", "path")
	await until("numbers")
	m = app.screen
	# Two children, two paths
	var one: int = save.who
	var two: int = save.add_player(4, "Ezra")
	m.open("path")
	await frames(3)
	var face: Array = buttons(m.screen).filter(func(b): return b.get_meta("read", "") == "Ezra")
	check(face.size() == 1, "Ezra has a button")
	await tap(middle(face[0]))
	await frames(4)
	check(save.who == two and m.screen.state == "start" and m.screen.title() == "Ezra's Path", "Ezra has his own path")
	W.start(save.cfg, "little")
	m.open("path")
	await frames(3)
	check(W.skill(save.cfg, "add") == 1.2, "Ezra starts small")
	m.screen.become(one)
	await frames(4)
	check(W.at(save.cfg) == 3 and W.skill(save.cfg, "number") >= 3.0, "the first path is where it was")
	# For grown-ups: both children, easier and harder, and a message to send
	m.open("grown")
	await frames(3)
	check(m.screen.tab == "path", "the path page comes first")
	m.screen.about = two
	m.screen.build()
	await frames(3)
	var plus: Array = buttons(m.screen).filter(func(b): return b.get_meta("read", "") == "Harder")
	check(plus.size() == 4, "four strands")
	await tap(middle(plus[0]))
	await frames(3)
	check(absf(W.skill(save.file_of(two), "number") - 1.0) < 0.01 and save.who == one, "harder for Ezra only, %s" % W.skill(save.file_of(two), "number"))
	var K = load("res://scripts/Know.gd")
	for k in 5: K.note(save.cfg, "K.CC.1", true, "know", K.now() - 1)
	for k in 3: save.note_std(["K.CC.1"], true)
	save.note_std(["2.NBT.5"], false)
	var words: String = m.screen.path_words(one)
	check("Count to 100" in words.split("Practicing")[0] and "Add and subtract to 100" in words and "stops on My Path" in words, "the message: " + words)
	for k in 2: save.note_std(["K.CC.1"], false)
	check(not "K.CC.1" in m.screen.path_sum(one).learned, "a miss takes it off the learned list")
	save.remove_player(two)

func fits() -> void:
	# On every screen shape, no button lies over another or off the edge
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]:
		root.size = z
		await frames(4)
		for k in 3: if save.players().size() < 4: save.add_player(k + 5, ["Christopher J", "Bo", "Wilhelmina"][k])
		for page in ["path", "menu", "grown"]:
			app.screen.open(page)
			await frames(4)
			clear_of(app.screen.screen, "%s %s" % [page, z])
		save.cfg.erase_section("path")
		if save.cfg.has_section("stars"): save.cfg.erase_section("stars")
		app.screen.open("path")
		await frames(4)
		check(app.screen.screen.state == "start", "start page")
		clear_of(app.screen.screen, "start %s" % z)
		W.start(save.cfg, "middle")
	flat = Vector2i(2400, 1080)
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		flat = z
		await to_hub()
		clear_of(app.screen, "home %s" % z)

func clear_of(s: Node, what: String) -> void:
	var list := buttons(s)
	var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for i in list.size():
		var a := Rect2(list[i].global_position, list[i].size)
		check(all.grow(2).encloses(a), "%s: button %s is off the screen" % [what, a])
		for j in i:
			var b := Rect2(list[j].global_position, list[j].size)
			check(not a.grow(-3).intersects(b.grow(-3)), "%s: %s lies on %s" % [what, a, b])

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	Lv = load("res://scripts/Levels.gd")
	W = load("res://scripts/Way.gd")
	save = root.get_node("Save")
	table()
	children()
	print("logic done, %d checks" % done)
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	await screen_test()
	await fits()
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED" % bad)
	quit(bad)
