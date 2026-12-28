extends Control
## One physics puzzle. The blocks are real rigid bodies, and what counts is where they come to rest.
## balance: make both pans weigh the same. stack: build up to the flag. launch: fill the tank to the target.
const SIDE := 60.0
const BALL := 27.0
const PULL := 0.6        # gravity for cannon balls
var main
var level := 1
var salt := 0
var pz: Dictionary
var kind := ""
var place := ""
var custom := {}
var custom_i := -1
var boss := false
var blocks: Array = []   # {n, home, pos, state: tray, held, out or cannon, body, t, lock}
var root: Node2D
var held := {}
var press := Vector2.ZERO
var ground := 0.0
var state := "play"
var calm_t := 0.0
var win_t := 0.0
var t := 0.0
var hinted := false
var hint_on := false
var bits: Array = []
var rng := RandomNumberGenerator.new()
var last_total := 0
var slick := PhysicsMaterial.new()
# balance
var tilt := 0.0
var spin := 0.0
var pans: Array = []
var pan_was := [Vector2.ZERO, Vector2.ZERO]
var arm := 320.0
var pivot := Vector2.ZERO
# stack
var unit := 20.0
var base := Vector2.ZERO
# launch
var gun := Vector2.ZERO
var aim := Vector2(430, -430)
var aiming := false
var tank := Rect2()
var wall := Rect2()
var kick := 0.0
var fire_btn: Btn
var beast: Beast         # watches from the side, or stands right in the line of fire
var beast_at := Vector2.ZERO
var pal := Beast.make("num")
var pal_at := Vector2.ZERO

func _ready() -> void:
	rng.randomize()
	boss = level % 6 == 0
	place = Levels.world("puz", level)
	if custom.is_empty(): pz = Puzzles.make(level, salt)
	else:
		level = 1
		boss = custom.boss
		place = custom.world
		pz = {kind = custom.kind, goal = custom.target, need = custom.target, fixed = [], tray = custom.pieces.duplicate(), left = Puzzles.split(rng, custom.target, 2 if custom.target > 1 else 1), high = false, wall = false, step = 1}
	kind = pz.kind
	# The beast stands guard at every cannon, not only the last one
	if boss or kind == "launch" and custom.is_empty(): beast = Beast.make(place)
	Sound.tune(place)
	resized.connect(func(): if state == "play": build())
	build()
	var lines := ask_lines()
	if boss: lines.push_front("boss")
	Sound.say(lines)

## What to do, and which number to make.
func ask_lines() -> Array:
	var lines: Array = ["do_" + kind]
	if kind != "balance": lines.push_front("get_%d" % pz.goal)
	elif pz.tray.any(func(n): return n < 0): lines.append("balloon")
	return lines

func to_map() -> void:
	if main.tour: main.tour_home()
	elif not custom.is_empty(): main.open("make", {edit = custom_i})
	else: main.open("map", {mode = "puz", page = (level - 1) / 6})

func solid(r: Rect2, bounce := 0.0) -> StaticBody2D:
	var b := StaticBody2D.new()
	add_shape(b, r.size, Vector2.ZERO)
	b.position = r.get_center()
	var m := PhysicsMaterial.new()
	m.friction = 0.9
	m.bounce = bounce
	b.physics_material_override = m
	root.add_child(b)
	return b

func add_shape(b: Node, s: Vector2, at: Vector2) -> void:
	var c := CollisionShape2D.new()
	c.shape = RectangleShape2D.new()
	c.shape.size = s
	c.position = at
	b.add_child(c)

func build() -> void:
	for c in get_children(): c.queue_free()
	root = Node2D.new()
	add_child(root)
	blocks.clear()
	pans.clear()
	held = {}
	tilt = 0
	spin = 0
	ground = size.y - 150
	slick.friction = 0.9
	slick.bounce = 0.0 if kind != "launch" else 0.22
	var floor_body := StaticBody2D.new()
	var fs := CollisionShape2D.new()
	fs.shape = WorldBoundaryShape2D.new()
	floor_body.add_child(fs)
	floor_body.position = Vector2(0, ground)
	floor_body.physics_material_override = slick
	floor_body.collision_layer = 3
	root.add_child(floor_body)
	beast_at = Vector2(size.x * {balance = 0.09, stack = 0.13, launch = 0.32}[kind], ground + 4)
	pal_at = Vector2(size.x * (0.08 if kind == "balance" else 0.14), ground)
	# Tossed blocks and cannon balls really bounce off whoever is standing there
	for who in [beast, null if beast or kind == "launch" else pal]:
		if who == null: continue
		var at := beast_at if who == beast else pal_at
		var tall := Beast.TALL if who == beast else 150.0
		var sb := StaticBody2D.new()
		var sc := CollisionPolygon2D.new()
		sc.polygon = who.outline(at, tall)
		sb.add_child(sc)
		sb.position = who.area(at, tall).get_center()
		sb.collision_layer = 3 if kind == "launch" else 2
		var m := PhysicsMaterial.new()
		m.bounce = 0.55
		m.friction = 0.2
		sb.physics_material_override = m
		sb.set_meta("who", who)
		root.add_child(sb)
	var n: int = pz.tray.size()
	var gap := minf(122, (size.x - 330) / n)
	for i in n:
		var home := Vector2(size.x / 2 + (i - (n - 1) / 2.0) * gap, size.y - 70)
		blocks.append({n = pz.tray[i], home = home, pos = home, state = "tray", body = null, t = 0.0, lock = false})
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), to_map))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(ask_lines())))
	add_child(Btn.make(Rect2(256, 24, 88, 88), "hint", "", Color("b0476a"), hint))
	call("build_" + kind)

