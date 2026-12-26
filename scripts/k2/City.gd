extends "res://scripts/Act.gd"
## Block City: small shapes fill a bigger one, and what was built becomes a block for the next thing. Then towers, from the ground up.
const HUE := {tri = "4e7f4b", rhombus = "2f5d8a", trap = "c4472d", hex = "e9b23b", square = "d9692a", corner = "2a7f7a", rect = "7a3e5d", quarter = "b0476a", half = "57879a", house = "c4472d"}
var cells: Array = []
var used: Array = []         # which piece covers each cell, or -1
var laid: Array = []         # {piece, cells, t}
var held := ""
var drag := false
var from := Vector2.ZERO
var ghost := Vector2.ZERO
var last_way: Array = []     # the pieces used last time, for "another way"
var tower: Array = []        # {k, y, t}
var falling := {}

func recipe() -> Array: return Kit.city((level - 1) % 6 + 1, salt)
func fact() -> String: return "putting shapes together"
func words() -> String:
	if q.kind == "tower": return "Build this tower"
	if q.other and stage == "play": return "Now another way!"
	var n: String = {half_circle = "half circle", wall = "big square", window = "window", star = "star", street = "street", honeycomb = "honeycomb"}.get(q.shape, q.shape)
	return ("Fill the " + n) if stage == "play" else "You filled the %s!" % n

func begin(i: int) -> void:
	setup(i)
	held = ""
	drag = false
	laid = []
	tower = []
	falling = {}
	if q.kind == "fill":
		cells = Kit.cells(q.shape)
		used = cells.map(func(_c): return -1)
	build()

# ---------------------------------------------------------------- where things are
func bounds() -> Rect2:
	var r := Rect2(cells[0].pts[0], Vector2.ZERO)
	for c in cells: for p in c.pts: r = r.expand(p)
	return r

func room() -> Rect2: return Rect2(size.x * 0.5 - 330 + (40 if beast else 0), 172, 660, ground - 186)

func unit() -> float:
	var b := bounds()
	return minf(minf(room().size.x / b.size.x, (room().size.y - (30 if not on_ground() else 0)) / b.size.y), 168)

func spot(p: Vector2) -> Vector2:
	var b := bounds()
	# Houses stand on the ground. Other shapes lie on the board.
	if on_ground(): return Vector2(room().get_center().x + (p.x - b.get_center().x) * unit(), ground + 4 + (p.y - b.end.y) * unit())
	return room().get_center() + (p - b.get_center()) * unit()

func on_ground() -> bool: return q.shape in ["house", "street"]

func tray(i: int) -> Rect2:
	var n: int = q.tray.size()
	var w := minf(190, (size.x - 120) / n - 16)
	return Rect2(size.x / 2 + (i - n / 2.0) * (w + 16) + 8, size.y - 140, w, 126)

func center_of(list: Array) -> Vector2:
	var c := Vector2.ZERO
	for i in list: for p in cells[i].pts: c += p / cells[i].pts.size()
	return c / list.size()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: ghost = e.position
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	ghost = e.position
	if e.pressed: down(e.position)
	elif drag:
		drag = false
		if e.position.distance_to(from) > 24: drop(e.position)

