extends SceneTree
## Plays with one simulated finger and takes pictures along the way. OUT=folder
var m
var out := OS.get_environment("OUT")
func _initialize() -> void: go()
func wait(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	# Drawing is only on for the pictures. Needs --fixed-fps
	RenderingServer.render_loop_enabled = true
	await wait(5)
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
func press(p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = root.get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(p: Vector2, hold := 2) -> void:
	press(p, true)
	await wait(hold)
	press(p, false)
	await wait(2)
func key(words: String) -> Button:
	for b in m.page.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.get("words") == words or b.get_meta("id", "") == words): return b
	return null
func tap_key(w: String) -> void:
	var b := key(w)
	if b == null: return print("NO KEY ", w, " on ", m.where)
	await tap(b.get_global_rect().get_center())
	await wait(6)
func slot(w: String) -> Vector2:
	for q in m.page.slots: if q[1] == w: return q[0].get_center()
	print("NO SLOT ", w)
	return Vector2.ZERO
func go() -> void:
	m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	RenderingServer.render_loop_enabled = false
	await wait(30)
	await snap("01title")
	await tap(m.page.get_children().filter(func(b): return b.get("picked"))[0].get_global_rect().get_center())
	await wait(30)
	await snap("02tale0")
	await tap_key("Next")
	await wait(20)
	await snap("02tale1")
	await tap_key("Next")
	await wait(10)
	await snap("02tale2")
	await tap_key("Start!")
	await wait(30)
	await snap("03night")
	await tap_key("brew")
	await wait(10)
	await snap("04brew")
	await tap_key("Brew 3")
	await wait(20)
	await snap("05got")
	await wait(60)
	await tap(m.size / 2)
	await wait(20)
	await tap_key("mix")
	await tap_key("Fire")
	await tap_key("Water")
	await wait(10)
	await snap("06mix")
	await tap_key("Mix!")
	await wait(25)
	await snap("07made")
	await wait(60)
	await tap(m.size / 2)
	await wait(30)
	await snap("08night2")
	await tap_key("door")
	await wait(30)
	print(m.where)
	var f = m.page
	var shot := {}
	for i in 60 * 60:
		await process_frame
		if m.where != "field" or m.page.get_script() == null or not m.page.has_method("lesson"): break
		f = m.page
		if f.card:
			await wait(12)
			await snap("13meet_" + f.stranger)
			f.meet_over(true)
			await wait(4)
			continue
		var c: String = f.coach
		var tag: String = c + (("_" + f.chosen) if c != "" else "")
		if tag != "" and not shot.has(tag):
			shot[tag] = true
			await wait(10)
			await snap("10coach_" + tag)
		if c in ["bottle", "steam", "water", "turret"]:
			var want: String = {bottle = "Fire", steam = "Fire", water = "Water", turret = "Turret"}[c]
			if f.chosen != want: await tap(slot(want))
			else:
				var p: Vector2 = f.hand_at()
				press(p, true)
				await wait(4)
				if not shot.has("aim" + want):
					shot["aim" + want] = true
					await snap("11aim" + want)
				press(p, false)
				await wait(3)
		elif i % 14 == 0 and f.s.enemies.size():
			var e = f.s.enemies[0]
			for q in f.s.enemies: if q.x < e.x: e = q
			await tap(f.px(Vector2(e.x, e.y - 18)))
		for sec in [5, 13, 18, 24, 28]: if f.s.clock > sec and not shot.has(sec):
			shot[sec] = true
			await snap("12t%02d" % sec)
	await wait(40)
	print("after siege: ", m.where, " ", m.sim.phase, " hp ", m.sim.hp, " stats ", m.sim.stats)
	await snap("20dawn")
	quit()
