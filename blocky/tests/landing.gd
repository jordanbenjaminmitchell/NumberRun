extends SceneTree

var checked := 0
var failures := 0

func check(ok: bool, label: String):
	checked += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize():
	call_deferred("exercise")

func exercise():
	var m = load("res://blocky/scenes/Main.tscn").instantiate()
	root.add_child(m)
	m.start_run(0,0)
	m.board_origin = Vector2(55,220)
	m.tray_y_pos = 780
	m.tray_rects.append(Rect2(32,780,130,130))
	var home := Vector2(90,842)
	var dot := [{"x":0,"y":0,"c":1,"s":-1,"h":0}]
	for geo in BoardGeo.get_all():
		m.g["board"] = geo.id
		m.g["b"] = []
		m.g["b"].resize(geo.size*geo.size)
		m.board_cell = 400.0/geo.size
		m.g["tray"] = [dot,null,null]
		for touch in [true,false]:
			m.touch_drag = touch
			m._on_pointer_down(home)
			for i in geo.active:
				var cell := Vector2i(geo.gx(i),geo.gy(i))
				var target: Vector2 = m.board_origin + (Vector2(cell)+Vector2(0.5,0.5))*m.board_cell
				if touch:
					target.y += 40+m.board_cell*0.5
				m._on_pointer_move(target)
				check(m.hover_valid and m.hover_grid == cell, "Missed cell %s on board %d" % [cell,geo.id])
			m._on_pointer_move(home)
			m._on_pointer_up(home)
	m.run["force_board"] = 0
	m._start_stage()
	m.g["target"] = 1000000
	m.g["b"].fill(null)
	m.board_cell = 40
	m.board_inner_rect = Rect2(m.board_origin,Vector2(400,400))
	m.board_rect = m.board_inner_rect
	m.touch_drag = true
	var tall := dot.duplicate(true)
	for j in range(1,5):
		tall.append({"x":0,"y":j,"h":0,"c":1,"s":-1})
	m.g["tray"] = [tall,dot,dot]
	m._on_pointer_down(home)
	var pos: Vector2 = m.board_origin+Vector2(180,440)
	m._on_pointer_move(pos)
	check(m.hover_valid and m.hover_grid == Vector2i(4,5),"Five-cell piece reaches bottom row")
	m._on_pointer_move(pos+Vector2(22,0))
	check(m.hover_grid == Vector2i(4,5),"Boundary jitter")
	m._on_pointer_move(pos+Vector2(26,0))
	check(m.hover_grid == Vector2i(5,5),"Deliberate shift")
	m._on_pointer_up(pos+Vector2(26,0))
	for j in range(5,10):
		check(m.g["b"][j*10+5] != null,"Landing matches preview")
	m.g["tray"] = [dot,dot,dot]
	m._on_pointer_down(home)
	m._on_pointer_move(pos+Vector2(40,0))
	check(not m.hover_valid,"Blocked cell")
	var moves := int(m.g["moves"])
	m._on_pointer_up(pos+Vector2(40,0))
	check(int(m.g["moves"]) == moves and m.g["tray"][0]!=null,"Blocked drop consumes nothing")
	m.touch_drag = false
	m._on_pointer_down(home)
	m._on_pointer_move(m.board_origin+Vector2(20,20))
	check(m.hover_grid == Vector2i.ZERO,"Mouse follows cursor")
	m._on_pointer_up(m.board_origin+Vector2(140,20))
	check(m.g["b"][3] != null,"Fast release position")
	# Exercise the real Camera3D projection in a headless viewport.
	var d: Diorama3D = m.diorama3d
	d.viewport = SubViewport.new()
	d.add_child(d.viewport)
	d.size = Vector2(376,376)
	d.position = m.board_origin
	d.cam = Camera3D.new()
	d.viewport.add_child(d.cam)
	d.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	d.cam.look_at_from_position(Vector3(0,Diorama3D.CAM_Y,Diorama3D.CAM_Z),Vector3(0,0,0.08),Vector3.UP)
	d.board_root = Node3D.new()
	d.viewport.add_child(d.board_root)
	d.board_root.scale.z = Diorama3D._z_scale()
	d.visible = true
	m.dragging_slot = 0
	m.g["tray"] = [dot,null,null]
	for geo in BoardGeo.get_all():
		m.g["board"] = geo.id
		m.g["b"] = []
		m.g["b"].resize(geo.size*geo.size)
		m.board_cell = 376.0/geo.size
		d.cam.size = geo.size + 0.44
		for i in geo.active:
			var cell := Vector2i(geo.gx(i),geo.gy(i))
			var aim := d.project_floor_rect(cell.x,cell.y,geo.size).get_center()
			for use_touch in [false,true]:
				m.touch_drag = use_touch
				var lift: Vector2 = -m._drag_center(Vector2.ZERO,dot)
				m._update_hover(aim+lift)
				check(m.hover_valid and m.hover_grid == cell, "Projection mismatch on %d" % geo.id)
	print("Landing checks: ",checked," failures: ",failures)
	quit(int(failures>0))