func down(p: Vector2) -> void:
	if beast and beast.touches(p, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	for i in q.tray.size(): if tray(i).has_point(p):
		held = q.tray[i]
		drag = true
		from = p
		Sound.play("pop", 1.2)
		if q.kind == "tower": Sound.say(["ci_s_" + held])
		return
	if held != "": return drop(p)
	# A tap on a piece takes it out again
	for i in cells.size(): if used[i] >= 0 and Geometry2D.is_point_in_polygon(p, outline([i])):
		take(used[i])
		return

func take(k: int) -> void:
	laid.remove_at(k)
	for i in used.size(): used[i] = -1 if used[i] == k else used[i] - 1 if used[i] > k else used[i]
	Sound.play("minus")

func over(p: Vector2) -> bool: return room().grow(30).has_point(p) and p.y < size.y - 150

func drop(p: Vector2) -> void:
	if not over(p):
		if drag == false and not tray_has(p): held = ""
		return
	if q.kind == "tower": return stack(held)
	var best: Array = []
	var far := unit() * 1.1
	for s in Kit.places(cells, held):
		if s.any(func(i): return used[i] >= 0): continue
		var d := spot(center_of(s)).distance_to(p)
		if d < far:
			far = d
			best = s
	if best.is_empty():
		# Is there room for one like it anywhere? Then it was only dropped in the wrong spot.
		var some: bool = Kit.places(cells, held).any(func(s): return s.all(func(i): return used[i] < 0))
		miss(["ci_near" if some else "ci_nofit"], "Not there. Look for a gap like it." if some else "That one does not fit here.", "fits" if not some else "")
		held = ""
		return
	lay(held, best)

func tray_has(p: Vector2) -> bool:
	for i in q.tray.size(): if tray(i).has_point(p): return true
	return false

func lay(piece: String, where: Array) -> void:
	for i in where: used[i] = laid.size()
	laid.append({piece = piece, cells = where, t = 0.0})
	Sound.play("thud", 1.2)
	buzz()
	burst(spot(center_of(where)), 6, 0.5, [HUE[piece]])
	if used.any(func(u): return u < 0): return
	held = ""
	var way: Array = laid.map(func(l): return l.piece)
	way.sort()
	if q.other and way == last_way:
		miss(["ci_sameway"], "Same pieces as before. Try other ones!", "")
		laid = []
		used = cells.map(func(_c): return -1)
		return
	last_way = way
	burst(room().get_center(), 26, 1.0)
	right("yes%d" % (round_i % 3), "", 3.2)
	Sound.say(["yes%d" % (round_i % 3), "ci_made", "ci_streetmade" if q.shape == "street" else "ci_" + q.shape])

# ---------------------------------------------------------------- towers
static func tall(k: String) -> float: return {cube = 104.0, box = 74.0, cylinder = 104.0, cone = 112.0}[k]
static func wide(k: String) -> float: return {cube = 104.0, box = 176.0, cylinder = 100.0, cone = 104.0}[k]

func high() -> float: return tower.reduce(func(s, x): return s + tall(x.k) * fit(), 0.0)
func fit() -> float:
	var h: float = q.plan.reduce(func(s, k): return s + tall(k), 0.0)
	return minf(1.0, (ground - 190) / h)

func stack(k: String) -> void:
	var want: String = q.plan[tower.size()]
	held = ""
	if k != want:
		falling = {k = k, t = 0.0, y = high()}
		miss(["ci_point" if k == "cone" else "ci_look", "ci_s_" + want], "Nothing can stand on a point!" if k == "cone" else "Look at the picture.", "")
		return
	tower.append({k = k, y = high(), t = 0.0})
	Sound.play("thud", 0.9)
	buzz(20)
	if tower.size() == q.plan.size():
		right("yes%d" % (round_i % 3), "What a tower!", 2.8)
		Sound.say(["yes%d" % (round_i % 3), "ci_towerdone"])

func _process(d: float) -> void:
	super(d)
	for l in laid: l.t += d
	for l in tower: l.t += d
	if falling: falling.t += d

# ---------------------------------------------------------------- drawing
## The edge around some cells, as one shape on the screen.
func outline(list: Array, at := Callable()) -> PackedVector2Array:
	var put: Callable = at if at.is_valid() else spot
	var edges: Array = []
	for i in list:
		var p: Array = cells[i].pts
		for j in p.size():
			var a: Vector2 = p[j]
			var b: Vector2 = p[(j + 1) % p.size()]
			var twin := -1
			for k in edges.size(): if edges[k][0].distance_to(b) < 0.01 and edges[k][1].distance_to(a) < 0.01 or edges[k][0].distance_to(a) < 0.01 and edges[k][1].distance_to(b) < 0.01: twin = k
			if twin >= 0: edges.remove_at(twin)
			else: edges.append([a, b])
	var out := PackedVector2Array()
	if edges.is_empty(): return out
	var tip: Vector2 = edges[0][1]
	out.append(put.call(edges[0][0]))
	out.append(put.call(tip))
	edges.remove_at(0)
	while edges.size():
		var hit := false
		for k in edges.size():
			for s in 2: if not hit and edges[k][s].distance_to(tip) < 0.01:
				tip = edges[k][1 - s]
				edges.remove_at(k)
				out.append(put.call(tip))
				hit = true
			if hit: break
		if not hit: break
	if out.size() > 3 and out[0].distance_to(out[-1]) < 0.5: out.remove_at(out.size() - 1)
	return out

## One loose piece, drawn around c. Its shape comes from the first place it would fit in a shape that has one.
static func home(piece: String) -> String:
	return {tri = "hexagon", rhombus = "hexagon", trap = "hexagon", hex = "honeycomb", square = "square", corner = "square", rect = "rectangle", quarter = "circle", half = "half_circle", house = "house"}[piece]

func loose(piece: String, c: Vector2, s: float, alpha := 1.0) -> void:
	var was := cells
	cells = Kit.cells(home(piece))
	var put: Array = Kit.places(cells, piece)
	var list: Array = put[0]
	if piece == "trap": for x in put: if absf(center_of(x).y - center_of([x[0]]).y) < 0.2 and center_of(x).y < 0.8: list = x
	var m := center_of(list)
	var r := Rect2(cells[list[0]].pts[0], Vector2.ZERO)
	for i in list: for p in cells[i].pts: r = r.expand(p)
	m = r.get_center()
	var pts := outline(list, func(p): return c + (p - m) * s)
	cells = was
	Geo.cut(self, pts, Color(Color(HUE[piece]), alpha), 5)
	if piece == "house": door(c + Vector2(0, s), s)

func door(foot: Vector2, s: float) -> void:
	draw_rect(Rect2(foot + Vector2(-0.18, -0.62) * s, Vector2(0.36, 0.62) * s), Color("5b3f4a"))
	for k in [-1, 1]: draw_rect(Rect2(foot + Vector2(k * 0.62 - 0.17, -0.72) * s, Vector2(0.34, 0.32) * s), Color("f6d68a"))

func draw_fill() -> void:
	var u := unit()
	if not on_ground(): Art.panel(self, room().grow_individual(30, 4, 30, 8), Color("4f7f78"))
	var out: Array = []
	var groups: Array = []
	for c in cells: if not groups.has(c.group): groups.append(c.group)
	var whole: Array = [range(cells.size())] if q.shape != "street" else groups.map(func(g): return range(cells.size()).filter(func(i): return cells[i].group == g))
	for w in whole:
		var p := outline(w)
		out.append(p)
		draw_colored_polygon(p, Color("d8cfbd"))
		Geo.edge(self, p, Color("6b6257"), 7)
	# After a miss, thin lines show the small shapes inside
	if slips > 0 and stage == "play": for c in cells: if c.kind != "arc": Geo.edge(self, PackedVector2Array(c.pts.map(func(p): return spot(p))), Color(0.42, 0.38, 0.34, 0.25), 2)
	for l in laid:
		var p := outline(l.cells)
		var pop: float = 1.0 + maxf(0, 0.16 - l.t) * 0.9
		var c := spot(center_of(l.cells))
		if pop > 1: for i in p.size(): p[i] = c + (p[i] - c) * pop
		Geo.cut(self, p, Color(HUE[l.piece]), 4)
		Geo.edge(self, p, Color(1, 1, 1, 0.55), 3)
		if l.piece == "house":
			var b := bounds()
			var g: int = cells[l.cells[0]].group
			door(spot(Vector2(g * 2.2 + 1, 2)), u)
	if stage in ["pause", "win"]:
		for p in out: Geo.edge(self, p, Color("e9b23b"), 9)
		if q.shape in ["house", "street"]: for g in groups: door(spot(Vector2(g * 2.2 + 1, 2)), u)
		if not on_ground(): smile(room().get_center() + (Vector2(0, 26) if q.shape in ["triangle", "window"] else Vector2.ZERO))
	drawer()
	if held != "" and stage == "play" and drag: loose(held, ghost, u, 0.9)

func drawer() -> void:
	if stage != "play": return
	for i in q.tray.size():
		var r := tray(i)
		if q.tray[i] == held: Art.panel(self, r.grow(8), Color("e9b23b"))
		Art.panel(self, r, Art.CREAM)
		if q.kind == "tower": solid(q.tray[i], Vector2(r.get_center().x, r.end.y - 16), 0.84)
		else: loose(q.tray[i], r.get_center(), {hex = 44.0, house = 42.0, rect = 62.0, trap = 62.0, rhombus = 66.0, half = 62.0}.get(q.tray[i], 82.0))

## A solid with its foot on a point.
func solid(k: String, foot: Vector2, s: float) -> void:
	var w := wide(k) * s
	var h := tall(k) * s
	var c := Color({cube = "c4472d", box = "2f5d8a", cylinder = "4e7f4b", cone = "e9b23b"}[k])
	var f := h * 0.13
	match k:
		"cube", "box":
			var a := foot + Vector2(-w / 2, -h)
			var e := 15.0 * s
			draw_colored_polygon(PackedVector2Array([a, a + Vector2(e, -e), a + Vector2(w + e, -e), a + Vector2(w, 0)]), c.lightened(0.28))
			draw_colored_polygon(PackedVector2Array([a + Vector2(w, 0), a + Vector2(w + e, -e), a + Vector2(w + e, h - e), a + Vector2(w, h)]), c.darkened(0.25))
			Geo.cut(self, PackedVector2Array([a, a + Vector2(w, 0), a + Vector2(w, h), a + Vector2(0, h)]), c, 0)
		"cylinder":
			var p := ShapeKit.ring(foot - Vector2(0, f), w / 2, f, 0, PI, 16)
			p.append(foot + Vector2(-w / 2, -h + f))
			p.append(foot + Vector2(w / 2, -h + f))
			Geo.cut(self, p, c, 0)
			draw_colored_polygon(ShapeKit.ring(foot + Vector2(0, -h + f), w / 2, f, 0, TAU, 28), c.lightened(0.28))
		"cone":
			var p := ShapeKit.ring(foot - Vector2(0, f), w / 2, f, 0, PI, 16)
			p.append(foot - Vector2(0, h))
			Geo.cut(self, p, c, 0)

func draw_tower() -> void:
	var x := room().get_center().x + 60
	var s := fit()
	# The picture to copy
	var h: float = q.plan.reduce(func(a, k): return a + tall(k), 0.0)
	var k2 := minf(0.62, (ground - 260) / h)
	var card := Rect2(x - 470, 186, 230, ground - 210)
	Art.panel(self, card, Art.CREAM)
	var y := card.end.y - 24
	for k in q.plan:
		solid(k, Vector2(card.get_center().x, y), k2)
		y -= tall(k) * k2
	Art.shadow(self, Vector2(x, ground + 6), 220)
	if stage == "play" and falling.get("t", 9.0) > 1.0:
		draw_dashed_line(Vector2(x - 60, ground - high() - 6), Vector2(x + 60, ground - high() - 6), Color("e9b23b"), 6, 14)
		Art.text(self, "?", Vector2(x, ground - high() - 46), 60, Art.CREAM, 14)
	for l in tower:
		var fall := pow(maxf(0, 1 - l.t * 3.5), 2) * 260
		var wob := sin(anim * 9) * 5 * maxf(0, 1.4 - anim) if stage == "pause" and not Art.calm() else 0.0
		solid(l.k, Vector2(x + wob * l.y / 200, ground - l.y - fall), s)
	if falling and falling.t < 1.0:
		var u: float = falling.t
		draw_set_transform(Vector2(x + u * 260, ground - falling.y - 60 - sin(minf(1, u * 1.6) * PI) * 60 + u * u * (falling.y + 60)), u * 5)
		solid(falling.k, Vector2(0, tall(falling.k) * s / 2), s)
		draw_set_transform(Vector2.ZERO)
	drawer()
	if held != "" and drag and stage == "play": solid(held, ghost + Vector2(0, tall(held) / 2), 0.95)
