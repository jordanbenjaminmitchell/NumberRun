extends "res://tests/town.gd"
## Neighbors who need help, with real fingers: the Play button, every wish, what counts as done, thanks, parties and presents.
## Run with: godot --headless --fixed-fps 60 --script tests/help.gd
var H: GDScript
var W: GDScript

func said(line: String) -> bool:
	var snd = root.get_node("Sound")
	return snd.now == line or line in snd.queue

func all_built() -> void:
	var l: Array = T.KINDS.keys()
	T.set_("lots", l)
	T.set_("work", {})

func rules() -> void:
	check(H.SAY.size() == H.WISHES.size(), "words for every wish")
	for id in H.WISHES:
		var w: Array = H.WISHES[id]
		check(have("hw_" + id), "voice of " + id)
		check(ResourceLoader.exists("res://art/%s.png" % w[2]), "picture for " + id)
		check(ResourceLoader.exists(load("res://scripts/TownView.gd").face_of(w[0])) and H.WHO.has(w[0]) and have("th_" + w[0]), "somebody asks for " + id)
		check(w[1] == "" or T.KINDS.has(w[1]), "a real building: " + w[1])
		for ch in H.SAY[id]: check(ch.unicode_at(0) < 128, "plain letters in " + id)
		if w[3][0] == "act": check(load("res://scripts/Levels.gd").act(w[3][1], w[3][2] * 6 + 1) != "", id + " is an activity")
	for l in ["hp_go", "hp_more", "hp_party", "hp_gift", "hp_stars", "ui_play", "ui_i_can_help", "ui_put_it_in_town", "path_start"]: check(have(l), "voice line " + l)
	# The level fits the child
	for start in ["little", "middle", "big"]:
		W.start(save.cfg, start)
		var far := 0.0
		for n in 60:
			T.set_("wishes", [])
			var list: Array = H.waiting()
			check(list.size() == 3 and list[0] != list[1] and list[1] != list[2] and list[0] != list[2], "three different wishes, %s" % [list])
			for i in 3: check(H.slot_of(list[i]) == i, "math, reading and something else")
			for i in 2:
				var how: Array = H.WISHES[list[i]][3]
				var level: int = H.fit(save.cfg, how[1], how[2])[0]
				var d: float = W.hard(how[1], level) - W.skill(save.cfg, W.strand(how[1], level))
				far = maxf(far, d)
			check(not list[2] in ["blocks", "bakery", "post", "fire"], "no work without a work place")
			for i in 3:
				H.begin(i)
				H.now.done = true
				var got: Dictionary = H.back()
				check(got.id == list[i], "done")
				check(H.waiting()[i] != list[i] and H.waiting().size() == 3, "somebody else comes")
		print(start, ": hardest wish is %.1f above the child" % far)
		check(far < 2.4, "%s: nothing much too hard, %.1f" % [start, far])
	check(H.helps() == 540, "every help is counted, %d" % H.helps())
	check(T.get_("gifts", 0) == T.GIFTS and T.shelf().size() == T.ALWAYS + 4, "all presents are here")
	# Broken lists are made new
	for bad_list in [["x", "y", "z"], [1, 2, 3], ["eggs"], ["eggs", "eggs", "book"]]:
		T.set_("wishes", bad_list)
		check(H.waiting().size() == 3 and H.waiting().all(func(q): return H.WISHES.has(q)), "a new list instead of %s" % [bad_list])
	# Only the right thing counts
	T.set_("wishes", ["eggs", "drum", "book"])
	H.begin(0)
	H.tick("blocky")
	check(H.back().is_empty() and H.now.is_empty() and H.waiting()[0] == "eggs", "coming back early is fine, and the wish is still there")
	H.tick("act")
	check(H.back().is_empty(), "nothing to do, nothing done")

func press(what: String) -> void:
	var b: Array = buttons(app.screen).filter(func(q): return q.get_meta("read", q.label) == what)
	if check(b.size() == 1, "one button %s, %d" % [what, b.size()]): await tap(middle(b[0]))

