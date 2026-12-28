extends SceneTree
## A pretend five-year-old plays Kids Adventure: takes any piece, sees a good place about a third of the time, and else puts it somewhere snug.
## godot --headless -s blocky/tests/kid.gd -- MODE RUNS SKILL(0..100)
func _initialize():
	var a := OS.get_cmdline_user_args()
	var mode := int(a[0]) if a.size() > 0 else 0
	var runs := int(a[1]) if a.size() > 1 else 20
	var skill := int(a[2]) if a.size() > 2 else 35
	var r := RandomNumberGenerator.new()
	var table := {}
	for n in runs:
		r.seed = n * 7919 + 5
		var pilot := n % 6
		var run := {"mode": mode, "level": 1, "seed": "ORBIT-%d" % ((n * 179 + 33) % 10000), "pilot": pilot, "build": [CardCatalog.find_card_id(CardCatalog.PILOTS[pilot].card)]}
		for lvl in range(1, (5 if mode == 3 else 10) + 1):
			run.level = lvl
			var g: Dictionary = StageGen.create_stage(run).start
			var t: Array = table.get_or_add(lvl, [0, 0, [], [], 0, 0])
			t[0] += 1
			var end := "long"
			for step in 80:
				if StageGen.won(g): end = "won"; break
				if mode == 2 and GameEngine.tick_clock(g, 5.0): end = "time"; break
				if (mode == 1 or mode == 3) and int(g.left) <= 0: end = "moves"; break
				var m = pick(g, r, skill)
				if m == null:
					var fit = GameEngine.has_any_layer_fit(g)
					if fit == null and mode == 0 and g.get("helped", 0) < 9:
						GameEngine.crew_help(g, GameEngine.help_cells(g)); t[4] += 1
						continue
					if fit == null:
						end = "full"; break
					GameEngine.switch_layer(g, fit.layer); m = fit.fit.m
					if fit.fit.get("turns", 0) > 0: g.tray[m[0]] = fit.fit.p
				GameEngine.apply_move(g, m[0], m[1], m[2])
			if end == "won":
				t[1] += 1; t[2].append(g.moves)
			else: t[5] += 1
			t[3].append(StageGen.stars(g))
			var offers := CardCatalog.generate_offers(run, g)
			if offers.size(): run.build.append(offers[r.randi() % offers.size()])
	for lvl in table:
		var t: Array = table[lvl]
		t[2].sort()
		var q := func(f): return t[2][int((t[2].size() - 1) * f)] if t[2].size() else 0
		print("level %2d  won %3d%%  moves %2d / %2d / %2d  stars %.1f  stuck %3d%%  lost %2d%%" % [lvl, 100 * t[1] / t[0], q.call(0.1), q.call(0.5), q.call(0.9), t[3].reduce(func(p, v): return p + v, 0.0) / t[0], 100 * t[4] / t[0], 100 * t[5] / t[0]])
	quit()

func pick(g: Dictionary, r: RandomNumberGenerator, skill: int):
	var slots := []
	for k in 3:
		if k < g.tray.size() and g.tray[k] != null: slots.append(k)
	for i in range(slots.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var keep = slots[i]
		slots[i] = slots[j]
		slots[j] = keep
	if r.randi() % 100 < skill:
		var b = GameEngine.best_move(g)
		if b != null: return b
	var geo := BoardGeo.get_board(int(g.board))
	for k in slots:
		var p: Array = g.tray[k]
		var best = null
		var top := -1.0
		var ok := []
		for i in geo.active:
			if GameEngine.is_valid(g, p, geo.gx(i), geo.gy(i)): ok.append(i)
		for t in mini(5, ok.size()):
			var i: int = ok[r.randi() % ok.size()]
			var v := r.randf()
			for c in p:
				var j: int = i + int(c.x) + int(c.y) * geo.size
				v += 4 - geo.near[j].size()
				for nb in geo.near[j]:
					if g.b[nb] != null: v += 1.0
			if v > top: top = v; best = [k, geo.gx(i), geo.gy(i)]
		if best != null: return best
	return null
