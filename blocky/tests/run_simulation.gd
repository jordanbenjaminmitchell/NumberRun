extends SceneTree

var failures: Array[String] = []
var checks_passed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		checks_passed += 1
	else:
		failures.append(msg)
		push_error("SIM FAIL: " + msg)

func _assert_grid_invariants(g: Dictionary, ctx: String) -> void:
	var geo: BoardGeo = BoardGeo.get_board(int(g["board"]))
	var grid: Array = g["b"]
	if grid.size() != geo.size * geo.size:
		_check(false, "%s: grid size mismatch %d != %d" % [ctx, grid.size(), geo.size * geo.size])
		return
	if int(g["score"]) < 0:
		_check(false, "%s: negative score %d" % [ctx, int(g["score"])])
	if int(g["layers"]) < 1 or int(g["layers"]) > 3:
		_check(false, "%s: invalid layers count %d (must be 1..3)" % [ctx, int(g["layers"])])
	for i in range(grid.size()):
		if grid[i] != null and geo.mask[i] == 0:
			_check(false, "%s: tile placed outside active mask at idx %d (board %s)" % [ctx, i, geo.name])
			return

func _initialize() -> void:
	print("=== BLOCKY BLASTER v6.5 GODOT 4.3 FULL AUDIT & SIMULATION ===")
	var t0 := Time.get_ticks_msec()

	_test_assets_fonts_and_scene()
	_test_main_progression_currency_and_save()
	_test_individual_card_behaviors()
	_test_boards_pieces_and_specials()
	_test_vfx_consistency_and_chains()
	_test_3layer_and_board_manip()
	_run_balance_simulations()

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("\n============================================================")
	print("SIMULATION COMPLETE in %.2fs" % elapsed)
	print("Unit, Progression & Invariant Checks Passed: %d" % checks_passed)
	print("Failures: %d" % failures.size())
	if failures.size() > 0:
		for f in failures:
			print("  [FAIL] " + f)
		quit(1)
	else:
		print("STATUS: ALL v6.5 AUDIT & VISUAL CONSISTENCY CHECKS PASSED (0 ERRORS)")
		quit(0)

func _test_assets_fonts_and_scene() -> void:
	print("\n[1/7] Bundled Fonts, PNG Craft Art & Scene Check...")
	CraftFonts.ensure_loaded()
	_check(CraftFonts.heading != null and CraftFonts.heading != ThemeDB.fallback_font, "Lilita One font loaded")
	_check(CraftFonts.button != null and CraftFonts.button != ThemeDB.fallback_font, "Fredoka SemiBold font loaded")
	_check(CraftFonts.body != null and CraftFonts.body != ThemeDB.fallback_font, "Nunito Sans font loaded")
	_check(CraftFonts.hand != null and CraftFonts.hand != ThemeDB.fallback_font, "Patrick Hand font loaded")

	CraftTextures.ensure_loaded()
	_check(CraftTextures.navy_paper != null, "navy_paper generated")
	_check(CraftTextures.kraft_cardboard != null, "kraft_cardboard generated")
	_check(CraftTextures.notebook_paper != null, "notebook_paper generated")
	CraftTextures.get_wood_variant(3, 0)
	_check(CraftTextures.wood_variants.size() == 4 and (CraftTextures.wood_variants[0] as Array).size() == 6, "6 wood variants per color (24 total)")
	_check(CraftTextures.art_logo != null, "logo_blocky_blaster.png loaded")
	_check(CraftTextures.art_saturn != null, "prop_saturn.png loaded")
	_check(CraftTextures.art_rocket != null, "prop_rocket.png loaded")
	_check(CraftTextures.art_pilots.size() == 6, "6 pilot PNG portraits loaded")
	for i in range(6):
		_check(CraftTextures.art_pilots[i] != null, "pilot_%d.png valid" % i)