# ---------------------------------------------------------------- balance
func build_balance() -> void:
	arm = minf(330, size.x * 0.27)
	pivot = Vector2(size.x / 2, ground - 340)
	for s in 2:
		var p := AnimatableBody2D.new()
		add_shape(p, Vector2(256, 22), Vector2(0, 11))
		for q in [-1, 1]: add_shape(p, Vector2(14, 90), Vector2(q * 128, -40))
		p.physics_material_override = slick
		p.position = pan_at(s)
		root.add_child(p)
		pans.append(p)
		pan_was[s] = p.position
	for q in [[0, pz.left], [1, pz.fixed]]:
		for i in q[1].size():
			var b := {n = q[1][i], home = Vector2.ZERO, pos = Vector2.ZERO, state = "out", body = null, t = 0.0, lock = true}
			blocks.append(b)
			give_body(b, pan_at(q[0]) + Vector2((i - (q[1].size() - 1) / 2.0) * 76, -40))

func pan_at(s: int) -> Vector2:
	var d := -1.0 if s == 0 else 1.0
	return pivot + Vector2(cos(tilt) * arm * d, sin(tilt) * arm * d + 190)

func on_pan(b: Dictionary, s: int) -> bool:
	if b.state != "out" or b.get("toss", false): return false
	if b.n < 0: return s == 1
	var d: Vector2 = b.body.position - pans[s].position
	return absf(d.x) < 124 and d.y < 8 and d.y > -250

func weigh(s: int) -> int:
	var n := 0
	for b in blocks: if on_pan(b, s): n += b.n
	return n

# ---------------------------------------------------------------- stack
func build_stack() -> void:
	base = Vector2(size.x / 2, ground - 20)
	solid(Rect2(base.x - 84, base.y, 168, 24))
	unit = minf(34, (base.y - 215) / pz.goal)
	var y := base.y
	for v in pz.fixed:
		var b := {n = v, home = Vector2.ZERO, pos = Vector2.ZERO, state = "out", body = null, t = 0.0, lock = true}
		blocks.append(b)
		y -= v * unit / 2
		give_body(b, Vector2(base.x, y - 1))
		y -= v * unit / 2

func in_tower(b: Dictionary) -> bool:
	return b.state == "out" and not b.get("toss", false) and absf(b.body.position.x - base.x) < 84 and b.body.position.y < base.y

func tower_top() -> float:
	var top := base.y
	for b in blocks: if in_tower(b): top = minf(top, b.body.position.y - (b.n * unit / 2) * absf(cos(b.body.rotation)))
	return top

# ---------------------------------------------------------------- launch
func build_launch() -> void:
	gun = Vector2(150, ground - 62)
	var up := 130.0 if pz.high else 0.0
	tank = Rect2(size.x - 330, ground - 190 - up, 230, 190)
	for r in [Rect2(tank.position.x - 14, tank.position.y, 14, 190), Rect2(tank.end.x, tank.position.y - 60, 14, 250), Rect2(tank.position.x, tank.end.y - 12, 230, 12)]: solid(r, 0.1)
	if pz.high: solid(Rect2(tank.position.x + 10, tank.end.y, 210, up))
	wall = Rect2()
	if pz.wall:
		wall = Rect2(size.x * 0.47, ground - 190, 54, 190)
		solid(wall, 0.1)
	fire_btn = Btn.make(Rect2(size.x - 48 - 210, size.y - 98, 210, 84), "fast", "Go!", Color("c4472d"), fire)
	fire_btn.icon_name = "next"
	fire_btn.size_px = 44
	add_child(fire_btn)

func speed_for(a: Vector2) -> Vector2:
	var angle := clampf(-a.angle(), 0.2, 1.42)
	return Vector2(cos(angle), -sin(angle)) * clampf(a.length() * 1.35, 300, 1050)

