extends "res://tests/books.gd"
## Blocky Blaster stays smooth while a line clears, however simply it is drawn, and no turn gets lost.
## Run with: godot --headless --fixed-fps 60 --script tests/smooth.gd
func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = Vector2i(1080, 2400)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 5, "Liam")
	app.open("menu")
	await until("hub")
	app.play("blocky")
	await until("blocky")
	var C: GDScript = load("res://scripts/Crumbs.gd")
	var b = app.screen
	var drawn := [0]
	b.draw.connect(func(): drawn[0] += 1)
	seed(4)
	for simple in 3:
		C.simple = simple
		b.start_run(0, 0)
		await frames(5)
		var cleared := 0
		for n in 60:
			if b.view != "play": break
			var m = GameEngine.best_move(b.g)
			if m == null: break
			b.dragging_slot = int(m[0])
			b.drag_moved = true
			b.drag_pos = b.board_origin
			b.hover_valid = true
			b.hover_grid = Vector2i(m[1], m[2])
			var before: Array = b.g.b.duplicate(true)
			b._on_pointer_up(b.board_origin)
			if b.view != "play": break
			check(str(before) != str(b.g.b) or b.g.multi > 0, "the piece lands")
			check(b.save_wait > 0.0, "the turn waits to be saved")
			if b.g.multi > 0: cleared += 1
			await frames(2)
			drawn[0] = 0
			var k := 0
			while b.lively() and k < 700:
				k += 1
				await process_frame
			check(k < 700, "blocks come to rest")
			check(drawn[0] >= k - 2, "simple %d: %d of %d frames drawn" % [simple, drawn[0], k])
			await frames(3)
			check(b.save_wait <= 0.0, "then it is saved")
		check(cleared > 0, "lines were cleared, simple %d" % simple)
		if b.view == "play" and simple:
			await frames(60)
			drawn[0] = 0
			await frames(60)
			check(drawn[0] <= 40, "and at rest little is drawn, %d" % drawn[0])
	# Leaving in the middle of a clear keeps the turn
	C.simple = 0
	b.start_run(0, 0)
	await frames(5)
	var m = GameEngine.best_move(b.g)
	b.dragging_slot = int(m[0])
	b.drag_moved = true
	b.drag_pos = b.board_origin
	b.hover_valid = true
	b.hover_grid = Vector2i(m[1], m[2])
	b._on_pointer_up(b.board_origin)
	check(b.save_wait > 0.0, "not saved yet")
	var moves := int(b.g.moves)
	app.open("menu")
	await until("hub")
	app.play("blocky")
	await until("blocky")
	check(moves > 0 and int(app.screen.save_data.active_g.moves) == moves, "the last turn is there, %d" % moves)
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