func _test_main_progression_currency_and_save() -> void:
	print("[2/7] Main.gd Progression (Stage 10/5 Victory), Bottle Cap Reroll Persistence, Save/Resume & Retries...")
	var packed: PackedScene = load("res://blocky/scenes/Main.tscn")
	_check(packed != null, "Main.tscn loads")
	var m := packed.instantiate()
	root.add_child(m)

	# 1. Stage 10 Victory for Modes 0, 1, 2 and Stage 5 Victory for Mode 3
	for mode in [0, 1, 2, 3]:
		var max_s: int = m.max_stages_for_mode(mode)
		m.start_run(mode, 0)
		m.run["level"] = max_s
		m.g["score"] = int(m.g["target"]) + 100
		m.g["lines"] = m.g["line_goal"]
		m._check_stage_end()
		_check(m.view == "victory", "Mode %d reaches victory at stage %d (got view=%s)" % [mode, max_s, m.view])

	# 2. Victory Play Again starts a fresh run of the same mode & pilot (not home!)
	m._run_action("play_again", null)
	_check(m.view == "play" and int(m.run["level"]) == 1 and int(m.run["mode"]) == 3, "Victory Play Again restarts same mode at Stage 1")

	m.start_run(1,0)
	m.g.score = m.g.target*10
	m.g.lines = 1
	m._check_stage_end()
	_check(m.view=="play","A jackpot on one line cannot win")
	m.g.lines = m.g.line_goal
	m.g.score = m.g.target-1
	m._check_stage_end()
	_check(m.view=="play","Lines alone cannot win")
	# 3. Bottle Cap reroll persistence (2 -> 1 -> stays 1 after picking reward!)
	m.start_run(1, 0)
	_check(int(m.run["cash"]) == 2 and int(m.g["cash"]) == 2, "Score Attack starts with 2 Bottle Caps")
	m.g["score"] = int(m.g["target"]) + 10
	m.g["lines"] = m.g["line_goal"]
	m._check_stage_end()
	_check(m.view == "reward", "Stage 1 clear enters reward screen")
	var did_rr: bool = m.reroll_offers()
	_check(did_rr and int(m.run["cash"]) == 1 and int(m.g["cash"]) == 1, "Reroll spends 1 Bottle Cap (2 -> 1)")
	var opts: Array = m.g["options"]
	_check(opts.size() > 0, "Reward offers generated from verified pool")
	for oid in opts:
		_check(CardCatalog.is_verified(int(oid)), "Offered card %d is individually verified" % int(oid))
	m.pick_reward(int(opts[0]))
	_check(int(m.run["cash"]) == 1 and int(m.g["cash"]) == 1, "Spent Bottle Cap is NOT refunded after picking reward (stays 1)")

	# 4. Save & Resume active run
	m.g["score"] = 777
	m._write_save()
	_check(m.has_saved_run(), "Active run saved to disk")
	m.view = "home"
	m.g = {}
	_check(m.resume_saved_run() and m.view == "play" and int(m.g["score"]) == 777, "Resume restores exact saved run & score 777")

	# 5. Retry enforcement
	m.start_run(1, 0)
	_check(int(m.run["retries"]) == 2, "Score Attack starts with 2 retries")
	m._run_action("retry_stage", null)
	_check(int(m.run["retries"]) == 1, "Retry 1 decrements retries to 1")
	m._run_action("retry_stage", null)
	_check(int(m.run["retries"]) == 0, "Retry 2 decrements retries to 0")

	# 6. All 6 Pilot starting abilities
	for p_i in range(6):
		m.start_run(1, p_i)
		var expected_card := CardCatalog.find_card_id(String(CardCatalog.PILOTS[p_i]["card"]))
		_check((m.run["build"] as Array).has(expected_card), "Pilot %d starts with %s" % [p_i, String(CardCatalog.PILOTS[p_i]["card"])])
	m.start_run(1, 2) # Mako
	_check(int(m.g["charge"]) == 3, "Mako starts with 3/3 Rocket/UFO charge")
	m.start_run(1, 5) # Lizzy
	_check(int(m.run["cash"]) == 3, "Lizzy starts with 3 Bottle Caps")
	# Load from the JSON on disk instead of reusing the in-memory copy.
	m.start_run(1, 1)
	m.g["score"] = m.g["target"]
	m.g["lines"] = m.g["line_goal"]
	m._check_stage_end()
	m.reroll_offers()
	var before: String = JSON.stringify(m.g["options"])
	m.save_data["active_g"] = {}
	m._load_save()
	_check(m.resume_saved_run() and m.view == "reward", "Reload opens the reward screen")
	_check(int(m.run["cash"]) == 1 and JSON.stringify(m.g["options"]) == before, "Reload preserves reroll cost and exact offers")
	m.pick_reward(int(m.g["options"][0]))
	m.g["left"] = 0
	m._check_stage_end()
	m._load_save()
	_check(m.resume_saved_run() and m.view == "fail" and m.fail_reason == "Out of moves!", "Reload preserves failure and retry choice")
	m._run_action("retry_stage", null)
	m._run_action("pause", null)
	m._run_action("settings", null)
	m._run_action("settings_done", null)
	_check(m.view == "pause", "Settings returns to pause")
	m._run_action("resume", null)
	m.run["level"] = 3
	m._start_stage()
	m._run_action("switch_layer", 1)
	m._load_save()
	m.resume_saved_run()
	_check(int(m.g["layer"]) == 1 and is_same(m.g["b"], m.g["layer_boards"][1]), "Restored active board shares layer storage")
	_check(m._book_ids().size() == CardCatalog.get_verified_ids().size(), "New sticker books count active rewards")
	m.queue_free()

