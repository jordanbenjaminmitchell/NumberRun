class_name StageGen
extends RefCounted

## Deterministic stage generator with verified openings and decoupled target curves
## across Kids Adventure, Score Attack, Cosmic Rush, and Boss Rush.

## Kids Adventure goes from small to big, and brings one new thing at a time:
## 1 lines, 2 triangles, 3 star squares, 4 turning the box, 5 a boss, 6 warp pads and the vault, 7 dropping everything, 8 three boxes on top of each other, 10 a boss
const KIDS := [[20], [21, 22], [22, 23, 21], [24, 23], [24, 21], [0, 6], [6, 7], [21, 24], [4, 7, 14], [0, 6, 7]]
const KIDS_LINES := [2, 3, 3, 3, 3, 3, 3, 3, 3, 4]
## The points for the second star. Twice as many bring the third.
const KIDS_POINTS := [700, 1500, 1600, 2000, 4500, 5500, 7000, 7500, 8500, 11000]

static func pick_board_id(level: int, seed_str: String, mode := 1) -> int:
	if mode == 0:
		var some: Array = KIDS[clampi(level, 1, 10) - 1]
		return some[CardCatalog.hash_str(seed_str + "|kids") % some.size()]
	if level <= 1:
		return 0
	var n := 19  # the small boards after these are for Kids Adventure
	var offset := CardCatalog.hash_str(seed_str + "|boardOrder") % n
	return 1 + ((level - 2 + offset) % n)

