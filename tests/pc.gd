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
func until(app, where: String) -> bool:
	var by := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < by:
		if app.where == where and app.screen is Node: return true
		await process_frame
	return false
func run() -> void:
	root.size = Vector2i(1920, 1080)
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
	print("%d checks, %d wrong" % [checks, wrong]); quit(1 if wrong else 0)
