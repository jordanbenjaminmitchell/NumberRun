extends "res://scripts/Act.gd"
## Shape Detective: somebody hides in a crowd of shapes. Every clue lets the child cross some of them off, until one is left.
var out: Array = []          # crossed off
var at_c := 0                # which clue is out
var tried: Array = []
var reveal := 0.0

func recipe() -> Array: return Kit.clue((level - 1) % 6 + 1, salt)
func fact() -> String: return "shape clues"
func words() -> String:
	if stage in ["pause", "win"]: return "It was the %s!" % ShapeKit.title(q.target) if q.kind == "find" else "Any color or size can be a %s!" % ShapeKit.title(q.shape)
	if q.kind == "help": return "Which clue does not help?"
	return "Tap the ones it can not be"
func ask_lines() -> Array:
	if q.kind == "help": return q.lines
	return ["cl_" + q.clues[at_c].replace(" ", "_"), "cl_tapnot"] if at_c else q.lines

func begin(i: int) -> void:
	setup(i)
	out = []
	at_c = 0
	tried = []
	reveal = 0
	build()

func controls() -> void:
	clear_box()
	if stage == "play" and q.kind == "help": answers(q.answers, choose, 380, Callable(), 42, tried)

func spot(i: int) -> Vector2:
	var n: int = q.set_.size()
	return Vector2(size.x / 2 + (i - (n - 1) / 2.0) * minf(200, (size.x - (300 if beast else 140)) / n) + (size.x * 0.085 - 20 if beast else 0.0), ground - 104)
func radius() -> float: return minf(84, (size.x - (300 if beast else 140)) / q.set_.size() / 2 - 14)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or q.kind != "find": return
	for i in q.set_.size(): if spot(i).distance_to(e.position) < radius() + 12:
		cross(i)
		return

func left(k: int) -> Array:
	return range(q.set_.size()).filter(func(i): return not out.has(i) and not Kit.fits(q.clues[k], q.set_[i]))

func cross(i: int) -> void:
	if out.has(i): return
	var k: String = q.set_[i]
	if Kit.fits(q.clues[at_c], k):
		miss(["cl_fits", "cl_" + q.clues[at_c].replace(" ", "_")], "It fits! It could still be that one.", "sides")
		return
	out.append(i)
	Sound.play("tap", 0.8 + out.size() * 0.06)
	Sound.say(["cl_notit"])
	burst(spot(i), 6, 0.4)
	# On to the next clue that still crosses something off
	while left(at_c).is_empty() and at_c + 1 < q.clues.size() and out.size() < q.set_.size() - 1:
		at_c += 1
		if left(at_c).size():
			Sound.add(["cl_next", "cl_" + q.clues[at_c].replace(" ", "_")])
			anim = 0
	if out.size() == q.set_.size() - 1:
		reveal = 0
		right("yes%d" % (round_i % 3), "", 3.8)
		burst(spot(q.set_.find(q.target)), 26, 1.0)
		Sound.say(["cl_caught", "sn_" + q.target])

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	if i == q.right:
		clear_box()
		right("yes%d" % (round_i % 3), "", 4.0)
		Sound.say(["yes%d" % (round_i % 3), "cl_anycolor"])
		return
	tried.append(i)
	miss(["cl_thathelps"], "That one is always true. Look for one that can change.", "sides")
	controls()

func _process(d: float) -> void:
	super(d)
	if stage != "play": reveal = minf(1, reveal + d * 1.4)

func draw_find() -> void:
	var c := size.x / 2 + (size.x * 0.085 - 20 if beast else 0.0)
	# A wall with a poster of everybody
	var wall := size.x * 0.17 if beast else 40.0
	Art.shadow(self, Vector2((wall + size.x - 40) / 2, ground + 22), size.x * 0.85)
	Art.panel(self, Rect2(wall, 156, size.x - wall - 40, ground - 134), Color("4f7f78"))
	# The clue that is out now
	var card := Rect2(c - 320, 174, 640, 84)
	Art.panel(self, card, Color("f6d68a"))
	draw_arc(card.position + Vector2(46, 40), 19, 0, TAU, 24, Art.INK, 7, true)
	draw_line(card.position + Vector2(60, 54), card.position + Vector2(74, 68), Art.INK, 9, true)
	Art.text(self, Kit.clue_text(q.clues[at_c]), card.get_center() + Vector2(30, 0), 38, Art.INK)
	for i in q.set_.size():
		var k: String = q.set_[i]
		var p := spot(i)
		var r := radius()
		var gone := out.has(i)
		var found: bool = stage != "play" and k == q.target
		Art.panel(self, Rect2(p - Vector2(r + 7, r + 34), Vector2(r * 2 + 14, r * 2 + 62)), Color("e9b23b") if found else Color("cbbfa4") if gone else Art.CREAM)
		draw_circle(p - Vector2(0, r + 20), 7, Color("c4472d"), true, -1, true)
		if gone:
			ShapeKit.draw(self, k, p, r * 0.72, 0.6, "a89c84", q.turn[i])
			for s in [-1, 1]: draw_line(p + Vector2(-r, -r * s) * 0.55, p + Vector2(r, r * s) * 0.55, Color("c4472d"), 9, true)
		else:
			var bob := 0.0 if Art.calm() else sin(t * 2.2 + i) * 2
			ShapeKit.draw(self, k, p + Vector2(0, bob), r * 0.84, t if ShapeKit.is_solid(k) and not Art.calm() else 0.6, "", q.turn[i])
			if found: smile(p + Vector2(0, bob))

func draw_help() -> void:
	var c := Vector2(size.x / 2 + (50 if beast else 0), (160 + ground) / 2)
	Art.panel(self, Rect2(c.x - 330, 168, 660, ground - 190), Color("4f7f78"))
	var tint: String = {red = "c4472d", blue = "2f5d8a", green = "4e7f4b"}[q.tint]
	if stage == "play": ShapeKit.draw(self, q.shape, c, minf(130, (ground - 220) / 2), 0.0, tint, 0.0 if q.shape == "triangle" else 0.25)
	else: for i in 3:
		ShapeKit.draw(self, q.shape, c + Vector2((i - 1) * 200, 0), [50, 96, 72][i], 0.0, ["e9b23b", "7a3e5d", "2a7f7a"][i], [0.5, 0.0, -0.7][i])
