extends "res://tests/wash.gd"
## Driving from the inside: every vehicle, with a real finger, in town, on the Moon and with the dinosaurs.
func hold(x: float, n: int, y := 0.4) -> void:
	finger(Vector2(g.cabin.size.x * x, g.cabin.size.y * y), true)
	await frames(n)
	finger(Vector2(g.cabin.size.x * x, g.cabin.size.y * y), false)
func put(x: float, z: float, turn := 0.0) -> void:
	g.car.position = Vector3(x, 0, z); g.car.rotation.y = turn; g.car.velocity = Vector3.ZERO; g.car.reset_physics_interpolation()
func look() -> Vector3: return -g.cam.global_transform.basis.z
func cab_whole(cab, t: String) -> void:
	check(cab.pic("dash_" + t) != null and cab.pic("frame_" + cab.plan.frame) != null, t + " pictures")
	if cab.plan.has("wheel"): check(cab.pic("wheel_" + cab.plan.wheel[0]) != null, t + " wheel")
	for q in cab.plan.get("sticks", []): check(cab.pic("stick_" + q[0]) != null, t + " stick " + q[0])
	check(cab.pic("hood_" + cab.plan.hood) != null, t + " bow")
func run() -> void:
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	var save = root.get_node("Save"); var sound = root.get_node("Sound")
	save.enlist(save.who, 1, "Liam")
	await frames(3); app.play("siren")
	while app.where != "siren": await process_frame
	await frames(10); g = app.screen
	# Off until a grown-up turns it on: no button anywhere, and nothing starts in the seat
	check(not g.seats_on(), "the driver's view is off at first")
	g.want_seat = true
	g.garage(2); g.pick("police_car"); await frames(4)
	check(not g.inside and not is_instance_valid(g.view_btn), "no Inside button in the street")
	g.garage(2); await frames(2); g.want_seat = true; g.start_train_mode(); await frames(5)
	check(not g.inside and not is_instance_valid(g.view_btn), "and none on the train")
	g.want_seat = false
	g.settings(); await frames(2)
	g.toggle_setting("seat"); await frames(2)
	check(g.seats_on(), "the setting turns it on")
	for k in ["dr_in", "dr_back", "dr_train", "ui_inside", "ui_outside"]: check(ResourceLoader.exists("res://voice/%s.mp3" % k), k)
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
	g.garage(2); await frames(4); g.want_seat = false
	check(not g.inside and not g.cabin.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and not g.car.driver, "the garage ends it")
	for q in [[7, "moon_rover"], [7, "space_shuttle"], [8, "safari_jeep"]]:
		g.want_seat = false; g.garage(q[0]); g.pick(q[1]); await frames(4); g.swap_seat(); await frames(4)
		check(g.seated(), "world %d" % q[0])
		var from: Vector3 = g.car.position
		await hold(0.5, 60)
		check(g.car.position.distance_to(from) > 2.0, "%s drives there" % q[1])
		g.on_unified_action(); await frames(30)
	# Boats
	var C = load("res://siren/scripts/Cab.gd")
	for t in g.gm.BOAT_CATALOG:
		g.want_seat = false
		g.garage(4); g.pick(t); await frames(4)
		check(is_instance_valid(g.view_btn), t + " has a seat")
		g.swap_seat(); await frames(4)
		check(g.seated() and g.cab.kind == t and not g.car.model.visible, t + ": at the wheel")
		cab_whole(g.cab, t)
		for side in [0.5, 0.9, 0.1]:
			g.car.position = Vector3(300, 0, 0); g.car.rotation.y = 0; g.car.velocity = Vector3.ZERO; g.car.reset_physics_interpolation(); await frames(4)
			var from: Vector3 = g.car.position
			var right: Vector3 = g.cam.global_transform.basis.x
			check(look().z > 0.9 and g.cam.global_position.y > 1.5, t + ": looks over the water")
			await hold(side, 45)
			check(g.car.position.distance_to(from) > 1.5, "%s sails %s" % [t, g.car.position - from])
			if side == 0.5: check(absf(look().dot(right)) < 0.12, t + ": straight on")
			else: check(signf(look().dot(right)) == signf(side - 0.5) and absf(look().dot(right)) > 0.12, "%s turns %s" % [t, look().dot(right)])
		g.on_unified_action(); await frames(20); check(g.seated(), t + " works from the seat")
		g.swap_seat(); await frames(3)
		check(not g.inside and g.car.model.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, t + ": back outside")
	# The train
	g.want_seat = false; g.start_train_mode(); await frames(5)
	check(g.stage == "train" and not g.inside and is_instance_valid(g.view_btn), "the train starts outside")
	g.view_btn.pressed.emit(); await frames(5)
	check(g.aboard() and g.cabin.visible and not g.train.visible and g.cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "in the cab of the engine")
	cab_whole(g.cab, "train")
	check(look().x < -0.95 and absf(g.cam.global_position.z - 31.0) < 0.1, "looks along the track")
	for b in g.ui.get_children():
		if b is BaseButton and b.visible and not b.is_queued_for_deletion():
			var r := Rect2(b.global_position, b.size * b.scale)
			check(Rect2(Vector2.ZERO, g.cabin.size).grow(2).encloses(r), "train: a button off the screen %s" % r)
			for c in g.ui.get_children(): if c is BaseButton and c != b and c.visible and not c.is_queued_for_deletion(): check(not r.grow(-3).intersects(Rect2(c.global_position, c.size * c.scale).grow(-3)), "train: buttons overlap %s" % r)
	var mid := Vector2(g.cabin.size.x * 0.4, g.cabin.size.y * 0.5)
	g.train_throttle = 1.0; g.train_x = 20.0
	finger(mid, true); drag(mid + Vector2(0, g.cabin.size.y * 0.14)); await frames(2)
	check(g.train_throttle == 0.0, "down is stop")
	await frames(90); check(absf(g.train_speed) < 0.4, "it stops %s" % g.train_speed)
	drag(mid + Vector2(0, g.cabin.size.y * 0.27)); await frames(60)
	check(g.train_throttle == -1.0 and g.train_speed < -1.0, "further down is back")
	drag(mid - Vector2(0, g.cabin.size.y * 0.2)); await frames(60)
	check(g.train_throttle > 1.0 and g.train_speed > 1.0, "up is fast")
	finger(mid, false)
	g.car.horn.stop(); var cord := Vector2(g.cabin.size.x * 0.775, g.cabin.size.y * 0.2)
	finger(cord, true); await frames(1); finger(cord, false); check(g.train_throttle > 1.0, "the cord does not touch the lever")
	# All the way round: dark in the tunnels, light in town, and never a jump in the light
	g.train_jobs.start("stars", 99.0); g.train_throttle = 1.8; g.train_x = 30.0
	var last: float = g.train_x
	var dark := 0; var jumps := 0
	for i in 1500:
		await process_frame
		if g.tunnel_dark() > 0.95: dark += 1
		if absf(g.train_x - last) > 20.0: jumps += 1; check(g.tunnel_dark() > 0.99, "it goes round in the dark")
		if absf(g.train_x) < 38.0: check(g.tunnel_dark() < 0.01, "light in town")
		if g.train_x < -41.8 or g.train_x > 44.6: check(g.tunnel_dark() > 0.95, "dark in the hill %s" % g.train_x)
		last = g.train_x
	check(jumps >= 1 and dark > 20, "through the tunnel and out again (%d)" % jumps)
	g.train_jobs.start("passengers", 99.0); g.train_x = g.train_jobs.station_x(); g.train_throttle = 0.0; g.train_speed = 0.0; await frames(3)
	check(g.train_jobs.at_station() and is_instance_valid(g.train_action_btn), "a station")
	g.train_pickup_station(); await frames(10)
	g.view_btn.pressed.emit(); await frames(5)
	check(not g.inside and g.train.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(g.cam.rotation_degrees.x, -44), "outside the train again")
	for b in g.train_btns: check(b.position == b.get_meta("home") and b.scale == Vector2.ONE, "the train buttons are back")
	# Missions: they stay in the seat from one to the next, and the rescue itself is shown from outside
	g.want_seat = false
	for q in g.gm.all_scenarios:
		g.s = q; g.gm.current_scenario = q; g.garage(1 if q.mode == "construction" else 0); g.s = q; g.gm.current_scenario = q
		g.pick(q.vehicle_type); await frames(3)
		if g.stage != "drive": continue
		if not g.inside: g.swap_seat(); await frames(2)
		check(g.seated() and g.want_seat, "%s from the seat" % q.vehicle_type)
		g.car.position = Vector3(g.target.x, g.car.position.y, g.target.z); await frames(3)
		if int(q.id) == g.SNOW_DAY:
			check(g.stage == "snow" and not g.inside and not g.cabin.visible, "the snowball fight is not in the seat")
			continue
		check(g.stage == "action" and not g.inside and g.car.model.visible and g.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and not g.cabin.visible, "%s: the rescue is seen from outside, %s" % [q.vehicle_type, g.stage])
	for k in ["house", "tank", "clock"]:
		g.start_math(k); await frames(5)
		check(g.seated(), "math from the seat: " + k)
		if k == "house":
			for q in g.math_sites: check(g.on_ui(q.at) is Vector2, "house")
			var goal = g.math_sites.filter(func(q): return q.n == g.math.answer)[0]
			g.car.position = Vector3(goal.at.x, 0, goal.at.z); await frames(4)
			check(g.stage == "math" or g.math_sites.size() == 3, "the house counts")
	g.open_title(); await frames(3)
	check(not g.want_seat and not g.inside and not g.cabin.visible, "the title starts fresh")
	g.garage(0); await frames(3)
	check(sound.missing.is_empty(), "missing voices %s" % [sound.missing])
	print(done, " checks, ", bad, " wrong"); quit(1 if bad else 0)
