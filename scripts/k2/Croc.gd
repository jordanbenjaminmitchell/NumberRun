extends "res://scripts/Act.gd"
## Crocodile River: the crocodile eats the bigger number. His open mouth turns into the sign.
var face := 1.0            # 1 looks right, -1 looks left
var want := 1.0
var gape := 0.12           # how far the mouth is open
var lunge := 0.0
var belly := 0.0
var gone := 0.0            # how much of the pile is eaten
var target := 1            # the pile he goes for: -1 left, 1 right, 0 neither
var bites := 0
var hint := false          # after a miss, the place that decides is marked
var sad := 0.0
var front: Control         # he is painted over the cards

func recipe() -> Array: return Kit.croc((level - 1) % 6 + 1, salt)
func backdrop() -> String: return "meadow"
func fact() -> String: return "comparing numbers"
func words() -> String: return "Which sign goes in the middle?" if q.by_sign else "Feed him the bigger number"

func begin(i: int) -> void:
	face = 1.0 if i % 2 == 0 else -1.0
	want = face
	gape = 0.12
	lunge = 0
	gone = 0
	bites = 0
	target = 0
	hint = false
	super(i)

func build() -> void:
	front = null
	super()
	front = Control.new()
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(croc)
	add_child(front)

func controls() -> void:
	clear_box()
	if front: front.move_to_front()
	if stage != "play": return
	if q.by_sign:
		answers(["<", "=", ">"], func(i: int): choose([1, 0, -1][i]), 200, func(k: Btn, c: Vector2, v: String): sign_at(k, c, v, 46, Art.CREAM))
		for i in 3: box.get_child(i).set_meta("read", ["Less than", "Equals", "More than"][i])
	else:
		for side in [-1, 1]:
			var r := pile_rect(side)
			var b := Btn.make(r, "", "", Art.CREAM, choose.bind(side))
			b.set_meta("read", str(q.a if side < 0 else q.b))
			b.draw_more = func(k: Btn, c: Vector2): paint_pile(k, c, side)
			box.add_child(b)
		var same := Btn.make(Rect2(size.x / 2 - 190, size.y - 128, 380, 108), "", "", Color("7a3e5d"), choose.bind(0))
		same.set_meta("read", "The same")
		same.draw_more = func(k: Btn, c: Vector2):
			sign_at(k, c - Vector2(110, 0), "=", 30, Art.CREAM)
			Art.text(k, "The same", c + Vector2(40, 0), 40, Art.CREAM)
		box.add_child(same)

func pile_rect(side: int) -> Rect2:
	var w := minf(360, size.x * 0.27)
	var h := ground - 176.0
	return Rect2(size.x / 2 + side * (size.x / 2 - w / 2 - 44) - w / 2, 158, w, h)

## The sign as three thick strokes, the shape his mouth makes.
static func sign_at(ci: CanvasItem, c: Vector2, v: String, r: float, col: Color) -> void:
	match v:
		"=": for y in [-0.42, 0.42]: ci.draw_line(c + Vector2(-r, y * r), c + Vector2(r, y * r), col, r * 0.36)
		_:
			var d := 1.0 if v == "<" else -1.0
			ci.draw_polyline(PackedVector2Array([c + Vector2(d * r, -r * 0.9), c + Vector2(-d * r, 0), c + Vector2(d * r, r * 0.9)]), col, r * 0.38, true)

## Goes for a pile. side is where the bigger number should be, or 0 for the same.
func choose(side: int) -> void:
	if stage != "play": return
	target = side
	if side != 0: want = side
	anim = 0
	bites = 0
	var ok: bool = side == (0 if q.a == q.b else (-1 if q.a > q.b else 1))
	stage = "eat" if ok else "bleh"
	Sound.hush()
	Sound.play("whoosh")
	for b in box.get_children(): if b is Btn: b.disabled = true