func muzzle(a: Vector2) -> Vector2:
	return gun + speed_for(a).normalized() * 96

## The same steps the engine takes, so the dotted line tells the truth.
func path(a: Vector2) -> PackedVector2Array:
	var p := muzzle(a)
	var v := speed_for(a)
	var pts := PackedVector2Array()
	for i in 240:
		v.y += 980 * PULL / 60.0
		p += v / 60.0
		if p.y > ground - BALL or p.x > size.x: break
		if beast and beast.touches(p, BALL, beast_at):
			pts.append(p)
			break
		if wall.size.x > 0 and wall.grow(BALL).has_point(p): break
		if p.x > tank.position.x - BALL - 14 and p.y > tank.position.y - BALL * 0.5 and p.x < tank.position.x: break
		if p.x > tank.position.x and p.y > tank.position.y + 40: break
		pts.append(p)
	return pts

func lands(a: Vector2) -> bool:
	var pts := path(a)
	if pts.is_empty(): return false
	var e := pts[pts.size() - 1]
	for q in pts: if q.y < 40: return false
	return not on_beast(e) and e.x > tank.position.x + BALL + 14 and e.x < tank.end.x - BALL - 6 and e.y > tank.position.y

## Will a ball at p touch the beast?
func on_beast(p: Vector2) -> bool:
	return beast != null and beast.touches(p, BALL + 1, beast_at)

func good_aim() -> Vector2:
	var best := aim
	var most := 0
	for i in range(6, 27):
		var run := 0
		for k in range(30, 80):
			var a := Vector2.from_angle(-i * 0.05) * k * 10
			run = run + 1 if lands(a) else 0
			if run > most:
				most = run
				best = Vector2.from_angle(-i * 0.05) * (k - run / 2) * 10
	return best

func loaded() -> Dictionary:
	for b in blocks: if b.state == "cannon": return b
	return {}

func fire() -> void:
	var b := loaded()
	if state != "play" or b.is_empty():
		Sound.play("bump")
		return
	give_body(b, muzzle(aim))
	b.body.linear_velocity = speed_for(aim)
	b.body.angular_velocity = 4
	kick = 1
	Sound.play("jump", 0.6)
	Sound.play("thud")

func in_tank(b: Dictionary) -> bool:
	return b.state == "out" and tank.grow(6).has_point(b.body.position) and b.body.position.y > tank.position.y + 10

# ---------------------------------------------------------------- shared
func give_body(b: Dictionary, at: Vector2) -> void:
	b.state = "out"
	b.t = 0.0
	b.speed = 0.0
	b.pos = at
	if kind == "balance" and b.n < 0:
		b.sway = 0.4
		b.sway_v = 0.0
		return
	var r := RigidBody2D.new()
	var c := CollisionShape2D.new()
	if kind == "launch":
		c.shape = CircleShape2D.new()
		c.shape.radius = BALL
		r.gravity_scale = PULL
	else:
		c.shape = RectangleShape2D.new()
		c.shape.size = Vector2(132, b.n * unit) if kind == "stack" else Vector2(SIDE, SIDE)
	r.add_child(c)
	# Nothing naps in mid-air when the thing under it moves or is taken away
	r.can_sleep = false
	r.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	r.linear_damp = 0.0
	r.angular_damp = 2.0
	r.mass = 1.0
	r.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	r.physics_material_override = slick
	r.position = at
	r.contact_monitor = true
	r.max_contacts_reported = 2
	r.body_entered.connect(bump.bind(b))
	root.add_child(r)
	b.body = r

## A block touched something. Beasts feel it.
func bump(o: Node, b: Dictionary) -> void:
	if o.has_meta("who"):
		var who: Beast = o.get_meta("who")
		var v: float = b.get("speed", 300.0)
		if v > 90 and who.bonk(clampf(v / 650, 0.55, 1.25), signf(b.body.position.x - o.position.x), state == "play"): Sound.play("knock", 0.8)
		return
	if b.t <= 0.05: return
	Sound.play("knock", clampf(1.5 - absi(b.n) * 0.06 / pz.step, 0.6, 1.5))
	if b.get("speed", 0.0) > 420 and beast: beast.startle()

## Let go of a block over someone and it drops on their head. It comes straight back to the tray.
func toss(b: Dictionary, p: Vector2) -> void:
	b.toss = true
	b.state = "out"
	give_body(b, p)
	b.body.collision_layer = 0
	b.body.collision_mask = 2
	b.body.gravity_scale = 1.6
	b.body.linear_velocity = Vector2(rng.randf_range(-20, 20), 160)
	b.body.physics_material_override = null

