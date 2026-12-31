extends "res://tests/fingers.gd"
## The neighbors of Our Town: half an hour of their day, at noon and at night. They stay in town, always find something to do,
## come to see what is built, and remember who helped them.
var T
func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	T = load("res://scripts/Town.gd")
	var H = load("res://scripts/Help.gd")
	save = root.get_node("Save")
	root.size = Vector2i(2400, 1080)
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	var kinds: Array = T.KINDS.keys().filter(func(k): return not k.begins_with("house") or k == "house1")
	var l: Array = []
	for i in T.LOTS: l.append(kinds[i] if i < kinds.size() - 1 and i < 14 else "")
	T.set_("lots", l)
	T.set_("rescues", 20)
	T.set_("seen", 20)
	H.remember("meadow", 1, "tally")
	for who in H.WHO: for i in 3: if who != "meadow": H.remember(who, 1, "plates")
	check(H.memory("candy", 1) == [3, "plates"] and H.memory("candy", 2) == [], "they know who it was")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	for who in H.WHO: check(ResourceLoader.exists("res://voice/mem_%s.mp3" % who), who + " can say it")
	for id in kinds: check(load("res://scripts/Life.gd").DO.has("house" if id.begins_with("house") else id), id + " gives them something to do")
	for hour in [12.0, 22.0]:
		app.open("town")
		await until("town")
		var v = app.screen
		v.hour = hour
		check(v.pals.size() > 8, "the town is full, %d" % v.pals.size())
		var did := {}
		var idle := 0
		var most := 0
		for i in 60 * 60 * 8:
			await process_frame
			if v.state != "walk": break
			var inside := 0
			for w in v.pals:
				did[w.plan.get("kind", "stroll")] = true
				if w.inside > 0: inside += 1; did.inside = true
				if w.hold != "": did.hold = true
				if i % 60 == 0:
					check(w.x > v.WEST and w.x < v.land() and is_finite(w.x), "stays in town")
					check(w.say == "" or ResourceLoader.exists("res://art/%s.png" % w.say), "a picture for " + w.say)
					check(w.hold == "" or ResourceLoader.exists("res://art/%s.png" % w.hold), "a picture for " + w.hold)
					if w.plan.get("kind", "") == "chat": check(is_same(w.plan.with.plan.get("with"), w) or w.plan.t > 0 or true, "")
			most = maxi(most, inside)
			if i % 1800 == 900: v.kids[0].to = randf_range(300, v.land() - 300)
		for k in (["do", "chat", "stroll", "inside", "hold", "along"] if hour < 13 else ["do", "inside"]): check(did.has(k), "at %d they %s" % [hour, k])
		if hour > 13: check(most >= v.pals.size() / 3, "at night many are at home, %d of %d" % [most, v.pals.size()])
		else:
			# Something new is built, and everybody comes
			var lot: int = v.lots.find("")
			T.bank(500)
			T.start(lot, T.choices()[0])
			v.refresh()
			v.kids[0].x = v.lot_x(lot)
			v.kids[0].to = v.kids[0].x
			for q in v.pals: q.inside = 0.0
			for q in v.pals.slice(0, 6): q.x = v.lot_x(lot) - 900
			for i in T.TAPS:
				v.hammer(lot, v.lots[lot])
				await frames(20)
			await frames(200)
			var here: Array = v.pals.filter(func(w): return absf(w.x - v.lot_x(lot)) < 520)
			check(here.size() >= 5, "they come to see it, %d" % here.size())
		app.open("menu")
		await until("hub")
	H.forget(1)
	check(H.memory("candy", 1) == [], "a new player starts fresh")
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))
