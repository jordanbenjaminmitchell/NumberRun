extends Node3D
## The city after dark: lamps that light what is under them, windows, headlights, siren beams, and streets that shine after the rain.
## The light is worked out in paper.gdshader from the numbers sent here, so forty lamps cost the phone no more than one.
const WET: Shader = preload("res://siren/shaders/wet.gdshader")
const MAP := 512          # the lamp map: one picture of the whole town from above
const SIDE := 190.0
const EDGE := 50.0
var game
var car
var night := 0.0          # 0 by day, 1 when it is dark; it slides from one to the other
var wet := 0.0
var turn := 0.0
var lamp_map: ImageTexture
var puddles: ShaderMaterial
var roads: Array = []     # the road materials the water lies on
var laid := false
var halos: MultiMeshInstance3D
var flares: MultiMeshInstance3D
var mirror := true        # turned off by itself on a phone that can not keep up
var slow := 0.0

func setup(g) -> void:
	game = g
	car = g.car
	process_priority = 5
	bake()
	puddles = ShaderMaterial.new()
	puddles.shader = WET
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.016
	n.fractal_octaves = 3
	var pic := n.get_seamless_image(256, 256)
	pic.generate_mipmaps()
	puddles.set_shader_parameter("noise", ImageTexture.create_from_image(pic))
	halos = glows(game.streetscape._night_lamp_bulbs.map(func(t): return [t.origin, 2.5, Color("ffc862")]))
	flares = glows([])
	flares.multimesh.instance_count = 24
	flares.multimesh.visible_instance_count = 0
	flares.custom_aabb = AABB(Vector3(-400, -20, -500), Vector3(800, 80, 800))
	send()

## One soft light for every lamp and porch, painted on a map that the whole town reads.
func bake() -> void:
	var rows := PackedFloat32Array()
	rows.resize(MAP * MAP * 3)
	var k := MAP / SIDE
	var spots: Array = []
	for t in game.streetscape._night_lamp_bulbs: spots.append([t.origin, 6.6, Vector3(1.0, 0.66, 0.36)])
	for p in game.district.porches: spots.append([p, 3.4, Vector3(0.55, 0.32, 0.15)])
	for s in spots:
		var c := Vector2(s[0].x + EDGE, s[0].z + EDGE) * k
		var r: float = s[1] * k
		for y in range(maxi(0, int(c.y - r)), mini(MAP - 1, int(c.y + r) + 1) + 1):
			for x in range(maxi(0, int(c.x - r)), mini(MAP - 1, int(c.x + r) + 1) + 1):
				var f := 1.0 - Vector2(x + 0.5, y + 0.5).distance_to(c) / r
				if f <= 0.0: continue
				f = f * f * (3.0 - 2.0 * f)
				var i := (y * MAP + x) * 3
				rows[i] += s[2].x * f
				rows[i + 1] += s[2].y * f
				rows[i + 2] += s[2].z * f
	var bytes := PackedByteArray()
	bytes.resize(MAP * MAP * 3)
	for i in rows.size(): if rows[i] > 0.0: bytes[i] = mini(255, int(rows[i] * 190.0))
	lamp_map = ImageTexture.create_from_image(Image.create_from_data(MAP, MAP, false, Image.FORMAT_RGB8, bytes))
	RenderingServer.global_shader_parameter_set("fam_lamps", lamp_map)

## Soft balls of light that always face the camera.
func glows(list: Array) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.albedo_texture = game.toys.get_soft_circle_tex()
	q.material = m
	mm.mesh = q
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * list[i][1]), list[i][0]))
		mm.set_instance_color(i, Color(list[i][2], 0.55))
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	add_child(node)
	return node

func dark() -> bool:
	return game.district.dark and town_time()
## Not on the Moon, which has its own sky, and not in the bright car wash.
func town_time() -> bool:
	return not game.moon_world.visible and not game.stage in ["wash", "snow"]
func raining() -> bool:
	return game.weather == 1 and not game.zones.auto_cycle and town_time()

