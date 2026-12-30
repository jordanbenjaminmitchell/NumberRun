extends RefCounted
const PaperMat = preload("res://siren/scripts/PaperMat.gd")

## Lightweight loader & auto-fitter for bundled CC0 3D GLB models.
## Caches PackedScenes, measures exact mesh AABB, centers XZ, snaps minY to 0.0,
## and scales cleanly into each building/prop/vehicle collider footprint.

static var _cache: Dictionary = {}
static var _toon_mat_cache: Dictionary = {}

static func _get_scene(file_name: String) -> PackedScene:
	var path: String = "res://siren/models/" + file_name
	if not _cache.has(path):
		if ResourceLoader.exists(path):
			_cache[path] = load(path)
		else:
			_cache[path] = null
	return _cache[path]

static func _apply_toon_style(root: Node, leafy := false) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur
			if mi.mesh != null:
				var scount: int = mi.mesh.get_surface_count()
				for s in scount:
					var base_mat: Material = mi.get_surface_override_material(s)
					if base_mat == null:
						base_mat = mi.mesh.surface_get_material(s)
					if base_mat is BaseMaterial3D:
						var key: int = base_mat.get_instance_id()
						if not _toon_mat_cache.has(key):
							var col: Color = base_mat.albedo_color
							# The tree models come in mint. Ours are green, like the ones in ABC 123 Journey.
							if leafy and col.g > col.r and col.g >= col.b * 0.85: col = Color("4e7f4b") if col.v < 0.8 else Color("5d8a50")
							var dup := PaperMat.new(col)
							if base_mat.albedo_texture != null:
								dup.skin(base_mat.albedo_texture)
								dup.set_shader_parameter("calm", 0.62)
							elif base_mat.vertex_color_use_as_albedo:
								dup.set_shader_parameter("tinted", true)
							_toon_mat_cache[key] = dup
						mi.set_surface_override_material(s, _toon_mat_cache[key])
		for ch in cur.get_children():
			stack.append(ch)

static func find_anim_player(root: Node) -> AnimationPlayer:
	var stack: Array = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is AnimationPlayer:
			return cur as AnimationPlayer
		for ch in cur.get_children():
			stack.append(ch)
	return null

static func configure_loops(ap: AnimationPlayer, loop_keywords: Array) -> void:
	if ap == null:
		return
	for aname in ap.get_animation_list():
		var low: String = str(aname).to_lower()
		for kw in loop_keywords:
			if low == str(kw) or low.contains(str(kw)):
				var anim: Animation = ap.get_animation(aname)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
				break

static func pick_anim(ap: AnimationPlayer, candidates: Array) -> String:
	if ap == null:
		return ""
	for cand in candidates:
		if ap.has_animation(str(cand)):
			return str(cand)
	var all_names: PackedStringArray = ap.get_animation_list()
	for cand in candidates:
		var clow: String = str(cand).to_lower()
		for aname in all_names:
			if str(aname).to_lower() == clow:
				return str(aname)
	return str(all_names[0]) if all_names.size() > 0 else ""

static func _measure_aabb(root: Node) -> AABB:
	var out := AABB()
	var has_box: bool = false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var cur: Node = item[0]
		var xf: Transform3D = item[1]
		if cur is Node3D:
			xf = xf * (cur as Node3D).transform
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur
			if mi.mesh != null:
				var b: AABB = xf * mi.mesh.get_aabb()
				if not has_box:
					out = b
					has_box = true
				else:
					out = out.merge(b)
		for ch in cur.get_children():
			stack.append([ch, xf])
	return out

static var _card: PaperMat = null
## One of our own buildings (siren/tools/buildings.py). It is drawn at its real size, with its front toward z.
static func building(parent: Node3D, what: String, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	if _card == null:
		_card = PaperMat.new(Color.WHITE, 0)
		_card.set_shader_parameter("tinted", true)
		_card.set_shader_parameter("built", true)
	var holder: Node3D = _get_scene("b_%s.glb" % what).instantiate()
	for m in holder.find_children("*", "MeshInstance3D", true, false): m.set_surface_override_material(0, _card)
	holder.set_meta("glb_model", true)
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)
	return holder

static func place(parent: Node3D, file_name: String, pos: Vector3, target_size: Vector3, rot_y: float = 0.0, uniform_y: bool = true) -> Node3D:
	var packed: PackedScene = _get_scene(file_name)
	if packed == null:
		return null
	var inst_raw: Node = packed.instantiate()
	if not (inst_raw is Node3D):
		if inst_raw != null:
			inst_raw.free()
		return null
	var inst: Node3D = inst_raw
	_apply_toon_style(inst, file_name.begins_with("tree"))
	var box: AABB = _measure_aabb(inst)
	var holder := Node3D.new()
	holder.set_meta("glb_model", true)
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)
	holder.add_child(inst)
	if box.size.x > 0.001 and box.size.y > 0.001 and box.size.z > 0.001:
		var sx: float = target_size.x / box.size.x
		var sz: float = target_size.z / box.size.z
		var sy: float = minf(sx, sz) if uniform_y else (target_size.y / box.size.y)
		if target_size.y > 0.0:
			sy = minf(sy, target_size.y / box.size.y)
		var sc := Vector3(sx, sy, sz)
		inst.scale = sc
		var center: Vector3 = box.position + box.size * 0.5
		inst.position = Vector3(-center.x * sc.x, -box.position.y * sc.y, -center.z * sc.z)
	return holder

static func place_animated(parent: Node3D, file_name: String, pos: Vector3, target_height: float, rot_y: float = 0.0) -> Dictionary:
	var packed: PackedScene = _get_scene(file_name)
	if packed == null:
		return {}
	var inst_raw: Node = packed.instantiate()
	if not (inst_raw is Node3D):
		if inst_raw != null:
			inst_raw.free()
		return {}
	var inst: Node3D = inst_raw
	_apply_toon_style(inst, file_name.begins_with("tree"))
	var box: AABB = _measure_aabb(inst)
	var holder := Node3D.new()
	holder.set_meta("glb_model", true)
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)
	holder.add_child(inst)
	if box.size.y > 0.001:
		var sc: float = target_height / box.size.y
		inst.scale = Vector3(sc, sc, sc)
		var center: Vector3 = box.position + box.size * 0.5
		inst.position = Vector3(-center.x * sc, -box.position.y * sc, -center.z * sc)
	var ap: AnimationPlayer = find_anim_player(inst)
	return {"holder": holder, "inst": inst, "anim": ap}
