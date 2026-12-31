extends SceneTree
## A finger that taps anywhere for a long time, on every page, with the back swipe and closing thrown in. Nothing may break or get stuck.
var m
var rng := RandomNumberGenerator.new()
var pages := {}
var bad := 0
func _initialize() -> void: go()
func wait(n: int) -> void: for i in n: await process_frame
func press(p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = root.get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func open() -> void:
	m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	await wait(3)
func go() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[0]) if a.size() else 1
	var steps := int(a[1]) if a.size() > 1 else 3000
	RenderingServer.render_loop_enabled = false
	await open()
	var nights := 0
	var last_day := 0
	for i in steps:
		pages[m.where + (":" + m.page.mode if m.where == "night" else "")] = pages.get(m.where + (":" + m.page.mode if m.where == "night" else ""), 0) + 1
		if m.sim.day != last_day: nights += 1
		last_day = m.sim.day
		var p := Vector2(rng.randf() * m.size.x, rng.randf() * m.size.y)
		if rng.randf() < 0.72 and m.where != "field":
			var keys: Array = m.page.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree())
			# Leaving the game would end the test
			keys = keys.filter(func(b): return not (m.where == "title" and b.get("sign") == "home"))
			if keys.size(): p = keys[rng.randi() % keys.size()].get_global_rect().get_center()
		elif m.where == "field" and rng.randf() < 0.75 and m.sim.enemies.size() and not m.page.resting:
			var e = m.sim.enemies[rng.randi() % m.sim.enemies.size()]
			p = m.page.px(Vector2(e.x, e.y - 18))
		elif m.where == "field" and m.page.resting: p = m.size / 2 + Vector2(0, -8)
		press(p, true)
		await wait(rng.randi_range(1, 5))
		press(p + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), false)
		await wait(rng.randi_range(2, 12))
		var r := rng.randf()
		if r < 0.012: m.step_back()
		elif r < 0.018:
			# Closed in the middle, and opened again: the same night, the same hearts
			m.keep()
			var was := [m.sim.day, m.sim.phase, m.sim.gold, m.sim.actions, m.sim.route, ceili(m.sim.hp), m.sim.bound_essences.size()]
			m.queue_free()
			await wait(3)
			await open()
			var now := [m.sim.day, m.sim.phase, m.sim.gold, m.sim.actions, m.sim.route, ceili(m.sim.hp), m.sim.bound_essences.size()]
			if was[1] != "defeat" and was != now:
				bad += 1
				print("LOST ", was, now)
		elif r < 0.02: m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	print("MONKEY: %d taps, %d nights, best night %d, names %d, %d problems. Pages: %s" % [steps, nights, m.sim.furthest_night, m.sim.bound_essences.size(), bad, pages])
	quit(bad)