## Who is under the finger?
func someone(p: Vector2, r := 0.0) -> Beast:
	if beast and beast.touches(p, r, beast_at): return beast
	if beast == null and kind != "launch" and pal.touches(p, r, pal_at, 150): return pal
	return null

func take_back(b: Dictionary) -> void:
	loosen()
	b.toss = false
	if b.body:
		b.pos = b.body.position
		b.body.queue_free()
		b.body = null
	b.state = "tray"
	b.t = 0.0

## Tap a block to use it. Dragging works too, but nobody has to drag.
func use(b: Dictionary) -> void:
	hint_on = false
	match kind:
		"balance":
			var n := 0
			for o in blocks: if on_pan(o, 1) and o.n > 0: n += 1
			give_body(b, pan_at(1) + Vector2([-70, 0, 70][n % 3], -150 - (n / 3) * 20))
		"stack": give_body(b, Vector2(base.x + rng.randf_range(-5, 5), tower_top() - b.n * unit / 2 - 46))
		"launch":
			var old := loaded()
			if not old.is_empty(): take_back(old)
			b.state = "cannon"
			Sound.play("tap")

func drop(b: Dictionary, at: Vector2) -> void:
	hint_on = false
	var who := someone(at, 34)
	if who == null and beast and absf(at.x - beast_at.x) < 90 and at.y < beast_at.y and kind != "launch": who = beast
	if kind == "launch" and at.distance_to(gun) < 130: who = null
	if who and b.n > 0:
		toss(b, Vector2(at.x, minf(at.y, who.area(beast_at if who == beast else pal_at, Beast.TALL if who == beast else 150.0).position.y - (70 if kind != "stack" else maxf(70, b.n * unit / 2 + 20)))))
		return
	match kind:
		"balance":
			if absf(at.x - pan_at(1).x) < 150 and at.y < pan_at(1).y + 60:
				give_body(b, Vector2(clampf(at.x, pan_at(1).x - 86, pan_at(1).x + 86), minf(at.y, pan_at(1).y - 60)))
				return
		"stack":
			if absf(at.x - base.x) < 190 and at.y < base.y + 40:
				var x := at.x if absf(at.x - base.x) > 34 else base.x
				give_body(b, Vector2(x, minf(at.y, tower_top() - b.n * unit / 2 - 8)))
				return
		"launch":
			if at.distance_to(gun) < 170:
				use(b)
				return
	b.state = "tray"

func _gui_input(e: InputEvent) -> void:
	if state != "play": return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		else: up(e.position)
	elif e is InputEventMouseMotion:
		if not held.is_empty(): held.pos = e.position
		elif aiming: point_at(e.position)

func down(p: Vector2) -> void:
	press = p
	for b in blocks:
		if b.lock: continue
		if b.state == "tray" and Rect2(b.home - Vector2(56, 60), Vector2(112, 120)).has_point(p):
			held = b
			b.state = "held"
			b.pos = p
			return
		if b.state == "out" and b.t > 0.3 and spot(b).distance_to(p) < (52.0 if kind != "stack" else maxf(24, b.n * unit / 2)):
			take_back(b)
			Sound.play("tap")
			return
	if kind != "launch":
		var who := someone(p)
		if who: who.tickle()
	if kind == "launch" and p.y < ground + 20:
		aiming = true
		point_at(p)

func up(p: Vector2) -> void:
	aiming = false
	if held.is_empty(): return
	var b := held
	held = {}
	if p.distance_to(press) < 22: use(b)
	else: drop(b, p)

func point_at(p: Vector2) -> void:
	aim = p - gun
	if aim.length() < 40: aim = Vector2(40, -40)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or state != "play": return
	if e.keycode >= KEY_1 and e.keycode <= KEY_9 and not e.is_echo():
		var i: int = e.keycode - KEY_1
		if i < pz.tray.size():
			if blocks[i].state == "tray": use(blocks[i])
			else: take_back(blocks[i])
	elif kind == "launch":
		match e.keycode:
			KEY_SPACE, KEY_ENTER: if not e.is_echo(): fire()
			KEY_UP: aim = aim.rotated(-0.03)
			KEY_DOWN: aim = aim.rotated(0.03)
			KEY_RIGHT: aim = aim.normalized() * minf(aim.length() + 12, 780)
			KEY_LEFT: aim = aim.normalized() * maxf(aim.length() - 12, 220)

func spot(b: Dictionary) -> Vector2:
	if b.body: return b.body.position
	if b.state == "out": return balloon_at(b)
	return b.pos

func balloon_at(b: Dictionary) -> Vector2:
	var k := 0
	for o in blocks:
		if o == b: break
		if o.state == "out" and o.n < 0: k += 1
	return pan_at(1) + Vector2((176 if k % 2 == 0 else -176) + sin(b.sway) * 46, -112 + absf(b.sway) * 12)

