class_name Diorama3D
extends SubViewportContainer

## True Godot 4.3 3D Tabletop Diorama Renderer (Node3D + Orthographic Camera3D + DirectionalLight3D).
## Engineered for PIXEL-EXACT 1:1 alignment between every 3D wooden cube's top face and its
## hand-drawn pencil grid square:
##  1. `board_root.scale.z = 1.0 / cos(pitch)` compensates orthographic foreshortening so every
##     pencil grid cell and every cube top face renders as a true 1:1 geometric square.
##  2. Each 3D cube is offset in local +Z by `CUBE_H * (CAM_Z / CAM_Y) / z_scale` so the cube's
##     top face projects directly onto its exact [gx..gx+1] x [gy..gy+1] pencil grid cell with
##     ZERO vertical or horizontal drift, while its chunky 3D shaded front wall hangs below!

var viewport: SubViewport = null
var world_root: Node3D = null
var cam: Camera3D = null
var key_light: DirectionalLight3D = null
var fill_light: DirectionalLight3D = null
var board_root: Node3D = null
var blocks_root: Node3D = null
var outer_mat_inst: MeshInstance3D = null
var floor_mesh_inst: MeshInstance3D = null
var wall_meshes: Array[MeshInstance3D] = []
var block_pool: Array[MeshInstance3D] = []

var _wood_mats: Array[StandardMaterial3D] = []
var _wood_ghost_mats: Array[StandardMaterial3D] = []
var _ice_wood_mats: Array[StandardMaterial3D] = []
var _fire_wood_mats: Array[StandardMaterial3D] = []
var _dim_wood_mats: Array[StandardMaterial3D] = []
var _ice_shell_mat: StandardMaterial3D = null
var _ice_shell_mesh: ArrayMesh = null
var _outer_kraft_mat: StandardMaterial3D = null
var _floor_mat: StandardMaterial3D = null
var _wall_mat: StandardMaterial3D = null
var _cube_mesh: ArrayMesh = null
var _wedge_meshes: Dictionary = {} # half_mode 1..4 -> ArrayMesh

var _last_board_id: int = -1
var _last_board_size: int = -1
var _grid_tex: Texture2D = null
var _plain_kraft_tex: Texture2D = null

# Calibrated top-down 2.5D tabletop camera (~17.5 deg pitch) revealing chunky ~18% painted 3D front walls!
const CAM_Y := 16.0
const CAM_Z := 5.05
const CUBE_H := 0.58
const CUBE_GAP := 0.986

static func _z_scale() -> float:
	var cos_p := CAM_Y / sqrt(CAM_Y * CAM_Y + CAM_Z * CAM_Z)
	return 1.0 / cos_p

## Local-Z compensation so the TOP FACE (y = CUBE_H) projects pixel-for-pixel onto the floor pencil cell!
static func _cube_z_comp() -> float:
	return (CUBE_H * (CAM_Z / CAM_Y)) / _z_scale()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	if DisplayServer.get_name() == "headless":
		visible = false
		return

	viewport = SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	# After a crash in here the board is drawn the plain way, in case the phone could not take it
	var easy: bool = Crumbs.careful
	viewport.msaa_3d = Viewport.MSAA_DISABLED if easy else Viewport.MSAA_2X
	add_child(viewport)

	world_root = Node3D.new()
	viewport.add_child(world_root)

	# Calibrated neutral-warm tabletop ambient so kraft floor matches board_box_tray.png (#C8A67C)
	# and painted wooden blocks match the vibrant matte wood on the coasters below!
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f2e4ce")
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env_node.environment = env
	world_root.add_child(env_node)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 10.4
	cam.near = 0.5
	cam.far = 42.0
	cam.look_at_from_position(Vector3(0.0, CAM_Y, CAM_Z), Vector3.ZERO, Vector3.UP)
	world_root.add_child(cam)

	# Primary tabletop lamp from top-left-back casting soft shadows down-right & shading front +Z walls!
	key_light = DirectionalLight3D.new()
	key_light.light_color = Color("#fff5e6")
	key_light.light_energy = 0.54
	key_light.shadow_enabled = not easy
	if easy: key_light.light_energy = 1.25     # without shadows the light is added up another way and looks darker
	key_light.shadow_blur = 2.6
	key_light.shadow_bias = 0.020
	key_light.shadow_normal_bias = 0.032
	key_light.directional_shadow_max_distance = 32.0
	key_light.rotation_degrees = Vector3(-56.0, -142.0, 0.0)
	world_root.add_child(key_light)

	# Gentle warm rim bounce so front +Z shaded wooden walls stay rich and readable
	fill_light = DirectionalLight3D.new()
	fill_light.light_color = Color("#ffe5c4")
	fill_light.light_energy = 0.14
	fill_light.shadow_enabled = false
	fill_light.rotation_degrees = Vector3(-22.0, 22.0, 0.0)
	world_root.add_child(fill_light)

	# Foreshortening-compensated board root so every cell & cube top face renders as an exact 1:1 square!
	board_root = Node3D.new()
	board_root.scale = Vector3(1.0, 1.0, _z_scale())
	world_root.add_child(board_root)

	blocks_root = Node3D.new()
	board_root.add_child(blocks_root)

	_init_materials_and_meshes()

