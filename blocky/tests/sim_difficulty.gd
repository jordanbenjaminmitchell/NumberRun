extends SceneTree

## Calibrated multi-skill imperfect-player difficulty audit for Blocky Blaster v6.5.
## Heuristic scale reference (matching GameEngine.best_move):
##   - Row/col building: n^2 * (10 / len) => ~10..81 pts
##   - Same-color neighbor: +12 pts
##   - Line completion: +1600 pts
##   - Triangle fusion: +5000..5800 pts
## Therefore realistic human imperfection noise is ~18 (Skilled), ~45 (Average), ~100 (Kid).

var _rng := RandomNumberGenerator.new()

func _initialize() -> void:
	_rng.seed = 20261216
	print("=== BLOCKY BLASTER v6.5 CALIBRATED MULTI-SKILL DIFFICULTY AUDIT ===")
	var t0 := Time.get_ticks_msec()

	var archetypes := [
		{"name": "Optimal (Bot)",  "mode_pick": "optimal", "rush_sec": 2.2, "arm_prob": 0.0,  "noise": 0.0,   "top_k": 1, "spot_clear": 1.00, "rot_check": false},
		{"name": "Skilled Human",  "mode_pick": "human",   "rush_sec": 2.6, "arm_prob": 0.70, "noise": 16.0,  "top_k": 2, "spot_clear": 0.96, "rot_check": true},
		{"name": "Average Human",  "mode_pick": "human",   "rush_sec": 3.3, "arm_prob": 0.50, "noise": 42.0,  "top_k": 4, "spot_clear": 0.85, "rot_check": true},
		{"name": "Kid / Beginner", "mode_pick": "human",   "rush_sec": 4.2, "arm_prob": 0.30, "noise": 95.0,  "top_k": 7, "spot_clear": 0.65, "rot_check": false},
	]

	var modes := [
		{"id": 0, "name": "Kids Adventure", "stages": 10, "runs": 10, "retries": 99},
		{"id": 1, "name": "Score Attack",   "stages": 10, "runs": 12, "retries": 2},
		{"id": 2, "name": "Cosmic Rush",    "stages": 10, "runs": 12, "retries": 2},
		{"id": 3, "name": "Boss Rush",      "stages": 5,  "runs": 24, "retries": 2},
	]

	var only_modes := {}
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--modes="):
			for tok in String(a).substr(8).split(","):
				if not tok.is_empty():
					only_modes[int(tok)] = true

	for mc in modes:
		if not only_modes.is_empty() and not only_modes.has(int(mc["id"])):
			continue
		print("\n------------------------------------------------------------------")
		print("MODE %d: %s (%d stages, %d runs/skill)" % [mc["id"], mc["name"], mc["stages"], mc["runs"]])
		print("------------------------------------------------------------------")
		for arch in archetypes:
			_run_archetype_mode(mc, arch)

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("\n=== SIMULATION DONE in %.2fs ===" % elapsed)
	quit(0)

func _eval_piece(g: Dictionary, geo: BoardGeo, line_counts: Array[int], k: int, p: Array, arch: Dictionary, out: Array, rot_turns: int) -> void:
	var s := geo.size
	var b: Array = g["b"]
	var stars: Array = g.get("star_tiles", [])
	var spot_clear: float = float(arch["spot_clear"])
	var noise: float = float(arch["noise"])
	for i in geo.active:
		var x := geo.gx(i)
		var y := geo.gy(i)
		if not GameEngine.is_valid(g, p, x, y):
			continue
		var v := 0.0
		var d := {}
		var clears_line := false
		for a in p:
			var j := i + int(a["x"]) + int(a["y"]) * s
			if b[j] != null:
				if int(a.get("h", 0)) > 0:
					v += 2800.0 if int(b[j]["c"]) == int(a["c"]) else 2200.0
				else:
					v -= 10.0
			if stars.has(j):
				v += 25.0
			for ln in [geo.gy(j), s + geo.gx(j)]:
				var ln_len: int = geo.lines[ln].size()
				if ln_len < 4:
					continue
				var n := int(d.get(ln, line_counts[ln])) + 1
				d[ln] = n
				if n == ln_len:
					clears_line = true
					v += 1600.0
				else:
					v += float(n * n) * (10.0 / float(ln_len))
			if geo.is_edge(j):
				v += 3.0
			for nb in geo.near[j]:
				if b[nb] != null:
					v += 11.0 if int(b[nb]["c"]) == int(a["c"]) else 1.5
		if clears_line and _rng.randf() > spot_clear:
			v -= 1400.0
		if rot_turns > 0:
			v -= 6.0 * float(rot_turns) # Mild human preference for unrotated unless rotation clearly helps
		v += _rng.randf_range(-noise, noise)
		out.append({"v": v, "m": [k, x, y], "p": p, "turns": rot_turns})

