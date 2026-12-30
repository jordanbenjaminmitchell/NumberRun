extends Control
## How a game is played, on one card, the first time somebody new opens it. A finger shows it, the voice says it, and a tap starts the game.
## Only players who came in through the welcome see these, each card once.
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
const SAY := {run = "You are the number! Take the blocks you need, jump over the rest, and match the number on the gate.",
	blocky = "Drag a shape onto the board. When a row is full, it pops!",
	siren = "Put your finger down, and the truck drives there. The arrow shows who needs help!",
	town = "Tap to walk around. Your stars build houses, and neighbors with a picture need your help!"}
const SAY_PC := {run = "You are the number! Take the blocks you need, press the space bar to jump over the rest, and match the number on the gate.",
	siren = "Drive with the arrow keys. The space bar is the big button. The arrow shows who needs help!",
	town = "Walk with the arrow keys, and press the space bar to play. Neighbors with a picture need your help!"}
const COLOR := {run = "4e7f4b", blocky = "2f5d8a", siren = "c4472d", town = "b0476a"}
var kind := "run"
var target: Node             # the screen that waits underneath
var was := Node.PROCESS_MODE_INHERIT
var t := 0.0

static func begin() -> void: Save.cfg.set_value("first", "on", true)
static func due(k: String) -> bool: return Save.cfg.get_value("first", "on", false) and not Save.cfg.get_value("first", k, false)
static func seen(k: String) -> void:
	Save.cfg.set_value("first", k, true)
	Save.write()

## Puts the card over a screen, when it is the first time.
static func show_over(host: Node, k: String, screen: Node) -> void:
	if not SAY.has(k) or not due(k): return
	seen(k)
	var top := CanvasLayer.new()
	top.layer = 40
	top.set_meta("first", true)
	host.add_child(top)
	var c = load("res://scripts/First.gd").new()
	c.kind = k
	c.target = screen
	top.add_child(c)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	was = target.process_mode
	target.process_mode = Node.PROCESS_MODE_DISABLED
	target.tree_exiting.connect(func(): if is_instance_valid(self) and is_inside_tree(): get_parent().queue_free())
	resized.connect(build)
	build()
	Sound.say(["fl_" + kind + ("_pc" if Fam.PC and SAY_PC.has(kind) else "")])

func box() -> Rect2:
	var w := minf(860, size.x - 40)
	return Rect2(size.x / 2 - w / 2, size.y / 2 - minf(320, size.y / 2 - 20), w, minf(640, size.y - 40))

func build() -> void:
	for c in get_children(): c.queue_free()
	var r := box()
	var b := Btn.make(Rect2(size.x / 2 - 170, r.end.y - 112, 340, 96), "check", "Let's go!", Color(COLOR[kind]), close)
	b.size_px = 44
	add_child(b)

func close() -> void:
	if t < 0.3: return
	if is_instance_valid(target): target.process_mode = was
	Sound.hush()
	Sound.play("plus")
	get_parent().queue_free()

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.16, 0.55))
	var r := box()
	Art.panel(self, r, Art.CREAM)
	# The words, on as many lines as they need
	var px := 34 if r.size.x > 600 else 30
	var lines: Array = [""]
	for w in (SAY_PC.get(kind, SAY[kind]) if Fam.PC else SAY[kind]).split(" "):
		var longer: String = (lines[-1] + " " + w).strip_edges()
		if Art.font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 70: lines.append(w)
		else: lines[-1] = longer
	var low := r.end.y - 130 - lines.size() * px * 1.25
	for i in lines.size(): Art.text(self, lines[i], Vector2(size.x / 2, low + (i + 0.5) * px * 1.25), px, Art.INK)
	var s := Rect2(r.position + Vector2(26, 26), Vector2(r.size.x - 52, low - r.position.y - 40))
	Art.panel(self, s, Color(COLOR[kind]).lightened(0.55), 0, 0, false)
	var f := fposmod(t / 4.0, 1.0)
	call("show_" + kind, s, f)

func finger(p: Vector2, down: bool) -> void:
	if down: draw_arc(p, 30 + sin(t * 9) * 4, 0, TAU, 26, Color(Art.CREAM, 0.95), 7, true)
	Fam.fit(self, Art.pic("e_hand"), p + Vector2(20, 44), Vector2(84, 84) * (0.92 if down else 1.05))

func show_run(s: Rect2, f: float) -> void:
	var y := s.end.y - 34
	draw_rect(Rect2(s.position.x + 8, y, s.size.x - 16, 20), Color("6f9a55"))
	var from := s.position.x + 80
	var to := s.end.x - 90
	var x := lerpf(from, to, clampf(f * 1.15, 0, 1))
	var w := to - from
	# Two and one more, over the four, to the gate with the three
	Art.panel(self, Rect2(to - 46, y - 130, 92, 130), Color("e9b23b"))
	Art.text(self, "3", Vector2(to, y - 66), 72, Art.INK)
	var a := from + w * 0.33
	var b := from + w * 0.66
	if x < a - 30: piece(Vector2(a, y - 44), "+1", Color("4e7f4b"))
	piece(Vector2(b, y - 44), "+4", Color("c4472d"))
	var up := maxf(0, 1 - pow((x - b) / (w * 0.15), 2)) * 110
	Art.runner(self, "num", 2 if x < a - 30 else 3, Vector2(x, y - up), minf(110, s.size.y * 0.42), t * 9, up > 0, x >= to - 60)