func _init_materials_and_meshes() -> void:
	CraftTextures.ensure_loaded()
	_wood_mats.clear()
	_wood_ghost_mats.clear()
	_ice_wood_mats.clear()
	_fire_wood_mats.clear()
	_dim_wood_mats.clear()
	for c in range(4):
		var m := StandardMaterial3D.new()
		m.albedo_texture = CraftTextures.get_wood_swatch(c)
		m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		m.roughness = 0.90
		m.metallic = 0.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_wood_mats.append(m)

		var gm := StandardMaterial3D.new()
		gm.albedo_texture = CraftTextures.get_wood_swatch(c)
		gm.albedo_color = Color(1.0, 1.0, 1.0, 0.52)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.roughness = 0.90
		_wood_ghost_mats.append(gm)

		# Frosted interior wood tint for frozen cubes
		var im := StandardMaterial3D.new()
		im.albedo_texture = CraftTextures.get_wood_swatch(c)
		im.albedo_color = Color(0.76, 0.90, 1.0, 1.0)
		im.roughness = 0.35
		im.emission_enabled = true
		im.emission = Color(0.28, 0.58, 0.82)
		im.emission_energy_multiplier = 0.22
		im.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_ice_wood_mats.append(im)

		# Warm ember-glowing charred wood tint for burning/fire cubes
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = CraftTextures.get_wood_swatch(c)
		fm.albedo_color = Color(1.0, 0.82, 0.62, 1.0)
		fm.roughness = 0.78
		fm.emission_enabled = true
		fm.emission = Color(0.95, 0.36, 0.08)
		fm.emission_energy_multiplier = 0.38
		fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_fire_wood_mats.append(fm)

		# Cool indigo lunar-shadow tint for Cardboard Moon dimmed color
		var dm := StandardMaterial3D.new()
		dm.albedo_texture = CraftTextures.get_wood_swatch(c)
		dm.albedo_color = Color(0.46, 0.48, 0.62, 1.0)
		dm.roughness = 0.95
		dm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_dim_wood_mats.append(dm)

	# Translucent 3D glacial ice-cube shell encasing frozen wooden blocks!
	_ice_shell_mat = StandardMaterial3D.new()
	_ice_shell_mat.albedo_color = Color(0.74, 0.93, 1.0, 0.42)
	_ice_shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_shell_mat.roughness = 0.14
	_ice_shell_mat.metallic = 0.06
	_ice_shell_mat.emission_enabled = true
	_ice_shell_mat.emission = Color(0.55, 0.85, 1.0)
	_ice_shell_mat.emission_energy_multiplier = 0.18
	_ice_shell_mesh = _build_beveled_cube(CUBE_GAP * 1.045, CUBE_H * 1.08, CUBE_GAP * 1.045, 0.085)

	_plain_kraft_tex = CraftTextures.baked("plain_kraft", _make_plain_kraft_texture)
	_outer_kraft_mat = StandardMaterial3D.new()
	_outer_kraft_mat.albedo_texture = _plain_kraft_tex
	_outer_kraft_mat.roughness = 0.96
	_outer_kraft_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)

	_wall_mat = StandardMaterial3D.new()
	_wall_mat.albedo_texture = _plain_kraft_tex
	_wall_mat.roughness = 0.96

	_cube_mesh = _build_beveled_cube(CUBE_GAP, CUBE_H, CUBE_GAP, 0.058)
	for hm in range(1, 5):
		_wedge_meshes[hm] = _build_wedge_mesh(CUBE_GAP, CUBE_H, hm)