func _test_individual_card_behaviors() -> void:
	print("[3/7] Verifying Individual Advertised Card Behaviors (Wild Spark, Rocket Fuel, Dual Harmony, City Lights, Gold Insurance, Shape Shifter, Star Split, Ruby Shield + all 96 active)...")
	# 1. Wild Spark: starts with 2 charges & converts ~20% plain blocks into specials
	var g_ws := StageGen.initial_state({"mode": 1, "level": 2, "seed": "WS", "pilot": 0, "build": [CardCatalog.find_card_id("Wild Spark")]}, 0)
	_check(int(g_ws["wild_sparks"]) == 2, "Wild Spark grants 2 starting charges")
	var changed := GameEngine.use_wild_spark(g_ws)
	_check(changed >= 1 and int(g_ws["wild_sparks"]) == 1, "use_wild_spark converts plain blocks to specials and consumes 1 charge")

	# 2. Rocket Fuel: fusing two triangles fires a rocket across that row
	var g_rf := StageGen.initial_state({"mode": 1, "level": 1, "seed": "RF", "pilot": 2, "build": [CardCatalog.find_card_id("Rocket Fuel")]}, 0)
	var geo := BoardGeo.get_board(int(g_rf["board"]))
	var idx := geo.center
	g_rf["b"][idx] = null
	g_rf["tray"][0] = [{"x": 0, "y": 0, "c": 0, "s": -1, "h": 1}]
	g_rf["tray"][1] = [{"x": 0, "y": 0, "c": 0, "s": -1, "h": 3}]
	GameEngine.apply_move(g_rf, 0, geo.gx(idx), geo.gy(idx))
	GameEngine.apply_move(g_rf, 1, geo.gx(idx), geo.gy(idx))
	_check(int(g_rf["rocket_row"]) == geo.gy(idx), "Rocket Fuel fires rocket across fused triangle's row")

	# 3. Dual Harmony: clearing a line with a Dual-Color fused triangle adds +300
	var g_dh := StageGen.initial_state({"mode": 1, "level": 1, "seed": "DH", "pilot": 0, "build": [CardCatalog.find_card_id("Dual Harmony")]}, 0)
	var e_dh := {"raw": 100.0, "has_dual": true, "freq": [2, 2, 2, 2], "distinct": 4, "top_color": 0, "l": PackedInt32Array(), "cm": 1.0, "factor": 1.0}
	CardEffects.emit(g_dh, "line", e_dh)
	_check(absf(float(e_dh["raw"]) - 400.0) < 0.01, "Dual Harmony adds exact +300 raw points on dual-color line")

	# 4. City Lights: after any line clear, paints outer-rim gems Topaz (c == 1)
	var g_cl := StageGen.initial_state({"mode": 1, "level": 1, "seed": "CL", "pilot": 0, "build": [CardCatalog.find_card_id("City Lights")]}, 0)
	var geo_cl := BoardGeo.get_board(int(g_cl["board"]))
	g_cl["b"][0] = GameEngine.tile_fixed(3, -1)
	g_cl["multi"] = 1
	CardEffects.emit(g_cl, "end", {})
	_check(int(g_cl["b"][0]["c"]) == 1, "City Lights paints outer-rim gem Topaz (c == 1)")

	# 5. Gold Insurance: triggering 3+ Gold gems in one move earns +1 Rescue
	var g_gi := StageGen.initial_state({"mode": 1, "level": 1, "seed": "GI", "pilot": 0, "build": [CardCatalog.find_card_id("Gold Insurance")]}, 0)
	g_gi["tally"] = {5: 3}
	CardEffects.emit(g_gi, "end", {})
	_check(int(g_gi["rescue"]) == 1, "Gold Insurance awards +1 Rescue on 3+ Gold triggers")

	# 6. Shape Shifter: unlocks Mirror and flips piece horizontally
	var g_ss := StageGen.initial_state({"mode": 1, "level": 1, "seed": "SS", "pilot": 3, "build": [CardCatalog.find_card_id("Shape Shifter")]}, 0)
	_check(bool(g_ss["can_mirror"]), "Shape Shifter unlocks Mirror button")
	_check(GameEngine.use_mirror_tray(g_ss, 0) and bool(g_ss["mirror_used"]), "use_mirror_tray flips piece once per tray")

	# 7. Ruby Shield: 5+ Ruby gems in a cleared line protects combo on next miss
	var g_rs := StageGen.initial_state({"mode": 1, "level": 1, "seed": "RS", "pilot": 0, "build": [CardCatalog.find_card_id("Ruby Shield")]}, 0)
	CardEffects.emit(g_rs, "line", {"freq": [5, 1, 1, 1], "raw": 100.0, "distinct": 4, "top_color": 0, "l": PackedInt32Array(), "cm": 1.0, "factor": 1.0})
	_check(bool(g_rs["shield_combo"]), "Ruby Shield activates combo shield on 5+ Ruby line")

	g_rs.combo = 2
	g_rs.b.fill(null)
	var dot := [{"x":0,"y":0,"c":1,"h":0,"s":-1}]
	g_rs.tray = [dot,dot,dot]
	GameEngine.apply_move(g_rs,0,0,0)
	_check(g_rs.combo == 2 and not g_rs.shield_combo,"Ruby Shield saves one miss")
	GameEngine.apply_move(g_rs,1,2,0)
	_check(g_rs.combo == 0,"The following miss resets the combo")

	# 8. Execute all 96 active cards across all event hooks
	var verified := CardCatalog.get_verified_ids()
	_check(verified.size() >= 80, "At least 80 individually verified stickers (got %d)" % verified.size())
	var events := ["start", "deal", "before", "place", "line", "end"]
	for i in range(0, verified.size(), 12):
		var sub := verified.slice(i, mini(verified.size(), i + 12))
		var g_v := StageGen.initial_state({"mode": 1, "level": 5, "seed": "V%d" % i, "pilot": i % 6, "build": sub}, 0)
		var g_geo := BoardGeo.get_board(int(g_v["board"]))
		for ev in events:
			CardEffects.emit(g_v, ev, {"l": g_geo.lines[0], "ln_idx": 0, "n": 4, "is_row": true, "freq": [2, 2, 2, 2], "distinct": 4, "top_color": 0, "top_count": 2, "raw": 100.0, "cm": 1.0, "factor": 1.0, "pos": [g_geo.center], "p": g_v["tray"][0], "x": 0, "y": 0, "w": 2, "h": 2})
		_assert_grid_invariants(g_v, "Verified batch %d" % i)

