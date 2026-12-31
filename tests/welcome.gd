extends "res://tests/fingers.gd"
## A brand new family, by finger: welcome, face, name, where to start, home, and the card that comes once with every game.
func words(n: Node, w: String) -> Array: return buttons(n).filter(func(b): return b.label == w)
func press(w: String) -> void:
	await frames(3)
	var l := words(app.screen, w)
	if check(l.size() == 1, "a button that says %s on %s" % [w, app.where]) : await tap(middle(l[0]))
	await frames(4)
func card() -> Node:
	for c in app.get_children(): if c.has_meta("first") and not c.is_queued_for_deletion(): return c.get_child(0)
	return null
func inside(what: String) -> void:
	var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var l := buttons(app.screen)
	for i in l.size():
		var a: Rect2 = l[i].get_global_rect()
		check(view.grow(2).encloses(a), "%s: a button hangs off the screen %s" % [what, a])
		for j in i: check(not a.grow(-6).intersects(l[j].get_global_rect().grow(-6)), "%s: buttons touch" % what)
func check_card(k: String) -> void:
	await frames(30)
	var c := card()
	if not check(c != null and c.kind == k, "a card for " + k): return
	check(ResourceLoader.exists("res://voice/fl_%s.mp3" % k), "and a voice for it")
	check(c.size.x > 400 and Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2).encloses(c.box()), "%s: the card fits, %s in %s" % [k, c.box(), root.get_visible_rect().size])
	check(app.screen.process_mode == Node.PROCESS_MODE_DISABLED or k == "run", "the game waits")
	await tap(middle(buttons(c)[0]))
	await frames(4)
	check(card() == null, "one tap and it is gone")

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	var round_no := 0
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = z
		if app:
			app.queue_free()
			await process_frame
			save.people.erase_section_key("1", "name")
			save.people.erase_section_key("1", "call")
			save.people.set_value("1", "face", 1)
			for s in save.cfg.get_sections(): save.cfg.erase_section(s)
		check(save.stranger(), "nobody is here yet")
		root.get_node("Save").set_meta("bare", true)  # players of its own
		app = load("res://scenes/App.tscn").instantiate()
		root.add_child(app)
		await until("welcome")
		await frames(4)
		inside("hello")
		await press("For grown-ups")
		inside("grown-ups")
		await press("OK")
		await press("Let's go!")
		inside("faces")
		check(buttons(app.screen).size() == 18, "sixteen faces, back and voice, %d" % buttons(app.screen).size())
		var pick: Control = buttons(app.screen).filter(func(b): return b.get_meta("read", "") == ["Lizzy", "4", "Lemur"][round_no])[0]
		await tap(middle(pick))
		await frames(4)
		check(app.screen.step == "name", "a face leads to the name")
		inside("name")
		app.screen.typed.text = ["Maya", "", "Liam"][round_no]
		await press("OK")
		await until("tour")
		await frames(6)
		inside("tour")
		var tour = app.screen
		for i in 6:
			check(ResourceLoader.exists("res://voice/to_%s.mp3" % tour.ORDER[i]), "words for " + tour.ORDER[i])
			for q in tour.pics[tour.ORDER[i]]: check(q != null, "pictures of " + tour.ORDER[i])
			check(tour.now == i, "it shows game %d by itself, now %d" % [i, tour.now])
			inside("tour %d" % i)
			tour.since = 99
			await frames(4)
		check(tour.done and tour.now == 5, "then it is time to pick")
		await tap(middle(buttons(tour).filter(func(b): return b.get_meta("read", "") == "Moon Bounce")[0]))
		await frames(4)
		check(tour.now == 3, "a tap on a game shows it")
		await press("Play this one!")
		await until("bounce")
		await to_hub()
		await until("hub")
		check(save.face() == [-6, 4, -8][round_no], "the face is kept, %d" % save.face())
		check(save.name_of() == ["Maya", "Player 1", "Liam"][round_no] and not save.stranger(), "and the name, " + save.name_of())
		check(save.call_of() == ["name", "none", "liam"][round_no], "the voice knows, " + save.call_of())
		check(app.screen.newbie, "a finger points at Play")
		await frames(6)
		await tap(middle(app.screen.big))
		await until("numbers")
		await frames(6)
		check(app.screen.where == "path", "Play is the path, right away, " + app.screen.where)
		await tap(middle(buttons(app.screen).filter(func(b): return b.get_meta("read", "") == "Add to 20")[0]))
		await frames(6)
		check(load("res://scripts/Way.gd").started(save.cfg), "it asks where to start the first time, and the path has begun")
		app.screen.open("run", {mode = "num", level = 1})
		await check_card("run")
		app.screen.open("run", {mode = "num", level = 2})
		await frames(10)
		check(card() == null, "and it does not come back")
		await to_hub()
		check(not app.screen.newbie, "the finger is gone")
		for g in ["siren", "blocky"]:
			app.play(g)
			await until(g)
			await check_card(g)
			await to_hub()
		app.open("town")
		await until("town")
		await check_card("town")
		await to_hub()
		# Leaving while a card is open takes the card along
		save.cfg.set_value("first", "town", false)
		app.open("town")
		await until("town")
		await frames(5)
		app.open("menu")
		await frames(8)
		check(card() == null, "no card is left behind")
		round_no += 1
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))
