extends "res://tests/work.gd"
## The four seasons: the calendar, the fair, its 240 rounds of work with real fingers, the party days and birthdays.
## Run with: godot --headless --fixed-fps 60 --script tests/season.gd
var S: GDScript

func day(m: int, d: int, y := 2027) -> void:
	S.fake = {year = y, month = m, day = d}
	S.picked = ""
	S.party = ""

func calendar() -> void:
	for q in [[1, 5, "winter", ""], [2, 13, "winter", "heart"], [3, 1, "spring", ""], [3, 21, "spring", "flower"], [5, 31, "spring", ""], [6, 21, "summer", "beach"], [7, 4, "summer", "fireworks"], [7, 5, "summer", ""], [9, 1, "fall", ""], [10, 31, "fall", "pumpkin"], [11, 1, "fall", ""],
			[11, 25, "fall", "thanks"], [11, 18, "fall", ""], [12, 9, "winter", ""], [12, 10, "winter", "lights"], [12, 30, "winter", "lights"], [12, 31, "winter", "newyear"], [1, 1, "winter", "newyear"], [1, 2, "winter", ""]]:
		day(q[0], q[1])
		check(S.now() == q[2] and S.holiday() == q[3], "%d/%d is %s %s, not %s %s" % [q[0], q[1], q[2], q[3], S.now(), S.holiday()])
	for y in [[2024, 28], [2025, 27], [2026, 26], [2027, 25], [2028, 23], [2029, 22]]: check(S.dinner(y[0]) == y[1], "the fourth Thursday of November %d is the %dth, not %d" % [y[0], y[1], S.dinner(y[0])])
	for p in S.PARTIES:
		var q: Array = S.PARTIES[p]
		check(have("sp_" + p), "a greeting for " + p)
		for f in q[6] + q[7]: check(ResourceLoader.exists("res://art/%s.png" % f), f)
	for s in S.ALL:
		check(have("sf_" + s) and T.DECO.size() == T.ALWAYS + 16, s + " has a welcome")
		for f in S.COUNTER[s] + S.GROUND[s].map(func(g): return g[0]) + [S.PIC[s], S.JOB[s]]: check(ResourceLoader.exists("res://art/%s.png" % f), f)
		for f in ["sky", "far", "mid", "near", "ground"]: check(root.get_node("Art").pic("%s_%s" % [S.WORLD[s], f]) != null, "%s hills %s" % [s, f])
		var b: Dictionary = load("res://scripts/Books.gd").list()[S.BOOK[s]]
		check(b.has("season") and not b.has("own"), "%s has a story, %s" % [s, b.name])
		check(S.parties(s).size() >= 1, s + " has a party")
		S.picked = s
		check(T.shelf().slice(0, 4) == range(S.SHELF[s], S.SHELF[s] + 4), s + " has four things of its own")
	S.picked = ""
	for q in T.DECO: check(ResourceLoader.exists("res://art/%s.png" % q[0]), q[0])
	# ---- birthdays
	day(5, 5)
	check(S.showing() == "" and S.whose().is_empty(), "a plain day")
	S.set_bday(1, "05-05")
	check(S.showing() == "birthday" and S.says() == ["hbd_l"] and have("hbd_l") and have("hbd_e") and have("hbd_x"), "a birthday, %s" % [S.says()])
	day(5, 6)
	check(S.showing() == "", "only on that day")
	day(5, 5)
	var code: String = save.to_code()
	var id: int = save.from_code(code)
	check(id > 1 and S.bday(id) == "05-05", "the birthday moves to another phone, " + S.bday(id))
	save.remove_player(id)
	S.set_bday(1, "02-29")
	day(2, 28)
	check(S.showing() == "birthday", "February 29 is not forgotten in 2027")
	S.set_bday(1, "")
	check(S.bday(1) == "", "and it can be taken away")
	# ---- the present comes once a year
	day(7, 4)
	var had: int = T.stars()
	check(S.fresh() and T.stars() == had + S.PRESENT and not S.fresh(), "five stars, once")
	day(12, 31)
	check(S.fresh(), "New Year")
	day(1, 1, 2028)
	check(not S.fresh(), "is one party over two days")
	day(7, 4, 2028)
	check(S.fresh(), "and the next year brings a new one")
	S.picked = "winter"
	check(S.showing() == "", "no fireworks while visiting the winter")
	S.party = "lights"
	check(S.showing() == "lights" and not S.fresh(), "a party from the fair is for fun")