## Builds a clean chamfered wooden cube mesh with verified outward-pointing normals (Godot CW front-face).
static func _build_beveled_cube(w: float, h: float, d: float, bev: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hd := d * 0.5
	var b := minf(bev, minf(hw * 0.25, h * 0.25))

	var add_quad := func(a: Vector3, p2: Vector3, p3: Vector3, p4: Vector3, uv_scale: Vector2 = Vector2.ONE) -> void:
		var n := (p3 - a).cross(p2 - a).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_uv(Vector2(uv_scale.x, 0)); st.add_vertex(p2)
		st.set_uv(Vector2(uv_scale.x, uv_scale.y)); st.add_vertex(p3)
		st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_uv(Vector2(uv_scale.x, uv_scale.y)); st.add_vertex(p3)
		st.set_uv(Vector2(0, uv_scale.y)); st.add_vertex(p4)

	var t_tl := Vector3(-hw + b, h, -hd + b)
	var t_tr := Vector3( hw - b, h, -hd + b)
	var t_br := Vector3( hw - b, h,  hd - b)
	var t_bl := Vector3(-hw + b, h,  hd - b)
	add_quad.call(t_tl, t_tr, t_br, t_bl)

	var r_tl := Vector3(-hw, h - b, -hd)
	var r_tr := Vector3( hw, h - b, -hd)
	var r_br := Vector3( hw, h - b,  hd)
	var r_bl := Vector3(-hw, h - b,  hd)

	var b_tl := Vector3(-hw, 0.0, -hd)
	var b_tr := Vector3( hw, 0.0, -hd)
	var b_br := Vector3( hw, 0.0,  hd)
	var b_bl := Vector3(-hw, 0.0,  hd)

	add_quad.call(r_tl, r_tr, t_tr, t_tl, Vector2(1.0, 0.14))
	add_quad.call(t_bl, t_br, r_br, r_bl, Vector2(1.0, 0.14))
	add_quad.call(r_bl, t_bl, t_tl, r_tl, Vector2(0.14, 1.0))
	add_quad.call(t_tr, r_tr, r_br, t_br, Vector2(0.14, 1.0))

	add_quad.call(r_bl, r_br, b_br, b_bl, Vector2(1.0, 0.45))
	add_quad.call(r_tr, r_tl, b_tl, b_tr, Vector2(1.0, 0.45))
	add_quad.call(r_tl, r_bl, b_bl, b_tl, Vector2(0.14, 0.45))
	add_quad.call(r_br, r_tr, b_tr, b_br, Vector2(0.14, 0.45))

	return st.commit()

static func _build_wedge_mesh(w: float, h: float, half_mode: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var tl := Vector2(-hw, -hw)
	var tr := Vector2( hw, -hw)
	var br := Vector2( hw,  hw)
	var bl := Vector2(-hw,  hw)
	var tri: Array[Vector2] = []
	match half_mode:
		1: tri = [tl, tr, bl]
		2: tri = [tl, tr, br]
		3: tri = [tr, br, bl]
		_: tri = [tl, br, bl]

	var t0 := Vector3(tri[0].x, h, tri[0].y)
	var t1 := Vector3(tri[1].x, h, tri[1].y)
	var t2 := Vector3(tri[2].x, h, tri[2].y)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0, 0)); st.add_vertex(t0)
	st.set_uv(Vector2(1, 0)); st.add_vertex(t1)
	st.set_uv(Vector2(0.5, 1)); st.add_vertex(t2)

	for i in range(3):
		var a2 := tri[i]
		var b2 := tri[(i + 1) % 3]
		var va := Vector3(a2.x, h, a2.y)
		var vb := Vector3(b2.x, h, b2.y)
		var vc := Vector3(b2.x, 0.0, b2.y)
		var vd := Vector3(a2.x, 0.0, a2.y)
		var n := (vc - va).cross(vb - va).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(0, 0)); st.add_vertex(va)
		st.set_uv(Vector2(1, 0)); st.add_vertex(vb)
		st.set_uv(Vector2(1, 0.5)); st.add_vertex(vc)
		st.set_uv(Vector2(0, 0)); st.add_vertex(va)
		st.set_uv(Vector2(1, 0.5)); st.add_vertex(vc)
		st.set_uv(Vector2(0, 0.5)); st.add_vertex(vd)
	return st.commit()

