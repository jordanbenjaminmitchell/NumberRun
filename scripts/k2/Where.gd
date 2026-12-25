extends "res://scripts/Act.gd"
## Hide and Seek: where is Bunny? Then the child hides her: above, below, in front of, behind, beside.
var tried: Array = []
var bunny := Vector2.ZERO
var here := ""               # where she is now, while being moved
var peek := 0.0
const NAMES := {above = "above", below = "below", front = "in front", behind = "behind", beside = "beside"}

func recipe() -> Array: return Kit.where((level - 1) % 6 + 1, salt)
func fact() -> String: return "above, below, behind"
func words() -> String:
	if not q.move and stage == "play": return "Where is Bunny?"
	if q.get("two", false): return "Put Bunny %s the shelf, beside the %s" % [q.at, q.other]
	var say: String = ("Put Bunny %s the %s" if stage == "play" else "%s the %s!") % [{above = "above", below = "below", front = "in front of", behind = "behind", beside = "beside"}[q.at], q.thing]
	return say[0].to_upper() + say.substr(1)

func begin(i: int) -> void:
	setup(i)
	tried = []
	here = "" if q.move else q.at
	ground = size.y - 150
	bunny = Vector2(size.x * 0.16, ground) if q.move else spot(q.at) + Vector2(0, 10)
	peek = 0
	build()

func center() -> Vector2: return Vector2(size.x / 2 + 40, ground - 6)

## The size of the thing in the middle.
func thing() -> Vector2:
	return {table = Vector2(330, 190), shelf = Vector2(420, 26), barrel = Vector2(190, 230), bush = Vector2(270, 220), cube = Vector2(210, 210), ball = Vector2(200, 200), cylinder = Vector2(170, 220)}[q.thing]

## Where her feet stand in each place.
func spot(at: String) -> Vector2:
	var c := center()
	var z := thing()
	if q.thing == "shelf":
		var y := ground - 230
		var x = c.x + (q.side * 96 if q.get("two", false) else 0)
		match at:
			"above": return Vector2(x, y - 10)
			"below": return Vector2(x, ground - 4)
			"front": return Vector2(c.x, ground + 34)
			"beside": return Vector2(c.x - q.side * 330, y + 60)
	match at:
		"above": return Vector2(c.x, c.y - z.y - 8)
		"below": return Vector2(c.x, c.y - 2)
		"front": return Vector2(c.x + 24, c.y + 40)
		"behind": return Vector2(c.x - 14, c.y - z.y * 0.48)
	return Vector2(c.x + q.side * (z.x / 2 + 100), c.y)

func size_at(at: String) -> float:
	return {front = 190.0, behind = 176.0, below = 132.0 if q.thing == "table" else 160.0}.get(at, 168.0)

## The places she can be put. Two-step rounds have four corners.
func choices() -> Array:
	if q.get("two", false): return ["above1", "above-1", "below1", "below-1"]
	var out: Array = ["above", "beside"]
	if q.thing in ["table", "shelf"]: out.append("below")
	if q.thing != "shelf": out += ["front", "behind"] if q.thing != "table" else (["front"] if q.at == "front" else [])
	return out

func corner(id: String) -> Vector2:
	if not q.get("two", false): return spot(id)
	var s := -1 if id.ends_with("-1") else 1
	var c := center()
	return Vector2(c.x + s * 96, ground - 240 if id.begins_with("above") else ground - 4)

func wanted() -> String:
	return q.at if not q.get("two", false) else q.at + str(q.side)

func controls() -> void:
	clear_box()
	if stage == "play" and not q.move: answers(q.answers.map(func(a): return NAMES[a]), pick, 300, Callable(), 50, tried)

func pick(i: int) -> void:
	if stage != "play": return
	if i == q.right: yes()
	else:
		tried.append(i)
		miss(["wb_look", "wb_%s_%s" % [q.at, q.thing]], "She is %s the %s." % [{above = "above", below = "below", front = "in front of", behind = "behind", beside = "beside"}[q.at], q.thing], "")
		peek = 1.6
		controls()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	if not q.move:
		if e.position.distance_to(bunny - Vector2(0, 80)) < 100:
			peek = 1.0
			Sound.play("squeak", 1.3)
		return
	var best := ""
	var far := 130.0
	for id in choices():
		var d := (corner(id) - Vector2(0, 74 if id != "behind" else 96)).distance_to(e.position)
		if d < far:
			far = d
			best = id
	if best != "": put(best)

