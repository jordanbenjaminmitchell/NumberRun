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
		for level in range(1, 19):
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
				voice.call("get_%d" % p.target if mode == "num" else "tget_%d" % (p.target % 720))
				for m in 1 << p.items.size():
					var v: int = p.start
					for i in p.items.size():
						if m & (1 << i) and v + p.items[i] >= p.lo and v + p.items[i] <= p.hi:
							var d: int = p.items[i]
							var s := "p" if d > 0 else "m"
							if mode == "num": voice.call("eq_%d_%s%d" % [v, s, absi(d)])
							else:
								voice.call("t_%s%d" % [s, absi(d)])
								voice.call("tis_%d" % ((v + d) % 720))
							v += d
					if v != p.target and salt < 8:
						var f: Array = L.fix(mode, level, v, p.target, p.lo, p.hi, rng)
						check(f.size() <= 10 and L.solve(v, f, p.target, p.lo, p.hi) > 0, "second chance " + tag)
			check(seen.size() > (1 if level > 1 else 0), "variety %s %d" % [mode, level])
	print(n, " puzzles checked")
	# Play each level: once never jumping, then taking the glowing pieces
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for mode in ["num", "clock"]:
		for level in range(1, 19):
			for smart in [true, false]:
				main.open("run", {mode = mode, level = level, salt = 0})
				var g = main.screen
				g.set_process(false)
				var steps := 0
				while g.state != "win" and steps < 60000:
					steps += 1
					if (smart or g.laps > 0) and g.jump < 0 and g.ahead() < 300 and not (g.hint_mask() & (1 << g.idx)): g.tap()
					g._process(1.0 / 60)
				check(g.state == "win", "played %s %d" % [mode, level])
				check(g.laps == (0 if smart else 1), "laps %s %d smart=%s got %d" % [mode, level, smart, g.laps])
				main.screen.finish(1)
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
