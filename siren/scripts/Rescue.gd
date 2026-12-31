extends Node3D
## The work itself. A finger moves the machine: the digger scoops, the bed pours, the blade pushes stones that roll,
## the hook swings on its rope, the cable pulls a car out of the mud, and the water flies in an arc.
## Everything here is in the scene's own space: x runs away from the vehicle, y is up, z comes toward the camera.
## There is no clock and no way to fail. guide() always knows a good next move: the helping hand shows it, and Hold to help follows it.
const PaperMat = preload("res://siren/scripts/PaperMat.gd")
const G := 11.0
const STONE := ["9a8f7d", "b0a590", "857a69"]
const SNOW := ["fbf3e0", "e9f0f2", "dfe9ee"]
const LOGS := ["8a5a3a", "a8703f", "6b4430"]
## Every job that is done here: kind, and what is special about it.
const JOBS := {
	# The ones in Works.gd
	126: ["gear", {}], 127: ["net", {}], 128: ["boats", {}], 129: ["bath", {}], 130: ["brigade", {}],
	131: ["chase", {}], 132: ["lost", {}], 133: ["jam", {}], 134: ["keys", {}], 135: ["rope", {}],
	136: ["teeth", {}], 137: ["thorn", {}], 138: ["wrap", {}], 139: ["soup", {}], 140: ["beat", {}],
	1: ["climb", {}], 106: ["hydrant", {}], 5: ["smoke", {}], 107: ["bells", {}],
	108: ["cones", {}], 12: ["crossing", {}], 14: ["peek", {}], 109: ["tracks", {}],
	110: ["weave", {}], 29: ["xray", {}], 30: ["cups", {}], 111: ["roll", {}],
	40: ["tire", {}], 32: ["jump", {}], 39: ["hubs", {}],
	112: ["sort", {}], 113: ["paper", {}], 114: ["stamp", {}],
	115: ["flat", {}], 116: ["plow", {}], 117: ["snowman", {}],
	118: ["catch", {}], 119: ["holes", {}], 120: ["haul", {}],
	42: ["bones", {}], 121: ["pipes", {}],
	122: ["wreck", {}], 123: ["magnet", {}], 124: ["stack", {}],
	4: ["hose", {pic = "🔥", n = 4}], 51: ["hose", {pic = "🔥", n = 4}], 71: ["hose", {pic = "🔥", n = 3}], 79: ["hose", {pic = "🔥", n = 5}],
	76: ["hose", {foam = true, pic = "✈", n = 5}], 85: ["hose", {pool = true, pic = "🦆"}],
	31: ["tow", {pic = "🚐"}], 33: ["tow", {pic = "🚚"}], 34: ["tow", {pic = "🚗"}], 36: ["tow", {pic = "🏎"}], 38: ["tow", {pic = "🚌"}],
	77: ["tow", {pic = "🚛"}], 89: ["tow", {pic = "🚙", mud = "e9c98a"}], 95: ["tow", {pic = "🚜"}],
	41: ["dig", {pic = "🦆", pond = true}], 43: ["dig", {pic = "🌳"}], 82: ["dig", {pic = "💎", dirt = "857a69"}],
	46: ["pour", {pic = "🌱", dirt = "8a5a3a"}], 47: ["pour", {pic = "🏖", dirt = "e9c98a"}], 83: ["pour", {pic = "🚧", dirt = "9a8f7d"}], 96: ["pour", {pic = "🐮", dirt = "e3bd4f"}],
	44: ["push", {pic = "🛝", hues = STONE}], 45: ["push", {pic = "🏡", hues = SNOW}], 81: ["push", {pic = "🌲", hues = LOGS}], 91: ["push", {pic = "🚗", hues = SNOW}],
	86: ["lead", {pic = "🐶", home = "🌳"}], 94: ["lead", {pic = "🐑", home = "🏡"}], 98: ["lead", {pic = "🥁", home = "🏰", mix = ["🥁", "🎺", "🎈", "🎉"]}],
	9: ["flock", {pic = "🐥", water = true}], 11: ["flock", {pic = "🦆", water = true}], 13: ["flock", {pic = "🐑"}], 18: ["flock", {pic = "🌿", sweep = true}], 56: ["flock", {pic = "🐑"}],
	100: ["mail", {pic = "🏡"}], 101: ["mail", {pic = "✈"}], 102: ["mail", {pic = "⛺"}], 103: ["mail", {pic = "🏖"}], 104: ["mail", {pic = "🚜"}], 105: ["mail", {pic = "🎈"}],
	48: ["hoist", {build = ["walls", "roof"]}], 49: ["hoist", {build = ["bridge"], creek = true}], 63: ["hoist", {build = ["walls", "roof"], hue = "2f6f8f"}], 64: ["hoist", {build = ["bridge"], creek = true}], 65: ["hoist", {build = ["mat", "🛝"]}], 84: ["hoist", {build = ["crate", "🏗"]}], 93: ["hoist", {build = ["walls", "roof"], hue = "8a5a3a"}],
	21: ["heal", {pic = "🧒"}], 23: ["heal", {pic = "👦"}], 25: ["heal", {pic = "🧒", shirt = "4e7f4b"}], 27: ["heal", {pic = "👧"}], 57: ["heal", {pic = "👨", shirt = "4e7f4b"}], 59: ["heal", {pic = "👱", shirt = "c4472d"}], 87: ["heal", {pic = "👦", shirt = "7a3e5d"}], 99: ["heal", {pic = "👧", shirt = "e07a2f"}],
	22: ["heal", {pic = "👧", same = true}], 28: ["heal", {pic = "🐱", same = true, shirt = "e9b23b"}], 80: ["heal", {pic = "🧒", same = true, shirt = "8a5a3a"}], 90: ["heal", {pic = "👴", same = true, shirt = "2f5d8a"}],
	61: ["fetch", {pic = "🧸", perch = "tower"}], 62: ["fetch", {pic = "🐱", perch = "tower"}], 66: ["fetch", {pic = "🧒", perch = "hill"}], 67: ["fetch", {pic = "🐶", perch = "island"}],
	68: ["fetch", {pic = "🧸", perch = "tower"}], 69: ["fetch", {pic = "🐑", perch = "roof"}], 74: ["fetch", {pic = "🐱", perch = "roof"}], 88: ["fetch", {pic = "⛵", perch = "island"}], 92: ["hoist", {build = ["🧺"], perch = "hill", small = true}]}
const WORDS := {gear = "Help the firefighter get dressed!", net = "Move the bouncy net under them, and catch them!", boats = "Spray the water behind the boats, and push them home!", bath = "Scrub all the mud off the fire truck!", brigade = "Tap whoever has the bucket, and pass it on!",
	chase = "Drive after the fox, and get the donuts back!", lost = "Give everybody what they lost!", jam = "Move the cars aside, so the school bus can go!", keys = "Find the right key for every lock!", rope = "Pull the rope down, again and again!",
	teeth = "Brush every tooth until it shines!", thorn = "Hold a prickle, and pull it out!", wrap = "Go around and around with the bandage!", soup = "Get some soup with the spoon, and give it to the bear!", beat = "Tap along with the heart!",
	climb = "Lift the ladder up to each friend, and bring them down!", hydrant = "Bring the hose to the hydrant, then turn the wheel around!", smoke = "Swipe the clouds of smoke away!", bells = "Tap the bell that glows, and play the song!",
	cones = "Put a cone on every circle!", crossing = "Tap the sign to stop the cars, so everybody can cross!", peek = "Tap to look who is hiding there!", tracks = "Move the magnifying glass, and follow the paw prints!",
	weave = "Hold and drive to every heart. The cars make room for you!", xray = "Move the magic window, and find what is inside!", cups = "Pour water into every cup!", roll = "Roll the bed up the ramp!",
	tire = "Pump the handle up and down. Then change the wheel!", jump = "Red goes to red, and black goes to black. Then hold the key!", hubs = "Tap the rolling hubcaps to catch them!",
	sort = "Put each package in the bin with its color!", paper = "Tap a house to throw it a newspaper!", stamp = "Pull the stamp down on every letter!",
	flat = "Drive over the bumps and press them flat!", plow = "Push all the snow away!", snowman = "Push the snowball. It gets bigger, and then it makes a snowman!",
	catch = "Drive under the rocks and catch them!", holes = "Back up to each hole, and fill it!", haul = "Drive the pumpkins over the hills!",
	bones = "Brush the sand away!", pipes = "Tap the pipes to turn them, so the water can run!",
	wreck = "Swing the big ball into the old wall!", magnet = "Pick up the metal things, and drop them in the box!", stack = "Tap to let the block go!",
	hose = "Hold your finger on the fire to spray!", foam = "Spray foam on every spot!", pool = "Fill the pool with water!", tow = "Pull the hook to the car, then pull it out!", dig = "Move the digger. Scoop up the dirt, and drop it over there!",
	pour = "Slide up to tip the load!", push = "Drive the bulldozer, and push it all into the yellow yard!", lead = "Drive to your friends, and they will follow you!", flock = "Tap each one to help it across!", sweep = "Tap each branch to clear the road!", heal = "Bring each thing to the place that hurts!",
	mail = "Bring each package to the house with its number!", hoist = "Move the hook. Pick it up, and set it in its place!", fetch = "Bring the basket up there, and carry your friend down!"}
var g                        # the game
var kind := ""
var how := {}
var car
var flying := false
var t := 0.0
var idle := 0.0
var share := 0.0
var over := 0.0              # counts up after the last move, and then the party starts
var pressed := false
var at := Vector3.ZERO       # the finger, in this space
var was := Vector3.ZERO
var ui_at := Vector2.ZERO
var auto := false
var beat := 0.0
var cx := -3.4               # where the vehicle is
var cz := 0.0
var turn := 0.0              # which way it looks: 0 is along x
var back := false            # it stands with its tail to the work
var bits: Array = []         # grains and drops: {p, v, t, water}
var mm: MultiMesh
var hue := Color.WHITE
var things: Array = []
var noise := 0.0

static func has(id: int) -> bool: return JOBS.has(id)

## A worksite of its own, far from the houses, so that nothing stands in front of the work.
const PLACE := Vector3(-900, 0, 900)
const EYE := Vector3(0.75, 8.14, 12.2)
const TILT := -25.0
const WIDE := 9.2
const LAND := {snow = ["eef2f2", "dfe9ee", ["🌲", "🏡", "🌲", "🌲"]], beach = ["e9d3a0", "e3bd4f", ["🏖", "⛵", "🌳", "🏖"]], rock = ["c9b48c", "b89f74", ["🏗", "🌲", "🚧", "🌲"]], air = ["9dbf86", "8d867b", ["✈", "🏢", "✈", "🌳"]],
	wood = ["7fb070", "6a9b5f", ["🌲", "⛺", "🌲", "🌲"]], farm = ["a9c069", "8fae55", ["🏡", "🌳", "🚜", "🌳"]], fair = ["9ac47e", "7fb070", ["🎢", "🏰", "🎈", "🌳"]], town = ["9ac47e", "7fb070", ["🏠", "🌳", "🏡", "🏠"]]}
