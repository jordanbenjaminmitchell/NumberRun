extends SceneTree
## Run: godot --headless --fixed-fps 60 --script tests/test.gd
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
	await puzzle_test(main)
	mega_test(main, save)
	collect_test(main, save)
	await float_test(main)
	await beast_test(main, save)
	await frac_test(main, save)
	await meas_test(main, save)
	await tip_test(main, save)
	players_test(main, save)
	shape_test(main, save)
	battle_test(main, save)
	await times_test(main, save)
	await maker_test(main, save)
	await daily_test(main, save)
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
	var ids := {}
	for it in main.screen.ITEMS:
		ids[it[0] + "_" + it[1]] = it[2]
		check(it[2] > 0, "costs stars")
		if it[0] in ["hat", "face", "back"]: check(ResourceLoader.exists("res://art/%s_%s.png" % [it[0], it[1]]), "picture of " + it[1])
		elif it[0] == "shoes": check(load("res://scripts/Art.gd").SHOES.has(it[1]) or ResourceLoader.exists("res://art/shoe_%s.png" % it[1]), "shoes " + it[1])
	print("Shop: %d different things to buy" % ids.size())
	check(ids.size() == main.screen.ITEMS.size() and ids.size() >= 50, "at least 50 things to buy, all different")
	for it in main.screen.ITEMS:
		save.earn(60)
		main.screen.choose(it)
		check(save.wearing(it[0]) == it[1], "wear " + it[1])
		await process_frame
	for page in ["settings", "grown", "duo", "make", "daily", "stickers"]:
		main.open(page)
		await process_frame
	for m in ["num", "clock", "big", "puz", "times"]:
		for i in 4:
			voice.call("story_%s_%d" % [m, i + 1])
			main.open("map", {mode = m, page = i})
			await process_frame
	var spoken := ["times", "howmany", "countagain", "toofar", "notyet", "onemore", "build", "canwin", "needmore", "daily", "dailynext", "dailydone", "dailyall", "stickers", "puzzles", "do_balance", "do_stack", "do_launch", "equal", "tower", "tank", "balloon", "hint", "takeoff", "big", "saved", "duo", "race", "team", "both", "p1", "p2", "hold", "choose", "asktime", "gate", "almost", "boss", "bosswin", "shop", "poor", "settings", "yes0", "yes1", "yes2"]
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


## Every puzzle is solved with real physics, by tapping blocks and firing the cannon. Run with --fixed-fps 60.
func puzzle_test(main) -> void:
	var P = load("res://scripts/Puzzles.gd")
	var solved := 0
	for level in range(1, 25):
		var seen := {}
		for salt in 40:
			var p: Dictionary = P.make(level, salt)
			check(not p.is_empty() and P.solve(p.tray, p.need) > 0, "puzzle %d/%d can be solved" % [level, salt])
			seen[str(p)] = 1
		check(seen.size() > 5, "puzzle variety %d" % level)
		for salt in 3:
			main.open("puzzle", {level = level, salt = salt})
			var g = main.screen
			await physics_frame
			var tag := "puzzle %d/%d %s" % [level, salt, g.kind]
			var goal: int = g.pz.goal
			# A wrong total must never win
			for i in g.pz.tray.size():
				if g.pz.tray[i] > 0 and g.pz.tray[i] != g.pz.need:
					await put(g, i)
					for f in 120: await physics_frame
					check(g.state == "play", "wrong answer does not win " + tag)
					check(g.blocks[i].state == "out", "block stays where it was put %s n=%d" % [tag, g.pz.tray[i]])
					if g.kind == "balance":
						check(signf(g.tilt) == signf(g.weigh(1) - g.weigh(0)) and absf(g.tilt) > 0.04, "heavier side sinks " + tag)
					g.take_back(g.blocks[i])
					break
			for f in 60: await physics_frame
			var m: int = P.solve(g.pz.tray, g.pz.need)
			for pass_n in 2:
				for i in g.pz.tray.size():
					if m & (1 << i) and (g.pz.tray[i] > 0) == (pass_n == 0):
						await put(g, i)
						for f in 100: await physics_frame
			var left := 900
			while g.state == "play" and left > 0:
				left -= 1
				await physics_frame
			if g.state == "win": solved += 1
			check(g.state == "win", "%s wins, has %d of %d, states %s" % [tag, g.total(), goal, g.blocks.map(func(b): return b.state)])

	print(solved, " of 72 physics puzzles solved")
	check(solved == 72, "every physics puzzle solved")

func put(g, i: int) -> void:
	# Tap the block in the tray, exactly like a finger would
	g.down(g.blocks[i].home)
	g.up(g.blocks[i].home)
	if g.kind == "launch":
		g.aim = g.good_aim()
		check(g.lands(g.aim), "there is a good shot, level %d" % g.level)
		g.fire()
		for f in 60: await physics_frame


## Big Number: always reachable, never past the cap, and better picks get there sooner.
func mega_test(main, save) -> void:
	var M = load("res://scripts/Mega.gd")
	var saved: Dictionary = {}
	for n in [1, 9, 20, 99, 100, 101, 350, 1000, 1001, 12000, 250000, 999999, 1000000, 4250000, 4250007, 87000000, 999000000]:
		for full in [true, false]: for k in M.say_number(n, full): saved[k] = true
	for s in M.STEPS: saved[s[1]] = true
	for k in ["mega", "which", "m_win"]: saved[k] = true
	for n in range(1, 100): for k in ["w", "wm", "wk", "we"]: saved["%s_%d" % [k, n]] = true
	for n in range(1, 10): for k in ["wh", "whe"]: saved["%s_%d" % [k, n]] = true
	check(M.say_number(987654321) == ["wh_9", "wm_87", "wh_6", "wk_54", "wh_3", "we_21"], "reads the whole number %s" % [M.say_number(987654321)])
	check(M.say_number(987654321, false) == ["w_morethan", "wh_9", "wm_87"], "short way still works")
	check(M.say_number(200000) == ["wh_2", "wke"] and M.say_number(5000300) == ["wm_5", "whe_3"] and M.say_number(400002) == ["wh_4", "w_thousand", "we_2"], "round numbers read right")
	var back := {}
	for i in 100:   # spoken words always add back up to the number
		back["wm_%d" % i] = i * 1000000
		back["wk_%d" % i] = i * 1000
		back["we_%d" % i] = i
	for i in 3000:
		var n: int = [randi_range(1, 999), randi_range(1000, 999999), randi_range(1000000, 999999999)][i % 3]
		var sum := 0
		var hundreds := 0
		for k in M.say_number(n):
			if k.begins_with("whe_"): sum += int(k.trim_prefix("whe_")) * 100
			elif k.begins_with("wh_"): hundreds = int(k.trim_prefix("wh_")) * 100
			else:
				var unit: int = 1000000 if k.begins_with("wm") or k == "w_million" else (1000 if k.begins_with("wk") or k == "w_thousand" else 1)
				sum += hundreds * unit + back.get(k, 0)
				hundreds = 0
		check(sum == n, "spoken %d comes out as %d" % [n, sum])
	check(Save_on(save), "whole numbers are read by default")
	for k in saved: check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	check(M.commas(999999999) == "999,999,999" and M.commas(1000) == "1,000" and M.commas(100) == "100", "commas")
	check(M.words(4250007) == "4 million 250 thousand 7", "words")
	var used := {}
	for pace in ["wait", "slow", "fast"]:
		save.cfg.set_value("settings", "pace", pace)
		for smart in [true, false]:
			save.cfg.set_value("mega", "value", 1)
			save.cfg.set_value("mega", "picks", 0)
			main.open("mega")
			var g = main.screen
			g.set_process(false)
			g.rng.seed = 5
			var before := 1
			var steps := 0
			while g.state != "win" and steps < 400000:
				steps += 1
				g._process(1.0 / 60)
				if g.value != before:
					check(g.value > before and g.value <= M.CAP, "grows but never past the cap: %d to %d" % [before, g.value])
					before = g.value
				var choosing: bool = g.state == "stop" or pace != "wait" and g.state == "run" and g.asked and not g.committed and g.jump < 0
				if choosing:
					var up: bool = M.does(g.value, g.pair[1]) > M.does(g.value, g.pair[0])
					if up == smart: g.take(true)
					elif pace == "wait": g.take(false)
			check(g.state == "win" and g.value == M.CAP, "Big Number reaches the cap %s smart=%s value=%d" % [pace, smart, g.value])
			used[[pace, smart]] = g.picks
			print("Big Number %s smart=%s: %d blocks" % [pace, smart, g.picks])
	check(used[["wait", true]] < used[["wait", false]], "better picks win sooner")
	check(save.cfg.get_value("mega", "value") == 1, "starts over after a win")
	main.open("menu")