func _test_boards_pieces_and_specials() -> void:
	print("[4/7] 20 Shaped Boards, Pieces & All 33 Special Blocks Check...")
	var all := BoardGeo.get_all()
	_check(all.size() == 25, "25 shaped boards")
	var fx_all := BlockEffects.new()
	var rect_fn := func(x: int, y: int) -> Rect2:
		return Rect2(40.0 + float(x) * 48.0, 320.0 + float(y) * 48.0, 48.0, 48.0)
	for sp in range(33):
		var g := StageGen.initial_state({"mode": 1, "level": 5, "seed": "SP_%d" % sp, "pilot": 0, "build": []}, 0)
		var geo := BoardGeo.get_board(int(g["board"]))
		var c_idx := geo.center
		g["b"][c_idx] = GameEngine.tile_fixed(sp % 4, sp)
		for ni in geo.near[c_idx]:
			g["b"][ni] = GameEngine.tile_fixed((sp + 1) % 4, (sp + 1) % 33)
		if not geo.corners.is_empty():
			g["b"][geo.corners[0]] = GameEngine.tile_fixed(sp % 4, -1)
		g["fx_events"] = []
		g["fx_claimed"] = {}
		g["seen"] = {}
		g["queue"] = []
		g["queue_depth"] = {}
		g["cur_depth"] = 0
		GameEngine.trigger_special(g, c_idx, g["b"][c_idx])
		_check(not (g.get("fx_events", []) as Array).is_empty(), "Special %d emits structured fx_events" % sp)
		fx_all.clear_all()
		fx_all.consume_engine_events(g, geo, rect_fn, false)
		for _f in range(10):
			fx_all.update(0.1, g)
		_assert_grid_invariants(g, "Special %d" % sp)

