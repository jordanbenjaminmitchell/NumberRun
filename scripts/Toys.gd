class_name Toys
extends Node2D
## The physics playground around the runner. Blocks burst into balls, coins roll, toys get kicked,
## and everything bounces off the ground, the blocks and each other. The math never depends on it.
## Here x runs along the track and y = 0 is the ground.
const FEEL := { # gravity, bounce, how fast things slow down in the air
	meadow = [1.5, 0.5, 0.1], ocean = [0.55, 0.35, 1.6], candy = [1.4, 0.72, 0.1],
	farm = [1.5, 0.45, 0.1], space = [0.45, 0.6, 0.0], town = [1.6, 0.4, 0.1], snow = [1.4, 0.2, 0.3]}
const PROPS := {
	meadow = ["ball", ["c4472d", "e9b23b", "2f6f8f"]], ocean = ["ball", ["e8684a", "efd9a4", "57a69a"]], candy = ["ball", ["b0476a", "2a7f7a", "e9b23b", "e07a2f"]], farm = ["ball", ["e07a2f", "d9a441"]],
	space = ["ball", ["c9c2ae", "8d8a96"]], town = ["box", ["d9b48a", "c99f6f"]], snow = ["ball", ["fbf3e0", "e6ece6"]]}
const MOST := 46
var world := "meadow"
var loose: Array = []
var blocks := {}
var runner := AnimatableBody2D.new()
var shape := RectangleShape2D.new()
var stuff := PhysicsMaterial.new()
var where := Vector2.ZERO
var puffs: Array = []
var last_knock := 0.0

func setup(w: String, lane: int) -> void:
	world = w
	top_level = true
	position = Vector2(0, lane * 6000)
	# The engine adds the bounce of both surfaces, so each one gets half
	stuff.bounce = FEEL[world][1] / 2
	stuff.friction = 0.5
	var floor_body := StaticBody2D.new()
	var fs := CollisionShape2D.new()
	fs.shape = WorldBoundaryShape2D.new()
	floor_body.add_child(fs)
	floor_body.physics_material_override = stuff
	floor_body.collision_layer = 1
	add_child(floor_body)
	var rs := CollisionShape2D.new()
	rs.shape = shape
	shape.size = Vector2(90, 180)
	runner.add_child(rs)
	runner.collision_layer = 2
	runner.collision_mask = 0
	add_child(runner)

## A block on the track is solid until it is grabbed.
func add_block(id: int, x: float, s: float) -> void:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(s, s)
	c.shape = r
	b.add_child(c)
	b.position = Vector2(x, -s / 2 - 6)
	b.collision_layer = 1
	b.physics_material_override = stuff
	add_child(b)
	blocks[id] = b

func drop_block(id: int) -> void:
	if blocks.has(id):
		blocks[id].queue_free()
		blocks.erase(id)

func clear_blocks() -> void:
	for id in blocks.keys(): drop_block(id)

func body(at: Vector2, v: Vector2, r: float, look: String, c: Color, extra := {}) -> Dictionary:
	if loose.size() >= MOST: remove(0)
	var b := RigidBody2D.new()
	var cs := CollisionShape2D.new()
	var tall: float = extra.get("tall", 1.0)
	if look == "ball" or look == "coin":
		cs.shape = CircleShape2D.new()
		cs.shape.radius = r
	else:
		cs.shape = RectangleShape2D.new()
		cs.shape.size = Vector2(r * 2, r * 2 * tall)
	b.add_child(cs)
	b.mass = maxf(0.2, r * r / 400.0)
	b.physics_material_override = stuff
	b.gravity_scale = FEEL[world][0]
	b.linear_damp = FEEL[world][2]
	b.position = at
	b.linear_velocity = v
	b.angular_velocity = v.x / r * 0.5
	b.collision_layer = 4
	b.collision_mask = 1 | 2 | 4
	add_child(b)
	var o := {b = b, r = r, look = look, c = c, t = 0.0, fly = false, prop = false, kicked = false, tall = tall, v = v}
	o.merge(extra, true)
	loose.append(o)
	return o

func remove(i: int) -> void:
	if loose[i].b: loose[i].b.queue_free()
	loose.remove_at(i)

## A little stack of toys to run through.
func toys_at(x: float, rng: RandomNumberGenerator) -> void:
	var p: Array = PROPS[world]
	var r := 21.0
	for q in [[-1, 0], [1, 0], [0, 1]]:
		body(Vector2(x + q[0] * (r + 1), -r - q[1] * r * 1.85), Vector2.ZERO, r, p[0], Color(p[1][rng.randi() % p[1].size()]), {prop = true})