func placed() -> int:
	var m := 0
	for i in pz.tray.size(): if blocks[i].state in ["out", "cannon"]: m |= 1 << i
	return m

func total() -> int:
	var n := 0
	match kind:
		"balance": n = weigh(1)
		"stack": for b in blocks: if in_tower(b): n += b.n
		"launch": for b in blocks: if in_tank(b): n += b.n
	return n

func still() -> bool:
	for b in blocks:
		if b.state == "held" or b.state == "cannon": return false
		if kind == "balance" and b.body and b.get("glued", -1) < 0: return false
		if kind != "balance" and b.body and b.body.linear_velocity.length() > 14: return false
	return true

func solved() -> bool:
	if total() != pz.goal or not still(): return false
	match kind:
		"balance": return absf(tilt) < 0.02 and absf(spin) < 0.05 and weigh(0) == pz.goal
		"stack": return absf(tower_top() - (base.y - pz.goal * unit)) < 9
	return true

func hint() -> void:
	if state != "play": return
	hinted = true
	hint_on = true
	Sound.say(["hint" if Puzzles.solve(pz.tray, pz.need, placed()) else "takeoff"])
	if kind == "launch": aim = good_aim()

## Let every block fall again, because something it leaned on may have moved.
func loosen() -> void:
	if kind != "balance": return
	for b in blocks:
		if b.body and b.get("glued", -1) >= 0:
			b.glued = -1
			b.rest = 0.0
			b.body.freeze = false

## Once a block has settled on a pan it travels with the pan, so it can never be left floating.
func ride(d: float) -> void:
	for b in blocks:
		if not b.body or b.state != "out": continue
		if b.get("glued", -1) >= 0:
			b.body.position = pans[b.glued].position + b.rel
			continue
		var s := 0 if on_pan(b, 0) else (1 if on_pan(b, 1) else -1)
		if s < 0:
			b.rest = 0.0
			continue
		var speed: float = (b.body.position - b.get("was", b.body.position) - (pans[s].position - pan_was[s])).length() / d
		b.was = b.body.position
		b.rest = b.get("rest", 0.0) + d if speed < 9 and supported(b, s) else 0.0
		if b.rest > 0.2:
			b.glued = s
			b.rel = b.body.position - pans[s].position
			b.body.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
			b.body.freeze = true
	for s in 2: pan_was[s] = pans[s].position

## True when the block is really resting on the pan or on another block.
func supported(b: Dictionary, s: int) -> bool:
	var low := bottom(b)
	if absf(low - pans[s].position.y) < 5: return true
	for o in blocks:
		if o == b or not o.body or o.state != "out" or o.get("toss", false): continue
		if absf(o.body.position.x - b.body.position.x) < SIDE * 1.2 and absf(low - (2 * o.body.position.y - bottom(o))) < 6: return true
	return false

func bottom(b: Dictionary) -> float:
	var a: float = b.body.rotation
	return b.body.position.y + SIDE / 2 * (absf(cos(a)) + absf(sin(a)))

func _physics_process(d: float) -> void:
	for b in blocks: if b.body: b.speed = maxf(b.body.linear_velocity.length(), b.get("speed", 0.0) * 0.8)
	if kind != "balance" or pans.is_empty(): return
	# A pan scale: the heavier side sinks, and it only rests level when both sides weigh the same
	var diff := float(weigh(1) - weigh(0))
	var want := 0.3 * tanh(diff / 4.0)
	spin += ((want - tilt) * 26 - spin * 5.2) * d
	tilt += spin * d
	for s in 2: pans[s].position = pan_at(s)
	ride(d)

func _process(d: float) -> void:
	t += d
	kick = maxf(0, kick - d * 4)
	if beast: beast.tick(d)
	pal.tick(d)
	for b in blocks:
		b.t += d
		if b.state == "tray": b.pos = b.pos.lerp(b.home, minf(1, d * 12))
		elif b.state == "cannon": b.pos = b.pos.lerp(gun, minf(1, d * 14))
		elif b.state == "out" and b.body == null:
			b.sway_v += (-b.sway * 14 - b.sway_v * 1.1 - spin * 3) * d
			b.sway += b.sway_v * d
		elif b.state == "out" and not b.lock and state == "play": strays(b)
	var now := total()
	if now != last_total:
		last_total = now
		if state == "play" and now != pz.goal and now > 0 and kind != "balance": Sound.say(["now_%d" % clampi(now, 0, 100)])
	if state == "play":
		calm_t = calm_t + d if solved() else 0.0
		if calm_t > 0.7: win()
	else: win_t += d
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	queue_redraw()

