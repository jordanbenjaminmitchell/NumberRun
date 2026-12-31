extends "res://siren/scripts/Rescue.gd"
## More things to do at a rescue. Some are steered with the finger, some are tapped, and in some a thing is carried to its place.
## Like everything in Rescue.gd: no clock, no way to fail, and guide() always knows a good next move.

## How the finger is used right now: drag, tap or carry. A job can change it from one step to the next.
var way := "drag"
func mode() -> String:
	if kind == "flock": return "tap"
	return way
var done_n := 0
var step := 0
var goal_n := 1

# ---------------------------------------------------------------- things that are carried: {n, home, high, done}
var items: Array = []
var hold_i := -1
var fits := Callable()       # fits(item): the places where it may go, each {p, full}
var placed := Callable()     # placed(item, place)
func item(n: Node3D, home: Vector3, more := {}) -> Dictionary:
	n.position = home
	var q := {n = n, home = home, high = 0.5, done = false, ready = true}
	q.merge(more, true)
	items.append(q)
	return q
func next_item() -> int:
	for i in items.size(): if not items[i].done and items[i].ready: return i
	return -1
func grab() -> void:
	var best := -1
	var near := 130.0
	for i in items.size():
		if items[i].done or not items[i].ready: continue
		var d: float = seen(items[i].n.position + Vector3(0, items[i].high, 0)).distance_to(ui_at)
		if d < near:
			near = d
			best = i
	hold_i = best
	if best >= 0:
		Sound.play("pop")
		g.gm.haptic(10)
func let_go() -> void:
	if hold_i < 0: return
	var q: Dictionary = items[hold_i]
	hold_i = -1
	for s in fits.call(q):
		if s.get("full", false): continue
		if (q.n.position as Vector3).distance_to(s.p) > 1.25: continue
		q.done = true
		s.full = true
		q.to = s.p
		Sound.play("thud", 1.2)
		puff(s.p + Vector3(0, 0.1, 0.4), "fbf3e0", 3)
		placed.call(q, s)
		return
	Sound.play("boing", 1.2)
func carry(dt: float) -> void:
	for i in items.size():
		var q: Dictionary = items[i]
		var to: Vector3 = q.get("to", q.home) if q.done else q.home
		if i == hold_i: to = Vector3(at.x, 0.7, at.z) if flat() else Vector3(at.x, maxf(0.05, at.y - q.high), 0.35)
		q.n.position = q.n.position.lerp(to, 1 - exp(-dt * (16 if i == hold_i else 9)))
func free_place(q: Dictionary) -> Vector3:
	for s in fits.call(q): if not s.get("full", false): return s.p
	return q.home
func carry_guide() -> Vector3:
	var i := hold_i if hold_i >= 0 else next_item()
	if i < 0: return at
	var up := Vector3.ZERO if flat() else Vector3(0, items[i].high, 0)
	return (free_place(items[i]) if hold_i >= 0 else items[i].n.position) + up

# ---------------------------------------------------------------- things that are tapped
func nearest(list: Array, ok: Callable, up := 0.5, reach := 105.0) -> int:
	var best := -1
	for i in list.size():
		if not ok.call(list[i]): continue
		var d: float = seen(list[i].n.position + Vector3(0, up, 0)).distance_to(ui_at)
		if d < reach:
			reach = d
			best = i
	return best

## With the one big button, the same moves are made as a finger would make.
func by_itself(dt: float) -> bool:
	if kind == "flock" or kind in OLD: return false
	beat -= dt
	match way:
		"tap":
			at = guide()
			ui_at = seen(at)
			pressed = false
			if beat < 0:
				beat = 0.6
				call("tap_" + kind)
		"carry":
			if hold_i < 0:
				if next_item() < 0: return true
				at = guide()
				ui_at = seen(at)
				if beat < 0:
					beat = 0.25
					grab()
					pressed = true
			else:
				at = at.move_toward(guide(), dt * 5.5)
				if at.distance_to(guide()) < 0.05 and beat < -0.2:
					var_drop()
					pressed = false
					beat = 0.3
		_:
			if not pressed:
				pressed = true
				at = at_work()
			at = at.move_toward(guide(), dt * 5.5)
	return true
func var_drop() -> void: call("drop_" + kind) if has_method("drop_" + kind) else let_go()

func at_work() -> Vector3:
	if kind in OLD: return super()
	if has_method("from_" + kind): return call("from_" + kind)
	return guide() if way != "drag" else at
func one_more(p: Vector3, last := true) -> void:
	done_n += 1
	share = maxf(share, 0.98 * done_n / goal_n)
	if done_n >= goal_n and last: finish()
	else: cheer(p)
## A round button on the ground, a mat, a ring.
func ring(p: Vector3, r: float, c := "e9b23b") -> void:
	part(p + Vector3(0, 0.05, 0), Vector3(r * 2, 0.05, r * 2), c, 2)
	part(p + Vector3(0, 0.065, 0), Vector3(r * 1.6, 0.05, r * 1.6), "fbf3e0", 2)
func holder(p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	return n
func grow(n: Node3D, u: float) -> void: n.scale = Vector3.ONE * maxf(0.01, minf(1, u) * (1 + 0.35 * sin(minf(1, u) * PI)))

# ================================================================ FIRE TRUCK
# ---------------------------------------------------------------- up the ladder, three friends to bring down
var tip := Vector3(0.6, 2.2, 0)
var rails: Array = []
var pals: Array = []
var rider := -1
func foot_() -> Vector3: return Vector3(cx + 0.6, 1.5, 0.1)
func make_climb() -> void:
	cx = -3.6
	if car.model.has_node("LadderPivot"): tuck(car.model.get_node("LadderPivot"))
	goal_n = 3
	for q in [["🌳", 4.6, 4.9], ["🌳", 2.4, 3.6]]: stand(q[0], Vector3(q[1], 0, -0.7), q[2])
	for i in 3:
		var n := stand([g.s.pic, "🐥", "🐵" if g.s.pic != "🐵" else "🐱"][i], [Vector3(4.5, 3.1, 0.2), Vector3(2.4, 2.0, 0.2), Vector3(5.3, 1.9, 0.2)][i], 1.05)
		pals.append({n = n, home = n.position, down = false})
	ring(Vector3(0.4, 0, 0.7), 1.0, "c4472d")
	for i in 14: rails.append(part(Vector3.ZERO, Vector3.ONE, "f6d68a" if i > 1 else "c4472d"))
func move_climb(dt: float) -> void:
	var f := foot_()
	if pressed and over == 0:
		var to := Vector3(clampf(at.x, f.x + 1.2, 5.8), clampf(at.y, 0.6, 4.4), 0)
		tip += ((to - tip) * (1 - exp(-dt * 6))).limit_length(dt * 5)
	var d := (tip - f).normalized()
	var side := Vector3(0, 0, 0.32)
	span(rails[0], f - side, tip - side, 0.12)
	span(rails[1], f + side, tip + side, 0.12)
	for i in range(2, rails.size()):
		var p := f.lerp(tip, (i - 1.0) / (rails.size() - 1.0))
		span(rails[i], p - side, p + side, 0.09)
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.down:
			q.n.position = q.n.position.lerp(Vector3(-0.2 + i * 0.6, 0.1 + (absf(sin(t * 7 + i)) * 0.25 if over > 0 else 0.0), 0.8 + (i % 2) * 0.3), 1 - exp(-dt * 6))
			continue
		if i == rider:
			q.n.position = q.n.position.lerp(tip + Vector3(0.05, 0.05, 0.3), 1 - exp(-dt * 14))
			if tip.x < 1.3 and tip.y < 1.5:
				q.down = true
				rider = -1
				Sound.play("jump")
				one_more(Vector3(0.4, 1.0, 0.7))
			continue
		q.n.get_node("Pic").rotation.z = sin(t * 4 + i) * 0.08
		if rider < 0 and tip.distance_to(q.home + Vector3(0, 0.25, -0.2)) < 0.62:
			rider = i
			Sound.play("squeak")
			g.gm.haptic(18)
	if d.is_finite(): share = maxf(share, (done_n + (0.5 if rider >= 0 else 0.0)) / 3.0 * 0.98)
func guide_climb() -> Vector3:
	if rider >= 0: return Vector3(0.6, 0.9, 0)
	for q in pals: if not q.down: return q.home + Vector3(0, 0.25, 0)
	return tip
func from_climb() -> Vector3: return tip

# ---------------------------------------------------------------- the hose to the hydrant, and then around with the wheel
var spun := 0.0
var wheel_n: Node3D
const HYD := Vector3(3.0, 1.5, 0)
func make_hydrant() -> void:
	way = "carry"
	part(Vector3(3.0, 0.55, 0), Vector3(0.7, 1.1, 0.7), "c4472d", 2)
	part(Vector3(3.0, 1.15, 0), Vector3(0.9, 0.16, 0.9), "e9b23b", 2)
	for x in [-0.45, 0.45]: part(Vector3(3.0 + x, 0.75, 0), Vector3(0.3, 0.34, 0.34), "e9b23b")
	wheel_n = holder(Vector3(3.0, 1.5, 0.45))
	for i in 3: part(Vector3.ZERO, Vector3(1.5, 0.16, 0.14), "2f5d8a", 0, wheel_n).rotation.z = i * PI / 3
	for i in 12: part(Vector3(cos(i * TAU / 12), sin(i * TAU / 12), 0) * 0.78, Vector3(0.42, 0.16, 0.16), "8fc0c4", 0, wheel_n).rotation.z = i * TAU / 12 + PI / 2
	wheel_n.scale = Vector3.ONE * 0.01
	part(Vector3(5.4, 0.35, 0.3), Vector3(1.9, 0.7, 1.7), "57879a", 2)
	prize = part(Vector3(5.4, 0.12, 0.3), Vector3(1.6, 0.1, 1.4), "8fc0c4", 2)
	stand("🐘", Vector3(5.5, 0.0, -1.3), 2.2)
	for i in 10: cable.append(part(Vector3.ZERO, Vector3.ONE, "e9b23b"))
	var n := holder(Vector3.ZERO)
	part(Vector3(0, 0.3, 0), Vector3(0.5, 0.36, 0.36), "59606e", 0, n)
	part(Vector3(0.3, 0.3, 0), Vector3(0.16, 0.46, 0.46), "f6d68a", 0, n)
	item(n, Vector3(-0.8, 0.1, 0.5), {high = 0.3})
	var place := {p = Vector3(2.25, 0.45, 0.1), full = false}
	fits = func(_q): return [place]
	placed = func(_q, _s):
		clank()
		way = "drag"
		step = 1
		share = 0.25
		cheer(HYD)
	grains(120, Color("8fc0c4"), 0.13, true)
func tap_hydrant() -> void: if way == "carry": grab()
func drop_hydrant() -> void: if way == "carry": let_go()
func move_hydrant(dt: float) -> void:
	carry(dt)
	var end: Vector3 = items[0].n.position + Vector3(0, 0.3, 0)
	var last := Vector3(cx + 1.3, 1.0, 0.4)
	var a := last
	for i in cable.size():
		var u := (i + 1.0) / cable.size()
		var p := a.lerp(end, u) - Vector3(0, sin(u * PI) * 0.7, 0)
		p.y = maxf(p.y, 0.12)
		span(cable[i], last, p, 0.2)
		last = p
	if step == 0: return
	grow(wheel_n, wheel_n.scale.x + dt * 3)
	if pressed and over == 0:
		var from := was - HYD
		var to := at - HYD
		if Vector2(from.x, from.y).length() > 0.15 and Vector2(to.x, to.y).length() > 0.15:
			var turned := clampf(angle_difference(atan2(from.y, from.x), atan2(to.y, to.x)), -0.5, 0.5)
			spun += absf(turned)
			wheel_n.rotation.z += turned
			if noise <= 0 and absf(turned) > 0.02:
				noise = 0.18
				Sound.play("squeak", 0.7 + spun * 0.03)
	var much := clampf(spun / 13.0, 0, 1)
	share = maxf(share, 0.25 + much * 0.73)
	if spun > 1.0:
		for i in 3: if randf() < 0.3 + much: throw(Vector3(3.5, 0.8, 0.1), Vector3(randf_range(1.6, 2.2) , 2.0 + randf_range(-0.3, 0.9), randf_range(-0.2, 0.3)), 1.4)
	fall(dt, func(b): return b.p.y < 0.6 and b.p.x > 4.4 or b.p.y < 0.05)
	prize.position.y = 0.12 + 0.55 * much
	if spun >= 13 and over == 0: finish()
func guide_hydrant() -> Vector3:
	if step == 0: return carry_guide()
	var a := atan2(at.y - HYD.y, at.x - HYD.x) + 0.9
	return HYD + Vector3(cos(a), sin(a), 0) * 0.95

# ---------------------------------------------------------------- big clouds of smoke: swipe them out of the way
func make_smoke() -> void:
	goal_n = 6
	part(Vector3(2.6, 1.3, -0.6), Vector3(4.4, 2.6, 1.2), "c4472d")
	part(Vector3(2.6, 2.75, -0.6), Vector3(4.8, 0.3, 1.5), "f6d68a")
	for i in 3: part(Vector3(1.2 + i * 1.4, 1.5, 0.02), Vector3(0.9, 1.0, 0.06), "f6d68a")
	prize = stand("🍿", Vector3(2.6, 0.05, 0.6), 1.9)
	for i in 6:
		var n := holder(Vector3([1.1, 2.6, 4.1, 1.8, 3.4, 2.6][i], [1.3, 1.6, 1.3, 2.7, 2.8, 0.8][i], 1.0))
		for k in 5: part(Vector3([0, -0.5, 0.5, -0.2, 0.25][k], [0, -0.1, -0.05, 0.4, 0.36][k], k * 0.05), Vector3.ONE * [0.95, 0.75, 0.75, 0.7, 0.75][k], ["8d99a6", "a9b3bd", "9aa5b0"][(i + k) % 3], 1, n)
		pals.append({n = n, v = Vector3.ZERO, home = n.position, gone = false})
func move_smoke(dt: float) -> void:
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.gone: continue
		if pressed and over == 0 and Vector2(at.x - q.n.position.x, at.y - q.n.position.y).length() < 1.0:
			var push := Vector3(at.x - was.x, at.y - was.y, 0) / maxf(dt, 0.001)
			q.v = q.v.lerp(push.limit_length(9) + Vector3(0, 0.6, 0), 1 - exp(-dt * 14))
			if noise <= 0 and push.length() > 2:
				noise = 0.3
				Sound.play("whoosh", 1.3)
		q.v *= exp(-dt * 1.1)
		q.n.position += q.v * dt
		if q.v.length() < 0.4: q.n.position.y += sin(t * 2 + i) * dt * 0.12
		var far: float = Vector2(q.n.position.x - q.home.x, q.n.position.y - q.home.y).length()
		q.n.scale = Vector3.ONE * clampf(1.25 - far * 0.32, 0.01, 1.0) * (1 + 0.05 * sin(t * 3 + i * 2))
		if far > 3.3:
			q.gone = true
			q.n.hide()
			one_more(q.home)
	if over > 0: prize.position.y = 0.05 + absf(sin(over * 6)) * 0.4
func guide_smoke() -> Vector3:
	for q in pals:
		if q.gone: continue
		var p := Vector3(q.n.position.x, q.n.position.y, 0)
		var out := (p - Vector3(2.6, 0.4, 0)).normalized()
		if Vector2(at.x - p.x, at.y - p.y).length() < 1.0: return p + (out if out.y > 0.1 else Vector3(1, 0.4, 0)) * 3.4
		return p
	return at
func from_smoke() -> Vector3: return Vector3(2.6, 0.4, 0)

# ---------------------------------------------------------------- the firehouse bells play a song
const SONG := [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0]
const TONES := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682]
func make_bells() -> void:
	way = "tap"
	goal_n = SONG.size()
	for x in [-0.7, 6.1]: part(Vector3(x, 1.8, 0), Vector3(0.22, 3.6, 0.22), "8a5a3a")
	part(Vector3(2.7, 3.55, 0), Vector3(7.2, 0.24, 0.24), "a8703f")
	for i in 6:
		var n := holder(Vector3(0.1 + i * 1.04, 3.4, 0.1))
		var c: String = ["c4472d", "e07a2f", "e9b23b", "4e7f4b", "2f5d8a", "7a3e5d"][i]
		rod(Vector3.ZERO, Vector3(0, -0.4, 0), 0.06, "2a2622", n)
		var k := 1.0 - i * 0.07
		part(Vector3(0, -0.62, 0), Vector3(0.6, 0.5, 0.6) * k, c, 1, n)
		part(Vector3(0, -0.92, 0), Vector3(0.78, 0.5, 0.78) * k, c, 2, n)
		part(Vector3(0, -1.18, 0), Vector3(0.94, 0.12, 0.94) * k, "fbf3e0", 2, n)
		part(Vector3(0, -1.32, 0), Vector3(0.24, 0.24, 0.24), "2a2622", 1, n)
		pals.append({n = n, swing = 0.0, light = part(Vector3(0, -0.95, -0.3), Vector3(1.25, 1.35, 0.05), "f6d68a", 2, n)})
	prize = stand("🐶", Vector3(-0.2, 0.05, 1.2), 1.3)
	stand("🧒", Vector3(5.4, 0.05, 1.2), 1.5)
func tap_bells() -> void:
	var i := nearest(pals, func(_q): return true, -0.9, 80)
	if i < 0 or over > 0: return
	pals[i].swing = 1.0
	Sound.play("ding", TONES[i])
	g.gm.haptic(10)
	if i == SONG[mini(done_n, SONG.size() - 1)]:
		done_n += 1
		share = 0.98 * done_n / goal_n
		if done_n == goal_n: finish()
func move_bells(dt: float) -> void:
	for i in pals.size():
		var q: Dictionary = pals[i]
		q.swing = maxf(0, q.swing - dt * 0.8)
		q.n.rotation.z = sin(t * 9) * 0.28 * q.swing
		q.light.visible = over == 0 and i == SONG[mini(done_n, SONG.size() - 1)]
		q.light.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 7)) * Vector3(1.25, 1.35, 0.05)
	prize.position.y = 0.05 + absf(sin(t * (3 + done_n * 0.2))) * 0.12
func guide_bells() -> Vector3: return pals[SONG[mini(done_n, SONG.size() - 1)]].n.position + Vector3(0, -0.9, 0)

# ================================================================ POLICE CAR
# ---------------------------------------------------------------- cones around a hole in the road
func make_cones() -> void:
	way = "carry"
	goal_n = 5
	cx = -4.0
	part(Vector3(2.4, 0.03, 0.4), Vector3(8.4, 0.06, 4.6), "59606e")
	part(Vector3(2.7, 0.07, 0.4), Vector3(2.0, 0.05, 1.5), "2a2622", 2)
	for i in 5:
		var a := i * TAU / 5 - PI / 2
		var p := Vector3(2.7 + cos(a) * 2.0, 0.06, 0.4 + sin(a) * 1.65)
		ring(p, 0.48)
		pals.append({p = p, full = false})
		var n := holder(Vector3.ZERO)
		part(Vector3(0, 0.05, 0), Vector3(0.75, 0.1, 0.75), "e07a2f", 0, n)
		for k in 4: part(Vector3(0, 0.2 + k * 0.2, 0), Vector3(0.5 - k * 0.1, 0.21, 0.5 - k * 0.1), ["e07a2f", "fbf3e0"][k % 2], 2, n)
		item(n, Vector3(-1.5, 0.06 + 0.0, -1.5 + i * 0.95), {high = 0.4})
	fits = func(_q): return pals
	placed = func(_q, s): one_more(s.p + Vector3(0, 0.8, 0))
func tap_cones() -> void: grab()
func drop_cones() -> void: let_go()
func move_cones(dt: float) -> void:
	carry(dt)
	if over > 0: for q in items: q.n.position.y = 0.06 + absf(sin(over * 7 + q.home.z)) * 0.3