func _make_plain_kraft_texture() -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var base := Color("#9e815e")
	for y in range(sz):
		for x in range(sz):
			var flute := sin(float(x) * 0.42) * 0.022
			var grain := (CraftTextures._hash(x, y, 31) - 0.5) * 0.048
			var speck := -0.058 if CraftTextures._hash(x, y, 71) > 0.985 else 0.0
			var v := flute + grain + speck
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v * 0.90, 0.0, 1.0),
				clampf(base.b + v * 0.78, 0.0, 1.0),
				1.0
			))
	return ImageTexture.create_from_image(img)

## Generates a rich pale tan corrugated kraft floor mapped EXACTLY 1:1 to geo.size x geo.size!
func _make_pencil_grid_texture(geo: BoardGeo) -> ImageTexture:
	var tex_sz := 512
	var img := Image.create(tex_sz, tex_sz, false, Image.FORMAT_RGBA8)
	var base := Color("#9e815e")
	var s := geo.size
	var cell_px := float(tex_sz) / float(s)

	for y in range(tex_sz):
		for x in range(tex_sz):
			var flute := sin(float(x) * 0.42) * 0.022
			var grain := (CraftTextures._hash(x, y, 31) - 0.5) * 0.048
			var speck := -0.058 if CraftTextures._hash(x, y, 71) > 0.985 else 0.0
			var ao := 0.0
			if y < 24:
				ao -= (1.0 - float(y) / 24.0) * 0.13
			if x < 22:
				ao -= (1.0 - float(x) / 22.0) * 0.10
			var v := flute + grain + speck + ao
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v * 0.90, 0.0, 1.0),
				clampf(base.b + v * 0.78, 0.0, 1.0),
				1.0
			))

	for gy in range(s):
		for gx in range(s):
			if geo.mask[gx + s * gy] == 0:
				var x0 := int(float(gx) * cell_px)
				var y0 := int(float(gy) * cell_px)
				var x1 := mini(tex_sz, int(float(gx + 1) * cell_px))
				var y1 := mini(tex_sz, int(float(gy + 1) * cell_px))
				for py in range(y0, y1):
					for px in range(x0, x1):
						var cur := img.get_pixel(px, py)
						img.set_pixel(px, py, cur.darkened(0.28))

	# Crisp hand-drawn graphite pencil grid lines aligned strictly on exact cell edges
	var pencil := Color("#3d2d1e")
	for g_i in range(s + 1):
		var pos_f := clampf(float(g_i) * cell_px, 1.0, float(tex_sz - 2))
		for py in range(1, tex_sz - 1):
			var wob := sin(float(py) * 0.045 + float(g_i) * 2.1) * 0.35
			var px := clampi(int(round(pos_f + wob)), 1, tex_sz - 2)
			var gx_l := mini(s - 1, maxi(0, g_i - 1))
			var gx_r := mini(s - 1, g_i)
			var gy_c := mini(s - 1, int(float(py) / cell_px))
			if geo.mask[gx_l + s * gy_c] == 1 or geo.mask[gx_r + s * gy_c] == 1:
				var alpha := 0.52 + (CraftTextures._hash(px, py, 97) - 0.5) * 0.10
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(pencil, alpha))
				img.set_pixel(px + 1, py, img.get_pixel(px + 1, py).lerp(pencil, alpha * 0.30))
		for px in range(1, tex_sz - 1):
			var wob := cos(float(px) * 0.042 + float(g_i) * 1.7) * 0.35
			var py := clampi(int(round(pos_f + wob)), 1, tex_sz - 2)
			var gy_t := mini(s - 1, maxi(0, g_i - 1))
			var gy_b := mini(s - 1, g_i)
			var gx_c := mini(s - 1, int(float(px) / cell_px))
			if geo.mask[gx_c + s * gy_t] == 1 or geo.mask[gx_c + s * gy_b] == 1:
				var alpha := 0.52 + (CraftTextures._hash(px, py, 103) - 0.5) * 0.10
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(pencil, alpha))
				img.set_pixel(px, py + 1, img.get_pixel(px, py + 1).lerp(pencil, alpha * 0.30))

	return ImageTexture.create_from_image(img)

