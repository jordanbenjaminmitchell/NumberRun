extends "res://tests/fingers.gd"
## A very excited small child: random taps, drags, two fingers, back swipes, phone turns and pauses, in every game.
## Run with: godot --headless --fixed-fps 60 --script tests/monkey.gd [-- seed steps]
## Any script error in the output is a failure, and so is anything it reports itself.
var rng := RandomNumberGenerator.new()
var been := {}

func any_place() -> Vector2:
	var v := root.get_visible_rect().size
	# Half the time aim at a button, like a child would
	if rng.randf() < 0.55 and app.screen:
		var list := buttons(app.screen)
		if app.where == "blocky" and app.screen.get("hit_rects"):
			var rects: Array = app.screen.overlay_hit_rects + app.screen.hit_rects
			if not rects.is_empty(): return rects[rng.randi() % rects.size()].rect.get_center()
		if not list.is_empty(): return middle(list[rng.randi() % list.size()])
	return Vector2(rng.randf() * v.x, rng.randf() * v.y)

func note_place() -> void:
	var k: String = app.where
	if k == "numbers" and app.screen: k += "/" + app.screen.where
	elif k == "siren" and app.screen: k += "/" + str(app.screen.stage)
	elif k == "blocky" and app.screen: k += "/" + str(app.screen.view)
	been[k] = been.get(k, 0) + 1

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0]) if args.size() else 1
	seed(rng.seed)
	var steps := int(args[1]) if args.size() > 1 else 3000
	root.size = flat
	# The real app closes on a back swipe from home. Here it stays.
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1080, 2400)]
	for i in steps:
		note_place()
		# Loading takes real time, and this test runs faster than that
		var by := Time.get_ticks_msec() + 60000
		while app.where == "loading" and Time.get_ticks_msec() < by:
			if rng.randf() < 0.02: await tap(any_place())
			await process_frame
		check(app.where != "loading", "stuck on the loading card")
		var r := rng.randf()
		if r < 0.6: await tap(any_place(), 0)
		elif r < 0.8:
			var a := any_place()
			var b := any_place()
			down(a)
			for k in 8:
				move(a.lerp(b, (k + 1) / 8.0))
				await process_frame
			up(b)
		elif r < 0.87:
			var a := any_place()
			var b := any_place()
			down(a, 0)
			down(b, 1)
			for k in 6:
				move(a + Vector2(k * 6, 0), 0)
				move(b - Vector2(k * 6, 0), 1)
				await process_frame
			up(b, 1)
			up(a, 0)
		elif r < 0.9:
			if app.where != "hub": root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		elif r < 0.92:
			root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			await process_frame
			root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		elif r < 0.93: root.size = sizes[rng.randi() % sizes.size()]
		elif r < 0.945 and app.where != "loading" : app.open("menu")
		elif r < 0.955 and app.where in ["hub", "shop", "book", "books", "prize"]: app.open(["shop", "book", "books", "prize", "town", "make", "things", "bounce", "tour", "arcade", "maze"][rng.randi() % 11])
		elif r < 0.965 and app.where == "hub": app.play(["numbers", "blocky", "siren", "pocket", "alchemy"][rng.randi() % 5])
		elif r < 0.985 and app.where == "numbers":
			var names: Array = app.screen.SCREENS.keys()
			var go: String = names[rng.randi() % names.size()]
			var mode: String = {puzzle = "puz", times = "times", frac = "frac", meas = "meas"}.get(go, ["num", "clock", "big"][rng.randi() % 3])
			if go == "act":
				var one: Array = [["count", 1], ["count", 7], ["count", 13], ["count", 19], ["count", 25], ["count", 31], ["lab", 1], ["lab", 7], ["lab", 13], ["lab", 19], ["spot", 1], ["spot", 7], ["spot", 13], ["clock", 25], ["meas", 37], ["meas", 43], ["story", 7], ["thou", 13], ["meas", 31], ["story", 1], ["thou", 1], ["thou", 7], ["meas", 25], ["lab", 25], ["lab", 31], ["thou", 19], ["spot", 19], ["spot", 25], ["abc", 1], ["abc", 7], ["ear", 1], ["ear", 7], ["ear", 13], ["word", 1], ["word", 7], ["word", 13], ["word", 19], ["tale", 1], ["tale", 7], ["tale", 13], ["tale", 19]][rng.randi() % 41]
				app.screen.open("act", {mode = one[0], level = one[1] + rng.randi() % 6})
			else: app.screen.open(go, {mode = mode, level = rng.randi_range(1, 24)} if go in ["run", "puzzle", "times", "frac", "meas", "battle"] else {mode = mode} if go == "map" else {})
		else: await frames(rng.randi_range(1, 40))
		check(app.where in ["intro", "hub", "shop", "book", "books", "prize", "players", "welcome", "town", "room", "fair", "work", "music", "color", "make", "things", "bounce", "tour", "arcade", "maze", "snow", "pocket", "alchemy", "loading", "numbers", "blocky", "siren"], "somewhere unknown: " + app.where)
	for i in 600:
		if app.where != "loading": break
		await process_frame
	app.after = ""
	app.open("menu")
	await frames(30)
	if app.where == "arcade":
		# Out of a cabinet the way home goes past the other cabinets
		app.open("menu")
		await frames(30)
	check(app.where == "hub", "can always get home, now " + app.where)
	check(root.get_node("Sound").missing.is_empty(), "silent lines: %s" % [root.get_node("Sound").missing])
	check(save.wallet() >= 0, "stars never go below zero")
	var places := been.keys()
	places.sort()
	print("been to ", places.size(), ": ", places)
	print("nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " orphans ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), " memory ", int(OS.get_static_memory_usage() / 1048576.0), " MB")
	if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > 0:
		var left := {}
		for id in Node.get_orphan_node_ids():
			var n = instance_from_id(id)
			var k: String = "%s %s %s %s" % [n.get_class(), n.get("icon_name"), n.get("label"), n.get("size")]
			left[k] = left.get(k, 0) + 1
		check(false, "left behind: %s" % left)
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 100))