static func initial_state(run: Dictionary, attempt: int = 0) -> Dictionary:
	var level := int(run.get("level", 1))
	var mode := int(run.get("mode", 0))
	var seed_str := String(run.get("seed", "ORBIT"))
	var pilot := int(run.get("pilot", 0))
	var build: Array = run.get("build", []).duplicate()
	var cash := int(run.get("cash", 2))

	var r := CardCatalog.hash_str("%s|%d|%d" % [seed_str, level, attempt])
	var board_id: int = int(run["force_board"]) if run.has("force_board") else pick_board_id(level, seed_str, mode)
	var geo := BoardGeo.get_board(board_id)

	var boss_id := -1
	if mode == 3:
		boss_id = (CardCatalog.hash_str(seed_str + "|br") + (level - 1)) % 7
	elif (level % 5) == 0:
		var div := 10 if mode == 2 else (7 if mode == 1 else 6)
		boss_id = ((level / 5) - 1) % div

	var ev_list := ["Solar Wind", "Crystal Bloom", "Gravity Pull"]
	var stage_ev := ""
	if (level >= 4 and mode != 0) or level >= 9 or mode == 3:
		stage_ev = ev_list[(CardCatalog.hash_str("%s|ev|%d" % [seed_str, level]) + level) % ev_list.size()]

	var board_arr: Array = []
	board_arr.resize(geo.size * geo.size)
	board_arr.fill(null)

	var scale_pow := mini(14, int((level - 1) / 2))
	var scale_val := 1 << scale_pow

	var g := {
		"level": level, "mode": mode, "pilot": pilot, "r": r,
		"board": board_id, "board_name": geo.name, "S": geo.size,
		"charge": 3 if pilot == 2 else 2, "build": build, "cash": cash,
		"boss": CardCatalog.BOSSES[boss_id] if boss_id >= 0 else "",
		"rule": CardCatalog.BOSS_RULES[boss_id] if boss_id >= 0 else "",
		"event": stage_ev, "phase2": false, "phase2_now": false, "event_fired": "",
		"boss_counters_hit": 0, "b": board_arr, "armor": {},
		"moves": 0, "score": 0, "best_move": 0, "points": 0, "lines": 0,
		"scale": scale_val, "left": (15 if mode == 3 else 14) if boss_id == 6 else ((22 - mini(2, int((level - 1) / 2))) if mode == 3 else (19 + mini(6, int(level / 3) * 2))),
		"ice": 0.0, "elapsed": 0.0, "clock": 60.0 + maxf(0.0, 36.0 - 4.0 * level) if mode == 2 else 60.0, "freezes": 0,
		"combo": 0, "dry": 0, "next": [], "lit": [], "steps": [],
		"rate": int(run.get("rate", 9)) + (6 if pilot == 0 else 0),
		"undo": 0, "swap": 0, "sweep": 1, "fresh": 1, "rescue": 0, "merges": 0,
		"bonus": 0, "last_move": -10.0, "last_clear": -10.0, "meteor_target": -1,
		"spot_gem": 0, "spot_hits": 0, "star_tiles": [], "conduit_tiles": [],
		"warp_pads": [], "vault_tiles": [], "star_hit": false, "deflected": false,
		"eclipse_lifted": false, "boss_counter": "", "vault_cracked": false,
		"conduit_fired": false, "card_hits": {}, "roll": 0, "armed": 0,
		"layers": 1, "layer": 0, "layer_boards": [], "layer_armors": [],
		"manip": "", "manip_uses": 0, "target": 1000, "base": 0.0, "mul": 1.0, "hits": 0, "tally": {}, "q": {}, "seen": {}, "queue": [], "bolt_cols": [], "cold": {}, "slashes": [], "deals": 0, "wild_sparks": 0, "can_mirror": false, "mirror_used": false, "card_popups": [], "shield_combo": false, "prev_line_color": -2, "prev_line_idx": -2, "prev_line_bonus": 0.0, "total_blocks_cleared": 0, "best_combo": 0, "last_manip": ""
	}

	if mode == 2 and boss_id >= 0:
		const RUSH_MAP := [7, 8, 9, 1, 0, 2, 3, 4, 5, 7]
		boss_id = RUSH_MAP[boss_id % RUSH_MAP.size()]
		g["boss"] = CardCatalog.BOSSES[boss_id]
		g["rule"] = CardCatalog.BOSS_RULES[boss_id]

	g["spot_gem"] = CardCatalog.rnd(g, CardCatalog.NUM_GEMS)
	g["dim"] = CardCatalog.rnd(g, CardCatalog.NUM_GEMS)
	if boss_id == 0:
		g["rule"] = "%s pays 40%% (clear a pure line to lift +800!)" % CardCatalog.COLORS[int(g["dim"])]

	if mode == 0 and boss_id == 0: g["rule"] = "The moon makes %s blocks dark. Fill a line with one color!" % String(CardCatalog.COLORS[int(g["dim"])]).to_lower()
	if mode == 0 and boss_id == 1: g["rule"] = "Splash! It paints blocks in another color."
	# Starter row with a guaranteed special block
	var c := CardCatalog.rnd(g, CardCatalog.NUM_GEMS)
	var open_rows: Array = []
	for ry in range(geo.size):
		if geo.lines[ry].size() >= 6:
			open_rows.append(geo.lines[ry])
	if not open_rows.is_empty():
		var starter: PackedInt32Array = open_rows[open_rows.size() - 1]
		# For kids the first three blocks fill the first line
		var fill_n := maxi(3, starter.size() - (3 if mode == 0 and level <= 2 else 4))
		for k in range(fill_n):
			g["b"][starter[k]] = GameEngine.tile_fixed(c, -1)
		var sp_id := 8 if (mode == 2 and level == 1) else (15 if level == 1 else int(CardCatalog.pick(g, [15, 32, 0, 8, 1])))
		g["b"][starter[mini(2, fill_n - 1)]] = GameEngine.tile_fixed(c, sp_id)

	# Initial scatter gems
	var scatter := mini(20, 4 + level) if mode != 0 else 1 + level / 2
	for _j in range(scatter):
		var idx := CardCatalog.pick_int(g, geo.active)
		if idx >= 0 and g["b"][idx] == null:
			g["b"][idx] = GameEngine.make_tile(g, CardCatalog.rnd(g, CardCatalog.NUM_GEMS))
			if boss_id == 4:
				g["armor"][idx] = 1

	# Risk Frost carry-over from Cosmic Fork
	var risk_frost := int(run.get("risk_frost", 0))
	if risk_frost > 0:
		var empties: Array = []
		for i in geo.active:
			if g["b"][i] == null:
				empties.append(i)
		for _f in range(mini(risk_frost, empties.size())):
			var idx: int = CardCatalog.pick(g, empties)
			empties.erase(idx)
			g["b"][idx] = GameEngine.tile_fixed(CardCatalog.rnd(g, CardCatalog.NUM_GEMS), -1)
			g["armor"][idx] = 1

	# Tactical floor tiles (Star x2, Conduit, Vault, Warp Pads pair)
	var floor_pool: Array = []
	for i in geo.active:
		if g["b"][i] == null:
			floor_pool.append(i)
	var take_tile := func(arr: Array) -> void:
		if floor_pool.is_empty():
			return
		var idx: int = CardCatalog.pick(g, floor_pool)
		arr.append(idx)
		floor_pool = floor_pool.filter(func(x: int) -> bool: return geo.dist(x, idx) >= 3)
	for _st in range(2 if mode != 0 or level >= 3 else 0):
		take_tile.call(g["star_tiles"])
	if (level >= 2 and mode != 0) or level >= 9 or mode == 3:
		take_tile.call(g["conduit_tiles"])
	if (level >= 3 and mode != 0) or level >= 6 or mode == 3:
		take_tile.call(g["vault_tiles"])
	if level >= (6 if mode == 0 else 2) and floor_pool.size() >= 2:
		take_tile.call(g["warp_pads"])
		take_tile.call(g["warp_pads"])

	if boss_id == 4:
		for i in GameEngine.occupied(g):
			if not geo.is_edge(i):
				g["armor"][i] = 1
	if boss_id == 8:
		g["next"].append_array([8, 8, 8])
	if String(g["boss"]) == "Paper-Ball Tosser":
		GameEngine.pick_meteor_target(g)

	# 3-Layer 3D Deck (strictly capped at max 3 layers) on Stages 3, 6, 9 (and Boss Rush S3)
	# Plus spatial manipulations on Stage 4 (Rotate Board 90°) and Stage 7 (Gravity Shift)
	if (mode == 3 and level == 3) or (mode in [1, 2] and (level == 3 or level == 6 or level == 9)) or (mode == 0 and level == 8):
		g["layers"] = 3
		g["layer"] = 0
		var b2: Array = []
		b2.resize(geo.size * geo.size)
		b2.fill(null)
		var b3: Array = []
		b3.resize(geo.size * geo.size)
		b3.fill(null)
		g["layer_boards"] = [g["b"], b2, b3]
		g["layer_armors"] = [g["armor"], {}, {}]
		for li in [1, 2]:
			for _k in range(4):
				var idx := CardCatalog.pick_int(g, geo.active)
				if idx >= 0 and g["layer_boards"][li][idx] == null:
					g["layer_boards"][li][idx] = GameEngine.make_tile(g, CardCatalog.rnd(g, CardCatalog.NUM_GEMS))
	elif mode != 3 and level == 4:
		g["manip"] = "rotate"
		g["manip_uses"] = 2
	elif mode != 3 and level == 7:
		g["manip"] = "gravity"
		g["manip_uses"] = 2

	CardEffects.emit(g, "start")
	GameEngine.deal(g)
	return g