func piece(c: Vector2, words: String, color: Color) -> void:
	Art.panel(self, Rect2(c - Vector2(38, 38), Vector2(76, 76)), color)
	Art.text(self, words, c, 38, Art.CREAM)

func show_blocky(s: Rect2, f: float) -> void:
	var z := minf(56, minf(s.size.x / 7, s.size.y / 4.6))
	var o := Vector2(s.get_center().x - z * 3, s.position.y + 14)
	var pop := clampf((f - 0.62) / 0.16, 0, 1)
	for y in 2: for x in 6:
		var c := Rect2(o + Vector2(x, y) * z, Vector2(z, z))
		draw_rect(c.grow(-2), Color(0.14, 0.2, 0.3, 0.85))
		if y == 1 and x != 2 and x != 3 and pop < 1: Fam.cube(self, "", x % 4, c.grow(-z * 0.5 * pop))
	var home := o + Vector2(2, 3.1) * z
	var spot := o + Vector2(2, 1) * z
	var go := smoothstep(0.12, 0.5, f)
	var at := home.lerp(spot, go) if f < 0.62 else spot
	if pop < 1 and f < 0.9: for i in 2: Fam.cube(self, "", 1, Rect2(at + Vector2(i * z, 0), Vector2(z, z)).grow(-z * 0.5 * pop))
	if pop > 0 and f < 0.95: for i in 6: Art.star(self, o + Vector2((i + 0.5) * z, 1.5 * z - (f - 0.62) * 260), 17 * (1 - (f - 0.62) * 2.6))
	if f < 0.62: finger(at + Vector2(z, z * 0.7), f > 0.1 and f < 0.52)

func show_siren(s: Rect2, f: float) -> void:
	var y := s.get_center().y + s.size.y * 0.16
	draw_rect(Rect2(s.position.x + 8, y - 34, s.size.x - 16, 84), Color("59606e"))
	for i in 8: draw_rect(Rect2(s.position.x + 24 + i * s.size.x / 8, y + 4, s.size.x / 18, 7), Color("f3e2bd"))
	var goal := Vector2(s.end.x - 110, y - 40)
	Fam.fit(self, Art.pic("e_cat"), goal - Vector2(0, 26), Vector2(76, 76))
	var bob := 0.0 if Art.calm() else sin(t * 5) * 8
	draw_colored_polygon(PackedVector2Array([goal + Vector2(-24, -118 + bob), goal + Vector2(24, -118 + bob), goal + Vector2(0, -80 + bob)]), Color("e9b23b"))
	var go := smoothstep(0.16, 0.72, f)
	Fam.fit(self, Fam.pic("res://siren/art/fire_truck.png"), Vector2(lerpf(s.position.x + 100, goal.x - 120, go), y - 6), Vector2(130, 120))
	if Fam.PC: Keys.arrows(self, Vector2(s.get_center().x - 60, s.position.y + 64), 40, Vector2.RIGHT if go > 0 and go < 1 else Vector2.ZERO)
	if f < 0.8:
		if not Fam.PC: finger(Vector2(goal.x - 40, y + 20), f > 0.12)
	else: Fam.fit(self, Art.pic("e_heart"), goal - Vector2(0, 90), Vector2(50, 50))

func show_town(s: Rect2, f: float) -> void:
	var y := s.end.y - 40
	draw_rect(Rect2(s.position.x + 8, y, s.size.x - 16, 24), Color("d3c8b0"))
	Fam.stand(self, "res://art/t_house0.png", Vector2(s.position.x + s.size.x * 0.24, y + 4), minf(190, s.size.y * 0.72))
	var him := Vector2(s.end.x - 130, y + 8)
	Fam.stand(self, "res://art/buddy_meadow.png", him - Vector2(0, 0.0 if Art.calm() else maxf(0, sin(t * 4)) * 10), 96)
	Art.panel(self, Rect2(him + Vector2(-44, -186), Vector2(88, 76)), Art.CREAM)
	Fam.fit(self, Art.pic("e_carrot"), him + Vector2(0, -150), Vector2(56, 56))
	var go := smoothstep(0.2, 0.7, f)
	Art.runner(self, "num", Save.face(), Vector2(lerpf(s.position.x + s.size.x * 0.4, him.x - 100, go), y + 10), 92, t * 9 if go > 0 and go < 1 else 0.0, false)
	if Fam.PC: Keys.arrows(self, Vector2(s.get_center().x + 30, s.position.y + 64), 40, Vector2.RIGHT if go > 0 and go < 1 else Vector2.ZERO)
	elif f < 0.35: finger(him - Vector2(0, 30), f > 0.12)