func _rebuild_board_geometry(geo: BoardGeo) -> void:
	_last_board_id = geo.id
	_last_board_size = geo.size
	if outer_mat_inst != null:
		outer_mat_inst.queue_free()
		outer_mat_inst = null
	if floor_mesh_inst != null:
		floor_mesh_inst.queue_free()
		floor_mesh_inst = null
	for wm in wall_meshes:
		wm.queue_free()
	wall_meshes.clear()

	var span := float(geo.size)
	# Tightly frame the 1:1 square grid with just enough bottom breathing room for the bottom row's 3D front wall!
	cam.size = span + 0.44
	cam.look_at_from_position(Vector3(0.0, CAM_Y, CAM_Z), Vector3(0.0, 0.0, 0.08), Vector3.UP)

	outer_mat_inst = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(span + 3.0, span + 3.0)
	outer_mat_inst.mesh = om
	outer_mat_inst.material_override = _outer_kraft_mat
	outer_mat_inst.position = Vector3(0.0, -0.005, 0.0)
	outer_mat_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board_root.add_child(outer_mat_inst)

	_grid_tex = CraftTextures.baked("grid_%d" % geo.id, _make_pencil_grid_texture.bind(geo))
	_floor_mat = StandardMaterial3D.new()
	_floor_mat.albedo_texture = _grid_tex
	_floor_mat.roughness = 0.96
	_floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	floor_mesh_inst = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(span, span)
	floor_mesh_inst.mesh = pm
	floor_mesh_inst.material_override = _floor_mat
	floor_mesh_inst.position = Vector3(0.0, 0.0, 0.0)
	floor_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board_root.add_child(floor_mesh_inst)

	# Shadow-only outer cardboard box walls casting warm interior top-left wall shadows
	var wall_t := 0.28
	var wall_h := 0.76
	var half := span * 0.5 + 0.22 + wall_t * 0.5
	for spec in [
		[Vector3(span + 0.44 + wall_t * 2.0, wall_h, wall_t), Vector3(0.0, wall_h * 0.5, -half)],
		[Vector3(wall_t, wall_h, span + 0.44 + wall_t * 2.0), Vector3(-half, wall_h * 0.5, 0.0)]
	]:
		var wm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		wm.mesh = bm
		wm.material_override = _wall_mat
		wm.position = spec[1]
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		board_root.add_child(wm)
		wall_meshes.append(wm)

func _ensure_pool_size(needed: int) -> void:
	while block_pool.size() < needed:
		var mi := MeshInstance3D.new()
		mi.visible = false
		blocks_root.add_child(mi)
		block_pool.append(mi)

## Projects a board_root-local 3D point into Main's 2D coordinate space!
func project_local_to_main(local_p: Vector3) -> Vector2:
	if cam == null or viewport == null or board_root == null or size.x < 4.0:
		return position
	var world_p := board_root.to_global(local_p)
	var vp_p := cam.unproject_position(world_p)
	var sx := size.x / maxf(1.0, float(viewport.size.x))
	var sy := size.y / maxf(1.0, float(viewport.size.y))
	return position + Vector2(vp_p.x * sx, vp_p.y * sy)

## Projects a grid cell's exact 1:1 square on screen (matches BOTH the pencil grid cell AND the 3D cube top face!).
func project_floor_rect(gx: int, gy: int, geo_size: int) -> Rect2:
	var half := float(geo_size) * 0.5
	var tl := project_local_to_main(Vector3(float(gx) - half, 0.0, float(gy) - half))
	var br := project_local_to_main(Vector3(float(gx + 1) - half, 0.0, float(gy + 1) - half))
	return Rect2(tl, br - tl)