## Nothing on the scale may float. After every change, each settled block must rest on its pan or on another block, all the time.
func float_test(main) -> void:
	var looked := 0
	var bad_frames := 0
	for level in [1, 2, 3, 4, 5, 6, 19, 22]:
		for salt in 4:
			main.open("puzzle", {level = level, salt = salt})
			var g = main.screen
			var rng := RandomNumberGenerator.new()
			rng.seed = level * 10 + salt
			var kids: int = g.pz.tray.size()
			for f in 70: await physics_frame
			for turn in 9:
				var i := rng.randi_range(0, kids - 1)
				var b: Dictionary = g.blocks[i]
				if g.state != "play": break
				if b.state == "tray": g.use(b)
				elif b.state == "out": g.take_back(b)
				# Give it time to land, then watch every frame while the beam is still swinging
				for f in 75: await physics_frame
				for f in 60:
					await physics_frame
					for o in g.blocks:
						if o.state != "out" or not o.body: continue
						looked += 1
						var s := 0 if g.on_pan(o, 0) else (1 if g.on_pan(o, 1) else -1)
						if s < 0 or not g.supported(o, s): bad_frames += 1
	print("Scale: %d block positions checked, %d floating" % [looked, bad_frames])
	check(looked > 10000, "scale was really watched")
	check(bad_frames == 0, "no floating blocks, got %d" % bad_frames)

## Add It Up: only ever adds, every round ends, and the bigger picks make the bigger number.
func collect_test(main, save) -> void:
	var C = load("res://scripts/Collect.gd")
	var r := RandomNumberGenerator.new()
	for stage in 24:
		for i in 60:
			var a: Array = C.blocks_for(stage, r)
			check(a[0].n != a[1].n and a[0].n > 0 and a[1].n > 0, "two different adding blocks %d" % stage)
			for p in a: if p.has("parts"): check(p.parts[0] + p.parts[1] == p.n and p.parts[0] > 0 and p.parts[1] > 0, "joined blocks add up %s" % p)
	for k in ["addup", "add_go", "add_made", "add_best", "pl_6", "pl_11", "pl_12"]: check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	var made := {}
	for pace in ["wait", "slow", "fast"]:
		save.cfg.set_value("settings", "pace", pace)
		for guess in [true, false]:
			save.cfg.set_value("settings", "guess", guess)
			for smart in [true, false]:
				if save.cfg.has_section("add"): save.cfg.erase_section("add")
				for round_n in 4:
					main.open("collect")
					var g = main.screen
					g.set_process(false)
					g.rng.seed = 50 + round_n
					g.next_pair()
					var was: int = g.value
					var sum: int = was
					var seen: int = was
					var steps := 0
					var asked := 0
					while g.state != "win" and steps < 60000:
						steps += 1
						g._process(1.0 / 60)
						if g.state == "stop" or pace != "wait" and g.state == "run" and g.asked and not g.committed and g.jump < 0 and not g.ending:
							var up: bool = g.pair[1].n > g.pair[0].n
							if up == smart: g.take(true)
							elif pace == "wait": g.take(false)
						elif g.state == "guess" and g.jump < 0:
							asked += 1
							check(g.answers.has(g.value + g.pending.n) and g.answers.size() == 3, "right answer is offered")
							g.answer(g.answers[steps % 3])
						check(g.value >= seen, "the number never goes down")
						seen = g.value
					check(g.state == "win" and g.picks - g.start_picks == 12, "round %d ends, %s smart=%s, %s after %d" % [round_n, pace, smart, g.state, g.picks])
					check(g.value > was and save.cfg.get_value("add", "best") == g.value, "best number is kept")
					check((asked > 0) == (guess and round_n == 0), "small sums are asked only at the start, %d in round %d" % [asked, round_n])
					check(g.good == 12 if smart else g.good == 0, "picks are judged right %d" % g.good)
					made[[pace, guess, smart, round_n]] = g.value
				if smart: print("Add It Up %s: %d, %d, %d, %d" % [pace, made[[pace, guess, true, 0]], made[[pace, guess, true, 1]], made[[pace, guess, true, 2]], made[[pace, guess, true, 3]]])
			check(made[[pace, guess, true, 3]] > made[[pace, guess, false, 3]], "bigger picks make a bigger number")
	save.cfg.set_value("settings", "guess", true)
	save.cfg.set_value("settings", "pace", "wait")
	main.open("menu")

