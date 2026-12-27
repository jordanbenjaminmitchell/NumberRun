extends "res://tests/wash.gd"
## Driving from the inside: every vehicle, with a real finger, in town, on the Moon and with the dinosaurs.
func hold(x: float, n: int, y := 0.4) -> void:
	finger(Vector2(g.cabin.size.x * x, g.cabin.size.y * y), true)
	await frames(n)
	finger(Vector2(g.cabin.size.x * x, g.cabin.size.y * y), false)
func put(x: float, z: float, turn := 0.0) -> void:
	g.car.position = Vector3(x, 0, z); g.car.rotation.y = turn; g.car.velocity = Vector3.ZERO; g.car.reset_physics_interpolation()
func look() -> Vector3: return -g.cam.global_transform.basis.z
func run() -> void:
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	var save = root.get_node("Save"); var sound = root.get_node("Sound")
	save.enlist(save.who, 1, "Liam")
	await frames(3); app.play("siren")
	while app.where != "siren": await process_frame
	await frames(10); g = app.screen
	for k in ["dr_in", "dr_back", "ui_inside", "ui_outside"]: check(ResourceLoader.exists("res://voice/%s.mp3" % k), k)
	var every: Array = g.gm.VEHICLE_CATALOG.keys() + ["custom_truck", "safari_jeep", "moon_rover", "space_shuttle"]
	var free: Vector3 = Vector3(100, 0, 100)
	for t in every:
		g.garage(2); g.pick(t); await frames(3)
		check(not g.inside and is_instance_valid(g.view_btn), t + " starts outside, with a button to go in")
		g.view_btn.pressed.emit(); await frames(3)
		check(g.seated() and g.cabin.visible and not g.car.model.visible, t + ": in the seat")
		check(g.cam.projection == Camera3D.PROJECTION_PERSPECTIVE and g.cam.current and g.cab.kind == t, t + ": the view from the seat")
		put(0, -14); await frames(20)
		check(look().z > 0.9, "%s looks ahead %s" % [t, look()])
		check(g.cam.global_position.distance_to(g.car.position) < (14.0 if g.car.flight else 4.0), t + ": the eyes are in the vehicle")
		var from: Vector3 = g.car.position
		await hold(0.5, 40)
		check(g.car.position.z > from.z + 2.0 and absf(g.car.position.x - from.x) < 1.5, "%s drives ahead %s" % [t, g.car.position - from])
		await frames(50)
		check(g.car.velocity.length() < 0.3, "%s stops when the finger is lifted %s" % [t, g.car.velocity.length()])
		for side in [0.9, 0.1]:
			put(0, -14); await frames(4)
			var right: Vector3 = g.cam.global_transform.basis.x
			await hold(side, 35)
			check(signf(look().dot(right)) == (1.0 if side > 0.5 else -1.0) and absf(look().dot(right)) > 0.2, "%s turns to the side of the finger %s" % [t, side])
		if g.cab.plan.has("wheel"):
			var w: Array = g.cab.plan.wheel
			var at: Vector2 = g.cab.spot(g.cabin.size, w[1], w[2]) - Vector2(0, w[3] * 0.36 * g.cab.scale(g.cabin.size))
			put(0, -14); await frames(30)
			from = g.car.position
			g.car.horn.stop(); finger(at, true); await frames(3); finger(at, false); await frames(1)
			check(g.car.horn.playing and g.car.position.distance_to(from) < 0.3, t + ": a tap on the wheel honks")
			var right: Vector3 = g.cam.global_transform.basis.x
			finger(at, true); await frames(2); drag(at + Vector2(130, 0)); await frames(45); finger(at + Vector2(130, 0), false)
			check(look().dot(right) > 0.15 and g.car.position.distance_to(from) > 1.0, t + ": the wheel steers")
		for b in g.ui.get_children():
			if b is BaseButton and b.visible and not b.is_queued_for_deletion():
				var r := Rect2(b.global_position, b.size * b.scale)
				check(Rect2(Vector2.ZERO, g.cabin.size).grow(2).encloses(r) or g.hud_retract > 0.02, "%s: a button off the screen %s" % [t, r])
				for c in g.ui.get_children():
					if c is BaseButton and c != b and c.visible and not c.is_queued_for_deletion() and g.hud_retract < 0.02: check(not r.grow(-3).intersects(Rect2(c.global_position, c.size * c.scale).grow(-3)), "%s: buttons overlap %s" % [t, r])
		# Outside again: everything as it was
		g.swap_seat(); await frames(3)
		check(not g.inside and g.car.model.visible and not g.cabin.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(g.cam.rotation_degrees.x, -50), t + ": back outside")
		check(g.seat_btns[0].position == g.seat_btns[0].get_meta("home") and g.seat_btns[0].scale == Vector2.ONE, t + ": the buttons are back")
	print(every.size(), " vehicles driven, ", done, " checks")
	# A wall: it slows down first, and then it backs up by itself
	g.garage(2); g.pick("fire_truck"); await frames(3); g.swap_seat(); await frames(3)
	put(1, 11, PI / 2); await frames(5)
	check(g.car.ahead <= 1.0, "looks ahead")
	finger(Vector2(g.cabin.size.x / 2, 250), true)
	var backed := false
	var fast := 0.0
	for i in 600:
		await process_frame
		if g.car.wall_contact_t <= 0.0: fast = g.car.velocity.length()
		if g.car.back_t > 0.0: backed = true; break
	finger(Vector2(g.cabin.size.x / 2, 250), false)
	check(backed, "backs up when it is stuck (%s, %s)" % [g.car.position, fast])
	check(fast < 6.0, "slow at the wall %s" % fast)
	var stuck: Vector3 = g.car.position
	await frames(80)
	check(g.car.position.distance_to(stuck) > 1.0 and g.car.back_t <= 0.0, "it really moved back %s" % g.car.position.distance_to(stuck))
	# Things behind are pointed at sideways, not in the middle of the windshield
	put(0, 0); await frames(5)
	check(absf(g.on_ui(Vector3(5, 0, -30)).x - 640) > 900, "behind is behind")
	check(g.way_to(Vector3(0, 0, 40)).normalized().y < -0.9 and g.way_to(Vector3(-40, 0, 0)).normalized().x > 0.9, "the arrow points the right way")
	# Any weather, another vehicle, the car wash, and home
	for i in 5: g.set_weather(i); await frames(4); check(g.seated(), "weather %d" % i)
	g.open_swap(); await frames(3); g.swap_to("mail_truck"); await frames(4)
	check(g.seated() and g.cab.kind == "mail_truck" and not g.car.model.visible, "a new vehicle, still in the seat")
	g.open_swap(); await frames(2); g.swap_to("mail_truck"); await frames(3)
	check(g.seated(), "the same vehicle, still in the seat")
	g.get_muddy(8); g.go_to_wash(); await frames(4)
	check(g.stage == "wash" and not g.cabin.visible, "the car wash from the seat")
	g.wash_job.back(); await frames(5)
	check(g.seated() and g.cam.current and g.cabin.visible, "and back in the seat")
	g.garage(2); await frames(4)
	check(not g.inside and not g.cabin.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and not g.car.driver, "the garage ends it")
	for q in [[7, "moon_rover"], [7, "space_shuttle"], [8, "safari_jeep"]]:
		g.garage(q[0]); g.pick(q[1]); await frames(4); g.swap_seat(); await frames(4)
		check(g.seated(), "world %d" % q[0])
		var from: Vector3 = g.car.position
		await hold(0.5, 60)
		check(g.car.position.distance_to(from) > 2.0, "%s drives there" % q[1])
		g.on_unified_action(); await frames(30)
	g.garage(4); g.pick("fire_boat"); await frames(4)
	check(not is_instance_valid(g.view_btn), "boats have no seat yet, so no button")
	g.garage(0); await frames(3)
	check(sound.missing.is_empty(), "missing voices %s" % [sound.missing])
	print(done, " checks, ", bad, " wrong"); quit(1 if bad else 0)
