extends SceneTree
## All 420 levels: nothing is asked twice in one level, coming back brings something else, and what comes next is never a big jump.
var checks := 0
var wrong := 0
var between := 0

func expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		wrong += 1
		if wrong < 30: print("FAIL ", what)

func _initialize() -> void:
	var Kit = load("res://scripts/k2/Kit.gd")
	var Levels = load("res://scripts/Levels.gd")
	var Way = load("res://scripts/Way.gd")
	var kits := {frac = load("res://scripts/FracKit.gd"), meas = load("res://scripts/MeasKit.gd"), times = load("res://scripts/TimesKit.gd"), puz = load("res://scripts/Puzzles.gd")}
	var levels := 0
	for mode in Levels.PLACES:
		for lv in range(1, Levels.count(mode) + 1):
			levels += 1
			var act: String = Levels.act(mode, lv)
			var whole := {}
			for salt in 24:
				var rs: Array = []
				if act != "": rs = Kit.call(act.to_lower(), (lv - 1) % 6 + 1, salt)
				elif Levels.screen(mode, lv) == "run": rs = [Levels.make(mode, lv, salt)]
				else:
					var m: Dictionary = kits[mode].make(lv, salt)
					rs = m.rounds if m.get("rounds") is Array and m.rounds.size() else [m]
				var seen := {}
				for q in rs:
					var s := var_to_str(q)
					expect(not seen.has(s), "%s %d asks the same thing twice (salt %d)" % [mode, lv, salt])
					seen[s] = true
				whole[var_to_str(rs)] = true
			# The cube is always built in the same way, and the last triangles have one order that makes sense
			if not (mode == "spot" and lv in [10, 11]): expect(whole.size() >= 2, "%s %d is always the same" % [mode, lv])
	expect(levels == 420, "420 levels, not %d" % levels)
	# What comes next, for a child who is as far as this level
	for mode in Levels.PLACES:
		for lv in range(1, Levels.count(mode) + 1):
			for up in [0.0, 0.5, 1.0, 3.0]:
				var c := ConfigFile.new()
				c.set_value("path", "skill", {Way.strand(mode, lv): Way.hard(mode, lv) + up})
				var n: Array = Way.after(c, mode, lv)
				if lv % 6 == 0:
					expect(n.is_empty(), "the last stop goes back to the map")
					continue
				expect(n.size() == 2 and n[1] >= 1 and n[1] <= Levels.count(n[0]), "%s %d goes to a real level" % [mode, lv])
				if str(n[0]) != str(mode) or n[1] != lv + 1:
					between += 1
					if up == 0.0: print("  ", mode, " ", lv, " (", Way.hard(mode, lv), " to ", Way.hard(mode, lv + 1), ") first ", n, " ", Way.hard(n[0], n[1]))
				expect(Way.strand(n[0], n[1]) == Way.strand(mode, lv), "%s %d stays with the same kind" % [mode, lv])
				expect(Way.hard(n[0], n[1]) <= maxf(Way.hard(mode, lv + 1), 0.0) + 0.01, "%s %d never gets harder than the map" % [mode, lv])
	print("%d big steps get something in between first" % between)
	expect(between > 0, "big steps get something in between")
	print("%d checks, %d wrong" % [checks, wrong])
	quit(1 if wrong else 0)