func _pick_move(g: Dictionary, arch: Dictionary) -> Variant:
	if String(arch["mode_pick"]) == "optimal":
		var bm: Variant = GameEngine.best_move(g)
		if bm != null:
			return {"m": bm, "turns": 0}
		return null

	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var line_counts: Array[int] = []
	for l in geo.lines:
		var cnt := 0
		for i in l:
			if b[i] != null and int(b[i].get("h", 0)) == 0:
				cnt += 1
		line_counts.append(cnt)

	var tray: Array = g["tray"]
	var candidates: Array = []
	var check_rot: bool = bool(arch["rot_check"])
	for k in range(tray.size()):
		var p: Variant = tray[k]
		if p == null:
			continue
		_eval_piece(g, geo, line_counts, k, p as Array, arch, candidates, 0)
		if check_rot:
			var rp: Array = Pieces.rotate_piece(p as Array)
			_eval_piece(g, geo, line_counts, k, rp, arch, candidates, 1)

	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: Dictionary, b2: Dictionary) -> bool: return float(a["v"]) > float(b2["v"]))
	var k_lim := mini(int(arch["top_k"]), candidates.size())
	var pick_i := int(floor(pow(_rng.randf(), 1.9) * float(k_lim)))
	return candidates[clampi(pick_i, 0, k_lim - 1)]

func _play_stage(run: Dictionary, arch: Dictionary) -> Dictionary:
	var st := StageGen.create_stage(run)
	var g: Dictionary = st["start"]
	var mode := int(run["mode"])
	var is_rush := mode == 2
	var steps := 0
	var used_manip := false
	var fail_cause := ""

	while not StageGen.won(g) and steps < 75:
		if is_rush and float(g["clock"]) <= 0.0:
			fail_cause = "time"
			break
		if mode != 0 and mode != 2 and int(g["left"]) <= 0:
			fail_cause = "moves"
			break
		steps += 1
		if int(g.get("charge", 0)) >= 3 and float(arch["arm_prob"]) > 0.0 and _rng.randf() < float(arch["arm_prob"]):
			g["armed"] = 1 if _rng.randf() < 0.5 else 2
		var pick: Variant = _pick_move(g, arch)
		if pick == null:
			var tf: Variant = GameEngine.turn_fit(g)
			if tf != null:
				pick = tf
		if pick == null and int(g["layers"]) > 1:
			var lf: Variant = GameEngine.has_any_layer_fit(g)
			if lf != null:
				GameEngine.switch_layer(g, int(lf["layer"]))
				pick = lf["fit"]
		if pick == null and not used_manip and not String(g["manip"]).is_empty() and int(g["manip_uses"]) > 0:
			GameEngine.apply_board_manip(g)
			used_manip = true
			pick = _pick_move(g, arch)
		if pick == null:
			fail_cause = "stuck"
			break
		var fm: Array = pick["m"]
		if int(pick.get("turns", 0)) > 0 and pick.has("p") and g["tray"][int(fm[0])] != null:
			g["tray"][int(fm[0])] = pick["p"]
		GameEngine.apply_move(g, int(fm[0]), int(fm[1]), int(fm[2]))
		if is_rush:
			GameEngine.tick_clock(g, float(arch["rush_sec"]))

	var did_win := StageGen.won(g)
	if not did_win and fail_cause.is_empty():
		fail_cause = "limit"
	var score_ratio := float(g["score"]) / maxf(1.0, float(g["target"]))
	var missed_score := (not did_win) and int(g["score"]) < int(g["target"])
	var missed_lines := (not did_win) and int(g["lines"]) < int(g.get("line_goal", 0))
	return {
		"won": did_win,
		"score_ratio": score_ratio,
		"left": int(g["left"]),
		"clock": float(g["clock"]),
		"cause": fail_cause,
		"missed_score": missed_score,
		"missed_lines": missed_lines,
		"g": g
	}

