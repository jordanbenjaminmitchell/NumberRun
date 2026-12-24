extends SceneTree
## Run: godot --headless --script tests/test.gd
## Solves every puzzle, checks every spoken line, then plays every level for real.
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ", what)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var L = load("res://scripts/Levels.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	var voice := func(k: String): check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	for mode in ["num", "clock"]:
		for level in range(1, 25):
			var seen := {}
			for salt in 40:
				var p: Dictionary = L.make(mode, level, salt)
				var tag := "%s %d/%d" % [mode, level, salt]
				check(not p.is_empty(), "made " + tag)
				if p.is_empty(): continue
				n += 1
				seen[str(p)] = 1
				check(L.solve(p.start, p.items, p.target, p.lo, p.hi) > 0, "solvable " + tag)
				check(L.grab_all(p.start, p.items, p.lo, p.hi) != p.target, "needs a choice " + tag)
				if p.read != "": check(mode == "clock", "read mode")
				voice.call("get_%d" % p.target if mode == "num" else "tget_%d" % (p.target % 720))
				for m in 1 << p.items.size():
					var v: int = p.start
					for i in p.items.size():
						if m & (1 << i) and v + p.items[i] >= p.lo and v + p.items[i] <= p.hi:
							var d: int = p.items[i]
							var s := "p" if d > 0 else "m"
							if mode == "num": 
								voice.call("eq_%d_%s%d" % [v, s, absi(d)])
								voice.call("ask_%d_%s%d" % [v, s, absi(d)])
							else:
								voice.call("t_%s%d" % [s, absi(d)])
								voice.call("tis_%d" % ((v + d) % 720))
							var ch: Array = L.choices(mode, v, d, rng) if salt < 4 else [v + d, 0, 1]
							check(ch.size() == 3 and ch.has(v + d), "choices %s %d %d %s" % [tag, v, d, ch])
							v += d
					if v != p.target and salt < 8:
						var f: Array = L.fix(mode, level, v, p.target, p.lo, p.hi, rng)
						check(f.size() <= 10 and L.solve(v, f, p.target, p.lo, p.hi) > 0, "second chance " + tag)
			check(seen.size() > (1 if level > 1 else 0), "variety %s %d" % [mode, level])
	print(n, " puzzles checked")
	# Play every level at every pace: once taking the right pieces, once grabbing everything
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var save = root.get_node("Save")
	for pace in ["wait", "slow", "fast"]:
		save.cfg.set_value("settings", "pace", pace)
		for guess in [true, false]:
			save.cfg.set_value("settings", "guess", guess)
			for mode in ["num", "clock"]:
				for level in range(1, 25):
					for smart in [true, false]:
						main.open("run", {mode = mode, level = level, salt = 0})
						var g = main.screen
						g.set_process(false)
						var steps := 0
						var waited := 0
						while g.state != "win" and steps < 60000:
							steps += 1
							var skip: bool = (smart or g.laps > 0) and not (g.hint_mask() & (1 << g.idx))
							if g.state == "stop":
								check(g.choice_box != null, "buttons show")
								var before: float = g.px
								for i in 300: g._process(1.0 / 10)
								check(g.px == before and g.state == "stop", "Wait for me really waits")
								waited += 1
								if skip: g.tap()
								else: g.take()
							elif g.state == "guess":
								check(g.answers.size() == 3, "three answers")
								g.answer(g.value + g.pending.d if smart else g.answers[0])
							elif pace != "wait" and skip and g.state == "run" and g.jump < 0 and g.ahead() < 300: g.tap()
							g._process(1.0 / 60)
						var tag := "%s %d %s guess=%s smart=%s" % [mode, level, pace, guess, smart]
						check(g.state == "win", "played " + tag)
						if not smart: check(g.laps >= 1, "grabbing all misses " + tag)
						else: check(g.laps == 0, "first try " + tag)
						check((waited > 0) == (pace == "wait"), "waiting " + tag)
						g.finish(1)
	# Practice brings shaky facts back
	save.note("8+5", false)
	check(save.shaky().has("8+5"), "shaky")
	var hits := 0
	for salt in 20:
		if L.practice("num", L.make("num", 20, salt, {"8+5": true}), {"8+5": true}): hits += 1
	check(hits >= 15, "practice shows the shaky fact, %d of 20" % hits)
	for i in 3: save.note("8+5", true)
	check(not save.shaky().has("8+5") and save.grade(save.facts()["8+5"]) == "solid", "solid again")
	# Shop
	save.cfg.set_value("shop", "stars", 6)
	check(not save.buy("hat_crown", 30) and save.buy("hat_cap", 5) and save.wallet() == 1, "shop prices")
	main.open("shop")
	for it in main.screen.ITEMS:
		save.earn(30)
		main.screen.choose(it)
		check(save.wearing(it[0]) == it[1], "wear " + it[1])
		await process_frame
	for page in ["settings", "grown"]:
		main.open(page)
		await process_frame
	var spoken := ["choose", "asktime", "gate", "almost", "boss", "bosswin", "shop", "poor", "settings", "yes0", "yes1", "yes2"]
	for k in ["wait", "slow", "fast"]: spoken.append("pace_" + k)
	for k in ["guess", "big", "contrast", "calm", "slowvoice"]: spoken.append("s_" + k)
	for k in spoken: voice.call(k)
	main.open("paint")
	var pt = main.screen
	await process_frame
	pt.rainbow = true
	pt.fill()
	check(Art().paint["1"].get_pixel(256, 256).a == 1, "fill paints")
	pt.step_back()
	pt.all_of_them()
	main.open("map")
	main.open("menu")
	check(root.get_node("Sound").missing.is_empty(), "missing voice " + str(root.get_node("Sound").missing))
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)

func Art(): return root.get_node("Art")
