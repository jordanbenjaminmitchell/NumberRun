extends SceneTree
## Every building in Siren City stands where it should: it exists, it is on the ground, it is not wider than what a truck bumps into, and no two of the big ones share a spot.
const NAMED := ["fire", "cafe", "clinic", "bank", "shop", "bakery", "school", "garage", "city", "jail"]
var n := 0
var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("WRONG ", what)
func _initialize(): run.call_deferred()
func run():
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate(); root.add_child(app)
	for i in 3: await process_frame
	app.play("siren")
	while app.where != "siren": await process_frame
	for i in 20: await process_frame
	var g = app.screen; g.garage(2); g.start_drive("fire_truck")
	for i in 5: await physics_frame
	var seen := {}
	var card = load("res://siren/scripts/ModelKit.gd")._card
	for m in g.find_children("*", "MeshInstance3D", true, false):
		if m.get_surface_override_material_count() == 0 or m.get_surface_override_material(0) != card: continue
		var path: String = m.mesh.resource_path if m.mesh.resource_path != "" else ""
		var what := path.get_file().get_slice(".", 0).trim_prefix("b_")
		if what == "": what = str(m.get_parent().scene_file_path).get_file().get_basename().trim_prefix("b_")
		if what == "" or what == "house": what = str(m.owner.scene_file_path).get_file().get_basename().trim_prefix("b_") if m.owner else what
		if not seen.has(what): seen[what] = []
		seen[what].append(m)
		var box: AABB = m.global_transform * m.get_aabb()
		if what not in ["canopy", "lighthouse", "boathouse", "tiki", "shack", "umbrella1"]: ok(absf(box.position.y) < 0.2, "%s stands at %.2f" % [what, box.position.y])
	for q in NAMED: ok(seen.has(q) and seen[q].size() == 1, "one %s, found %d" % [q, seen.get(q, []).size()])
	for q in ["row1", "row2", "row3", "row4", "row5", "row6", "home1", "home2", "home3", "home4", "cabin", "barn", "silo", "airport", "tower", "quarry", "hq_fire", "hq_police", "hq_medic", "hq_mail", "hq_build", "canopy", "bigtop", "tunnel", "peak", "tiki", "shack", "boathouse", "lighthouse"]: ok(seen.has(q), "a " + q)
	ok(["pic1", "pic2", "pic3", "pic4"].all(func(q): return seen.get(q, []).size() == 2), "eight houses with a picture")
	# The big ones do not run into each other
	var all := []
	for q in NAMED + ["hq_fire", "hq_police", "hq_medic", "hq_mail", "hq_build"]: all.append([q, (seen[q][0].global_transform * seen[q][0].get_aabb()).grow(-0.45)])
	for i in all.size(): for j in i: ok(not all[i][1].intersects(all[j][1]), "%s and %s are in the same place" % [all[i][0], all[j][0]])
	# A truck can drive through every station
	var sp = g.get_world_3d().direct_space_state
	for st in g.stations.stations:
		var ray := PhysicsRayQueryParameters3D.create(st.pos + Vector3(0, 1, -2.4), st.pos + Vector3(0, 1, 2.4), 1)
		ok(sp.intersect_ray(ray).is_empty(), "the way through " + st.name)
	for i in 10: await process_frame
	ok(g.zones.sky_clouds.all(func(c): return not c.cloud.visible), "no cloud in front of the roofs")
	print("%d checks, %d wrong" % [n, bad]); quit(1 if bad else 0)
