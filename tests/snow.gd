extends "res://tests/fingers.gd"
## The snowball fight in Siren City, by finger: drive up, join in, throw, get hit, win, go again and go back.
func run() -> void:
	save = root.get_node("Save")
	save.enlist(1, -1, "Liam")
	save.cfg.set_value("first", "on", false)
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = z
		if app: app.queue_free()
		await process_frame
		root.get_node("Save").set_meta("bare", true)  # players of its own
		app = load("res://scenes/App.tscn").instantiate()
		root.add_child(app)
		await frames(10)
		app.open("snow")
		await until("snow")
		await frames(8)
		var j = app.screen
		check(absf(j.get_global_rect().size.x - root.get_visible_rect().size.x) < 3, "over the whole screen")
		check(j.kids.size() == 3 and j.kids.all(func(k): return k.face != j.me.face and k.face != j.pal.face), "three others")
		var stars: int = save.wallet()
		var o: Vector2 = j.get_global_transform_with_canvas().origin
		# Tap the kids until it is won
		var tries := 0
		while j.state == "play" and tries < 60:
			tries += 1
			var k = j.kids.filter(func(q): return q.snow <= 0)
			if k.size() and j.me.snow <= 0: await tap(o + j.mid(k[0]))
			await frames(24)
		check(j.state == "win" and j.hits == j.goal, "won after %d taps" % tries)
		check(save.wallet() == stars + 3, "three stars")
		await frames(5)
		var l := buttons(j)
		check(l.size() == 4 and l.all(func(b): return Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2).encloses(b.get_global_rect())), "all the buttons fit, %d" % l.size())
		await tap(middle(l.filter(func(b): return b.label == "Again!")[0]))
		await frames(5)
		check(j.state == "play" and j.level == 2 and j.kids.size() == 4 and j.hits == 0, "again, with one more")
		# A tap in the snow runs there
		var x: float = 200.0 if j.me.x > j.size.x / 2 else j.size.x - 330
		await tap(o + Vector2(x, j.size.y - 60))
		await frames(100)
		check(absf(j.me.x - x) < 80 or j.me.snow > 0, "a tap in front runs there")
		# Ten more snowballs make a pyramid
		var h := 0
		j.me.snow = 0.0
		j.me.lucky = 99.0
		j.goal = 999
		var special: int = j.bag.values().reduce(func(a, b): return a + b, 0)
		await tap(o + j.pads()[0][0].get_center())
		check(j.rolling >= 9, "ten are on the way")
		await frames(170)
		check(j.pile == 10 and j.bag.values().reduce(func(a, b): return a + b, 0) >= special + 1, "a pyramid of ten, and something special, %d" % j.pile)
		var room := Rect2(Vector2.ZERO, j.size)
		check(j.pads().size() == 7 and j.pads().all(func(q): return room.encloses(q[0])), "every button fits")
		for q in j.pads(): for w in j.pads(): check(is_same(q, w) or q[1] == w[1] or not q[0].intersects(w[0]), "no button on another")
		h = 0
		j.hits = 0
		await tap(o + j.pads()[6][0].get_center())
		await frames(150)
		check(j.pile == 0 and j.hits >= 3, "the avalanche, %d hits" % j.hits)
		for q in 5: j.build_ten()
		check(j.rolling == 30, "never more than three pyramids")
		j.rolling = 0
		# Each special one does what it says
		for what in j.KINDS:
			for k in j.kids: k.snow = 0.0
			j.balls.clear()
			j.gift = {}
			j.gift_in = 99.0
			j.chill = 0.0
			j.rest = 0.0
			j.hits = 0
			j.bag = {what: 1}
			j.pick(what)
			check(j.kind == what, "picked " + what)
			j.pal.wait = 99.0
			j.throw(j.mid(j.kids[1]))
			check(j.bag[what] == 0 and j.kind == "", what + " is used up")
			await frames(130)
			match what:
				"giant": check(j.hits >= 1, "giant")
				"triple": check(j.hits >= 2, "triple hits more, %d" % j.hits)
				"bouncy": check(j.hits >= 3, "bouncy jumps on, %d" % j.hits)
				"frosty": check(j.chill > 0 and j.hits == 1, "frosty is cold")
				"golden": check(j.hits == 2, "golden is two")
		# A present
		j.balls.clear()
		j.gift = {x = 600.0, y = 200.0, t = 0.0, kind = "golden"}
		j.toss(Vector2(600, 600), Vector2(600, 200), 0.1, 10, "me")
		await frames(20)
		check(j.gift.is_empty() and j.bag.golden == 2, "a snowball opens the present")
		j.bag = {}
		j.pile = 0
		j.me.lucky = 0.0
		j.goal = 12
		# Hit by a snowball: a snowman for a moment, and nothing is lost
		j.me.snow = 0.0
		h = j.hits
		j.splat({to = j.mid(j.me), who = "them", aim = -1, t = 1.0})
		check(j.me.snow > 0 and j.hits == h, "a snowman, and nothing is lost")
		j.throw(j.mid(j.kids[0]))
		check(j.balls.all(func(b): return b.who != "me"), "a snowman can not throw")
		await frames(120)
		check(j.me.snow == 0, "and free again")
		# A long time without anybody doing anything
		for i in 1800:
			await process_frame
		check(j.balls.size() < 12 and j.bits.size() < 200 and j.kids.all(func(k): return k.x > 0 and k.x < j.size.x), "it stays tidy")
		await tap(middle(buttons(j).filter(func(b): return b.icon_name == "home")[0]))
		await until("hub")
	# In Siren City it is one of the calls, and not a place in town
	app.play("siren")
	await until("siren")
	var g = app.screen
	await frames(20)
	check(not "snow_kids" in g and not g.has_method("go_to_snow"), "no hill of snow in town")
	g.garage(0)
	g.start_chosen_mission(g.SNOW_DAY)
	await frames(5)
	g.car.position = g.target
	await frames(10)
	check(g.stage == "snow" and g.snow_job.rescue, "the snow day rescue")
	g.snow_job.hits = g.snow_job.goal - 1
	g.snow_job.toss(Vector2(100, 600), g.snow_job.mid(g.snow_job.kids[0]), 0.1, 10, "me", 0, "giant")
	await frames(30)
	check(g.snow_job.state == "win", "won")
	await frames(200)
	check(g.stage == "win" and g.snow_job == null and g.town.visible, "and the rescue is done, " + g.stage)
	g.garage(0)
	g.start_chosen_mission(g.SNOW_DAY)
	await frames(5)
	g.car.position = g.target
	await frames(10)
	app.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(6)
	check(g.stage == "garage", "the swipe goes back to the calls, " + g.stage)
	for q in ["sb_hi", "sb_hi_pc", "sb_win", "sb_ten", "sb_storm", "sb_giant", "sb_triple", "sb_bouncy", "sb_frosty", "sb_golden"]: check(ResourceLoader.exists("res://voice/%s.mp3" % q), "words: " + q)
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))
