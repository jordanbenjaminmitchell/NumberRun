extends SceneTree
## The home screen, the three games behind it, and everything they share.
## Run with: godot --headless --script tests/app.gd
var bad := 0
func _initialize() -> void: run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAIL ", what)

func until(app, w: String) -> void:
	var by := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < by:
		await process_frame
		if app.where == w: return
	check(false, "never reached " + w)

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	var save = root.get_node("Save")
	var town = root.get_node("GameManager")
	var music = root.get_node("MusicManager")
	var sound = root.get_node("Sound")
	check(not music.player.playing, "town music waits for the town")
	save.enlist(1, 1, "Liam")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	check(app.where == "intro", "starts with the family name")
	await until(app, "hub")
	check(app.screen.cards.size() == 4, "two games, the arcade and the town on the home screen")

	# In and out of every game, twice, in the right shape each time
	var nodes := 0
	for lap in 3:
		for g in ["numbers", "blocky", "siren"]:
			app.play(g)
			await until(app, g)
			check(root.content_scale_size == (Vector2i(540, 1170) if g == "blocky" else Vector2i(1280, 720)), "screen shape for " + g)
			check(app.screen.app == app, "knows the way home: " + g)
			check(sound.away == (g != "numbers") and music.player.playing == (g == "siren"), "only its own music in " + g)
			for i in 20: await process_frame
			match g:
				"numbers": app.screen.back()
				"blocky": app.screen.go_back()
				"siren": app.screen._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await until(app, "hub")
			check(not music.player.playing and not sound.away and root.content_scale_size == Vector2i(1280, 720), "home is back to normal after " + g)
			check(not paused and Engine.max_fps == 0 and not physics_interpolation, "nothing left over from " + g)
		for i in 5: await process_frame
		var now := get_node_count()
		if lap == 0: nodes = now
		else: check(now <= nodes + 5, "games are fully put away, %d then %d" % [nodes, now])

	# One wallet
	var had: int = save.wallet()
	app.play("siren")
	await until(app, "siren")
	# On a wide phone the menu sits in the middle, and touches still land where they look
	root.size = Vector2i(1600, 720)
	for i in 3: await process_frame
	var g = app.screen
	g.garage(2)
	g.pick("fire_truck")
	g._process(0.02)
	check(is_equal_approx(g.off.x, 160.0) and g.ui.position == g.off, "town fills a wide screen, %s" % g.off)
	check(absf(g.on_ui(g.car.position).x - 640.0) < 30, "the truck is in the middle")
	check(g.car._to_hud_pos(Vector2(800, 360)).is_equal_approx(Vector2(640, 360)), "steering knows the middle too")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(1086 + 130, 114 + 40) + g.off
	g._input(tap)
	check(g.car.position.x > 60, "the little map can be tapped on a wide screen, %s" % g.car.position)
	root.size = Vector2i(1280, 720)
	for i in 3: await process_frame
	town.total_stars += 3
	town.save_profile()
	check(save.wallet() == had + 3, "town stars go in the wallet")
	town.save_profile()
	town.read_save()
	town.save_profile()
	check(save.wallet() == had + 3 and town.total_stars == 3, "and are only counted once")
	# Changing players from town comes back to town
	app.screen.who_plays()
	await until(app, "players")
	var two: int = save.add_player(4, "Sam")
	save.switch_to(two)
	app.open("menu")
	await until(app, "siren")
	check(town.kid == "Sam" and town.slot == "Custom" and town.total_stars == 0, "each player has their own town")
	check(save.wallet() == 0, "each player has their own wallet")
	app.screen.toggle_turns()
	check(town.turn_taking and town.next_turn_name() == save.name_of(1), "turns pass to the next player")
	app.screen.go_home()
	await until(app, "hub")
	app.play("blocky")
	await until(app, "blocky")
	var b = app.screen
	b.start_run(0, 0)
	b.g.target = 500
	b.g.score = 500
	b.g.lines = 99
	b._check_stage_end()
	check(b.view == "reward" and save.wallet() == 2, "Blocky pays into the same wallet, %s %d" % [b.view, save.wallet()])
	b.go_back()
	check(b.view == "home" and b.has_saved_run(), "a run is kept")
	b.go_back()
	await until(app, "hub")
	check(FileAccess.file_exists("user://player_2/blocky.json") and FileAccess.file_exists("user://player_2/siren.json"), "files kept by player")
	save.switch_to(1)
	app.play("blocky")
	await until(app, "blocky")
	check(not app.screen.has_saved_run(), "runs do not leak between players")
	app.screen._run_action("toggle_music", null)
	check(not save.on("music"), "music is one switch")
	app.screen._run_action("toggle_music", null)
	app.screen._run_action("leave", null)
	await until(app, "hub")

	# Moving a player to another phone takes all three games
	save.switch_to(two)
	var code: String = save.to_code()
	var three: int = save.from_code("Here you go!\n" + code)
	check(three == 3, "code makes a new player")
	save.switch_to(three)
	town.read_save()
	check(FileAccess.get_file_as_string(save.folder() + "blocky.json") == FileAccess.get_file_as_string("user://player_2/blocky.json"), "Blocky moved too")
	check(FileAccess.file_exists(save.folder() + "siren.json") and save.wallet() == 2, "town moved too")
	save.remove_player(three)
	check(not FileAccess.file_exists("user://player_3/siren.json"), "a removed player leaves nothing behind")
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(bad)