func put(id: String) -> void:
	if stage != "play" or id == here: return
	here = id
	Sound.play("jump")
	if id == wanted():
		yes()
		return
	var say := "wb_%s_%s" % [id, q.thing] if not q.get("two", false) else ("wb_%s_shelf" % id.rstrip("-1"))
	miss(["wb_now", say] + (["wb_notbeside"] if q.get("two", false) and id.begins_with(q.at) else []), "Not there yet!", "")

func yes() -> void:
	clear_box()
	peek = 2.0
	burst(spot(q.at) - Vector2(0, 90), 20, 0.9)
	right("yes%d" % (round_i % 3), "", 3.0)
	Sound.say(["yes%d" % (round_i % 3), "wb_%s_%s" % [q.at, q.thing]])

func _process(d: float) -> void:
	super(d)
	peek = maxf(0, peek - d)
	var to := corner(here) if q.move and here != "" else Vector2(size.x * 0.16, ground) if q.move else spot(q.at)
	bunny = bunny.lerp(to, 1 - pow(0.003, d))

func rabbit() -> void:
	var at := here.rstrip("-1") if here != "" else "beside"
	var hop := 0.0 if Art.calm() else absf(sin(t * (9 if peek > 0 or stage == "pause" else 2.4))) * (30 if stage == "pause" else 7)
	if at != "behind": Art.shadow(self, bunny + Vector2(0, 4), 110 - hop)
	stand(self, "buddy_meadow", bunny - Vector2(0, hop + (30 if at == "behind" and peek > 0 else 0)), size_at(at))

func draw_where() -> void:
	var at := here.rstrip("-1") if here != "" else "beside"
	if q.move and stage == "play" and choices().has("behind") and here != "behind": ring("behind")
	if at == "behind": rabbit()
	prop()
	if q.get("two", false):
		var y := ground - 243 if q.at == "above" else ground - 4
		var tall := 118.0
		# The thing she goes beside stands at that end of the shelf
		var o := Vector2(center().x + q.side * 214, y)
		if q.other == "ball": pin(self, "e_ball", o - Vector2(0, tall * 0.42), tall * 0.84)
		else: stand(self, "k_barrel", o, tall)
	if at != "behind": rabbit()
	if q.move and stage == "play":
		for id in choices():
			if id != here and id != "behind": ring(id)

func ring(id: String) -> void:
	var p := corner(id) - Vector2(0, 74 if id != "behind" else 96)
	var beat := 1.0 if Art.calm() else 1.0 + sin(t * 4 + p.x) * 0.08
	draw_arc(p, 46 * beat, 0, TAU, 28, Color("e9b23b"), 8, true)
	draw_circle(p, 38 * beat, Color(1, 1, 1, 0.35), true, -1, true)

func prop() -> void:
	var c := center()
	var z := thing()
	match q.thing:
		"shelf":
			var y := ground - 230
			for s in [-1, 1]: draw_rect(Rect2(c.x + s * 286 - 9, y, 18, 236), Color("7a4e2c"))
			draw_rect(Rect2(c.x - 320, y - 14, 640, 28), Color("a8713f"))
			draw_rect(Rect2(c.x - 320, y - 14, 640, 8), Color("c99a55"))
		"cube", "ball", "cylinder":
			Art.shadow(self, c + Vector2(0, 6), z.x)
			var tx := Art.pic({cube = "e_cube", ball = "e_ball", cylinder = "e_can"}[q.thing])
			var w := z.y * tx.get_width() / tx.get_height()
			draw_texture_rect(tx, Rect2(c.x - w / 2, c.y - z.y, w, z.y), false)
		_:
			Art.shadow(self, c + Vector2(0, 6), z.x)
			var tx := Art.pic("k_" + q.thing)
			draw_texture_rect(tx, Rect2(c.x - z.x / 2, c.y - z.y, z.x, z.y), false)