## Blocks that miss come back to the tray.
func strays(b: Dictionary) -> void:
	var p: Vector2 = b.body.position
	var lost := p.x < -60 or p.x > size.x + 60 or p.y > size.y + 100
	match kind:
		"balance": lost = lost or p.y > ground - SIDE and b.t > 0.8
		"stack": lost = lost or absf(p.x - base.x) > 100 and b.t > 1.1
		"launch":
			if b.get("toss", false): lost = lost or b.t > 1.6
			lost = lost or not in_tank(b) and (b.t > 5 or b.t > 0.7 and b.body.linear_velocity.length() < 30)
			if in_tank(b) and b.n < 0 and total() < 0 and b.body.linear_velocity.length() < 60:
				lost = true
				Sound.say(["toosmall"])
	if b.get("toss", false): lost = p.x < -80 or p.y > ground - 45 and b.t > 0.7 or b.t > 2.4
	if lost:
		var tossed: bool = b.get("toss", false)
		take_back(b)
		if not tossed: Sound.play("bump")

func win() -> void:
	state = "win"
	win_t = 0
	var stars := 2 if hinted else 3
	if custom.is_empty(): Save.add_stars("puz", level, stars)
	else: Save.earn(1)
	var after := Battle.ending(self)
	Sound.play("win")
	if not Sound.play_cheer():
		var lines: Array = [{balance = "equal", stack = "tower", launch = "tank"}[kind]]
		lines.append_array(after)
		Sound.say(lines)
	if not Art.calm():
		for i in 90: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})
	get_tree().create_timer(3.0).timeout.connect(finish.bind(stars))

func finish(stars: int) -> void:
	if Battle.follows(self, "puz", stars): return
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 190), stars, to_map, func(): main.open("puzzle", {level = level, salt = salt + 1, custom = custom, custom_i = custom_i}), func():
		if level % 6: main.open("puzzle", {level = level + 1})
		else: to_map())

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	Art.scenery(self, size, level * 260.0, place, ground)
	call("draw_" + kind)
	draw_tray()
	draw_top()
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

func names(a: Array) -> String:
	var s := ""
	for v in a: s += ("" if s == "" else (" + " if v > 0 else " ")) + (str(v) if v > 0 else "\u2212 " + str(-v))
	return s if s != "" else "0"

## A lone character cheers from the side, wearing the paint.
func fan(x: float) -> void:
	var happy := state == "win"
	var y := absf(sin(win_t * 6)) * 40 if happy and not Art.calm() else 0.0
	Art.shadow(self, Vector2(x, ground + 4), 120)
	var p := Vector2(x, ground - y)
	pal.stars(self, p + Vector2(0, 4), false, 150)
	pal.pose(self, p)
	Art.runner(self, "num", pz.goal, Vector2.ZERO, 112, t * 5 if happy else 0.0, y > 6, happy)
	draw_set_transform(Vector2.ZERO)
	pal.stars(self, p + Vector2(0, 4), true, 150)

func draw_boss(x: float) -> void:
	if beast:
		beast.paint(self, beast_at, win_t if state == "win" else 0.0)
		if boss and state == "win" and not Battle.fights(self): Art.buddy(self, Vector2(x + 110, ground - absf(sin(win_t * 6)) * 40), place, 92)

func token(b: Dictionary, p: Vector2, turn := 0.0, s := SIDE) -> void:
	draw_set_transform(p, turn)
	var r := Rect2(-s / 2 - 3, -s / 2 - 3, s + 6, s + 6)
	if kind == "launch":
		Art.ball(self, Vector2.ZERO, s / 2, Color("3f74a3") if b.n > 0 else Color("e07a2f"))
	elif b.n < 0: draw_texture_rect(Art.pic("balloon"), Rect2(-s * 0.62, -s * 0.66, s * 1.24, s * 1.55), false)
	else: draw_texture_rect(Art.pic("plus"), r, false, Color("b9ad9b") if b.lock else Color.WHITE)
	Art.text(self, str(b.n) if b.n > 0 else "\u2212" + str(-b.n), Vector2(0, -1), int(s * (0.56 if absi(b.n) < 10 else 0.46)), Color.WHITE, 10)
	draw_set_transform(Vector2.ZERO)

func ring(p: Vector2, r: float, good: bool) -> void:
	var beat := 0.0 if Art.calm() else sin(t * 6) * 5
	Art.halo(self, p, r + beat)