## Shapes and Fractions: every recipe is right, then every level is played, once cleanly and once with slips.
func frac_test(main, save) -> void:
	var K = load("res://scripts/FracKit.gd")
	var G = load("res://scripts/Geo.gd")
	var has := func(k: String): check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	# Fold lines: the good ones really match and the others really do not, measured by cutting and flipping
	for list in ["yes", "easy", "tricky"]:
		for e in K.FOLDS[list]:
			var s := Vector2(e[1], e[2])
			var m: bool = G.matches(G.shape(e[0], Vector2.ZERO, s), Vector2(e[3], e[4]) * s, Vector2.from_angle(deg_to_rad(e[5])))
			check(m == (list == "yes"), "fold line %s %s matches=%s" % [list, e, m])
	for k in G.HALVES: check(G.matches(G.shape(k, Vector2.ZERO, Vector2(200, 200)), Vector2.ZERO, Vector2(0, 1)), "cut-out opens evenly " + k)
	for food in ["pizza", "choc", "circle", "bar"]:
		for n in range(2, 9):
			var sizes: Array = []
			for i in n: sizes.append(G.area(G.part(food, Vector2.ZERO, 100, K.even(n), i)))
			check(sizes.max() - sizes.min() < sizes.max() * 0.01, "equal parts are equal %s %d" % [food, n])
	for name in K.PICTURES:
		var p: Dictionary = K.PICTURES[name]
		for b in p.bits: check(absf(b[1] - 50) + b[3] / 2 <= 56 and b[2] + b[4] / 2 <= 102 and b[2] - b[4] / 2 >= -4, "picture fits its sheet %s %s" % [name, b])
	# Every equal part has as many points as its neighbors, so parts can slide into each other's places
	for n in range(2, 9): for i in n: check(G.part("circle", Vector2.ZERO, 90, K.even(n), i).size() == G.part("circle", Vector2.ZERO, 90, K.even(n), 0).size(), "parts have the same points %d" % n)
	var rounds := 0
	for level in range(1, 31):
		var seen := {}
		for salt in 80:
			for q in K.make(level, salt).rounds:
				rounds += 1
				seen[q.key] = 1
				if q.line != "foldgo": has.call(q.line)
				match q.kind:
					"fair":
						for i in 3:
							var w: Array = q.cards[i]
							check(w.size() == q.n and (w.max() / w.min() < 1.01) == (i == q.right) and (i == q.right or w.max() / w.min() > 1.9), "one fair card %s" % [q.cards])
					"find":
						check(q.items.size() == 8 and q.items.filter(func(x): return x.ok).size() in [3, 4], "eight shapes %s" % q.key)
						for x in q.items:
							var sides: int = K.SIDES.get(x.shape, 1)
							check(x.ok == (K.name_of(x.shape) == q.want if q.want != "" else sides == q.sides), "shape marked right %s in %s" % [x.shape, q.key])
							if q.want in ["rectangle", "rhombus", "trapezoid"]: check(x.ok or x.shape != "square", "a square is never called wrong for " + q.want)
							has.call("it_" + K.name_of(x.shape))
					"fold": check(q.right >= 0 and q.answers[q.right] == 1 << int(q.n), "fold answer %s" % [q])
					"line":
						for i in 3:
							var e: Array = q.cards[i]
							var s := Vector2(e[1], e[2])
							check(G.matches(G.shape(e[0], Vector2.ZERO, s), Vector2(e[3], e[4]) * s, Vector2.from_angle(deg_to_rad(e[5]))) == (i == q.right), "one matching fold")
					"mirror": check(q.cards[q.right] == [q.shape, true] and q.cards.size() == 3, "mirror cards")
					"name":
						check(q.right >= 0 and q.answers.size() == 3 and q.a < q.b, "name answers %s" % [q])
						for i in 3: for j in i: check(q.answers[i][0] * q.answers[j][1] != q.answers[j][0] * q.answers[i][1], "no two answers are equal %s" % [q.answers])
						has.call("fn_%d_%d" % [q.a, q.b])
					"color":
						check(q.parts % int(q.b) == 0 and q.a < q.b, "can be colored %s" % q.key)
						has.call("fn_%d_%d" % [q.a, q.b])
					"add", "sub":
						check(q.a != q.c and q.n == (q.a + q.c if q.kind == "add" else q.a - q.c) and q.n >= 1 and q.n <= q.b, "same bottoms, different tops %s" % q.key)
						check(q.answers.size() == 3 and q.answers[q.right] == [q.n, q.b], "sum answers %s" % [q])
						for i in 3: for j in i: check(q.answers[i][0] * q.answers[j][1] != q.answers[j][0] * q.answers[i][1], "no two answers are equal %s" % [q.answers])
						if q.kind == "add": check(q.answers.has([q.n, q.b * 2]) , "adding the bottoms is offered as a slip %s" % [q.answers])
						for l in q.lines: has.call(l)
						if q.n < q.b: has.call("fn_%d_%d" % [q.n, q.b])
					"sizes":
						var x: Array = q.cards[0]
						var y: Array = q.cards[1]
						var d: float = float(x[0]) / x[1] - float(y[0]) / y[1]
						check(x[0] != y[0] and x[1] != y[1], "tops and bottoms both differ %s" % [q.cards])
						check(q.right == (2 if absf(d) < 0.0001 else (0 if d > 0 else 1)) and (q.tie or q.right < 2), "sizes %s right %d" % [q.cards, q.right])
						check(absf(d) < 0.0001 or absf(d) > 0.07, "the difference can be seen %s" % [q.cards])
						for z in q.cards: has.call("fn_%d_%d" % z)
					"compare":
						var x: Array = q.cards[q.right]
						var y: Array = q.cards[1 - q.right]
						check(x[0] * y[1] > y[0] * x[1], "more is more %s" % [q.cards])
						for z in q.cards: has.call("fn_%d_%d" % z)
		check(seen.size() >= 1, "rounds in level %d" % level)
	for k in ["fwhole", "samebottom", "countparts", "cmptie", "samesize", "cmplook", "story_frac_5", "whatpart", "shared", "notfair", "unequal", "found", "fillno", "filldone", "foldask", "foldno", "lineno", "lineyes", "openno", "nameno", "colorno", "cmpparts", "cmpsame", "it_half", "getup", "shapes"]: has.call(k)
	for d in K.DENS: has.call("fn_1_%d" % d)
	print(rounds, " shape and fraction rounds checked")
	# Most fractions have more than 1 on top. One half is the only one that can not.
	var tops := {one = 0, more = 0}
	var by_kind := {}
	var count_top := func(kind: String, f: Array):
		if f[1] == 2: return
		if not by_kind.has(kind): by_kind[kind] = [0, 0]
		by_kind[kind][0 if f[0] == 1 else 1] += 1
	for level in range(19, 31): for salt in 80: for q in K.make(level, salt).rounds:
		if q.kind in ["compare", "sizes"]: for f in q.cards: count_top.call(q.kind, f)
		else: count_top.call(q.kind, [q.get("n", q.a), q.b])
	var qr := RandomNumberGenerator.new()
	qr.seed = 9
	for page in [0, 3, 4]: for i in 300:
		var quiz: Dictionary = load("res://scripts/Quiz.gd").make("frac", page, qr)
		count_top.call("battle", quiz.choices[quiz.right])
	for kind in by_kind: check(by_kind[kind][1] > by_kind[kind][0] * 2, "most %s fractions have more than 1 on top %s" % [kind, by_kind[kind]])
	for n in range(2, 8): has.call("parts_%d" % n)
	print("Fractions with 1 on top, and with more: ", by_kind)
	var done := 0
	var kinds := {}
	for level in range(1, 31):
		for salt in 3:
			for clean in [true, false]:
				main.open("frac", {level = level, salt = salt})
				var g = main.screen
				g.set_process(false)
				await process_frame
				var steps := 0
				var slipped := -1
				while g.stage != "win" and steps < 30000:
					steps += 1
					g._process(1.0 / 30)
					if g.stage not in ["play", "ask"]: continue
					kinds[g.q.kind] = 1
					var slip: bool = not clean and slipped != g.round_i
					var before: int = g.slips
					if g.stage == "ask" and g.q.kind == "share":
						check(g.offered.has([g.asked, g.cuts]) and g.offered.size() == 3 and g.asked < g.cuts, "share answers %s" % [g.offered])
						if g.asked > 1: tops.more += 1
						else: tops.one += 1
						g.choose_fraction(g.offered.find([g.asked, g.cuts]))
						continue
					match g.q.kind:
						"share":
							var goal: int = g.q.n
							if slip: goal = g.q.n + 1
							elif not clean and g.q.n * 2 <= 8: goal = g.q.n * 2
							if g.cuts < goal: g.cut_more(1)
							elif g.cuts > goal: g.cut_more(-1)
							else:
								if slip: slipped = g.round_i
								check(press(g, "Share"), "share button")
						"fair", "line", "mirror", "compare", "sizes":
							if g.anim > 0.4 and (g.chosen < 0 or g.anim > 1.0):
								g.choose((g.q.right + 1) % g.q.cards.size() if slip else g.q.right)
								if slip:
									slipped = g.round_i
									check(g.slips == before + 1 and g.stage == "play", "a wrong card can be tried again " + g.q.kind)
						"find":
							for i in g.q.items.size():
								if slip and not g.q.items[i].ok:
									g.down(g.item_at(i))
									slipped = g.round_i
									check(g.slips == before + 1, "a wrong shape is noticed")
									break
								elif not slip and g.q.items[i].ok and g.got[i] == 0:
									g.down(g.item_at(i))
									break
						"fill":
							if g.fly.is_empty():
								for i in g.q.tray.size():
									var ok: bool = not g.used[i] and g.fits(g.q.tray[i], g.pieces()[g.filled])
									if ok != slip and not g.used[i]:
										g.down(g.tray_at(i))
										g.up(g.tray_at(i))
										if slip:
											slipped = g.round_i
											check(g.slips == before + 1 and g.fly.is_empty(), "a piece that does not fit goes back")
										break
						"fold":
							if g.stage == "play": g.fold()
							else:
								g.choose((g.q.right + 1) % 3 if slip else g.q.right)
								if slip: slipped = g.round_i
						"name", "add", "sub":
							g.choose_fraction((g.q.right + 1) % 3 if slip else g.q.right)
							if slip:
								slipped = g.round_i
								check(g.slips == before + 1, "a wrong fraction is noticed")
						"color":
							var n: int = g.q.a * g.q.parts / g.q.b + (1 if slip else 0)
							var have: int = g.on.count(true)
							var m: Array = g.model_at()
							for i in g.on.size():
								if g.on[i] == (have > n) and have != n:
									g.down(G.middle(G.part(g.q.food, m[0], m[1], K.even(g.q.parts), i)))
									break
							if g.on.count(true) == n and have == n:
								g.check_color()
								if slip:
									slipped = g.round_i
									check(g.slips == before + 1, "a wrong coloring is noticed")
				check(g.stage == "win", "shapes level %d/%d clean=%s stuck in %s %s" % [level, salt, clean, g.q.kind, g.stage])
				if g.stage == "win": done += 1
				check((g.slips == 0) == clean, "slips counted %d clean=%s" % [g.slips, clean])
				g.finish(3)
				if level % 6 == 0: check(main.where == "battle", "a battle follows level %d" % level)
	print(done, " of 180 shape and fraction games finished, %d kinds of round" % kinds.size())
	check(done == 180 and kinds.size() == 13, "all shape and fraction games")
	print("Fair shares about one part: %d, about more: %d" % [tops.one, tops.more])
	check(tops.more > tops.one, "fair shares are mostly about more than one part")

