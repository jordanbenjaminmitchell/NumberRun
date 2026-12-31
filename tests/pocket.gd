extends "res://tests/fingers.gd"
## Pocket Science in the arcade: in, a shot, out, back in; a run for every player; and nothing of it stays behind in the other games.
func boot() -> void:
	app.open("menu")
	await frames(6)
	app.open("arcade")
	await frames(6)
	app.screen.go("pocket")
	await until("pocket")
	await frames(10)

func words(node: Node) -> Array:
	var out := []
	for c in node.find_children("*", "Button", true, false): if c.is_visible_in_tree(): out.append(c.text)
	return out

func press(name: String) -> void:
	for c in app.screen.overlay.find_children("*", "Button", true, false):
		if c.is_visible_in_tree() and not c.disabled and c.text == name:
			c.pressed.emit()
			return
	check(false, "a button named " + name + " in " + str(words(app.screen.overlay)))

func run() -> void:
	save = root.get_node("Save")
	root.size = Vector2i(2400, 1080)
	save.enlist(1, -1, "Liam")
	save.cfg.set_value("first", "on", false)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	var before := [root.content_scale_size, root.content_scale_aspect]
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1080)]:
		root.size = z
		await frames(4)
		app.open("arcade")
		await frames(6)
		var cards := buttons(app.screen).filter(func(b): return b.draw_more.is_valid() and b.size.y > 200)
		check(cards.size() == 7, "seven cabinets, %d" % cards.size())
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		for b in cards: check(view.encloses(b.get_global_rect()), "a cabinet fits at %s" % z)
		await boot()
		check(app.where == "pocket" and app.screen.front, "it opens at %s, %s" % [z, app.where])
		check(root.content_scale_size.y >= 900, "with its own size")
		app.propagate_notification(1007)
		await frames(8)
		check(app.where == "arcade", "going back from its first page leads to the arcade, " + app.where)
		app.open("menu")
		await frames(8)
		check([root.content_scale_size, root.content_scale_aspect] == before, "and the window is as it was")
	# A page deeper, back is one page back
	await boot()
	press("How to Play")
	await frames(4)
	app.propagate_notification(1007)
	await frames(6)
	check(app.where == "pocket" and app.screen.front, "back from a page is the first page")
	# A run
	press("New Run")
	await frames(4)
	check(not app.screen.front, "the cues")
	press("Choose")
	await frames(20)
	var g = app.screen
	check(g.state == g.S.AIM, "ready to aim")
	check(FileAccess.file_exists("user://pocket/pocket_science_run.json"), "the run is saved with the player")
	check(not FileAccess.file_exists("user://pocket_science_run.json"), "and nowhere else")
	g._shoot(0.9)
	await frames(30)
	check(g.state != g.S.AIM, "the balls roll")
	var n := 0
	while g.state != g.S.AIM and g.state != g.S.PLACE and n < 4000:
		await frames(1)
		n += 1
	check(g.state == g.S.AIM or g.state == g.S.PLACE, "and come to rest")
	var shots: int = g.run.shots_taken
	check(shots >= 1, "one shot")
	app.propagate_notification(1007)
	await frames(4)
	check(app.where == "pocket" and g.paused, "back in a run is the pause page")
	press("Back to the arcade")
	await frames(8)
	check(app.where == "arcade", "out through the pause page")
	# Another player has a clean table
	var id: int = save.add_player(-2, "Ezra")
	save.switch_to(id)
	await boot()
	check(not "Continue run" in words(app.screen.overlay), "Ezra has no run")
	app.screen.run.tables_cleared = 3
	app.screen.run.best_shot = 700
	app.screen._record_best()
	app.screen._leave()
	await frames(8)
	save.switch_to(1)
	await boot()
	check("Continue run" in words(app.screen.overlay), "Liam's run waits")
	press("Continue run")
	await frames(20)
	check(app.screen.run.shots_taken == shots, "with every shot counted")
	app.screen._leave()
	await frames(8)
	var ar = load("res://scripts/Arcade.gd")
	check(ar.top("pocket").id == id and ar.top("pocket").s == "3 tables", "Ezra is the best, %s" % ar.top("pocket"))
	check(not FileAccess.file_exists("user://settings.cfg"), "no loose settings")
	# The other games are as they were
	for q in ["blocky", "bounce", "maze", "snow"]:
		app.open("arcade")
		await frames(6)
		app.screen.go(q)
		await until(q)
		await frames(6)
		check(app.where == q, "%s still opens" % q)
		check(root.content_scale_size == (Vector2i(780 if load("res://scripts/Fam.gd").PC else 540, 1170) if q in ["blocky", "bounce"] else Vector2i(1280, 720)), "%s has its own size, %s" % [q, root.content_scale_size])
		if q == "blocky": app.screen._run_action("leave", null)
		elif q == "snow": app.screen.leave()
		else: app.open("menu")
		await frames(10)
	save.remove_player(id)
	check(not FileAccess.file_exists("user://player_%d/pocket/settings.cfg" % id), "a player who leaves takes the run along")
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