func guide_cones() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- stop the cars, and let the ducks across
var stop := false
var sign_n: Node3D
var crossers: Array = []
func make_crossing() -> void:
	way = "tap"
	goal_n = 6
	cx = -4.3
	part(Vector3(1.6, 0.03, 0.3), Vector3(14, 0.06, 2.9), "59606e")
	for i in 6: part(Vector3(2.8, 0.07, -0.9 + i * 0.48), Vector3(1.9, 0.02, 0.26), "fbf3e0")
	for i in 4: pals.append({n = stand(["🚗", "🚕", "🚙", "🚚"][i], Vector3(8.0 + i * 3.0, 0.06, 0.5), 1.8), v = 3.0})
	for i in 6: crossers.append({n = stand("🐥" if i else "🐢", Vector3(2.4 + (i % 3) * 0.5, 0.05, 2.6 + (i / 3) * 0.6), 0.85 if i else 1.1), u = 0.0, wait = i * 0.35, over = false})
	sign_n = holder(Vector3(-1.0, 0, 1.4))
	rod(Vector3.ZERO, Vector3(0, 1.8, 0), 0.12, "8a5a3a", sign_n)
	part(Vector3(0, 2.1, 0), Vector3(1.35, 1.35, 0.14), "4e7f4b", 2, sign_n).rotation.x = PI / 2
	var red := part(Vector3(0, 2.1, 0.02), Vector3(1.35, 0.2, 1.35), "c4472d", 2, sign_n)
	red.rotation.x = PI / 2
	red.name = "Red"
	var q := Label3D.new()
	q.name = "Word"
	q.font = Art.font
	q.font_size = 60
	q.pixel_size = 0.008
	q.outline_size = 12
	q.no_depth_test = true
	q.position = Vector3(0, 2.1, 0.3)
	sign_n.add_child(q)
func tap_crossing() -> void:
	if over > 0: return
	if seen(sign_n.position + Vector3(0, 2.0, 0)).distance_to(ui_at) < 120:
		stop = not stop
		Sound.play("toot" if stop else "honk", 1.2)
		g.gm.haptic(18)
		return
	var i := nearest(crossers, func(_q): return true, 0.4, 80)
	if i >= 0:
		Sound.play("quack")
		crossers[i].hop = 1.0
func move_crossing(dt: float) -> void:
	sign_n.get_node("Red").visible = stop
	sign_n.get_node("Word").text = "STOP" if stop else "GO"
	sign_n.rotation.z = sin(t * 3) * 0.03
	var safe := true
	var ahead := -99.0
	for q in pals: # cars come from the right, one behind the other
		var x: float = q.n.position.x
		var room := 99.0
		for o in pals: if not is_same(o, q) and o.n.position.x < x: room = minf(room, x - o.n.position.x)
		var want := 3.2
		if stop and x > 4.4 and x < 6.4: want = minf(want, (x - 4.7) * 3.0)
		if room < 3.2: want = minf(want, maxf(0, (room - 2.1) * 3.0))
		q.v = lerpf(q.v, maxf(0, want), 1 - exp(-dt * 6))
		x -= q.v * dt
		if x < -9: x = maxf(9.0, 9.0)
		q.n.position.x = x
		q.n.get_node("Pic").rotation.z = sin(t * 14 + x) * 0.02 * q.v
		if x > 0.6 and x < 4.5: safe = false
		ahead = x
	for i in crossers.size():
		var q: Dictionary = crossers[i]
		q.hop = maxf(0, q.get("hop", 0.0) - dt * 2)
		var started: bool = q.u > 0 and q.u < 1
		if stop and safe or started: 
			q.wait -= dt
			if q.wait <= 0: q.u = minf(1, q.u + dt * 0.42)
		if ahead < -98: pass
		var from := 2.6 + (i / 3) * 0.6
		q.n.position.z = lerpf(from, -2.0 - (i / 3) * 0.4, q.u)
		q.n.position.y = 0.05 + absf(sin(q.u * 22 + i)) * 0.16 * float(started) + sin(q.hop * PI) * 0.6
		if q.u >= 1 and not q.over:
			q.over = true
			Sound.play("quack", 1.2)
			one_more(q.n.position + Vector3(0, 0.6, 0))
		if over > 0: q.n.position.y = 0.05 + absf(sin(over * 8 + i)) * 0.4
func guide_crossing() -> Vector3: return sign_n.position + Vector3(0, 2.0, 0) if not stop else Vector3(-3, -2, 0)

# ---------------------------------------------------------------- who is hiding there?
func make_peek() -> void:
	way = "tap"
	goal_n = 6
	cx = -4.2
	var spots := [Vector3(-0.4, 0, -1.2), Vector3(2.4, 0, -1.4), Vector3(5.2, 0, -1.0), Vector3(0.7, 0, 1.5), Vector3(3.4, 0, 1.4), Vector3(5.9, 0, 1.8)]
	var under := ["⚽", "🐥", "🎈", "🐭", "🧢", "🐱"]
	for i in 6:
		var who := stand(under[i], spots[i] + Vector3(0, 0.02, -0.2), 1.0)
		who.scale = Vector3.ONE * 0.01
		var n := holder(spots[i])
		if i % 3 == 0:
			for k in 5: part(Vector3([0, -0.6, 0.6, -0.25, 0.3][k], [0.5, 0.4, 0.4, 0.95, 0.9][k], 0.1), Vector3.ONE * [1.2, 0.9, 0.9, 0.85, 0.85][k], ["4e7f4b", "6f9a55", "8fbf7a"][k % 3], 1, n)
		elif i % 3 == 1:
			part(Vector3(0, 0.6, 0.1), Vector3(1.5, 1.2, 1.1), "b98147", 0, n)
			part(Vector3(0, 0.6, 0.67), Vector3(0.24, 1.22, 0.04), "f6d68a", 0, n)
		else:
			part(Vector3(0, 0.55, 0.1), Vector3(1.2, 1.1, 1.1), "2f5d8a", 2, n)
			part(Vector3(0, 1.14, 0.1), Vector3(1.4, 0.16, 1.3), "e9b23b", 2, n)
		pals.append({n = n, who = who, open = false, u = 0.0, home = spots[i]})
func tap_peek() -> void:
	if over > 0: return
	var i := nearest(pals, func(q): return not q.open, 0.6, 110)
	if i < 0: return
	var q: Dictionary = pals[i]
	q.open = true
	Sound.play("pop", 0.9)
	g.gm.haptic(14)
	done_n += 1
	# The puppy is never under the first ones, wherever a child looks first
	if done_n >= 4:
		q.who.get_node("Pic").texture = g.art("🐶")
		prize = q.who
		share = 0.98
		Sound.play("squeak", 1.3)
		step = 1
	else:
		share = 0.2 * done_n
		cheer(q.home + Vector3(0, 1.2, 0))
func move_peek(dt: float) -> void:
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.open:
			q.u = minf(1, q.u + dt * 2.2)
			q.n.position = q.home + Vector3(0.95 * q.u, sin(q.u * PI) * 1.4, -0.5 * q.u)
			q.n.rotation.z = -0.5 * sin(q.u * PI)
			grow(q.who, q.u * 1.2)
		else: q.n.rotation.z = sin(t * 9 + i) * 0.03 * maxf(0, sin(t * 1.3 + i * 1.7))
	if step == 1 and over == 0:
		prize.position = prize.position.move_toward(Vector3(cx + 1.9, 0.02 + absf(sin(t * 10)) * 0.25, 1.0), dt * 4.5) if prize.scale.x > 0.95 else prize.position
		if prize.position.distance_to(Vector3(cx + 1.9, 0.02, 1.0)) < 0.5: finish()
	if over > 0: prize.position.y = 0.02 + absf(sin(over * 8)) * 0.5
func guide_peek() -> Vector3:
	if step == 1: return Vector3(-4, -2, 0)
	for q in pals: if not q.open: return q.home + Vector3(0, 0.6, 0)
	return at

# ---------------------------------------------------------------- follow the paw prints with the magnifying glass
var glass: Node3D
func make_tracks() -> void:
	cx = -4.4
	goal_n = 9
	glass = holder(Vector3(-1.6, 0.6, 0.6))
	for i in 16: part(Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * 0.85, Vector3(0.4, 0.16, 0.2), "2f5d8a", 0, glass).rotation.y = -i * TAU / 16 + PI / 2
	rod(Vector3(0.6, 0, 0.6), Vector3(1.5, 0, 1.5), 0.24, "8a5a3a", glass)
	for i in 9:
		var p := Vector3(-0.9 + i * 0.78, 0.06, 0.5 + sin(i * 0.95) * 1.5)
		var n := holder(p)
		part(Vector3(0, 0, 0.08), Vector3(0.36, 0.05, 0.32), "6b4430", 2, n)
		for k in 4: part(Vector3((k - 1.5) * 0.15, 0, -0.18 - (0.06 if k in [1, 2] else 0.0)), Vector3(0.14, 0.05, 0.16), "6b4430", 2, n)
		n.rotation.y = -PI / 2 + cos(i * 0.95) * 0.6
		n.scale = Vector3.ONE * 0.01
		pals.append({n = n, found = false, u = 0.0})
	for k in 5: part(Vector3(6.1 + [0, -0.6, 0.6, -0.2, 0.3][k], [0.6, 0.45, 0.45, 1.1, 1.05][k], -0.6), Vector3.ONE * [1.3, 1.0, 1.0, 0.9, 0.9][k], ["4e7f4b", "6f9a55", "8fbf7a"][k % 3], 1)
	prize = stand("🦊", Vector3(6.0, 0.05, -0.9), 1.6)
func move_tracks(dt: float) -> void:
	if pressed and over == 0: glass.position = glass.position.lerp(Vector3(clampf(at.x, -3, 6.4), 0.6, clampf(at.z, -2.0, 2.8)), 1 - exp(-dt * 12))
	var i := done_n
	for q in pals:
		if q.found: q.u = minf(1, q.u + dt * 4)
		grow(q.n, q.u)
		q.n.scale *= 1.75
	if i < 9:
		# The next one shimmers through a little
		pals[i].n.scale = Vector3.ONE * (0.75 + 0.2 * sin(t * 6))
		if Vector2(glass.position.x - pals[i].n.position.x, glass.position.z - pals[i].n.position.z).length() < 0.62:
			pals[i].found = true
			Sound.play("plus", 0.85 + i * 0.05)
			g.gm.haptic(10)
			done_n += 1
			share = 0.98 * done_n / 9
			if done_n == 9: finish()
	if over > 0: prize.position = Vector3(5.2, 0.05 + absf(sin(over * 7)) * 0.6, 0.4)
func guide_tracks() -> Vector3: return pals[mini(done_n, 8)].n.position * Vector3(1, 0, 1)
func from_tracks() -> Vector3: return glass.position * Vector3(1, 0, 1)

# ================================================================ AMBULANCE
# ---------------------------------------------------------------- through the traffic: everybody makes room for the siren
var road := 0.0
var marks: Array = []
func make_weave() -> void:
	find_hubs()
	cx = -2.6
	goal_n = 6
	part(Vector3(1, 0.03, 0.3), Vector3(20, 0.06, 5.6), "59606e")
	for i in 24: marks.append(part(Vector3(-9 + (i % 12) * 1.7, 0.07, [-0.7, 1.3][i / 12]), Vector3(0.9, 0.02, 0.12), "fbf3e0"))
	for i in 5: pals.append({n = stand(["🚗", "🚕", "🚙", "🚚", "🚌"][i], Vector3(5 + i * 4.2, 0.06, 0), 1.9), lane = 0.0, side = 0.0, beep = false})
	for q in pals: new_lane(q)
	for i in 2: crossers.append({n = stand("❤", Vector3(8 + i * 8.0, 0.4, 0), 0.95), got = false, u = 0.0})
	for q in crossers: q.n.position.z = [-1.6, 0.3, 2.2].pick_random()
	prize = stand("🏥", Vector3(30, 0, -1.9), 3.4)
func new_lane(q: Dictionary) -> void:
	q.lane = [-1.7, 0.3, 2.2].pick_random()
	q.side = 0.0
	q.beep = false
	q.n.position.z = q.lane
func move_weave(dt: float) -> void:
	var go := 1.0 if pressed and over == 0 else 0.0
	speed = lerpf(speed, go * 5.0, 1 - exp(-dt * 3))
	if pressed and over == 0: cz = move_toward(cz, clampf(at.z, -1.7, 2.3), dt * 3.6)
	turn = lerpf(turn, clampf((clampf(at.z, -1.7, 2.3) - cz) * 0.35, -0.4, 0.4) * go, 1 - exp(-dt * 6))
	for h in hubs: h.rotation.x += speed * dt / 0.45
	for m in marks:
		m.position.x -= speed * dt
		if m.position.x < -9.5: m.position.x += 20.4
	for q in pals:
		q.n.position.x -= speed * 0.62 * dt
		var near: float = q.n.position.x - cx
		if near < 5.4 and near > -1.0 and absf(q.n.position.z - cz) < 1.9:
			# Room for the ambulance: off to whichever side is closer
			var away: float = -3.4 if q.n.position.z < cz or cz > 1.4 else 3.9
			if cz < -1.0: away = 3.9
			q.side = away
			if not q.beep:
				q.beep = true
				Sound.play("honk", randf_range(1.0, 1.4))
		if q.side != 0: q.n.position.z = move_toward(q.n.position.z, q.side, dt * 3.4)
		q.n.get_node("Pic").rotation.z = sin(t * 13 + q.lane) * 0.02
		if q.n.position.x < -8.5:
			q.n.position.x += 21
			new_lane(q)
	for q in crossers:
		q.n.position.x -= speed * dt
		q.n.position.y = 0.4 + sin(t * 4) * 0.12 + q.u * 2.5
		if q.got:
			q.u += dt * 2
			q.n.scale = Vector3.ONE * maxf(0.01, 1 - q.u)
		elif over == 0 and absf(q.n.position.x - cx) < 1.5 and absf(q.n.position.z - cz) < 1.25:
			q.got = true
			one_more(q.n.position + Vector3(0, 0.6, 0))
		if q.n.position.x < -7.5 or q.u >= 1:
			q.got = false
			q.u = 0.0
			q.n.scale = Vector3.ONE
			q.n.position.x = 8.0
			q.n.position.z = [-1.6, 0.3, 2.2].pick_random()
	if over > 0:
		prize.position.x = lerpf(8.5, 2.6, minf(1, over * 1.2))
func guide_weave() -> Vector3:
	var best := {}
	for q in crossers: if not q.got and q.n.position.x > cx - 0.6 and (best.is_empty() or q.n.position.x < best.n.position.x): best = q
	return Vector3(1.6, 0, best.n.position.z if not best.is_empty() else cz)
func from_weave() -> Vector3: return Vector3(cx + 2.0, 0, cz)

# ---------------------------------------------------------------- the magic window shows what is inside the teddy
var window: Node3D
var spots_: Array = []
func make_xray() -> void:
	goal_n = 3
	part(Vector3(2.7, 0.45, 0), Vector3(5.6, 0.9, 1.9), "fbf3e0")
	part(Vector3(2.7, 0.95, 0), Vector3(5.8, 0.14, 2.0), "8fc0c4")
	stand("🧸", Vector3(2.7, 1.0, 0), 3.4)
	# What does not belong in there: they show only in the window
	for i in 3:
		var p := Vector3([1.9, 3.5, 2.7][i], [1.75, 2.1, 3.3][i], 0.5)
		var n := stand(["🎈", "⭐", "🥨"][i], p, 0.8)
		n.scale = Vector3.ONE * 0.01
		spots_.append({n = n, home = p, u = 0.0, got = false, out = 0.0})
	window = holder(Vector3(0.0, 1.4, 0.7))
	for q in [[Vector3(0, 0.62, 0), Vector3(1.5, 0.16, 0.16)], [Vector3(0, -0.62, 0), Vector3(1.5, 0.16, 0.16)], [Vector3(0.68, 0, 0), Vector3(0.16, 1.3, 0.16)], [Vector3(-0.68, 0, 0), Vector3(0.16, 1.3, 0.16)]]: part(q[0], q[1], "2f5d8a", 0, window)
	rod(Vector3(0, -0.7, 0), Vector3(0, -1.2, 0), 0.2, "2a2622", window)
	var pane := part(Vector3(0, 0, -0.03), Vector3(1.3, 1.15, 0.03), "8fc0c4", 0, window)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.12, 0.3, 0.42, 0.72)
	pane.material_override = m
func move_xray(dt: float) -> void:
	if pressed and over == 0: window.position = window.position.lerp(Vector3(clampf(at.x, -0.6, 5.6), clampf(at.y, 0.9, 4.2), 0.7), 1 - exp(-dt * 11))
	for q in spots_:
		if q.got:
			q.out = minf(1, q.out + dt * 1.4)
			q.n.position = (q.home as Vector3).lerp(Vector3(0.0 + spots_.find(q) * 0.75 - 0.6, 0.1, 1.5), q.out) + Vector3(0, sin(q.out * PI) * 1.3, 0.4)
			q.n.scale = Vector3.ONE * 1.1
			continue
		var d := Vector2(window.position.x - q.home.x, window.position.y - q.home.y).length()
		q.n.position = q.home + Vector3(0, -0.35, 0.35)
		q.n.scale = Vector3.ONE * clampf(1.35 - d * 1.3, 0.01, 1.0)
		if d < 0.5 and over == 0:
			q.u += dt
			window.rotation.z = sin(t * 30) * 0.04
			if noise <= 0:
				noise = 0.22
				Sound.play("tap", 1.0 + q.u)
			if q.u > 0.7:
				q.got = true
				window.rotation.z = 0
				one_more(q.home)
	share = maxf(share, done_n / 3.0 * 0.98)
func guide_xray() -> Vector3:
	for q in spots_: if not q.got: return Vector3(q.home.x, q.home.y, 0)
	return at
func from_xray() -> Vector3: return Vector3(window.position.x, window.position.y, 0)

# ---------------------------------------------------------------- cold water for thirsty runners
func make_cups() -> void:
	goal_n = 4
	part(Vector3(2.9, 0.75, 0), Vector3(5.6, 0.16, 1.3), "b98147")
	for x in [0.4, 5.4]: part(Vector3(x, 0.36, 0), Vector3(0.2, 0.72, 1.0), "8a5a3a")
	part(Vector3(2.9, 0.5, 0.68), Vector3(5.6, 0.5, 0.05), "c4472d")
	for i in 4:
		var x := 0.8 + i * 1.4
		var n := holder(Vector3(x, 0.83, 0))
		var body := part(Vector3(0, 0.36, 0), Vector3(0.7, 0.72, 0.7), "fbf3e0", 2, n)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.9, 0.97, 1, 0.38)
		body.material_override = m
		var w := part(Vector3(0, 0.03, 0), Vector3(0.58, 0.02, 0.58), "57879a", 2, n)
		part(Vector3(0, 0.6, 0.36), Vector3(0.5, 0.05, 0.03), "c4472d", 0, n)
		var who := stand(["🏃", "👧", "👦", "🧔"][i], Vector3(x, 0.0, -1.5), 1.9)
		pals.append({n = n, w = w, full = 0.0, who = who, x = x, done = false})
	tie = holder(Vector3(-0.3, 2.6, 0))
	part(Vector3(0, 0, 0), Vector3(0.9, 0.9, 0.7), "2f5d8a", 2, tie)
	part(Vector3(0.55, 0.22, 0), Vector3(0.4, 0.2, 0.24), "8fc0c4", 0, tie).rotation.z = 0.4
	rod(Vector3(-0.4, 0.3, 0), Vector3(-0.75, 0.0, 0), 0.12, "e9b23b", tie)
	rod(Vector3(-0.75, 0.0, 0), Vector3(-0.4, -0.3, 0), 0.12, "e9b23b", tie)
	grains(110, Color("8fc0c4"), 0.12, true)
