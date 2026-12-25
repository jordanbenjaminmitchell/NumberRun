extends CPUParticles3D
## Whatever the player picked in the shop comes out behind the truck: stars, donuts, bubbles.
const Fam = preload("res://scripts/Fam.gd")
var car
var kind := ""

func setup(c) -> void:
	car = c
	emitting = false
	amount = 16
	lifetime = 1.3
	local_coords = false
	direction = Vector3(0, 1, 0)
	spread = 28
	gravity = Vector3(0, 0.7, 0)
	initial_velocity_min = 0.8
	initial_velocity_max = 1.8
	angular_velocity_min = -60
	angular_velocity_max = 60
	scale_amount_min = 0.7
	scale_amount_max = 1.2
	var c2 := Curve.new()
	for p in [Vector2(0, 0.3), Vector2(0.2, 1.0), Vector2(0.75, 1.0), Vector2(1, 0)]: c2.add_point(p)
	scale_amount_curve = c2
	var q := QuadMesh.new()
	q.size = Vector2(0.85, 0.85)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	mesh = q
	dress()

func dress() -> void:
	kind = Save.wearing("puff")
	if kind != "": (mesh as QuadMesh).material.albedo_texture = Fam.puff(kind)

func _process(_d: float) -> void:
	var on: bool = kind != "" and is_instance_valid(car) and car.visible and car.enabled and car.velocity.length() > 2.0
	if on: global_position = car.global_position + car.global_transform.basis * Vector3(0, 0.9 + car.model.position.y, -2.3)
	if emitting != on: emitting = on
