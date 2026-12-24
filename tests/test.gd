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
		check(s.level >= 1 and s.level <= 24, "daily level")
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
	check(b.placed.size() == 1 and b.tray.is_empty(), "sticker placed")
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
	check(b.placed.is_empty() and b.tray.size() == 1, "sticker back in the tray")
	# The weekly page
	var w: Array = save.week()
	check(w.size() == 7 and w[6].date == save.today(), "the week ends today, %s" % w[6].date)
	for i in 6: check(w[i].date < w[i + 1].date, "days in order")
	for i in 3: save.note("6×6", true)
	check(save.newly_solid().has("6×6"), "newly solid")
	save.note("6×6", false)
	check(not save.newly_solid().has("6×6") and save.shaky().has("6×6"), "a miss makes it shaky again")
	check(save.week()[6].tries >= 4 and save.week()[6].right >= 3 and save.week()[6].levels > 0, "today is logged")
	for tab in ["week", "facts", "cheers"]:
		main.open("grown", {tab = tab})
		await process_frame