# A single windfall can beat the score goal. Line progress rewards board play.
static func line_goal(mode: int, level: int) -> int:
	match mode:
		0: return KIDS_LINES[clampi(level, 1, 10) - 1]
		1: return 2 if level == 1 else (3 if level < 6 else 4)
		2: return 2 if level < 3 else 3
		_: return 2 if level < 3 else 3 if level < 5 else 4

## In Kids Adventure only the lines count. The points decide how many stars there are.
static func stars(g: Dictionary) -> int:
	var part := float(g["score"]) / maxf(1.0, float(g["target"]))
	return 3 if part >= 2.0 else 2 if part >= 1.0 else 1

static func won(g: Dictionary) -> bool:
	if int(g.get("mode", 1)) == 0: return int(g["lines"]) >= int(g.get("line_goal", 0))
	return int(g["score"]) >= int(g["target"]) and int(g["lines"]) >= int(g.get("line_goal", 0))

static func create_stage(run: Dictionary) -> Dictionary:
	var level := int(run.get("level",1))
	var mode := int(run.get("mode",0))
	var need := line_goal(mode,level)
	var best := {}
	var quality := -1.0
	for attempt in range(8):
		var start := initial_state(run,attempt)
		var scale_n := int(start["scale"])
		var floor_units := [600+500*level,1500+500*level,1900+290*level,1900+800*level]
		var floor_score := int(floor_units[mode])*scale_n
		var limit := 17 if mode == 2 else (19 if mode == 0 else int(start["left"]))
		var base_run := run.duplicate(true)
		base_run["build"] = []
		var base_sim := initial_state(base_run,attempt)
		base_sim["target"] = floor_score
		for i in range(limit):
			var bm: Variant = GameEngine.best_move(base_sim)
			if bm == null or (mode == 2 and GameEngine.tick_clock(base_sim,3.0)):
				break
			GameEngine.apply_move(base_sim,bm[0],bm[1],bm[2])
		# Avoid impossible targets after an unusual jackpot in the reference play.
		var pct := [40+level*6,48+level*8,62+level*4,50+level*14]
		var target := clampi(int(base_sim.score * pct[mode] / 100.0),floor_score, floor_score*2)
		start["attempt"] = attempt
		start["line_goal"] = need
		start["target"] = roundi(target/(50.0*scale_n))*50*scale_n
		if mode == 0: start["target"] = KIDS_POINTS[clampi(level, 1, 10) - 1] * scale_n
		var sim := start.duplicate(true)
		var path := []
		for i in range(limit):
			var move: Variant = GameEngine.best_move(sim)
			if move == null or (mode == 2 and GameEngine.tick_clock(sim,3.0)):
				break
			path.append(move)
			GameEngine.apply_move(sim,move[0],move[1],move[2])
			if won(sim):
				return {"start":start,"path":path}
		var fit := (2.0 if sim.lines >= need else (1.0 if sim.lines >= 2 else 0.0)) + minf(float(sim.lines)/need,1.0) + minf(float(sim.score)/start.target,1.0)
		if fit > quality:
			quality = fit
			best = {"start":start,"path":path,"score":sim.score,"lines":sim.lines}
	# Keep generation bounded on unusually tight boards.
	if mode != 0: best.start.target = maxi(1,mini(best.start.target,best.score))
	best.start.line_goal = maxi(2,mini(need,best.lines))
	return {"start":best.start,"path":best.path}