func screens() -> void:
	# A new family: Play leads to the first building, and then to the first neighbor
	T.file = ConfigFile.new()
	T.write()
	save.cfg.erase_section("path")
	await to_hub()
	clear_of(app.screen, "home")
	await press("Help")
	await until("town")
	s = app.screen
	s.hour = 12
	await frames(5)
	check(s.state == "age" and s.flow, "asks where to begin")
	clear_of(s, "where to begin")
	await press("Count to 10")
	await frames(5)
	check(W.started(save.cfg) and s.state == "walk", "and remembers it")
	await go_to(0, -200)
	await poke(s.lot_x(0), 420)
	await tap(middle(buttons(s).filter(func(b): return b.size.y == 330)[0]))
	await frames(3)
	for i in T.TAPS: await poke(s.lot_x(0), 400)
	await hold(func(): return s.state == "wish", "the first neighbor asks")
	check(said("hw_" + s.wishes[s.asking]), "out loud")
	clear_of(s, "the question")
	await tap(middle(buttons(s)[0]))
	await frames(4)
	check(s.state == "walk" and not s.flow, "no is fine")
	# Every neighbor can be tapped, and all places are apart
	all_built()
	for n in 25:
		T.set_("wishes", [])
		await town()
		var x: Array = range(3).map(s.wish_x)
		check(absf(x[0] - x[1]) > 300 and absf(x[1] - x[2]) > 300 and absf(x[0] - x[2]) > 300, "nobody stands in the way, %s" % [x])
		var i := n % 3
		await go_to(0, -200)
		s.cam = clampf(x[i] - s.wide() / 2, 0, s.land() - s.wide())
		s.look = true
		await frames(2)
		await poke(x[i], 560)
		check(s.state == "wish" and s.asking == i, "a tap on somebody who waves")

func helping() -> void:
	# An activity: help, win, thanks
	W.start(save.cfg, "little")
	T.set_("helps", 3)
	T.set_("gifts", 0)
	for turn in 2:
		T.set_("wishes", ["eggs", "bake", "book"])
		app.open("town", {flow = true})
		s = app.screen
		s.hour = 12
		await hold(func(): return s.state == "wish", "somebody asks")
		s.asking = turn
		await press("I can help!")
		await until("numbers")
		var a = app.screen.screen
		check(app.screen.errand and a.mode == ["lab", "word"][turn], "the right game, " + a.mode)
		if turn == 0:
			a.to_map()
			await until("town")
			check(app.screen.thanks.is_empty() and H.waiting()[0] == "eggs" and H.helps() == 3, "leaving early")
			app.screen.ask(0)
			await frames(3)
			await press("I can help!")
			await until("numbers")
			a = app.screen.screen
		var stars: int = save.earned()
		a.win()
		check(H.now.done, "the help is done")
		await until("town")
		s = app.screen
		s.hour = 12
		check(s.thanks.size() and said("th_" + ["farm", "candy"][turn]), "thank you")
		check(save.earned() > stars, "the usual stars")
		check(H.helps() == 4 + turn, "counted")
		check(s.thanks.get("party", false) == (turn == 1), "the fifth is a party")
		if turn: await hold(func(): return s.state == "gift", "a present")
	clear_of(s, "the present")
	check(T.shelf().size() == T.ALWAYS - T.GIFTS + 5, "one new thing")
	var had: int = T.deco().size()
	await press("Put it in town")
	await frames(3)
	check(s.state == "deco" and s.shown().size() == 5 and s.leaves() == 2, "on the second shelf")
	var from: Vector2 = s.tray(4).get_center()
	down(from)
	await frames(2)
	move_by(Vector2(root.get_visible_rect().size.x / 2, 420), Vector2(10, -200))
	await frames(2)
	up(Vector2(root.get_visible_rect().size.x / 2, 420))
	await frames(3)
	check(T.deco().size() == had + 1 and T.deco()[-1][0] == T.ALWAYS - T.GIFTS, "it stands in town")
	await tap(s.tray(6).get_center())
	check(s.leaf == 0 and s.shown().size() == 12, "back to the first shelf")
	# The other games tell when they are done
	for q in [["book", "book"], ["heromath", "siren"], ["blocks", "blocky"], ["fire", "work"]]:
		T.set_("wishes", ["eggs", "drum", q[0]])
		await town()
		s.ask(2)
		await frames(3)
		s.help()
		await until({book = "books", siren = "siren", blocky = "blocky", work = "work"}[q[1]])
		check(app.in_town and not H.now.done, q[0] + " opens")
		match q[1]:
			"book": save.path_break("book")
			"work":
				app.screen.start(0)
				await frames(2)
				app.screen.math_solved()
			_: save.fam_tick(q[1])
		check(H.now.done, q[0] + " is done")
		app.open("town" if q[1] == "work" else "menu")
		await until("town")
		check(app.screen.thanks.get("id", "") == q[0], "and somebody says thanks for " + q[0])
	check(H.uses("fire") == 2 and H.uses("tower") == 1, "buildings remember, %s" % [T.get_("uses", {})])

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	T = load("res://scripts/Town.gd")
	H = load("res://scripts/Help.gd")
	W = load("res://scripts/Way.gd")
	save.enlist(save.who, 1, "Liam")
	save.set_call("liam")
	rules()
	print("rules done, %d checks, %d bad" % [done, bad])
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = z
		flat = z
		await frames(3)
		await screens()
	root.size = Vector2i(2400, 1080)
	flat = root.size
	await helping()
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED" % bad)
	quit(bad)
