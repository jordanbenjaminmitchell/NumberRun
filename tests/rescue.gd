extends "res://tests/books.gd"
## Rescues in Siren City follow the same sound order, count for it, say what went wrong, and change the town.
## Run with: godot --headless --fixed-fps 60 --script tests/rescue.gd
func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = flat
	var P: GDScript = load("res://scripts/Phonics.gd")
	var R: GDScript = load("res://siren/scripts/ReadKit.gd")
	var M: GDScript = load("res://siren/scripts/MathJob.gd")
	var T: GDScript = load("res://scripts/Town.gd")
	for q in [["cat", 1], ["map", 2], ["dog", 3], ["pig", 4], ["bed", 6], ["sun", 7], ["fox", 8], ["duck", 9], ["ship", 10], ["king", 11], ["stop", 13], ["snack", 13], ["cube", 14], ["cake", 14], ["bone", 15], ["tree", 16], ["rain", 17], ["moon", 18], ["star", 19]]: check(P.hard(q[0]) == q[1], "%s is step %d, not %d" % [q[0], q[1], P.hard(q[0])])
	# ---- words wait for their sounds, and every level still has enough of them
	var words := {}
	for step in range(1, 20):
		save.cfg.set_value("phonics", "step", step)
		for l in [["spell", 0, 6], ["spell", 1, 6], ["ride", 1, 8]]:
			var easy: Array = R.data().cvc.filter(func(w): return w.length() == 3 or l[0] == "ride") + (R.data().digraphs.map(func(q): return q.word) if l[0] == "ride" else [])
			easy.sort_custom(func(a, b): return P.hard(a) < P.hard(b))
			var top := maxi(step, P.hard(easy[l[2] - 1]))
			for salt in 40:
				var got: Array = R.rounds(l[0], l[1], salt)
				check(got.size() == 3 and got[0].key != got[1].key and got[1].key != got[2].key, "three different rounds")
				for q in got:
					var w: String = q.get("word", q.key)
					words[w] = true
					check(P.hard(w) <= top, "%s waits for step %d, it is %d" % [w, P.hard(w), step])
					check(int(q.step) == P.hard(w), "and it counts for its step")
		for l in 6: for salt in 6: for kind in R.LEVELS: check(R.rounds(kind, l, salt).size() == 3, "%s %d works at step %d" % [kind, l, step])
		for l in range(1, 6): for salt in 20: for q in R.rounds("sound", l, salt): check(int(q.step) >= 1 and int(q.step) <= 19, "a sound has its step, %s" % q.key)
	save.cfg.set_value("phonics", "step", 5)
	for salt in 40: for q in R.rounds("sound", 1, salt): check(P.step_of(q.answer) <= 5, "%s starts with a letter that comes later" % q.key)
	check(words.size() > 40, "%d words in the end" % words.size())
	# ---- a rescue moves the sounds along
	save.cfg.erase_section("phonics")
	save.cfg.set_value("phonics", "step", 1)
	var j: Dictionary = load("res://siren/scripts/Mission.gd").fresh_job("read", "spell", 0, R.rounds("spell", 0, 1))
	for k in 5: P.note(1, true)
	check(P.step() == 2, "five good words open a step")
	j.rounds[0].step = 2
	load("res://siren/scripts/Mission.gd").round_done(j)
	check(P.answers(2) == [1], "a round in Siren City is written down too, %s" % [P.answers(2)])
	for k in 6:
		j = load("res://siren/scripts/Mission.gd").fresh_job("read", "sound", 5, R.rounds("sound", 5, k))
		j.rounds[0].step = 19
		load("res://siren/scripts/Mission.gd").round_done(j)
	check(P.step() == 2, "a word from far ahead does not skip steps, %d" % P.step())
	# ---- what was different about the word
	for q in [["cat", "hat", "wr_first"], ["cat", "cap", "wr_last"], ["cat", "cut", "wr_mid"], ["ship", "shop", "wr_mid"]]: check(R.where(q[0], q[1]) == q[2] and have(q[2]), "%s and %s" % [q[0], q[1]])
	check("wh_turned" in M.not_here({rounds = [{answer = 47, ask = []}], at = 0}, 74), "74 for 47 is turned around")
	check(not "wh_turned" in M.not_here({rounds = [{answer = 47, ask = []}], at = 0}, 57), "57 is just another house")
	# ---- the town says thank you
	T.set_("lots", ["fire", "house1", "bakery"])
	check(T.news().is_empty() and T.friends() == 0, "nothing yet")
	T.rescued()
	check(T.friends() == 1 and T.get_("uses", {}).fire == 1, "the first rescue brings the first animal")
	var n: Dictionary = T.news()
	check(n.many == 1 and n.who == ["cat"] and T.news().is_empty(), "news is told once, %s" % n)
	for k in 6: T.rescued()
	check(T.friends() == 3 and T.news().who == ["duck", "dog"], "every third brings one more")
	for k in 60: T.rescued()
	check(T.friends() == T.FRIENDS.size(), "there is an end to it")
	for w in T.FRIENDS: check(ResourceLoader.exists("res://art/e_%s.png" % w), w)
	# ---- in the real app
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	app.open("town")
	await until("town")
	await frames(5)
	var s = app.screen
	check(s.hero.size() == 2 and s.cars.any(func(c): return c.pic == "fire_truck"), "the trucks come by")
	check(s.pals.filter(func(w): return w.has("small")).size() == T.FRIENDS.size(), "and everybody is there")
	await frames(400)
	app.open("menu")
	await until("hub")
	app.open("town")
	await until("town")
	await frames(5)
	check(app.screen.hero.is_empty(), "the parade comes once")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
