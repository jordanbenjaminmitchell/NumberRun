extends SceneTree
## Every rescue that is done with the machine itself: played with a finger that follows the helping hand, and once more with the one big button.
var g
var bad := 0
var done := 0
func _initialize(): go.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("FAIL ", what)
func press(p: Vector2, down := true) -> void:
	var e := InputEventMouseButton.new()
	e.position = p + g.off; e.button_index = 1; e.pressed = down
	g._unhandled_input(e)
func drag(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p + g.off
	g._unhandled_input(e)
func open(id: int) -> void:
	var s = g.gm.all_scenarios.filter(func(q): return int(q.id) == id)[0]
	g.garage(int(s.mode == "construction"))
	g.start_chosen_mission(id)
	g.car.position = g.target
	g._process(0.01)
func go():
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://siren/scenes/Main.tscn")
	await scene_changed
	g = current_scene
	var R = load("res://siren/scripts/Rescue.gd")
	# How many different things there are to do, and that no car or truck does the same thing every time
	var kinds := {}
	var by := {}
	for s in g.gm.all_scenarios:
		var id := int(s.id)
		var k: String = "snow" if id == g.SNOW_DAY else R.JOBS[id][0] if R.JOBS.has(id) else ""
		if k == "":
			open(id)
			k = g.task
		kinds[k] = true
		if not by.has(s.vehicle_type): by[s.vehicle_type] = {}
		by[s.vehicle_type][k] = true
	print(kinds.size(), " kinds: ", by.keys().map(func(v): return "%s %d" % [v, by[v].size()]))
	check(kinds.size() >= 65, "65 different things to do, %d" % kinds.size())
	for v in ["mail_truck", "bulldozer", "dump_truck", "excavator", "crane", "tow_truck"]: check(by[v].size() >= 3, v + " has more than one job")
	for v in ["fire_truck", "police_car", "ambulance"]: check(by[v].size() >= 12, v + " has many")
	var only = OS.get_environment("ONLY")
	for hold in [false, true]:
		g.gm.profile.hold = hold
		for id in R.JOBS:
			if only != "" and not str(id) in only.split(","): continue
			open(id)
			check(g.stage == "action" and g.task == "work" and is_instance_valid(g.work), "%d opens" % id)
			var w = g.work
			check(ResourceLoader.exists("res://voice/%s.mp3" % w.line()), "voice " + w.line())
			var secs := 0.0
			var finger: Vector2 = w.seen(w.at_work())
			var high := 0.0
			if hold: g.start_action()
			elif w.mode() == "drag" and not w.kind in ["heal", "mail"]: press(finger)
			while g.stage == "action" and secs < 90:
				if not hold and w.over == 0:
					var to: Vector2 = w.seen(w.guide())
					if w.mode() == "tap":
						if w.pressed: press(to, false)
						if int(secs * 60) % 40 == 0: press(to); press(to, false)
					elif w.mode() == "carry":
						if not w.pressed or w.hold_i < 0:
							if w.pressed: press(finger, false)
							finger = to
							if int(secs * 60) % 20 == 0: press(finger)
						else:
							finger = finger.move_toward(to, 9)
							drag(finger)
							if finger.distance_to(to) < 12: press(finger, false)
					elif w.kind == "heal":
						if not w.pressed: finger = w.seen(w.at_work() + Vector3(0, 0.45, 0)); press(finger)
						else: finger = finger.move_toward(to, 8); drag(finger)
					elif w.kind == "mail":
						if not w.pressed:
							if int(secs * 60) % 30 == 0: finger = w.seen(w.parcel.position); press(finger)
						else:
							finger = finger.move_toward(to, 9)
							drag(finger)
							if finger.distance_to(to) < 30: press(finger, false)
					else:
						if not w.pressed: finger = w.seen(w.at_work()); press(finger)
						finger = finger.move_toward(to, 8)
						drag(finger)
				check(g.progress >= high - 0.001 or g.stage != "action", "%d never goes back" % id); high = g.progress
				g._process(1 / 60.0)
				secs += 1 / 60.0
				if OS.get_environment("SHOW") != "" and int(secs * 60) % 60 == 0 and secs < 25: print("  %.0f share %.2f at %s guide %s hook %s car %.1f %.1f turn %.2f got %d parcel %s" % [secs, w.share, w.at, w.guide(), w.hook, w.cx, w.cz, w.turn, w.got, w.parcel.position if w.parcel else ""])
				if int(secs * 60) % 30 == 0: await process_frame
			check(g.stage == "win", "%d %s %s is finished, at %.2f after %.0f s" % [id, w.kind, "by holding" if hold else "by finger", g.progress, secs])
			print("%s %3d %-6s %5.1f s" % ["hold  " if hold else "finger", id, w.kind, secs])
			var p: Vector3 = g.car.position
			check(is_finite(p.x) and p.distance_to(g.target) < 12, "%d the vehicle is still here" % id)
			for i in 30: g._process(1 / 60.0)
			check(is_instance_valid(g.work), "the scene stays for the party")
			await process_frame
	# Two minutes of wild fingers on every kind of job: nothing breaks, nothing gets lost, and it can still be finished
	g.gm.profile.hold = false
	seed(7)
	for id in [4, 85, 31, 41, 46, 44, 86, 11, 100, 48, 61, 21] + R.JOBS.keys().filter(func(q): return not R.JOBS[q][0] in R.OLD):
		if only != "" and not str(id) in only.split(","): continue
		open(id)
		var w = g.work
		for i in 2400:
			if g.stage != "action": break
			var p := Vector2(randf_range(0, 1280), randf_range(120, 640))
			match randi() % 9:
				0: press(p)
				1: press(p, false)
				2, 3, 4: drag(p)
			g._process([1 / 60.0, 1 / 30.0, 0.12][randi() % 3])
			check(is_finite(w.hook.x + w.hook.y + w.cx + w.cz + w.sx + w.bed) and absf(w.cx) < 8 and absf(w.hook.x) < 9, "%d sane numbers" % id)
			if i % 200 == 0: await process_frame
		if g.stage == "action":
			press(Vector2(640, 400), false)
			g.gm.profile.hold = true
			g.start_action()
			for i in 5400:
				if g.stage != "action": break
				g._process(1 / 60.0)
			check(g.stage == "win", "%d %s can still be finished after that, at %.2f" % [id, w.kind, g.progress])
			g.gm.profile.hold = false
		await process_frame
	g.garage(0)
	await process_frame
	check(not is_instance_valid(g.work), "and is gone afterwards")
	print(done, " checks, ", bad, " wrong")
	quit(1 if bad else 0)