func puff(at: Vector2, n: int, big := 1.0) -> void:
	if Art.calm(): return
	for i in n:
		var a := PI + PI * (i + 0.5) / n
		puffs.append({p = at, v = Vector2(cos(a) * 150, sin(a) * 60) * big, t = 0.0, r = 26.0 * big})

func tick(d: float, foot: Vector2, w: float, h: float) -> void:
	where = foot
	last_knock += d
	shape.size = Vector2(maxf(40, w * 0.86), h)
	for i in range(loose.size() - 1, -1, -1):
		var o: Dictionary = loose[i]
		o.t += d
		if o.b:
			var b: RigidBody2D = o.b
			# Listen for real hits: a sudden change of speed
			var hit: float = (b.linear_velocity - o.v).length()
			o.v = b.linear_velocity
			if hit > 260 and last_knock > 0.09 and o.t > 0.1:
				last_knock = 0
				Sound.play("coin" if o.look == "coin" else "knock", randf_range(0.8, 1.3))
			if o.prop and not o.kicked and b.position.x - foot.x < w / 2 + 34 and b.position.x > foot.x - w and foot.y > -70:
				o.kicked = true
				b.collision_mask = 1 | 4
				b.sleeping = false
				b.apply_central_impulse(Vector2(randf_range(-60, 330), randf_range(-620, -380)) * b.mass)
				b.angular_velocity = randf_range(-14, 14)
				if last_knock > 0.05: Sound.play("knock", randf_range(0.7, 1.1))
			if b.position.x < foot.x - 1300 or b.position.y > 400: remove(i)
		elif o.fly_t > 0.55: remove(i)
		else: o.fly_t += d
	for i in range(puffs.size() - 1, -1, -1):
		var q: Dictionary = puffs[i]
		q.t += d
		q.p += q.v * d
		q.v *= 1 - d * 3
		if q.t > 0.55: puffs.remove_at(i)

func _physics_process(_d: float) -> void:
	runner.position = where - Vector2(0, shape.size.y / 2)

func paint(ci: CanvasItem, cam: float, g: float, target: Vector2) -> void:
	for q in puffs:
		var r: float = q.r * (0.6 + q.t * 2)
		ci.draw_texture_rect(Art.pic("puff"), Rect2(q.p + Vector2(-cam - r, g - r), Vector2(r, r) * 2), false, Color(1, 1, 1, 0.75 * (1 - q.t / 0.55)))
	for o in loose:
		if o.b:
			var p: Vector2 = o.b.position + Vector2(-cam, g)
			if o.fly and o.t > 0.75:
				o.from = p
				o.turn = o.b.rotation
				o.fly_t = 0.0
				o.b.queue_free()
				o.b = null
				continue
			if p.x < -80 or p.x > ci.size.x + 80: continue
			Art.shadow(ci, Vector2(p.x, g + 5), o.r * 2.6, clampf(1 - (g - p.y) / 320, 0.1, 0.8))
			_one(ci, o, p, o.b.rotation, 1.0)
		else:
			var t: float = clampf(o.fly_t / 0.5, 0, 1)
			var p2: Vector2 = o.from.lerp(target, t * t) - Vector2(0, sin(t * PI) * 60)
			_one(ci, o, p2, o.turn, 1.0 - t * 0.5)

func _one(ci: CanvasItem, o: Dictionary, p: Vector2, turn: float, k: float) -> void:
	var r: float = o.r
	# Round things keep their light on top. Boxes and coins show their spin.
	if o.look == "ball":
		Art.ball(ci, p, r * k, o.c)
		if o.prop: ci.draw_circle(p + Vector2.from_angle(turn) * r * 0.4, r * 0.2, Color(Art.CREAM, 0.9), true, -1, true)
		return
	ci.draw_set_transform(p, turn, Vector2(k, k))
	if o.look == "coin": ci.draw_texture_rect(Art.pic("penny" if o.c == Color("b9683a") else "silver"), Rect2(-r * 1.1, -r * 1.1, r * 2.2, r * 2.2), false)
	elif o.look == "piece": Art.piece(ci, Rect2(-r, -r, r * 2, r * 2), o.plus, true)
	else:
		ci.draw_texture_rect(Art.pic("box"), Rect2(-r * 1.18, -r * 1.18 * o.tall, r * 2.36, r * 2.36 * o.tall), false, o.c)
		if o.tall > 2: for i in range(1, 10): ci.draw_line(Vector2(-r, r * o.tall * (i / 5.0 - 1)), Vector2(r, r * o.tall * (i / 5.0 - 1)), Color(Art.INK, 0.5), 2)
	ci.draw_set_transform(Vector2.ZERO)
