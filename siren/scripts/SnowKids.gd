extends Node3D
## The crew having a snowball fight on a hill of snow. Drive up, and join them.
const Fam = preload("res://scripts/Fam.gd")
const WHO := [["mako", -2.6, 1.9], ["omi", -1.7, -0.3], ["lizzy", 2.6, 1.8], ["opi", 1.6, -0.4]]
const NEAR := 7.6
var kids: Array = []       # {pic, hop}
var balls: Array = []      # {node, from, to, t}
var next := 0.6
var clock := 0.0
var asked := 0.0
var game

func setup(g, at: Vector3) -> void:
	game = g
	position = Vector3(at.x, g.zones.get_ground_height(at.x, at.z), at.z)
	# Paper snow, in three layers, with a few heaps
	for q in [[4.3, 0.05, "c4d8e6"], [3.9, 0.1, "d6e4ee"], [2.6, 0.17, "e6eff5"]]: slab(q[0], q[1], q[2])
	for q in [[-3.7, -1.9, 0.9], [3.8, -1.7, 1.0], [0.1, -2.9, 1.15], [-0.7, -2.7, 0.8], [0.9, -2.8, 0.75]]: heap(q[0], q[1], q[2])
	for q in WHO:
		var tx := Fam.rider(q[0])
		g.toys.add_shadow(self, 1.9, 1.9)
		get_child(-1).position += Vector3(q[1], 0.16, q[2])
		var p := card(tx, 3.1)
		p.position = Vector3(q[1], 0.12, q[2])
		p.offset = Vector2(0, tx.get_height() * 0.485)
		add_child(p)
		kids.append({pic = p, hop = 0.0, home = p.position})
	for i in 3:
		var b := card(load("res://art/k_snowball.png"), 0.62)
		b.hide()
		add_child(b)
		balls.append({node = b, from = 0, to = 0, t = -1.0})

func card(tx: Texture2D, tall: float) -> Sprite3D:
	var p := Sprite3D.new()
	p.texture = tx
	p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	p.pixel_size = tall / tx.get_height()
	p.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return p

func paper(c: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 1.0
	return m

func slab(r: float, y: float, c: String) -> void:
	var m := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = r
	d.bottom_radius = r
	d.height = 0.08
	d.radial_segments = 18
	d.rings = 1
	m.mesh = d
	m.position.y = y
	m.scale.z = 0.86
	m.material_override = paper(c)
	add_child(m)

func heap(x: float, z: float, r: float) -> void:
	var m := MeshInstance3D.new()
	var d := SphereMesh.new()
	d.radius = r
	d.height = r * 1.5
	d.radial_segments = 10
	d.rings = 5
	m.mesh = d
	m.position = Vector3(x, 0.15, z)
	m.material_override = paper("f4f9fb")
	add_child(m)

func away(car) -> float: return Vector2(car.position.x - position.x, car.position.z - position.z).length()

func tick(dt: float, car) -> void:
	var d := away(car)
	visible = d < 40
	asked = maxf(0, asked - dt)
	if not visible: return
	clock += dt
	next -= dt
	if next < 0:
		next = randf_range(0.5, 1.1)
		for b in balls: if b.t < 0:
			b.from = randi() % 4
			b.to = (b.from + 2 + randi() % 2 * (1 if b.from % 2 == 0 else -1)) % 4 if b.from < 2 else randi() % 2
			b.t = 0.0
			b.node.show()
			kids[b.from].hop = 0.5
			break
	for b in balls: if b.t >= 0:
		b.t += dt * 1.5
		var a: Vector3 = kids[b.from].home + Vector3(0, 2.4, 0)
		var z: Vector3 = kids[b.to].home + Vector3(0, 1.6, 0.3)
		b.node.position = a.lerp(z, b.t) + Vector3(0, 6.0 * b.t * (1 - b.t), 0)
		if b.t >= 1:
			b.t = -1.0
			b.node.hide()
			kids[b.to].hop = 0.8
			if d < 24: game.toybox.spawn_splash(to_global(z), "ffffff", 4)
	for k in kids:
		k.hop = maxf(0, k.hop - dt)
		k.pic.position = k.home + Vector3(0, 0.0 if Art.calm() else absf(sin(k.hop * 9)) * 0.55, 0)
	if d < 11 and asked <= 0 and game.stage == "drive" and not VoiceManager.player.playing and Sound.quiet():
		asked = 45.0
		Sound.say(["sb_join"])
