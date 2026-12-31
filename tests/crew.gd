extends SceneTree
## Blocky Blaster for a small child: pictures on every sticker, boards that grow, friends who help, and no dead end.
var checks := 0
var wrong := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		wrong += 1
		if wrong < 30: print("FAIL ", what)
func frames(n: int) -> void:
	for i in n: await process_frame
func _initialize() -> void: run.call_deferred()

func run() -> void:
	# ---- every sticker has a picture, a short sentence and its own recording
	var ids := CardCatalog.get_verified_ids()
	for id in ids:
		var c := CardCatalog.get_card(id)
		check(StickerPic.has(id), "%s has a picture" % c.name)
		check(StickerPic.say(id).length() <= 72 and StickerPic.say(id).ends_with(".") or StickerPic.say(id).ends_with("?") , "%s: short words" % c.name)
		for w in ["Ruby", "Topaz", "Emerald", "Sapphire", "Monochrome", "queue", "gem"]: check(not w in String(c.desc).replace("gems", "") and not w in StickerPic.say(id), "%s says %s" % [c.name, w])
		check(ResourceLoader.exists("res://blocky/voice/card_%d.mp3" % id), "%s is read aloud" % c.name)
		check(int(c.icon) >= 0 and int(c.icon) <= 36, "%s has an icon" % c.name)
		for side in ["when", "then"]:
			for tok in StickerPic.pics()[str(id)][side]: check(String(tok)[0] in "=|#~%spnc", "%s: %s can be drawn" % [c.name, tok])
	# A sticker that brings a special block shows that very block
	var brings := {0: 1, 13: 3, 15: 24, 18: 6, 39: 15, 43: 25, 44: 29, 45: 27, 47: 8, 89: 17, 129: 10}
	for id in brings:
		check(("s%d" % brings[id]) in StickerPic.pics()[str(id)].then, "%s shows what it brings" % CardCatalog.get_card(id).name)
	var deal := {48: 0, 49: 1, 50: 2, 51: 3, 52: 4, 53: 5, 54: 6, 55: 8, 56: 7, 57: 9, 58: 10, 59: 11, 63: 15, 65: 16, 67: 17, 69: 29, 73: 25, 75: 24, 77: 28}
	for id in deal:
		var seen := {}
		for n in 40:
			var g := {tray = [[{x = 0, y = 0, c = 0, s = -1, h = 0}, {x = 1, y = 0, c = 0, s = -1, h = 0}]], r = n * 991 + 1, board = 0, b = [], build = [id]}
			CardEffects.emit(g, "deal")
			for a in g.tray[0]: seen[a.s] = true
		check(seen.has(deal[id]) and int(CardCatalog.get_card(id).icon) == deal[id], "%s puts its own block on the pieces, %s" % [CardCatalog.get_card(id).name, seen.keys()])

	# ---- every special block explains itself too
	for sp in CardCatalog.SPECIAL_NAMES.size():
		var p: Dictionary = StickerPic.pics()["b%d" % sp]
		check(p.when == ["~(%d)" % sp] and p.then.size() > 0 and String(p.say).length() <= 72, "%s has a picture" % CardCatalog.SPECIAL_NAMES[sp])
		check(ResourceLoader.exists("res://blocky/voice/card_b%d.mp3" % sp), "%s is read aloud" % CardCatalog.SPECIAL_NAMES[sp])

	# ---- the boards of Kids Adventure
	var last_squares := 0.0
	for lv in range(1, 11):
		var squares := 0.0
		for n in 12:
			var g := StageGen.initial_state({mode = 0, level = lv, seed = "K%d" % n, pilot = n % 6, build = []})
			var geo := BoardGeo.get_board(g.board)
			squares += geo.active.size() / 12.0
			if lv <= 5: check(geo.size <= 9, "level %d has big squares" % lv)
			if lv == 1: check(g.star_tiles.is_empty() and g.warp_pads.is_empty() and g.vault_tiles.is_empty() and g.event == "" and g.layers == 1, "the first board has nothing extra")
			if lv == 1: check(g.tray.all(func(p): return p.all(func(a): return a.h == 0)), "no triangles on the first board")
			if lv < 8: check(g.layers == 1, "level %d is one box" % lv)
			check(ResourceLoader.exists("res://blocky/assets/art/baked/grid_%d.png" % g.board), "board %d has a floor" % g.board)
			check(GameEngine.has_any_layer_fit(g) != null, "something fits at the start")
			if lv == 1:   # the first piece of three fills the first line
				var m = GameEngine.best_move(g, 2)
				GameEngine.apply_move(g, m[0], m[1], m[2])
				check(g.lines >= 1, "the first line can be filled with the first piece")
		check(lv == 8 or squares > last_squares * 0.7, "level %d does not get a lot smaller, %s after %s" % [lv, squares, last_squares])
		if lv != 8: last_squares = squares  # three boxes on top of each other count for more

	# ---- a full box is never the end, for every friend
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	var save = root.get_node("Save")
	save.enlist(save.who, 1, "Liam")
	app.play("blocky")
	var by := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < by:
		if app.where == "blocky" and app.screen is Control and "save_data" in app.screen: break
		await process_frame
	var m = app.screen
	for pilot in 6:
		for calm in [false, true]:
			m.save_data.settings.reduced_motion = calm
			m.start_run(0, pilot)
			m.view = "play"
			var geo := BoardGeo.get_board(m.g.board)
			# All full, except for one square, and only big pieces to place
			for i in geo.active: m.g.b[i] = GameEngine.tile_fixed((i * 7) % 4, -1)
			m.g.b[geo.active[-1]] = null
			m.g.b[geo.active[0]] = null
			var big := []
			for a in [[0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [2, 1]]: big.append({x = a[0], y = a[1], c = 1, s = -1, h = 0})
			m.g.tray = [big.duplicate(true), big.duplicate(true), big.duplicate(true)]
			check(GameEngine.has_any_layer_fit(m.g) == null, "the box is full")
			m._check_stage_end()
			check(m.view == "play" and not m.act.is_empty(), "pilot %d comes to help" % pilot)
			m._on_pointer_down(Vector2(300, 900))
			check(m.dragging_slot == -1, "nothing can be moved meanwhile")
			await frames(4 if calm else 190)
			check(m.act.is_empty(), "pilot %d is done" % pilot)
			check(GameEngine.has_any_layer_fit(m.g) != null, "after pilot %d something fits" % pilot)
			check(m.view == "play" and int(m.g.help) == 0, "and the game goes on")
	m.save_data.settings.reduced_motion = false

	# ---- three lines light him up, and a tap calls him
	m.start_run(0, 0)
	m.g.help = 3
	check(m.help_ready(), "ready after three lines")
	var before: int = GameEngine.occupied(m.g).size()
	m._run_action("crew_help", null)
	check(not m.act.is_empty(), "a tap calls him")
	# Closed in the middle of it, and opened again
	await frames(60)
	m._write_save()
	m.view = "home"
	await frames(2)
	check(m.act.is_empty() and GameEngine.occupied(m.g).size() < before, "he finishes when the game is left")
	m._run_action("continue_run", null)
	check(m.view == "play" and GameEngine.has_any_layer_fit(m.g) != null, "and it goes on later")
	# The other games keep their rules
	m.start_run(1, 0)
	m.g.help = 3
	check(not m.help_ready(), "no help in Score Attack")
	for i in BoardGeo.get_board(m.g.board).active: m.g.b[i] = GameEngine.tile_fixed(i % 4, -1)
	m._check_stage_end()
	check(m.view == "fail", "a full box still ends Score Attack")

	# ---- touching a bomb tells what it does
	m.start_run(0, 0)
	m.sticky_tooltip = {}
	m._say_tip({title = "Bomb Block"})
	check(m.card_voice != null and m.card_voice.stream.resource_path.ends_with("card_b0.mp3"), "the bomb speaks")

	# ---- choosing a sticker: the first tap reads, the second one takes
	m.start_run(0, 0)
	m.g.score = m.g.target
	m.g.lines = m.g.line_goal
	check(StageGen.stars(m.g) == 2, "two stars")
	m._check_stage_end()
	check(m.view == "reward" and m.last_stars == 2, "two stars on the page")
	var one: int = m.g.options[0]
	check(m.g.options.all(func(x): return StickerPic.tier(x) == 0), "easy stickers first")
	m._run_action("look_reward", m.g.options[1])
	m._run_action("look_reward", one)
	check(m.view == "reward" and m.picked == one, "looking takes nothing")
	await frames(40)
	check(app.note != null, "the way to the next stop shows")
	m._run_action("look_reward", one)
	check(m.view == "play" and one in m.run.build and int(m.run.level) == 2, "the second tap takes it")
	check(app.note == null, "and makes room for the pieces")
	m.g.score = 0
	m.g.lines = m.g.line_goal
	m._check_stage_end()
	check(m.view == "reward" and m.last_stars == 1, "lines alone win, with one star")
	print("%d checks, %d wrong" % [checks, wrong])
	quit(1 if wrong else 0)