func _run_archetype_mode(mc: Dictionary, arch: Dictionary) -> void:
	var mode: int = mc["id"]
	var n_runs: int = mc["runs"]
	var n_stages: int = mc["stages"]
	var max_retries: int = mc["retries"]

	var wins_no_retry := 0
	var wins_with_retry := 0
	var sum_stage_nr := 0.0
	var sum_stage_wr := 0.0
	var stage_pass := []
	var stage_try := []
	stage_pass.resize(n_stages)
	stage_try.resize(n_stages)
	stage_pass.fill(0)
	stage_try.fill(0)
	var causes := {"moves": 0, "time": 0, "stuck": 0, "limit": 0}
	var miss_s := 0
	var miss_l := 0
	var win_ratio_sum := 0.0
	var win_stages := 0

	for r in range(n_runs):
		var p_i := r % 6
		var run := {
			"mode": mode, "level": 1, "seed": "CAL_M%d_R%d" % [mode, r],
			"pilot": p_i, "build": [CardCatalog.find_card_id(String(CardCatalog.PILOTS[p_i]["card"]))],
			"cash": 3 if p_i == 5 else 2
		}
		var retries_left := max_retries
		var clean_run := true
		var cleared_nr := 0
		var cleared_wr := 0
		var alive := true
		for s in range(1, n_stages + 1):
			run["level"] = s
			var stage_won := false
			var last_res := {}
			var attempts_here := 0
			while not stage_won:
				attempts_here += 1
				var sim_run := run.duplicate(true)
				if attempts_here > 1:
					sim_run["seed"] = "%s_RT%d" % [String(run["seed"]), attempts_here]
				last_res = _play_stage(sim_run, arch)
				if attempts_here == 1:
					stage_try[s - 1] = int(stage_try[s - 1]) + 1
				if bool(last_res["won"]):
					stage_won = true
					if attempts_here == 1:
						stage_pass[s - 1] = int(stage_pass[s - 1]) + 1
					win_ratio_sum += float(last_res["score_ratio"])
					win_stages += 1
				else:
					if attempts_here == 1:
						var c := String(last_res["cause"])
						causes[c] = int(causes.get(c, 0)) + 1
						if bool(last_res["missed_score"]): miss_s += 1
						if bool(last_res["missed_lines"]): miss_l += 1
						clean_run = false
					if retries_left > 0 and attempts_here <= 2:
						retries_left -= 1
					else:
						break
			if stage_won:
				cleared_wr = s
				if clean_run:
					cleared_nr = s
				var offers := CardCatalog.generate_offers(run, last_res["g"])
				if not offers.is_empty():
					var pick_o := 0 if String(arch["mode_pick"]) == "optimal" else _rng.randi_range(0, offers.size() - 1)
					(run["build"] as Array).append(int(offers[pick_o]))
			else:
				alive = false
				break
		if clean_run and cleared_nr == n_stages:
			wins_no_retry += 1
		if alive and cleared_wr == n_stages:
			wins_with_retry += 1
		sum_stage_nr += float(cleared_nr)
		sum_stage_wr += float(cleared_wr)

	var per_st := []
	for i in range(n_stages):
		var tr := int(stage_try[i])
		var pa := int(stage_pass[i])
		per_st.append("S%d:%d%%" % [i + 1, int(round(100.0 * float(pa) / float(maxi(1, tr))))])
	var avg_ratio := win_ratio_sum / float(maxi(1, win_stages))
	print("  %-15s | CleanWin: %2d/%2d (%3d%%) | RetryWin: %2d/%2d (%3d%%) | AvgStg: %.1f/%.1f | WinRatio: %.2fx | Fail[mv:%d tm:%d stk:%d | sc:%d ln:%d]" % [
		arch["name"],
		wins_no_retry, n_runs, int(round(100.0 * float(wins_no_retry) / float(n_runs))),
		wins_with_retry, n_runs, int(round(100.0 * float(wins_with_retry) / float(n_runs))),
		sum_stage_nr / float(n_runs), sum_stage_wr / float(n_runs),
		avg_ratio,
		causes["moves"], causes["time"], causes["stuck"], miss_s, miss_l
	])
	print("      1st-try pass: %s" % " ".join(per_st))
