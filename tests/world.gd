extends "res://tests/fingers.gd"
## The parts all three games share: one shop, one sticker book, the big journey, friends in town, and math rescues.
## Run with: godot --headless --fixed-fps 60 --script tests/world.gd [-- WxH]
var Fam: GDScript
var snd

func press(what: Callable, name: String) -> bool:
	for q in buttons(app.screen):
		if what.call(q):
			await tap(middle(q))
			return true
	return check(false, "no button for " + name)

func drive_to(goal: Vector3) -> void:
	var c = g.car
	var p := Vector2.ZERO
	var held := false
	for lap in 5400:
		if g.stage != "drive": break
		var next := goal
		if c.position.distance_to(goal) > 7:
			for q in g.district.directions(c.position, goal):
				var spot := Vector3(q.x, 0, q.y)
				if spot.distance_to(Vector3(c.position.x, 0, c.position.z)) > 2.5:
					next = spot
					break
		p = (g.cam.unproject_position(c.global_position) as Vector2) + Vector2(next.x - c.position.x, next.z - c.position.z).normalized() * 170
		if held: move(p)
		else: down(p)
		held = true
		await physics_frame
	if held: up(p)

func shop_test() -> void:
	await to_hub()
	save.earn(5000)
	app.open("things")
	await press(func(q): return q.get_meta("read", "") == "Shop", "the shop")
	await until("shop")
	var all: Array = app.screen.all_items()
	check(all.size() >= 90, "%d things in the shop" % all.size())
	var ids := {}
	for it in all:
		ids[it[0] + "_" + it[1]] = true
		if it[0] in ["rider", "puff"] or it[0] in ["sky"]: check((Fam.rider(it[1]) if it[0] == "rider" else Fam.puff(it[1]) if it[0] == "puff" else Fam.pic("res://art/%s_sky.png" % it[1])) != null, "picture of %s %s" % [it[0], it[1]])
		if it[0] == "block": for c in 4: check(Fam.block_face(it[1], c) != null, "blocks %s %d" % [it[1], c])
	check(ids.size() == all.size(), "no two things share a name")
	for i in app.screen.TABS.size():
		var tab: String = app.screen.TABS[i][0]
		await press(func(q): return q.label == app.screen.TABS[i][1], "tab " + tab)
		await frames(3)
		check(app.screen.tab == tab, "tab %s opens" % tab)
		var mine: Array = all.filter(func(it): return it[0] == tab)
		var things := buttons(app.screen).filter(func(q): return q.position.y >= 130 and not q.has_meta("reads"))
		if not check(things.size() == mine.size(), "%s shows %d of %d" % [tab, things.size(), mine.size()]): continue
		for n in [0, mine.size() - 1]:
			things = buttons(app.screen).filter(func(q): return q.position.y >= 130 and not q.has_meta("reads"))
			await tap(middle(things[n]))
			await frames(3)
			check(save.owns(tab + "_" + mine[n][1]) and save.wearing(tab) == mine[n][1], "buying %s %s" % [tab, mine[n][1]])
	check("fam_shop" in save.stickers(), "shopping for all three games earns its sticker")
	app.open("menu")
	await until("hub")

func book_test() -> void:
	await to_hub()
	app.open("things")
	await press(func(q): return q.get_meta("read", "") == "Stickers", "the sticker book")
	await until("book")
	for k in ["numbers", "siren", "blocky", "family"]:
		var i: int = ["numbers", "siren", "blocky", "family"].find(k)
		await tap(middle(buttons(app.screen).filter(func(q): return q.position.x == 40)[i]))
		await frames(3)
		check(app.screen.tab == k, "page %s opens" % k)
		var d: Dictionary = app.screen.data[k]
		check(d.all.size() == {numbers = 36, siren = 47, blocky = 96, family = 12}[k], "%d stickers on %s" % [d.all.size(), k])
		for id in d.all: check(Fam.sticker(id) != null, "picture for sticker " + id)
		if k == "family": for id in d.all: check(ResourceLoader.exists("res://voice/fs_%s.mp3" % id), "how to get " + id)
		var pages := {}
		for n in 12:
			pages[app.screen.first] = true
			var next := buttons(app.screen).filter(func(q): return q.icon_name == "next")
			if next.is_empty(): break
			await tap(middle(next[0]))
			await frames(3)
		check(pages.size() == ceili(d.all.size() / float(app.screen.grid().many)), "all pages of %s, %d" % [k, pages.size()])
	# Stickers from every game go on the same picture
	await press(func(q): return q.label == "Make a picture", "making a picture")
	await until("numbers")
	m = app.screen
	await frames(4)
	check(m.where == "stickers" and m.screen.tray.any(func(s): return s.begins_with("k:")) and m.screen.tray.any(func(s): return s.begins_with("s:")), "stickers from the other games are in the tray, %s" % [m.screen.tray.size()])
	await tap(m.screen.slot(0))
	await frames(3)
	check(m.screen.placed.size() >= 1, "one goes on the page")
	await press(func(q): return q.icon_name == "back" and q.position.x < 60, "back")
	await until("book")
	app.open("menu")
	await until("hub")