## The Measuring World: every recipe is right and in imperial units, then every level is played with the real tools.
func meas_test(main, save) -> void:
	var K = load("res://scripts/MeasKit.gd")
	var has := func(k: String): check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	var art := func(k: String): check(ResourceLoader.exists("res://art/%s.png" % k), "art " + k)
	for k in K.LONG.keys() + K.FEET.keys(): art.call("long_" + k)
	for k in K.POUNDS.keys() + K.SCALE.keys() + K.OUNCES.keys(): art.call("w_" + k)
	for k in K.TOOLS.values(): art.call("tool_" + k)
	for k in K.GRAPH: art.call("sticker_" + k)
	# One gallon is 4 quarts, 8 pints, 16 cups
	check(K.TRADE.cp[2] == 2 and K.TRADE.pq[2] == 2 and K.TRADE.qg[2] == 4 and K.TRADE.cq[2] == K.TRADE.cp[2] * K.TRADE.pq[2], "cups, pints, quarts, gallons")
	check(K.halves(9) == "4 1/2" and K.halves(1) == "1/2" and K.halves(8) == "4", "halves")
	var rounds := 0
	for level in range(1, 25):
		for salt in 80:
			for q in K.make(level, salt).rounds:
				rounds += 1
				if q.kind == "graph": for l in q.lines: has.call(l)
				else: has.call(q.line)
				if not q.answers.is_empty():
					check(q.right >= 0 and q.right < q.answers.size() and q.answers.size() in [3, 4], "measure answers %s" % [q])
					for i in q.answers.size(): for j in i: check(str(q.answers[i]) != str(q.answers[j]), "different answers %s" % [q.answers])
				match q.kind:
					"longer":
						var l: Array = q.cards.map(func(c): return c[1])
						check(l[q.right] == (l.min() if q.small else l.max()) and l.max() - l.min() >= 4, "one clear length %s" % [q.cards])
						for v in l: has.call("in_%d" % v)
					"tile", "lineup", "cut":
						check(q.n >= 1 and q.n <= 12, "fits a one foot ruler %s" % q.key)
						has.call("in_%d" % q.n)
					"read":
						check(q.from + q.h / 2.0 <= 12 and q.h >= 1 and q.answers[q.right] == q.h, "fits the ruler %s" % q.key)
						has.call("in_%d" % (q.h / 2) if q.h % 2 == 0 else "inh_%d" % (q.h / 2))
					"feet":
						check(q.n >= 2 and q.n <= 10, "feet %s" % q.key)
						has.call("ft_%d" % q.n)
					"heavier": check((K.POUNDS[q.cards[q.right]] < K.POUNDS[q.cards[1 - q.right]]) == q.light, "heavier is heavier %s" % [q.cards])
					"weigh":
						has.call("lb_%d" % q.n)
						check(q.sizes.has(1) and q.n <= 20 and q.n >= 2, "can be balanced %s" % q.key)
					"dial":
						has.call("%s_%d" % [q.unit, q.n])
						check(q.answers[q.right] == q.n and q.n <= q.top and q.unit in ["lb", "oz"], "dial %s" % q.key)
					"best": check(q.cards[q.right] == K.BEST[q.of][1], "sensible answer %s" % q.key)
					"more":
						var z: Array = q.cards.map(func(c): return K.VESSELS.find(c))
						check(z[q.right] == (z.min() if q.least else z.max()), "holds more %s" % q.key)
					"pour", "level":
						check(q.h >= 1 and q.h <= q.top * 2 and (q.half or q.h % 2 == 0), "cups %s" % q.key)
						has.call("cup_%d" % (q.h / 2) if q.h % 2 == 0 else "cuph_%d" % q.h)
					"trade":
						check(q.answers[q.right] == K.TRADE[q.of][2], "trade")
						has.call("did_" + q.of)
					"tool": check(q.cards[q.right] == K.TOOLS[q.ask] and q.cards.size() == 3, "tool")
					"temp", "set", "wear":
						check(q.n >= 0 and q.n <= 100, "degrees")
						if q.kind != "wear": has.call("deg_%d" % q.n)
						else: check((q.n < 40) == (q.cards[q.right] == "hat_beanie") and (q.n < 40 or q.n > 80), "dress for the weather")
					"graph":
						check(q.counts.max() <= 8 and q.counts.min() >= 1, "graph fits")
						for i in 4: for j in i: check(q.counts[i] != q.counts[j], "no ties in a graph")
						if q.ask == "count": check(q.counts.has(q.answers[q.right]), "graph count")
						if q.ask == "most": check(q.counts[q.right] == (q.counts.min() if q.least else q.counts.max()), "graph most")
	for k in ["measure", "howmany", "offset", "tilefew", "tilemany", "yard", "measno", "heavyno", "weighover", "bestno", "bestyes", "holdno", "pourno", "wearno", "brr", "hot", "graphno", "toolno", "rulertool", "scaletool", "cuptool", "thermotool", "cutno", "whoplays", "newplayer", "hello"]: has.call(k)
	print(rounds, " measuring rounds checked")
	var done := 0
	var kinds := {}
	for level in range(1, 25):
		for salt in 3:
			for clean in [true, false]:
				main.open("meas", {level = level, salt = salt})
				var g = main.screen
				g.set_process(false)
				await process_frame
				var steps := 0
				var slipped := -1
				var slips := 0
				while g.stage != "win" and steps < 30000:
					steps += 1
					g._process(1.0 / 30)
					if g.stage not in ["play", "ask"]: continue
					var q: Dictionary = g.q
					kinds[q.kind] = 1
					var slip: bool = not clean and slipped != g.round_i and q.kind != "weigh" and not (q.kind in ["lineup", "trade"] and g.stage == "play")
					var before: int = g.slips
					if g.stage == "ask" or q.kind in g.ANSWERS: g.pick((q.right + 1) % q.answers.size() if slip else q.right)
					elif q.kind in g.CARDS or q.kind == "heavier":
						if g.anim < 0.4 or g.chosen >= 0 and g.anim < 1: continue
						g.choose((q.right + 1) % q.cards.size() if slip else q.right)
					elif q.kind == "lineup":
						if absf(g.slide) > 0: g.nudge(-0.5 * signf(g.slide))
						continue
					elif q.kind == "weigh":
						if g.total() < q.n:
							var best := 1
							for v in q.sizes: if v <= q.n - g.total(): best = v
							if not clean and g.total() == 0 and slipped != g.round_i:
								best = q.sizes[-1]
								slipped = g.round_i
							g.add_weight(best)
						elif g.total() > q.n: g.take_weight()
						continue
					elif q.kind == "trade":
						g.pour_one()
						continue
					else:
						var goal: int = q.h if q.kind == "pour" else q.n
						var by: int = 10 if q.kind == "set" else (2 if q.kind == "pour" and not q.half else 1)
						if slip: goal += by if goal + by <= {tile = 12, cut = 12, feet = 10, set = 100}.get(q.kind, int(q.get("top", 0)) * 2) else -by
						if g.n != goal:
							g.change(by * signi(goal - g.n))
							continue
						g.done()
					if slip:
						slipped = g.round_i
						slips += 1
						check(g.slips == before + 1 and g.stage != "pause", "a slip is noticed %s" % q.key)
				check(g.stage == "win", "measuring level %d/%d clean=%s stuck in %s %s" % [level, salt, clean, g.q.key, g.stage])
				if g.stage == "win": done += 1
				check(g.slips == slips, "slips counted %d of %d in level %d" % [g.slips, slips, level])
				g.finish(3)
				if level % 6 == 0: check(main.where == "battle", "a battle follows measuring %d" % level)
	print(done, " of 144 measuring games finished, %d kinds of round" % kinds.size())
	check(done == 144 and kinds.size() == 19, "all measuring games, %s" % [kinds.keys()])

