extends "res://tests/fingers.gd"
## Liam and Ezra are on the list at every start. Nobody who is there loses anything.
func start(first := false) -> void:
	if app:
		app.queue_free()
		await process_frame
	# The way a phone does it: everything is read from the files again
	save.write()
	save.newcomers = false
	save.people = ConfigFile.new()
	save._ready()
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome" if first else "players")
	await frames(6)

func press(w: String) -> void:
	var l := buttons(app.screen).filter(func(b): return b.label == w)
	if check(l.size() == 1, "a button that says %s on %s" % [w, app.where]): await tap(middle(l[0]))
	await frames(6)

func names() -> Array: return save.players().map(func(i): return save.name_of(i))
func pick(id: int) -> void:
	var l := buttons(app.screen).filter(func(b): return b.draw_more.is_valid())
	await tap(middle(l[save.players().find(id)]))
	await frames(6)

func run() -> void:
	save = root.get_node("Save")
	root.size = Vector2i(2400, 1080)
	check(save.stranger(), "nobody is here yet")
	await start(true)
	check(names() == ["Liam", "Ezra"], "both are here, %s" % [names()])
	check([save.face(1), save.face(2)] == [-1, -2], "with their own faces")
	check([save.call_of(1), save.call_of(2)] == ["liam", "ezra"], "and the voice knows them")
	await press("Let's go!")
	await until("players")
	await frames(6)
	await pick(2)
	await until("tour")
	check(save.who == 2, "Ezra is playing, and sees all the games first")
	await to_hub()
	save.earn(12)
	var had: int = save.wallet()
	# Every next start
	await start()
	check(names() == ["Liam", "Ezra"], "still two, %s" % [names()])
	await pick(2)
	await until("hub")
	check(save.wallet() == had, "Ezra kept his stars, %d and %d" % [had, save.wallet()])
	app.open("players")
	await until("players")
	await frames(6)
	await pick(1)
	await until("tour")
	check(save.who == 1 and save.wallet() == 0, "Liam looks around once too, and has his own stars")
	await to_hub()
	# Somebody else comes along, and Ezra is taken off the list
	var maya: int = save.add_player(4, "Maya")
	save.remove_player(2)
	check(names() == ["Liam", "Maya"], "Ezra is gone")
	await start()
	check(names() == ["Liam", "Ezra", "Maya"] and maya == 3, "and he is back at the next start, %s" % [names()])
	# Whoever had the first place keeps it
	save.enlist(1, 3, "Grandpa")
	save.switch_to(1)
	save.earn(7)
	had = save.wallet()
	await start()
	check(names() == ["Grandpa", "Ezra", "Maya", "Liam"], "Liam gets a free place, %s" % [names()])
	check(save.face(1) == 3 and save.wallet() == had, "and Grandpa keeps his things")
	# All four places are taken: nobody has to leave
	save.enlist(4, 5, "Noah")
	await start()
	check(names() == ["Grandpa", "Ezra", "Maya", "Noah"], "a full house stays as it is, %s" % [names()])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