func _process(d: float) -> void:
	super(d)
	face = move_toward(face, want, d * 7)
	sad = maxf(0, sad - d)
	belly = move_toward(belly, mini(round_i + int(stage in ["pause", "win"]), 5), d * 1.5)
	match stage:
		"play":
			gape = lerpf(gape, 0.16 + (0.0 if Art.calm() else sin(t * 2.2) * 0.07), minf(1, d * 6))
			lunge = move_toward(lunge, 0, d * 3)
		"eat":
			if target == 0:
				# They are the same: he looks at one, then the other, and shuts his mouth
				want = 1.0 if int(anim / 0.45) % 2 else -1.0
				gape = move_toward(gape, 0.0, d * 0.6)
				if anim > 1.5: done()
				return
			if anim < 0.35:
				lunge = move_toward(lunge, 1, d * 3.4)
				gape = move_toward(gape, 0.62, d * 3)
				return
			var bite := (anim - 0.35) / 0.34
			gape = 0.08 + 0.54 * absf(cos(bite * PI))
			if int(bite + 0.5) > bites and bites < 4:
				bites += 1
				gone = bites / 4.0
				Sound.play("chomp", 0.9 + bites * 0.06)
				buzz()
				burst(mouth(), 12, 0.8, ["2a7f7a", "e07a2f", "4a4e8a", "fbf3e0"])
				if bites == 4: controls_gone()
			if bite > 4.4:
				lunge = move_toward(lunge, 0, d * 3)
				gape = move_toward(gape, 0.5, d * 3)
				if lunge <= 0: done()
		"bleh":
			if anim < 0.35:
				lunge = move_toward(lunge, 0.7 if target else 0.0, d * 3)
				gape = move_toward(gape, 0.55 if target else 0.0, d * 3)
			elif bites == 0:
				bites = 1
				sad = 1.4
				no()
			elif anim > 0.6: lunge = move_toward(lunge, 0, d * 3)
			if anim > 1.5:
				stage = "play"
				target = 0
				controls()
		"pause", "win": gape = lerpf(gape, 0.5 if q.a != q.b else 0.0, minf(1, d * 5))

func controls_gone() -> void:
	if q.by_sign: clear_box()

func done() -> void:
	clear_box()
	Sound.play("burp", 1.15 - round_i * 0.07)
	burst(mouth(), 8, 0.7, ["e9b23b", "f6d68a"])
	var mid_word := "is_same" if q.a == q.b else ("is_more" if q.a > q.b else "is_less")
	right("yes%d" % (round_i % 3), "%s %s %s" % [shown(-1), q.sign, shown(1)], 4.6)
	Sound.say(["yes%d" % (round_i % 3)] + say_num(q.a) + [mid_word] + say_num(q.b))

func no() -> void:
	hint = true
	Sound.play("squeak", 0.7)
	var p := Kit.deciding(q.a, q.b)
	if p == 0: miss(["cr_look", "cr_issame"], "They are the same!", "compare")
	elif target == 0: miss(["cr_notsame"], "Not the same. Look again.", "compare")
	else: miss(["cr_bleh", "cr_place_%d" % p], {100: "Look at the hundreds.", 10: "Look at the tens.", 1: "The tens match. Look at the ones."}[p] if p != 10 or q.a < 100 else "The hundreds match. Look at the tens.", "compare")

func shown(side: int) -> String:
	var f: String = q.forms[0 if side < 0 else 1]
	return f if f != "" else str(q.a if side < 0 else q.b)

func base() -> Vector2:
	return Vector2(size.x / 2, ground + 14)

const K := 0.52
func mouth() -> Vector2:
	return base() + Vector2(want * (150 + lunge * reach()), -96)

func reach() -> float:
	return maxf(20, size.x / 2 - 44 - minf(360, size.x * 0.27) * 0.72 - 200)