const OLD := ["hose", "tow", "dig", "pour", "push", "lead", "flock", "mail", "hoist", "heal", "fetch"]
const WHERE := {116: "snow", 117: "snow", 118: "rock", 121: "rock", 122: "rock", 123: "rock", 120: "farm", 42: "beach", 115: "rock", 45: "snow", 91: "snow", 92: "snow", 93: "snow", 47: "beach", 88: "beach", 89: "beach", 103: "beach", 67: "beach", 82: "rock", 83: "rock", 84: "rock", 76: "air", 77: "air", 101: "air",
	4: "wood", 51: "wood", 71: "wood", 79: "wood", 81: "wood", 102: "wood", 66: "wood", 43: "wood", 63: "wood", 48: "wood", 94: "farm", 96: "farm", 104: "farm", 69: "farm", 95: "farm", 13: "farm", 56: "farm", 98: "fair", 105: "fair"}
func setup(game, id: int) -> void:
	g = game
	car = g.car
	kind = JOBS[id][0]
	how = JOBS[id][1]
	flying = car.flight
	back = kind in ["tow", "pour", "roll", "holes"] or car.vehicle_type == "crane"
	position = PLACE
	ground(LAND[WHERE.get(id, "town")])
	call("make_" + kind)
	place_car()
	was = guide()
	at = was

## Parts of the vehicle that make way for bigger ones here. They come back when the job is over.
var tucked: Array = []
func tuck(n: Node3D) -> void:
	n.hide()
	tucked.append(n)
func _exit_tree() -> void:
	for n in tucked: if is_instance_valid(n): n.show()
	if car == null or not is_instance_valid(car.model): return
	for q in ["BoomPivot", "BedPivot", "LadderPivot"]: if car.model.has_node(q): car.model.get_node(q).rotation = Vector3.ZERO
	if car.model.has_node("BedPivot/DirtLoad"):
		var n: Node3D = car.model.get_node("BedPivot/DirtLoad")
		n.scale = Vector3.ONE
		n.position = Vector3.ZERO
		n.show()

func line() -> String: return "re_" + ("foam" if how.has("foam") else "pool" if how.has("pool") else "sweep" if how.has("sweep") else kind)
func words() -> String: return WORDS[line().substr(3)]

# ---------------------------------------------------------------- building things
func part(p: Vector3, size: Vector3, c: String, shape := 0, on: Node3D = self) -> MeshInstance3D: return g.toys.part(on, p, size, c, shape)
func rod(a: Vector3, b: Vector3, w: float, c: String, on: Node3D = self) -> MeshInstance3D: return g.toys.rod(on, a, b, w, c)
## Puts a rod between two points again.
func span(n: MeshInstance3D, a: Vector3, b: Vector3, w := 0.09) -> void:
	var d := b - a
	n.visible = d.length() > 0.02
	if not n.visible: return
	n.position = (a + b) / 2
	n.quaternion = Quaternion(Vector3.UP, d.normalized()) if d.normalized().dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)
	n.scale = Vector3(w, d.length(), w)
## A paper picture that stands in the scene. Its foot is the node itself.
func stand(pic: String, p: Vector3, size: float, faint := false) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var q := Sprite3D.new()
	q.name = "Pic"
	q.texture = g.art(pic) if pic.unicode_at(0) > 255 else Art.pic(pic)
	q.pixel_size = size / maxf(q.texture.get_width(), q.texture.get_height())
	q.position.y = size * 0.47
	q.rotation.x = -deg_to_rad(-TILT) * 0.55
	q.shaded = false
	q.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if faint else SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	q.modulate = Color(1, 1, 1, 0.38) if faint else Color.WHITE
	n.add_child(q)
	if not faint: g.toys.add_shadow(n, size * 0.8, size * 0.42, 0.05)
	return n
func number(v: int, p: Vector3, size: int, on: Node3D, c := "fbf3e0") -> Label3D:
	var n := Label3D.new()
	n.text = str(v)
	n.font = Art.font
	n.font_size = size
	n.pixel_size = 0.01
	n.outline_size = size / 5
	n.modulate = Color(c)
	n.outline_modulate = Art.INK
	n.no_depth_test = true
	n.position = p
	on.add_child(n)
	return n
func ground(land: Array) -> void:
	part(Vector3(0, -0.12, -6), Vector3(90, 0.2, 60), land[0])
	# Layers of paper hills, a road and a fence far enough back to leave the work alone
	part(Vector3(0, -0.08, -4.6), Vector3(90, 0.16, 2.0), "59606e")
	for i in 16: part(Vector3(-15 + i * 2.0, 0.005, -4.6), Vector3(0.9, 0.02, 0.14), "fbf3e0")
	for i in 7: part(Vector3(-13.5 + i * 4.4, -0.6, -12.5 - (i % 2) * 2.5), Vector3(7.5, 4.6 + (i * 3 % 4) * 0.6, 4.0), land[1], 1)
	for i in 4:
		var n := stand(land[2][i] if ResourceLoader.exists("res://siren/art/%d.png" % (land[2][i] as String).unicode_at(0)) else "🏠", Vector3([-6.4, -2.2, 2.6, 7.0][i], 0, -7.3 - (i % 2) * 0.8), [2.9, 2.5, 2.8, 3.0][i])
		n.get_node("Pic").modulate = Color(0.96, 0.96, 0.94)
	for i in 14: part(Vector3(-10.5 + i * 1.6, 0.35, -3.3), Vector3(0.14, 0.7, 0.14), "fbf3e0")
	for y in [0.28, 0.55]: part(Vector3(0, y, -3.3), Vector3(22, 0.1, 0.06), "fbf3e0")
	# A few tufts, so that the lawn is not bare
	for i in 12: part(Vector3(-9 + (i * 5.3 - int(i * 5.3 / 18.0) * 18.0), 0.03, 3.0 + (i * 7 % 5) * 0.35), Vector3(0.5, 0.05, 0.22), land[1], 2)
func grains(n: int, c: Color, r: float, wet := false) -> void:
	hue = c
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = g.toys._get_shared_mesh(1).duplicate()
	var m := PaperMat.new(Color.WHITE, 0, 0.0)
	m.set_shader_parameter("tinted", true)
	if wet:
		m.set_shader_parameter("glow", 0.35)
		m.set_shader_parameter("soap", 1.0)
	mm.mesh.material = m
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-12, -3, -8), Vector3(24, 16, 16))
	add_child(node)
	for i in n:
		bits.append({p = Vector3.ZERO, v = Vector3.ZERO, t = 0.0, r = r * randf_range(0.7, 1.3)})
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
		mm.set_instance_color(i, c.lightened(randf_range(0, 0.25)) if randf() < 0.6 else c.darkened(randf_range(0, 0.15)))
var spare := 0
func throw(p: Vector3, v: Vector3, long := 1.6) -> void:
	for i in 12:
		spare = (spare + 1) % bits.size()
		if bits[spare].t <= 0: break
	bits[spare].p = p
	bits[spare].v = v
	bits[spare].t = long
## Lets everything fall. land(p) is called where something hits, and says true when it is used up.
func fall(dt: float, land: Callable) -> void:
	for i in bits.size():
		var b: Dictionary = bits[i]
		if b.t <= 0: continue
		b.t -= dt
		b.v.y -= G * dt
		b.p += b.v * dt
		if land.call(b): b.t = 0
		var fast: float = b.v.length()
		var form := Basis(Quaternion(Vector3.UP, b.v.normalized())) * Basis.from_scale(Vector3(1, 1 + fast * 0.05, 1) * b.r) if fast > 0.5 and b.v.normalized().y > -0.999 else Basis.from_scale(Vector3.ONE * b.r)
		mm.set_instance_transform(i, Transform3D(form if b.t > 0 else Basis.from_scale(Vector3.ONE * 0.0001), b.p))

## A heap of something loose. It slumps when it gets too steep.
class Heap:
	var x0 := 0.0
	var w := 0.2
	var h := PackedFloat32Array()
	var z := 0.0
	var wide := 0.9
	var node := MeshInstance3D.new()
	var dirty := true
	func _init(from: float, to: float, n: int, middle: float, mat: Material) -> void:
		x0 = from
		w = (to - from) / (n - 1)
		h.resize(n)
		z = middle
		node.mesh = ArrayMesh.new()
		node.material_override = mat
	func height(x: float) -> float:
		var f := (x - x0) / w
		if f < 0 or f > h.size() - 1: return 0.0
		var i := mini(int(f), h.size() - 2)
		return lerpf(h[i], h[i + 1], f - i)
	func total() -> float:
		var n := 0.0
		for q in h: n += q * w
		return n
	func add(x: float, much: float) -> void:
		var i := clampi(roundi((x - x0) / w), 0, h.size() - 1)
		h[i] += much / w
		dirty = true
	func slump(steep: float) -> void:
		var most := steep * w
		for i in h.size() - 1:
			var d := h[i + 1] - h[i]
			if absf(d) > most:
				var go := (absf(d) - most) * 0.3 * signf(d)
				h[i + 1] -= go
				h[i] += go
				dirty = true
	func draw() -> void:
		if not dirty: return
		dirty = false
		var v := PackedVector3Array()
		var nrm := PackedVector3Array()
		var ix := PackedInt32Array()
		var ring := 9
		for i in h.size():
			var tall := maxf(0.0, h[i])
			var deep := minf(1.0, tall * 1.6) * wide
			var slope: float = (h[mini(i + 1, h.size() - 1)] - h[maxi(i - 1, 0)]) / (2 * w)
			for k in ring:
				var a := PI * k / (ring - 1)
				# A few lumps, always in the same places
				var lump := 1.0 + 0.09 * sin(i * 2.3 + k * 1.9)
				v.append(Vector3(x0 + i * w, sin(a) * tall * lump, z + cos(a) * deep * lump))
				nrm.append(Vector3(-slope * 0.8, sin(a) + 0.25, cos(a)).normalized())
		for i in h.size() - 1:
			for k in ring - 1:
				var q := i * ring + k
				ix.append_array([q, q + 1, q + ring, q + 1, q + ring + 1, q + ring])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_INDEX] = ix
		node.mesh.clear_surfaces()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
func heap(from: float, to: float, n: int, z: float, c: String) -> Heap:
	var m := PaperMat.new(Color(c), 0, 0.3)
	var q := Heap.new(from, to, n, z, m)
	add_child(q.node)
	return q

# ---------------------------------------------------------------- the finger
## upright: on the wall the machine works along. Otherwise on the ground.
func flat() -> bool: return kind in ["push", "lead", "flock", "cones", "tracks", "weave", "flat", "plow", "snowman", "bones", "peek", "hubs", "boats", "chase", "jam"]
func under(ui: Vector2) -> Vector3:
	var cam: Camera3D = g.cam
	var from := cam.project_ray_origin(ui + g.off)
	var way := cam.project_ray_normal(ui + g.off)
	var back_ := global_transform.affine_inverse()
	from = back_ * from
	way = back_.basis * way
	if flat():
		if absf(way.y) < 0.01: return at
		return from + way * (-from.y / way.y)
	if absf(way.z) < 0.01: return at
	return from + way * (-from.z / way.z)
func seen(p: Vector3) -> Vector2: return g.on_ui(to_global(p))
func touch(ui: Vector2, down: bool) -> void:
	ui_at = ui
	idle = 0
	at = under(ui)
	if down and not pressed:
		was = at
		if has_method("tap_" + kind): call("tap_" + kind)
	if pressed and not down and has_method("drop_" + kind): call("drop_" + kind)
	pressed = down
func slide(ui: Vector2) -> void:
	ui_at = ui
	idle = 0
	at = under(ui)

func place_car() -> void:
	var way := global_transform.basis * Vector3(cos(turn), 0, sin(turn)) * (-1 if back else 1)
	car.rotation.y = atan2(way.x, way.z)
	var p := to_global(Vector3(cx, 0, cz))
	car.position = Vector3(p.x, 0, p.z)