func move_cups(dt: float) -> void:
	if pressed and over == 0: tie.position = tie.position.lerp(Vector3(clampf(at.x - 0.6, -0.8, 5.4), 2.7, 0), 1 - exp(-dt * 9))
	var spout := tie.position + Vector3(0.75, 0.0, 0)
	var on := {}
	for q in pals: if not q.done and absf(q.x - spout.x) < 0.42: on = q
	var pouring: bool = pressed and not on.is_empty() and over == 0
	tie.rotation.z = lerpf(tie.rotation.z, -0.75 if pouring else 0.0, 1 - exp(-dt * 9))
	if pouring:
		on.full = minf(1, on.full + dt * 0.75)
		for i in 2: throw(spout + Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.05, 0.05)), Vector3(0.2, -1.5, 0), 0.8)
		if noise <= 0:
			noise = 0.2
			Sound.play("splash", 1.2 + on.full * 0.6)
		if on.full >= 1:
			on.done = true
			one_more(on.n.position + Vector3(0, 0.9, 0))
	fall(dt, func(b): return b.p.y < 0.95)
	var sum := 0.0
	for q in pals:
		sum += q.full
		q.w.scale.y = 0.02 + 0.55 * q.full
		q.w.position.y = 0.03 + 0.275 * q.full
		q.who.position.y = absf(sin(t * 7 + q.x)) * (0.35 if q.done else 0.03)
	share = maxf(share, sum / 4.0 * 0.98)
func guide_cups() -> Vector3:
	for q in pals: if not q.done: return Vector3(q.x - 0.15, 2.4, 0)
	return at
func from_cups() -> Vector3: return tie.position + Vector3(0.6, 0, 0)

# ---------------------------------------------------------------- roll the bed up the ramp, into the ambulance
var bx := 4.8
var bvx := 0.0
func ramp_y(x: float) -> float: return 1.0 * clampf((0.9 - x) / 2.4, 0, 1) + 0.0
func make_roll() -> void:
	back = true
	cx = -3.5
	for i in 6: part(Vector3(0.7 - i * 0.4, 0.08 + i * 0.165, 0), Vector3(0.46, 0.1, 1.7), "e9b23b").rotation.z = -0.39
	for i in 3: part(Vector3([1.9, 3.0, 4.0][i], 0.02, 0), Vector3(0.7, 0.16, 1.9), "8fae55", 2)
	tie = holder(Vector3(bx, 0, 0.1))
	part(Vector3(0, 0.72, 0), Vector3(2.1, 0.16, 0.95), "fbf3e0", 0, tie)
	part(Vector3(0, 0.84, 0), Vector3(1.2, 0.1, 0.99), "c4472d", 0, tie)
	part(Vector3(-0.85, 0.9, 0), Vector3(0.42, 0.18, 0.75), "8fc0c4", 0, tie)
	for x in [-0.7, 0.7]:
		rod(Vector3(x, 0.68, 0), Vector3(-x * 0.6, 0.22, 0), 0.09, "59606e", tie)
		part(Vector3(x, 0.17, 0.4), Vector3(0.34, 0.34, 0.1), "2a2622", 1, tie)
	rod(Vector3(1.05, 0.75, 0), Vector3(1.45, 1.1, 0), 0.1, "e9b23b", tie)
	prize = stand("👦", Vector3.ZERO, 1.3)
	remove_child(prize)
	tie.add_child(prize)
	prize.position = Vector3(-0.1, 0.8, 0.05)
	stand("👩", Vector3(5.9, 0, -1.2), 1.9)
func move_roll(dt: float) -> void:
	var push := 0.0
	if pressed and over == 0: push = clampf((at.x - bx) * 2.4, -5.0, 3.0)
	var hill_ := (ramp_y(bx - 0.05) - ramp_y(bx + 0.05)) / 0.1
	bvx += (push * 1.7 + hill_ * 3.0 - bvx * 2.2) * dt
	bx += bvx * dt
	if bx > 5.0:
		bx = 5.0
		bvx = minf(0, bvx)
	var bump := 0.0
	for x in [1.9, 3.0, 4.0]: bump += 0.08 * exp(-pow((bx - x) * 4, 2))
	tie.position = Vector3(bx, ramp_y(bx) + bump, 0.1)
	tie.rotation.z = -atan(hill_) * 0.95
	prize.rotation.z = -bvx * 0.05
	prize.position.y = 0.8 + absf(bvx) * 0.02 * absf(sin(t * 14))
	if noise <= 0 and absf(bvx) > 0.5:
		noise = 0.28
		Sound.play("squeak", 0.6 + absf(bvx) * 0.08)
	share = maxf(share, clampf((4.8 - bx) / 6.2, 0, 0.98))
	if bx < -1.45 and over == 0: finish()
	if over > 0: bx = maxf(-2.1, bx - dt * 0.8)
func guide_roll() -> Vector3: return Vector3(bx - 1.9, 0.9 + ramp_y(bx - 1.0), 0)
func from_roll() -> Vector3: return Vector3(bx, 0.9 + ramp_y(bx), 0)

# ================================================================ TOW TRUCK
# ---------------------------------------------------------------- a flat tire: jack it up, old wheel off, new wheel on
var up_ := 0.0
var auto_n: Node3D
var old_w: Node3D
var new_w: Node3D
func tire(flat_ := false) -> Node3D:
	var n := holder(Vector3.ZERO)
	var a := part(Vector3(0, 0.45 if not flat_ else 0.34, 0), Vector3(0.95, 0.3, 0.95), "2a2622", 2, n)
	a.rotation.x = PI / 2
	if flat_: a.scale = Vector3(1.1, 0.3, 0.68)
	var b := part(Vector3(0, 0.45 if not flat_ else 0.34, 0.12), Vector3(0.5, 0.12, 0.5), "fbf3e0" if not flat_ else "a9b3bd", 2, n)
	b.rotation.x = PI / 2
	return n
func make_tire() -> void:
	cx = -3.9
	auto_n = holder(Vector3(2.9, 0, 0))
	part(Vector3(0, 1.0, 0), Vector3(3.9, 0.8, 1.5), "e9b23b", 0, auto_n)
	part(Vector3(-0.25, 1.72, 0), Vector3(2.3, 0.7, 1.35), "e9b23b", 0, auto_n)
	for x in [-0.85, 0.35]: part(Vector3(x, 1.72, 0.69), Vector3(0.95, 0.5, 0.04), "8fc0c4", 0, auto_n)
	part(Vector3(1.9, 1.05, 0.5), Vector3(0.14, 0.26, 0.3), "fbf3e0", 1, auto_n)
	var other := tire()
	remove_child(other)
	auto_n.add_child(other)
	other.position = Vector3(1.2, 0, 0.72)
	# Jack: a post with a long handle
	part(Vector3(2.9, 0.12, 0.95), Vector3(0.9, 0.14, 0.5), "2f5d8a")
	mast = part(Vector3.ZERO, Vector3.ONE, "59606e")
	rope = part(Vector3.ZERO, Vector3.ONE, "c4472d")
	old_w = tire(true)
	new_w = tire()
	item(old_w, Vector3(1.7, 0, 0.78), {high = 0.45, ready = false, name = "old"})
	item(new_w, Vector3(-0.7, 0, 1.0), {high = 0.45, ready = false, name = "new"})
	pals = [{p = Vector3(5.9, 0, 1.2), full = false, name = "old"}, {p = Vector3(1.7, 0.0, 0.78), full = false, name = "new"}]
	ring(Vector3(5.9, 0, 1.1), 0.75)
	fits = func(q): return pals.filter(func(s): return s.name == q.name)
	placed = func(q, _s):
		clank()
		if q.name == "old":
			new_w.position.y += 0.4
			items[1].ready = true
			share = 0.65
			cheer(Vector3(5.9, 1, 1.1))
		else: finish()
func tap_tire() -> void: if way == "carry": grab()
func drop_tire() -> void: if way == "carry": let_go()
func move_tire(dt: float) -> void:
	# Pumping: only going down lifts the car
	if step == 0 and pressed and over == 0:
		var down := clampf(was.y - at.y, 0, 0.3)
		up_ = minf(1, up_ + down * 0.24)
		if down > 0.02 and noise <= 0:
			noise = 0.2
			Sound.play("squeak", 0.8 + up_ * 0.6)
			g.gm.haptic(8)
		share = maxf(share, up_ * 0.35)
		if up_ >= 1:
			step = 1
			way = "carry"
			hold_i = -1
			items[0].ready = true
			cheer(auto_n.position + Vector3(0, 2.4, 0))
	if over > 0: up_ = maxf(0, up_ - dt * 1.4)
	auto_n.position.y = 0.4 * up_
	auto_n.rotation.z = -0.045 * (1 - up_) if over == 0 else 0.0
	items[1].to = Vector3(1.7, 0.4 * up_, 0.78) if items[1].done else items[1].home
	if not items[0].done: items[0].home = Vector3(1.7, 0.36 * up_, 0.78)
	pals[1].p = Vector3(1.7, 0.4 * up_, 0.78)
	carry(dt)
	span(mast, Vector3(2.9, 0.1, 0.9), Vector3(2.9, 0.62 + 0.4 * up_, 0.9), 0.22)
	var h := clampf(at.y, 0.4, 2.2) if pressed and step == 0 else 1.2
	span(rope, Vector3(2.9, 0.4, 0.95), Vector3(4.3, h, 1.1), 0.14)
var pumping := false
func guide_tire() -> Vector3:
	if step > 0: return carry_guide()
	if at.y < 0.55: pumping = false
	elif at.y > 1.95: pumping = true
	return Vector3(4.3, 0.35 if pumping else 2.2, 0)
func from_tire() -> Vector3: return Vector3(4.3, 1.2, 0) if step == 0 else guide_tire()

# ---------------------------------------------------------------- jumper cables, and then the key
func make_jump() -> void:
	way = "carry"
	cx = -4.0
	auto_n = stand("🚌", Vector3(4.4, 0, -0.6), 3.4)
	part(Vector3(2.0, 0.5, 0.4), Vector3(1.9, 1.0, 1.0), "3d4350")
	part(Vector3(2.0, 1.05, 0.4), Vector3(2.0, 0.12, 1.1), "59606e")
	for i in 2:
		var c: String = ["c4472d", "2a2622"][i]
		part(Vector3(1.5 + i, 1.25, 0.4), Vector3(0.34, 0.34, 0.34), c, 2)
		var n := holder(Vector3.ZERO)
		part(Vector3(0, 0.3, 0), Vector3(0.3, 0.5, 0.3), c, 0, n)
		part(Vector3(-0.14, 0.0, 0), Vector3(0.12, 0.34, 0.2), "a9b3bd", 0, n).rotation.z = 0.25
		part(Vector3(0.14, 0.0, 0), Vector3(0.12, 0.34, 0.2), "a9b3bd", 0, n).rotation.z = -0.25
		item(n, Vector3(-1.0 + i * 0.9, 0.2, 0.9), {high = 0.3, no = i})
		pals.append({p = Vector3(1.5 + i, 1.45, 0.45), full = false, no = i})
		for k in 9: cable.append(part(Vector3.ZERO, Vector3.ONE, c))
	prize = holder(Vector3(3.7, 0.9, 1.4))
	part(Vector3.ZERO, Vector3(0.9, 0.9, 0.16), "e9b23b", 2, prize).rotation.x = PI / 2
	part(Vector3(0, 0, 0.14), Vector3(0.16, 0.62, 0.12), "2a2622", 0, prize)
	prize.scale = Vector3.ONE * 0.01
	fits = func(q): return pals.filter(func(s): return s.no == q.no)
	placed = func(_q, s):
		clank()
		done_n += 1
		share = 0.25 * done_n
		cheer(s.p)
		for i in 5: puff(s.p + Vector3(randf_range(-0.3, 0.3), 0.4, 0), "f6d68a", 1)
		if done_n == 2:
			way = "drag"
			step = 1
func tap_jump() -> void: if way == "carry": grab()
func drop_jump() -> void: if way == "carry": let_go()
func move_jump(dt: float) -> void:
	carry(dt)
	for i in 2:
		var a := Vector3(cx + 1.6, 1.3, 0.3 + i * 0.4)
		var b: Vector3 = items[i].n.position + Vector3(0, 0.55, 0)
		var last := a
		for k in 9:
			var u := (k + 1.0) / 9
			var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.8, 0)
			p.y = maxf(p.y, 0.1)
			span(cable[i * 9 + k], last, p, 0.11)
			last = p
	if step == 1:
		prize.scale = prize.scale.lerp(Vector3.ONE, 1 - exp(-dt * 8))
		var on: bool = pressed and over == 0 and Vector2(at.x - prize.position.x, at.y - prize.position.y).length() < 0.9
		if on:
			up_ = minf(1, up_ + dt / 2.4)
			prize.rotation.z = lerpf(prize.rotation.z, -0.9, 1 - exp(-dt * 8))
			auto_n.rotation.z = sin(t * 40) * 0.025 * up_
			if noise <= 0:
				noise = 0.24 - 0.12 * up_
				Sound.play("knock", 0.6 + up_ * 0.8)
				puff(auto_n.position + Vector3(1.6, 0.3, 0.6), "a9b3bd", 1)
			if up_ >= 1:
				Sound.play("honk")
				finish()
		else:
			prize.rotation.z = lerpf(prize.rotation.z, 0.0, 1 - exp(-dt * 8))
			auto_n.rotation.z = 0
		share = maxf(share, 0.5 + up_ * 0.48)
	if over > 0: auto_n.position.y = absf(sin(over * 9)) * 0.16
func guide_jump() -> Vector3: return carry_guide() if step == 0 else Vector3(3.7, 0.9, 0)

# ---------------------------------------------------------------- hubcaps on the loose
func make_hubs() -> void:
	way = "tap"
	goal_n = 4
	cx = -4.4
	auto_n = stand("🚗", Vector3(4.6, 0, -1.9), 2.6)
	stand("🤠", Vector3(6.4, 0, -1.4), 1.6)
	for i in 4:
		var n := holder(Vector3(0.5 + i * 1.3, 0.55, 0.2 + i * 0.6))
		var a := part(Vector3.ZERO, Vector3(1.1, 0.14, 1.1), "a9b3bd", 2, n)
		a.rotation.x = PI / 2
		var b := part(Vector3(0, 0, 0.06), Vector3(0.6, 0.12, 0.6), ["c4472d", "e9b23b", "4e7f4b", "2f5d8a"][i], 2, n)
		b.rotation.x = PI / 2
		for k in 5: part(Vector3(cos(k * TAU / 5), sin(k * TAU / 5), 0.1) * Vector3(0.42, 0.42, 1), Vector3(0.12, 0.12, 0.08), "2a2622", 1, n)
		pals.append({n = n, ph = i * 1.7, u = -1.0, from = Vector3.ZERO})
func tap_hubs() -> void:
	var i := nearest(pals, func(q): return q.u < 0, 0.0, 120)
	if i < 0 or over > 0: return
	pals[i].u = 0.0
	pals[i].from = pals[i].n.position
	Sound.play("ding", 1.0 + done_n * 0.12)
	one_more(pals[i].n.position + Vector3(0, 0.6, 0), false)
func move_hubs(dt: float) -> void:
	var all_in := true
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.u < 0:
			all_in = false
			q.ph += dt * 0.62
			var x: float = 2.4 + cos(q.ph + i) * 3.1
			q.n.rotation.z -= (x - q.n.position.x) / 0.55
			q.n.position = Vector3(x, 0.55, 0.9 + sin(q.ph * 1.6 + i * 2) * 1.3)
			continue
		q.u = minf(1, q.u + dt * 1.3)
		var to := auto_n.position + Vector3([-0.75, 0.75, -0.75, 0.75][i], 0.42 + (0.0 if i < 2 else 0.0), 0.4 + (0.15 if i > 1 else 0.0))
		q.n.position = (q.from as Vector3).lerp(to, q.u) + Vector3(0, sin(q.u * PI) * 2.0, 0)
		q.n.scale = Vector3.ONE * lerpf(1, 0.5, q.u)
		q.n.rotation.z += dt * 9 * (1 - q.u)
		if q.u < 1: all_in = false
	if all_in and over == 0: finish()
	if over > 0: auto_n.position.x = 4.6 - minf(1, over) * 0.9
func guide_hubs() -> Vector3:
	for q in pals: if q.u < 0: return q.n.position
	return at

# ================================================================ MAIL TRUCK
# ---------------------------------------------------------------- packages down the chute, each into the bin of its color
const MAILS := ["c4472d", "2f5d8a", "e9b23b"]
const MARKS := ["⭐", "❤", "🎵"]
func make_sort() -> void:
	way = "carry"
	goal_n = 6
	cx = -4.2
	part(Vector3(-0.6, 1.35, -0.2), Vector3(3.2, 0.12, 1.3), "a9b3bd").rotation.z = -0.38
	for z in [-0.85, 0.45]: part(Vector3(-0.6, 1.5, z), Vector3(3.2, 0.24, 0.08), "2f5d8a").rotation.z = -0.38
	part(Vector3(1.35, 0.7, -0.2), Vector3(1.2, 0.12, 1.4), "b98147")
	for x in [0.9, 1.8]: part(Vector3(x, 0.32, -0.2), Vector3(0.14, 0.64, 1.1), "8a5a3a")
	for i in 3:
		var x := 2.9 + i * 1.55
		var n := holder(Vector3(x, 0, 0.1))
		for q in [[Vector3(0, 0.5, -0.5), Vector3(1.35, 1.0, 0.1)], [Vector3(-0.65, 0.5, 0), Vector3(0.1, 1.0, 1.0)], [Vector3(0.65, 0.5, 0), Vector3(0.1, 1.0, 1.0)], [Vector3(0, 0.4, 0.5), Vector3(1.35, 0.8, 0.1)]]: part(q[0], q[1], MAILS[i], 0, n)
		var m := stand(MARKS[i], Vector3(x, 0.12, 0.72), 0.62)
		m.get_child(-1).hide()
		pals.append({p = Vector3(x, 0.55, 0.1), full = false, no = i})
	for i in 6:
		var no: int = [0, 1, 2, 1, 0, 2][i]
		var n := holder(Vector3(-2.2, 2.1, -0.2))
		part(Vector3(0, 0.32, 0), Vector3(0.82, 0.64, 0.7), "d3b083", 0, n)
		part(Vector3(0, 0.32, 0.01), Vector3(0.18, 0.66, 0.72), MAILS[no], 0, n)
		part(Vector3(0, 0.32, 0.01), Vector3(0.84, 0.16, 0.72), MAILS[no], 0, n)
		var s := stand(MARKS[no], Vector3.ZERO, 0.5)
		remove_child(s)
		n.add_child(s)
		s.position = Vector3(0, 0.1, 0.42)
		n.visible = i == 0
		item(n, Vector3(1.35, 0.78, -0.1), {no = no, ready = i == 0, high = 0.32})
		n.position = Vector3(-2.2, 2.0, -0.2)
	fits = func(q): return pals.filter(func(s): return s.no == q.no).map(func(s): return {p = s.p, full = false})
	placed = func(q, s):
		q.to = s.p + Vector3(randf_range(-0.2, 0.2), -0.35, 0)
		one_more(s.p + Vector3(0, 1.0, 0))
		var i := items.find(q) + 1
		if i < items.size():
			items[i].ready = true
			items[i].n.show()
			items[i].n.position = Vector3(-2.2, 2.0, -0.2)
			Sound.play("whoosh", 0.8)