func paint_pile(ci: CanvasItem, c: Vector2, side: int) -> void:
	var n: int = q.a if side < 0 else q.b
	var eaten: float = gone if target == side else 0.0
	var word := shown(side)
	var r := pile_rect(side)
	var shake := sin(t * 40) * 6 if sad > 0.9 and target == side else 0.0
	var at := c + Vector2(shake, (-r.size.y / 2 + 62) if q.blocks else 0.0)
	var sz := 92 if q.blocks else 120
	while sz > 30 and Art.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 40: sz -= 2
	if eaten < 0.6:
		if hint and q.forms[0] == "" and q.forms[1] == "": marked(ci, at, n, sz)
		else: Art.text(ci, word, at, sz, Art.INK)
	if q.blocks:
		var h := r.size.y - 150
		var s := minf(minf(h / 10.4, 17.0), (r.size.x - 40) / blocks_wide(n))
		blocks(ci, c + Vector2(shake, 44), n, s, eaten)

## The digit that decides is red, and stands on a line.
func marked(ci: CanvasItem, at: Vector2, n: int, sz: int) -> void:
	var p := Kit.deciding(q.a, q.b)
	var s := str(n)
	var wide := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := at.x - wide / 2
	for i in s.length():
		var w := Art.font.get_string_size(s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var here: bool = p > 0 and int(pow(10, s.length() - 1 - i)) == p
		Art.text(ci, s[i], Vector2(x + w / 2, at.y), sz, Color("c4472d") if here else Art.INK)
		if here: ci.draw_rect(Rect2(x, at.y + sz * 0.42, w, 8), Color("c4472d"))
		x += w

func pictured() -> bool: return true
func draw_croc() -> void:
	# The river
	for i in 3:
		var y := ground - 44 + i * 26.0
		var pts := PackedVector2Array()
		for k in 41: pts.append(Vector2(size.x * k / 40.0, y + sin(k * 0.8 + t * (1.4 + i * 0.4) + i * 2) * 7))
		pts.append(Vector2(size.x, size.y))
		pts.append(Vector2(0, size.y))
		draw_colored_polygon(pts, Color(["57879a", "4d7d92", "437388"][i]))
	if q.by_sign: for side in [-1, 1]:
		var r := pile_rect(side)
		Art.panel(self, r, Art.CREAM)
		paint_pile(self, r.get_center(), side)
	if front: front.queue_redraw()
	if stage in ["pause", "win"]:
		var c := Vector2(size.x / 2, 270)
		draw_colored_polygon(Art.snipped(c + Vector2(3, 7), 92, 22), Color(0.13, 0.09, 0.12, 0.3))
		draw_colored_polygon(Art.snipped(c, 92, 22), Color("e9b23b"))
		sign_at(self, c, q.sign, 46, Art.INK)

func croc() -> void:
	var fat := 1.0 + belly * 0.055
	var bob := 0.0 if Art.calm() else sin(t * 2) * 5
	var at := base() + Vector2(want * lunge * reach(), bob)
	var f := face if absf(face) > 0.08 else 0.08
	var k := Vector2(f, 1) * K
	front.draw_set_transform(at, 0, Vector2(k.x, k.y * fat))
	front.draw_texture_rect(Art.pic("k_croc_body"), Rect2(-430, -300, 560, 330), false, Color.WHITE)
	# The jaws hinge at his neck
	var neck := at + Vector2(38 * f, -88 - 60 * (fat - 1))
	for part in ["low", "top"]:
		var turn := gape * (0.75 if part == "low" else -1.0) * signf(f)
		front.draw_set_transform(neck + Vector2(0, 4), turn, k * 1.05)
		front.draw_texture_rect(Art.pic("k_croc_" + part), Rect2(-40, -118 if part == "top" else -32, 420, 210 if part == "top" else 150), false)
	front.draw_set_transform(Vector2.ZERO)
	# Water in front of him
	var pts := PackedVector2Array()
	for i in 31: pts.append(Vector2(at.x - 330 + i * 22, ground + 10 + sin(i * 0.9 + t * 2) * 6))
	for i in 31: pts.append(Vector2(at.x + 330 - i * 22, ground + 21))
	front.draw_colored_polygon(pts, Color("437388"))

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.is_echo() and e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_SPACE]: choose({KEY_LEFT: -1, KEY_RIGHT: 1, KEY_SPACE: 0}[e.keycode])