func node_at(n: Node3D, p := Vector3.ZERO) -> Vector3: return to_local(n.global_transform * p)

func tick(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	idle += dt
	noise = maxf(0, noise - dt)
	g.toybox._tick_shared_fx(dt)
	if over > 0:
		over += dt
		call("move_" + kind, dt)
		place_car()
		g.progress = 1.0
		if over > 1.5 and g.stage == "action": g.win()
		return
	if g.gm.profile.hold:
		# One big button: the machine works by itself for as long as it is held
		if g.holding and by_itself(dt): pass
		elif g.holding:
			if not pressed:
				at = at_work()
				pressed = true
				if has_method("tap_" + kind) and kind != "flock": call("tap_" + kind)
			var to := guide()
			at = at.move_toward(to, dt * 5.5)
			beat -= dt
			if kind == "flock" and beat < 0:
				beat = 0.55
				at = to
				ui_at = seen(to)
				tap_flock()
			if kind == "mail" and parcel.position.distance_to(to) < 0.6 and things.any(func(b): return b.no == turn_n and to.distance_to(b.mouth) < 0.2):
				drop_mail()
				pressed = false
		elif pressed:
			pressed = false
			if has_method("drop_" + kind): call("drop_" + kind)
	call("move_" + kind, dt)
	was = at
	place_car()
	g.progress = maxf(g.progress, clampf(share, 0, 0.99))
## Newer jobs have their own way of doing it all with one button.
func by_itself(_dt: float) -> bool: return false
func mode() -> String: return "tap" if kind == "flock" else "drag"
func finish() -> void:
	if over > 0: return
	over = 0.01
	share = 1.0
	cheer(Vector3(2.4, 1.4, 0), true)
## A step is done: a little party right there.
func cheer(p: Vector3, big := false) -> void:
	g.gm.haptic(24 if big else 16)
	g.toybox.spawn_confetti_3d(to_global(p))
	Sound.play("sparkle" if big else "plus")
	idle = 0
func puff(p: Vector3, c: String, n := 4) -> void: g.toybox.spawn_splash(to_global(p) - Vector3(0, 0.35, 0), c, n)
func clank() -> void: g.pop_sound("crane")

## Where a good next move goes, and where the helping hand is painted: [from, to].
func guide() -> Vector3: return call("guide_" + kind)
func hand() -> Array:
	var to := guide()
	return [seen(at_work()), seen(to)]
func at_work() -> Vector3:
	match kind:
		"hoist", "fetch": return hook
		"tow": return hook if not latched else hitch()
		"dig": return bucket
		"pour": return Vector3(cx - 1.0, 2.2, 0)
		"push", "lead": return Vector3(cx, 0, cz)
		"heal": return things[next_heal()].n.position if next_heal() >= 0 else at
		"mail": return parcel.position
	return guide()

# ---------------------------------------------------------------- the hook on a rope: cranes and helicopters
var hook := Vector3(-0.5, 3, 0)
var hv := Vector3.ZERO
var hang := Vector3(-0.5, 5.0, 0)      # where the rope is tied
var long := 2.0
var rope: MeshInstance3D
var tie: Node3D
var mast: MeshInstance3D
var loads: Array = []                  # {n, from, to, high, ghost, done}
var got := -1
func make_hoist() -> void:
	var x := 2.9
	var top := 0.06
	if how.has("perch"): top = perch(how.perch, x)
	elif how.has("creek"):
		part(Vector3(x, 0.04, 0.2), Vector3(1.9, 0.05, 6.2), "57879a")
		part(Vector3(x, 0.06, 0.2), Vector3(1.6, 0.05, 6.2), "8fc0c4")
		for s in [-1, 1]: part(Vector3(x + s * 1.35, 0.14, 0), Vector3(0.6, 0.28, 2.0), "9a8f7d")
		top = 0.28
	else: part(Vector3(x, 0.05, 0), Vector3(3.0, 0.06, 2.4), "d8cfbd")
	for what in how.build:
		var q := piece(what)
		q.n.position = Vector3(-0.2, 0.02, 0)
		q.from = q.n.position
		q.to = Vector3(x, top, 0)
		q.done = false
		q.n.visible = loads.is_empty()
		# Where it goes, as a pale copy
		q.ghost = piece(what, true).n
		q.ghost.position = q.to
		top += q.up
		loads.append(q)
	rig(false)
## n: the thing, high: from its foot to where the hook holds it, up: how much higher the next one stands.
func piece(what: String, faint := false) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var out := {n = n, high = 1.0, up = 0.0}
	var c: String = how.get("hue", "c4472d")
	match what:
		"walls":
			part(Vector3(0, 0.62, 0), Vector3(2.3, 1.2, 1.7), c, 0, n)
			part(Vector3(-0.45, 0.45, 0.86), Vector3(0.6, 0.88, 0.05), "fbf3e0", 0, n)
			part(Vector3(0.55, 0.72, 0.86), Vector3(0.62, 0.52, 0.05), "f6d68a", 0, n)
			part(Vector3(0.55, 0.72, 0.88), Vector3(0.07, 0.52, 0.05), c, 0, n)
			part(Vector3(0, 1.24, 0), Vector3(2.4, 0.08, 1.8), "8a5a3a", 0, n)
			out.high = 1.3
			out.up = 1.28
		"roof":
			for s in [-1, 1]: part(Vector3(s * 0.68, 0.42, 0), Vector3(1.72, 0.16, 2.1), "59606e", 0, n).rotation.z = -s * 0.56
			for z in [-0.8, 0.8]: for k in 4: part(Vector3(0, 0.12 + k * 0.18, z), Vector3(2.0 - k * 0.55, 0.18, 0.1), "fbf3e0", 0, n)
			part(Vector3(0.62, 0.72, -0.3), Vector3(0.32, 0.7, 0.32), "a63a2a", 0, n)
			out.high = 0.98
		"bridge":
			part(Vector3(0, 0.12, 0), Vector3(3.3, 0.2, 1.5), "b98147", 0, n)
			for i in 9: part(Vector3(-1.5 + i * 0.375, 0.235, 0), Vector3(0.3, 0.05, 1.5), "d3b083", 0, n)
			for z in [-0.72, 0.72]:
				for i in 5: part(Vector3(-1.5 + i * 0.75, 0.5, z), Vector3(0.12, 0.6, 0.12), "c4472d", 0, n)
				part(Vector3(0, 0.82, z), Vector3(3.3, 0.12, 0.14), "c4472d", 0, n)
			for s in [-1, 1]: rod(Vector3(s * 1.5, 0.8, 0), Vector3(0, 1.5, 0), 0.05, "2a2622", n)
			out.high = 1.5
		"crate":
			part(Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 1.5), "b98147", 0, n)
			for x in [-0.7, 0.7]: part(Vector3(x, 0.45, 0), Vector3(0.18, 0.94, 1.54), "f6d68a", 0, n)
			out.high = 0.95
			out.up = 0.92
		"mat":
			part(Vector3(0, 0.15, 0), Vector3(2.6, 0.3, 2.0), "2f6f8f", 0, n)
			part(Vector3(0, 0.31, 0), Vector3(2.3, 0.04, 1.7), "e9c98a", 0, n)
			for s in [-1, 1]: rod(Vector3(s * 1.1, 0.3, 0), Vector3(0, 1.0, 0), 0.05, "2a2622", n)
			out.high = 1.0
			out.up = 0.32
		_:
			var size := 1.3 if how.has("small") else 2.1
			var q := stand(what, Vector3.ZERO, size, faint)
			remove_child(q)
			n.add_child(q)
			q.name = "Stand"
			out.high = size * 0.93
	if faint:
		var pale := StandardMaterial3D.new()
		pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pale.albedo_color = Color(1, 0.98, 0.9, 0.3)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.material_override = pale
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not n.has_node("Stand"): g.toys.add_shadow(n, 2.5, 1.9, 0.04)
	return out
func make_fetch() -> void:
	var top := perch(how.perch, 2.9)
	var size := 1.25
	var who := stand(how.pic, Vector3(2.9, top, 0.1), size)
	# A soft blanket to land on
	part(Vector3(-0.3, 0.1, 0.2), Vector3(2.2, 0.14, 1.9), "c4472d")
	part(Vector3(-0.3, 0.18, 0.2), Vector3(0.4, 0.04, 1.3), "fbf3e0")
	part(Vector3(-0.3, 0.18, 0.2), Vector3(1.4, 0.04, 0.4), "fbf3e0")
	loads = [{n = who, from = who.position, to = Vector3(-0.3, 0.2, 0.2), high = 0.3, done = false, rides = true}]
	rig(true)
func rig(basket: bool) -> void:
	rope = part(Vector3.ZERO, Vector3.ONE, "2a2622")
	tie = Node3D.new()
	add_child(tie)
	if basket:
		part(Vector3(0, -0.1, 0), Vector3(1.3, 0.14, 1.0), "b98147", 0, tie)
		for q in [[Vector3(0.6, 0.12, 0), Vector3(0.12, 0.42, 1.0)], [Vector3(-0.6, 0.12, 0), Vector3(0.12, 0.42, 1.0)], [Vector3(0, 0.12, -0.45), Vector3(1.3, 0.42, 0.12)], [Vector3(0, 0.02, 0.45), Vector3(1.3, 0.24, 0.12)]]: part(q[0], q[1], "e9b23b", 0, tie)
		for x in [-0.6, 0.6]: rod(Vector3(x, 0.2, 0), Vector3(0, 1.55, 0), 0.05, "2a2622", tie)
	else:
		part(Vector3(0, 0.02, 0), Vector3(0.5, 0.36, 0.42), "e9b23b", 0, tie)
		part(Vector3(0, -0.24, 0), Vector3(0.18, 0.3, 0.18), "2a2622", 0, tie)
		part(Vector3(0.12, -0.38, 0), Vector3(0.4, 0.14, 0.18), "2a2622", 0, tie)
	if flying:
		cx = 0.4
		if car.model.has_node("AttachPivot"): tuck(car.model.get_node("AttachPivot"))
	else:
		var boom: Node3D = car.model.get_node("BoomPivot")
		tuck(boom.get_node("HookSwing"))
		mast = part(Vector3.ZERO, Vector3.ONE, "f6d68a")
		cx = -3.7
	hang = Vector3(-0.2, tall(), 0)
	hook = hang - Vector3(0, long, 0)