func one_round(wrong: bool) -> void:
	var q: Dictionary = j.q
	if not q.toy in ["snow", "rows", "mix", "coins", "weigh"]:
		await super(wrong)
		return
	tidy(q.say)
	var was: int = j.job.slips
	match q.toy:
		"snow":
			if wrong:
				# The first one is always worn the wrong way: one button too many, and then the wrong hat
				await push("more" if j.n <= int(q.goal) else "less")
				if j.n == int(q.goal): await push("more")
				await push("go")
				check(j.job.slips == was + 1, q.say + ": a wrong snowman is noticed")
			for i in 15: if j.n != int(q.goal): await push("more" if j.n < int(q.goal) else "less")
			if wrong:
				await push("hat_" + ("green" if q.hat != "green" else "red"))
				await push("go")
				check(j.job.slips == was + 2, q.say + ": so is a wrong hat")
				if q.hat == "": await push("hat_" + j.hat_on)
			if q.hat != "" and j.hat_on != q.hat: await push("hat_" + q.hat)
			if q.scarf != "": await push("scarf_" + q.scarf)
			await push("go")
		"rows":
			if wrong:
				await push("e_more" if int(q.each) != j.each + 1 or j.n != int(q.rows) else "r_more")
				await push("go")
				check(j.job.slips == was + 1, q.say + ": a wrong garden is noticed")
			for i in 9: if j.n != int(q.rows): await push("r_more" if j.n < int(q.rows) else "r_less")
			for i in 9: if j.each != int(q.each): await push("e_more" if j.each < int(q.each) else "e_less")
			await push("go")
		"mix":
			if wrong:
				await push("get_spoon")
				if int(q.want.get("spoon", 0)) == 1 and q.want.size() == 1: await push("get_spoon")
				await push("go")
				check(j.job.slips == was + 1, q.say + ": a wrong pitcher is noticed")
				await hold(func(): return j.state == "play", "the pitcher goes on")
				await frames(2)
				await tap(j.get_global_transform_with_canvas() * j.cells[-1][0].get_center())
				check(j.inside.is_empty(), q.say + ": the sugar comes out")
			for w in q.want: for i in int(q.want[w]): await push("get_" + w)
			await push("go")
		"coins", "weigh":
			var small := int(q.stamps[-1])
			if wrong:
				for i in 2: await push("get_%d" % small)
				await push("go")
				check(j.job.slips == was + 1, q.say + ": not enough is noticed")
				await hold(func(): return j.state == "play", "it goes on")
				for i in 2:
					await frames(20)
					await tap(j.get_global_transform_with_canvas() * j.cells[-1][0].get_center())
				check(j.inside.is_empty(), q.say + ": they come off")
			for s in q.stamps: while int(q.goal) - j.worth() >= int(s) and reach(int(q.goal) - j.worth() - int(s), q.stamps): await push("get_%d" % int(s))
			check(j.worth() == int(q.goal), q.say + ": it can be paid")
			await push("go")
	check(j.state in ["won", "end"], "%s is won, %s" % [q.say, j.state])

func whole_screen(name: String) -> void:
	var list := buttons(app.screen)
	for a in list.size():
		var r := Rect2(list[a].global_position, list[a].size)
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2).encloses(r), "%s: a button is off the screen, %s" % [name, r])
		for b in a: check(not r.grow(-3).intersects(Rect2(list[b].global_position, list[b].size).grow(-3)), name + ": two buttons overlap")
		var read: String = list[a].get_meta("read", "")
		if read != "": check(have("ui_" + load("res://scripts/Reader.gd").slug(read)) or have("ba_" + load("res://scripts/Reader.gd").slug(read)), "%s: no voice for %s" % [name, read])

func button(what: String) -> Node:
	for b in buttons(app.screen): if b.get_meta("read", "") == what: return b
	check(false, "a button for " + what)
	return null

