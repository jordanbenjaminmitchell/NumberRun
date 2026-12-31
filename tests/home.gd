extends "res://tests/fingers.gd"
## The home screen: every button goes where it says, everything the games have can be reached from it, and every vehicle is on a page.
var snd
func hit(words: String, where := "") -> void:
	var R: GDScript = app.reader.get_script()
	for q in buttons(app.screen):
		if R.words_on(q) == words:
			await tap(middle(q))
			if where != "": await until(where)
			await frames(4)
			return
	check(false, "no button that says " + words)

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	for s in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = s
		await screen_test()
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))

func clear_of_each_other(name: String) -> void:
	var l := buttons(app.screen)
	var view := root.get_visible_rect()
	for i in l.size():
		var a: Rect2 = l[i].get_global_rect()
		check(view.grow(1).encloses(a), "%s: a button hangs off the screen %s" % [name, a])
		check(minf(a.size.x, a.size.y) >= 80, "%s: a small button %s" % [name, a])
		for j in i: check(not a.grow(-6).intersects(l[j].get_global_rect().grow(-6)), "%s: two buttons touch, %s %s" % [name, a, l[j].get_global_rect()])

func screen_test() -> void:
	if app: app.queue_free()
	await process_frame
	if save.cfg.has_section_key("fam", "day"): save.cfg.erase_section_key("fam", "day")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	await frames(5)
	check(buttons(app.screen).size() <= 15, "the home screen stays calm, %d buttons" % buttons(app.screen).size())
	clear_of_each_other("home")
	await hit("Play", "numbers")
	check(app.screen.where == "path", "Play is the path, not " + app.screen.where)
	await to_hub()
	await hit("Help")
	await until("town")
	check(app.screen.flow, "Help goes to somebody who needs it")
	app.open("menu"); if app.where != "hub": app.open("menu")
	await until("hub")
	await frames(4)
	await hit("Books", "books")
	for q in [["Make", "make", [["Music", "music", ""], ["Color", "color", ""], ["Paint", "numbers", "paint"], ["Build", "numbers", "make"]]],
			["My Things", "things", [["Shop", "shop", ""], ["Stickers", "book", ""], ["Garden", "numbers", "patch"], ["Trucks", "siren", ""]]]]:
		for one in q[2]:
			await to_hub()
			await frames(4)
			await hit(q[0], q[1])
			clear_of_each_other(q[0])
			await hit(one[0], one[1])
			if one[2] != "": check(app.screen.where == one[2], "%s opens %s, not %s" % [one[0], one[2], app.screen.where])
			if one[0] == "Trucks": check(app.screen.stage == "garage" and app.screen.mode == 3, "Trucks opens the paint shop")
	# The sign on the bottom visits what was not played yet, and turns into the present
	await to_hub()
	await hit("Play all three for a prize!", "numbers")
	check(app.screen.where != "menu", "a level opens right away")
	for k in save.STOPS: save.fam_tick(k)
	await to_hub()
	app.open("menu")
	await frames(6)
	await hit("Open your prize!", "prize")
	# Today's five stops are still in ABC 123 Journey, and share the one sticker book
	await to_hub()
	app.play("numbers")
	await until("numbers")
	await hit("Play")
	await hit("Today")
	check(app.screen.where == "daily", "Today opens, not " + app.screen.where)
	await hit("Stickers", "book")
	# Every vehicle is on one of the pages, big enough to see, and can be driven from there
	await to_hub()
	app.play("siren")
	await until("siren")
	g = app.screen
	for mode in [2, 3]:
		g.fleet_page = 0
		var seen := {}
		for page in 3:
			g.garage(mode)
			await frames(2)
			for t in g.cards: if is_instance_valid(g.cards[t]) and not g.cards[t].is_queued_for_deletion():
				seen[t] = true
				check(g.cards[t].size.x > 160 and g.cards[t].size.y > 140, "a small card for " + t)
			g.fleet_page += 1
		check(seen.size() >= (19 if mode == 2 else 18), "all vehicles are shown in %d: %d" % [mode, seen.size()])
	g.garage(2)
	g.pick("fire_truck")
	await frames(4)
	for t in ["crane", "fire_truck", "air_crane" if g.gm.VEHICLE_CATALOG.has("air_crane") else "crane"]:
		if g.car.vehicle_type == t: continue
		g.open_swap()
		await frames(3)
		check(g.cards.has(g.car.vehicle_type) and is_instance_valid(g.cards[g.car.vehicle_type]), "the page of the one being driven comes first")
		for turn in 3:
			var c = g.cards.get(t)
			if is_instance_valid(c) and c.is_visible_in_tree() and not c.is_queued_for_deletion(): break
			var next := buttons(g).filter(func(b): return b.position.x > 1150 and b.position.y > 300)
			if not check(next.size() == 1, "one arrow to turn the page, %d" % next.size()): break
			await tap(middle(next[0]))
			await frames(3)
		await tap(middle(g.cards[t]))
		await frames(4)
		check(g.stage == "drive" and g.car.vehicle_type == t, "changed over to %s, is %s" % [t, g.car.vehicle_type])
	g.open_swap()
	await frames(2)
	g.swap_to(g.car.vehicle_type)
	await frames(2)
	check(buttons(g).filter(func(b): return b.position.x > 1150 and b.position.y > 300 and b.size == Vector2(76, 96)).is_empty(), "the arrows leave with the cards")