## Projects a grid cell's 3D wooden cube top-face square into Main's 2D space (1:1 locked to project_floor_rect!).
func project_top_rect(gx: int, gy: int, geo_size: int) -> Rect2:
	var half := float(geo_size) * 0.5
	var zc := _cube_z_comp()
	var tl := project_local_to_main(Vector3(float(gx) - half, CUBE_H, float(gy) - half + zc))
	var br := project_local_to_main(Vector3(float(gx + 1) - half, CUBE_H, float(gy + 1) - half + zc))
	return Rect2(tl, br - tl)

## Projects a grid cell's 3D wooden cube top-face center into Main's 2D coordinate space!
func project_cell_top_center(gx: int, gy: int, geo_size: int) -> Vector2:
	return project_top_rect(gx, gy, geo_size).get_center()

## Exact 2D pixel size of one rendered 1:1 grid cell on screen (used so dragged pieces match placed blocks 1:1!).
func projected_cell_size(geo_size: int) -> float:
	if cam == null or viewport == null or size.x < 4.0:
		return 36.0
	return project_floor_rect(0, 0, geo_size).size.x

## Exact ray-plane intersection from Main's 2D screen coordinates onto the pencil grid plane!
## Because cube top faces project 1:1 onto the exact pencil grid cells, plane_y = 0.0 matches BOTH
## the floor squares AND every placed 3D wooden block's top face identically!
func screen_to_grid_f(main_pos: Vector2, geo_size: int, _plane_y: float = 0.0) -> Vector2:
	if cam == null or viewport == null or board_root == null or size.x < 4.0:
		return Vector2(-10.0, -10.0)
	var local_p := main_pos - position
	var vp_p := Vector2(
		local_p.x * float(viewport.size.x) / size.x,
		local_p.y * float(viewport.size.y) / size.y
	)
	var orig := cam.project_ray_origin(vp_p)
	var dir := cam.project_ray_normal(vp_p)
	if absf(dir.y) < 0.0001:
		return Vector2(-10.0, -10.0)
	var t := (0.0 - orig.y) / dir.y
	var hit_world := orig + dir * t
	var hit_local := board_root.to_local(hit_world)
	var half := float(geo_size) * 0.5
	return Vector2(hit_local.x + half, hit_local.z + half)

