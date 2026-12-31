extends "res://tests/books.gd"
## Every setting explains itself when it is held, without being switched, and a normal tap still switches it.
## Run with: godot --headless --fixed-fps 60 --script tests/hints.gd
func hold_it(b: Control) -> void:
	var p := middle(b)
	down(p)
	await frames(50)
	up(p)
	await frames(3)
func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	var H: Dictionary = load("res://scripts/Hints.gd").SAY
	for k in H: check(have("ht_" + k) and H[k].length() < 150 and H[k].count(".") + H[k].count("!") <= 2, "%s is short and spoken" % k)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	var used := {}
	for size_ in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = size_
		app.open("menu")
		await until("hub")
		app.play("numbers", "settings")
		await until("numbers")
		await frames(5)
		var list: Array = buttons(app.screen).filter(func(q): return q.has_meta("tip"))
		check(list.size() == 10, "ten settings have words, %d" % list.size())
		for i in list.size():
			var b = buttons(app.screen).filter(func(q): return q.has_meta("tip"))[i]
			var id: String = b.get_meta("tip")
			used[id] = true
			var was := str([save.pace(), save.call_of(), save.on("guess"), save.on("bigtext", false), save.on("contrast", false), save.on("calm", false), save.on("slowvoice", false), save.on("voice"), save.on("fullnum"), save.on("music")])
			var fresh_ := func(): return str([save.pace(), save.call_of(), save.on("guess"), save.on("bigtext", false), save.on("contrast", false), save.on("calm", false), save.on("slowvoice", false), save.on("voice"), save.on("fullnum"), save.on("music")])
			await hold_it(b)
			check(app.reader.tip == H[id] and fresh_.call() == was, "holding %s explains it, and changes nothing" % id)
			check(Rect2(Vector2.ZERO, app.reader.get_viewport_rect().size).encloses(app.reader.tip_box), id + " is on the screen")
			await tap(Vector2(6, 6))
			await frames(3)
			check(app.reader.tip == "", "a tap puts it away")
			b = buttons(app.screen).filter(func(q): return q.has_meta("tip"))[i]
			check(not b.disabled, "and the button works again")
			await tap(middle(b))
			await frames(3)
			check(fresh_.call() != was, "a tap still switches " + id)
			# Put it back the way it was
			for k in 5: if fresh_.call() != was:
				await tap(middle(buttons(app.screen).filter(func(q): return q.has_meta("tip"))[i]))
				await frames(3)
		var g = app.screen.screen.hold
		await tap(middle(g))
		check(app.reader.tip == H.grown, "a tap on Grown-ups says what is there")
		await tap(Vector2(6, 6))
		app.play("siren")
		await until("siren")
		app.screen.settings()
		await frames(6)
		list = buttons(app.screen).filter(func(q): return q.has_meta("tip"))
		check(list.size() == 12, "twelve settings in Siren City, %d" % list.size())
		for b in list:
			used[b.get_meta("tip")] = true
			await hold_it(b)
			check(app.reader.tip == H[b.get_meta("tip")], "Siren City explains " + b.get_meta("tip"))
			await tap(Vector2(6, 6))
			await frames(2)
	used.grown = true
	for k in H: check(used.has(k) or k == "s_mouse", k + " is used")      # that one is only on a computer
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
