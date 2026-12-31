extends SceneTree
## Pausing a shot mid-roll: planned pause points, a prediction that is exact from
## the paused moment, and the pause items that change the shot.

var failures := 0
var g: Node


func check(c: bool, m: String) -> void:
	print("  ", "ok  " if c else "FAIL ", m)
	if not c:
		failures += 1


func _initialize() -> void:
	call_deferred("_go")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _until(cond: Callable, limit: int) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _point_mouse(p: Vector2) -> void:
	g.mouse_pos = g.view.base_position + p * g.TABLE_SCALE


func _press(k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	root.push_input(e)
	var up := InputEventKey.new()
	up.keycode = k
	up.physical_keycode = k
	up.pressed = false
	root.push_input(up)


func _fresh_shot() -> void:
	g._new_run()
	await _until(func(): return g.state == g.S.AIM, 200)
	await _frames(3)
	g.coaching = false
	g.fine_aim = true
	g.aim_dir = (Rack.FOOT - g.sim.pos[0]).normalized()
	g.guide_dirty = true
	await _frames(2)


func _go() -> void:
	check(Catalog.PERKS.size() == 100, "100 Elements (%d)" % Catalog.PERKS.size())
	g = load("res://pocket/main.tscn").instantiate()
	root.add_child(g)
	await _frames(3)

	print("pause at a set time, and the prediction from there is exact")
	await _fresh_shot()
	g.pause_at = 0.35
	g._shoot(0.9)
	await _until(func(): return g.state == g.S.HOLD, 300)
	check(g.state == g.S.HOLD and g.sim.time >= 0.35 and g.sim.time < 0.4, "the shot pauses at the planned moment (%.3f)" % g.sim.time)
	check(g.sim.moving(), "with the balls still moving")
	await _until(func(): return g.fc_sim == null, 400)
	var paths: Array = g.view.forecast_paths
	check(paths.size() > 3, "the prediction from the paused moment shows every moving ball (%d)" % paths.size())
	var predicted := {}
	for i in g.fc_paths:
		predicted[i] = g.fc_paths[i][g.fc_paths[i].size() - 1]
	var truth: PoolSim = g.sim.clone()
	truth.settle()
	var worst := 0.0
	for i in predicted:
		if truth.alive[i] == 1:
			worst = maxf(worst, (predicted[i] as Vector2).distance_to(truth.pos[i]))
	check(worst < 0.5, "and every ball ends where it really will (%.3f off)" % worst)

	print("pause items")
	g.run.tools.assign(["secondstrike", "blink", "wall"])
	g.run.tool_charges = {"secondstrike": 1, "blink": 1, "wall": 1}
	g.run.quick_used = false
	g.run.perks.assign(["stillness", "afterimage", "quickhands"])
	var ci: int = g._cue_index()
	var target: Vector2 = g.sim.pos[ci] + Vector2(0, -200)
	g._use("secondstrike")
	check(g.hold_action == "strike", "Second Strike waits for an aim")
	_point_mouse(target)
	g.power = 0.5
	g._hold_click()
	var v: Vector2 = g.sim.vel[ci]
	check(v.length() > 100.0 and v.normalized().dot((target - g.sim.pos[ci]).normalized()) > 0.99, "Second Strike sends the cue ball where you aimed")
	check(int(g.run.tool_charges.secondstrike) == 1, "Quick Hands makes the first Catalyst this table free")
	var blink_to := Vector2(150, 120)
	var speed_before: float = g.sim.vel[ci].length()
	g._use("blink")
	_point_mouse(blink_to)
	g._hold_click()
	check(g.sim.pos[ci].distance_to(blink_to) < 0.01 and absf(g.sim.vel[ci].length() - speed_before) < 0.01, "Blink moves the cue ball and keeps its speed")
	check(int(g.run.tool_charges.blink) == 0 and g.run.tools.has("blink"), "after that a Catalyst spends its use and stays in the Kit")
	var segs: int = g.sim.layout.segments.size()
	g._use("wall")
	_point_mouse(Vector2(600, 100))
	g._hold_click()
	_point_mouse(Vector2(600, 260))
	g._hold_click()
	check(g.sim.layout.segments.size() == segs + 2 and g.view.temp_walls.size() == 1, "Pop-up Wall adds a real wall")
	check(int(g.run.tool_charges.wall) == 0, "Force Field spends its use too")
	var boosts: Array = g.sim.events.filter(func(e): return e.type == "boost")
	g._play_on()
	check(g.state == g.S.ROLL, "play resumes")
	await _until(func(): return g.state == g.S.AIM or g.state == g.S.PLACE or g.state == g.S.SHOP or g.state == g.S.OVER, 4000)
	check(g.view.temp_walls.is_empty() and g.layout.segments.size() == segs, "the wall is gone after the shot")

	print("plan a pause on the prediction")
	await _fresh_shot()
	g.run.perks.clear()
	g._toggle_plan()
	g.forecast_timer = 0.0
	await _frames(2)
	await _until(func(): return g.fc_sim == null and g.fc_paths.has(0), 300)
	var cue_path: PackedVector2Array = g.fc_paths[0]
	var mid := cue_path[cue_path.size() / 3]
	_point_mouse(mid)
	g._update_plan_hover()
	g._set_pause_point()
	check(g.pause_at > 0.0 and g.view.plan_marker != Vector2.INF, "clicking the locked line sets a pause point")
	g._toggle_plan()
	g._shoot(0.85)
	await _until(func(): return g.state == g.S.HOLD, 400)
	check(g.state == g.S.HOLD and g.sim.pos[0].distance_to(mid) < 12.0, "the shot pauses where it was planned (%.1f away)" % g.sim.pos[0].distance_to(mid))
	g._play_on()
	await _until(func(): return g.state == g.S.AIM or g.state == g.S.PLACE or g.state == g.S.SHOP or g.state == g.S.OVER, 4000)

	print("pause on the first hit")
	await _fresh_shot()
	g.settings.pause_on_hit = true
	g._shoot(0.9)
	await _until(func(): return g.state == g.S.HOLD, 300)
	check(g.state == g.S.HOLD and g.sim.cue_contacted, "the setting pauses the moment the cue ball hits (state %d, contacted %s, pause_at %.2f, auto %s)" % [g.state, g.sim.cue_contacted, g.pause_at, g.auto_paused])
	g._play_on()
	await _until(func(): return g.state != g.S.ROLL and g.state != g.S.STRIKE and g.state != g.S.TALLY, 1500)
	check(g.state != g.S.HOLD, "and only once per shot")
	g.settings.pause_on_hit = false
	print("real keys")
	await _fresh_shot()
	var before: Vector2 = g.aim_dir
	_press(KEY_LEFT)
	await _frames(1)
	check(absf(rad_to_deg(before.angle_to(g.aim_dir)) + 0.25) < 0.01, "a tap of Left turns the aim exactly a quarter degree (%.3f)" % rad_to_deg(before.angle_to(g.aim_dir)))
	before = g.aim_dir
	_press(KEY_RIGHT)
	await _frames(1)
	check(absf(rad_to_deg(before.angle_to(g.aim_dir)) - 0.25) < 0.01, "and Right turns it back")
	# The keys park the aim: a small mouse wobble keeps it, a real move takes over.
	var was_fine: bool = g.fine_aim
	g.fine_aim = false
	var cue_scr: Vector2 = g.view.base_position + g.sim.pos[g._cue_index()] * g.TABLE_SCALE
	g.mouse_pos = cue_scr + Vector2(150, 0)
	await _frames(2)
	g._step_aim(1.0)
	var parked: Vector2 = g.aim_dir
	g.mouse_pos += Vector2(12, 8)
	await _frames(2)
	check(g.aim_dir == parked, "after an aim key, a small mouse wobble does not snap the aim back")
	g.mouse_pos = cue_scr + Vector2(0, -120)
	await _frames(2)
	check(g.aim_dir.y < -0.9, "but moving the mouse properly hands the aim back to it (%s)" % g.aim_dir)
	g.fine_aim = was_fine
	g.power = 0.3
	g.guide_dirty = true
	await _until(func(): return g.fc_sim == null and g.fc_complete, 400)
	var low_end: Vector2 = g.fc_paths[0][g.fc_paths[0].size() - 1] if g.fc_paths.has(0) else Vector2.ZERO
	for k in 6:
		_press(KEY_UP)
	await _frames(3)
	await _until(func(): return g.fc_sim == null, 400)
	var high_end: Vector2 = g.fc_paths[0][g.fc_paths[0].size() - 1] if g.fc_paths.has(0) else Vector2.ZERO
	check(g.power > 0.55 and low_end.distance_to(high_end) > 20.0, "raising the power with Up changes the prediction (%.0f apart)" % low_end.distance_to(high_end))
	g._shoot(0.9)
	await _until(func(): return g.state == g.S.ROLL, 60)
	await _frames(5)
	_press(KEY_P)
	await _frames(2)
	check(g.state == g.S.HOLD, "pressing P pauses a rolling shot")
	var frozen: Vector2 = g.sim.pos[0]
	await _frames(20)
	check(g.sim.pos[0] == frozen, "and the balls stay frozen")
	_press(KEY_P)
	await _frames(2)
	check(g.state == g.S.ROLL, "pressing P again plays on")
	await _until(func(): return g.state != g.S.ROLL and g.state != g.S.STRIKE and g.state != g.S.TALLY, 4000)
	print("pause tests: %d failures" % failures)
	quit(1 if failures > 0 else 0)