func journey_test() -> void:
	await to_hub()
	# News of a sticker in the middle of a level must not take the child out of it
	app.news.clear()
	app.play("numbers", "run", {mode = "num", level = 1})
	await until("numbers")
	app.tell("sticker", "fam_math")
	await frames(90)
	if check(app.note != null, "sticker news shows"): await tap(middle(app.note))
	await frames(5)
	check(app.where == "numbers" and app.screen.where == "run", "and tapping it stays in the level, %s" % app.where)
	app.news.clear()
	app.close_note()
	app.open("menu")
	await until("hub")
	if save.cfg.has_section_key("fam", "day"): save.cfg.erase_section_key("fam", "day")
	var trip := func(q): return q.size.y == 88 and q.size.x > 330
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the big journey")
	await until("numbers")
	check(app.screen.where != "menu", "the first stop opens right away, %s" % app.screen.where)
	var stars: int = save.wallet()
	load("res://scripts/Result.gd").open(app.screen.screen, Vector2(300, 200), 3, func(): pass, func(): pass, func(): pass)
	check(save.fam_day().done == ["numbers"], "first stop is ticked off")
	await frames(80)
	if check(app.note != null, "good news slides in"): await tap(middle(app.note))
	await until("hub")
	await frames(3)
	await press(trip, "the second stop")
	await until("siren")
	g = app.screen
	check(g.stage == "mathpick", "the second stop is a math rescue")
	save.fam_tick("siren")
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the third stop")
	await until("blocky")
	check(app.screen.view == "play", "the third stop is a board, %s" % app.screen.view)
	save.fam_tick("blocky")
	save.fam_tick("blocky")
	check(save.fam_day().done.size() == 3 and save.fam_count("trips") >= 1 and "fam_trio" in save.stickers(), "all three make a journey and its sticker")
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the prize")
	await until("prize")
	await frames(3)
	var have: int = save.stickers().size()
	await tap(middle(buttons(app.screen).filter(func(q): return q.size.y == 270)[1]))
	await frames(4)
	check(save.stickers().size() == have + 1 and save.fam_day().prize and save.wallet() >= stars + 5, "one sticker and five stars")
	save.take_prize("pizza")
	check(save.stickers().size() == have + 1, "only one prize a day")
	app.open("menu")
	await until("hub")
	await frames(3)

func town_life_test() -> void:
	await enter_town()
	g.garage(2)
	g.pick("fire_truck")
	await frames(20)
	check(g.car.model.get_node_or_null("Rider") != null, "the friend from the shop rides along")
	check(g.car.model.get_node("Driver").texture == root.get_node("Art").tex[str(save.face())], "the player's own number drives")
	check(g.friends.list.size() == 11, "eleven friends in town")
	for f in g.friends.list:
		check(g.district.valid(f.node.position * Vector3(1, 0, 1), 0.8), "%s stands in the clear at %s" % [f.id, f.node.position])
		check(ResourceLoader.exists("res://voice/fr_%s.mp3" % f.id), "voice for " + f.id)
		g.car.position = f.node.position + Vector3(3, 0, 0)
		await frames(4)
		check(f.hop > 0, f.id + " says hi")
	check(save.friends().size() == 11 and "fam_crew" in save.stickers(), "meeting friends earns a sticker, %d" % save.friends().size())
	g.car.position = Vector3.ZERO
	await frames(20)
	await steer(Vector2.RIGHT, 60)
	check(g.puffs.kind != "", "puffs are picked")
	# Every vehicle takes a rider, without errors
	for t in g.gm.VEHICLE_CATALOG:
		g.car.configure_vehicle(t)
		check(g.car.model.get_node_or_null("Rider") != null, "rider on " + t)
	app.open("menu")
	await until("hub")

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	Fam = load("res://scripts/Fam.gd")
	for a in OS.get_cmdline_user_args(): if "x" in a: flat = Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))
	root.size = flat
	save.enlist(1, 1, "Liam")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	await shop_test()
	await town_life_test()
	# A little of everything for the book
	var gm = root.get_node("GameManager")
	gm.read_save()
	for t in ["fire_truck", "police_car"]: gm.add_sticker("town", t)
	gm.save_profile()
	app.play("blocky")
	await until("blocky")
	check(load("res://blocky/scripts/visuals/CraftTextures.gd").dressed == "trucks" and load("res://blocky/scripts/visuals/CraftDraw.gd").place == "space", "Blocky wears what was bought")
	app.screen.start_run(0, 0)
	await frames(10)
	app.open("menu")
	await until("hub")
	await book_test()
	await journey_test()
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