func tall() -> float: return 4.95 if flying else 5.1
## The hook never comes all the way up, or there would be no rope left to swing on.
func short() -> float: return 2.35 if kind == "fetch" else 1.45
func perch(what: String, x: float) -> float:
	match what:
		"tower":
			for q in [Vector3(-0.7, 0, -0.6), Vector3(0.7, 0, -0.6), Vector3(-0.7, 0, 0.6), Vector3(0.7, 0, 0.6)]: rod(Vector3(x, 0, 0) + q * 1.25, Vector3(x, 1.0, 0) + q * 0.8, 0.16, "8a5a3a")
			part(Vector3(x, 1.4, 0), Vector3(1.9, 0.9, 1.7), "2f6f8f", 2)
			part(Vector3(x, 1.88, 0), Vector3(2.1, 0.14, 1.9), "e9b23b", 2)
			return 1.94
		"roof":
			part(Vector3(x, 0.6, 0), Vector3(2.4, 1.2, 1.9), "c4472d")
			part(Vector3(x, 0.42, 0.96), Vector3(0.7, 0.84, 0.06), "fbf3e0")
			for s in [-1, 1]: part(Vector3(x + s * 0.66, 1.5, 0), Vector3(1.62, 0.16, 2.2), "59606e").rotation.z = -s * 0.52
			return 1.92
		"island":
			part(Vector3(x, 0.05, 0.1), Vector3(4.2, 0.08, 3.4), "57879a", 2)
			part(Vector3(x, 0.1, 0.1), Vector3(3.7, 0.08, 2.9), "8fc0c4", 2)
			part(Vector3(x, 0.2, 0), Vector3(2.0, 0.34, 1.5), "e9c98a", 2)
			return 0.38
		"hill":
			part(Vector3(x + 0.1, 0.3, -0.1), Vector3(3.4, 2.4, 2.6), "4e7f4b", 1)
			part(Vector3(x - 0.7, 0.2, 0.5), Vector3(1.9, 1.4, 1.5), "6f9a55", 1)
			part(Vector3(x + 0.1, 1.46, 0), Vector3(1.4, 0.16, 1.1), "8fbf7a", 2)
			return 1.54
	return 0.0
func current() -> int:
	for i in loads.size(): if not loads[i].done: return i
	return -1
func move_hoist(dt: float) -> void: move_rope(dt)
func move_fetch(dt: float) -> void: move_rope(dt)
func move_rope(dt: float) -> void:
	var i := current()
	var rides: bool = i >= 0 and loads[i].has("rides")
	var low: float = 0.42
	if got >= 0: low = loads[got].high + (0.0 if loads[got].has("rides") else 0.42) + 0.02
	# The rope is tied to something heavy that follows slowly. The hook swings behind it
	if pressed and over == 0:
		hang.x += (clampf(at.x, -1.4, 4.1) - hang.x) * (1 - exp(-dt * 3.4))
		long = move_toward(long, clampf(hang.y - at.y, short(), hang.y - low), dt * 4.2)
	for n in 2:
		var d := dt / 2
		hv.y -= G * d
		hv *= exp(-d * (1.5 if pressed else 2.2))
		hook += hv * d
		var way := hook - hang
		# On a loose rope it comes to rest right under the place where it is tied
		if way.length() < long - 0.02: hv.x += ((hang.x - hook.x) * 14.0 - hv.x * 4.0) * d
		if way.length() > long:
			var dir := way.normalized()
			hook = hang + dir * long
			var out := hv.dot(dir)
			if out > 0: hv -= dir * out
	hook.z = 0
	# What hangs there can not go through what is below it
	var floor_: float = low
	if got >= 0 and absf(hook.x - loads[got].to.x) < 1.2: floor_ = maxf(low, loads[got].to.y + low)
	if hook.y < floor_:
		hook.y = floor_
		hv.y = maxf(hv.y, 0)
		hv.x *= exp(-dt * 9)
	if i >= 0 and got < 0:
		var q: Dictionary = loads[i]
		var top: Vector3 = q.n.position + Vector3(0, 0.25 if rides else q.high + 0.42, 0)
		if rides: q.n.get_node("Pic").rotation.z = sin(t * 5) * 0.09
		if hook.distance_to(Vector3(top.x, top.y, 0)) < (0.75 if not rides else 0.85) and hv.length() < 5:
			got = i
			clank()
			g.gm.haptic(20)
			Sound.play("boing" if rides else "knock")
			q.off = q.n.position - Vector3(hook.x, hook.y - (0.0 if rides else q.high + 0.42), 0) if not rides else Vector3.ZERO
			puff(q.n.position + Vector3(0, 0.2, 0.4), "fbf3e0", 3)
	if got >= 0:
		var q: Dictionary = loads[got]
		var tilt := atan2(hook.x - hang.x, hang.y - hook.y) * 0.8 * clampf(1 - (long - hook.distance_to(hang)) * 5, 0, 1)
		var hung: float = 0.0 if q.has("rides") else q.high + 0.42
		q.off = (q.off as Vector3).lerp(Vector3.ZERO, 1 - exp(-dt * 8))
		q.n.position = Vector3(hook.x, hook.y, 0.1) + Vector3(sin(tilt), -cos(tilt), 0) * hung + q.off
		q.n.rotation.z = tilt
		var gap: Vector3 = q.n.position - q.to
		share = (got + 0.4 + 0.5 * clampf(1 - absf(gap.x) / 3.2, 0, 1)) / loads.size()
		if absf(gap.x) < 0.55 and absf(gap.y) < 0.46 and absf(hv.x) < 2.6:
			q.done = true
			q.settle = q.n.position
			q.soft = 0.0
			got = -1
			Sound.play("thud", 0.8)
			puff(q.to + Vector3(0, 0.1, 0.8), "e6d6b0", 5)
			g.gm.haptic(30)
			if current() < 0: finish()
			else:
				cheer(q.to + Vector3(0, 1.2, 0))
				loads[current()].n.visible = true
				loads[current()].n.scale = Vector3.ONE * 0.2
	for q in loads:
		if q.has("ghost"): q.ghost.visible = not q.done and q.n.visible
		if q.done:
			q.soft += dt
			q.n.position = (q.settle as Vector3).lerp(q.to, minf(1, q.soft * 7))
			q.n.rotation.z = sin(q.soft * 16) * 0.06 * exp(-q.soft * 5)
			if over > 0 and (q.has("rides") or q == loads[-1]): q.n.position.y += absf(sin(over * 7)) * 0.35
		elif q.n.visible and got < 0: q.n.scale = q.n.scale.lerp(Vector3.ONE, 1 - exp(-dt * 9))
	tie.position = hook
	tie.rotation.z = atan2(hook.x - hang.x, hang.y - hook.y) * 0.8
	span(rope, hang, hook + (hang - hook).normalized() * (1.5 if kind == "fetch" else 0.1), 0.07)
	if flying: cx = hang.x
	else: aim_boom()
func aim_boom() -> void:
	# The boom leans to where the rope is tied, and the inner mast slides out as far as it has to
	var boom: Node3D = car.model.get_node("BoomPivot")
	var foot := node_at(boom)
	var way := hang - foot
	boom.rotation.x = atan2(way.y, way.x) - atan2(2.15, 2.45)
	var tip := foot + way.normalized() * 3.0
	span(mast, tip - way.normalized() * 0.8, hang, 0.24)
func guide_hoist() -> Vector3:
	var i := current()
	if i < 0: return hook
	var q: Dictionary = loads[i]
	var hung: float = 0.0 if q.has("rides") else q.high + 0.42
	if got < 0:
		var top: Vector3 = q.n.position + Vector3(0, 0.25 if q.has("rides") else hung, 0)
		# Over it first, and then down
		return Vector3(top.x, top.y + (1.3 if absf(hook.x - top.x) > 0.9 else -0.1), 0)
	var goal: Vector3 = q.to + Vector3(0, hung, 0)
	if absf(hook.x - goal.x) > 0.45:
		var over_y: float = minf(tall() - short(), maxf(goal.y, loads[got].from.y + hung if q.has("rides") else goal.y) + 0.8)
		return Vector3(hook.x if hook.y < over_y - 0.6 else goal.x, over_y, 0)
	return Vector3(goal.x, goal.y - 0.2, 0)
func guide_fetch() -> Vector3: return guide_hoist()

# ---------------------------------------------------------------- the tow truck
var latched := false
var stuck: Node3D
var sx := 3.2
var sv := 0.0
var cable: Array = []
func make_tow() -> void:
	var mud: String = how.get("mud", "6b4430")
	part(Vector3(3.3, 0.07, 0.1), Vector3(3.0, 0.06, 2.2), mud, 2)
	part(Vector3(2.4, 0.075, 0.8), Vector3(1.2, 0.06, 0.8), mud, 2)
	stuck = stand(how.pic, Vector3(sx, -0.25, 0.1), 2.3)
	for i in 5: part(Vector3(3.3 + sin(i * 2.1) * 1.3, 0.1, 0.7 + cos(i * 1.7) * 0.4), Vector3(0.5, 0.3, 0.4), mud, 1)
	tuck(car.model.get_node("BoomPivot/HookSwing"))
	for i in 9: cable.append(part(Vector3.ZERO, Vector3.ONE, "2a2622"))
	tie = Node3D.new()
	add_child(tie)
	part(Vector3.ZERO, Vector3(0.42, 0.42, 0.42), "c4472d", 1, tie)
	part(Vector3(0.24, -0.08, 0), Vector3(0.34, 0.14, 0.16), "2a2622", 0, tie)
	hook = Vector3(-0.7, 1.2, 0)
func boom_tip() -> Vector3: return node_at(car.model.get_node("BoomPivot"), Vector3(0, 1.45, -2.05))
func hitch() -> Vector3: return Vector3(sx - 1.05, 0.55, 0)
func move_tow(dt: float) -> void:
	var tip := boom_tip()
	tip.z = 0
	if not latched:
		if pressed:
			var to := Vector3(clampf(at.x, -0.6, 4.4), clampf(at.y, 0.25, 3.4), 0)
			hv = (to - hook).limit_length(1.2) * 6.0
			hook += hv * dt
		else:
			# Let go, and it falls down and lies there
			hv.y -= G * dt
			hv.x *= exp(-dt * 3)
			hook += hv * dt
			if hook.y < 0.22:
				if hv.y < -2: Sound.play("knock", 1.3)
				hook.y = 0.22
				hv = Vector3(hv.x * 0.6, -hv.y * 0.25, 0)
		share = clampf(1 - hook.distance_to(hitch()) / 4.0, 0, 1) * 0.3
		if hook.distance_to(hitch()) < 0.65:
			latched = true
			clank()
			cheer(hitch() + Vector3(0, 0.6, 0))
	else:
		var pull := clampf(hitch().x - at.x, 0, 3.2) if pressed and over == 0 else 0.0
		var mud := smoothstep(1.9, 3.0, sx)
		# Deep in the mud it only comes in jerks, and then it rolls freely
		var give := lerpf(0.8, 0.1 + 0.2 * maxf(0, sin(t * 7.0)), mud)
		sv += (maxf(0, pull - 0.35) * 2.1 * give - sv) * (1 - exp(-dt * lerpf(2.2, 9.0, mud)))
		sx = maxf(1.35, sx - sv * dt)
		stuck.position = Vector3(sx, lerpf(0.0, -0.25, mud) + (absf(sin(t * 15)) * 0.05 if sv > 0.4 else 0.0), 0.1)
		stuck.rotation.z = (sin(t * 21) * 0.045 * mud + 0.05) * clampf(pull, 0, 1)
		car.squash = lerpf(car.squash, -0.06 * clampf(pull, 0, 1), 1 - exp(-dt * 6))
		hook = hitch()
		if pull > 0.4 and noise <= 0 and mud > 0.15:
			noise = 0.16
			puff(Vector3(sx + randf_range(-0.8, 0.9), 0.1, 0.6), how.get("mud", "6b4430"), 2)
			if randf() < 0.4: Sound.play("splash", randf_range(0.7, 0.9))
		share = 0.35 + 0.64 * (3.2 - sx) / 1.85
		if sx <= 1.36: finish()
	tie.position = hook
	# A cable that hangs through when nothing pulls on it
	var tight := clampf(sv * 0.8 + (0.5 if latched and pressed else 0.0), 0, 1)
	var sag := lerpf(0.75, 0.03, tight) * clampf(tip.distance_to(hook) / 2.0, 0.1, 1.2)
	var last := tip
	for i in cable.size():
		var u := (i + 1.0) / cable.size()
		var p := tip.lerp(hook, u) - Vector3(0, sin(u * PI) * sag, 0)
		p.y = maxf(p.y, 0.08)
		span(cable[i], last, p, 0.08)
		last = p