func draw_tray() -> void:
	for i in pz.tray.size():
		var h: Vector2 = blocks[i].home
		Art.panel(self, Rect2(h - Vector2(50, 50), Vector2(100, 100)), Color(1, 1, 1, 0.45), 24, 4)
	var good := Puzzles.solve(pz.tray, pz.need, placed()) if hint_on else 0
	for i in pz.tray.size():
		var b: Dictionary = blocks[i]
		if b.state not in ["tray", "held"]: continue
		if good & (1 << i): ring(b.pos, 62, true)
		token(b, b.pos, 0.0, 74.0)
	if hint_on and good == 0:
		var best := Puzzles.solve(pz.tray, pz.need)
		for i in pz.tray.size():
			if blocks[i].state in ["out", "cannon"] and not best & (1 << i): draw_arc(spot(blocks[i]), 50, 0, TAU, 40, Color("e9b23b"), 9, true)

func draw_top() -> void:
	var r := Rect2(size.x - 48 - 210, 24, 210, 150)
	if kind != "balance":
		Art.panel(self, r, Color("fbf3e0"), 30, 7)
		Art.text(self, "Get to", r.position + Vector2(105, 34), 32, Art.INK)
		Art.text(self, str(pz.goal), r.position + Vector2(105, 95), 84, Color("7a3e5d"), 12, Color.WHITE)
	var a: Array = []
	for b in blocks:
		if kind == "balance" and on_pan(b, 1) or kind == "stack" and in_tower(b) or kind == "launch" and in_tank(b):
			if b.lock: a.push_front(b.n)
			else: a.append(b.n)
	# Say sums with the adding parts first
	a.sort_custom(func(x, y): return x > 0 and y < 0)
	var s := ""
	var sz := int(50 * minf(Art.big(), 1.15))
	if kind == "balance":
		var l := weigh(0)
		var w := weigh(1)
		s = "%s  %s  %s" % [names(pz.left), "=" if l == w else (">" if l > w else "<"), names(a)]
	elif a.size() > 1: s = "%s = %d" % [names(a), total()]
	elif a.size() == 1: s = str(a[0])
	if s != "":
		var w2 := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 60
		var mid := size.x / 2
		if kind != "balance": mid = (250 + r.position.x) / 2
		var ok: bool = total() == pz.goal
		Art.panel(self, Rect2(mid - w2 / 2, 30, w2, 78), Color("cfe0b4") if ok else Color("fbf3e0"), 28, 6)
		Art.text(self, s, Vector2(mid, 68), sz, Art.INK)

func draw_balance() -> void:
	draw_boss(size.x * 0.09)
	if not boss: fan(size.x * 0.08)
	Art.shadow(self, Vector2(pivot.x, ground + 4), 230)
	draw_texture_rect(Art.pic("post"), Rect2(pivot.x - 95, pivot.y - 42, 190, ground - pivot.y + 50), false)
	for s in 2:
		var top := pivot + Vector2(cos(tilt), sin(tilt)) * arm * (-1 if s == 0 else 1)
		for q in [-1, 1]: draw_line(top, pans[s].position + Vector2(q * 126, 0), Art.INK, 5, true)
	for b in blocks:
		if b.state == "out" and b.body == null:
			var p := balloon_at(b)
			draw_line(p + Vector2(0, 50), pan_at(1) + Vector2(signf(p.x - pan_at(1).x) * 134, 6), Color.WHITE, 4, true)
			token(b, p, b.sway * 0.4, 84.0)
	for b in blocks: if b.body: token(b, b.body.position, b.body.rotation)
	for s in 2: draw_texture_rect(Art.pic("pan"), Rect2(pans[s].position + Vector2(-145, -8), Vector2(290, 74)), false)
	draw_set_transform(pivot, tilt)
	draw_texture_rect(Art.pic("beam"), Rect2(-arm - 22, -30, arm * 2 + 44, 60), false)
	draw_set_transform(Vector2.ZERO)
	var l := weigh(0)
	var w := weigh(1)
	draw_colored_polygon(Art.snipped(pivot + Vector2(2, 5), 45, 18), Color(0.13, 0.09, 0.12, 0.3))
	draw_colored_polygon(Art.snipped(pivot, 45, 18), Color("cfe0b4") if l == w else Art.CREAM)
	Art.text(self, "=" if l == w else (">" if l > w else "<"), pivot, 56, Art.INK)

