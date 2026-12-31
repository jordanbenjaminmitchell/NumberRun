extends "res://tests/books.gd"
## The Mixed-Up Alphabet: every page has the right number of letters out of place, and can be put in order with taps and with drags.
## Run with: godot --headless --fixed-fps 60 --script tests/alpha.gd
func a_book():
	for c in app.screen.get_children(): if c.has_method("mix_up") and not c.is_queued_for_deletion(): return c
	return null
func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	for l in ["al_hi", "al_more", "al_all", "al_how", "al_idea", "al_next", "al_done"]: check(have(l), l)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]
	for turn in 4:
		root.size = sizes[turn]
		save.cfg.set_value("books", "alpha", 1)
		app.open("menu")
		await until("hub")
		app.open("books")
		await until("books")
		await frames(5)
		app.screen.own = false
		app.screen.build()
		await frames(3)
		await press(app.screen, "Mixed-Up Alphabet")
		await frames(4)
		var b = a_book()
		check(b != null, "the book opens")
		for i in 26:
			check(b.book().encloses(b.place(i)), "letter %d is on the page" % i)
			for j in i: check(not b.place(i).intersects(b.place(j)), "letters %d and %d are apart" % [i, j])
			for q in buttons(b): check(not b.place(i).intersects(q.get_rect()), "no button on letter %d" % i)
		for page in range(1, 9):
			check(b.level == page, "page %d, not %d" % [page, b.level])
			for s in 60:
				b.mix_up(s)
				var all: Array = b.row.duplicate()
				all.sort()
				check(all == range(26) and b.wrong().size() == b.PAGES[page - 1][0], "page %d has %d letters out of place, %d" % [page, b.PAGES[page - 1][0], b.wrong().size()])
				if page < 3: check(b.wrong().all(func(i): return absi(b.row[i] - i) == 1), "next door letters")
			await frames(2)
			# Help says where to look, and costs only a star
			if page == 3:
				await press(b, "Help me")
				check(b.state == "sing" and b.until == b.wrong()[0], "help stops at the first one")
				await hold(func(): return b.state == "play", "and then it is the child's turn")
			# A tap next to everything and twice on one letter do nothing
			var before: Array = b.row.duplicate()
			await tap(b.get_global_transform_with_canvas() * b.place(5).get_center())
			await tap(b.get_global_transform_with_canvas() * b.place(5).get_center())
			check(b.row == before and b.held < 0, "two taps on one letter put it back")
			var n := 0
			while b.state != "won" and n < 60:
				n += 1
				var to: int = b.wrong()[0]
				var from: int = b.row.find(to)
				var m: Transform2D = b.get_global_transform_with_canvas()
				if (n + page) % 2:
					await tap(m * b.place(from).get_center())
					check(b.held == from, "the letter is picked up")
					await tap(m * b.place(to).get_center())
				else:
					down(m * b.place(from).get_center())
					await process_frame
					for k in 5:
						move(m * b.place(from).get_center().lerp(b.place(to).get_center(), (k + 1) / 5.0))
						await process_frame
					up(m * b.place(to).get_center())
				await frames(2)
				check(b.row[to] == to, "%s is home, page %d" % ["ABCDEFGHIJKLMNOPQRSTUVWXYZ"[to], page])
			check(b.state == "won" and b.wrong().is_empty(), "page %d is in order after %d trades" % [page, n])
			if turn == 1 and page == 2:
				root.size = sizes[0]
				await frames(4)
				check(a_book() == b and b.state == "won", "turning the phone changes nothing")
				root.size = sizes[1]
				await frames(4)
			await press(b, "Next page" if page < 8 else "Again")
			await frames(3)
		check(save.cfg.get_value("books", "alpha") == 8 and save.cfg.get_value("books", "alpha_stars") == 3, "it remembers the page")
		await tap(middle(buttons(b)[0]))
		await frames(4)
		check(app.screen.state == "shelf" and a_book() == null, "back to the shelf")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
