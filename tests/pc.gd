extends SceneTree
## The Windows version: Esc goes back, F11 changes the window, and the upright games are a page in the middle.
## Run with FAM_PC=1, so that it works on any computer.
var checks := 0
var wrong := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok: wrong += 1; print("FAIL ", what)
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = down
		root.push_input(e)
	await frames(3)
## Holds a key the way a hand does.
func hold(k: Key, n: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events()
		if down: for i in n: await process_frame
	await frames(2)
func click(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(e); Input.flush_buffered_events()
		await frames(20 if down else 2)
func until(app, where: String) -> bool:
	var by := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < by:
		if app.where == where and app.screen is Node: return true
		await process_frame
	return false
func run() -> void:
	root.size = Vector2i(1920, 1080)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	var save = root.get_node("Save")
	save.enlist(save.who, 1, "Liam")
	save.cfg.set_value("first", "on", false)
	for name in ["town", "shop", "books", "make", "things", "bounce", "music", "color"]:
		app.open("menu"); await frames(6)
		app.open(name); await frames(20)
		check(app.where == name, "%s opens" % name)
		if name == "bounce": check(root.content_scale_size == app.PAGE and root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "Moon Bounce is a page in the middle")
		for i in 3:
			if app.where != "hub": await key(KEY_ESCAPE); await frames(20)
		check(app.where == "hub", "Esc leaves %s, now %s" % [name, app.where])
		check(root.content_scale_size == app.WIDE, "the home screen is wide again")
	for game in ["blocky", "numbers", "siren"]:
		app.play(game)
		check(await until(app, game), "%s opens" % game)
		await frames(30)
		if game == "blocky":
			check(root.content_scale_size == app.PAGE, "Blocky is a page in the middle")
			app.screen.start_run(0, 0); app.screen.view = "play"
			await key(KEY_ESCAPE)
			check(app.screen.view == "pause", "Esc pauses Blocky")
			await key(KEY_ESCAPE)
			check(app.screen.view == "play", "and goes on")
			await key(KEY_ESCAPE)
			app.screen._run_action("home", null); await frames(4)
		for i in 5:
			if app.where != "hub": await key(KEY_ESCAPE); await frames(30)
		check(app.where == "hub", "Esc leaves %s" % game)
	await by_keys(app, save)
	print("%d checks, %d wrong" % [checks, wrong]); quit(1 if wrong else 0)

## Every game that moves, with the keyboard only.
func by_keys(app, save) -> void:
	# A new layout never happens while the window is still changing
	app.open("bounce"); await frames(6)
	for z in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(700, 900), Vector2i(1920, 1080)]:
		root.size = z; await frames(4)
		var flat: bool = z.x * 4 > z.y * 3
		check(root.content_scale_size == (app.PAGE if flat else app.TALL), "%s: the right page" % z)
		check(app.screen.size.y > app.screen.size.x * 1.2, "%s: it stands upright, %s" % [z, app.screen.size])
	var b = app.screen
	for q in [[KEY_LEFT, -1], [KEY_A, -1], [KEY_RIGHT, 1], [KEY_D, 1]]:
		b.start(0); b.pos.x = b.size.x / 2
		await hold(q[0], 12)
		check(signf(b.pos.x - b.size.x / 2) == q[1], "Moon Bounce: %s steers" % OS.get_keycode_string(q[0]))
		check(b.keys == 0, "and letting go stops")
	app.open("town"); await frames(20)
	var town = app.screen
	for q in [[KEY_RIGHT, 1], [KEY_LEFT, -1], [KEY_D, 1], [KEY_A, -1]]:
		var x: float = town.kids[town.lead].x
		await hold(q[0], 30)
		check(signf(town.kids[town.lead].x - x) == q[1] and absf(town.kids[town.lead].x - x) > 60, "Our Town: %s walks" % OS.get_keycode_string(q[0]))
	town.kids[town.lead].x = town.lot_x(0); town.kids[town.lead].to = town.lot_x(0)
	await hold(KEY_SPACE, 2)
	check(town.state == "pick" or town.kids[town.lead].hop > 0, "Our Town: the space bar plays, " + town.state)
	# Munch Maze by keys
	app.open("maze"); await frames(6)
	var mz = app.screen
	await key(KEY_SPACE)
	check(mz.state == "play", "the space bar starts the maze")
	for q in [[KEY_LEFT, Vector2i.LEFT], [KEY_D, Vector2i.RIGHT], [KEY_UP, Vector2i.UP], [KEY_S, Vector2i.DOWN]]:
		mz.put_all(); mz.foes.clear(); mz.state = "play"
		mz.me.at = Vector2i(9, 5) if q[1].y == 0 else Vector2i(1, 5) if mz.can_go(Vector2i(1, 4)) and mz.can_go(Vector2i(1, 6)) else Vector2i(9, 5)
		await hold(q[0], 3)
		check(mz.want == q[1], "Munch Maze: %s, %s" % [OS.get_keycode_string(q[0]), mz.want])
	await key(KEY_ESCAPE); await frames(6)
	check(app.where == "hub", "Esc leaves the maze")
	# The first click after a new screen always counts, also when the last release was never heard
	app.open("menu"); await frames(20)
	app.stale = true
	for q in app.screen.get_children(): if q is Button and q.get_meta("read", "") == "Play":
		await click(root.get_final_transform() * q.get_global_rect().get_center())
		break
	check(app.where != "hub", "the first click counts, now " + app.where)
	await until(app, "numbers")
	app.open("menu"); await frames(6)
	app.play("siren"); check(await until(app, "siren"), "Siren City"); await frames(30)
	var g = app.screen
	for m in [[2, "fire_truck"], [4, g.gm.get_boat_vehicles()[0]], [7, g.gm.get_space_vehicles()[0]], [8, g.gm.get_dino_vehicles()[0]]]:
		g.garage(m[0]); await frames(8)
		g.pick(m[1]); await frames(20)
		check(g.stage == "drive", "mode %d drives" % m[0])
		check(not g.car.mouse_drive and not g.car.twin_stick, "the keys drive")
		for q in [[KEY_RIGHT, Vector3.RIGHT], [KEY_A, Vector3.LEFT], [KEY_UP, Vector3.FORWARD], [KEY_S, Vector3.BACK]]:
			var from: Vector3 = g.car.position
			await hold(q[0], 40)
			check((g.car.position - from).dot(q[1]) > 0.8, "mode %d: %s drives, %s" % [m[0], OS.get_keycode_string(q[0]), g.car.position - from])
		for i in 60: await process_frame
		var still: Vector3 = g.car.position
		await click(Vector2(1400, 600))
		check(g.car.position.distance_to(still) < 0.3, "mode %d: a click does not drive" % m[0])
		check(g.idle_t >= g.DRIVE_HINT_WAIT or g.car.velocity.length() > 0.4, "and it shows the keys")
		var was: bool = g.car.siren_active
		await hold(KEY_Q, 2)
		check(g.car.siren_active != was, "Q is the siren")
		if m[0] == 7:
			await hold(KEY_SPACE, 2)
			check(g.car.jumping > 0.1 and g.car.siren_active != was, "the space bar is the big button, not the siren")
		await key(KEY_ESCAPE); await frames(8)
		check(g.stage == "garage", "mode %d: Esc goes to the garage, now %s" % [m[0], g.stage])
	# The mouse can drive too, for whoever turns it on
	g.gm.profile.mouse = true
	g.garage(2); await frames(8); g.pick("fire_truck"); await frames(20)
	check(g.car.mouse_drive, "keys and mouse")
	var at: Vector3 = g.car.position
	await click(Vector2(1500, 540)); 
	check(g.car.position.distance_to(at) > 0.5, "now a click drives, %s" % g.car.position.distance_to(at))
	g.gm.profile.mouse = false
	# The snowball fight with the keys
	g.go_to_snow(); await frames(8)
	check(g.stage == "snow", "the snowball fight opens")
	for q in [[KEY_LEFT, -1], [KEY_D, 1]]:
		var mx: float = g.snow_job.me.x
		g.snow_job.me.lucky = 9.0
		await hold(q[0], 25)
		check(signf(g.snow_job.me.x - mx) == q[1], "%s runs" % OS.get_keycode_string(q[0]))
	await hold(KEY_SPACE, 2); await frames(40)
	check(g.snow_job.hits > 0, "the space bar throws, and hits")
	await key(KEY_ESCAPE); await frames(6)
	check(g.stage == "drive", "Esc goes back to town")
	g.open_swap(); await frames(5); await key(KEY_ESCAPE); await frames(5)
	check(g.stage == "drive" and g.car.enabled, "Esc closes the swap list")
	g.garage(5); await frames(10)
	var tx: float = g.train_x
	await hold(KEY_LEFT, 60)
	check(g.stage == "train" and g.train_x < tx, "the train goes left, %s to %s" % [tx, g.train_x])
	await key(KEY_ESCAPE); await frames(8)
	check(g.stage == "garage", "Esc leaves the train")
	g.settings(); await frames(8)
	check(g.ui.get_children().any(func(q): return q is Button and q.get_meta("read", "") == "Keys"), "the setting is there")
	for q in ["sc_go_pc", "sc_sail_pc", "fl_siren_pc", "fl_town_pc", "fl_run_pc", "ht_s_mouse"]: check(ResourceLoader.exists("res://voice/%s.mp3" % q), "words: " + q)
