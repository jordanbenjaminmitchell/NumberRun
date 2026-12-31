extends SceneTree
## Plays all three games with real touches, through the whole app, the way a phone does.
## Nothing here calls a game's own touch code. Every tap and drag goes in at the glass.
## Run with: godot --headless --fixed-fps 60 --script tests/fingers.gd [-- town|blocky|numbers|rescues] [WxH]
var bad := 0
var flat := Vector2i(2400, 1080)
var done := 0
var app
var save

func _initialize() -> void: run.call_deferred()

func check(ok: bool, what: String) -> bool:
	done += 1
	if not ok:
		bad += 1
		print("FAIL %s: %s" % [root.size, what])
	return ok

# ---------------------------------------------------------------- the finger
## Turns a place on the screen's own canvas into a pixel on the glass.
func glass(p: Vector2) -> Vector2:
	return root.get_screen_transform() * p

func down(p: Vector2, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = glass(p)
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func up(p: Vector2, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = glass(p)
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func move(p: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = glass(p)
	e.relative = Vector2(3, 3)
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(p: Vector2, i := 0) -> void:
	down(p, i)
	await process_frame
	up(p, i)
	await process_frame

func frames(n: int) -> void:
	for i in n: await process_frame

func until(w: String) -> void:
	var by := Time.get_ticks_msec() + 60000
	while app.where != w and Time.get_ticks_msec() < by: await process_frame
	check(app.where == w, "never reached %s, stuck at %s" % [w, app.where])
	await process_frame

func middle(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size / 2)

func buttons(from: Node) -> Array:
	var out: Array = []
	var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for b in from.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion() and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.size.x > 20 and all.has_point(middle(b)): out.append(b)
	return out

## Opens a screen again and again, and presses each of its buttons once with a finger.
func press_all(name: String, open: Callable, from: Callable) -> void:
	await open.call()
	await frames(3)
	var many := buttons(from.call()).size()
	check(many > 0, name + " has buttons")
	for i in many:
		if i > 0:
			await open.call()
			await frames(3)
		var list := buttons(from.call())
		if i >= list.size(): break
		var b: BaseButton = list[i]
		var hit := [false]
		b.pressed.connect(func(): hit[0] = true)
		var where_at := middle(b)
		if OS.has_environment("LOUD"): print(name, " ", i, " ", where_at)
		await tap(where_at)
		check(hit[0], "%s: button %d at %s does not hear a finger" % [name, i, where_at])
		if app.where == "loading":
			while app.where == "loading": await process_frame

# ---------------------------------------------------------------- Siren City
var g
func town_btn(method: String, args := []) -> Button:
	for b in buttons(g.ui):
		for c in b.pressed.get_connections():
			var f: Callable = c.callable
			if f.get_method() == method and f.get_bound_arguments() == args: return b
	check(false, "no button for %s %s" % [method, args])
	return null

func press_town(method: String, args := []) -> void:
	var b := town_btn(method, args)
	if b: await tap(middle(b))

func to_hub() -> void:
	app.in_arcade = false
	app.after = ""
	if app.where != "hub":
		app.open("menu")
		await until("hub")
	await frames(6)
	root.size = flat
	await frames(14)

func enter_town() -> void:
	await to_hub()
	await tap(middle(app.screen.cards[3]))
	await until("siren")
	g = app.screen
	await frames(5)

## Holds a finger to one side of the truck and sees which way it goes.
func steer(way: Vector2, n := 50) -> Vector3:
	var c = g.car
	var from: Vector3 = c.global_position
	var at: Vector2 = g.cam.unproject_position(c.global_position)
	var p := at + way * 40
	down(p)
	for i in n:
		p = at + way * (60 + minf(i * 8, 190))
		p = p.clamp(Vector2(12, 215), root.get_visible_rect().size - Vector2(12, 160))
		move(p)
		await physics_frame
	var went: Vector3 = c.global_position - from
	up(p)
	await process_frame
	check(not c.steering, "lets go")
	return went

func drive_all_ways(what: String) -> void:
	var home: Vector3 = g.car.global_position
	var ways := 0
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		# Traffic can be in the way, so each way gets three tries
		for go in 3:
			g.car.global_position = home
			g.car.velocity = Vector3.ZERO
			g.car.reset_physics_interpolation()
			await frames(40)
			var went := await steer(way, 50 + go * 60)
			if went.x * way.x + went.z * way.y > 1.2:
				ways += 1
				break
	check(ways >= 3, "%s follows a finger only %d of 4 ways" % [what, ways])

func town_test(full: bool) -> void:
	await enter_town()
	check(g.stage == "title", "town opens on its title")
	# The last screen size pressed every button in the settings
	g.gm.profile.minimap = true
	g.gm.profile.hold = false
	if g.gm.is_twin_stick(): g.gm.toggle_twin_stick()
	await press_town("garage", [2])
	check(g.stage == "garage" and g.mode == 2, "Free Drive opens")
	for m in [2, 4, 7, 8]:
		await press_town("open_title")
		await press_town("garage", [m])
		check(g.stage == "garage" and g.mode == m, "garage %d opens" % m)
		var fleet: Array = g.cards.keys()
		if not full: fleet = fleet.slice(0, 1) + fleet.slice(-1)
		for t in fleet:
			if g.stage != "garage": g.garage(m)
			await frames(2)
			var card: Button = g.cards[t]
			await tap(middle(card))
			if not check(g.stage == "drive" and g.car.vehicle_type == t, "tapping %s starts it" % t): continue
			await frames(20)
			await drive_all_ways("%s in world %d" % [t, m])
			# The home button comes back once the finger is up
			await frames(200)
			await press_town("garage", [m])
			check(g.stage == "garage", "home button works after driving " + t)

	# A second finger can press things while the first one steers
	g.garage(2)
	g.pick("fire_truck")
	await frames(30)
	var at: Vector2 = g.cam.unproject_position(g.car.position)
	down(at + Vector2(120, 0))
	await frames(5)
	var siren: bool = g.car.siren_active
	await tap(middle(town_btn("toggle_siren")), 1)
	check(g.car.siren_active != siren, "siren button works with a second finger")
	check(g.car.steering, "and the truck keeps going")
	up(at + Vector2(120, 0))
	await frames(200)
	# A car in the road does not stop the game
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		g.car.position = Vector3.ZERO
		g.car.velocity = Vector3.ZERO
		g.car.reset_physics_interpolation()
		var block = g.district.traffic[0]
		var kept := [block[2], block[0].position]
		block[0].position = Vector3(way.x, 0, way.y) * 5.0
		block[0].reset_physics_interpolation()
		await frames(3)
		var went := await steer(way, 220)
		check(went.x * way.x + went.z * way.y > 4.0, "gets past a stopped car going %s, %s" % [way, went])
		block[0].position = kept[1]
		await frames(100)
	# The little map
	await tap(Vector2(1086 + 130, 114 + 40) + g.off)
	check(g.car.position.x > 60, "the little map jumps across town, %s" % g.car.position)
	# The big button does the job
	await frames(20)
	if is_instance_valid(g.event_button) and g.event_button.is_visible_in_tree():
		var hit := [false]
		g.event_button.pressed.connect(func(): hit[0] = true)
		await tap(middle(g.event_button))
		check(hit[0], "the action button hears a finger")
	else: check(false, "no action button in free drive")

	# Two sticks
	g.settings()
	await frames(2)
	await tap(Vector2(894 + 133, 336 + 41) + g.off)
	check(g.gm.is_twin_stick(), "two sticks can be switched on")
	g.garage(2)
	g.pick("police_car")
	await frames(40)
	var from: Vector3 = g.car.position
	down(Vector2(200, 440) + g.off, 0)
	down(Vector2(1080, 440) + g.off, 1)
	for i in 50:
		move(Vector2(280, 440) + g.off, 0)
		await physics_frame
	check(g.car.position.x - from.x > 1.2, "left stick drives, %s" % (g.car.position - from))
	check(g.car.right_drift_active, "right stick is held too")
	up(Vector2(280, 440) + g.off, 0)
	up(Vector2(1080, 440) + g.off, 1)
	await process_frame
	check(g.car.left_touch_id == -1 and g.car.right_touch_id == -1, "both sticks let go")
	g.gm.toggle_twin_stick()

	# The train
	g.open_title()
	await frames(2)
	await press_town("start_train_mode")
	await frames(3)
	await tap(Vector2(210 + 79, 634) + g.off)
	check(g.train_throttle == 0.0, "train Stop")
	await tap(Vector2(28 + 84, 634) + g.off)
	check(g.train_throttle == -1.0, "train Back")
	await tap(Vector2(568 + 89, 634) + g.off)
	check(g.train_throttle == 1.8, "train Fast")

	# Painting a truck
	for t in ["fire_truck", "police_boat", "dump_truck"]:
		g.garage(3)
		g.paint_boats_tab = t == "police_boat"
		g.garage(3)
		await frames(2)
		if not g.cards.has(t):
			# It is on the next page
			await tap(middle(buttons(g).filter(func(b): return b.position.x > 1150 and b.position.y > 300 and b.size.x == 76)[0]))
			await frames(2)
		await tap(middle(g.cards[t]))
		await frames(5)
		check(g.stage == "shop", "paint shop opens for " + t)
		var hue: float = g.hue
		var sat: float = g.sat
		down(g.WHEEL_CENTER + g.off + Vector2(-60, 40))
		await process_frame
		hue = g.hue
		sat = g.sat
		move(g.WHEEL_CENTER + g.off + Vector2(50, -70))
		await process_frame
		up(g.WHEEL_CENTER + g.off + Vector2(50, -70))
		check(g.hue != hue or g.sat != sat, "color wheel follows a finger")
		var before := JSON.stringify(g.draft)
		var hit := false
		for y in [300, 330, 270, 350, 240]:
			for x in [250, 210, 290, 170, 330]:
				await tap(Vector2(x, y) + g.off)
				if JSON.stringify(g.draft) != before:
					hit = true
					break
			if hit: break
		check(hit, "touching %s paints it" % t)

	# Every button on every menu
	var ui := func(): return g.ui
	var open := {"title": func(): g.open_title(), "settings": func(): g.settings(), "stickers": func(): g.open_stickers("town"), "moon stickers": func(): g.open_stickers("moon"),
		"rescue garage": func(): g.garage(0), "missions": func(): g.garage(0); g.open_missions(), "builder": func(): g.open_truck_builder(0), "album": func(): g.garage(3); g.open_album(),
		"paint": func(): g.garage(3); g.pick("ambulance"), "swap": func(): g.garage(2); g.pick("ambulance"); g.open_swap()}
	for k in open:
		await press_all("town " + k, func():
			if app.where != "siren": await enter_town()
			# The camera waits for a drawn frame, and there is no screen here
			g.shot_busy = false
			g.ui.show()
			open[k].call(), ui)
	if app.where != "siren": await enter_town()
	await press_town("go_home") if g.stage == "title" else g.go_home()
	await until("hub")

## All the rescues, each job done with a finger.
func rescue_test() -> void:
	await enter_town()
	var gm = g.gm
	var o: Vector2 = g.off
	if gm.is_twin_stick(): gm.toggle_twin_stick()
	# The easier way: hold one big button until the job is done
	gm.profile.hold = true
	for s in gm.all_scenarios.slice(0, 105, 7):
		g.garage(int(s.mode == "construction"))
		g.start_chosen_mission(int(s.id))
		g.car.position = g.target
		for i in 240:
			if g.stage != "drive": break
			await process_frame
		var held := false
		for i in 1500:
			if g.stage != "action": break
			if not held:
				for b in buttons(g.ui):
					if b.button_down.get_connections().any(func(c): return c.callable.get_method() == "start_action"):
						down(middle(b))
						held = true
			await process_frame
		up(Vector2(640, 600) + o)
		await frames(3)
		check(g.stage == "win", "rescue %d finished by holding the button, %s" % [s.id, g.stage])
	gm.profile.hold = false
	var kinds := {}
	for s in gm.all_scenarios:
		if int(s.id) == g.SNOW_DAY: continue      # tests/snow.gd
		g.garage(int(s.mode == "construction"))
		g.start_chosen_mission(int(s.id))
		g.car.position = g.target
		var waited := 0
		while g.stage == "drive" and waited < 240:
			waited += 1
			await process_frame
		if not check(g.stage == "action", "rescue %d starts its job" % s.id): continue
		kinds[g.task] = kinds.get(g.task, 0) + 1
		await solve(o)
		for i in 60:
			if g.stage == "win": break
			await process_frame
		check(g.stage == "win", "rescue %d, %s, finished by finger, %s of %s" % [s.id, g.task, g.step, g.total])
	print("jobs done by finger: ", kinds)
	# Two rescues from start to finish: tap the truck, steer all the way there, do the job, tap Next call
	var ends := 0
	for kind in ["police_helicopter", "fire_truck", "ambulance", "crane"]:
		for s in gm.all_scenarios:
			if s.vehicle_type != kind: continue
			g.garage(int(s.mode == "construction"))
			g.s = s
			await frames(2)
			await tap(middle(g.cards[kind]))
			if not check(g.stage == "drive", "tapping the right truck answers the call"): break
			var c = g.car
			var lap := 0
			var p := Vector2.ZERO
			var held := false
			while g.stage == "drive" and lap < 5400:
				lap += 1
				# Head for the next corner on the way there
				var goal: Vector3 = g.target
				if not c.flight:
					var way: Array = g.district.directions(c.position, g.target)
					for q in way:
						var spot := Vector3(q.x, 0, q.y)
						if spot.distance_to(Vector3(c.position.x, 0, c.position.z)) > 2.5:
							goal = spot
							break
					if c.position.distance_to(g.target) < 7: goal = g.target
				var to := Vector2(goal.x - c.position.x, goal.z - c.position.z).normalized()
				p = (g.cam.unproject_position(c.global_position) as Vector2) + to * 170
				if held: move(p)
				else: down(p)
				held = true
				await physics_frame
			if held: up(p)
			if check(g.stage == "action", "%s steered to the rescue by finger, %s from %s after %d" % [kind, c.position, g.target, lap]):
				await solve(o)
				await frames(30)
				if check(g.stage == "win", kind + " finishes the rescue"):
					ends += 1
					await tap(Vector2(640, 613) + g.off)
					check(g.stage == "garage", "Next call works")
			break
	print("whole rescues by finger: ", ends)
	g.go_home()
	await until("hub")

func solve(o: Vector2) -> void:
	await frames(3)
	match g.task:
		"work":
			# With a finger on the glass, along the way that the helping hand shows
			var w = g.work
			var p: Vector2 = w.seen(w.at_work())
			if w.mode() == "drag": down(p + o)
			for i in 3600:
				if g.stage != "action": break
				if w.over > 0: await process_frame; continue
				var to: Vector2 = w.seen(w.guide())
				if w.mode() == "tap":
					if w.pressed: up(p + o)
					if i % 30 == 0: await tap(to + o)
				elif w.mode() == "carry":
					if not w.pressed or w.hold_i < 0:
						if w.pressed: up(p + o)
						p = to
						if i % 20 == 0:
							await process_frame
							down(p + o)
					else:
						p = p.move_toward(to, 9)
						move(p + o)
						if p.distance_to(to) < 12: up(p + o)
				elif not w.pressed:
					if i % 20 == 0:
						up(p + o)
						await process_frame
						p = w.seen(w.at_work() + (Vector3(0, 0.45, 0) if w.kind == "heal" else Vector3.ZERO))
						down(p + o)
				else:
					p = p.move_toward(to, 9)
					move(p + o)
					if w.kind == "mail" and p.distance_to(to) < 30: up(p + o)
				await process_frame
			up(p + o)
		"pattern":
			for i in g.pattern.duplicate(): await tap(Vector2(436 + 204 * i, 610) + o)
		"memory_peek":
			for i in 400:
				if g.stage != "action": break
				var icons: Array = g.mem_icons
				var left: Array = range(4).filter(func(k): return not k in g.hits)
				if left.size() < 2: break
				var a: int = left[0]
				for b in left:
					if b != a and icons[b] == icons[a]:
						await tap(g.path_points[a] + o)
						await tap(g.path_points[b] + o)
						break
				await process_frame
		"scrub":
			down(Vector2(440, 350) + o)
			for i in 40:
				move(Vector2(440 + (i % 8) * 50, 350) + o)
				await process_frame
				if g.stage != "action": break
			up(Vector2(440, 350) + o)
		"traffic_wave":
			for i in 1500:
				if g.stage != "action": break
				if g.wave_green: await tap(Vector2(640, 435) + o)
				await process_frame
		"spin_crank":
			down(Vector2(739, 340) + o)
			for i in 60:
				move(Vector2(640, 340) + Vector2.RIGHT.rotated(i * PI / 6) * 99 + o)
				await process_frame
				if g.stage != "action": break
			up(Vector2(739, 340) + o)
		"pump":
			for i in 8:
				if g.stage == "action": await tap(Vector2(640, 350) + o)
		"count_tap":
			for a in g.path_points.duplicate(): await tap(a + o)
		"pop_bubbles", "catch_drop":
			for i in 900:
				if g.stage != "action": break
				for k in g.total:
					if g.stage != "action" or k in g.hits: continue
					var q: Vector2 = g.path_points[k]
					if g.task == "pop_bubbles": q = g.soap.find(k).p
					else: q.y = fposmod(q.y + g.action_time * 68.0 - 165.0, 310.0) + 165.0
					await tap(q + o)
		_:
			if g.tokens.size():
				for i in g.total:
					if g.stage != "action": break
					down(g.tokens[i] + o)
					await process_frame
					for f in 6:
						move((g.tokens[i] as Vector2).lerp(g.docks[i], (f + 1) / 6.0) + o)
						await process_frame
					if g.stage == "action": up(g.docks[i] + o)
					else: up(Vector2(640, 360) + o)
					await process_frame
			else:
				var pts: Array = g.path_points.duplicate()
				down(pts[0] + o)
				for a in pts:
					move(a + o)
					await process_frame
				up(pts.back() + o)

# ---------------------------------------------------------------- Blocky Blaster
var b
func enter_blocky() -> void:
	await to_hub()
	app.arcade_game("blocky")
	await until("blocky")
	# The phone turns upright, a moment late
	root.size = Vector2i(mini(flat.x, flat.y), maxi(flat.x, flat.y))
	b = app.screen
	await frames(10)

func act(name: String, arg = null) -> bool:
	for list in [b.overlay_hit_rects, b.hit_rects]:
		for h in list:
			if h.action == name and (arg == null or h.arg == arg):
				await tap(h.rect.get_center())
				await frames(12)
				return true
	return false

func blocky_test() -> void:
	await enter_blocky()
	check(b.view == "home", "Blocky opens at home")
	var seen := {}
	for h in b.hit_rects: seen[h.action] = true
	print("Blocky home buttons: ", seen.keys())
	for mode in 4:
		b.start_run(mode, mode)
		await frames(60)
		check(b.view == "play" and b.tray_rects.size() >= 1, "board %d opens" % mode)
		# Tap turns a piece
		var k := -1
		for i in b.g.tray.size():
			if b.g.tray[i] != null and JSON.stringify(b.g.tray[i]) != JSON.stringify(load("res://blocky/scripts/core/Pieces.gd").rotate_piece(b.g.tray[i])): k = i
		if k >= 0:
			var was := JSON.stringify(b.g.tray[k])
			await tap(b.tray_rects[k].get_center())
			check(JSON.stringify(b.g.tray[k]) != was, "a tap turns the piece")
		# Drag pieces on until several have landed
		var landed := 0
		for turn in 6:
			if b.view != "play" or b.score_index >= 0:
				await frames(120)
				if b.view != "play": break
			var put := false
			for i in b.tray_rects.size():
				if put or i >= b.g.tray.size() or b.g.tray[i] == null: continue
				var moves: int = int(b.g.get("moves", b.g.get("left", 0)))
				var tray := JSON.stringify(b.g.tray)
				var start: Vector2 = b.tray_rects[i].get_center()
				down(start)
				await process_frame
				var view := root.get_visible_rect().size
				var p := start
				for y in range(int(view.y * 0.22), int(b.tray_y_pos) + 60, 14):
					for x in range(40, int(view.x) - 30, 18):
						p = Vector2(x, y)
						move(p)
						if b.hover_valid: break
					if b.hover_valid: break
				await process_frame
				var ok: bool = b.hover_valid
				up(p)
				await frames(3)
				if ok:
					check(JSON.stringify(b.g.tray) != tray, "a dragged piece lands on the board")
					put = true
					landed += 1
				moves += 0
			await frames(90)
		check(landed >= 3, "pieces can be dragged on in mode %d, %d landed" % [mode, landed])
		if b.view == "play":
			check(await act("pause"), "there is a pause button")
			check(b.view == "pause", "pause button works, %s" % b.view)
			var names := {}
			for h in b.overlay_hit_rects + b.hit_rects: names[h.action] = true
			if mode == 0: print("Blocky pause buttons: ", names.keys())
		b.view = "home"
		b._mark_dirty()
		await frames(6)
	# Every button at home
	var many: int = b.hit_rects.size()
	for i in many:
		if app.where != "blocky": await enter_blocky()
		b.view = "home"
		b._mark_dirty()
		await frames(6)
		if i >= b.hit_rects.size(): break
		var h: Dictionary = b.hit_rects[i]
		var cover := false
		for j in range(i + 1, b.hit_rects.size()): if b.hit_rects[j].rect.has_point(h.rect.get_center()): cover = true
		if cover: continue
		var was := [b.view, JSON.stringify(b.save_data), b.chosen_mode, b.run.get("pilot", -1)]
		await tap(h.rect.get_center())
		await frames(3)
		while app.where == "loading": await process_frame
		if h.action in ["open_settings", "open_vault", "vault", "settings", "leave", "start", "play"]: check(app.where != "blocky" or [b.view, JSON.stringify(b.save_data), b.chosen_mode, b.run.get("pilot", -1)] != was, "home button %s does something" % h.action)
	# Leaving must land on the arcade and stay there, wherever the button was
	if app.where != "blocky": await enter_blocky()
	b.view = "home"
	b._mark_dirty()
	await frames(6)
	check(await act("leave"), "there is a way home")
	await until("arcade")
	await frames(120)
	check(app.where == "arcade", "leaving Blocky does not open another game")

# ---------------------------------------------------------------- ABC 123 Journey
var m
func enter_numbers() -> void:
	await to_hub()
	await tap(middle(app.screen.cards[0]))
	await until("numbers")
	m = app.screen
	await frames(5)

## Taps or drags until something changes, for screens that talk first.
func keep_on(tries: int, try: Callable, ok: Callable) -> bool:
	for i in tries:
		if ok.call(): return true
		await try.call()
		await process_frame
	return ok.call()

func numbers_test() -> void:
	await enter_numbers()
	for name in ["menu", "shop", "paint", "settings", "daily", "path", "stickers", "make", "duo"]:
		await press_all("numbers " + name, func():
			if app.where != "numbers": await enter_numbers()
			m.open(name), func(): return m.screen)
	if app.where != "numbers": await enter_numbers()
	var view := root.get_visible_rect().size
	for mode in ["num", "big", "clock"]:
		await press_all("map " + mode, func():
			if app.where != "numbers": await enter_numbers()
			m.open("map", {mode = mode}), func(): return m.screen)
		save.cfg.set_value("settings", "pace", "wait")
		if app.where != "numbers": await enter_numbers()
		m.open("run", {mode = mode, level = 1})
		var r = m.screen
		# With no clock running, the buttons do the jumping
		check(await keep_on(900, func():
			for x in buttons(r):
				if x.get("icon_name") in ["jump", "over", "skip"]: await tap(middle(x)), func(): return r.jump >= 0), "the jump button works in " + mode)
		save.cfg.set_value("settings", "pace", "slow")
		m.open("run", {mode = mode, level = 1})
		r = m.screen
		check(await keep_on(900, func(): await tap(Vector2(view.x * 0.5, view.y * 0.6)), func(): return r.jump >= 0), "a tap anywhere jumps in " + mode)
		save.cfg.set_value("settings", "pace", "wait")
	# Two players, two fingers at once
	m.open("duo")
	await frames(5)
	for x in buttons(m.screen):
		if x.label == "Race":
			await tap(middle(x))
			break
	await frames(3)
	var two = m.screen
	if check(two.get("stage") == "play", "two player game starts by finger"):
		for i in 900:
			if two.waiting <= 0: break
			await process_frame
		var both := false
		for i in 600:
			var spots: Array = []
			for q in two.runs:
				var s: Vector2 = Vector2(view.x * 0.25, view.y * 0.6) + q.position
				if is_instance_valid(q.choice_box):
					for x in q.choice_box.get_children(): if x.icon_name == "jump": s = middle(x)
				spots.append(s)
			down(spots[0], 0)
			down(spots[1], 1)
			await process_frame
			up(spots[0], 0)
			up(spots[1], 1)
			if two.runs[0].jump >= 0 and two.runs[1].jump >= 0:
				both = true
				break
			await process_frame
		check(both, "both players can jump at once")
	# Puzzles
	for level in [1, 2, 3, 7, 13, 19]:
		m.open("puzzle", {mode = "puz", level = level})
		var z = m.screen
		await keep_on(900, func(): pass, func(): return z.state == "play" and not z.blocks.is_empty())
		if not check(z.state == "play", "puzzle %d starts" % level): continue
		if z.kind == "launch":
			var aim: Vector2 = z.aim
			down(z.gun + Vector2(200, -160))
			await process_frame
			move(z.gun + Vector2(120, -220))
			await process_frame
			check(z.aim != aim, "the launcher follows a finger")
			up(z.gun + Vector2(120, -220))
		else:
			for q in z.blocks:
				if q.state != "tray" or q.lock: continue
				down(q.home)
				await process_frame
				move(q.home - Vector2(0, 120))
				await process_frame
				check(q.state == "held" and q.pos.distance_to(q.home - Vector2(0, 120)) < 2, "a block follows a finger in puzzle %d, %s" % [level, z.kind])
				up(q.home - Vector2(0, 120))
				break
	# Painting a number
	m.open("paint")
	await frames(5)
	var pa = m.screen
	var art = root.get_node("Art")
	var who: String = pa.who
	var before: int = hash(art.paint[who].get_data())
	down(pa.canvas.get_center() - Vector2(60, 0))
	for i in 12:
		move(pa.canvas.get_center() + Vector2(i * 10 - 60, 0))
		await process_frame
	up(pa.canvas.get_center() + Vector2(60, 0))
	await process_frame
	check(hash(art.paint[who].get_data()) != before, "a finger paints")
	# The eraser takes it off again
	var at := Vector2i(pa.S / 2, pa.S / 2)
	check((art.paint[who] as Image).get_pixelv(at).a > 0.5, "paint in the middle")
	await tap(middle(pa.btns.erase))
	down(pa.canvas.get_center() - Vector2(60, 0))
	for i in 12:
		move(pa.canvas.get_center() + Vector2(i * 10 - 60, 0))
		await process_frame
	up(pa.canvas.get_center() + Vector2(60, 0))
	await process_frame
	check((art.paint[who] as Image).get_pixelv(at).a < 0.1, "the eraser erases")
	# Stickers
	if save.cfg.has_section("stickers"): save.cfg.erase_section("stickers")
	save.cfg.set_value("stickers", "have", ["pizza", "frog"])
	m.open("stickers")
	await frames(3)
	var st = m.screen
	var from: Vector2 = st.slot(0)
	down(from)
	await process_frame
	move(Vector2(view.x * 0.4, view.y * 0.4))
	await process_frame
	up(Vector2(view.x * 0.4, view.y * 0.4))
	await frames(2)
	check(st.placed.size() == 1 and absf(st.placed[0].x - 0.4) < 0.05, "a sticker can be dragged onto the page")
	# Everything else: answer buttons, trays, big number modes
	for q in [["mega", {}], ["collect", {}], ["times", {mode = "times", level = 1}], ["frac", {mode = "frac", level = 1}], ["frac", {mode = "frac", level = 8}], ["frac", {mode = "frac", level = 14}], ["meas", {mode = "meas", level = 1}], ["meas", {mode = "meas", level = 9}], ["shapes", {}], ["arena", {}], ["battle", {mode = "num", level = 6}]]:
		m.open(q[0], q[1])
		await frames(5)
		var got := false
		for i in 1500:
			var list := buttons(m.screen).filter(func(x): return not x.get("icon_name") in ["home", "back", "map"])
			if not list.is_empty():
				var x: BaseButton = list[i % list.size()]
				var hit := [false]
				x.pressed.connect(func(): hit[0] = true)
				await tap(middle(x))
				if hit[0]:
					got = true
					break
			else: await tap(Vector2(view.x * 0.5, view.y * 0.6))
			if q[0] in ["mega", "collect"] and m.screen.get("jump") != null and m.screen.jump >= 0:
				got = true
				break
		check(got, "%s %s answers a finger" % q)
	app.open("menu")
	await until("hub")

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	var args := OS.get_cmdline_user_args()
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(1920, 1200), Vector2i(2048, 1536)]
	var parts := ["town", "blocky", "numbers", "rescues"]
	for a in args:
		if "x" in a and a.split("x")[0].is_valid_int(): sizes = [Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))]
		else: parts = [a]
	root.size = sizes[0]
	save.enlist(1, 1, "Liam")
	# News that slides in is tested in world.gd. Here it would only get in the way of the finger.
	for q in save.FAM: save.give_sticker(q)
	for q in save.STOPS: save.fam_tick(q)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await process_frame
	# One tap skips the opening
	await frames(30)
	await tap(root.get_visible_rect().size / 2)
	await until("hub")
	await frames(120)
	check(app.where == "hub", "skipping the opening does not press what is underneath")
	for z in sizes:
		flat = z
		root.size = z
		await frames(3)
		var was := bad
		if "town" in parts: await town_test(z.x == 2400)
		if "blocky" in parts:
			# The phone turns upright for this one
			await blocky_test()
		if "numbers" in parts: await numbers_test()
		if "rescues" in parts and z in [sizes[0], sizes.back()]: await rescue_test()
		print("%dx%d: %d problems, %d checks so far" % [z.x, z.y, bad - was, done])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