func tap_sort() -> void: grab()
func drop_sort() -> void: let_go()
func move_sort(dt: float) -> void:
	for i in items.size():
		var q: Dictionary = items[i]
		if q.done:
			q.n.position = q.n.position.lerp(q.to, 1 - exp(-dt * 9))
			q.n.scale = q.n.scale.lerp(Vector3.ONE * 0.8, 1 - exp(-dt * 6))
		elif i == hold_i: q.n.position = q.n.position.lerp(Vector3(at.x, maxf(0.05, at.y - 0.32), 0.7), 1 - exp(-dt * 16))
		elif q.n.visible:
			# It slides down the chute, and on the table it lies still
			var x: float = q.n.position.x
			if x < 0.95 and q.n.position.y > 0.8: q.n.position = Vector3(x + dt * 2.6, maxf(0.78, 1.45 - (x + 0.6) * 0.4), -0.2)
			else: q.n.position = q.n.position.lerp(q.home, 1 - exp(-dt * 8))
func guide_sort() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- newspapers onto the porches, while the houses roll by
var papers: Array = []
func make_paper() -> void:
	way = "tap"
	goal_n = 5
	cx = -3.4
	find_hubs()
	part(Vector3(1, 0.03, 0.6), Vector3(20, 0.06, 2.6), "59606e")
	for i in 9: marks.append(part(Vector3(-8 + i * 2.2, 0.07, 1.2), Vector3(1.0, 0.02, 0.12), "fbf3e0"))
	for i in 5:
		var n := holder(Vector3(0.8 + i * 3.6, 0, -1.6))
		var c: String = ["c4472d", "8fc0c4", "e9b23b", "7a9a5a", "e4848e"][i]
		part(Vector3(0, 0.95, 0), Vector3(2.3, 1.9, 1.3), c, 0, n)
		for s in [-1, 1]: part(Vector3(s * 0.62, 2.2, 0), Vector3(1.6, 0.16, 1.7), "59606e", 0, n).rotation.z = -s * 0.55
		part(Vector3(-0.4, 0.62, 0.67), Vector3(0.62, 1.24, 0.05), "fbf3e0", 0, n)
		part(Vector3(0.55, 1.05, 0.67), Vector3(0.62, 0.62, 0.05), "f6d68a", 0, n)
		var mat := part(Vector3(-0.4, 0.08, 1.25), Vector3(1.3, 0.1, 0.8), "e9b23b", 0, n)
		var who := stand(["👵", "👧", "👴", "👦", "👩"][i], Vector3.ZERO, 1.15)
		remove_child(who)
		n.add_child(who)
		who.position = Vector3(0.6, 0.02, 1.2)
		who.scale = Vector3.ONE * 0.01
		pals.append({n = n, mat = mat, who = who, got = false, coming = false, u = 0.0})
func tap_paper() -> void:
	var i := nearest(pals, func(q): return not q.coming and q.n.position.x < 6.6, 0.9, 170)
	if i < 0 or over > 0 or papers.size() > 1: return
	pals[i].coming = true
	var n := holder(Vector3(cx + 0.4, 1.7, 0.4))
	part(Vector3.ZERO, Vector3(0.26, 0.8, 0.26), "fbf3e0", 2, n).rotation.z = PI / 2
	part(Vector3.ZERO, Vector3(0.3, 0.14, 0.3), "c4472d", 2, n).rotation.z = PI / 2
	papers.append({n = n, from = n.position, to = i, u = 0.0})
	Sound.play("whoosh", 1.2)
func move_paper(dt: float) -> void:
	speed = lerpf(speed, 1.5 if over == 0 else 0.0, 1 - exp(-dt * 2))
	for h in hubs: h.rotation.x += speed * dt / 0.45
	for m in marks:
		m.position.x -= speed * dt
		if m.position.x < -9: m.position.x += 19.8
	for q in pals:
		q.n.position.x -= speed * dt
		if q.n.position.x < -6.6: q.n.position.x += 18
		if q.got:
			q.u = minf(1, q.u + dt * 2)
			grow(q.who, q.u)
			q.who.position.y = 0.02 + absf(sin(t * 7)) * 0.15
	for p in papers:
		p.u = minf(1, p.u + dt * 1.5)
		var to: Vector3 = pals[p.to].n.position + Vector3(-0.4, 0.22, 1.25)
		p.n.position = (p.from as Vector3).lerp(to, p.u) + Vector3(0, sin(p.u * PI) * 1.8, 0)
		p.n.rotation = Vector3(0, p.u * 11, p.u * 6)
		if p.u >= 1 and not p.has("there"):
			p.there = true
			pals[p.to].got = true
			remove_child(p.n)
			pals[p.to].n.add_child(p.n)
			p.n.position = Vector3(-0.4, 0.26, 1.25)
			p.n.rotation = Vector3.ZERO
			Sound.play("thud", 1.6)
			one_more(to + Vector3(0, 0.8, 0))
	papers = papers.filter(func(p): return not p.has("there"))
func guide_paper() -> Vector3:
	var best := Vector3(0, 0, -1.0)
	var x := 99.0
	for q in pals: if not q.coming and q.n.position.x > -2.4 and q.n.position.x < x:
		x = q.n.position.x
		best = q.n.position + Vector3(0, 0.9, 0)
	return best

# ---------------------------------------------------------------- a stamp on every letter
var press_y := 2.6
var was_down := false
func make_stamp() -> void:
	goal_n = 6
	cx = -4.2
	part(Vector3(2.4, 0.45, 0), Vector3(8.4, 0.5, 1.5), "59606e")
	part(Vector3(2.4, 0.72, 0), Vector3(8.4, 0.06, 1.3), "2a2622")
	for i in 9: marks.append(part(Vector3(-1.6 + i * 1.0, 0.76, 0), Vector3(0.08, 0.03, 1.3), "a9b3bd"))
	for i in 7:
		var n := holder(Vector3(2.4 - i * 2.2, 0.8, 0.1))
		part(Vector3(0, 0.05, 0), Vector3(1.5, 0.08, 1.05), "fbf3e0", 0, n)
		for s in [-1, 1]: part(Vector3(s * 0.36, 0.1, 0.18), Vector3(0.86, 0.02, 0.05), "a9b3bd", 0, n).rotation.y = s * 0.55
		var mark := part(Vector3(0.38, 0.11, -0.24), Vector3(0.5, 0.03, 0.42), ["c4472d", "2f5d8a", "4e7f4b"][i % 3], 0, n)
		mark.visible = false
		pals.append({n = n, mark = mark, done = false})
	tie = holder(Vector3(2.7, 2.6, 0))
	part(Vector3(0, 0.1, 0), Vector3(0.9, 0.24, 0.8), "c4472d", 0, tie)
	part(Vector3(0, 0.5, 0), Vector3(0.4, 0.7, 0.4), "8a5a3a", 2, tie)
	part(Vector3(0, 0.95, 0), Vector3(0.75, 0.5, 0.75), "8a5a3a", 1, tie)
	for x in [1.9, 3.5]: part(Vector3(x, 1.9, -0.7), Vector3(0.14, 2.6, 0.14), "e9b23b")
	part(Vector3(2.7, 3.2, -0.7), Vector3(1.8, 0.2, 0.2), "e9b23b")
	prize = stand("📯" if ResourceLoader.exists("res://siren/art/128239.png") else "📦", Vector3(6.4, 0, -0.9), 1.5)
func move_stamp(dt: float) -> void:
	var to := clampf(at.y, 0.7, 2.7) if pressed and over == 0 else 2.6
	press_y = lerpf(press_y, to, 1 - exp(-dt * 13))
	press_y = maxf(press_y, 0.92)
	tie.position.y = press_y
	var low := press_y < 1.12
	if low and not was_down and done_n < goal_n and pals[done_n].n.position.x > 2.3 and pals[done_n].n.position.x < 2.5:
		was_down = true
		pals[done_n].done = true
		pals[done_n].mark.show()
		Sound.play("thud", 1.1)
		puff(Vector3(2.7, 1.0, 0.6), pals[done_n].mark.get_meta("c", "f6d68a"), 3)
		one_more(Vector3(2.7, 1.4, 0))
	if press_y > 1.9: was_down = false
	# The belt brings the next letter as soon as the stamp is up again
	var gap: float = 2.4 - pals[mini(done_n, 6)].n.position.x
	if press_y > 1.35 and gap > 0.02:
		var go := minf(gap, dt * 3.4)
		for q in pals: q.n.position.x += go
		for m in marks:
			m.position.x += go
			if m.position.x > 6.6: m.position.x -= 9.0
		for q in pals: q.n.visible = q.n.position.x > -2.2 and q.n.position.x < 6.5
func guide_stamp() -> Vector3:
	var ready_: bool = done_n < goal_n and absf(pals[done_n].n.position.x - 2.4) < 0.05 and not was_down
	return Vector3(2.7, 0.7 if ready_ else 2.6, 0)
func from_stamp() -> Vector3: return Vector3(2.7, press_y + 0.6, 0)

# ================================================================ BULLDOZER
# ---------------------------------------------------------------- press the bumps flat
func make_flat() -> void:
	find_hubs()
	goal_n = 7
	cx = -3.8
	part(Vector3(2.2, 0.03, 0.2), Vector3(9.6, 0.06, 5.2), "b0a590")
	for i in 7:
		var p := Vector3([-0.2, 1.3, 2.7, 4.2, 0.6, 2.2, 3.8][i], 0.02, [-1.4, 0.0, -1.5, -0.3, 1.4, 1.3, 1.4][i])
		var n := holder(p)
		part(Vector3(0, 0.15, 0), Vector3(1.5, 1.0, 1.3), ["8a5a3a", "a8703f"][i % 2], 1, n)
		part(Vector3(0.3, 0.2, 0.2), Vector3(0.8, 0.8, 0.7), "a8703f", 1, n)
		pals.append({n = n, h = 1.0, done = false})
	prize = stand("🏁", Vector3(6.2, 0, -1.3), 1.9)
func move_flat(dt: float) -> void:
	drive(dt, 3.2, Vector4(-4.4, 5.0, -1.9, 1.1))
	var lift := 0.0
	for q in pals:
		var d := Vector2(q.n.position.x - cx, q.n.position.z - cz).length()
		if d < 1.7 and absf(speed) > 0.2 and not q.done:
			q.h = maxf(0.08, q.h - dt * 1.5)
			lift += 0.05 * q.h * absf(sin(t * 20))
			if noise <= 0:
				noise = 0.18
				Sound.play("knock", randf_range(0.4, 0.6))
				g.gm.haptic(10)
				puff(q.n.position + Vector3(0, 0.2, 0.3), "b0a590", 2)
			if q.h <= 0.1:
				q.done = true
				one_more(q.n.position + Vector3(0, 0.6, 0))
		q.n.scale = Vector3(1 + (1 - q.h) * 0.35, q.h, 1 + (1 - q.h) * 0.35)
	car.squash = lerpf(car.squash, lift, 0.3)
	share = maxf(share, pals.reduce(func(a, q): return a + 1 - q.h, 0.0) / 7.0 * 0.95)
	if over > 0: prize.position.y = absf(sin(over * 7)) * 0.3
func guide_flat() -> Vector3:
	var best := {}
	for q in pals: if not q.done and (best.is_empty() or q.n.position.distance_to(Vector3(cx, 0, cz)) < best.n.position.distance_to(Vector3(cx, 0, cz))): best = q
	if best.is_empty(): return Vector3(cx, 0, cz)
	# Right on top of it the machine would stand still, so it goes on a little further
	var p: Vector3 = best.n.position * Vector3(1, 0, 1)
	var d := p - Vector3(cx, 0, cz)
	return p + (d.normalized() if d.length() > 0.3 else Vector3(cos(turn), 0, sin(turn))) * 1.2
func from_flat() -> Vector3: return Vector3(cx, 0, cz)

# ---------------------------------------------------------------- push the snow off the way to the door
var flakes: Array = []
func make_plow() -> void:
	find_hubs()
	cx = -4.0
	part(Vector3(1.8, 0.03, 0.2), Vector3(9.4, 0.06, 4.6), "8d867b")
	for ix in 15: for iz in 7:
		var n := part(Vector3(-2.4 + ix * 0.62, 0.17, -1.75 + iz * 0.64), Vector3(0.66, 0.3 + ((ix * 7 + iz * 3) % 4) * 0.05, 0.68), ["fbfdfe", "eef5f9", "e4eef4"][(ix + iz) % 3])
		flakes.append({n = n, gone = false, v = Vector3.ZERO})
	stand("🏡", Vector3(7.0, 0, -0.9), 3.0)
	prize = stand("🧒", Vector3(6.6, 0, 1.2), 1.5)
func move_plow(dt: float) -> void:
	drive(dt, 3.6, Vector4(-4.4, 4.6, -1.7, 2.1))
	var ahead := Vector2(cos(turn), sin(turn))
	var gone_ := 0
	for q in flakes:
		if q.gone:
			gone_ += 1
			if q.n.visible:
				q.v.y -= 14 * dt
				q.n.position += q.v * dt
				q.n.rotation.x += dt * 8
				if q.n.position.y < -0.4: q.n.hide()
			continue
		var rel := Vector2(q.n.position.x - cx, q.n.position.z - cz)
		var f := rel.dot(ahead)
		var l := rel.dot(ahead.orthogonal())
		if f > -1.5 and f < 2.5 and absf(l) < 1.35 and absf(speed) > 0.1:
			q.gone = true
			q.v = Vector3(ahead.x * 1.5 + randf_range(-0.5, 0.5), randf_range(3, 5), signf(-l + 0.01) * randf_range(1.5, 3) * -1)
			if noise <= 0:
				noise = 0.12
				Sound.play("whoosh", randf_range(0.7, 0.9))
				g.gm.haptic(6)
	share = maxf(share, 0.98 * gone_ / (flakes.size() * 0.94))
	if gone_ >= flakes.size() * 0.94 and over == 0: finish()
	if over > 0:
		for q in flakes: q.gone = true
		prize.position = Vector3(6.6 - minf(1.4, over), absf(sin(over * 8)) * 0.3, 1.2)
func guide_plow() -> Vector3:
	var best := {}
	var near := 99.0
	for q in flakes:
		if q.gone: continue
		var d: float = q.n.position.distance_to(Vector3(cx, 0, cz)) + absf(q.n.position.z - cz) * 0.8
		if d < near:
			near = d
			best = q
	if best.is_empty(): return Vector3(cx, 0, cz)
	var p: Vector3 = best.n.position * Vector3(1, 0, 1)
	var d := p - Vector3(cx, 0, cz)
	return p + (d.normalized() if d.length() > 0.3 else Vector3(cos(turn), 0, sin(turn))) * 1.6
func from_plow() -> Vector3: return Vector3(cx, 0, cz)

# ---------------------------------------------------------------- roll three snowballs, and there is a snowman
const MAN := Vector3(4.7, 0, -0.6)
var lump: Node3D
var fat := 0.3
var balls_: Array = []
var rolled := 0.0
func make_snowman() -> void:
	find_hubs()
	goal_n = 3
	cx = -3.8
	ring(MAN, 1.15, "8fc0c4")
	stand("🧒", Vector3(6.6, 0, 0.8), 1.5)
	stand("👧", Vector3(2.6, 0, -2.6), 1.4)
	new_lump()
func new_lump() -> void:
	fat = 0.32
	lump = holder(Vector3(-0.4, fat, [0.2, 0.7, -0.5][done_n]))
	part(Vector3.ZERO, Vector3.ONE * 2, "fbfdfe", 1, lump)
	for i in 5: part(Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 1.1 + 1)).normalized() * 0.86, Vector3.ONE * 0.5, "e4eef4", 1, lump)
	lump.scale = Vector3.ONE * fat
func most() -> float: return [1.0, 0.74, 0.52][mini(done_n, 2)]
var home_u := 0.0
var lost_t := 0.0
func move_snowman(dt: float) -> void:
	if home_u > 0 and over == 0:
		# Back to the start by itself, so that the next snowball is right in front
		home_u -= dt
		cx = lerpf(cx, -3.8, 1 - exp(-dt * 5))
		cz = lerpf(cz, 0.0, 1 - exp(-dt * 5))
		turn = lerp_angle(turn, 0.0, 1 - exp(-dt * 6))
		speed = 0.0
		if home_u <= 0:
			turn = wrapf(turn, -PI, PI)
			if lump == null: new_lump()
			else: lump.position = Vector3(-0.4, fat, 0.2)
	else: drive(dt, 3.0, Vector4(-4.6, 5.2, -2.2, 1.5))
	if over == 0 and lump:
		var p := Vector2(lump.position.x, lump.position.z)
		var ahead := Vector2(cos(turn), sin(turn))
		var rel := p - Vector2(cx, cz)
		var f := rel.dot(ahead)
		var l := rel.dot(ahead.orthogonal())
		var old := p
		if absf(l) < 1.5 and f > 0.6 and f < 2.5 + fat:
			p += ahead * (2.5 + fat - f)
			p -= ahead.orthogonal() * l * minf(1, dt * 3)
		elif rel.length() < 1.6: p += rel.normalized() * dt * 3
		# It never gets stuck at the edge: the ground is a little higher there
		if p.y > 1.2 or p.y < -1.7: p.y = move_toward(p.y, 0.0, dt * 1.2)
		if p.x < -0.6: p.x += dt * 1.2
		p = Vector2(clampf(p.x, -1.8, 6.6), clampf(p.y, -2.3, 2.0))
		var go := p - old
		if go.length() > 0.0005:
			lump.basis = Basis(Vector3(go.y, 0, -go.x).normalized(), go.length() / fat) * lump.basis.orthonormalized()
			fat = minf(most(), fat + go.length() * 0.17)
			if noise <= 0:
				noise = 0.22
				Sound.play("thud", 1.6 - fat * 0.6)
		lump.basis = lump.basis.orthonormalized().scaled(Vector3.ONE * fat)
		lump.position = Vector3(p.x, fat, p.y)
		share = maxf(share, (done_n + 0.7 * fat / most()) / 3.0 * 0.98)
		# Left behind somewhere: start over from the front, and it stays as big as it is
		lost_t = lost_t + dt if rel.dot(ahead) < 0.6 or absf(l) > 2.2 else 0.0
		if lost_t > 5.0 and pressed:
			lost_t = 0.0
			home_u = 1.2
			Sound.play("whoosh", 0.8)
		# Big enough, and close to the place: up it hops
		if fat > most() * 0.72 and p.distance_to(Vector2(MAN.x, MAN.z)) < 1.5:
			var y := 0.0
			for b in balls_: y += b.r * 1.65
			balls_.append({n = lump, r = fat, from = lump.position, to = MAN + Vector3(0, y + fat, 0), u = 0.0})
			lump = null
			Sound.play("jump")
			done_n += 1
			if done_n < 3:
				cheer(MAN + Vector3(0, 2, 0))
				home_u = 1.2
			else:
				var top: Node3D = balls_[-1].n
				top.basis = Basis.from_scale(Vector3.ONE * fat)
				for x in [-0.36, 0.36]: part(Vector3(x, 0.25, 0.86), Vector3.ONE * 0.22, "2a2622", 1, top)
				part(Vector3(0, -0.05, 1.15), Vector3(0.24, 0.24, 0.8), "e07a2f", 1, top)
				part(Vector3(0, 0.95, 0), Vector3(1.9, 0.14, 1.9), "2a2622", 2, top)
				part(Vector3(0, 1.4, 0), Vector3(1.2, 0.9, 1.2), "2a2622", 2, top)
				part(Vector3(0, 1.1, 0), Vector3(1.26, 0.2, 1.26), "c4472d", 2, top)
				finish()
	for b in balls_:
		b.u = minf(1, b.u + dt * 2)
		b.n.position = (b.from as Vector3).lerp(b.to, b.u) + Vector3(0, sin(b.u * PI) * 1.6, 0)