## Each player has their own things, and a code brings one player to a new phone without touching anyone else.
func players_test(main, save) -> void:
	check(save.players() == [1] and save.who == 1, "one player to begin with")
	save.earn(41)
	save.set_buddy("ocean")
	save.note("6+7", true)
	var rich: int = save.wallet()
	var art = root.get_node("Art")
	art.paint["4"].fill(Color.RED)
	art.keep("4")
	var two: int = save.add_player(5, "  Christopher J  ")
	check(two == 2 and save.name_of(2) == "Christopher J" and save.face(2) == 5, "player two %s" % save.name_of(2))
	save.switch_to(2)
	check(save.wallet() == 0 and save.stars("num", 1) == 0 and not save.facts().has("6+7"), "a new player starts fresh")
	check(art.paint["4"].get_pixel(200, 200).a == 0, "a new player has clean numbers")
	save.earn(7)
	main.open("menu")
	save.switch_to(1)
	check(save.wallet() == rich and save.facts().has("6+7") and art.paint["4"].get_pixel(200, 200).r > 0.9, "player one kept everything")
	var code: String = save.to_code()
	check(code.length() < 40000, "code can be sent, %d letters" % code.length())
	var three: int = save.from_code("Here you go!\n" + code.left(90) + "\n" + code.substr(90) + "\nLove, Dad")
	check(three == 3, "code makes a new player")
	save.switch_to(3)
	check(save.wallet() == rich and save.facts().has("6+7"), "the code brought the stars and facts")
	save.earn(5)
	save.switch_to(1)
	check(save.wallet() == rich, "the first player is not touched by a code")
	var bad_codes: Array = ["", "hello", "NJ1.50.AAAA.000000", code.left(code.length() / 2), code.replace("NJ1.", "NJ2."), code.left(40) + "A" + code.substr(41), "NJ1.99999999.AAAA.123456"]
	for c in bad_codes: check(save.from_code(c) == 0 or c == code, "bad code is refused")
	check(save.players().size() == 3, "bad codes add nobody")
	check(save.add_player(9, "") == 4 and save.name_of(4) == "Player 4" and save.add_player(8, "x") == 0, "room for four")
	check(save.from_code(code) == 0, "no fifth player from a code")
	for screen in ["players", "menu", "grown"]:
		main.open(screen)
		check(main.where == screen, "opens " + screen)
	main.screen.tab = "players"
	main.screen.build()
	save.switch_to(2)
	save.remove_player(2)
	check(save.who == 1 and save.players() == [1, 3, 4], "removing the current player goes back to the first")
	save.remove_player(1)
	check(save.players().has(1), "player one stays")
	check(save.add_player(2, "New") == 2, "the empty place is used again")
	save.switch_to(2)
	check(save.wallet() == 0, "nothing is left over from before")
	save.switch_to(1)
	for i in [2, 3, 4]: save.remove_player(i)
	art.paint["4"].fill(Color(0, 0, 0, 0))
	art.keep("4")
	print("Players: code is %d letters" % code.length())
	main.open("menu")

## Shape Names: 27 shapes, every name and fact is spoken, no choice is ever secretly right, and both games can be learned to the end.
func shape_test(main, save) -> void:
	var K = load("res://scripts/ShapeKit.gd")
	var S = load("res://scripts/Shapes.gd")
	check(K.ORDER.size() == 27 and K.FLAT.size() == 17 and K.SOLID.size() == 10, "27 shapes")
	for k in K.ORDER:
		check(K.FLAT.has(k) != K.SOLID.has(k), "flat or solid " + k)
		for v in ["sn", "sf", "sq", "so"]: check(ResourceLoader.exists("res://voice/%s_%s.mp3" % [v, k]), "voice %s_%s" % [v, k])
		check(S.facts_for(k).size() >= 2, "facts " + k)
		if K.is_solid(k):
			var m: Dictionary = K.mesh(k)
			if m.v.size() > 0:
				# Count edges, then check faces + corners = edges + 2, and compare with what the book says
				var edges := {}
				for f in m.f: for i in f.size(): edges[[mini(f[i], f[(i + 1) % f.size()]), maxi(f[i], f[(i + 1) % f.size()])]] = 1
				check(m.v.size() + m.f.size() == edges.size() + 2, "solid is closed " + k)
				var told: Array = S.facts_for(k)
				check(int(told[0]) == m.f.size() and int(told[1]) == edges.size() and int(told[2]) == m.v.size(), "book counts right %s %s" % [k, told])
		else:
			var sides := {triangle = 3, right_triangle = 3, square = 4, rectangle = 4, rhombus = 4, parallelogram = 4, trapezoid = 4, kite = 4, pentagon = 5, hexagon = 6, octagon = 8, star = 10}
			if sides.has(k):
				check(K.outline(k).size() == sides[k], "side count " + k)
				check(int(S.facts_for(k)[0]) == sides[k] or k == "star", "book sides " + k)
	for v in ["shapebook", "whatshape", "shapeor", "shapestar", "shapeall", "findshape", "nameshape", "shaperound"]: check(ResourceLoader.exists("res://voice/%s.mp3" % v), "voice " + v)
	var r := RandomNumberGenerator.new()
	for k in K.ORDER:
		for n in [6, 14, 27]:
			for finding in [true, false]:
				for i in 12:
					var o: Array = K.others(k, K.ORDER.slice(0, n), 3, finding, r)
					check(o.size() == 3 and not o.has(k), "three other shapes for " + k)
					for x in o: check(not K.is_a(x, k) if finding else not K.is_a(k, x), "%s is not a wrong answer for %s" % [x, k])
	for k in K.ORDER: if save.cfg.has_section_key("facts", K.title(k)): save.cfg.erase_section_key("facts", K.title(k))
	main.open("shapes")
	var g = main.screen
	g.set_process(false)
	for k in K.ORDER: g.show_one(k)
	check(g.open == K.ORDER[26], "book turns to the last shape")
	var rounds := 0
	for n in 60:
		var tab: String = ["find", "name"][n % 2]
		g.go(tab)
		var steps := 0
		while g.state != "done" and steps < 4000:
			steps += 1
			if g.state == "ask":
				check(g.cards.has(g.ask) and g.cards.size() == (4 if tab == "find" else 3), "cards hold the answer")
				if n % 10 == 3 and g.tried.is_empty(): g.pick((g.cards.find(g.ask) + 1) % g.cards.size())
				else: g.pick(g.cards.find(g.ask))
			g._process(0.3)
		check(g.state == "done", "shape round ends " + tab)
		rounds += 1
		if K.known_count() == 27: break
	check(K.known_count() >= 25, "shapes can all be learned, %d known after %d rounds" % [K.known_count(), rounds])
	print("Shape Names: %d of 27 known after %d rounds" % [K.known_count(), rounds])
	main.open("menu")