func draw_stack() -> void:
	draw_boss(size.x * 0.13)
	if not boss: fan(size.x * 0.14)
	var x := base.x - 130
	var top: float = base.y - pz.goal * unit
	var every: int = pz.step
	Art.panel(self, Rect2(x - 46, top - 26, 56, pz.goal * unit + 46), Color("f0cf8a"), 12, 5)
	for i in range(0, int(pz.goal) + 1, every):
		var y := base.y - i * unit
		var big: bool = i % (every * 5) == 0 or i == pz.goal
		draw_line(Vector2(x + 8 - (24 if big else 14), y), Vector2(x + 8, y), Art.INK, 4 if big else 2.5)
		if big and (i == pz.goal or pz.goal - i > every * 1.5): Art.text(self, str(i), Vector2(x - 28, y), 19, Art.INK)
	draw_dashed_line(Vector2(x, top), Vector2(base.x + 150, top), Color("c4472d"), 6, 16)
	draw_line(Vector2(base.x + 150, base.y + 20), Vector2(base.x + 150, top - 62), Art.INK, 8, true)
	var wave := 0.0 if Art.calm() else sin(t * 4) * 6
	draw_colored_polygon(PackedVector2Array([Vector2(base.x + 152, top - 62), Vector2(base.x + 244, top - 40 + wave), Vector2(base.x + 152, top)]), Color("c4472d"))
	Art.text(self, str(pz.goal), Vector2(base.x + 180, top - 32), 32, Color.WHITE, 8)
	Art.shadow(self, Vector2(base.x, ground + 5), 240)
	draw_texture_rect(Art.pic("box"), Rect2(base.x - 92, base.y - 3, 184, 30), false, Color("b98147"))
	for b in blocks:
		if not b.body: continue
		var h: float = b.n * unit
		draw_set_transform(b.body.position, b.body.rotation)
		var c := Color(["2a7f7a", "d9692a", "4a4e8a", "b0476a", "4e7f4b", "8a5a3a", "2f5d8a", "c4472d", "d99a2b"][b.n / pz.step % 9])
		Art.panel(self, Rect2(-66, -h / 2, 132, h), c, int(minf(12, h / 3)), 4)
		for k in range(1, b.n / pz.step): draw_line(Vector2(-62, h / 2 - k * unit * pz.step), Vector2(-44, h / 2 - k * unit * pz.step), Color(Art.CREAM, 0.7), 2.5)
		Art.text(self, str(b.n), Vector2(0, 0), int(clampf(h * 0.8, 17, 46)), Color.WHITE, 8)
		if b.lock: for q in [-52, 52]: draw_circle(Vector2(q, 0), 4, Art.CREAM, true, -1, true)
		draw_set_transform(Vector2.ZERO)

func draw_launch() -> void:
	draw_boss(size.x * 0.32)
	if wall.size.x > 0:
		for k in 3: draw_texture_rect(Art.pic("box"), Rect2(wall.position + Vector2(-5, k * 63 - 3), Vector2(64, 68)), false, Color("b98147"))
	Art.shadow(self, Vector2(tank.get_center().x, ground + 5), 330)
	if pz.high: draw_texture_rect(Art.pic("box"), Rect2(tank.position.x + 2, tank.end.y - 4, 226, 142), false, Color("b98147"))
	draw_rect(tank, Color(0.98, 0.95, 0.88, 0.4))
	for b in blocks: if b.body: token(b, b.body.position, 0.0, BALL * 2)
	for r in [Rect2(tank.position.x - 14, tank.position.y, 14, 190), Rect2(tank.end.x, tank.position.y - 60, 14, 250), Rect2(tank.position.x - 14, tank.end.y - 12, 258, 14)]: Art.panel(self, r, Color("2a7f7a"), 6, 3)
	var tag := Rect2(tank.get_center().x - 74, tank.end.y + 4, 148, 46)
	Art.panel(self, tag, Color("cfe0b4") if total() == pz.goal else Color("fbf3e0"), 18, 5)
	Art.text(self, "%d of %d" % [total(), pz.goal], tag.get_center(), 32, Art.INK)
	if state == "play":
		var pts := path(aim)
		for i in range(2, pts.size(), 4):
			draw_circle(pts[i] + Vector2(1, 3), 8, Color(0.13, 0.09, 0.12, 0.3), true, -1, true)
			draw_circle(pts[i], 7.5, Color("e9b23b") if lands(aim) else Art.CREAM, true, -1, true)
		if pts.size() > 0 and on_beast(pts[pts.size() - 1]): Art.star(self, pts[pts.size() - 1], 24)
		if pts.size() > 0 and lands(aim): draw_arc(pts[pts.size() - 1], 20, 0, TAU, 24, Color("c4472d"), 6, true)
	Art.shadow(self, Vector2(gun.x, ground + 5), 220)
	var dir := speed_for(aim).angle()
	draw_set_transform(gun - Vector2.from_angle(dir) * kick * 20, dir)
	draw_texture_rect(Art.pic("barrel"), Rect2(-54, -52, 190, 104), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(Art.pic("wheel"), Rect2(gun.x - 50, ground - 92, 96, 96), false)
	var b2 := loaded()
	if not b2.is_empty(): token(b2, b2.pos + Vector2(-4, -84), 0.0, 64.0)
	else: Art.text(self, "?", gun + Vector2(-4, -84), 56, Color.WHITE, 14)