func guide_snowman() -> Vector3:
	if lump == null or home_u > 0: return Vector3(cx, 0, cz)
	var p := lump.position * Vector3(1, 0, 1)
	var to := MAN * Vector3(1, 0, 1)
	var way_ := (to - p).normalized()
	var behind_ := p - way_ * (2.6 + fat)
	var here := Vector3(cx, 0, cz)
	# Get behind the ball first, looking at the snowman, and then push it there
	if (p - here).normalized().dot(way_) > 0.9 and absf(angle_difference(turn, atan2(way_.z, way_.x))) < 0.6: return to + way_ * 1.5
	if here.distance_to(behind_) < 0.7: return p + way_
	if cx > p.x - 1.5:
		# In front of it, or next to it: go around, back to the left
		var side_ := clampf(p.z + (2.6 if p.z < 0 else -2.6), -2.2, 1.5)
		return Vector3(minf(cx - 1.8, p.x - 3.0), 0, side_)
	return behind_
func from_snowman() -> Vector3: return Vector3(cx, 0, cz)

# ================================================================ DUMP TRUCK
# ---------------------------------------------------------------- the rocks come down, and the truck has to be under them
var next_rock := 0.0
var in_bed := 0
func make_catch() -> void:
	goal_n = 9
	cx = -1.0
	part(Vector3(1.5, 0.03, 0), Vector3(13, 0.06, 2.6), "b0a590")
	tie = holder(Vector3(1.0, 4.4, 0))
	part(Vector3(0, 0.2, -0.2), Vector3(1.6, 0.7, 1.0), "e9b23b", 0, tie)
	part(Vector3(0, -0.2, -0.2), Vector3(0.9, 0.4, 0.8), "3d4350", 0, tie)
	part(Vector3(1.0, 4.75, -0.6), Vector3(12, 0.2, 0.2), "59606e")
	var load_: Node3D = car.model.get_node_or_null("BedPivot/DirtLoad")
	if load_: tuck(load_)
## The town tips every dump truck when it is nearly done. Not these two.
func flat_bed() -> void:
	if car.model.has_node("BedPivot"): car.model.get_node("BedPivot").rotation.x = 0
func bed_x() -> float: return cx - 0.75
func move_catch(dt: float) -> void:
	if pressed and over == 0: cx += clampf((clampf(at.x + 0.75, -3.4, 5.4) - cx) * 7, -5.5, 5.5) * dt
	tie.position.x = 1.0 + sin(t * 0.7) * 3.2
	flat_bed()
	next_rock -= dt
	if next_rock < 0 and over == 0 and pals.size() < 3 and in_bed + pals.size() < goal_n + 1:
		next_rock = 1.15
		var n := holder(tie.position + Vector3(0, -0.6, 0.1))
		var r := randf_range(0.24, 0.34)
		part(Vector3.ZERO, Vector3(r * 2, r * 1.8, r * 2), STONE[randi() % 3], 1, n)
		pals.append({n = n, v = Vector3(0, -0.4, 0), r = r, hops = 0})
		tie.scale = Vector3(1.15, 0.8, 1)
		Sound.play("pop", 0.7)
	tie.scale = tie.scale.lerp(Vector3.ONE, 1 - exp(-dt * 8))
	for q in pals:
		q.v.y -= 3.4 * dt
		q.n.position += q.v * dt
		q.n.rotation.z += dt * 3
		var p: Vector3 = q.n.position
		if p.y < 1.75 and p.y > 0.9 and absf(p.x - bed_x()) < 1.35 and q.v.y < 0:
			q.home = true
			in_bed += 1
			remove_child(q.n)
			car.model.add_child(q.n)
			q.n.position = Vector3([-0.45, 0.0, 0.45][in_bed % 3], 1.35 + (in_bed / 6) * 0.35, -0.2 - [0, 0.6, 1.2][(in_bed / 3) % 3])
			car.pulse_squash(-1.6)
			Sound.play("thud", 1.0 + in_bed * 0.05)
			g.gm.haptic(12)
			one_more(p)
		elif p.y < q.r:
			# Missed: it hops along the ground a few times, and a hop can be caught as well
			q.n.position.y = q.r
			q.v = Vector3(signf(bed_x() - p.x) * 1.1, 4.4, 0)
			q.hops += 1
			Sound.play("knock", 1.1)
	pals = pals.filter(func(q): return not q.has("home"))
	hook = Vector3(cx, 2, 0)
func guide_catch() -> Vector3:
	var low := {}
	for q in pals: if low.is_empty() or q.n.position.y < low.n.position.y: low = q
	return Vector3((low.n.position.x if not low.is_empty() else tie.position.x), 1.6, 0)
func from_catch() -> Vector3: return Vector3(bed_x(), 1.6, 0)

# ---------------------------------------------------------------- one load for every hole in the road
func make_holes() -> void:
	back = true
	goal_n = 4
	cx = -3.6
	part(Vector3(1.6, 0.03, 0.2), Vector3(13, 0.06, 3.2), "59606e")
	for i in 7: part(Vector3(-4 + i * 1.9, 0.07, 1.5), Vector3(0.9, 0.02, 0.12), "fbf3e0")
	for i in 4:
		var x := -0.4 + i * 1.75
		part(Vector3(x, 0.065, 0.1), Vector3(1.35, 0.03, 1.5), "2a2622", 2)
		var n := part(Vector3(x, 0.0, 0.1), Vector3(1.25, 0.02, 1.4), "8d867b", 2)
		pals.append({x = x, n = n, full = 0.0, done = false})
	grains(120, Color("8d867b"), 0.17)
	prize = stand("🚲" if ResourceLoader.exists("res://siren/art/128690.png") else "🚗", Vector3(8.5, 0, -0.8), 1.7)
func move_holes(dt: float) -> void:
	if pressed and over == 0: cx += clampf((clampf(at.x - 2.1, -4.4, 3.2) - cx) * 4, -3.4, 3.4) * dt
	var end := cx + 2.05
	var on := {}
	for q in pals: if not q.done and absf(q.x - end - 0.25) < 0.55: on = q
	var tipping: bool = not on.is_empty() and pressed and over == 0
	bed = move_toward(bed, 0.85 if tipping else 0.0, dt * 1.9)
	if tipping and bed > 0.4:
		on.full = minf(1, on.full + dt * 0.7)
		for i in 2: throw(Vector3(end - 0.05, 1.0, randf_range(-0.6, 0.7)), Vector3(randf_range(0.3, 0.9), -0.4, 0), 0.8)
		if noise <= 0:
			noise = 0.1
			Sound.play("knock", randf_range(0.4, 0.55))
			g.gm.haptic(6)
		if on.full >= 1:
			on.done = true
			one_more(Vector3(on.x, 0.9, 0.2))
	fall(dt, func(b): return b.p.y < 0.08)
	var sum := 0.0
	for q in pals:
		sum += q.full
		q.n.scale.y = 0.02 + 0.13 * q.full
		q.n.position.y = 0.02 + 0.04 * q.full
	share = maxf(share, sum / 4 * 0.98)
	car.model.get_node("BedPivot").rotation.x = -bed * 0.95
	if over > 0: prize.position = Vector3(8.5 - over * 5.0, absf(sin(over * 9)) * 0.08, 0.9)
func guide_holes() -> Vector3:
	for q in pals: if not q.done: return Vector3(q.x - 0.15, 1.2, 0)
	return at
func from_holes() -> Vector3: return Vector3(cx + 2.0, 1.4, 0)

# ---------------------------------------------------------------- over the hills with a load of pumpkins
func hill_y(x: float) -> float: return maxf(0.0, 0.62 * sin(x * 0.62 + 0.4) + 0.42 * sin(x * 1.13 + 1.0)) * smoothstep(1.0, 4.0, x) * (1 - smoothstep(27.0, 30.0, x))
var gone_x := 0.0
var strips: Array = []
func make_haul() -> void:
	find_hubs()
	cx = -1.4
	var load_: Node3D = car.model.get_node_or_null("BedPivot/DirtLoad")
	if load_: tuck(load_)
	for i in 44: strips.append(part(Vector3.ZERO, Vector3(0.62, 3.0, 3.0), ["c9b48c", "b89f74"][int(i / 2) % 2]))
	for i in 7:
		var n := stand("w_pumpkin", Vector3.ZERO, 0.85)
		n.get_child(-1).hide()
		pals.append({n = n, y = 0.0, v = 0.0, x = [-1.35, -0.75, -0.15, -1.05, -0.45, -1.3, -0.3][i], up = [0, 0, 0, 0.5, 0.5, 0.0, 0.0][i], z = [0.3, 0.35, 0.3, 0.2, 0.2, -0.3, -0.3][i]})
	prize = stand("e_farm", Vector3(40, 0, -1.4), 3.6)
	for i in 5: crossers.append({n = stand(["🌲", "🌳", "🐮", "🌲", "🌳"][i], Vector3(3 + i * 3.4, 0, -2.0), [2.4, 2.8, 1.3, 2.2, 2.6][i]), x = 3 + i * 6.0})
func move_haul(dt: float) -> void:
	var want := clampf((at.x - cx) * 1.7, 0, 6.5) if pressed and over == 0 else 0.0
	var slope := (hill_y(gone_x + 0.6) - hill_y(gone_x - 0.6)) / 1.2
	speed = lerpf(speed, maxf(0, want * (1 - slope * 0.7)), 1 - exp(-dt * 2.6))
	gone_x = minf(31, gone_x + speed * dt)
	for h in hubs: h.rotation.x += speed * dt / 0.45
	var before := car_y
	car_y = lerpf(car_y, hill_y(gone_x), 1 - exp(-dt * 12))
	var bump := (car_y - before) / maxf(dt, 0.001)
	flat_bed()
	car.model.position.y = car_y
	car.model.rotation.x = -atan(slope) * 0.9
	for i in strips.size():
		var x := floorf(gone_x / 0.52) * 0.52 + (i - 14) * 0.5
		x = (floorf(gone_x / 0.5) + i - 14) * 0.5
		strips[i].position = Vector3(cx + x - gone_x, hill_y(x), 0)
		strips[i].rotation.z = atan((hill_y(x + 0.25) - hill_y(x - 0.25)) * 2.0)
		strips[i].position -= strips[i].basis.y.normalized() * 1.5
		strips[i].material_override = g.toys.get_mat(["c9b48c", "b89f74"][posmod(int(floorf(x)), 2)])
	for q in pals:
		# Pumpkins hop when the truck comes over a hill
		q.v += (-14.0 - (bump - last_b) * 9.0) * dt
		if bump < last_b - 0.12: q.v += speed * 0.05
		q.y += q.v * dt
		if q.y < 0:
			q.y = 0
			if q.v < -1.6 and noise <= 0:
				noise = 0.14
				Sound.play("thud", 1.5)
			q.v = -q.v * 0.3 if q.v < -1 else 0.0
		q.y = minf(q.y, 1.1)
		q.n.position = Vector3(cx + q.x - 0.1, 1.2 + q.up + car_y + q.y - q.x * slope * 0.8, q.z)
		q.n.get_node("Pic").rotation.z = q.y * 0.5 + slope * 0.6
	last_b = bump
	for q in crossers: q.n.position.x = cx + fposmod(q.x - gone_x * 0.85 + 7, 30) - 7
	prize.position.x = cx + 34.5 - gone_x
	share = maxf(share, gone_x / 31.0 * 0.98)
	if gone_x >= 30.9 and over == 0: finish()
var car_y := 0.0
var last_b := 0.0
func guide_haul() -> Vector3: return Vector3(cx + 3.4, 1.4, 0)
func from_haul() -> Vector3: return Vector3(cx, 1.4, 0)

# ================================================================ EXCAVATOR
# ---------------------------------------------------------------- brush the sand off the dinosaur
var sand: Array = []
func make_bones() -> void:
	cx = -4.2
	part(Vector3(2.6, 0.05, 0.2), Vector3(7.2, 0.1, 4.6), "b89f74")
	for q in [[Vector3(2.6, 0.16, 2.6), Vector3(7.4, 0.3, 0.18)], [Vector3(2.6, 0.16, -2.2), Vector3(7.4, 0.3, 0.18)], [Vector3(-1.05, 0.16, 0.2), Vector3(0.18, 0.3, 4.8)], [Vector3(6.25, 0.16, 0.2), Vector3(0.18, 0.3, 4.8)]]: part(q[0], q[1], "8a5a3a")
	# The skeleton lies flat: a skull, a back, ribs, legs and a long tail
	var c := "fbf3e0"
	prize = holder(Vector3(2.7, 0.14, 0.2))
	part(Vector3(-2.4, 0.1, -0.5), Vector3(1.1, 0.26, 0.8), c, 1, prize)
	part(Vector3(-2.75, 0.1, -0.1), Vector3(0.8, 0.2, 0.26), c, 0, prize)
	part(Vector3(-2.3, 0.24, -0.6), Vector3(0.24, 0.1, 0.24), "2a2622", 1, prize)
	for i in 13: part(Vector3(-1.75 + i * 0.36, 0.1, -0.35 + sin(i * 0.33) * 0.35 + maxf(0, i - 8) * 0.1), Vector3(0.28, 0.2, 0.34 - maxf(0, i - 6) * 0.03), c, 1, prize)
	for i in 5: for s in [-1, 1]: part(Vector3(-1.1 + i * 0.36, 0.08, 0.0 + s * 0.55 - 0.05), Vector3(0.13, 0.12, 0.8 - absf(i - 2) * 0.12), c, 0, prize)
	for q in [[-1.0, 1.35, 0.3], [0.5, 1.45, -0.25]]:
		part(Vector3(q[0], 0.08, q[1]), Vector3(0.2, 0.14, 0.95), c, 0, prize).rotation.y = q[2]
		part(Vector3(q[0] + 0.15, 0.08, q[1] + 0.55), Vector3(0.6, 0.12, 0.24), c, 1, prize)
	for ix in 14: for iz in 9:
		var n := part(Vector3(-0.75 + ix * 0.51, 0.34, -1.85 + iz * 0.51), Vector3(0.62, 0.42, 0.62), ["e9c98a", "e3bd7a", "efd39b"][(ix * 5 + iz) % 3], 1)
		sand.append({n = n, h = 1.0})
	tie = holder(Vector3(0, 0.9, 1.0))
	part(Vector3(0, 0, 0), Vector3(1.1, 0.34, 0.4), "c4472d", 0, tie)
	part(Vector3(0, -0.28, 0), Vector3(1.05, 0.34, 0.34), "f6d68a", 0, tie)
	rod(Vector3(0, 0.1, 0), Vector3(0.7, 1.2, 0.5), 0.2, "8a5a3a", tie)
	grains(80, Color("e9c98a"), 0.13)
func move_bones(dt: float) -> void:
	if pressed and over == 0: tie.position = tie.position.lerp(Vector3(clampf(at.x, -0.8, 6.0), 0.7, clampf(at.z, -1.9, 2.3)), 1 - exp(-dt * 14))
	var moved := (at - was).length()
	var left := 0.0
	for q in sand:
		if pressed and over == 0 and q.h > 0 and moved > 0.002 and Vector2(q.n.position.x - tie.position.x, q.n.position.z - tie.position.z).length() < 0.85:
			q.h = maxf(0, q.h - dt * 5.5)
			if randf() < dt * 9: throw(q.n.position + Vector3(0, 0.3, 0), Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 3), randf_range(-1, 1)), 0.6)
			if noise <= 0:
				noise = 0.13
				Sound.play("whoosh", randf_range(1.4, 1.8))
		if over > 0: q.h = maxf(0, q.h - dt * 2)
		q.n.scale = Vector3(0.62, 0.42, 0.62) * maxf(0.01, q.h)
		left += q.h
	fall(dt, func(b): return b.p.y < 0.12)
	var clean := 1 - left / sand.size()
	share = maxf(share, clean / 0.9 * 0.98)
	if clean > 0.9 and over == 0:
		Sound.play("bong")
		finish()
	if over > 0:
		var u := minf(1, over * 0.9)
		prize.rotation.x = u * 0.9
		prize.position = Vector3(2.7, 0.14 + u * 1.7 + absf(sin(over * 7)) * 0.12, 0.4)
func guide_bones() -> Vector3:
	var best := {}
	var near := 99.0
	for q in sand:
		if q.h <= 0.05: continue
		var d: float = q.n.position.distance_to(at)
		if d < near:
			near = d
			best = q
	# Back and forth, the way one brushes
	return best.n.position * Vector3(1, 0, 1) + Vector3(sin(t * 7) * 0.9, 0, cos(t * 5) * 0.3) if not best.is_empty() else at
func from_bones() -> Vector3: return tie.position * Vector3(1, 0, 1)

# ---------------------------------------------------------------- turn the pipes until the water can run
var flow := 0.0
func make_pipes() -> void:
	way = "tap"
	cx = -4.2
	part(Vector3(2.3, 1.55, -0.45), Vector3(7.6, 3.4, 0.4), "8a5a3a")
	part(Vector3(2.3, 3.3, -0.4), Vector3(7.8, 0.26, 0.6), "7fb070")
	# The way of the water, from the top left to the fountain: [column, row, opens]
	var line_ := [[0, 1, "LR"], [1, 1, "LD"], [1, 0, "UR"], [2, 0, "LU"], [2, 1, "DR"], [3, 1, "LD"], [3, 0, "UR"]]
	for i in line_.size():
		var q: Array = line_[i]
		var n := holder(Vector3(0.2 + q[0] * 1.35, 0.85 + q[1] * 1.35, 0))
		part(Vector3(0, 0, -0.16), Vector3(1.24, 1.24, 0.1), "d3b083", 0, n)
		var straight: bool = q[2] == "LR"
		var fill := []
		for d in q[2]:
			var v: Vector3 = {"L": Vector3.LEFT, "R": Vector3.RIGHT, "U": Vector3.UP, "D": Vector3.DOWN}[d]
			part(v * 0.36, Vector3(0.62 if v.x != 0 else 0.4, 0.62 if v.y != 0 else 0.4, 0.4), "a9b3bd", 0, n)
			fill.append(part(v * 0.34 + Vector3(0, 0, 0.2), Vector3(0.62 if v.x != 0 else 0.2, 0.62 if v.y != 0 else 0.2, 0.06), "57b0d8", 0, n))
		part(Vector3.ZERO, Vector3(0.5, 0.5, 0.46), "8d99a6", 1, n)
		for f in fill: f.hide()
		var off_ := [1, 2, 3, 1, 3, 2, 1][i] as int
		pals.append({n = n, turns = off_ % 2 if straight else off_, straight = straight, fill = fill, z = -off_ * PI / 2})
		n.rotation.z = -(off_) * PI / 2
	goal_n = pals.size()
	part(Vector3(-0.95, 2.2, 0), Vector3(1.1, 0.4, 0.4), "2f5d8a")
	part(Vector3(5.45, 0.85, 0), Vector3(1.3, 0.4, 0.4), "2f5d8a")
	part(Vector3(6.6, 0.3, 0.3), Vector3(2.0, 0.6, 1.8), "57879a", 2)
	prize = stand("🦆", Vector3(6.6, 0.5, 0.5), 1.1)
	grains(110, Color("8fc0c4"), 0.13, true)
func tap_pipes() -> void:
	if step > 0: return
	var i := nearest(pals, func(_q): return true, 0.0, 85)
	if i < 0: return
	var q: Dictionary = pals[i]
	q.z -= PI / 2
	q.turns = posmod(q.turns - 1, 2 if q.straight else 4)
	# Turning clockwise by a quarter each time: right again after the turns that are left
	clank()
	g.gm.haptic(12)
	var right := pals.filter(func(w): return w.turns == 0).size()
	share = maxf(share, 0.8 * right / goal_n)
	if q.turns == 0: cheer(q.n.position)
	if right == goal_n:
		step = 1
		Sound.play("splash", 0.7)
