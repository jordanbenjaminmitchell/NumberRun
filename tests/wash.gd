extends SceneTree
## The car wash in Siren City: mud on every vehicle, the hand wash with real fingers, and the ride through the tunnel.
var done := 0
var bad := 0
var g
func _initialize() -> void: run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("WRONG: ", what)
		if bad > 30: quit(1)
func finger(at: Vector2, down: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id; e.position = at; e.pressed = down
	root.push_input(e, true)
func drag(at: Vector2, id := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id; e.position = at
	root.push_input(e, true)
func frames(n: int) -> void: for i in n: await process_frame
func dive(m: Node, n: String) -> int: return m.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.has_meta(n) and not x.is_queued_for_deletion()).size()

## Drags a finger from spot to spot until the job is done.
func scrub(w, what: String, two := false) -> void:
	var n := 0
	finger(w.left()[0].at, true)
	if two: finger(w.left()[-1].at, true, 1)
	while w.part == what and w.next == "" and n < 3000:
		n += 1
		var rest: Array = w.left()
		if rest.is_empty(): break
		drag(rest[0].at)
		if two: drag(rest[-1].at, 1)
		await process_frame
	finger(Vector2(700, 400), false)
	if two: finger(Vector2(700, 400), false, 1)
	check(n < 3000, "%s can be finished" % what)
	n = 0
	while w.part == what and n < 200: n += 1; await process_frame
	check(w.part != what, "after %s comes the next thing" % what)

func run() -> void:
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	var save = root.get_node("Save"); var sound = root.get_node("Sound")
	save.enlist(save.who, 1, "Liam")
	await frames(3)
	app.play("siren")
	while app.where != "siren": await process_frame
	await frames(10)
	g = app.screen
	var D = load("res://siren/scripts/Dirt.gd")
	for id in ["muddy", "menu", "spray", "soap", "rinse", "missed", "clean", "ride", "foam", "rollers", "dry", "done", "honk"]: check(ResourceLoader.exists("res://voice/wa_%s.mp3" % id), "a recording of wa_" + id)
	for q in ["sponge", "sprayer", "carwash", "steering", "star"]: check(ResourceLoader.exists("res://art/e_%s.png" % q), "a picture of " + q)
	var every: Array = g.gm.VEHICLE_CATALOG.keys() + ["custom_truck", "safari_jeep", "moon_rover", "space_shuttle"]
	# Mud sticks to every vehicle, on its surface, and washes off again without a trace
	for t in every:
		var m := Node3D.new()
		g.add_child(m); g.toys.truck(m, t, g.gm.skin(t)); g.toys.decorate(m, t)
		var d = D.new(m)
		var parts := m.find_children("*", "", true, false).size()
		d.splash(20)
		check(d.spots.size() >= 14, "%s gets muddy (%d)" % [t, d.spots.size()])
		for s in d.spots:
			check(d.box.grow(0.05).has_point(s.p), t + " mud is on the vehicle")
			check(s.mesh != null and s.mesh.mesh.get_surface_count() == 1, t + " mud can be seen")
			var on: Node = s.mesh
			while on != m and on != null: on = on.get_parent()
			check(on == m, t + " mud moves along with it")
			var h: Dictionary = d.hit(s.p + s.n * 0.01, -s.n)
			check(not h.is_empty() and h.position.distance_to(s.p) < 0.02, t + " mud touches the surface")
			var part: Node3D = d.node_of(h.get("face_index", 0))
			check(m.is_ancestor_of(part), t + " the part under the mud is known")
		for s in d.spots: s.a = 0.5; d.show_spot(s)
		d.clear()
		check(m.find_children("*", "", true, false).size() == parts and d.spots.is_empty(), t + " is clean again")
		m.free()
	print(every.size(), " vehicles checked, ", done, " checks")

	# In town: a puddle makes it dirty, the mud stays, and the way to the wash is shown
	g.garage(2); g.pick("police_car"); await frames(5)
	check(not g.dirty and g.coat == null, "starts clean")
	g.car.position = g.mud[1]; await frames(30)
	check(g.dirty and g.coat.spots.size() >= 5, "a puddle makes it muddy")
	check(dive(g.car.model, "mud") >= 5, "the mud is on the car in town")
	var few: int = g.coat.spots.size()
	g.car.position = Vector3.ZERO; await frames(60)
	g.car.position = g.mud[1]; await frames(60)
	check(g.coat.spots.size() > few, "a second puddle makes it muddier")
	# Muddy and at the wash: it opens by itself. Back out: still muddy, and it does not open again until they leave.
	g.car.position = g.wash; await frames(4)
	check(g.stage == "wash" and is_instance_valid(g.wash_job), "the wash opens for a muddy car")
	check(g.wash_job.part == "spray" and not g.town.visible, "it starts with the mud")
	g.swipe_back(); await frames(4)
	check(g.stage == "drive" and g.dirty and g.town.visible and g.car.enabled, "leaving early brings back a muddy car")
	check(g.cam.current, "the town camera is back")
	await frames(20)
	check(g.stage == "drive", "it does not pull them back in")
	check(is_instance_valid(g.event_button) and (g.is_job_ready() or g.event_button.get_meta("read") == "Car Wash"), "the button says Car Wash")
	g.car.position = Vector3(0, 0, 0); await frames(10)
	g.car.position = g.wash; await frames(4)
	check(g.stage == "wash", "coming back opens it again")
	# The hand wash, with one finger and then with two
	for two in [false, true]:
		var w = g.wash_job
		check(w.part == "spray" and w.skin.spots.size() >= 10, "mud to spray off")
		for s in w.skin.spots:
			var at: Vector2 = w.seen(s.p)
			check(Rect2(Vector2.ZERO, w.size).grow(-20).has_point(at), "every spot is on the screen")
			for b in w.btns.values(): check(not b.get_rect().has_point(at), "no spot is under a button")
		await frames(3)
		check(w.left().size() == w.skin.spots.size(), "nothing washes off by itself")
		await scrub(w, "spray", two)
		check(w.skin.spots.all(func(s): return s.a == 0.0) and dive(w.model, "mud") == 0, "all mud is gone")
		check(w.part == "soap" and w.soap.size() >= 14, "places to soap (%d)" % w.soap.size())
		await scrub(w, "soap", two)
		check(w.part == "rinse" and w.soap.all(func(s): return s.a == 1.0), "soap everywhere")
		await scrub(w, "rinse", two)
		check(w.part == "after" and w.btns.has("ride") and w.btns.has("done"), "then ride or stop")
		check(not w.muddy, "it is clean")
		if two: break
		w.btns.done.pressed.emit(); await frames(5)
		check(g.stage == "drive" and not g.dirty and dive(g.car.model, "mud") == 0, "a clean car in town")
		check(g.car.position.z > g.wash.z + 4, "in front of the wash")
		await frames(20)
		check(g.stage == "drive", "a clean car can drive on")
		g.get_muddy(20); g.car.position = Vector3.ZERO; await frames(5); g.car.position = g.wash; await frames(4)
	# The ride after the hand wash, seen from both places
	var w = g.wash_job
	w.btns.ride.pressed.emit(); await frames(3)
	check(w.part == "ride" and w.gone < 2, "the ride starts")
	var n := 0
	var slow := 0.0
	while is_instance_valid(w) and not w.is_queued_for_deletion() and n < 9000:
		n += 1
		if n == 60: slow = w.pace; finger(Vector2(700, 300), true)
		if n == 160: check(w.pace > slow + 1, "holding a finger down goes faster"); finger(Vector2(700, 300), false)
		if n % 200 == 0 and w.part == "ride": w.btns.view.pressed.emit()
		if w.part == "ride":
			check(w.model.visible != w.seat, "the vehicle shows from outside")
			for r in w.rolls:
				if r.side != 0 and absf(r.z - w.gone) < 1.0: check(r.at > w.skin.box.size.x * w.k * 0.5 + 0.2, "rollers do not cut into the vehicle")
		await process_frame
	check(n < 9000 and g.stage == "drive" and not g.dirty, "the ride ends in town by itself (%d)" % n)
	# Every vehicle fits, also muddy and straight into the tunnel
	for t in every:
		g.garage(2); g.pick(t); await frames(2)
		g.get_muddy(16)
		check(g.dirty, t + " muddy")
		g.open_wash(); await frames(2)
		w = g.wash_job
		var r: Rect2 = w.frame()
		check(Rect2(Vector2(0, -60), w.size + Vector2(0, 80)).encloses(r) and r.size.x > 420, "%s fits the screen %s" % [t, r])
		check(w.skin.spots.size() >= 10, t + " has mud to spray (%d)" % w.skin.spots.size())
		w.start_ride(); await frames(2)
		check(dive(w.model, "mud") > 8, t + " is muddy in the tunnel")
		# The driver's seat of this very vehicle, with everything in it
		w.swap_view(); await frames(2)
		var cab = w.cab
		check(cab.kind == t and w.seat and not w.model.visible, t + " has a cab of its own")
		check(cab.pic("dash_" + t) != null and cab.pic("frame_" + cab.plan.frame) != null, t + " cab pictures")
		check(cab.plan.has("wheel") or cab.plan.has("sticks"), t + " has something to steer with")
		if cab.plan.has("wheel"): check(cab.pic("wheel_" + cab.plan.wheel[0]) != null, t + " wheel")
		for q in cab.plan.get("sticks", []): check(cab.pic("stick_" + q[0]) != null, t + " stick " + q[0])
		if cab.plan.has("hood"): check(cab.pic("hood_" + cab.plan.hood) != null or cab.pic("front_" + cab.plan.hood) != null, t + " hood")
		for q in cab.plan.get("dials", []) + cab.plan.get("lamps", []): check(Rect2(Vector2.ZERO, w.size).has_point(cab.spot(w.size, q[0], q[1])), t + " dial on the screen")
		if cab.plan.has("wheel"):
			var at: Vector2 = cab.spot(w.size, cab.plan.wheel[1], cab.plan.wheel[2]) - Vector2(0, cab.plan.wheel[3] * 0.4 * cab.scale(w.size))
			finger(at, true); await frames(1)
			check(cab.pushed > 0.0 and g.car.horn.playing, t + " honks at the wheel"); finger(at, false)
		w.swap_view()
		w.gone = 30.0; await frames(2)
		check(w.soap.any(func(s): return s.a > 0.4), t + " has soap on")
		w.gone = 50.0; await frames(2)
		check(dive(w.model, "mud") == 0 and w.soap.all(func(s): return s.a == 0.0) and not w.muddy, t + " comes out clean")
		w.leave(); await frames(2)
		check(g.stage == "drive" and not g.dirty and g.car.vehicle_type == t, t + " drives on")
	# The button in the corner goes there from the other end of town
	g.garage(2); g.pick("ambulance"); await frames(3)
	g.car.position = Vector3(90, 0, 90); await frames(3)
	var there = g.ui.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and b.visible and b.get_meta("read", "") == "Car Wash" and b.position.y < 200)
	check(there.size() == 1, "a car wash button in the corner")
	there[0].pressed.emit(); await frames(2)
	check(g.stage == "wash" and g.wash_job.part == "menu", "it opens the wash")
	g.wash_job.back(); await frames(2)
	check(g.stage == "drive" and g.car.position.distance_to(g.wash) < 8, "and then they are at the wash")
	# Going home from the wash leaves nothing behind
	g.garage(2); g.pick("fire_truck"); await frames(2)
	g.car.position = g.wash + Vector3(0, 0, 4); await frames(3)
	if g.is_job_ready(): g.open_wash()
	else: g.on_unified_action()
	await frames(2)
	check(g.stage == "wash" and g.wash_job.part == "menu", "a clean truck gets to choose")
	for b in g.wash_job.btns.values(): check(b.get_meta("read", "") != "" or b.label != "" or b.icon_name == "back", "every button can be read out loud")
	var kids: int = g.get_child_count()
	g.set_weather(0); var bright: float = g.light.light_energy
	g.wash_job.start_ride(); await frames(4)
	g.garage(2); await frames(3)
	check(not is_instance_valid(g.wash_job) and g.cam.current and g.stage == "garage", "the garage closes the wash")
	check(g.get_child_count() <= kids, "nothing stays behind")
	check(is_equal_approx(g.light.light_energy, bright), "the light is back")
	check(sound.missing.is_empty(), "missing voices %s" % [sound.missing])
	print(done, " checks, ", bad, " wrong"); quit(1 if bad else 0)