func guide_tow() -> Vector3: return hitch() if not latched else Vector3(sx - 3.6, 0.7, 0)

# ---------------------------------------------------------------- the digger
var bucket := Vector3(0.4, 2.4, 0)
var arm: Array = []
var scoop: Node3D
var held: MeshInstance3D
var full := 0.0
var hill: Heap
var pile: Heap
var az := 0.0
var all := 1.0
var tip_a := 0.0
var prize: Node3D
const ONE := 0.85            # how much fits into the bucket
func make_dig() -> void:
	cx = -2.7
	place_car()
	var old: Node3D = car.model.get_node("ArmPivot")
	az = clampf(node_at(old).z, -0.8, 0.8)
	tuck(old)
	var dirt: String = how.get("dirt", "8a5a3a")
	prize = stand(how.pic, Vector3(1.75, 0.08, az - 0.1), 1.7 if how.pic != "🌳" else 3.0)
	prize.scale = Vector3.ONE * 0.01
	if how.has("pond"):
		part(Vector3(1.75, 0.055, az), Vector3(2.9, 0.06, 2.0), "57879a", 2)
		part(Vector3(1.75, 0.075, az), Vector3(2.5, 0.06, 1.6), "8fc0c4", 2)
	else: part(Vector3(1.75, 0.055, az), Vector3(2.7, 0.06, 1.7), "6b4430", 2)
	hill = heap(0.4, 3.1, 19, az, dirt)
	for i in hill.h.size(): hill.h[i] = 1.45 * pow(sin(PI * i / (hill.h.size() - 1.0)), 0.7)
	all = hill.total()
	pile = heap(3.5, 5.7, 14, az, dirt)
	part(Vector3(4.6, 0.05, az), Vector3(2.3, 0.05, 2.1), "e9b23b")
	part(Vector3(4.6, 0.06, az), Vector3(2.0, 0.05, 1.8), "d9a02e")
	grains(110, Color(dirt), 0.17)
	for q in [["e9b23b", 0.34], ["e9b23b", 0.28]]: arm.append(part(Vector3.ZERO, Vector3.ONE, q[0]))
	for i in 3: arm.append(part(Vector3.ZERO, Vector3.ONE * 0.4, "3d4350", 1))
	scoop = Node3D.new()
	add_child(scoop)
	part(Vector3(0, -0.32, 0), Vector3(0.86, 0.12, 1.1), "3d4350", 0, scoop)
	part(Vector3(-0.4, 0, 0), Vector3(0.12, 0.7, 1.1), "3d4350", 0, scoop)
	for z in [-0.52, 0.52]: part(Vector3(0, -0.06, z), Vector3(0.84, 0.56, 0.08), "59606e", 0, scoop)
	for i in 4: part(Vector3(0.5, -0.32, -0.42 + i * 0.28), Vector3(0.22, 0.1, 0.1), "fbf3e0", 0, scoop)
	held = part(Vector3(0, 0, 0), Vector3(0.01, 0.01, 0.01), dirt, 1, scoop)
func move_dig(dt: float) -> void:
	var foot := Vector3(cx + 1.0, 1.25, az)
	var to := bucket
	if pressed and over == 0: to = Vector3(at.x, at.y, 0)
	elif over > 0: to = Vector3(0.6, 3.0, 0)
	to.x = clampf(to.x, foot.x + 0.9, foot.x + 5.6)
	to.y = clampf(to.y, 0.3, 4.4)
	var step := (to - bucket) * (1 - exp(-dt * 7))
	bucket += step.limit_length(dt * 6.0)
	bucket.z = az
	var teeth := bucket + Vector3(0.35, -0.3, 0)
	# Digging: what is higher than the teeth goes into the bucket. A full bucket can not go deeper
	var dug := 0.0
	for i in hill.h.size():
		var x := hill.x0 + i * hill.w
		if absf(x - teeth.x) > 0.5 or hill.h[i] <= teeth.y: continue
		if full < ONE:
			var take := minf(hill.h[i] - maxf(teeth.y, 0), dt * 3.6)
			hill.h[i] -= take
			dug += take * hill.w
			hill.dirty = true
	full = minf(ONE, full + dug)
	if full >= ONE - 0.001 or over > 0: bucket.y = maxf(bucket.y, minf(hill.height(teeth.x) + 0.32, bucket.y + dt * 6))
	if dug > 0.001:
		if noise <= 0:
			noise = 0.12
			Sound.play("knock", randf_range(0.5, 0.7))
			g.gm.haptic(8)
		if randf() < dt * 30: throw(teeth + Vector3(randf_range(-0.2, 0.3), 0.2, randf_range(-0.4, 0.4)), Vector3(randf_range(-1, 1.6), randf_range(1.5, 3), randf_range(-0.6, 0.9)), 0.6)
	# Over the yellow mat it tips out
	var out: bool = bucket.x > 3.75 and full > 0.02 and bucket.y > pile.height(4.3) + 0.55
	tip_a = lerpf(tip_a, 1.75 if out else (-0.45 if full > 0.3 else 0.1), 1 - exp(-dt * 8))
	if out and tip_a > 0.9:
		var go := minf(full, dt * 1.5)
		full -= go
		var x := clampf(bucket.x + 0.5, 3.7, 5.4)
		pile.add(x + randf_range(-0.25, 0.25), go * 0.8)
		for i in 2: throw(Vector3(x + randf_range(-0.3, 0.3), bucket.y - 0.3, az + randf_range(-0.4, 0.4)), Vector3(randf_range(-0.4, 0.7), -0.5, 0), 0.7)
		if noise <= 0:
			noise = 0.1
			Sound.play("knock", 0.45)
	fall(dt, func(b): return b.p.y < maxf(0.05, pile.height(b.p.x)))
	pile.slump(1.1)
	hill.slump(1.9)
	hill.draw()
	pile.draw()
	var rest := hill.total()
	share = clampf(1 - rest / all, 0, 1) * 0.97
	if rest < all * 0.13 and full < 0.1 and over == 0: finish()
	if over > 0:
		for i in hill.h.size(): hill.h[i] = maxf(0, hill.h[i] - dt * 0.9)
		hill.dirty = true
		var u := minf(1, over * 1.6)
		prize.scale = Vector3.ONE * maxf(0.01, u * (1 + 0.35 * sin(u * PI)))
		prize.position.y = 0.08 + absf(sin(over * 6)) * 0.2
	# Two arms and an elbow that always points up
	var a := 3.1
	var b := 2.9
	var wrist := bucket + Vector3(-0.1, 0.42, 0)
	var way := wrist - foot
	var far := clampf(way.length(), 0.6, a + b - 0.05)
	var lift := acos(clampf((a * a + far * far - b * b) / (2 * a * far), -1, 1))
	var base := atan2(way.y, way.x)
	var elbow := foot + Vector3(cos(base + lift), sin(base + lift), 0) * a
	span(arm[0], foot, elbow, 0.36)
	span(arm[1], elbow, wrist, 0.3)
	arm[2].position = foot; arm[3].position = elbow; arm[4].position = wrist
	scoop.position = bucket
	scoop.rotation.z = -tip_a
	held.scale = Vector3(0.72, 0.5, 0.95) * maxf(0.01, pow(full / ONE, 0.5))
func guide_dig() -> Vector3:
	if full > ONE * 0.75 or (hill.total() < all * 0.13 and full > 0.1) or (bucket.x > 3.6 and full > 0.05):
		if bucket.x < 3.7 and bucket.y < 2.0: return Vector3(bucket.x, 2.6, 0)
		return Vector3(4.2, 2.5, 0)
	var best := 0
	for i in hill.h.size(): if hill.h[i] > hill.h[best]: best = i
	var x := hill.x0 + best * hill.w - 0.35
	if absf(bucket.x - x) > 0.8 and bucket.y < hill.h[best] + 0.6: return Vector3(bucket.x, hill.h[best] + 1.2, 0)
	return Vector3(x, maxf(0.3, hill.h[best] - 0.2), 0) if absf(bucket.x - x) < 0.8 else Vector3(x, hill.h[best] + 1.0, 0)

# ---------------------------------------------------------------- the dump truck
var bed := 0.0
var bv := 0.0
var cargo := 1.0
const LOAD := 2.6
func make_pour() -> void:
	var dirt: String = how.dirt
	cx = 0.4
	# A wooden frame to fill
	for q in [[Vector3(2.1, 0.14, 1.5), Vector3(5.6, 0.28, 0.2)], [Vector3(2.1, 0.14, -1.3), Vector3(5.6, 0.28, 0.2)], [Vector3(4.9, 0.14, 0.1), Vector3(0.2, 0.28, 3.0)], [Vector3(-0.7, 0.14, 0.1), Vector3(0.2, 0.28, 3.0)]]: part(q[0], q[1], "b98147")
	part(Vector3(2.1, 0.06, 0.1), Vector3(5.4, 0.04, 2.7), "d8cfbd")
	pile = heap(-0.5, 4.8, 34, 0.1, dirt)
	pile.wide = 1.25
	grains(150, Color(dirt), 0.19)
	var load_: Node3D = car.model.get_node("BedPivot/DirtLoad")
	for n in load_.get_children(): n.material_override = PaperMat.new(Color(dirt), 0, 0.3)
	prize = stand(how.pic, Vector3(3.0, 0.2, 0.2), 1.6)
	prize.scale = Vector3.ONE * 0.01
func lip() -> Vector3: return Vector3(cx + 2.15, 1.05, 0)
func move_pour(dt: float) -> void:
	if pressed and over == 0:
		# Up tips the bed, and to the side drives the truck
		bv += clampf(at.y - was.y, -0.4, 0.4) * 5.0
		cx += clampf(at.x - was.x, -0.2, 0.2) * 0.8
	bv -= bv * minf(1, dt * 9)
	bed = clampf(bed + bv * dt, 0, 1)
	if over > 0: bed = move_toward(bed, 0, dt * 1.2)
	# The truck never drives into the heap behind it
	var free := 4.0
	for i in pile.h.size():
		if pile.h[i] > 0.5:
			free = pile.x0 + i * pile.w
			break
	cx = clampf(cx, -4.2, maxf(-4.2, minf(1.3, free - 2.2)))
	if bed > 0.32 and cargo > 0:
		var go := minf(cargo, dt * smoothstep(0.3, 1.0, bed) * 0.3)
		cargo -= go
		var p := lip()
		for i in 3:
			if randf() < go / dt * 1.6: throw(p + Vector3(randf_range(-0.1, 0.1), randf_range(-0.05, 0.25), randf_range(-0.8, 0.8)), Vector3(randf_range(0.6, 1.9) * (0.6 + bed), randf_range(-0.8, 0.2), randf_range(-0.2, 0.2)), 0.9)
		pile.add(p.x + randf_range(0.25, 1.05), go * LOAD)
		if noise <= 0:
			noise = 0.09
			Sound.play("knock", randf_range(0.4, 0.55))
			g.gm.haptic(7)
	fall(dt, func(b): return b.p.y < maxf(0.08, pile.height(b.p.x)))
	pile.slump(0.75)
	pile.draw()
	share = 1 - cargo
	if cargo <= 0.004 and over == 0: finish()
	var n: Node3D = car.model.get_node("BedPivot")
	n.rotation.x = -bed * 0.95
	var load_: Node3D = n.get_node("DirtLoad")
	load_.visible = cargo > 0.03
	load_.scale = Vector3(1, maxf(0.02, cargo), lerpf(0.55, 1.0, cargo))
	load_.position.z = -0.3 * (1 - cargo) * bed
	if over > 0:
		var u := minf(1, over * 1.5)
		prize.position = Vector3(3.0, pile.height(3.0) + absf(sin(over * 6)) * 0.2, 0.3)
		prize.scale = Vector3.ONE * maxf(0.01, u * (1 + 0.35 * sin(u * PI)))