func move_pipes(dt: float) -> void:
	for q in pals: q.n.rotation.z = lerpf(q.n.rotation.z, q.z, 1 - exp(-dt * 14))
	if step == 1:
		flow += dt * 5
		for i in pals.size(): if flow > i + 1: for f in pals[i].fill: f.show()
		if flow > pals.size() + 1:
			for i in 3: throw(Vector3(6.2, 1.0, 0.1), Vector3(randf_range(0.0, 1.0), randf_range(3.0, 4.5), randf_range(-0.4, 0.6)), 1.2)
		share = maxf(share, 0.8 + 0.18 * minf(1, flow / 9.0))
		if flow > pals.size() + 4 and over == 0: finish()
	fall(dt, func(b): return b.p.y < 0.55)
	prize.position.y = 0.5 + absf(sin(t * 3)) * (0.1 + 0.4 * float(over > 0))
func guide_pipes() -> Vector3:
	for q in pals: if q.turns != 0: return q.n.position
	return Vector3(-3, 3, 0)

# ================================================================ CRANE
# ---------------------------------------------------------------- the big ball against the old wall
func make_wreck() -> void:
	goal_n = 12
	for iy in 4: for ix in 3:
		var n := holder(Vector3(3.4 + ix * 0.86, 0.36 + iy * 0.7, 0))
		part(Vector3.ZERO, Vector3(0.83, 0.67, 1.3), ["c4472d", "a63a2a", "b5533f"][(ix + iy) % 3], 0, n)
		part(Vector3(0, 0, 0.66), Vector3(0.5, 0.06, 0.03), "e4a08c", 0, n)
		pals.append({n = n, v = Vector3.ZERO, w = 0.0, loose = false})
	rig(false)
	for c in tie.get_children(): c.queue_free()
	part(Vector3(0, -0.42, 0), Vector3.ONE * 1.15, "3d4350", 1, tie)
	part(Vector3(-0.2, -0.2, 0.36), Vector3.ONE * 0.34, "8d99a6", 1, tie)
	part(Vector3(0, 0.12, 0), Vector3(0.3, 0.3, 0.3), "e9b23b", 0, tie)
	prize = stand("🛝", Vector3(4.2, 0, 0), 2.6)
	prize.scale = Vector3.ONE * 0.01
	long = 2.7
func swing_rope(dt: float, low: float, most_: float) -> void:
	if pressed and over == 0:
		hang.x += (clampf(at.x, -1.6, most_) - hang.x) * (1 - exp(-dt * 4.0))
		long = move_toward(long, clampf(hang.y - at.y, 1.4, hang.y - low), dt * 4.0)
	for n in 2:
		var d := dt / 2
		hv.y -= G * d
		hv *= exp(-d * 0.6)
		hook += hv * d
		var w := hook - hang
		if w.length() > long:
			var dir := w.normalized()
			hook = hang + dir * long
			var out := hv.dot(dir)
			if out > 0: hv -= dir * out
	hook.z = 0
	if hook.y < low:
		hook.y = low
		hv.y = maxf(0, hv.y)
		hv.x *= exp(-dt * 5)
	tie.position = hook
	tie.rotation.z = atan2(hook.x - hang.x, hang.y - hook.y) * 0.8
	span(rope, hang, hook, 0.09)
	aim_boom()
func move_wreck(dt: float) -> void:
	swing_rope(dt, 0.95, 5.2)
	var ball := hook + Vector3(0, -0.42, 0)
	var down := 0
	for q in pals:
		var p: Vector3 = q.n.position
		var d := Vector2(p.x - ball.x, p.y - ball.y)
		if over == 0 and d.length() < 0.98 and (absf(hv.x) > 0.25 or q.loose):
			if not q.loose:
				q.loose = true
				if noise <= 0:
					noise = 0.1
					Sound.play("thud", randf_range(0.7, 0.9))
					g.gm.haptic(22)
				puff(p + Vector3(0, 0.2, 0.6), "e4a08c", 3)
			q.v += Vector3(maxf(1.6, hv.x * 0.9) + d.normalized().x, 1.6 + maxf(0, d.normalized().y) * 2, randf_range(-1.2, 1.6))
			q.w = randf_range(-5, 5)
			hv.x *= 0.93
		if not q.loose:
			# Nothing under it any more: it comes down as well
			var held_ := p.y < 0.5
			for o in pals: if not o.loose and absf(o.n.position.x - p.x) < 0.3 and absf(p.y - 0.7 - o.n.position.y) < 0.2: held_ = true
			if not held_: q.loose = true
			continue
		q.v = q.v.limit_length(7)
		q.v.y -= G * dt
		q.n.position += q.v * dt
		q.n.rotation.z += q.w * dt
		if q.n.position.y < 0.34:
			q.n.position.y = 0.34
			q.v = Vector3(q.v.x * 0.5, -q.v.y * 0.25 if q.v.y < -1.5 else 0.0, q.v.z * 0.5)
			q.w *= 0.4
		q.n.position.x = clampf(q.n.position.x, 2.6, 7.4)
		q.n.position.z = clampf(q.n.position.z, -2.0, 1.8)
		down += 1
	share = maxf(share, down / 12.0 * 0.98)
	if down == 12 and over == 0: finish()
	if over > 0:
		var u := clampf(over * 1.5 - 0.3, 0, 1)
		for q in pals: q.n.scale = Vector3.ONE * maxf(0.01, 1 - over * 1.3)
		grow(prize, u)
var draw_back := false
func guide_wreck() -> Vector3:
	# Pull it back, and then let it run into the wall
	if hang.x < -0.9 and hook.x < 0.4: draw_back = false
	elif hang.x > 4.6 and hook.x > 4.4 and absf(hv.x) < 1.5: draw_back = true
	var top := 0.5
	for q in pals: if not q.loose: top = maxf(top, q.n.position.y)
	return Vector3(-1.5 if draw_back else 5.2, clampf(top + 0.1, 0.8, 2.7), 0)
func from_wreck() -> Vector3: return hook

# ---------------------------------------------------------------- the magnet picks up what is made of metal
var stuck_: Array = []
func make_magnet() -> void:
	goal_n = 6
	for i in 8:
		var metal: bool = i < 6
		var n := stand(["⚙", "🔔", "🔧", "🥁", "⚙", "🔔"][i] if metal else ["🍉", "🧸"][i - 6], Vector3([-0.6, 0.35, 1.3, 2.2, 0.0, 1.75][i] if metal else [0.85, 2.75][i - 6], 0.03, [0.1, 0.0, 0.2, 0.0, 0.4, 0.45][i] if metal else 0.5), 0.8)
		pals.append({n = n, metal = metal, on = false, home = false, off = Vector3.ZERO, v = 0.0})
	for q in [[Vector3(4.8, 0.55, -0.7), Vector3(2.3, 1.1, 0.12)], [Vector3(3.7, 0.55, 0), Vector3(0.12, 1.1, 1.5)], [Vector3(5.9, 0.55, 0), Vector3(0.12, 1.1, 1.5)], [Vector3(4.8, 0.4, 0.75), Vector3(2.3, 0.8, 0.12)]]: part(q[0], q[1], "2f5d8a")
	rig(false)
	for c in tie.get_children(): c.queue_free()
	part(Vector3(0, -0.1, 0), Vector3(1.4, 0.3, 1.2), "c4472d", 2, tie)
	part(Vector3(0, -0.28, 0), Vector3(1.2, 0.12, 1.05), "a9b3bd", 2, tie)
	part(Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.4), "e9b23b", 0, tie)
func move_magnet(dt: float) -> void:
	swing_rope(dt, 0.95, 5.0)
	var over_bin := hook.x > 4.1 and hook.x < 5.5
	var home_ := 0
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.home:
			home_ += 1
			q.v -= G * dt
			q.n.position.y = maxf(0.12, q.n.position.y + q.v * dt)
			continue
		if q.on:
			if over_bin and over == 0:
				q.on = false
				q.home = true
				q.v = 0.0
				Sound.play("ding", 0.8 + i * 0.06)
				one_more(q.n.position)
				continue
			q.n.position = q.n.position.lerp(hook + q.off, 1 - exp(-dt * 18))
			q.n.get_node("Pic").rotation.z = sin(t * 5 + i) * 0.1
			continue
		q.n.position.y = move_toward(q.n.position.y, 0.03, dt * 4)
		var d: Vector3 = hook + Vector3(0, -0.8, 0) - q.n.position
		if absf(d.x) < 0.75 and d.y < 0.75 and over == 0:
			if q.metal and pals.filter(func(w): return w.on).size() < 3:
				q.on = true
				q.off = Vector3((q.n.position.x - hook.x) * 0.8, -1.02, 0.1 + i * 0.03)
				clank()
				g.gm.haptic(16)
			elif not q.metal and noise <= 0:
				noise = 0.6
				q.n.get_node("Pic").rotation.z = 0.2 * signf(sin(t * 9))
	share = maxf(share, (home_ + 0.4 * pals.filter(func(w): return w.on).size()) / 6.0 * 0.98)
func guide_magnet() -> Vector3:
	var on := pals.filter(func(q): return q.on).size()
	var rest: Array = pals.filter(func(q): return q.metal and not q.on and not q.home)
	if on >= 3 or rest.is_empty() or hook.x > 3.0 and on > 0:
		return Vector3(4.8 if hook.y > 1.9 else hook.x, 2.6, 0)
	rest.sort_custom(func(a, b): return a.n.position.x < b.n.position.x)
	var x: float = rest[0].n.position.x
	return Vector3(x, 2.4 if absf(hook.x - x) > 0.9 else 0.7, 0)
func from_magnet() -> Vector3: return hook

# ---------------------------------------------------------------- a tower of blocks: let go when it hangs over the pile
var swing_x := 0.0
var dropping := false
func make_stack() -> void:
	way = "tap"
	goal_n = 5
	part(Vector3(2.6, 0.06, 0), Vector3(3.4, 0.12, 2.2), "e9b23b")
	rig(false)
	for c in tie.get_children(): if c.position.y < -0.1: c.queue_free()
	hang = Vector3(2.6, 6.2, 0)
	long = 1.6
	for i in 5:
		var n := holder(Vector3.ZERO)
		var c: String = ["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "7a3e5d"][i]
		part(Vector3(0, 0.36, 0), Vector3(1.5 - i * 0.12, 0.72, 1.3), c, 0, n)
		part(Vector3(0, 0.36, 0.66), Vector3(0.62, 0.5, 0.03), "fbf3e0", 0, n)
		number(i + 1, Vector3(0, 0.36, 0.75), 58, n, "2a2622")
		n.visible = i == 0
		pals.append({n = n, state = 0, v = 0.0, x = 0.0})
	prize = stand("⭐", Vector3(2.6, 4.0, 0.1), 1.0)
	prize.scale = Vector3.ONE * 0.01
func tap_stack() -> void:
	if dropping or over > 0 or done_n >= 5: return
	dropping = true
	pals[done_n].state = 1
	pals[done_n].x = pals[done_n].n.position.x
	clank()
func move_stack(dt: float) -> void:
	swing_x = 2.6 + sin(t * 1.25) * 1.9
	hang = Vector3(swing_x, 6.0, 0)
	hook = Vector3(swing_x + sin(t * 1.25 - 0.5) * 0.12, 4.75, 0)
	tie.position = hook
	span(rope, hang, hook, 0.09)
	aim_boom()
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.state == 0 and i == done_n and not dropping:
			q.n.show()
			q.n.position = hook + Vector3(0, -1.05, 0)
		elif q.state == 1:
			q.v -= G * 0.7 * dt
			q.n.position.y += q.v * dt
			# A little help on the way down, so that every drop finds the tower
			q.n.position.x = lerpf(q.n.position.x, 2.6 + clampf(q.x - 2.6, -0.16, 0.16), 1 - exp(-dt * 5))
			var floor_ := 0.12 + i * 0.72
			if q.n.position.y <= floor_:
				q.n.position.y = floor_
				q.n.position.x = 2.6 + clampf(q.x - 2.6, -0.16, 0.16)
				q.state = 2
				q.v = 0.0
				dropping = false
				step = i + 1
				var good: bool = absf(q.x - 2.6) < 0.5
				Sound.play("bong" if good else "thud", 0.9 + i * 0.08)
				Sound.say(["n_%d" % (i + 1)])
				puff(q.n.position + Vector3(0, 0.1, 0.8), "f6d68a" if good else "e6d6b0", 8 if good else 3)
				up_ = 1.0
				one_more(q.n.position + Vector3(0, 0.8, 0))
	up_ = maxf(0, up_ - dt * 1.5)
	for i in step: pals[i].n.rotation.z = sin(t * 18) * 0.02 * up_ * (i + 1)
	if over > 0:
		prize.position.y = 3.75 + absf(sin(over * 6)) * 0.3
		grow(prize, over * 1.5)
func guide_stack() -> Vector3: return Vector3(2.6, 2.4, 0)


# ================================================================ FIRE TRUCK, AGAIN
# ---------------------------------------------------------------- get dressed: helmet, coat, gloves and boots
func make_gear() -> void:
	way = "carry"
	goal_n = 4
	var x := 3.0
	part(Vector3(x, 0.06, 0), Vector3(2.4, 0.12, 1.8), "c4472d", 2)
	# The firefighter, from simple paper blocks
	for s in [-1, 1]:
		part(Vector3(x + s * 0.3, 0.62, 0), Vector3(0.44, 1.0, 0.5), "2f5d8a")
		part(Vector3(x + s * 0.82, 1.75, 0), Vector3(0.32, 1.1, 0.4), "f1c9a5").rotation.z = s * 0.35
	part(Vector3(x, 1.75, 0), Vector3(1.1, 1.3, 0.6), "fbf3e0")
	prize = stand("👷", Vector3(x, 2.2, 0.15), 1.7)
	prize.get_node("Pic").texture = g.art("🧑")
	prize.get_child(-1).hide()
	var at_ := [Vector3(x, 3.45, 0.5), Vector3(x, 1.1, 0.5), Vector3(x, 1.0, 0.55), Vector3(x, 0.1, 0.5)]
	for i in 4:
		var n := holder(Vector3.ZERO)
		match i:
			0:
				part(Vector3(0, 0.25, 0), Vector3(1.15, 0.75, 0.9), "c4472d", 1, n)
				part(Vector3(0, 0.05, 0), Vector3(1.6, 0.14, 1.1), "a63a2a", 2, n)
				part(Vector3(0, 0.3, 0.45), Vector3(0.36, 0.42, 0.1), "f6c445", 0, n)
			1:
				part(Vector3(0, 0.62, 0), Vector3(1.36, 1.4, 0.7), "d9a02e", 0, n)
				for y in [0.25, 0.85]: part(Vector3(0, y, 0.02), Vector3(1.4, 0.16, 0.72), "fbf3e0", 0, n)
				part(Vector3(0, 0.62, 0.37), Vector3(0.08, 1.38, 0.03), "2a2622", 0, n)
			2: for s in [-1, 1]: part(Vector3(s * 1.02, 0.2, 0), Vector3(0.62, 0.62, 0.55), "8a5a3a", 1, n)
			3: for s in [-1, 1]:
				part(Vector3(s * 0.32, 0.35, 0), Vector3(0.56, 0.75, 0.6), "2a2622", 0, n)
				part(Vector3(s * 0.32 + 0.08, 0.1, 0.1), Vector3(0.7, 0.22, 0.8), "f6c445", 0, n)
		item(n, [Vector3(-0.6, 0.15, 0.9), Vector3(5.8, 0.1, 0.4), Vector3(0.7, 0.1, 1.5), Vector3(5.2, 0.1, 1.6)][i], {no = i, high = [0.3, 0.7, 0.3, 0.3][i]})
		pals.append({p = at_[i], full = false, no = i})
	fits = func(q): return pals.filter(func(s): return s.no == q.no)
	placed = func(_q, s): one_more(s.p + Vector3(0, 0.5, 0))
func tap_gear() -> void: grab()
func drop_gear() -> void: let_go()
func move_gear(dt: float) -> void:
	carry(dt)
	prize.get_node("Pic").rotation.z = sin(t * 2.4) * 0.05
func guide_gear() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- they jump, and the big bouncy net has to be under them
var jumper := {}
var saved := 0
func make_net() -> void:
	goal_n = 5
	cx = -4.3
	part(Vector3(0.6, 1.9, -0.8), Vector3(2.6, 3.8, 1.4), "c4472d")
	part(Vector3(0.6, 3.9, -0.8), Vector3(2.9, 0.24, 1.7), "f6d68a")
	for y in [1.2, 2.9]: for x in [0.0, 1.2]: part(Vector3(x, y, -0.08), Vector3(0.8, 0.9, 0.06), "f6d68a" if y > 2 else "8fc0c4")
	tie = holder(Vector3(2.6, 0.7, 0.4))
	part(Vector3.ZERO, Vector3(2.3, 0.14, 1.5), "2f5d8a", 2, tie)
	part(Vector3(0, 0.05, 0), Vector3(1.8, 0.12, 1.1), "fbf3e0", 2, tie)
	part(Vector3(0, 0.08, 0), Vector3(0.7, 0.12, 0.45), "c4472d", 2, tie)
	for x in [-0.95, 0.95]: part(Vector3(x, -0.35, 0), Vector3(0.12, 0.7, 0.12), "2a2622", 0, tie)
	ring(Vector3(6.3, 0, 0.6), 0.9, "4e7f4b")
	for i in 5: pals.append({n = stand(["🐱", "🐵", "🧸", "🐶", "🐘"][i], Vector3(0.0 + (i % 2) * 1.2, 2.5, 0.05), 0.95), state = 0, v = Vector3.ZERO})
	for i in range(2, 5): pals[i].n.hide()
	step = 0
	up_ = 1.0
func move_net(dt: float) -> void:
	if pressed and over == 0: tie.position.x = lerpf(tie.position.x, clampf(at.x, 1.4, 6.0), 1 - exp(-dt * 9))
	up_ -= dt
	if step < 5:
		var q: Dictionary = pals[step]
		q.n.show()
		if q.state == 0:
			q.n.get_node("Pic").rotation.z = sin(t * 14) * 0.12
			if up_ < 0:
				q.state = 1
				q.v = Vector3([1.3, 2.0, 1.0, 2.3, 1.6][step], 3.2, 0)
				Sound.play("jump")
		elif q.state == 1:
			q.v.y -= 4.6 * dt
			q.n.position += q.v * dt
			var p: Vector3 = q.n.position
			if p.y < 0.85 and q.v.y < 0 and absf(p.x - tie.position.x) < 1.25:
				# Boing, and over to the green ring
				q.state = 2
				q.v = Vector3((6.3 - p.x) / 1.5, 3.6, 0)
				Sound.play("boing")
				tie.scale = Vector3(1.1, 0.4, 1.1)
				g.gm.haptic(18)
			elif p.y < 0.05:
				# On the soft lawn: a hop, and one more try
				q.n.position.y = 0.05
				q.v = Vector3(signf(tie.position.x - p.x) * 0.9, 4.6, 0)
				Sound.play("boing", 1.4)
				puff(p, "8fbf7a", 2)
			q.n.position.x = clampf(p.x, 0.2, 6.4)
		elif q.state == 2:
			q.v.y -= 4.6 * dt
			q.n.position += q.v * dt
			q.n.get_node("Pic").rotation.z += dt * 4.2
			if q.n.position.y < 0.08 and q.v.y < 0:
				q.n.get_node("Pic").rotation.z = 0
				q.n.position = Vector3(5.7 + (step % 3) * 0.6, 0.08, 0.3 + (step / 3) * 0.7)
				q.state = 3
				step += 1
				up_ = 1.0
				one_more(q.n.position + Vector3(0, 0.8, 0))
	tie.scale = tie.scale.lerp(Vector3.ONE, 1 - exp(-dt * 7))
	if over > 0: for i in 5: pals[i].n.position.y = 0.08 + absf(sin(over * 7 + i)) * 0.4
func guide_net() -> Vector3: return Vector3(pals[step].n.position.x + (pals[step].v.x * 0.2 if pals[step].state == 1 else 0.9), 0.9, 0) if step < 5 else at
func from_net() -> Vector3: return Vector3(tie.position.x, 0.9, 0)

# ---------------------------------------------------------------- blow the little boats across the pond with the water
var jet := Vector3(1, 0, 0)
func make_boats() -> void:
	goal_n = 3
	cx = -4.3
	part(Vector3(3.0, 0.04, 0.2), Vector3(8.4, 0.08, 5.0), "57879a", 2)
	part(Vector3(3.0, 0.07, 0.2), Vector3(7.9, 0.08, 4.6), "8fc0c4", 2)
	for z in [-1.5, 1.7]: part(Vector3(5.9, 0.6, z), Vector3(0.2, 1.2, 0.2), "c4472d")
	part(Vector3(5.9, 1.25, 0.1), Vector3(0.2, 0.3, 3.4), "fbf3e0")
	for i in 3: pals.append({n = stand(["⛵", "🦆", "🛟"][i], Vector3([0.4, 1.1, 0.7][i], 0.1, [-1.0, 0.3, 1.5][i]), 1.25), v = Vector2.ZERO, home = false})
	grains(150, Color("fbfdfe"), 0.11, true)
func move_boats(dt: float) -> void:
	var from := Vector3(cx + 1.7, 1.5, 0.1)
	if pressed and over == 0:
		var to := Vector3(clampf(at.x, -1.0, 6.4), 0.1, clampf(at.z, -2.2, 2.4))
		for i in 3:
			var fly := 0.55
			var v := (to - from) / fly + Vector3(0, G * fly / 2, 0)
			throw(from, v + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4)), fly + 0.05)
		if noise <= 0:
			noise = 0.25
			Sound.play("splash", randf_range(1.1, 1.4))
		for q in pals:
			if q.home: continue
			var d := Vector2(q.n.position.x - to.x, q.n.position.z - to.z)
			# The water lands behind a boat, and pushes it on
			if d.length() < 1.15: q.v += (d.normalized() + Vector2(0.75, 0)).normalized() * dt * 5.5
	fall(dt, func(b): return b.p.y < 0.1)
	for i in pals.size():
		var q: Dictionary = pals[i]
		q.v *= exp(-dt * 1.1)
		if q.home: q.v = Vector2((6.4 - q.n.position.x) * 1.5, 0)
		q.v = q.v.limit_length(2.6)
		q.n.position += Vector3(q.v.x, 0, q.v.y) * dt
		q.n.position = Vector3(clampf(q.n.position.x, -0.6, 6.5), 0.1 + sin(t * 3 + i) * 0.05, clampf(q.n.position.z, -1.5, 1.8))
		q.n.get_node("Pic").rotation.z = sin(t * 2.5 + i) * 0.09 - q.v.x * 0.05
		if not q.home and q.n.position.x > 5.6:
			q.home = true
			one_more(q.n.position + Vector3(0, 1, 0))
		if not q.home: share = maxf(share, (done_n + 0.6 * clampf(q.n.position.x / 5.6, 0, 1)) / 3.0 * 0.98)