## Every kind of battle question is right, and every battle can be won at every speed, with or without misses.
func battle_test(main, save) -> void:
	var Q = load("res://scripts/Quiz.gd")
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var has := func(k: String): check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	var asked := 0
	for mode in Q.MODES:
		for page in load("res://scripts/Levels.gd").pages(mode):
			var seen := {}
			for i in 400:
				var q: Dictionary = Q.make(mode, page, r, {"8+5": true, "13-4": true, "3\u00d74": true, "clock+30": true, "1/4": true, "7+15": true} if i % 2 else {})
				asked += 1
				seen[q.text + str(q.pic) + str(q.choices)] = 1
				check(q.right >= 0 and q.choices.size() >= 2 and q.choices.size() <= 3, "battle question %s %d %s" % [mode, page, q])
				for a in q.choices.size(): for b in a: check(str(q.choices[a]) != str(q.choices[b]), "different answers %s" % [q.choices])
				for k in q.lines + q.why_lines: has.call(k)
				if q.pic.has("hint"):
					var right: int = q.choices[q.right]
					if " + ? = " in q.text: check(right == q.pic.d and str(q.text).ends_with(str(q.pic.a + right)), "missing number %s" % q.text)
					elif mode == "times": check(right == q.pic.a * q.pic.d, "times %s" % q.text)
					else: check(right == q.pic.a + q.pic.d and right >= 0 and right <= 100, "sum %s" % q.text)
			check(seen.size() > 8, "battle variety %s %d has %d" % [mode, page, seen.size()])
	for w in ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]: has.call("vs_" + w)
	for k in ["battle", "arena", "fizzle", "super", "bwin", "friends", "locked", "near", "getup"]: has.call(k)
	print(asked, " battle questions checked")
	var won := 0
	var fights := 0
	for pace in ["wait", "slow", "fast"]:
		save.cfg.set_value("settings", "pace", pace)
		for mode in Q.MODES + ["arena"]:
			for part in (4 if mode == "arena" else load("res://scripts/Levels.gd").pages(mode)):
				for clean in [true, false]:
					fights += 1
					if mode == "arena": main.open("battle", {arena = ["meadow", "farm", "space", "ocean"][part], level = 1})
					else: main.open("battle", {mode = mode, level = part * 6 + 6, stars = 2})
					var g = main.screen
					g.set_process(false)
					var steps := 0
					var last_hits := 0
					while g.state != "win" and steps < 30000:
						steps += 1
						step(g)
						check(g.hits >= last_hits and g.hits <= g.need, "hits only go up")
						last_hits = g.hits
						if g.state == "ask" and g.st > (0.2 if steps % 7 else 12.0):
							var n: int = g.q.choices.size()
							g.pick(g.q.right if clean or g.out.size() > 0 else (g.q.right + 1) % n)
					check(g.state == "win" and g.hits == g.need, "battle won %s %s %d clean=%s, %s after %d hits" % [pace, mode, part, clean, g.state, g.hits])
					if g.state == "win": won += 1
					check((g.misses == 0) == clean, "misses counted")
					for i in 200: step(g)
					check(absf(g.beast.lean) < 0.01, "the beast gets up again")
					g.finish()
	save.cfg.set_value("settings", "pace", "wait")
	print(won, " of %d battles won" % fights)
	main.open("arena")
	main.open("menu")

## Hit every beast with a cannon ball and with a dropped block. It must react, and the math must not change.
func beast_test(main, save) -> void:
	var B = load("res://scripts/Beast.gd")
	var hit := 0
	var worlds := ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]
	for w in worlds:
		check(ResourceLoader.exists("res://art/monster_%s_dizzy.png" % w), "dizzy picture " + w)
		for kind in ["launch", "stack", "balance"]:
			main.open("puzzle", {custom = {kind = kind, target = 7, pieces = [3, 4, 5], world = w, boss = true}, custom_i = -1})
			var g = main.screen
			var tag := "%s %s" % [w, kind]
			for f in 40: await physics_frame
			check(g.beast != null and g.beast.world == w, "beast is there " + tag)
			for go in 2:
				var before: int = g.beast.hits
				var was: int = g.total()
				if kind == "launch":
					g.use(g.blocks[go])
					# Point straight at its face
					g.aim = (g.beast.area(g.beast_at).get_center() - g.gun).normalized() * 600 + Vector2(0, -20)
					var pts: PackedVector2Array = g.path(g.aim)
					check(pts.size() > 0 and g.on_beast(pts[pts.size() - 1]) and not g.lands(g.aim), "the dotted line shows the hit " + tag)
					g.fire()
				else:
					g.down(g.blocks[go].home)
					var over: Vector2 = g.beast.area(g.beast_at).get_center()
					g.held.pos = over
					g.up(over)
				var saw := false
				for f in 260:
					await physics_frame
					if g.beast.hits > before and g.beast.dizzy > 1: saw = true
					check(absf(g.beast.sq) <= 0.43 and absf(g.beast.tip) <= 0.51, "beast keeps its shape " + tag)
					if kind != "launch" and g.total() != was: check(false, "a tossed block is never counted " + tag)
				check(saw, "beast gets dizzy %s, hits %d" % [tag, g.beast.hits])
				if saw: hit += 1
				if kind != "launch" or not g.in_tank(g.blocks[go]): check(g.blocks[go].state == "tray", "block comes back to the tray %s is %s" % [tag, g.blocks[go].state])
				check(g.state == "play", "still playing " + tag)
			check(g.beast.dizzy < 3.6, "dizzy wears off " + tag)
	# Every cannon level has a beast to aim at, and the number on the side can be bonked too
	for level in range(13, 25):
		main.open("puzzle", {level = level})
		if main.screen.kind == "launch": check(main.screen.beast != null, "cannon %d has a beast" % level)
	main.open("puzzle", {level = 1})
	var g2 = main.screen
	for f in 30: await physics_frame
	g2.down(g2.blocks[0].home)
	g2.up(g2.pal.area(g2.pal_at, 150).get_center())
	for f in 200: await physics_frame
	check(g2.pal.hits >= 1 and g2.blocks[0].state == "tray", "the number gets bonked")
	g2.down(g2.pal.area(g2.pal_at, 150).get_center())
	for k in ["bonk0", "bonk1", "bonk2", "bonk3", "tickle0", "tickle1"]: check(ResourceLoader.exists("res://voice/%s.mp3" % k), "voice " + k)
	print(hit, " of 42 beast bonks landed")
	check(hit == 42, "every bonk lands")

