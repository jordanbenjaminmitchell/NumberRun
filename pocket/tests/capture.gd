extends SceneTree
## Renders real frames of the game for visual QA (run WITHOUT --headless):
## Godot --path . --script res://pocket/tests/capture.gd -- <scenario> <out.png>

var game: Node


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var scenario := args[0] if args.size() > 0 else "aim"
	var out := args[1] if args.size() > 1 else "res://pocket/tests/shot.png"
	game = load("res://pocket/main.tscn").instantiate()
	# Phone-like captures: PS_PHONE=1 uses touch UI and larger text, PS_HOLE sets the camera cutout.
	if OS.get_environment("PS_PHONE") == "1":
		game.settings.touch_mode = true
		game.settings.large_text = true
	if OS.get_environment("PS_HOLE") != "":
		game.debug_hole = float(OS.get_environment("PS_HOLE"))
	if OS.get_environment("PS_PAD") != "":
		game.debug_pad = float(OS.get_environment("PS_PAD"))   # e.g. 0.06 for a 6% bottom margin
	root.add_child(game)
	if OS.get_environment("PS_LAYOUT") == "wide":
		game.settings.screen_layout = 1
		game._apply_settings()
	await _frames(5)
	match scenario:
		"title":
			await _frames(200)
		"coach":
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
			game._new_run()
			await _frames(140)
		"glows":
			# Every kind of ball effect at once: Imbue glows with their particles, and a Void ball.
			game._new_run()
			game.run.remove_ball(15)
			game.run.add_special("void")
			game.run.imbues = {1: "frosted", 2: "ember", 3: "starry", 4: "charged", 5: "gold", 6: "magnetic", 7: "prismatic", 9: "twin", 10: "vein", 11: "heavy", 12: "hollow"}
			game._setup_table()
			game._enter_aim()
			var k := 0
			for i in game.sim.count():
				if game.sim.num[i] != 0:
					game.sim.pos[i] = Vector2(170 + (k % 6) * 150, 140 + int(k / 6) * 160)
					game.view.ball_nodes[i].position = game.sim.pos[i]
					k += 1
			game.view.refresh_glows(game.sim, game.run.imbues)
			await _frames(90)
		"equation":
			# A big sink mid-count: value, Perk bonuses, Imbue, Chain and Heat, crackling.
			game._new_run()
			game.run.perks.assign(["solids", "odd", "corner", "hothand", "lowball"])
			game.run.imbues = {3: "jinxed"}
			game.run.heat = 4
			game._setup_table()
			game._enter_aim()
			game._refresh_hud()
			await _frames(5)
			var ctx: Dictionary = game._shot_ctx()
			ctx["events"] = [{"type": "ball", "a": 0, "b": 3}, {"type": "pocket", "a": 3, "pocket": 0, "rails": 0, "at": Vector2.ZERO}]
			var res: Dictionary = Scorer.score(ctx)
			game._apply_tally_line(res.lines[0], 1)
			await _frames(int(OS.get_environment("PS_EQ_FRAMES")) if OS.get_environment("PS_EQ_FRAMES") != "" else 75)
		"board":
			# Any board as the first table: PS_BOARD=hypotenuse and so on.
			game._new_run()
			game.run.plan[0] = game.run._table_entry(OS.get_environment("PS_BOARD"), 50)
			game.run.begin_table()   # starts the board's Sharks, cells and other moving parts
			game._setup_table()
			game._enter_aim()
			await _frames(40)
		"settings":
			game._show_settings(game._show_title)
			await _frames(4)
		"info":
			game._new_run()
			game.run.perks.assign(["golden", "bank", "catalyst", "heat", "streak"])
			game.run.imbues = {3: "vein", 11: "glass"}
			game.run.catalyst = 2.5
			game.run.table_index = 3
			await _frames(3)
			game._show_run_info()
			await _frames(4)
		"elements":
			game._new_run()
			game.run.perks.assign(["golden", "bank", "catalyst", "heat", "streak", "ricochet"])
			game.run.table_index = 4
			game.run.begin_table()
			game.run.element_mix = ["fire"]
			game.run.heat = 3
			game._setup_table()
			game._enter_aim()
			await _frames(70)
		"stripes":
			game._new_run()
			game.run.table_index = 7
			game.run.begin_table()
			game._setup_table()
			game._enter_aim()
			await _frames(40)
		"credits":
			game._show_credits()
			await _frames(4)
		"twopockets":
			game._new_run()
			game.run.plan[0].anomaly = "onepocket"
			game.run.begin_table()
			game._setup_table()
			game._enter_aim()
			await _frames(110)
		"icons":
			var bg := ColorRect.new()
			bg.color = Color(0.1, 0.1, 0.12)
			bg.position = Vector2.ZERO
			bg.size = Vector2(1600, 900)
			game.root.add_child(bg)
			var ids: Array = Catalog.PERKS.keys()
			for i in ids.size():
				var ic := IconArt.new().setup(ids[i], game.F_SEMI, 118)
				ic.position = Vector2(8 + (i % 12) * 132, 8 + int(i / 12) * 150)
				ic.size = Vector2(118, 118)
				game.root.add_child(ic)
			await _frames(4)
		"collection":
			if OS.get_environment("PS_TAB") != "":
				game.screens.tab = OS.get_environment("PS_TAB")   # Elements, Items, Balls, Isotopes, Cues or Tables
			game.screens.show_collection()
			await _frames(4)
		"records":
			for i in 6:
				var r := RunState.new()
				r.start(100 + i, Catalog.CUES.keys()[i % 5])
				r.tables_cleared = 2 + i
				r.total_score = 900 * (i + 1)
				r.best_shot = 150 * (i + 1)
				r.total_pots = 12 * (i + 1)
				r.best_heat = 2 + i
				r.perks.assign(["golden", "bank", "rhythm"].slice(0, 1 + i % 3))
				r.record_id = "t%d" % i
				if i == 3:
					r.daily_key = "20261108"
				game.records.record(r, i == 5)
			game.screens.show_records()
			await _frames(4)
		"lab":
			game._new_run()
			game.run.plan[0].lab = args[2]
			if args[3] != "-":
				game.run.plan[0].anomaly = args[3]
			game.run.begin_table()
			game._setup_table()
			game._enter_aim()
			args.resize(2)
			await _frames(120)
		"help":
			game._show_help()
			await _frames(4)
		"over":
			game._new_run()
			game.run.tables_cleared = 3
			game.run.best_shot = 412
			game._show_game_over()
			await _frames(4)
		"cues":
			game._show_cue_select()
			await _frames(4)
		"pot", "potfx", "forecast":
			game._new_run()
			game.run.perks.append_array(["bank", "lens"])
			game.run.heat = 2
			var s: PoolSim = game.sim
			s.strike((Rack.FOOT - s.pos[0]).normalized(), 2250.0, 0.0, 0.0)
			s.settle()
			game.is_break = false
			game.view.update_balls(s)
			var c := AutoPlayer.candidates(s, game.run)
			if c.size() > 0:
				game.aim_dir = c[0].dir
			game.fine_aim = true
			game.guide_dirty = true
			game.power = 0.6
			game._refresh_hud()
			await _frames(6)
			if scenario == "forecast":
				game.settings.guide_lines = 1
				game.guide_dirty = true
				await _frames(40)
			if scenario == "potfx":
				game._shoot(0.6)
				await _frames(75)
		"balltip", "racktip":
			# The ball pop-up: an Isotope ball on the table, or a ball in the rack on the left.
			game._new_run()
			await _frames(3)
			game.run.imbues[3] = "ember"
			game.run.imbues[5] = "recurring"
			game.run.add_special("gold")
			game.run.ball_bonus[3] = 8
			game._refresh_hud()
			var tn := 3
			var at: Vector2 = game.view.base_position + game.sim.pos[game.sim.index_of(tn)] * game.TABLE_SCALE
			if scenario == "racktip":
				tn = 5
				at = game.tray.global_position + game.tray._spot(game.tray.balls.find(5))
			var tip: Dictionary = game._ball_tip(tn)
			game.term_tip.show_ball(tip.title, tip.points, tip.points_color, tip.text, tip.adds, at, 99.0)
			await _frames(6)
		"values":
			game._new_run()
			await _frames(5)
			game._toggle_ball_values()
			await _frames(6)
		"cuetip":
			game._show_cue_select()
			await _frames(4)
			var chips: Array = game.overlay.find_children("*", "PanelContainer", true, false).filter(func(c): return c.mouse_default_cursor_shape == Control.CURSOR_HELP)
			game._show_card_tip("imbue", "ember", 1, chips[1])
			await _frames(6)
		"aim", "cut", "roll", "tally", "shop":
			game._new_run()
			await _frames(3)
			if scenario != "aim":
				game.run.perks.append_array(["bank", "prime", "lens"])
				game.run.money = 23
				game._refresh_hud()
				# Set up a cut shot on a ball near the cue.
				var s: PoolSim = game.sim
				s.pos[0] = Vector2(420, 330)
				game.view.update_balls(s)
				var obj := s.index_of(1)
				var pocket: Vector2 = s.layout.pockets[2].pos
				var od := (pocket - s.pos[obj]).normalized()
				var ghost := s.pos[obj] - od * TableLayout.R * 2.0
				game.aim_dir = (ghost - s.pos[0]).normalized()
				game.is_break = false
				game.fine_aim = true
				game.guide_dirty = true
			await _frames(4)
			if scenario == "roll" or scenario == "tally":
				game._shoot(0.75)
				await _frames(8 if scenario == "roll" else 160)
			if scenario == "shop":
				game.run.payout()
				game._show_shop([["Table cleared", 4], ["Overkill: 30% over target", 3]])
				game.run.shop[0] = {"type": "perk", "id": "ricochet", "cost": 6, "sold": false}
				game.run.shop[1] = {"type": "perk", "id": "geometry", "cost": 8, "sold": false}
				game._refresh_shop()
				await _frames(4)
	await _frames(3)
	var img := root.get_viewport().get_texture().get_image()
	if args.size() > 5:
		img = img.get_region(Rect2i(int(args[2]), int(args[3]), int(args[4]), int(args[5])))
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(out)
	print("CAPTURED ", out, " ", img.get_size())
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