func guide_boats() -> Vector3:
	for q in pals: if not q.home: return Vector3(q.n.position.x - 0.55, 0, q.n.position.z + clampf(q.n.position.z * 0.2, -0.2, 0.2))
	return at

# ---------------------------------------------------------------- the fire truck itself needs a bath
var mud: Array = []
func make_bath() -> void:
	cx = 1.4
	for i in 16:
		var p := Vector3(-0.5 + (i % 6) * 0.72 + (i / 6) * 0.2, 0.85 + (i / 6) * 0.62, 1.12)
		var n := holder(p)
		for k in 3: part(Vector3([0, 0.2, -0.17][k], [0, 0.1, -0.12][k], 0.02 * k), Vector3([0.62, 0.4, 0.42][k], [0.46, 0.36, 0.3][k], 0.12), ["6b4430", "7a5238", "5e3b29"][(i + k) % 3], 1, n)
		mud.append({n = n, h = 1.0})
	tie = holder(Vector3(4.6, 1.0, 1.6))
	part(Vector3.ZERO, Vector3(0.9, 0.55, 0.4), "f6c445", 0, tie)
	part(Vector3(0, 0.0, 0.05), Vector3(0.92, 0.16, 0.42), "4e7f4b", 0, tie)
	part(Vector3(5.2, 0.4, 0.8), Vector3(1.1, 0.8, 1.1), "2f5d8a", 2)
	part(Vector3(5.2, 0.8, 0.8), Vector3(1.0, 0.1, 1.0), "e6f0f6", 2)
	for i in 5: part(Vector3(5.0 + sin(i * 2.0) * 0.3, 0.92, 0.8 + cos(i * 2.0) * 0.3), Vector3.ONE * 0.34, "fbfdfe", 1)
	stand("🐶", Vector3(-2.2, 0, 1.2), 1.2)
	grains(70, Color("fbfdfe"), 0.16, true)
func move_bath(dt: float) -> void:
	if pressed and over == 0: tie.position = tie.position.lerp(Vector3(clampf(at.x, -1.6, 5.4), clampf(at.y, 0.3, 3.0), 1.6), 1 - exp(-dt * 14))
	var go := (at - was).length()
	var left := 0.0
	for q in mud:
		if pressed and over == 0 and q.h > 0 and go > 0.003 and Vector2(q.n.position.x - tie.position.x, q.n.position.y - tie.position.y).length() < 0.75:
			q.h = maxf(0, q.h - dt * 2.6)
			if randf() < dt * 14: throw(tie.position + Vector3(randf_range(-0.4, 0.4), 0.1, 0.2), Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.8), 0.6), 0.7)
			if noise <= 0:
				noise = 0.17
				Sound.play("squeak", randf_range(1.2, 1.6))
			if q.h <= 0:
				Sound.play("pop", 1.3)
				puff(q.n.position, "fbfdfe", 2)
		q.n.scale = Vector3.ONE * maxf(0.01, q.h)
		left += q.h
	fall(dt, func(b): return b.p.y < 0.05)
	share = maxf(share, (1 - left / mud.size()) * 0.98)
	if left <= 0.01 and over == 0: finish()
func guide_bath() -> Vector3:
	var best := {}
	var near := 99.0
	for q in mud:
		if q.h <= 0: continue
		var d := Vector2(q.n.position.x - at.x, q.n.position.y - at.y).length()
		if d < near:
			near = d
			best = q
	return Vector3(best.n.position.x + sin(t * 8) * 0.6, best.n.position.y + cos(t * 6) * 0.15, 0) if not best.is_empty() else at
func from_bath() -> Vector3: return Vector3(tie.position.x, tie.position.y, 0)

# ---------------------------------------------------------------- hand the bucket down the line, all the way to the campfire
var holds := 0
var buckets := 0
var pass_u := 1.0
func make_brigade() -> void:
	way = "tap"
	goal_n = 3
	cx = -4.4
	for i in 5: pals.append({n = stand(["👨", "👧", "🧔", "👩", "👦"][i], Vector3(-1.0 + i * 1.35, 0, 0.3 - (i % 2) * 0.4), 1.7), hop = 0.0})
	for i in 4: rod(Vector3(6.0 + sin(i * 1.6) * 0.6, 0.05, 0.4 + cos(i * 1.6) * 0.4), Vector3(6.0, 0.75, 0.3), 0.2, "8a5a3a")
	prize = stand("🔥", Vector3(6.0, 0.2, 0.5), 1.8)
	tie = holder(Vector3.ZERO)
	part(Vector3.ZERO, Vector3(0.62, 0.55, 0.6), "2f5d8a", 2, tie)
	part(Vector3(0, 0.26, 0), Vector3(0.56, 0.06, 0.54), "8fc0c4", 2, tie)
	grains(90, Color("8fc0c4"), 0.14, true)
func hand_of(i: int) -> Vector3: return pals[i].n.position + Vector3(0.45, 0.75, 0.55)
func tap_brigade() -> void:
	if over > 0 or pass_u < 1: return
	if nearest([pals[holds]], func(_q): return true, 0.8, 130) < 0: return
	pals[holds].hop = 1.0
	pass_u = 0.0
	Sound.play("whoosh", 1.1 + holds * 0.07)
	g.gm.haptic(12)
func move_brigade(dt: float) -> void:
	for i in pals.size():
		pals[i].hop = maxf(0, pals[i].hop - dt * 2.4)
		pals[i].n.position.y = sin(pals[i].hop * PI) * 0.35 + (absf(sin(over * 7 + i)) * 0.4 if over > 0 else 0.0)
		pals[i].n.get_node("Pic").modulate = Color.WHITE if i == holds or over > 0 else Color(0.86, 0.86, 0.9)
	if pass_u < 1:
		pass_u = minf(1, pass_u + dt * 2.6)
		var to: Vector3 = hand_of(holds + 1) if holds < 4 else Vector3(5.7, 1.5, 0.6)
		tie.position = hand_of(holds).lerp(to, pass_u) + Vector3(0, sin(pass_u * PI) * 0.8, 0)
		tie.rotation.z = -pass_u * 1.8 if holds == 4 else sin(pass_u * PI) * 0.3
		if pass_u >= 1:
			holds += 1
			Sound.play("pop", 0.9 + holds * 0.08)
			if holds > 4:
				# Splash
				for i in 40: throw(Vector3(5.8, 1.6, 0.6), Vector3(randf_range(-1.2, 1.6), randf_range(-0.5, 2.4), randf_range(-0.8, 0.8)), 1.2)
				Sound.play("splash")
				holds = 0
				buckets += 1
				tie.rotation.z = 0
				one_more(Vector3(6, 1.5, 0.5))
	elif over == 0: tie.position = hand_of(holds) + Vector3(0, sin(t * 6) * 0.05, 0)
	share = maxf(share, (buckets + holds / 5.0) / 3.0 * 0.98)
	prize.scale = prize.scale.lerp(Vector3.ONE * maxf(0.01, (1 - buckets / 3.0) * (1 + 0.08 * sin(t * 11))), 1 - exp(-dt * 6))
	fall(dt, func(b): return b.p.y < 0.06)
func guide_brigade() -> Vector3: return pals[holds].n.position + Vector3(0, 0.8, 0)

# ================================================================ POLICE CAR, AGAIN
# ---------------------------------------------------------------- somebody ran off with the donuts
var thief: Node3D
var tv := Vector2.ZERO
var tagged := 0.0
func make_chase() -> void:
	find_hubs()
	goal_n = 4
	cx = -3.8
	for q in [[1.4, -1.9], [3.6, 0.4], [5.6, -1.6]]: part(Vector3(q[0], 0.4, q[1]), Vector3(1.0, 0.9, 1.0), "4e7f4b", 1)
	thief = stand("🦊", Vector3(2.4, 0.03, 0.8), 1.4)
	var d := stand("🍩", Vector3.ZERO, 0.75)
	remove_child(d)
	thief.add_child(d)
	d.position = Vector3(0.5, 0.35, 0.15)
	for i in 4:
		var n := stand("🍩", Vector3(-1.2 + i * 0.7, 0.02, 2.0), 0.6)
		n.scale = Vector3.ONE * 0.01
		pals.append({n = n, u = 0.0, got = false})
func move_chase(dt: float) -> void:
	drive(dt, 4.6, Vector4(-4.8, 5.6, -2.0, 1.7))
	tagged = maxf(0, tagged - dt)
	var p := Vector2(thief.position.x, thief.position.z)
	var away := p - Vector2(cx, cz)
	if over == 0:
		# It runs from the car, turns at the edges, and gets tired
		var want := Vector2.ZERO
		if away.length() < 3.6 or tagged > 0: want = (away.normalized() * 2.0 + Vector2(-p.x + 2.4, -p.y) * 0.45).normalized() * (4.6 if tagged > 0 else 2.3)
		else: want = Vector2(cos(t * 0.8), sin(t * 1.1)) * 0.7
		tv = tv.lerp(want, 1 - exp(-dt * 5))
		p += tv * dt
		p = Vector2(clampf(p.x, -1.6, 6.3), clampf(p.y, -2.1, 2.3))
		if away.length() < 1.95 and tagged <= 0:
			tagged = 1.3
			pals[done_n].got = true
			Sound.play("squeak", 1.2)
			one_more(thief.position + Vector3(0, 1, 0))
	thief.position = Vector3(p.x, 0.03 + absf(sin(t * 12)) * 0.16 * clampf(tv.length(), 0, 1), p.y)
	if absf(tv.x) > 0.1: thief.get_node("Pic").flip_h = tv.x > 0
	if over > 0: thief.position = thief.position.lerp(Vector3(cx + 2.3, 0.03 + absf(sin(over * 6)) * 0.3, cz + 0.4), 1 - exp(-dt * 4))
	for q in pals:
		if q.got: q.u = minf(1, q.u + dt * 3)
		grow(q.n, q.u)
func guide_chase() -> Vector3: return thief.position * Vector3(1, 0, 1)
func from_chase() -> Vector3: return Vector3(cx, 0, cz)

# ---------------------------------------------------------------- the lost and found: bring everybody what is theirs
func make_lost() -> void:
	way = "carry"
	goal_n = 4
	cx = -4.4
	var who := ["👦", "🐶", "🤖", "👸"]
	var what := ["⚽", "🦴", "🔧", "👑"]
	part(Vector3(2.3, 0.45, 1.3), Vector3(5.4, 0.12, 0.9), "b98147")
	for x in [-0.2, 4.8]: part(Vector3(x, 0.2, 1.3), Vector3(0.16, 0.4, 0.8), "8a5a3a")
	for i in 4:
		var x := -0.3 + i * 1.95
		pals.append({p = Vector3(x + 0.1, 0.3, 0.15), full = false, no = i, n = stand(who[i], Vector3(x, 0, -0.6), 1.9)})
		# A thought about what is missing
		var c := holder(Vector3(x + 0.55, 2.45, -0.5))
		part(Vector3.ZERO, Vector3(1.15, 0.95, 0.12), "fbf3e0", 1, c)
		part(Vector3(-0.45, -0.55, 0), Vector3(0.24, 0.2, 0.1), "fbf3e0", 1, c)
		var s := stand(what[i], Vector3.ZERO, 0.72)
		s.get_child(-1).hide()
		remove_child(s)
		c.add_child(s)
		s.position = Vector3(0, -0.34, 0.2)
		pals[i].cloud = c
	for k in 4:
		var i: int = [2, 0, 3, 1][k]
		item(stand(what[i], Vector3.ZERO, 1.0), Vector3(0.4 + k * 1.25, 0.52, 1.3), {no = i, high = 0.45})
	fits = func(q): return pals.filter(func(s): return s.no == q.no)
	placed = func(q, s):
		s.cloud.hide()
		q.happy = true
		Sound.play(["giggle", "squeak", "toot", "sparkle"][s.no])
		one_more(s.p + Vector3(0, 1.6, 0))
func tap_lost() -> void: grab()
func drop_lost() -> void: let_go()
func move_lost(dt: float) -> void:
	carry(dt)
	for q in pals:
		q.n.position.y = absf(sin(t * 7 + q.no)) * 0.25 if q.full else 0.0
		q.cloud.position.y = 2.45 + sin(t * 2 + q.no) * 0.06
func guide_lost() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- a traffic jam: slide the cars aside, so the school bus can go
var bus: Node3D
func make_jam() -> void:
	way = "carry"
	goal_n = 4
	cx = -4.4
	part(Vector3(2.2, 0.03, 0.2), Vector3(11, 0.06, 2.2), "59606e")
	for x in [0.9, 4.2]: part(Vector3(x, 0.025, 0.2), Vector3(2.6, 0.06, 5.4), "59606e")
	for i in 6: part(Vector3(-2.4 + i * 1.9, 0.07, 0.2), Vector3(0.9, 0.02, 0.12), "fbf3e0")
	bus = stand("🚌", Vector3(-1.6, 0.05, 0.3), 2.1)
	bus.get_node("Pic").flip_h = true
	for i in 4:
		var x: float = [0.6, 2.0, 3.6, 5.1][i]
		item(stand(["🚗", "🚕", "🚙", "🚚"][i], Vector3.ZERO, 1.6), Vector3(x, 0.05, 0.35), {no = i, high = 0.4})
		var p := Vector3([0.2, 1.6, 3.6, 4.9][i], 0.05, [-1.8, 2.2, -1.8, 2.2][i])
		part(p + Vector3(0, 0.03, 0), Vector3(1.5, 0.04, 1.0), "e9b23b")
		part(p + Vector3(0, 0.04, 0), Vector3(1.3, 0.04, 0.8), "59606e")
		pals.append({p = p, full = false})
	# Any car may go on any free place
	fits = func(q):
		var l := pals.filter(func(s): return not s.full)
		l.sort_custom(func(a, b): return a.p.distance_to(q.n.position) < b.p.distance_to(q.n.position))
		return l
	placed = func(_q, s):
		Sound.play("honk", randf_range(1.0, 1.4))
		one_more(s.p + Vector3(0, 1.0, 0))
func tap_jam() -> void: grab()
func drop_jam() -> void: let_go()
func move_jam(dt: float) -> void:
	carry(dt)
	for i in items.size(): if not items[i].done and i != hold_i: items[i].n.get_node("Pic").rotation.z = sin(t * 16 + i) * 0.015
	if over > 0: bus.position.x += dt * (2 + over * 6)
func guide_jam() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- which key opens the gate?
var gate_a := 0.0
func make_keys() -> void:
	way = "carry"
	goal_n = 3
	cx = -4.3
	for x in [2.2, 6.4]: part(Vector3(x, 1.4, 0), Vector3(0.4, 2.8, 0.5), "a63a2a")
	auto_n = holder(Vector3(2.4, 0, 0))
	for i in 7: part(Vector3(0.35 + i * 0.52, 1.25, 0), Vector3(0.12, 2.3, 0.12), "3d4350", 0, auto_n)
	for y in [0.3, 1.25, 2.3]: part(Vector3(1.9, y, 0), Vector3(3.7, 0.16, 0.14), "3d4350", 0, auto_n)
	prize = stand("🐑", Vector3(4.4, 0, -1.4), 1.8)
	stand("🐥", Vector3(5.6, 0, -1.2), 1.0)
	for i in 3:
		var p := Vector3(3.1 + i * 1.25, 1.25, 0.2)
		var n := holder(p)
		var c: String = ["c4472d", "e9b23b", "2f5d8a"][i]
		part(Vector3.ZERO, Vector3(0.95, 0.9, 0.24), c, 0, n)
		rod(Vector3(-0.28, 0.4, 0), Vector3(-0.28, 0.75, 0), 0.12, "a9b3bd", n)
		rod(Vector3(0.28, 0.4, 0), Vector3(0.28, 0.75, 0), 0.12, "a9b3bd", n)
		rod(Vector3(-0.28, 0.75, 0), Vector3(0.28, 0.75, 0), 0.12, "a9b3bd", n)
		shape(i, Vector3(0, -0.02, 0.14), 0.42, "2a2622", n)
		pals.append({p = p + Vector3(0, -0.4, 0.2), full = false, no = i, n = n})
	for k in 3:
		var i: int = [1, 2, 0][k]
		var n := holder(Vector3.ZERO)
		var c: String = ["c4472d", "e9b23b", "2f5d8a"][i]
		shape(i, Vector3(0, 0.62, 0), 0.62, c, n)
		part(Vector3(0, 0.12, 0), Vector3(0.16, 0.7, 0.14), "f6d68a", 0, n)
		for y in [-0.12, 0.06]: part(Vector3(0.14, y, 0), Vector3(0.24, 0.1, 0.12), "f6d68a", 0, n)
		item(n, Vector3(-1.2 + k * 1.05, 0.3, 1.2), {no = i, high = 0.4})
	fits = func(q): return pals.filter(func(s): return s.no == q.no)
	placed = func(q, s):
		s.open = true
		q.n.hide()
		clank()
		one_more(s.p + Vector3(0, 0.8, 0))