func Save_on(save) -> bool: return save.on("fullnum", true)

func press(g, label: String, icon := "") -> bool:
	for b in g.box.get_children():
		if b is Button and not b.is_queued_for_deletion() and (label != "" and b.label == label or label == "" and b.icon_name == icon):
			b.pressed.emit()
			return true
	return false

func times_test(main, save) -> void:
	var K = load("res://scripts/TimesKit.gd")
	var done := 0
	for level in range(1, 25):
		var seen := {}
		for salt in 60:
			var q: Dictionary = K.make(level, salt)
			seen[str([q.a, q.b, q.rounds])] = 1
			check(q.n == q.a * q.b and q.a in [2, 3, 4, 5, 6] and q.b in [2, 3, 4, 5, 6, 10], "times fact %d %s" % [level, q])
			if q.kind == "hops":
				check(q.cards.has(q.b) and q.cards.size() >= 2, "hop cards %d %s" % [level, q])
				for c in q.cards: if c != q.b: check(q.n % c != 0, "wrong hop size misses %d %s" % [level, q])
			for f in [[q.a, q.b]] + q.rounds:
				for k in ["gr", "ar", "rows", "tm", "tq"]: check(ResourceLoader.exists("res://voice/%s_%d_%d.mp3" % [k, f[0], f[1]]), "voice %s %s" % [k, f])
				for k in ["any", "hop"]: check(ResourceLoader.exists("res://voice/%s_%d.mp3" % [k, f[0] * f[1]]), "voice %s %s" % [k, f])
				var ch: Array = K.choices(f[0], f[1], RandomNumberGenerator.new())
				check(ch.size() == 3 and ch.has(f[0] * f[1]), "times choices %s" % [ch])
		check(seen.size() > 2 or level < 3 or level == 4, "times variety %d has %d" % [level, seen.size()])
		for salt in 2:
			for clean in [true, false]:
				main.open("times", {level = level, salt = salt})
				var g = main.screen
				g.set_process(false)
				await process_frame
				var steps := 0
				var slipped := false
				while g.state != "win" and steps < 20000:
					steps += 1
					g._process(1.0 / 30)
					if g.state == "build":
						match g.kind:
							"groups": for i in g.a: if g.state == "build" and g.eggs[i] < g.b: g.change(i, 1)
							"array":
								if not clean and not slipped:
									slipped = true
									g.plant()
									check(g.state == "build" and g.slips + int(g.q.ask == "any") >= 1, "wrong field is not accepted %d" % level)
								while g.rows < g.a: g.resize_field(1, 0)
								while g.cols < g.b: g.resize_field(0, 1)
								check(press(g, "Plant"), "plant button")
							"hops":
								if g.hop_t < 0:
									var use: int = g.b
									if not clean and not slipped and g.size_b == 0:
										slipped = true
										for c in g.q.cards: if c != g.b: use = c
									if g.size_b: use = g.size_b
									check(press(g, "Hop %d" % use), "hop button")
					elif g.state == "ask":
						var right: int = g.groups() * g.each()
						if not clean and g.kind in ["groups", "facts"] and not slipped:
							slipped = true
							for v in g.answers: if v != right and g.state == "ask": g.answer(v)
							check(g.state == "count" and g.slips == 1, "a wrong answer counts again %d" % level)
						else: check(press(g, str(right)), "answer button %d" % level)
				check(g.state == "win", "times level %d/%d clean=%s ends in %s" % [level, salt, clean, g.state])
				if clean: check(g.slips == 0, "clean run has no slips")
				if g.state == "win": done += 1
				g.finish(3)
	print(done, " of 96 times table games finished")
	check(done == 96, "all times table games")

func maker_test(main, save) -> void:
	var M = load("res://scripts/Maker.gd")
	var P = load("res://scripts/Puzzles.gd")
	var L = load("res://scripts/Levels.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var good := 0
	for i in 200:
		var m: Dictionary = M.fresh()
		m.kind = ["run", "balance", "stack", "launch"][i % 4]
		m.world = M.WORLDS[i % 7]
		m.boss = i % 3 == 0
		m.start = rng.randi_range(0, 20)
		m.pieces = []
		for k in rng.randi_range(0, 6): m.pieces.append(rng.randi_range(1, 10) * (-1 if rng.randf() < 0.3 else 1))
		M.tidy(m)
		if not M.ready_to_play(m): continue
		good += 1
		if m.kind == "run": check(L.solve(m.start, m.pieces, m.target, 0, 20) > 0, "home-made run can be won %s" % m)
		else: check(P.solve(m.pieces, m.target) > 0, "home-made puzzle can be won %s" % m)
	check(good > 120, "most home-made levels are playable")
	# Build one through the screen, then beat one of each kind
	save.keep_made([])
	main.open("make")
	var g = main.screen
	await process_frame
	g.get_children().filter(func(b): return b is Button and b.label == "New" and not b.is_queued_for_deletion())[0].pressed.emit()
	await process_frame
	await process_frame
	check(save.made().size() == 1 and g.page == "edit", "new level opens")
	for kind in ["run", "balance", "stack", "launch"]:
		g.it = {kind = kind, world = "farm", start = 3, pieces = [4, 2, 5, 3] if kind == "stack" else [4, 2, -1, 3], target = 9 if kind == "stack" else (8 if kind == "run" else 5), boss = true}
		g.store()
		await process_frame
		await process_frame
		save.cfg.set_value("settings", "pace", "wait")
		save.cfg.set_value("settings", "guess", false)
		var before: int = save.stars("num", 17)
		g.play()
		var r = main.screen
		if kind == "run":
			r.set_process(false)
			var n := 0
			while r.state != "win" and n < 60000:
				n += 1
				if r.state == "stop":
					if r.hint_mask() & (1 << r.idx): r.take()
					else: r.tap()
				r._process(1.0 / 60)
		else:
			for f in 60: await physics_frame
			var mask: int = P.solve(r.pz.tray, r.pz.need)
			for order in 2:
				for i in 4:
					if mask & (1 << i) and (r.pz.tray[i] > 0) == (order == 0):
						await put(r, i)
						for f in 100: await physics_frame
			for f in 500: if r.state == "play": await physics_frame
		check(r.state == "win", "home-made %s can be beaten, state %s" % [kind, r.state])
		check(save.stars("num", 17) == before, "home-made levels leave the map alone")
		r.finish(3)
		r.to_map()
		await process_frame
		g = main.screen
		check(main.where == "make" and g.page == "edit" and g.edit == 0, "back to the builder")
	save.keep_made([])

func daily_test(main, save) -> void:
	for k in ["daily", "stickers"]: if save.cfg.has_section(k): save.cfg.erase_section(k)
	var d: Dictionary = save.daily()
	check(d.plan.size() == 5 and d.done == 0 and d == save.daily(), "a plan that stays the same all day")
	for i in 5:
		main.open("daily")
		await process_frame
		var s: Dictionary = save.daily().plan[i]
		check(s.level >= 1 and s.level <= Levels.count(s.mode), "daily level %s %d" % [s.mode, s.level])
		main.screen.go()
		check(main.tour and main.where == s.go, "stop %d starts %s" % [i, s.go])
		await process_frame
		main.screen.finish(3)
		check(save.daily().done == i + 1, "stop %d is ticked off" % i)
	main.open("daily")
	await process_frame
	var offer: Array = save.sticker_offer()
	check(offer.size() == 3 and offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2], "three different stickers")
	save.take_sticker(offer[1])
	save.take_sticker(offer[0])
	check(save.stickers() == [offer[1]], "one sticker a day")
	for id in save.STICKERS: check(ResourceLoader.exists("res://art/sticker_%s.png" % id), "sticker picture " + id)
	# The book: tap to place, drag to move, tap to resize, drag back to the tray
	main.open("stickers")
	await process_frame
	var b = main.screen
	var from: Vector2 = b.slot(0)
	b.down(from)
	b.up(from)
	await process_frame
	await process_frame
	check(b.placed.size() == 1 and b.placed[0].id == offer[1] and not b.tray.has(offer[1]), "sticker placed")
	var p: Vector2 = b.at(b.placed[0])
	b.down(p)
	b.held.p = Vector2(300, 300)
	b.up(Vector2(300, 300))
	await process_frame
	await process_frame
	check(b.at(b.placed[0]).distance_to(Vector2(300, 300)) < 2, "sticker moved")
	b.down(Vector2(300, 300))
	b.up(Vector2(300, 300))
	check(b.placed[0].s == 1.6, "sticker grew")
	main.open("stickers")
	b = main.screen
	await process_frame
	check(b.placed.size() == 1, "page is remembered")
	b.down(b.at(b.placed[0]))
	b.held.p = Vector2(300, b.size.y - 60)
	b.up(Vector2(300, b.size.y - 60))
	await process_frame
	await process_frame
	check(b.placed.is_empty() and b.tray.has(offer[1]), "sticker back in the tray")
	# The weekly page
	var w: Array = save.week()
	check(w.size() == 7 and w[6].date == save.today(), "the week ends today, %s" % w[6].date)
	for i in 6: check(w[i].date < w[i + 1].date, "days in order")
	var K = load("res://scripts/Know.gd")
	for i in 3: K.note(save.cfg, "6×6", true, "knowfact", K.now() - 1)
	for i in 3: save.note("6×6", true)
	check(save.newly_solid().has("6×6"), "newly solid")
	for i in 2: save.note("6×6", false)
	check(not save.newly_solid().has("6×6") and save.shaky().has("6×6"), "a miss makes it shaky again")
	check(save.week()[6].tries >= 4 and save.week()[6].right >= 3 and save.week()[6].levels > 0, "today is logged")
	for tab in ["week", "facts", "cheers"]:
		main.open("grown", {tab = tab})
		await process_frame