func guide_pour() -> Vector3: return Vector3(at.x, at.y + 1.0, 0) if bed < 0.97 and at.y < 60 else Vector3(at.x - 0.06, at.y, 0)

# ---------------------------------------------------------------- driving on the ground: the bulldozer and the police car
var speed := 0.0
func drive(dt: float, most: float, reach: Vector4) -> void:
	var want := 0.0
	if pressed and over == 0:
		var way := Vector2(at.x - cx, at.z - cz)
		var ahead := Vector2(cos(turn), sin(turn))
		var far := way.length()
		if far > 0.5:
			var front := way.normalized().dot(ahead)
			# Something right behind it: back up instead of turning around on the spot
			var rear := false
			var to := (-way if rear else way).angle()
			if kind == "push":
				# The blade always looks at the yard. It leans into a lane, also while it backs up
				rear = at.x < cx - 0.3
				to = clampf(-way.y * 0.7 if rear else atan2(way.y, maxf(1.2, way.x)), -0.6, 0.6)
			turn += clampf(angle_difference(turn, to), -dt * 2.9, dt * 2.9) * clampf(absf(speed) * 0.7 + 0.35, 0, 1)
			want = most * clampf(far / 2.0, 0.25, 1) * (-0.8 if rear else maxf(0.25, front))
	speed = lerpf(speed, want, 1 - exp(-dt * 4.5))
	cx = clampf(cx + cos(turn) * speed * dt, reach.x, reach.y)
	cz = clampf(cz + sin(turn) * speed * dt, reach.z, reach.w)
	for h in hubs: h.rotation.x += speed * dt / 0.45
var hubs: Array = []
func find_hubs() -> void: hubs = car.model.find_children("*", "Node3D", true, false).filter(func(n): return n.has_meta("hub"))

func make_push() -> void:
	find_hubs()
	cx = -3.6
	for q in [[Vector3(5.4, 0.05, 0.2), Vector3(2.4, 0.05, 5.6), "e9b23b"], [Vector3(5.4, 0.06, 0.2), Vector3(2.1, 0.05, 5.2), "d9a02e"]]: part(q[0], q[1], q[2])
	for z in [-2.5, 2.9]: part(Vector3(5.4, 0.35, z), Vector3(2.5, 0.6, 0.2), "c4472d")
	part(Vector3(6.6, 0.35, 0.2), Vector3(0.2, 0.6, 5.6), "c4472d")
	var log_: bool = how.hues == LOGS
	for i in 6:
		var r := [0.5, 0.42, 0.55, 0.46, 0.52, 0.4][i] as float
		var n := Node3D.new()
		add_child(n)
		if log_:
			var b := part(Vector3.ZERO, Vector3(r * 1.3, r * 3.0, r * 1.3), how.hues[i % 3], 2, n)
			b.rotation.x = PI / 2
		else:
			part(Vector3.ZERO, Vector3(r * 2, r * 1.8, r * 2), how.hues[i % 3], 1, n)
			part(Vector3(r * 0.4, r * 0.3, r * 0.2), Vector3(r, r * 1.1, r * 1.2), how.hues[(i + 1) % 3], 1, n)
		var p := Vector3([0.4, 1.4, 2.5, 0.8, 1.9, 2.9][i], r * (0.65 if log_ else 0.85), [-1.5, -0.9, -1.7, 1.3, 1.8, 0.9][i])
		n.position = p
		things.append({n = n, r = r, v = Vector2.ZERO, home = false})
	prize = stand(how.pic, Vector3(1.6, 0.05, 0.2), 1.9)
	prize.scale = Vector3.ONE * 0.01
func move_push(dt: float) -> void:
	drive(dt, 3.0, Vector4(-4.6, 2.75, -1.7, 1.9))
	var ahead := Vector2(cos(turn), sin(turn))
	var side := ahead.orthogonal()
	var n_home := 0
	for q in things:
		var p := Vector2(q.n.position.x, q.n.position.z)
		var rel := p - Vector2(cx, cz)
		var f := rel.dot(ahead)
		var l := rel.dot(side)
		# The blade shoves, and the sides of the machine push away a little
		if absf(l) < 1.52 + q.r * 0.4 and f > 1.2 and f < 2.72 + q.r:
			var hit: float = 2.72 + q.r - f
			p += ahead * hit
			var along: float = maxf(speed, 0) + 0.4
			if q.v.dot(ahead) < along: q.v += ahead * (along - q.v.dot(ahead))
			q.v += side * l * dt * 1.2
			if noise <= 0 and speed > 0.4:
				noise = 0.22
				Sound.play("knock", randf_range(0.5, 0.75))
				g.gm.haptic(9)
				puff(Vector3(p.x, 0.1, p.y), "e6d6b0", 1)
		elif absf(l) < 1.25 + q.r and absf(f) < 1.9: p += side * signf(l + 0.001) * (1.25 + q.r - absf(l)) * minf(1, dt * 9)
		for o in things:
			if is_same(o, q): continue
			var d := p - Vector2(o.n.position.x, o.n.position.z)
			var gap: float = q.r + o.r - d.length()
			if gap > 0:
				var away := d.normalized() if d.length() > 0.01 else Vector2.RIGHT
				p += away * gap * 0.5
				o.n.position.x -= away.x * gap * 0.5
				o.n.position.z -= away.y * gap * 0.5
				var into: float = (q.v - o.v).dot(away)
				if into < 0:
					q.v -= away * into * 0.6
					o.v += away * into * 0.6
		q.v *= exp(-dt * (2.0 if p.x < 4.3 else 5.0))
		p += q.v * dt
		if p.y < -2.2 + q.r or p.y > 2.7 - q.r: q.v.y *= -0.4
		p.y = clampf(p.y, -2.2 + q.r, 2.7 - q.r)
		p.x = clampf(p.x, 0.0, 6.4 - q.r)
		var rolled := p - Vector2(q.n.position.x, q.n.position.z)
		q.n.position.x = p.x
		q.n.position.z = p.y
		if rolled.length() > 0.0005: q.n.basis = Basis(Vector3(rolled.y, 0, -rolled.x).normalized(), rolled.length() / q.r) * q.n.basis
		q.n.basis = q.n.basis.orthonormalized()
		if not q.home and p.x > 4.35:
			q.home = true
			cheer(q.n.position + Vector3(0, 0.5, 0))
			Sound.play("thud", 1.2)
		if q.home:
			n_home += 1
			q.v.x += dt * 1.2
	var blade: Node3D = car.model.get_node("BladePivot")
	blade.position.z = 2.0 + 0.06 * sin(t * 24) * clampf(absf(speed), 0, 1)
	share = n_home / 6.0 * 0.98
	if n_home == 6 and over == 0: finish()
	if over > 0:
		var u := minf(1, over * 1.5)
		cx = lerpf(cx, -3.6, 1 - exp(-dt * 2))
		cz = lerpf(cz, 0, 1 - exp(-dt * 2))
		turn = lerp_angle(turn, 0, 1 - exp(-dt * 3))
		prize.scale = Vector3.ONE * maxf(0.01, u * (1 + 0.35 * sin(u * PI)))
func guide_push() -> Vector3:
	var best := {}
	for q in things: if not q.home and (best.is_empty() or q.n.position.x < best.n.position.x): best = q
	if best.is_empty(): return Vector3(cx, 0, cz)
	var p: Vector3 = best.n.position
	var z := clampf(p.z, -1.7, 1.9)
	if absf(cz - z) < 0.9 and cx < p.x - 1.7 and absf(angle_difference(turn, 0)) < 0.45: return Vector3(5.0, 0, z)
	if cx > p.x - 2.6: return Vector3(minf(p.x - 3.4, cx - 1.6), 0, cz)
	return Vector3(cx + 1.6, 0, z)

var friends := 0
var trail: Array = []
func make_lead() -> void:
	find_hubs()
	cx = -3.4
	var spots := [Vector3(0.1, 0.05, -1.5), Vector3(1.5, 0.05, 1.9), Vector3(3.2, 0.05, -1.4), Vector3(4.6, 0.05, 1.6)]
	for i in 4:
		var n := stand(how.get("mix", [how.pic])[i % how.get("mix", [how.pic]).size()], spots[i], 1.15)
		things.append({n = n, on = -1, hop = 0.0})
	prize = stand(how.home, Vector3(5.6, 0.05, -1.6), 2.6)
	part(Vector3(5.0, 0.055, 0.2), Vector3(1.8, 0.05, 1.8), "e9b23b", 2)
	trail = [Vector2(cx - 6, 0), Vector2(cx, 0)]
## A spot some way back on the road that was driven.
func behind(far: float) -> Vector2:
	var p := Vector2(cx, cz)
	for i in range(trail.size() - 1, -1, -1):
		var q: Vector2 = trail[i]
		var d := p.distance_to(q)
		if d >= far: return p.lerp(q, far / maxf(d, 0.001))
		far -= d
		p = q
	return p
func move_lead(dt: float) -> void:
	drive(dt, 4.4, Vector4(-4.8, 5.2, -2.1, 2.6))
	var here := Vector2(cx, cz)
	if here.distance_to(trail[-1]) > 0.15:
		trail.append(here)
		if trail.size() > 160: trail.pop_front()
	for q in things:
		var p := Vector2(q.n.position.x, q.n.position.z)
		var pic: Node3D = q.n.get_node("Pic")
		if q.on < 0:
			pic.rotation.z = sin(t * 4 + p.x) * 0.08
			if p.distance_to(here) < 2.05 and over == 0:
				q.on = friends
				friends += 1
				q.hop = 1.0
				Sound.play("jump", 1.0 + friends * 0.1)
				Sound.say(["n_%d" % friends])
				g.gm.haptic(16)
		else:
			var to := behind(2.35 + q.on * 1.05)
			var go := (to - p) * (1 - exp(-dt * 5.5))
			go = go.limit_length(dt * 7)
			p += go
			var fast := go.length() / maxf(dt, 0.001)
			pic.rotation.z = sin(t * 13 + q.on) * 0.12 * clampf(fast, 0, 1)
			q.n.position = Vector3(p.x, 0.05 + absf(sin(t * 9 + q.on)) * 0.14 * clampf(fast, 0, 1), p.y)
			if absf(go.x) > 0.004: pic.flip_h = go.x > 0
		q.hop = maxf(0, q.hop - dt * 2.2)
		q.n.position.y = maxf(q.n.position.y, 0.05 + sin(q.hop * PI) * 0.9)
		if over > 0: q.n.position.y = 0.05 + absf(sin(over * 8 + q.on)) * 0.5
	share = friends / 4.0 * 0.8
	if friends == 4 and here.distance_to(Vector2(4.6, 0.2)) < 1.1 and over == 0: finish()
func guide_lead() -> Vector3:
	var best := {}
	for q in things: if q.on < 0 and (best.is_empty() or q.n.position.distance_to(Vector3(cx, 0, cz)) < best.n.position.distance_to(Vector3(cx, 0, cz))): best = q
	return best.n.position if not best.is_empty() else Vector3(4.9, 0, 0.2)