func fair() -> void:
	day(10, 10)
	app.open("town")
	await until("town")
	var s = app.screen
	s.hour = 12
	await frames(10)
	whole_screen("town")
	s.kids[0].x = s.STALL + 60
	s.kids[0].to = s.kids[0].x
	await frames(80)
	check(s.door.visible and s.door.label == "Go in" and s.cam < -100, "the stall has a door, %s" % s.cam)
	await tap(middle(s.door))
	await frames(6)
	check(app.where == "fair", "into the fair")
	for id in S.ALL:
		await tap(middle(button(S.NAMES[id])))
		await frames(4)
		check(S.now() == id, "a visit to " + id)
		whole_screen(id + " fair")
	await tap(middle(button("Fall")))
	await frames(4)
	check(S.picked == "", "back to the real time of year")
	# A party from the fair
	await tap(middle(button("Pumpkin Night")))
	await until("town")
	await frames(120)
	check(app.screen.fest == "pumpkin", "the party is on, " + app.screen.fest)
	# The button at the top, the story, and back
	await tap(middle(button("Fall Fair")))
	await frames(6)
	check(app.where == "fair", "the button leads to the fair too")
	await tap(middle(button("The Sleepy Scarecrow")))
	await until("books")
	await frames(6)
	check(app.screen.n == S.BOOK.fall and app.screen.state != "shelf", "the story opens")
	app.open("menu")
	await until("town")
	app.open("fair")
	await until("fair")
	await tap(middle(button("Pumpkin Patch")))
	await frames(6)
	check(app.where == "work" and app.screen.kind == "fall", "to work")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(6)
	check(app.where == "fair", "work leads back to the fair, " + app.where)
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(6)
	check(app.where == "town", "and the fair to town, " + app.where)
	# Every party, day and night, with everything drawn
	for p in S.PARTIES:
		S.party = p
		app.open("town")
		await until("town")
		for h in [12, 22]:
			app.screen.hour = h
			await frames(100)
		check(app.screen.fest == p, p)
	# The neighbors only ask for help at the fair that is open
	var H: GDScript = load("res://scripts/Help.gd")
	for q in [[1, "winter"], [4, "spring"], [8, "summer"], [10, "fall"]]:
		day(q[0], 9)
		for id in S.ALL: check(H.can(id) == (id == q[1]), "%s in month %d" % [id, q[0]])

func bdays() -> void:
	app.play("numbers")
	await until("numbers")
	var g: Control = load("res://scripts/Grown.gd").new()
	g.main = app.screen
	g.tab = "players"
	app.screen.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await frames(4)
	var cake = g.get_children().filter(func(b): return b.get_meta("read", "") == "Birthday" and not b.is_queued_for_deletion())
	check(cake.size() == save.players().size(), "a birthday button for everybody")
	cake[0].pressed.emit()
	await frames(4)
	check(g.party == save.players()[0] and g.when == [1, 1], "it asks for the day")
	for i in 2: g.get_children().filter(func(b): return b.get_meta("read", "") == "Month" and not b.is_queued_for_deletion())[1].pressed.emit()
	g.get_children().filter(func(b): return b.get_meta("read", "") == "Day" and not b.is_queued_for_deletion())[0].pressed.emit()
	check(g.when == [3, 31], "March 31, %s" % [g.when])
	g.get_children().filter(func(b): return b.get("label") == "Save")[0].pressed.emit()
	await frames(4)
	check(S.bday(save.players()[0]) == "03-31" and g.bday_words(save.players()[0]) == "Mar 31", "it is kept")
	S.set_bday(save.players()[0], "")
	g.queue_free()

func run() -> void:
	TJ = load("res://scripts/TownJob.gd")
	T = load("res://scripts/Town.gd")
	S = load("res://scripts/Season.gd")
	save = root.get_node("Save")
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	day(5, 5)
	rules()
	calendar()
	day(5, 5)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	T.set_("lots", ["house1", "bakery", "fire"])
	T.set_("work", {})
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]
	for i in sizes.size():
		flat = sizes[i]
		await fair()
		day(5, 5)
		for kind in TJ.FAIR:
			app.work(kind)
			await until("work")
			await frames(3)
			whole_screen(kind + " board")
			for l in 6: for from in [0, 3, 6, 9] if i == 0 else [i * 4 - 3]: await a_day(kind, l, from, from % 2 == (0 if i == 0 else 1))
		print("%s done, %d checks" % [sizes[i], done])
	await bdays()
	check(root.get_node("Sound").missing.is_empty(), "silent lines %s" % [root.get_node("Sound").missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