func _process(dt: float) -> void:
	if game == null: return
	var to := 1.0 if dark() else 0.0
	night = move_toward(night, to, dt * 1.4) if town_time() else 0.0
	wet = move_toward(wet, 1.0 if dark() or raining() else 0.0, dt * 1.1) if town_time() else 0.0
	send()
	watch(dt)

func send() -> void:
	var set_to := RenderingServer.global_shader_parameter_set
	set_to.call("fam_night", night)
	halos.visible = night > 0.01 and game.town.visible
	flares.visible = night > 0.01
	lay(wet > 0.01)
	if wet > 0.01:
		puddles.set_shader_parameter("amount", wet)
		puddles.set_shader_parameter("rain", 1.0 if raining() and not Art.calm() else 0.0)
		puddles.set_shader_parameter("sky", Color("1b2140").lerp(Color("8fa6ad"), 1.0 - night))
		puddles.set_shader_parameter("mirror", mirror)
		puddles.set_shader_parameter("plain", lerpf(0.34, 0.5, night))
	car.headlights.light_energy = lerpf(4.2, 0.0, night)
	car.light_left.light_energy = lerpf(4.0, 0.9, night)
	car.light_right.light_energy = lerpf(4.0, 0.9, night)
	if night <= 0.0: return
	var x: Transform3D = car.get_global_transform_interpolated() if car.is_inside_tree() else car.transform
	var at := x.origin + Vector3.UP * (5.8 if car.flight and not car.landed else 0.0)
	var way := Vector2(x.basis.z.x, x.basis.z.z).normalized()
	var on := 1.0 if car.visible and car.is_visible_in_tree() else 0.0
	set_to.call("fam_head", Vector4(at.x, at.y, at.z, on))
	set_to.call("fam_dir", Vector4(way.x, 0, way.y, 1.0 if car.flight else 0.0))
	# The beams go round slowly enough that nothing on the screen ever flickers
	turn = fposmod(turn + get_process_delta_time() * TAU * (0.35 if Art.calm() else 0.8), TAU)
	set_to.call("fam_siren", Vector4(turn, 0, 0, (0.55 if Art.calm() else 1.0) * on if car.siren_active else 0.0))
	var a: Color = car.light_left.light_color.srgb_to_linear()
	var b: Color = car.light_right.light_color.srgb_to_linear()
	set_to.call("fam_beam_a", Vector4(a.r, a.g, a.b, 1))
	set_to.call("fam_beam_b", Vector4(b.r, b.g, b.b, 1))
	shine(x, on)

## The lamps on the cars themselves: white in front, red behind.
func shine(x: Transform3D, on: float) -> void:
	var list: Array = []
	if on > 0.0 and not car.flight:
		lamps(list, x, 1.0)
	if game.town.visible:
		for t in game.district.traffic: if is_instance_valid(t[0]): lamps(list, t[0].get_global_transform_interpolated(), 0.8)
		if is_instance_valid(game.buddy): lamps(list, game.buddy.get_global_transform_interpolated(), 0.9)
	var mm := flares.multimesh
	mm.visible_instance_count = mini(list.size(), mm.instance_count)
	for i in mm.visible_instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * list[i][1]), list[i][0]))
		mm.set_instance_color(i, list[i][2])

func lamps(list: Array, x: Transform3D, k: float) -> void:
	for s in [-0.62, 0.62]:
		list.append([x * Vector3(s, 0.85, 2.25), 1.5 * k, Color(1.0, 0.86, 0.55, 0.8)])
		list.append([x * Vector3(s, 0.85, -2.25), 1.0 * k, Color(1.0, 0.12, 0.08, 0.8)])

func lay(on: bool) -> void:
	if on == laid: return
	laid = on
	for m in roads: m.next_pass = puddles if on else null

## The mirror costs the most. If the picture is not smooth with it, the water stays and only the mirror goes.
func watch(dt: float) -> void:
	if not mirror or wet < 1.0 or dt <= 0.0:
		return
	slow = lerpf(slow, 1.0 if Engine.get_frames_per_second() < 40.0 else 0.0, minf(1.0, dt * 0.4))
	if slow > 0.8: mirror = false

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("fam_night", 0.0)