## One moment of a battle, with any Remember card tapped away as soon as it opens.
func step(g) -> void:
	g._process(1.0 / 30)
	for c in g.get_children():
		if c.has_method("shows_answer") and not c.is_queued_for_deletion():
			c._process(1.0 / 30)
			if c.up: c.close()

## Runs the game until a Remember card opens, and gives it back.
func card(main) -> Node:
	for i in 700:
		await process_frame
		for c in main.screen.get_children(): if c.has_method("shows_answer") and c.up: return c
	return null

func open_cards(main) -> int:
	return main.screen.get_children().filter(func(c): return c.has_method("shows_answer") and not c.is_queued_for_deletion()).size()

## A miss is always heard: the quick word first, then the reminder. The game waits for it, and each idea comes once a level.
func tip_test(main, save) -> void:
	var T = load("res://scripts/Tip.gd")
	var sound = root.get_node("Sound")
	save.cfg.set_value("settings", "voice", true)
	for k in T.SAY: check(ResourceLoader.exists("res://voice/tip_%s.mp3" % k), "reminder is spoken " + k)
	var used := {}
	for mode in ["frac", "meas"]:
		var K = load("res://scripts/%s.gd" % ("FracKit" if mode == "frac" else "MeasKit"))
		for level in range(1, K.LIST.size() + 1):
			for q in K.make(level, 1).rounds:
				var id: String = T.for_round(q)
				check(id == "" or T.SAY.has(id), "reminder exists %s %s" % [q.kind, id])
				if id == "" or used.has(id): continue
				used[id] = 1
				main.open(mode, {level = level, salt = 1})
				var g = main.screen
				g.begin(K.make(level, 1).rounds.find(q))
				for i in 400:
					await process_frame
					if g.stage == "play": break
				g.wrong("nameno", "test")
				check(sound.voice.stream.resource_path.contains("nameno"), "the quick word comes at once " + id)
				var c = await card(main)
				check(c != null and c.key == id, "a reminder opens for %s %d %s" % [mode, level, id])
				if c == null: continue
				check(sound.voice.stream.resource_path.contains("tip_" + id), "the reminder talks " + id)
				check(not g.is_processing(), "the game waits " + id)
				c.close()
				await process_frame
				check(g.is_processing() and g.stage == "play", "the game goes on " + id)
				g.wrong("nameno", "test")
				check(open_cards(main) == 0 and sound.voice.stream.resource_path.contains("nameno"), "once a level, and still spoken " + id)
	print("Reminders seen in levels: ", used.keys())
	check(used.size() >= 13, "many ideas have reminders, %d" % used.size())
	# Runs, times tables and battles, played at normal speed
	for m in [["run", {mode = "num", level = 3}], ["run", {mode = "clock", level = 3}], ["run", {mode = "big", level = 3}], ["times", {level = 1}], ["battle", {mode = "num", level = 6}], ["battle", {mode = "clock", level = 6}], ["battle", {mode = "big", level = 6}], ["battle", {mode = "times", level = 6}], ["battle", {mode = "puz", level = 6}], ["battle", {mode = "frac", level = 30}], ["battle", {mode = "meas", level = 6}]]:
		save.cfg.set_value("settings", "guess", true)
		main.open(m[0], m[1])
		var g = main.screen
		var found = null
		var missed := 0
		for i in 9000:
			await process_frame
			if main.screen != g: break
			for c in g.get_children(): if c.has_method("shows_answer") and c.up: found = c
			if found: break
			if m[0] == "run" and g.state == "stop": g.take()
			elif m[0] == "run" and g.state == "guess":
				g.answer(g.value + g.pending.d + 1)
				missed += 1
			elif m[0] == "times" and g.state == "ask":
				g.answer(999)
				missed += 1
			elif m[0] == "times" and g.state == "build":
				for k in g.a: if g.state == "build" and g.eggs[k] < g.b: g.change(k, 1)
			elif m[0] == "battle" and g.state == "ask" and g.st > 0.3 and Tip_ok(T, g):
				for k in g.q.choices.size(): if k != g.q.right: g.pick(k)
				missed += 1
			elif m[0] == "battle" and g.state == "ask" and g.st > 0.3: g.ask()
		check(found != null, "a reminder opens in %s, %d misses" % [m, missed])
		if found:
			check(sound.voice.stream.resource_path.contains("tip_" if found.reason.is_empty() else found.reason.lines[0]), "and talks in %s" % [m])
			found.close()
			await process_frame
			check(g.is_processing(), "and the game goes on in %s" % [m])
	save.cfg.erase_section_key("settings", "guess")
	save.cfg.erase_section_key("settings", "voice")

func Tip_ok(T, g) -> bool:
	return T.for_quiz(g.q, g.mode_now) != ""
