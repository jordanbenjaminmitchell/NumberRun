extends SceneTree
## The piece in the hand: it stays under the finger, sits exactly in the place it will land, goes home when it does not fit, and drawing it never touches the game.
var done := 0
var bad := 0
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		if bad < 15: print("FAIL ", what)
func _initialize(): run.call_deferred()
func run():
	root.size = Vector2i(1080, 2400)
	var m = load("res://blocky/scenes/Main.tscn").instantiate()
	m.save_data["settings"]["tts"] = false
	root.add_child(m)
	await process_frame
	seed(11)
	for still in [false, true]:
		m.save_data["settings"]["reduced_motion"] = still
		m.start_run(0, 0)
		for i in 40: await process_frame
		var fits := 0
		var backs := 0
		for turn in 60:
			if m.view != "play": m.start_run(0, 0); for i in 30: await process_frame
			var b = GameEngine.best_move(m.g)
			if not b: m.start_run(0, 0); for i in 30: await process_frame; continue
			var k: int = b[0]
			var p: Array = m.g.tray[k]
			m.touch_drag = turn % 2 == 0
			var want: Vector2 = m.board_origin + Vector2(b[1] + Pieces.piece_width(p) / 2.0, b[2] + Pieces.piece_height(p) / 2.0) * m.board_cell
			var z: Vector2 = want + (Vector2(0, 0.5 * Pieces.piece_height(p) * m.board_cell + 40.0) if m.touch_drag else Vector2.ZERO)
			var miss := turn % 3 == 2
			if miss: z = Vector2(m.board_rect.position.x + 5, m.board_rect.end.y + 60)
			var a: Vector2 = m.tray_rects[k].get_center()
			var before := var_to_str(m.g.b)
			m._on_pointer_down(a)
			for i in 20:
				m._on_pointer_move(a.lerp(z, (i + 1) / 20.0))
				await process_frame
				check(not m.hand.is_empty() and m.hand.slot == k, "a piece is in the hand")
				check(m.hand.at.is_finite() and is_finite(m.hand.size) and absf(m.hand.lean) <= 0.21, "it stays sane %s" % [m.hand])
			for i in 14: await process_frame
			var goal: Vector2 = m._seat(p) if m.hover_valid else m._drag_center(z, p)
			check(m.hand.at.distance_to(goal) < 1.5, "it caught up with the finger, %.1f away" % m.hand.at.distance_to(goal))
			check(absf(m.hand.size - m.board_cell) < 0.5, "as big as on the board")
			check(var_to_str(m.g.b) == before, "holding a piece changes nothing")
			if not miss: check(m.hover_valid and m.hover_grid == Vector2i(b[1], b[2]), "lands where it should")
			m._on_pointer_up(z)
			await process_frame
			if miss:
				backs += 1
				check(m.g.tray[k] != null and is_same(m.g.tray[k], p), "still in the tray")
				for i in 60: await process_frame
				check(m.hand.is_empty(), "and it got home")
			else:
				fits += 1
				check(m.hand.is_empty() or m.view != "play", "the hand is empty after dropping")
				for i in 30: await process_frame
			# A tap turns it, and the turn ends
			for s in 3: if m.view == "play" and m.g.tray[s] != null:
				var was := var_to_str(m.g.tray[s])
				var c: Vector2 = m.tray_rects[s].get_center()
				m._on_pointer_down(c); m._on_pointer_up(c)
				check(still or m.spin[s] == 1.0, "a tap swings it around")
				check(m.land[s] > 0.99, "but it does not drop in again")
				for i in 14: await process_frame
				check(m.spin[s] == 0.0, "and it stops")
				if was == var_to_str(m.g.tray[s]): check(true, "")
				break
			check(m.land.min() >= 1.0 or m.view != "play", "new pieces have landed, %s" % [m.land])
		check(fits > 25 and backs > 12, "%d dropped, %d sent home" % [fits, backs])
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))
