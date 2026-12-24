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
	for mode in ["num", "clock", "big"]:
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
				voice.call("tget_%d" % (p.target % 720) if mode == "clock" else ("cget_%d" if p.coin else "get_%d") % p.target)
				for m in 1 << p.items.size():
					var v: int = p.start
					for i in p.items.size():
						if m & (1 << i) and v + p.items[i] >= p.lo and v + p.items[i] <= p.hi:
							var d: int = p.items[i]
							var s := "p" if d > 0 else "m"
							if mode == "big":
								var sd := "pl" if d > 0 else "mi"
								voice.call("c%s_%d" % [sd, absi(d)] if p.coin else "%s_%d" % [sd, absi(d)])
								voice.call(("cnow_%d" if p.coin else "now_%d") % (v + d))
							elif mode == "num":
								voice.call("eq_%d_%s%d" % [v, s, absi(d)])
								voice.call("ask_%d_%s%d" % [v, s, absi(d)])
							else:
								voice.call("t_%s%d" % [s, absi(d)])
								voice.call("tis_%d" % ((v + d) % 720))
							var ch: Array = L.choices(mode, v, d, rng) if salt < 4 else [v + d, 0, 1]
							check(ch.size() == 3 and ch.has(v + d), "choices %s %d %d %s" % [tag, v, d, ch])
							v += d
					if v != p.target and salt < (8 if mode != "big" else 2):
						var f: Array = L.fix(mode, level, v, p.target, p.lo, p.hi, rng)
						check(f.size() <= 12 and L.solve(v, f, p.target, p.lo, p.hi) > 0, "second chance " + tag)
			check(seen.size() > (1 if level > 1 else 0), "variety %s %d" % [mode, level])
	print(n, " puzzles checked")
	# Play every level at every pace: once taking the right pieces, once grabbing everything
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var save = root.get_node("Save")
	var solid := 0
	for pace in ["wait", "slow", "fast"]:
		save.cfg.set_value("settings", "pace", pace)
		for guess in [true, false]:
			save.cfg.set_value("settings", "guess", guess)
			for mode in ["num", "clock", "big"]:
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
							var was: float = g.px
							g._process(1.0 / 60)
							# Solid things stay solid: the runner never overlaps a block it has not grabbed
							for it in g.items:
								if it.state in [0, 2] and absf(it.x - g.px) < g.hit() - 1.5 and g.lift() < g.piece_size(): solid += 1
							if g.px - was > 40: solid += 1
						var tag := "%s %d %s guess=%s smart=%s" % [mode, level, pace, guess, smart]
						check(g.state == "win", "played " + tag)
						if not smart: check(g.laps >= 1, "grabbing all misses " + tag)
						else: check(g.laps == 0, "first try " + tag)
						check((waited > 0) == (pace == "wait"), "waiting " + tag)
						g.finish(1)
	check(solid == 0, "runner went through a block %d times" % solid)
	await toys_test(main)
	await duo_test(main, save)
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
	for page in ["settings", "grown", "duo"]:
		main.open(page)
		await process_frame
	for m in ["num", "clock", "big"]:
		for i in 4:
			voice.call("story_%s_%d" % [m, i + 1])
			main.open("map", {mode = m, page = i})
			await process_frame
	var spoken := ["big", "saved", "duo", "race", "team", "both", "p1", "p2", "hold", "choose", "asktime", "gate", "almost", "boss", "bosswin", "shop", "poor", "settings", "yes0", "yes1", "yes2"]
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


## Real physics frames: balls must land on the ground, spread apart and stay out of solid blocks.
func toys_test(main) -> void:
	main.open("run", {mode = "num", level = 1, salt = 0})
	var g = main.screen
	g.set_process(false)
	var toys = g.toys
	while toys.loose.size() > 0: toys.remove(0)
	for i in 10: toys.body(Vector2(g.items[0].x - 160 + i * 3, -200 - i * 34), Vector2(140, 0), 15, "ball", Color.WHITE)
	for i in 240: await physics_frame
	var apart := true
	for a in toys.loose:
		var p: Vector2 = a.b.position
		check(p.y < -11 and a.b.linear_velocity.length() < 90, "ball came to rest above the ground, y %.1f" % p.y)
		var bx: Vector2 = toys.blocks[0].position
		check(absf(p.x - bx.x) > 65 + 11 or absf(p.y - bx.y) > 65 + 11, "ball outside the block")
		for b in toys.loose:
			if a != b and p.distance_to(b.b.position) < 25: apart = false
	check(toys.loose.size() == 10, "balls kept")
	check(apart, "balls do not overlap")

func duo_test(main, save) -> void:
	for pace in ["wait", "slow"]:
		save.cfg.set_value("settings", "pace", pace)
		save.cfg.set_value("settings", "guess", true)
		for together in [false, true]:
			for r in 16:
				main.open("duo")
				var h = main.screen
				h.set_process(false)
				h.picks = [r % 4, r / 4]
				h.team = together
				h.begin()
				h.waiting = 0
				for g in h.runs:
					g.frozen = false
					g.set_process(false)
				var steps := 0
				while h.stage == "play" and steps < 90000:
					steps += 1
					for g in h.runs:
						var skip: bool = not (g.hint_mask() & (1 << g.idx))
						if r % 2 == 0 and g.laps == 0: skip = false
						if g.state == "stop":
							# Press the real buttons with a finger
							var btn = g.choice_box.get_child(1 if skip else 0)
							h.touch(g.position + (btn.position + btn.size / 2) * g.scale)
						elif g.state == "guess": g.pick(g.answers.find(g.value + g.pending.d))
						elif pace != "wait" and skip and g.state == "run" and g.jump < 0 and g.ahead() < 300: g.tap()
						g._process(1.0 / 60)
				check(h.stage == "done", "two players finish %s team=%s %d" % [pace, together, r])
				if together: check(h.runs[0].value + h.runs[1].value == h.goal, "team number reached")
