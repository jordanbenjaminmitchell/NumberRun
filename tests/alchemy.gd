extends "res://tests/fingers.gd"
## Alchemist Apprentice in the arcade: in, a night, a siege, out and back in; a book for every player; and nothing of it stays behind.
func boot() -> void:
	app.open("arcade")
	await until("arcade")
	await frames(6)
	app.screen.go("alchemy")
	await until("alchemy")
	await frames(10)

func files(id: int) -> Array: return Array(DirAccess.get_files_at(save.folder(id) + "alchemy")) if DirAccess.dir_exists_absolute(save.folder(id) + "alchemy") else []
func key(w: String) -> void:
	for b in app.screen.page.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.get("words") == w or b.get_meta("id", "") == w):
			await tap(b.get_global_rect().get_center())
			await frames(12)
			return
	check(false, "a key named %s on %s" % [w, app.screen.where])

func run() -> void:
	save = root.get_node("Save")
	save.set_meta("bare", true)
	root.size = Vector2i(2400, 1080)
	save.enlist(1, -1, "Liam")
	save.cfg.set_value("first", "on", false)
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	var before := [root.content_scale_size, root.content_scale_aspect]
	var buses := AudioServer.bus_count
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = z
		await boot()
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		for b in app.screen.page.find_children("*", "Button", true, false): if b.is_visible_in_tree(): check(view.grow(2).encloses(b.get_global_rect()), "%s: a key hangs off the title" % z)
		await to_hub()
	check(AudioServer.bus_count <= buses + 3, "its sound buses are made once, %d then %d" % [buses, AudioServer.bus_count])
	root.size = Vector2i(2400, 1080)
	await boot()
	var g = app.screen
	check(g.app == app and g.where == "title", "it starts at the title")
	check(g.hero() == 1, "Liam is the apprentice")
	for f in range(1, 9): if f != 7:
		save.enlist(1, -f, "Liam")
		check(g.hero() == f, "face %d is known" % f)
		g.page.queue_redraw()
		await frames(2)
	save.enlist(1, -1, "Liam")
	# The first night, by finger
	await tap(g.page.get_children().filter(func(b): return b.get("picked"))[0].get_global_rect().get_center())
	await frames(20)
	for w in ["Next", "Next", "Start!"]: await key(w)
	check(g.where == "night" and g.sim.day == 1, "the first night, on " + g.where)
	while g.sim.actions > 0:
		if not g.page.pop.is_empty():
			await tap(g.size / 2)
			await frames(20)
			continue
		await key("brew")
		await key("Brew %d" % g.sim.brew_output())
		await frames(20)
	while not g.page.pop.is_empty():
		await tap(g.size / 2)
		await frames(20)
	var wallet: int = save.wallet()
	await key("door")
	await frames(10)
	check(g.where == "field", "and the tower")
	# A back rests, and a second one goes to the title. The siege waits
	app.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(4)
	check(g.page.get("resting") == true and app.where == "alchemy", "the first back rests")
	app.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(20)
	check(g.where == "title" and app.where == "alchemy", "the second goes to the title")
	app.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await until("arcade")
	await frames(6)
	check(before == [root.content_scale_size, root.content_scale_aspect] and not paused and Engine.time_scale == 1.0, "the app is as it was")
	check("run.dat" in files(1) and "grimoire.json" in files(1), "Liam's book is in his folder, %s" % [files(1)])
	# Ezra has his own
	var two: int = save.add_player(-2, "Ezra")
	save.switch_to(two)
	save.cfg.set_value("first", "on", false)
	await boot()
	check(app.screen.hero() == 2 and app.screen.sim.day == 1 and app.screen.sim.phase == "planning" and not app.screen.has_run(), "Ezra starts his own")
	app.screen.sim.furthest_night = 5
	app.screen.keep()
	await to_hub()
	save.switch_to(1)
	await boot()
	check(app.screen.sim.phase == "siege", "Liam's siege is still waiting, " + app.screen.sim.phase)
	app.screen.carry_on()
	await frames(10)
	g = app.screen
	# Played to the end of the siege
	var s = g.sim
	var limit := 60 * 400
	while g.where == "field" and limit > 0:
		limit -= 10
		if g.page.card:
			# Somebody new: the card waits for a tap
			await frames(50)
			var kind: String = g.page.stranger
			await tap(g.page.card.get_children()[0].get_global_rect().get_center())
			await frames(2)
			check(g.where != "field" or g.page.stranger != kind, "the card closes, " + kind)
			continue
		if g.page.resting: await tap(g.page.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		# The first night shows what to do, and waits for it
		if g.page.coach in ["bottle", "steam", "water", "turret"]:
			var want: String = {bottle = "Fire", steam = "Fire", water = "Water", turret = "Turret"}[g.page.coach]
			var slot: Array = g.page.slots.filter(func(q): return q[1] == want)
			await tap(slot[0][0].get_center() if g.page.chosen != want and not slot.is_empty() else g.page.hand_at())
			await frames(8)
			continue
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 925)
		if not foes.is_empty():
			foes.sort_custom(func(a, b): return a.x < b.x)
			await tap(g.page.px(Vector2(foes[0].x, foes[0].y - 17)))
		s.hp = 100
		await frames(8)
	check(g.where == "dawn" and s.phase == "victory", "the tower holds, %s %s" % [g.where, s.phase])
	check(save.wallet() > wallet, "a night brings stars, %d and %d" % [wallet, save.wallet()])
	await to_hub()
	var top: Dictionary = load("res://scripts/Arcade.gd").top("alchemy")
	check(top.id == two and top.s == "Night 5", "the cabinet knows who came furthest, %s" % top)
	save.remove_player(two)
	check(files(two).is_empty(), "a player who leaves takes the book along")
	for q in ["maze", "pocket"]:
		app.open("arcade")
		await frames(6)
		app.screen.go(q)
		await until(q)
		await frames(4)
		check(app.where == q, q + " still opens")
		await to_hub()
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
