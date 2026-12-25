extends SceneTree
## Photographs every paper vehicle for the Siren City cards. Then tools/vehicles.py cuts them out.
## Run with: godot --rendering-driver opengl3 --script tools/vehicles.gd -- folder
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var toys = load("res://siren/scripts/Toys.gd").new()
	var gm = root.get_node("GameManager")
	var v := SubViewport.new()
	v.size = Vector2i(1080, 800)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -36, 0)
	sun.light_energy = 0.66
	sun.light_color = Color("fff0d2")
	sun.shadow_enabled = true
	v.add_child(sun)
	var cam := Camera3D.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6e4d8")
	env.ambient_light_energy = 0.52
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for t in gm.VEHICLE_CATALOG.keys() + gm.get_boat_vehicles() + ["custom_truck", "safari_jeep", "moon_rover", "space_shuttle"]:
		var p := Node3D.new()
		v.add_child(p)
		toys.truck(p, t, {} if t != "custom_truck" else gm.custom_builder.default_recipe(0))
		p.rotation_degrees.y = -38
		# Frame it: fit whatever it is into the picture
		var box := AABB()
		var first := true
		for m in p.find_children("*", "MeshInstance3D", true, false):
			if m.name == "BlobShadow":
				m.hide()
				continue
			var b: AABB = m.global_transform * m.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		cam.rotation_degrees = Vector3(-26, 0, 0)
		cam.position = box.get_center() + cam.basis.z * 30
		cam.size = 20
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for i in 8:
			var q := cam.basis.inverse() * (box.get_endpoint(i) - cam.position)
			lo = lo.min(Vector2(q.x, q.y))
			hi = hi.max(Vector2(q.x, q.y))
		cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) * 800.0 / 1080.0) * 1.0
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%s.png" % [out, t])
		p.queue_free()
		await process_frame
	quit()