func _test_vfx_consistency_and_chains() -> void:
	print("[5/7] Visual Consistency Pass (No Double-Break, Armored Ice-Only, Tile-Bound 1-Move Fire, 5-Stage Chain)...")
	var rect_fn := func(x: int, y: int) -> Rect2:
		return Rect2(40.0 + float(x) * 44.0, 320.0 + float(y) * 44.0, 44.0, 44.0)
	var geo0 := BoardGeo.get_board(0)
	var s := geo0.size # 10x10 Classic Orbit
	var make_clean_board := func(seed_s: String) -> Dictionary:
		var g := StageGen.initial_state({"mode": 1, "level": 1, "seed": seed_s, "pilot": 0, "build": []}, 0)
		g["board"] = 0
		var nb: Array = []
		nb.resize(s * s)
		nb.fill(null)
		g["b"] = nb
		g["armor"] = {}
		g["star_tiles"] = []
		g["conduit_tiles"] = []
		g["vault_tiles"] = []
		g["warp_pads"] = []
		return g

	# 1. Single definitive destruction: Bomb inside cleared row + overlapping neighbor
	var g1: Dictionary = make_clean_board.call("VFX1")
	for x in range(1, s):
		g1["b"][x] = GameEngine.tile_fixed(x % 4, 0 if x == 2 else -1) # Bomb at (2, 0)
	g1["b"][1 * s + 2] = GameEngine.tile_fixed(1, -1) # Neighbor below bomb at (2, 1)
	g1["tray"] = [[{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null, null]
	GameEngine.apply_move(g1, 0, 0, 0)
	var claimed_counts := {}
	for ev in g1["fx_events"]:
		var cols: Dictionary = ev.get("colors", {})
		for k in cols.keys():
			var ci := int(k)
			claimed_counts[ci] = int(claimed_counts.get(ci, 0)) + 1
	var dup_claims := 0
	for k in claimed_counts.keys():
		if int(claimed_counts[k]) > 1:
			dup_claims += 1
	_check(dup_claims == 0, "Overlapping Row + Bomb claims every destroyed block at most once (dups=%d)" % dup_claims)
	var fx1 := BlockEffects.new()
	fx1.consume_engine_events(g1, geo0, rect_fn, false)
	var wood_chunks_1 := 0
	for ch in fx1.chunks:
		if String(ch.get("kind", "")) == "wood_chunk":
			wood_chunks_1 += 1
	# s=10 row blocks * 3 line chunks + 1 bomb-only neighbor * 4 bomb chunks = 34 (never double-broken!)
	var expected_wood_1 := s * 3 + 4
	_check(wood_chunks_1 == expected_wood_1, "Overlapping Row + Bomb produces exact single-break wood chunks (got %d, expected %d)" % [wood_chunks_1, expected_wood_1])

	# 1b. Two overlapping Bombs side-by-side sharing 6 cells
	var g1b: Dictionary = make_clean_board.call("VFX1B")
	for x in range(1, s):
		g1b["b"][x] = GameEngine.tile_fixed(x % 4, 0 if (x == 2 or x == 3) else -1)
	for x in range(1, 5):
		g1b["b"][1 * s + x] = GameEngine.tile_fixed(2, -1)
	g1b["tray"] = [[{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null, null]
	GameEngine.apply_move(g1b, 0, 0, 0)
	var seen_b := {}
	var dup_b := 0
	for ev in g1b["fx_events"]:
		for k in (ev.get("colors", {}) as Dictionary).keys():
			if seen_b.has(int(k)):
				dup_b += 1
			seen_b[int(k)] = true
	_check(dup_b == 0, "Two overlapping Bombs claim every destroyed block at most once (dups=%d)" % dup_b)

	# 2. Surviving armored/frozen block hit by Bomb ONLY cracks ice - ZERO wood breakage!
	var g2: Dictionary = make_clean_board.call("VFX2")
	for x in range(1, s):
		g2["b"][x] = GameEngine.tile_fixed(0, 0 if x == 2 else -1) # Bomb at (2, 0)
	var arm_idx := 1 * s + 2 # Directly below bomb
	g2["b"][arm_idx] = GameEngine.tile_fixed(3, -1)
	g2["armor"][arm_idx] = 1
	g2["tray"] = [[{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null, null]
	GameEngine.apply_move(g2, 0, 0, 0)
	_check(g2["b"][arm_idx] != null and int(g2["b"][arm_idx]["h"]) == 1 and not g2["armor"].has(arm_idx), "Armored block survives Bomb as half-block with armor removed")
	var arm_claimed_for_destroy := false
	var arm_ice_cracked := false
	for ev in g2["fx_events"]:
		if (ev.get("colors", {}) as Dictionary).has(arm_idx):
			arm_claimed_for_destroy = true
		if String(ev.get("kind", "")) == "ice_crack" and int(ev.get("cell", -1)) == arm_idx:
			arm_ice_cracked = true
	_check(not arm_claimed_for_destroy and arm_ice_cracked, "Surviving armored block emits ice_crack and is NEVER claimed for wooden shatter")
	var fx2 := BlockEffects.new()
	fx2.consume_engine_events(g2, geo0, rect_fn, false)
	var ice_shards_2 := 0
	var wood_chunks_2 := 0
	for ch in fx2.chunks:
		if String(ch.get("kind", "")) == "ice_shard":
			ice_shards_2 += 1
		elif String(ch.get("kind", "")) == "wood_chunk":
			wood_chunks_2 += 1
	_check(ice_shards_2 >= 6 and wood_chunks_2 == s * 3, "Armored hit spawns ice shards (%d) and 0 wood chunks for armored block (row wood=%d)" % [ice_shards_2, wood_chunks_2])

	# 3. Synchronized Fire (s=8) 1-move lifecycle: ignites -> pays +20 on next move -> extinguishes if untouched
	var g3: Dictionary = make_clean_board.call("VFX3")
	for x in range(1, s):
		g3["b"][x] = GameEngine.tile_fixed(1, 8 if x == 2 else -1) # Fire at (2, 0)
	var burn_clear_idx := 1 * s + 2 # (2, 1) will be cleared on next move
	var burn_stay_idx := 1 * s + 3  # (3, 1) will stay untouched and extinguish
	g3["b"][burn_clear_idx] = GameEngine.tile_fixed(0, -1)
	g3["b"][burn_stay_idx] = GameEngine.tile_fixed(2, -1)
	g3["tray"] = [[{"x": 0, "y": 0, "c": 1, "s": -1, "h": 0}], [{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null]
	GameEngine.apply_move(g3, 0, 0, 0)
	_check(bool(g3["b"][burn_clear_idx].get("burn", false)) and bool(g3["b"][burn_stay_idx].get("burn", false)), "Fire (s=8) sets tile-bound burn on surviving 3x3 neighbors")
	# Now complete column 2 on the next move (clears burn_clear_idx at (2,1), leaves burn_stay_idx at (3,1) untouched)
	for y in range(2, s):
		g3["b"][y * s + 2] = GameEngine.tile_fixed(0, -1)
	GameEngine.apply_move(g3, 1, 2, 0)
	var saw_fire_clear := false
	var saw_extinguish := false
	for ev in g3["fx_events"]:
		if String(ev.get("kind", "")) == "fire_clear" and int(ev.get("cell", -1)) == burn_clear_idx:
			saw_fire_clear = true
		if String(ev.get("kind", "")) == "extinguish" and int(ev.get("cell", -1)) == burn_stay_idx:
			saw_extinguish = true
	_check(saw_fire_clear, "Clearing burning block on next move fires fire_clear VFX & bonus")
	_check(saw_extinguish and g3["b"][burn_stay_idx] != null and not bool((g3["b"][burn_stay_idx] as Dictionary).get("burn", false)), "Uncleared burning block extinguishes cleanly at end of next move")

	# 4. Persistent burn follows exact block across Rotate 90°, Gravity, Solar Wind, and 3-Layer Deck switches
	var g4r: Dictionary = make_clean_board.call("VFX4R")
	g4r["manip"] = "rotate"
	g4r["manip_uses"] = 2
	var rot_src := 2 * s + 1 # (1, 2) -> rotates CW to (s - 1 - 2, 1) = (7, 1)
	g4r["b"][rot_src] = GameEngine.tile_fixed(0, -1)
	g4r["b"][rot_src]["burn"] = true
	g4r["b"][rot_src]["burn_move"] = 0
	GameEngine.apply_board_manip(g4r)
	var rot_dst := 1 * s + (s - 1 - 2)
	_check(g4r["b"][rot_src] == null and g4r["b"][rot_dst] != null and bool(g4r["b"][rot_dst].get("burn", false)), "Burning status follows exact block through Rotate 90°")

	var g4g: Dictionary = make_clean_board.call("VFX4G")
	g4g["manip"] = "gravity"
	g4g["manip_uses"] = 2
	var grav_src := 1 * s + 2 # (2, 1) -> drops to (2, s - 1)
	g4g["b"][grav_src] = GameEngine.tile_fixed(1, -1)
	g4g["b"][grav_src]["burn"] = true
	g4g["b"][grav_src]["burn_move"] = 0
	GameEngine.apply_board_manip(g4g)
	var grav_dst := (s - 1) * s + 2
	_check(g4g["b"][grav_src] == null and g4g["b"][grav_dst] != null and bool(g4g["b"][grav_dst].get("burn", false)), "Burning status follows exact block through Drop Gravity")

	var g4w: Dictionary = make_clean_board.call("VFX4W")
	var wind_src := 3 * s + 2 # (2, 3) -> Solar Wind shifts right to (3, 3)
	g4w["b"][wind_src] = GameEngine.tile_fixed(2, -1)
	g4w["b"][wind_src]["burn"] = true
	g4w["b"][wind_src]["burn_move"] = 0
	GameEngine._trigger_board_event(g4w, geo0, "Solar Wind")
	var wind_dst := 3 * s + 3
	_check(g4w["b"][wind_src] == null and g4w["b"][wind_dst] != null and bool(g4w["b"][wind_dst].get("burn", false)), "Burning status follows exact block through Solar Wind")

	var g4l := StageGen.initial_state({"mode": 1, "level": 3, "seed": "VFX4L", "pilot": 0, "build": []}, 0)
	var l0_cell: int = BoardGeo.get_board(int(g4l["board"])).center
	g4l["b"][l0_cell] = GameEngine.tile_fixed(2, -1)
	g4l["b"][l0_cell]["burn"] = true
	g4l["b"][l0_cell]["burn_move"] = int(g4l["moves"])
	GameEngine.switch_layer(g4l, 1)
	var l1_has_burn := g4l["b"][l0_cell] != null and bool((g4l["b"][l0_cell] as Dictionary).get("burn", false))
	_check(not l1_has_burn, "Switching to Layer 1 does NOT leak Layer 0 burning visual")
	GameEngine.switch_layer(g4l, 0)
	_check(g4l["b"][l0_cell] != null and bool((g4l["b"][l0_cell] as Dictionary).get("burn", false)), "Switching back to Layer 0 preserves burning block")

	# 5. Full 5-stage chain reaction: Row (step 0) -> Bomb (step 1) -> Lightning (step 2) -> Rocket (step 3) -> UFO (step 4)
	var g5: Dictionary = make_clean_board.call("VFX5")
	for x in range(1, s):
		g5["b"][x] = GameEngine.tile_fixed(0, 0 if x == 2 else -1) # Bomb at (2, 0) in Row 0
	g5["b"][1 * s + 2] = GameEngine.tile_fixed(1, 3)  # Lightning at (2, 1) -> hit by Bomb (step 1) -> fires col 2 (step 2)
	g5["b"][5 * s + 2] = GameEngine.tile_fixed(2, 15) # Rocket at (2, 5) -> hit by Lightning (step 2) -> fires row 5 (step 3)
	g5["b"][5 * s + 6] = GameEngine.tile_fixed(3, 32) # UFO at (6, 5) -> hit by Rocket (step 3) -> beams col 6 (step 4)
	# Make col 6 the fullest column on the board for UFO
	g5["b"][2 * s + 6] = GameEngine.tile_fixed(0, -1)
	g5["b"][3 * s + 6] = GameEngine.tile_fixed(1, -1)
	g5["b"][4 * s + 6] = GameEngine.tile_fixed(2, -1)
	g5["b"][6 * s + 6] = GameEngine.tile_fixed(3, -1)
	g5["b"][7 * s + 6] = GameEngine.tile_fixed(0, -1)
	g5["tray"] = [[{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null, null]
	GameEngine.apply_move(g5, 0, 0, 0)
	var step_line := -1
	var step_bomb := -1
	var step_bolt := -1
	var step_rocket := -1
	var step_ufo := -1
	for ev in g5["fx_events"]:
		var ek := String(ev.get("kind", ""))
		var st := int(ev.get("step", -1))
		if ek == "line" and step_line < 0: step_line = st
		elif ek == "bomb" and step_bomb < 0: step_bomb = st
		elif ek == "lightning" and step_bolt < 0: step_bolt = st
		elif ek == "rocket" and step_rocket < 0: step_rocket = st
		elif ek == "ufo_beam" and step_ufo < 0: step_ufo = st
	_check(step_line == 0 and step_bomb == 1 and step_bolt == 2 and step_rocket == 3 and step_ufo == 4,
		"5-stage chain sequences strictly in causal order (line=%d bomb=%d bolt=%d rocket=%d ufo=%d)" % [step_line, step_bomb, step_bolt, step_rocket, step_ufo])
	var fx5 := BlockEffects.new()
	fx5.consume_engine_events(g5, geo0, rect_fn, false)
	_check(fx5.pending_blocks.size() >= 4, "Delayed chain blocks held visibly via pending_blocks proxies (got %d)" % fx5.pending_blocks.size())
	_check(fx5.beams.size() >= 1 and fx5.rockets.size() >= 1 and fx5.ufos.size() >= 1, "Chain spawned Lightning beam, Rocket, and UFO beam")
	var bolt_dly := float(fx5.beams[0].get("delay", -1.0)) if not fx5.beams.is_empty() else -1.0
	var rkt_dly := float(fx5.rockets[0].get("delay", -1.0)) if not fx5.rockets.is_empty() else -1.0
	var ufo_dly := float(fx5.ufos[0].get("delay", -1.0)) if not fx5.ufos.is_empty() else -1.0
	_check(bolt_dly > 0.5 and rkt_dly > bolt_dly + 0.25 and ufo_dly > rkt_dly + 0.25,
		"Chain VFX delays progress monotonically (bolt=%.2fs, rocket=%.2fs, ufo=%.2fs)" % [bolt_dly, rkt_dly, ufo_dly])
	for _t in range(45):
		fx5.update(0.1, g5)
	_check(not fx5.is_active(), "All sequenced chain VFX drain cleanly to idle after completion")

	# 6. Next-placement acceleration & pre-placement flush (never place a block under stale proxy!)
	var g6: Dictionary = make_clean_board.call("VFX6")
	for x in range(1, s):
		g6["b"][x] = GameEngine.tile_fixed(0, 0 if x == 2 else -1)
	g6["b"][1 * s + 2] = GameEngine.tile_fixed(1, 3)
	g6["b"][5 * s + 2] = GameEngine.tile_fixed(2, 15)
	g6["b"][5 * s + 6] = GameEngine.tile_fixed(3, 32)
	g6["b"][2 * s + 6] = GameEngine.tile_fixed(0, -1)
	g6["b"][3 * s + 6] = GameEngine.tile_fixed(1, -1)
	g6["b"][4 * s + 6] = GameEngine.tile_fixed(2, -1)
	g6["tray"] = [[{"x": 0, "y": 0, "c": 0, "s": -1, "h": 0}], null, null]
	GameEngine.apply_move(g6, 0, 0, 0)
	var fx6 := BlockEffects.new()
	fx6.consume_engine_events(g6, geo0, rect_fn, false)
	fx6.accelerate_pending(4.5, 0.14)
	var max_pb_life := 0.0
	for pb in fx6.pending_blocks:
		max_pb_life = maxf(max_pb_life, float(pb["life"]))
	var max_rkt_dly := 0.0
	for rk in fx6.rockets:
		max_rkt_dly = maxf(max_rkt_dly, float(rk.get("delay", 0.0)))
	_check(max_pb_life <= 0.141 and max_rkt_dly <= 0.141, "accelerate_pending compresses all pending proxies & chain delays <= 0.14s (pb=%.3f rkt=%.3f)" % [max_pb_life, max_rkt_dly])
	fx6.finish_before_next_move()
	var leftover_delay := 0.0
	for arr in [fx6.chunks, fx6.beams, fx6.rockets, fx6.ufos, fx6.flashes]:
		for item in (arr as Array):
			leftover_delay = maxf(leftover_delay, float(item.get("delay", 0.0)))
	_check(fx6.pending_blocks.is_empty() and leftover_delay <= 0.001, "finish_before_next_move clears 100%% stale pending_blocks and snaps delays to 0")

func _test_3layer_and_board_manip() -> void:
	print("[6/7] 3-Layer 3D Deck + Stage 4 Rotate 90° + Stage 7 Gravity Shift Check...")
	for lvl in [3, 6, 9]:
		var g := StageGen.initial_state({"mode": 1, "level": lvl, "seed": "L%d" % lvl, "pilot": 0, "build": []}, 0)
		_check(int(g["layers"]) == 3, "Stage %d has strictly 3 layers" % lvl)
	var g4 := StageGen.initial_state({"mode": 1, "level": 4, "seed": "R4", "pilot": 0, "build": []}, 0)
	var b4 := GameEngine.occupied(g4).size()
	_check(GameEngine.apply_board_manip(g4) and GameEngine.occupied(g4).size() == b4, "Stage 4 rotate conserves 100%% blocks")
	var g7 := StageGen.initial_state({"mode": 1, "level": 7, "seed": "G7", "pilot": 0, "build": []}, 0)
	var b7 := GameEngine.occupied(g7).size()
	_check(GameEngine.apply_board_manip(g7) and GameEngine.occupied(g7).size() == b7, "Stage 7 gravity conserves 100%% blocks")

func _simulate_stage(run: Dictionary) -> Dictionary:
	var st := StageGen.create_stage(run)
	var g: Dictionary = st["start"]
	var mode := int(run["mode"])
	var is_rush := mode == 2
	var steps := 0
	var used_manip := false

	while not StageGen.won(g) and steps < 80:
		if is_rush and float(g["clock"]) <= 0.0:
			break
		if mode != 0 and mode != 2 and int(g["left"]) <= 0:
			break
		steps += 1
		var bm: Variant = GameEngine.best_move(g)
		if bm == null and int(g["layers"]) > 1:
			var lf: Variant = GameEngine.has_any_layer_fit(g)
			if lf != null:
				GameEngine.switch_layer(g, int(lf["layer"]))
				var fit: Dictionary = lf["fit"]
				var fm: Array = fit["m"]
				if int(fit.get("turns", 0)) > 0 and g["tray"][int(fm[0])] != null:
					g["tray"][int(fm[0])] = fit["p"]
				bm = fm
		if bm == null and not used_manip and not String(g["manip"]).is_empty() and int(g["manip_uses"]) > 0:
			GameEngine.apply_board_manip(g)
			used_manip = true
			bm = GameEngine.best_move(g)
		if bm == null:
			break
		GameEngine.apply_move(g, int(bm[0]), int(bm[1]), int(bm[2]))
		if is_rush:
			GameEngine.tick_clock(g, 2.2)
	_assert_grid_invariants(g, "SimEnd M%d S%d" % [mode, int(run["level"])])
	return {"won": StageGen.won(g), "score": int(g["score"]), "target": int(g["target"]), "moves": int(g["moves"]), "g": g}

func _run_balance_simulations() -> void:
	print("\n[7/7] FULL MULTI-RUN BALANCE SIMULATION (ALL 4 MODES, 96-CARD POOL)...")
	var mode_configs := [
		{"mode": 0, "name": "Kids Adventure", "runs": 5, "stages": 10},
		{"mode": 1, "name": "Score Attack",   "runs": 8, "stages": 10},
		{"mode": 2, "name": "Cosmic Rush",    "runs": 5, "stages": 10},
		{"mode": 3, "name": "Boss Rush",      "runs": 8, "stages": 5}
	]
	var total_stages := 0
	var total_moves := 0
	for mc in mode_configs:
		var mode: int = mc["mode"]
		var n_runs: int = mc["runs"]
		var n_stages: int = mc["stages"]
		var full_clears := 0
		for r in range(n_runs):
			var p_i := r % 6
			var run := {
				"mode": mode, "level": 1, "seed": "V51_M%d_R%d" % [mode, r],
				"pilot": p_i, "build": [CardCatalog.find_card_id(String(CardCatalog.PILOTS[p_i]["card"]))],
				"cash": 3 if p_i == 5 else 2
			}
			var alive := true
			for s in range(1, n_stages + 1):
				run["level"] = s
				var res := _simulate_stage(run)
				total_stages += 1
				total_moves += int(res["moves"])
				if bool(res["won"]):
					var offers := CardCatalog.generate_offers(run, res["g"])
					if not offers.is_empty():
						(run["build"] as Array).append(int(offers[0]))
				else:
					alive = false
					break
			if alive:
				full_clears += 1
		print("  Mode %d (%s): %d/%d full clears (%.0f%%)" % [mode, mc["name"], full_clears, n_runs, 100.0 * float(full_clears) / float(n_runs)])
	print("Total Simulated Stages: %d | Total Simulated Moves: %d" % [total_stages, total_moves])
	_check(total_stages >= 100, "Simulated >= 100 stages")