func shape(i: int, p: Vector3, s: float, c: String, on: Node3D) -> void:
	match i:
		0: part(p, Vector3(s, 0.12, s), c, 2, on).rotation.x = PI / 2
		1: part(p, Vector3(s * 0.88, s * 0.88, 0.12), c, 0, on)
		2: part(p, Vector3(s * 0.8, s * 0.8, 0.12), c, 0, on).rotation.z = PI / 4
func tap_keys() -> void: grab()
func drop_keys() -> void: let_go()
func move_keys(dt: float) -> void:
	carry(dt)
	for q in pals: if q.has("open"):
		q.n.position.y = maxf(-1.0, q.n.position.y - dt * 4)
		q.n.rotation.z += dt * 2
	if over > 0:
		gate_a = minf(1.35, gate_a + dt * 2.2)
		auto_n.rotation.y = gate_a
		prize.position = Vector3(4.4 - minf(1, over) * 0.6, absf(sin(over * 7)) * 0.4, lerpf(-1.4, 1.0, minf(1, over * 0.9)))
func guide_keys() -> Vector3: return carry_guide()

# ---------------------------------------------------------------- the giant balloon wants to fly away: pull it down, hand over hand
var high_ := 4.3
var grip := false
func make_rope() -> void:
	cx = -4.3
	tie = holder(Vector3(3.0, high_, -0.2))
	prize = stand("🐘", Vector3.ZERO, 2.7)
	prize.get_child(-1).hide()
	remove_child(prize)
	tie.add_child(prize)
	rope = part(Vector3.ZERO, Vector3.ONE, "e9b23b")
	part(Vector3(3.0, 0.2, 0.3), Vector3(1.5, 0.4, 1.1), "2f5d8a")
	part(Vector3(3.0, 0.5, 0.3), Vector3(0.3, 0.4, 0.3), "e9b23b", 2)
	for i in 3: stand(["🧒", "👧", "👦"][i], Vector3([0.4, 5.2, 6.4][i], 0, 0.5), 1.4)
	for i in 5: marks.append(part(Vector3.ZERO, Vector3(0.24, 0.16, 0.24), "c4472d"))
func move_rope(dt: float) -> void:
	if kind != "rope": return super(dt)
	if pressed and over == 0:
		var pull := clampf(was.y - at.y, 0, 0.35) if absf(at.x - 3.0) < 1.9 else 0.0
		high_ -= pull * 0.3
		if pull > 0.03 and noise <= 0:
			noise = 0.24
			Sound.play("squeak", 0.7)
			g.gm.haptic(8)
	else: high_ = minf(4.3 - share * 2.0, high_ + dt * 0.1)
	high_ = maxf(1.0, high_)
	tie.position = Vector3(3.0 + sin(t * 1.4) * 0.18, high_ + sin(t * 2) * 0.05, -0.2)
	prize.rotation.z = sin(t * 1.4) * 0.07
	span(rope, Vector3(3.0, 0.6, 0.3), tie.position + Vector3(0, 0.1, 0.1), 0.1)
	for i in marks.size():
		var u := fposmod(i / 5.0 + high_ * 0.35, 1.0)
		marks[i].position = Vector3(3.0, 0.6, 0.3).lerp(tie.position, u)
	share = maxf(share, clampf((4.3 - high_) / 3.25, 0, 0.98))
	if high_ <= 1.05 and over == 0: finish()
func guide_rope() -> Vector3:
	if at.y < 0.75: grip = false
	elif at.y > 2.4: grip = true
	return Vector3(3.0, 0.5 if grip else 2.7, 0)
func from_rope() -> Vector3: return Vector3(3.0, 1.5, 0)

# ================================================================ AMBULANCE, AGAIN
# ---------------------------------------------------------------- a hippo sized smile to brush
func make_teeth() -> void:
	cx = -4.3
	part(Vector3(3.0, 1.75, -0.4), Vector3(6.0, 3.6, 0.5), "8d99a6", 1)
	part(Vector3(3.0, 1.6, -0.1), Vector3(4.9, 2.7, 0.3), "a63a2a", 1)
	part(Vector3(3.0, 0.95, 0.02), Vector3(2.6, 0.8, 0.3), "e4848e", 1)
	for x in [1.7, 4.3]:
		part(Vector3(x, 3.55, -0.2), Vector3(0.8, 0.8, 0.5), "fbf3e0", 1)
		part(Vector3(x, 3.55, 0.05), Vector3(0.36, 0.4, 0.3), "2a2622", 1)
	for x in [1.0, 5.0]: part(Vector3(x, 3.5, -0.5), Vector3(0.7, 0.7, 0.4), "8d99a6", 1)
	for x in [2.6, 3.4]: part(Vector3(x, 3.15, -0.1), Vector3(0.26, 0.2, 0.2), "2a2622", 1)
	for i in 10:
		var top: bool = i < 5
		var p := Vector3(1.5 + (i % 5) * 0.75, 2.5 if top else 0.75, 0.22)
		part(p, Vector3(0.66, 0.78, 0.3), "fffdf8", 0)
		var n := part(p + Vector3(0, 0, 0.03), Vector3(0.62, 0.74, 0.3), ["d9c25a", "b3a24a", "c9b352"][i % 3], 0)
		mud.append({n = n, h = 1.0})
	tie = holder(Vector3(0.2, 1.2, 0.8))
	part(Vector3(0.1, 0, 0), Vector3(0.9, 0.24, 0.24), "2f5d8a", 0, tie)
	part(Vector3(0.1, 0.0, -0.22), Vector3(0.8, 0.3, 0.26), "fbfdfe", 0, tie)
	rod(Vector3(0.5, 0, 0), Vector3(1.9, -0.9, 0.3), 0.2, "2f5d8a", tie)
	grains(70, Color("fbfdfe"), 0.15, true)
func move_teeth(dt: float) -> void:
	if pressed and over == 0: tie.position = tie.position.lerp(Vector3(clampf(at.x, 0.2, 5.4), clampf(at.y, 0.4, 3.2), 0.8), 1 - exp(-dt * 14))
	var go := (at - was).length()
	var left := 0.0
	for q in mud:
		if pressed and over == 0 and q.h > 0 and go > 0.003 and Vector2(q.n.position.x - tie.position.x, q.n.position.y - tie.position.y).length() < 0.62:
			q.h = maxf(0, q.h - dt * 1.7)
			if randf() < dt * 14: throw(tie.position, Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 1.6), 0.7), 0.7)
			if noise <= 0:
				noise = 0.12
				Sound.play("squeak", randf_range(1.6, 2.0))
			if q.h <= 0: Sound.play("ding", 1.2 + randf() * 0.3)
		q.n.visible = q.h > 0
		q.n.scale = Vector3(0.62 * (0.3 + 0.7 * q.h), 0.74 * (0.3 + 0.7 * q.h), 0.3)
		left += q.h
	fall(dt, func(b): return b.p.y < 0.05)
	share = maxf(share, (1 - left / mud.size()) * 0.98)
	if left <= 0.01 and over == 0: finish()
func guide_teeth() -> Vector3: return guide_bath()
func from_teeth() -> Vector3: return from_bath()

# ---------------------------------------------------------------- prickles in a big paw: pull, pull, pop!
func make_thorn() -> void:
	goal_n = 4
	stand("e_lion", Vector3(5.6, 0, -0.9), 3.0)
	part(Vector3(2.3, 1.25, -0.1), Vector3(3.2, 2.3, 0.6), "e9b23b", 1)
	part(Vector3(2.3, 0.95, 0.12), Vector3(1.5, 1.1, 0.5), "8a5a3a", 1)
	for i in 4: part(Vector3(1.1 + i * 0.8, 2.15 + (0.25 if i in [1, 2] else 0.0), 0.12), Vector3(0.62, 0.7, 0.5), "8a5a3a", 1)
	var spots := [[1.1, 2.15, 2.2], [2.75, 2.4, 1.2], [3.5, 2.1, 0.7], [2.2, 0.95, -1.2]]
	for q in spots:
		var a: float = q[2]
		var n := holder(Vector3(q[0], q[1], 0.45))
		part(Vector3(cos(a), sin(a), 0) * 0.32, Vector3(0.16, 0.8, 0.16), "4e7f4b", 0, n).rotation.z = a - PI / 2
		part(Vector3(cos(a), sin(a), 0) * 0.72, Vector3(0.3, 0.3, 0.3), "6f9a55", 1, n)
		pals.append({n = n, home = n.position, dir = Vector3(cos(a), sin(a), 0), out = false, u = 0.0})
	hold_i = -1
func tap_thorn() -> void:
	if g.gm.profile.hold: return
	hold_i = nearest(pals, func(q): return not q.out, 0.0, 120)
	if hold_i >= 0: Sound.play("pop", 0.8)
func drop_thorn() -> void: hold_i = -1
func move_thorn(dt: float) -> void:
	if pressed and hold_i < 0 and over == 0:
		for i in pals.size(): if not pals[i].out and at.distance_to(pals[i].home * Vector3(1, 1, 0) + pals[i].dir * 0.5) < 0.6: hold_i = i
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.out:
			q.u += dt
			q.n.position += Vector3(q.dir.x * 3, 3.0 - q.u * 9, 1.0) * dt
			q.n.rotation.z += dt * 7
			if q.u > 1.4: q.n.hide()
			continue
		var far := 0.0
		if i == hold_i and pressed: far = clampf((at - q.home).dot(q.dir), 0, 2.2)
		# It gives a little, and then all at once
		q.n.position = q.n.position.lerp(q.home + q.dir * minf(0.42, far * 0.26) + Vector3(sin(t * 40), 0, 0) * 0.02 * far, 1 - exp(-dt * 14))
		if far > 1.35:
			q.out = true
			hold_i = -1
			Sound.play("pop", 1.4)
			Sound.play("boing", 1.3)
			g.gm.haptic(26)
			one_more(q.home)
func guide_thorn() -> Vector3:
	for i in pals.size():
		var q: Dictionary = pals[i]
		if q.out: continue
		if hold_i >= 0 and pressed: return (pals[hold_i].home + pals[hold_i].dir * 1.9) * Vector3(1, 1, 0)
		return (q.home + q.dir * 0.5) * Vector3(1, 1, 0)
	return at
func from_thorn() -> Vector3:
	for q in pals: if not q.out: return q.home + q.dir * 0.5
	return at

# ---------------------------------------------------------------- around and around goes the bandage
const LEG := Vector3(3.0, 1.55, 0)
func make_wrap() -> void:
	cx = -4.2
	part(Vector3(4.9, 0.6, -0.4), Vector3(3.0, 1.2, 1.6), "8fc0c4")
	stand("👧", Vector3(5.6, 1.15, -0.2), 2.0)
	rod(Vector3(2.0, 1.55, 0), Vector3(4.9, 1.55, 0), 0.78, "f1c9a5")
	part(Vector3(1.95, 1.8, 0), Vector3(0.85, 1.3, 0.85), "f1c9a5", 1)
	for i in 5: part(Vector3(1.85, 2.42 - absf(i - 1.5) * 0.05, -0.3 + i * 0.15), Vector3.ONE * (0.26 - i * 0.02), "f1c9a5", 1)
	for i in 9: marks.append(rod(Vector3(2.24 + i * 0.22, 1.55, 0), Vector3(2.46 + i * 0.22, 1.55, 0), 0.9 + (i % 2) * 0.07, ["fbf3e0", "e9dcc0"][i % 2]))
	for m in marks: m.hide()
	tie = holder(LEG + Vector3(0, 1.1, 0.5))
	part(Vector3.ZERO, Vector3(0.6, 0.45, 0.6), "fbf3e0", 2, tie).rotation.x = PI / 2
	part(Vector3(0, 0, 0.05), Vector3(0.24, 0.47, 0.24), "e4848e", 2, tie).rotation.x = PI / 2
	rope = part(Vector3.ZERO, Vector3.ONE, "fbf3e0")
func move_wrap(dt: float) -> void:
	if pressed and over == 0:
		var from := was - LEG
		var to := at - LEG
		if Vector2(from.x, from.y).length() > 0.12 and Vector2(to.x, to.y).length() > 0.12:
			var turned := clampf(angle_difference(atan2(from.y, from.x), atan2(to.y, to.x)), -0.5, 0.5)
			spun += absf(turned)
			up_ += turned
			if noise <= 0 and absf(turned) > 0.02:
				noise = 0.22
				Sound.play("whoosh", 1.2 + spun * 0.02)
	var far := spun / (TAU * 0.5)
	for i in marks.size():
		if far > i + 0.6 and not marks[i].visible:
			marks[i].show()
			Sound.play("pop", 0.9 + i * 0.06)
	var a := up_ + PI / 2
	var here := Vector3(2.35 + minf(8, far) * 0.22, 1.55, 0)
	# The roll goes around the leg: in front of it, and behind it
	tie.position = here + Vector3(cos(a) * 0.35, sin(a) * 1.05, cos(a) * 0.9 + 0.2)
	tie.rotation.z = up_ * 2
	span(rope, here + Vector3(0, sin(a) * 0.45, cos(a) * 0.45), tie.position, 0.16)
	share = maxf(share, minf(0.98, far / 9.0))
	if far >= 9.2 and over == 0:
		tie.hide()
		rope.hide()
		var h := stand("❤", LEG + Vector3(0.2, -0.3, 0.55), 0.6)
		h.get_child(-1).hide()
		finish()
func guide_wrap() -> Vector3:
	var a := atan2(at.y - LEG.y, at.x - LEG.x) + 0.9
	return LEG + Vector3(cos(a), sin(a), 0) * 1.1

# ---------------------------------------------------------------- chicken soup for a bear with a cold
var full_ := false
func make_soup() -> void:
	goal_n = 4
	cx = -4.4
	part(Vector3(1.2, 0.45, 0.2), Vector3(3.0, 0.9, 1.6), "b98147")
	part(Vector3(1.0, 1.1, 0.2), Vector3(1.9, 0.5, 1.4), "c4472d", 2)
	part(Vector3(1.0, 1.34, 0.2), Vector3(1.7, 0.08, 1.2), "e9a23b", 2)
	for i in 4: part(Vector3(0.6 + i * 0.28, 1.39, 0.2 + sin(i * 2.0) * 0.3), Vector3(0.2, 0.08, 0.2), ["e07a2f", "4e7f4b"][i % 2], 1)
	part(Vector3(5.0, 0.5, -0.5), Vector3(3.2, 1.0, 1.6), "8fc0c4")
	prize = stand("e_bear", Vector3(4.6, 0.85, 0.0), 2.6)
	part(Vector3(5.0, 1.05, 0.5), Vector3(3.2, 0.5, 0.8), "2f5d8a", 1)
	crossers.append({n = stand("💧", Vector3(4.2, 1.7, 0.6), 0.5)})
	tie = holder(Vector3(-0.4, 2.2, 0.8))
	part(Vector3.ZERO, Vector3(0.62, 0.2, 0.5), "a9b3bd", 1, tie)
	rod(Vector3(-0.2, 0.05, 0), Vector3(-1.3, 0.55, 0), 0.12, "a9b3bd", tie)
	held = part(Vector3(0, 0.1, 0), Vector3(0.5, 0.14, 0.4), "e9a23b", 1, tie)
	for i in 3: marks.append(part(Vector3(0.6 + i * 0.4, 1.8, 0), Vector3(0.12, 0.4, 0.06), "fbfdfe", 1))
func move_soup(dt: float) -> void:
	if pressed and over == 0: tie.position = tie.position.lerp(Vector3(clampf(at.x, -0.6, 5.0), clampf(at.y, 1.3, 3.6), 0.9), 1 - exp(-dt * 10))
	for i in marks.size(): marks[i].position = Vector3(0.6 + i * 0.4 + sin(t * 2 + i) * 0.08, 1.65 + fposmod(t * 0.4 + i * 0.33, 1.0) * 0.8, 0)
	if not full_ and absf(tie.position.x - 1.0) < 0.75 and tie.position.y < 1.6 and over == 0:
		full_ = true
		Sound.play("splash", 1.5)
		share = maxf(share, (done_n + 0.5) / 4.0 * 0.98)
	if full_ and tie.position.distance_to(Vector3(4.45, 1.9, 0.9)) < 0.85 and over == 0:
		full_ = false
		up_ = 1.0
		Sound.play("chomp")
		one_more(Vector3(4.6, 2.8, 0.4))
	held.visible = full_
	up_ = maxf(0, up_ - dt * 1.6)
	prize.scale = Vector3(1 + 0.12 * sin(up_ * PI), 1 - 0.1 * sin(up_ * PI), 1)
	prize.get_node("Pic").modulate = Color(0.8, 0.88, 1.0).lerp(Color.WHITE, done_n / 4.0)
	crossers[0].n.visible = done_n < 3
	crossers[0].n.position.y = 1.7 - fposmod(t * 0.35, 1.0) * 0.5
func guide_soup() -> Vector3:
	if not full_:
		return Vector3(1.0, 2.3 if absf(tie.position.x - 1.0) > 0.7 else 1.2, 0)
	return Vector3(4.45, 2.0, 0) if tie.position.y > 1.9 or tie.position.x > 2.4 else Vector3(tie.position.x + 0.3, 2.5, 0)
func from_soup() -> Vector3: return Vector3(tie.position.x, tie.position.y, 0)

# ---------------------------------------------------------------- lub dub: tap along with the heart
func make_beat() -> void:
	way = "tap"
	goal_n = 10
	prize = stand("❤", Vector3(3.0, 0.7, 0.2), 2.6)
	prize.get_child(-1).hide()
	stand(g.s.pic, Vector3(5.7, 0, -0.2), 2.2)
	for i in 10: marks.append(part(Vector3(0.6 + i * 0.52, 3.9, 0), Vector3(0.36, 0.36, 0.2), "8d99a6", 1))
	part(Vector3(3.0, 3.9, -0.1), Vector3(5.6, 0.62, 0.1), "2a2622")
	for i in 14: cable.append(part(Vector3.ZERO, Vector3.ONE, "3d4350"))
	auto_n = holder(Vector3(3.0, 1.6, 0.9))
	part(Vector3.ZERO, Vector3(0.95, 0.3, 0.95), "a9b3bd", 2, auto_n).rotation.x = PI / 2
	part(Vector3(0, 0, 0.12), Vector3(0.65, 0.2, 0.65), "2f5d8a", 2, auto_n).rotation.x = PI / 2
func tap_beat() -> void:
	if over > 0 or done_n >= goal_n: return
	if seen(Vector3(3.0, 1.8, 0)).distance_to(ui_at) > 190: return
	up_ = 1.0
	# On the beat it rings, a little beside it it still counts
	var on: bool = beat_now() > 0.35
	Sound.play("bong" if on else "bump", 0.8 + done_n * 0.05)
	g.gm.haptic(24)
	marks[done_n].material_override = g.toys.get_mat("c4472d" if on else "e4848e")
	if on: puff(Vector3(3.0, 2.2, 0.6), "e4848e", 3)
	done_n += 1
	share = 0.98 * done_n / goal_n
	if done_n == goal_n: finish()
func beat_now() -> float: return pow(maxf(0, sin(t * 4.2)), 3)
func move_beat(dt: float) -> void:
	up_ = maxf(0, up_ - dt * 3)
	var b := beat_now()
	prize.scale = Vector3.ONE * (1 + 0.16 * b + 0.14 * sin(up_ * PI))
	auto_n.position = Vector3(3.0, 1.55, 0.9 + 0.1 * up_)
	if b > 0.6 and noise <= 0:
		noise = 0.7
		Sound.play("bump", 0.7)
	var last := Vector3(cx + 1.7, 1.6, 0.5)
	var a := last
	for i in cable.size():
		var u := (i + 1.0) / cable.size()
		var p := a.lerp(auto_n.position, u) - Vector3(0, sin(u * PI) * 0.9, 0)
		span(cable[i], last, p, 0.13)
		last = p
func guide_beat() -> Vector3: return Vector3(3.0, 1.8, 0)