# ---------------------------------------------------------------- one by one to the other side
func make_flock() -> void:
	cx = -4.1
	part(Vector3(0.6, 0.06, 0.2), Vector3(4.4, 0.05, 6.6), "546982")
	for z in [-2.4, -1.0, 0.4, 1.8, 3.0]: part(Vector3(0.6, 0.09, z), Vector3(0.16, 0.02, 0.8), "fbf3e0")
	if how.has("water"):
		part(Vector3(4.7, 0.06, 0.2), Vector3(4.3, 0.06, 6.0), "57879a", 2)
		part(Vector3(4.7, 0.08, 0.2), Vector3(3.9, 0.06, 5.4), "8fc0c4", 2)
	else:
		part(Vector3(4.7, 0.06, 0.2), Vector3(4.3, 0.06, 6.0), "4e7f4b", 2)
		part(Vector3(4.7, 0.08, 0.2), Vector3(3.9, 0.06, 5.4), "8fbf7a", 2)
	for i in 5:
		var p := Vector3([-0.7, 0.7, 1.9, 0.0, 1.5][i], 0.05, [-1.4, -0.2, -1.5, 1.6, 2.0][i])
		things.append({n = stand(how.pic, p, 1.25), from = p, to = Vector3([3.9, 5.5, 4.75, 3.7, 5.7][i], 0.1, [-1.5, -1.1, 0.35, 1.7, 1.9][i]), u = -1.0})
func tap_flock() -> void:
	var best := {}
	for q in things:
		if q.u >= 0: continue
		var d: float = seen(q.n.position + Vector3(0, 0.6, 0)).distance_to(ui_at)
		if d < 92 and (best.is_empty() or d < seen(best.n.position + Vector3(0, 0.6, 0)).distance_to(ui_at)): best = q
	if best.is_empty(): return
	friends += 1
	best.u = 0.0
	best.no = friends
	number(friends, Vector3(0, 1.75, 0), 72, best.n)
	Sound.play("jump", 0.9 + friends * 0.08)
	Sound.say(["n_%d" % friends])
	g.gm.haptic(16)
func move_flock(dt: float) -> void:
	var there := 0
	for q in things:
		var pic: Node3D = q.n.get_node("Pic")
		if q.u < 0:
			pic.rotation.z = sin(t * 3.2 + q.from.x * 2) * 0.07
			continue
		if q.u < 1:
			var before: float = q.u
			q.u = minf(1, q.u + dt * 0.95)
			# Three hops over
			var hop: float = absf(sin(q.u * PI * 3))
			q.n.position = (q.from as Vector3).lerp(q.to, q.u) + Vector3(0, hop * 0.85, 0)
			pic.rotation.z = sin(q.u * PI * 6) * 0.14
			pic.scale = Vector3(1 + (0.18 if hop < 0.2 else 0.0), 1 - (0.16 if hop < 0.2 else 0.0), 1)
			if int(before * 3) != int(q.u * 3) and q.u < 1: Sound.play("tap", 1.2)
			if q.u >= 1:
				if how.has("water"):
					Sound.play("splash", 1.3)
					puff(q.to + Vector3(0, 0.2, 0), "8fc0c4", 5)
				else: puff(q.to + Vector3(0, 0.2, 0), "8fbf7a", 4)
		else:
			there += 1
			pic.scale = Vector3.ONE
			q.n.position.y = 0.1 + (sin(t * 2.4 + q.no) * 0.05 if over == 0 else absf(sin(over * 8 + q.no)) * 0.4)
			pic.rotation.z = sin(t * 1.8 + q.no) * 0.05
	share = friends / 5.0 * 0.95
	if there == 5 and over == 0: finish()
func guide_flock() -> Vector3:
	for q in things: if q.u < 0: return q.n.position + Vector3(0, 0.5, 0)
	return Vector3(4.5, 0.5, 0)

# ---------------------------------------------------------------- the mail
var parcel: Node3D
var turn_n := 1
var pv := Vector3.ZERO
var free_ := false           # it flies
var tag: Label3D
func make_mail() -> void:
	cx = -4.0
	var order := [1, 2, 3, 4]
	order.shuffle()
	for i in 4:
		var x := -0.5 + i * 1.85
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(x, 0, 0)
		part(Vector3(0, 0.6, 0), Vector3(0.2, 1.2, 0.2), "6b4430", 0, n)
		var hue_: String = ["2f5d8a", "c4472d", "4e7f4b", "7a3e5d"][i]
		part(Vector3(0, 1.5, 0), Vector3(1.15, 0.8, 0.9), hue_, 0, n)
		part(Vector3(0, 1.92, 0), Vector3(1.15, 0.9, 0.9), hue_, 2, n).rotation = Vector3(PI / 2, 0, 0)
		var flag := Node3D.new()
		flag.position = Vector3(0.64, 1.5, 0.1)
		n.add_child(flag)
		part(Vector3(0, 0.3, 0), Vector3(0.08, 0.7, 0.08), "fbf3e0", 0, flag)
		part(Vector3(0, 0.55, 0.14), Vector3(0.09, 0.24, 0.36), "e9b23b", 0, flag)
		flag.rotation.x = PI / 2
		number(order[i], Vector3(0, 1.62, 0.55), 84, n)
		things.append({n = n, no = order[i], flag = flag, full = false, jig = 0.0, mouth = Vector3(x, 1.65, 0)})
	parcel = Node3D.new()
	add_child(parcel)
	part(Vector3.ZERO, Vector3(0.78, 0.56, 0.5), "d3b083", 0, parcel)
	part(Vector3(0, 0, 0), Vector3(0.8, 0.58, 0.12), "c4472d", 0, parcel)
	tag = number(1, Vector3(0, 0.05, 0.4), 64, parcel)
	parcel.position = rest()
	prize = stand(how.pic, Vector3(4.9, 0.05, -1.3), 1.5)
func rest() -> Vector3: return Vector3(-2.0, 2.3, 0)
func box_of(v: int) -> Dictionary:
	for q in things: if q.no == v: return q
	return {}
func drop_mail() -> void:
	if turn_n > 4: return
	free_ = true
	pv = pv.limit_length(9)
	var to: Vector3 = box_of(turn_n).mouth
	# A throw in the right direction finds its way
	if parcel.position.distance_to(to) < 1.2 or (pv.length() > 2.5 and pv.normalized().dot((to - parcel.position).normalized()) > 0.8):
		var far := parcel.position.distance_to(to)
		var u := clampf(far / 6.0, 0.18, 0.6)
		pv = (to - parcel.position) / u + Vector3(0, 0.5 * G * u, 0)
func move_mail(dt: float) -> void:
	if turn_n <= 4 and over == 0:
		if pressed:
			free_ = false
			var to := Vector3(clampf(at.x, -3, 5.6), clampf(at.y, 0.4, 5), 0.35)
			var go := (to - parcel.position) * (1 - exp(-dt * 13))
			parcel.position += go
			pv = pv.lerp(go / maxf(dt, 0.001), 0.3)
			parcel.rotation.z = lerpf(parcel.rotation.z, clampf(-pv.x * 0.05, -0.5, 0.5), 0.2)
			# Close to a house it can simply be let in
			var near := box_of(turn_n)
			near.jig = maxf(near.jig, 0.25) if parcel.position.distance_to(near.mouth) < 1.0 else near.jig
		elif free_:
			pv.y -= G * dt
			parcel.position += pv * dt
			parcel.rotation.z -= pv.x * dt * 0.6
			for q in things:
				if parcel.position.distance_to(q.mouth) > 0.62: continue
				if q.no == turn_n:
					post(q)
					return
				if q.jig <= 0:
					# Not this house: it hops off again
					q.jig = 0.6
					pv = Vector3(-2.0, 4.0, 0)
					Sound.play("boing", 0.8)
			if parcel.position.y < 0.35:
				parcel.position.y = 0.35
				if pv.y < -1.5: Sound.play("knock", 0.8)
				pv = Vector3(pv.x * 0.5, -pv.y * 0.35, 0)
				if pv.length() < 0.8:
					free_ = false
					pv = Vector3.ZERO
		elif parcel.position.y > 0.6 and parcel.position.distance_to(rest()) > 0.05: parcel.position = parcel.position.lerp(rest(), 1 - exp(-dt * 5))
		else: parcel.rotation.z = lerpf(parcel.rotation.z, sin(t * 3) * 0.08, 0.1)
	for q in things:
		q.jig = maxf(0, q.jig - dt * 1.6)
		q.n.rotation.z = sin(q.jig * 26) * 0.12 * q.jig
		q.flag.rotation.x = lerpf(q.flag.rotation.x, 0.0 if q.full else PI / 2, 1 - exp(-dt * 9))
		if over > 0: q.n.position.y = absf(sin(over * 7 + q.no)) * 0.22
	share = (turn_n - 1) / 4.0 * 0.98
func post(q: Dictionary) -> void:
	q.full = true
	q.jig = 1.0
	free_ = false
	pressed = false
	turn_n += 1
	Sound.play("ding", 0.8 + turn_n * 0.1)
	cheer(q.mouth + Vector3(0, 0.8, 0))
	if turn_n > 4:
		parcel.hide()
		finish()
		return
	parcel.position = rest() + Vector3(-1, 0, 0)
	parcel.rotation.z = 0
	pv = Vector3.ZERO
	at = rest()
	tag.text = str(turn_n)
	Sound.say(["n_%d" % turn_n])
func guide_mail() -> Vector3: return box_of(mini(turn_n, 4)).mouth

# ---------------------------------------------------------------- the doctor
const CURE := ["🩹", "🧊", "💧"]
func make_heal() -> void:
	cx = -4.2
	var x := 2.7
	var c: String = how.get("shirt", "2f5d8a")
	var cat: bool = how.pic == "🐱"
	# A bench in the shade, and the patient on it
	part(Vector3(x, 0.45, -0.1), Vector3(4.0, 0.3, 1.5), "fbf3e0")
	part(Vector3(x, 0.26, -0.1), Vector3(3.3, 0.16, 1.3), "c4472d")
	for s in [-1, 1]: part(Vector3(x + s * 1.5, 0.15, 0.3), Vector3(0.16, 0.3, 0.16), "59606e")
	tie = Node3D.new()
	add_child(tie)
	tie.position = Vector3(x, 0.6, 0)
	tie.scale = Vector3.ONE * 1.3
	part(Vector3(0, 0.55, 0), Vector3(1.05, 1.15, 0.62), c, 0, tie)
	var skin := "e9b23b" if cat else "d3a07a"
	for s in [-1, 1]:
		rod(Vector3(s * 0.5, 0.95, 0.05), Vector3(s * 1.05, 0.42, 0.3), 0.26, c, tie)
		part(Vector3(s * 1.1, 0.36, 0.34), Vector3(0.3, 0.3, 0.3), skin, 1, tie)
		rod(Vector3(s * 0.28, 0.1, 0.1), Vector3(s * 0.42, 0.06, 0.85), 0.34, "3d4350" if not cat else skin, tie)
		rod(Vector3(s * 0.42, 0.06, 0.85), Vector3(s * 0.46, -0.5, 0.95), 0.28, skin, tie)
		part(Vector3(s * 0.48, -0.55, 1.05), Vector3(0.34, 0.2, 0.5), "c4472d" if not cat else skin, 0, tie)
	var head := stand(how.pic, Vector3.ZERO, 1.7)
	remove_child(head)
	tie.add_child(head)
	head.name = "Head"
	head.position = Vector3(0, 1.0, 0.1)
	for n in head.get_children(): if n is MeshInstance3D: n.hide()
	# A tray with what helps
	part(Vector3(-0.9, 0.62, 0.3), Vector3(2.9, 0.12, 0.9), "8fc0c4")
	for s in [-1, 1]: part(Vector3(-0.9 + s * 1.2, 0.3, 0.3), Vector3(0.16, 0.6, 0.16), "59606e")
	var spots := [Vector3(0.36, 2.2, 0.9), Vector3(-1.06, 0.5, 0.85), Vector3(0.46, 0.02, 1.35)]
	for i in 3:
		var pic: String = "🩹" if how.has("same") else CURE[i]
		var home := Vector3(-1.85 + i * 0.95, 0.7, 0.4)
		var n := stand(pic, home, 0.95)
		var spot: Vector3 = tie.position + spots[i] * 1.3
		var mark := Node3D.new()
		add_child(mark)
		mark.position = spot
		for k in 2: part(Vector3(0, 0, k * 0.02), Vector3(0.52 - k * 0.2, 0.52 - k * 0.2, 0.05), ["e4848e", "c4472d"][k], 1, mark)
		# A pale picture of what is needed there
		var want := stand(pic, spot + Vector3([0.95, -0.85, 0.95][i], -0.35, 0), 0.8)
		part(Vector3(0, 0.34, -0.06), Vector3(0.86, 0.86, 0.04), "fbf3e0", 1, want)
		things.append({n = n, home = home, spot = spot, mark = mark, want = want, v = Vector3.ZERO, done = false, u = 0.0})
	prize = tie