func sync_board(g: Dictionary, inner_rect: Rect2, hover_piece: Variant = null, hover_grid: Vector2i = Vector2i(-1, -1), hover_valid: bool = false, snap_timer: float = 0.0, snap_cells: Array = [], anim_time: float = 0.0, pop_cells: Dictionary = {}) -> void:
	if DisplayServer.get_name() == "headless" or viewport == null or g.is_empty():
		visible = false
		return
	visible = true
	position = inner_rect.position
	size = inner_rect.size

	var geo := BoardGeo.get_board(int(g["board"]))
	if geo.id != _last_board_id or geo.size != _last_board_size:
		_rebuild_board_geometry(geo)

	var b: Array = g["b"]
	var armor: Dictionary = g.get("armor", {})
	var lunar_dim_c := -1
	if String(g.get("boss", "")) == "Cardboard Moon" and not bool(g.get("eclipse_lifted", false)):
		lunar_dim_c = int(g.get("dim", -1))
	var half := float(geo.size) * 0.5
	var zc := _cube_z_comp()
	var used := 0

	var needed := 0
	for i in geo.active:
		if b[i] != null:
			needed += 1
			var c2 := int((b[i] as Dictionary).get("c2", -1))
			if c2 >= 0 and c2 != int((b[i] as Dictionary)["c"]):
				needed += 1
			if armor.has(i):
				needed += 1
	if hover_valid and hover_piece != null:
		needed += (hover_piece as Array).size()
	_ensure_pool_size(needed)

	for i in geo.active:
		if b[i] == null:
			continue
		var tile: Dictionary = b[i]
		var gx := geo.gx(i)
		var gy := geo.gy(i)
		var wx := float(gx) - half + 0.5
		var wz := float(gy) - half + 0.5 + zc
		var ci := posmod(int(tile["c"]), 4)
		var hm := int(tile.get("h", 0))
		var sp := int(tile.get("s", -1))
		var c2 := int(tile.get("c2", -1))
		var is_frozen := armor.has(i)
		var is_burning := (sp == 8) or bool(tile.get("burn", false))
		var is_dimmed := (lunar_dim_c >= 0 and ci == lunar_dim_c)

		var sx_scale := 1.0
		var sy_scale := 1.0
		var sz_scale := 1.0
		var y_off := 0.0
		if snap_timer > 0.0 and snap_cells.has(Vector2i(gx, gy)):
			var sq := sin(clampf(snap_timer / 0.22, 0.0, 1.0) * PI)
			sy_scale = 1.0 - sq * 0.16
			y_off = sq * 0.05
		if pop_cells.has(i):
			var pt := clampf(float(pop_cells[i]), 0.0, 1.0)
			var bounce := sin(pt * PI) * 0.16
			sx_scale += bounce * 0.65
			sz_scale += bounce * 0.65
			sy_scale += bounce * 1.1
			y_off += bounce * 0.14
		if sp == 13:
			# Wobbly jelly cube jiggle!
			var jw := sin(anim_time * 5.8 + float(i) * 0.9) * 0.055
			sx_scale += jw
			sz_scale += jw
			sy_scale -= jw * 1.2
		elif is_burning:
			# Subtle lively fire-heat shimmer bounce
			sy_scale += sin(anim_time * 13.0 + float(i) * 1.7) * 0.025
		elif sp == 15 or sp == 32:
			# Subtle launch/hover readiness vibration
			y_off += absf(sin(anim_time * 7.0 + float(i))) * 0.032

		var chosen_mat: StandardMaterial3D = _wood_mats[ci]
		if is_frozen:
			chosen_mat = _ice_wood_mats[ci]
		elif is_burning:
			chosen_mat = _fire_wood_mats[ci]
		elif is_dimmed:
			chosen_mat = _dim_wood_mats[ci]

		var mi := block_pool[used]
		used += 1
		mi.visible = true
		mi.mesh = _cube_mesh if hm == 0 else _wedge_meshes[clampi(hm, 1, 4)]
		mi.material_override = chosen_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.position = Vector3(wx, y_off, wz)
		mi.scale = Vector3(sx_scale, sy_scale, sz_scale)
		mi.rotation = Vector3.ZERO

		if hm == 0 and c2 >= 0 and c2 != int(tile["c"]):
			var mi2 := block_pool[used]
			used += 1
			mi2.visible = true
			mi2.mesh = _wedge_meshes[1]
			var c2i := posmod(c2, 4)
			mi2.material_override = _ice_wood_mats[c2i] if is_frozen else (_fire_wood_mats[c2i] if is_burning else _wood_mats[c2i])
			mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi2.position = Vector3(wx, y_off + 0.008, wz)
			mi2.scale = Vector3(0.95 * sx_scale, sy_scale, 0.95 * sz_scale)
			mi2.rotation = Vector3.ZERO

		if is_frozen:
			# 3D translucent ice cube encasing the frozen wooden block!
			var mi_ice := block_pool[used]
			used += 1
			mi_ice.visible = true
			mi_ice.mesh = _ice_shell_mesh
			mi_ice.material_override = _ice_shell_mat
			mi_ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_ice.position = Vector3(wx, y_off - 0.01, wz)
			mi_ice.scale = Vector3(sx_scale, sy_scale, sz_scale)
			mi_ice.rotation = Vector3.ZERO

	if hover_valid and hover_piece != null:
		for a in (hover_piece as Array):
			var gx := hover_grid.x + int(a["x"])
			var gy := hover_grid.y + int(a["y"])
			var mi := block_pool[used]
			used += 1
			mi.visible = true
			var hm := int(a.get("h", 0))
			mi.mesh = _cube_mesh if hm == 0 else _wedge_meshes[clampi(hm, 1, 4)]
			mi.material_override = _wood_ghost_mats[posmod(int(a["c"]), 4)]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(float(gx) - half + 0.5, 0.02, float(gy) - half + 0.5 + zc)
			mi.scale = Vector3.ONE
			mi.rotation = Vector3.ZERO

	for j in range(used, block_pool.size()):
		block_pool[j].visible = false