func next_heal() -> int:
	if got >= 0: return got
	for i in things.size(): if not things[i].done: return i
	return -1
func tap_heal() -> void:
	got = -1
	var best := 1.5
	for i in things.size():
		if things[i].done: continue
		var d: float = seen(things[i].n.position + Vector3(0, 0.45, 0)).distance_to(ui_at) / 90.0
		if d < best:
			best = d
			got = i
	if g.gm.profile.hold and got < 0: got = next_heal()
	if got >= 0: Sound.play("pop", 1.2)
func drop_heal() -> void:
	if got >= 0 and not things[got].done: things[got].v = Vector3(0, 1.5, 0)
	got = -1
func move_heal(dt: float) -> void:
	var n := 0
	for i in things.size():
		var q: Dictionary = things[i]
		var pic: Node3D = q.n.get_node("Pic")
		if q.done:
			n += 1
			q.u = minf(1, q.u + dt * 5)
			q.n.position = q.n.position.lerp(q.spot + Vector3(0, -0.3, 0.12), 1 - exp(-dt * 14))
			q.n.scale = Vector3.ONE * (0.72 + 0.3 * sin(q.u * PI))
			pic.rotation.z = lerpf(pic.rotation.z, 0.3, dt * 8)
			q.mark.scale = Vector3.ONE * maxf(0.01, 1 - q.u)
			q.want.visible = false
			continue
		q.mark.scale = Vector3.ONE * (1 + 0.14 * sin(t * 6 + i))
		q.want.position.y += cos(t * 3 + i) * dt * 0.08
		if i == got and pressed:
			# In front of everybody, and still right under the finger
			var to := Vector3(at.x, at.y - 0.45 + 1.9 * tan(deg_to_rad(-TILT)), 1.9)
			var was_ := q.n.position as Vector3
			q.n.position = was_.lerp(to, 1 - exp(-dt * 14))
			q.v = (q.n.position - was_) / maxf(dt, 0.001)
			pic.rotation.z = lerpf(pic.rotation.z, clampf(-q.v.x * 0.07, -0.6, 0.6), 0.2)
			if seen(q.n.position + Vector3(0, 0.45, 0)).distance_to(seen(q.spot)) < 58:
				q.done = true
				got = -1
				Sound.play("ding", 0.9 + n * 0.12)
				cheer(q.spot)
				# The next thing is picked up with a new touch
				pressed = false
		else:
			# It swings back onto the tray
			q.v += ((q.home - q.n.position) * 60.0 - q.v * 9.0) * dt
			q.n.position += q.v * dt
			pic.rotation.z = lerpf(pic.rotation.z, 0, dt * 8)
	var head: Node3D = tie.get_node("Head/Pic")
	head.rotation.z = sin(t * 1.7) * 0.05 * (3 - n) + (sin(over * 9) * 0.12 if over > 0 else 0.0)
	tie.position.y = 0.6 + (absf(sin(over * 7)) * 0.25 if over > 0 else sin(t * 2) * 0.012)
	if over > 0: for q in things: q.n.position.y += absf(sin(over * 7)) * 0.03
	share = n / 3.0 * 0.98
	if n == 3 and over == 0: finish()
func guide_heal() -> Vector3:
	var i := next_heal()
	if i < 0: return at
	# The same place on the screen, on the wall the finger moves along
	var p: Vector3 = things[i].spot
	return Vector3(p.x, p.y - p.z * tan(deg_to_rad(-TILT)), 0)

# ---------------------------------------------------------------- water
var aim := Vector3(1.5, 1, 0)
var level := 0.0
var water: MeshInstance3D
var wet_n := 0
func make_hose() -> void:
	grains(150, Color("7dbbe0") if not how.has("foam") else Color("f4f8fa"), 0.17, true)
	if how.has("pool"):
		for q in [[Vector3(2.6, 0.45, 1.5), Vector3(4.4, 0.9, 0.2)], [Vector3(2.6, 0.45, -1.4), Vector3(4.4, 0.9, 0.2)], [Vector3(4.8, 0.45, 0.05), Vector3(0.2, 0.9, 3.0)], [Vector3(0.4, 0.45, 0.05), Vector3(0.2, 0.9, 3.0)]]: part(q[0], q[1], "f29bb8" if q[1].x > 1 else "e9b23b")
		water = part(Vector3(2.6, 0.05, 0.05), Vector3(4.2, 0.1, 2.8), "57a0c4")
		prize = stand("🦆", Vector3(2.6, 0.1, 0.2), 1.2)
	else:
		for i in int(how.n):
			var x: float = 0.4 + i * 4.4 / (how.n - 1.0)
			var z: float = [-0.5, 0.6, -0.3, 0.5, -0.6][i]
			var q := {x = x, z = z, life = 1.0, out = false}
			if how.has("foam"):
				part(Vector3(x, 0.07, z), Vector3(1.0, 0.04, 0.9), "59606e", 2)
				q.n = part(Vector3(x, 0.1, z), Vector3.ONE * 0.05, "fbf3e0", 1)
			else:
				for k in 3: rod(Vector3(x - 0.45, 0.12, z + (k - 1) * 0.22), Vector3(x + 0.45, 0.16, z - (k - 1) * 0.22), 0.18, LOGS[k])
				q.n = stand("🔥", Vector3(x, 0.12, z), 1.5)
			things.append(q)
		if how.has("foam"):
			part(Vector3(0.6, 0.06, 0.2), Vector3(12.0, 0.04, 3.6), "8d867b")
			prize = stand("✈", Vector3(9.0, 0.6, -0.9), 2.4)
			prize.hide()
	if flying:
		cx = 0.0
func nozzle() -> Vector3:
	if flying: return Vector3(hang.x, 2.2, 0)
	return node_at(car.model.get_node("LadderPivot"), Vector3(0, 0.2, 4.0))
func move_hose(dt: float) -> void:
	var on: bool = pressed and over == 0
	if on: aim = aim.lerp(Vector3(clampf(at.x, -0.4, 5.4), clampf(at.y, 0.0, 3.0), 0), 1 - exp(-dt * 9))
	if flying:
		hang.x += (aim.x - hang.x) * (1 - exp(-dt * 3.4))
		cx = hang.x
		cz = 0
	else:
		var l: Node3D = car.model.get_node("LadderPivot")
		l.rotation = Vector3(-clampf(0.12 + (aim.x + aim.y) * 0.055, 0.1, 0.55), 0, 0)
	if on:
		var n := nozzle()
		n.z = 0
		for i in 2:
			if randf() > dt * 55: continue
			var to := aim + Vector3(randf_range(-0.22, 0.22), 0, randf_range(-0.6, 0.6))
			if flying: throw(n + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), Vector3(randf_range(-0.3, 0.3), -2.0, to.z), 1.2)
			else:
				var u := 0.32 + n.distance_to(to) * 0.075
				throw(n, (to - n) / u + Vector3(0, 0.5 * G * u, 0), 1.5)
		if noise <= 0:
			noise = 0.34
			Sound.play("splash", randf_range(1.2, 1.5))
	fall(dt, func(b): return wet(b))
	if how.has("pool"):
		var high := lerpf(0.06, 0.82, level)
		water.position.y = high * 0.5
		water.scale.y = high
		prize.position = Vector3(2.6 + sin(t * 0.8) * 0.8, high + sin(t * 2.6) * 0.04, 0.3)
		prize.rotation.z = sin(t * 2.1) * 0.07
		share = level * 0.98
		if level >= 1 and over == 0: finish()
		return
	var out := 0
	for q in things:
		if how.has("foam"): q.n.scale = Vector3(1.25, 0.6, 1.1) * maxf(0.04, pow(1 - q.life, 0.5))
		else:
			var flick := 1 + 0.1 * sin(t * 13 + q.x * 5) + 0.06 * sin(t * 21 + q.x)
			q.n.scale = Vector3(1.0 / sqrt(flick), flick, 1) * maxf(0.01, 0.25 + q.life * 0.75) if q.life > 0 else Vector3.ONE * 0.01
			q.n.get_node("Pic").rotation.z = sin(t * 7 + q.x) * 0.06
		if q.life <= 0:
			out += 1
			if not q.out:
				q.out = true
				cheer(Vector3(q.x, 0.8, q.z))
				puff(Vector3(q.x, 0.4, q.z), "e9f0f2", 6)
	var sum := 0.0
	for q in things: sum += 1 - maxf(0, q.life)
	share = sum / things.size() * 0.98
	if out == things.size() and over == 0: finish()
	if over > 0 and how.has("foam"):
		prize.show()
		prize.position = Vector3(lerpf(9.0, 1.6, smoothstep(0, 1, over / 1.2)), 0.35, 1.2)
func wet(b: Dictionary) -> bool:
	if how.has("pool"):
		var high := lerpf(0.06, 0.82, level)
		if b.p.y < high and b.p.x > 0.5 and b.p.x < 4.7:
			level = minf(1, level + 0.0042)
			wet_n += 1
			if wet_n % 14 == 0: puff(Vector3(b.p.x, high + 0.2, b.p.z), "8fc0c4", 2)
			return true
		return b.p.y < 0.05
	for q in things:
		if q.life > 0 and absf(b.p.x - q.x) < 0.62 and b.p.y < (0.2 if how.has("foam") else 1.1):
			q.life -= 0.05
			if q.life <= 0: q.life = 0.0
			wet_n += 1
			if wet_n % 9 == 0: puff(Vector3(q.x, 0.6, q.z), "e9f0f2", 1)
			return true
	return b.p.y < 0.05
func guide_hose() -> Vector3:
	if how.has("pool"): return Vector3(2.6 + sin(t) * 1.2, 0.5, 0)
	for q in things: if q.life > 0: return Vector3(q.x, 0.4 if not how.has("foam") else 0.1, 0)
	return aim
