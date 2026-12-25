extends "res://scripts/Act.gd"
## Party Plates: which has more? The treats line up two by two, and the ones without a partner are the extra ones.
var tried: Array = []
var line_up := 0.0           # 0 on the plates, 1 lined up in pairs
var pairing := false

func recipe() -> Array: return Kit.plates((level - 1) % 6 + 1, salt)
func fact() -> String: return "more and fewer"
func words() -> String:
	if stage in ["pause", "win"]: return "They are the same!" if q.a == q.b else "%d is more than %d" % [maxi(q.a, q.b), mini(q.a, q.b)]
	return {more = "Which has more?", fewer = "Which has fewer?", bigger = "Which number is bigger?", less = "Which number is less?", gap = "How many more?"}[q.ask]

func begin(i: int) -> void:
	setup(i)
	tried = []
	line_up = 0
	pairing = false
	build()

## Which of the six levels of this place it is.
func step() -> int: return (level - 1) % 6 + 1

func plate(s: int) -> Vector2: return Vector2(size.x / 2 + s * minf(size.x * 0.25, 360) + (40 if beast else 0), ground - 110)
func wide() -> float: return minf(size.x * 0.33, 470)

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.ask == "gap":
		answers(q.answers, pick, 220, Callable(), 62, tried)
		return
	for s in [-1, 1]:
		var b := Btn.make(Rect2(plate(s).x - 130, size.y - 140, 260, 124), "", "This one", Color("8d867b") if tried.has(s) else Color("2f5d8a"), choose.bind(s))
		b.size_px = 44
		b.set_meta("read", str([q.a, 0, q.b][s + 1]) if q.cards[int(s > 0)] else "This one")
		box.add_child(b)
	if step() == 3:
		var same := Btn.make(Rect2(size.x / 2 - 80 + (40 if beast else 0), size.y - 140, 160, 124), "", "=", Color("8d867b") if tried.has(0) else Color("7a3e5d"), choose.bind(0))
		same.size_px = 80
		same.set_meta("read", "The same")
		box.add_child(same)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or q.ask == "gap": return
	for s in [-1, 1]: if Rect2(plate(s).x - wide() / 2, 176, wide(), ground - 176).has_point(e.position): choose(s)

func pick(i: int) -> void:
	if stage != "play": return
	if i == q.right: yes()
	else: no(i, ["pl_extra"], "Count the ones with no partner.")

func choose(s: int) -> void:
	if stage != "play" or tried.has(s): return
	if s == q.right: yes()
	elif s == 0: no(s, ["pl_notsame"], "They are not the same.")
	elif q.right == 0: no(s, ["pl_issame"], "Look! Nobody is left over.")
	else: no(s, ["pl_other"], "Look at the extra ones.")

func yes() -> void:
	clear_box()
	pairing = true
	Sound.play("chomp" if q.ask in ["more", "bigger"] else "sparkle")
	burst(plate(q.right if q.ask != "gap" else (-1 if q.a > q.b else 1)) - Vector2(0, 90), 18, 0.9)
	right("yes%d" % (round_i % 3), "", 3.8)
	Sound.say(["yes%d" % (round_i % 3)] + (["pl_aresame"] if q.a == q.b else ["n_%d" % maxi(q.a, q.b), "pl_ismore", "n_%d" % mini(q.a, q.b)]))

func no(v: int, lines: Array, text: String) -> void:
	tried.append(v)
	pairing = true
	miss(lines, text, "match")
	controls()

func _process(d: float) -> void:
	super(d)
	line_up = move_toward(line_up, 1.0 if pairing else 0.0, d * 1.6)

func draw_plates() -> void:
	var f := ease(line_up, -2.0)
	var n := [q.a, q.b]
	# A table for the party
	draw_colored_polygon(PackedVector2Array([Vector2(120, ground - 66), Vector2(size.x - 120, ground - 66), Vector2(size.x - 60, ground + 14), Vector2(60, ground + 14)]), Color("a8713f"))
	for s in [-1, 1]:
		var i := int(s > 0)
		var p := plate(s)
		var tx := Art.pic("k_plate")
		var pw := wide()
		draw_texture_rect(tx, Rect2(p.x - pw / 2, p.y - pw * 0.05, pw, pw * tx.get_height() / tx.get_width()), false, Color(1, 1, 1, 1 - f * 0.6))
		if q.cards[i]:
			var c := Vector2(p.x, 262 if f > 0.1 or step() < 5 else 330)
			if step() < 5: c.y = 330 - f * 70
			var h := 190 - f * 60
			Art.panel(self, Rect2(c.x - 90, c.y - h / 2, 180, h), Art.CREAM)
			Art.text(self, str(n[i]), c, int(130 - f * 40), Art.INK)
			if f < 0.05: continue
	for s in [-1, 1]:
		var i := int(s > 0)
		if q.cards[i] and line_up < 0.05: continue
		var many: int = n[i]
		var z: float = q.size[i] * minf(104, wide() / 4.2)
		var most := maxi(q.a, q.b)
		var step := minf(96, (size.x - 420) / most)
		for k in many:
			var cols := 4 if many > 6 else 3
			var a := plate(s) + Vector2((k % cols - (mini(cols, many - k / cols * cols) - 1) / 2.0) * z * 1.02, -z * 0.42 - (k / cols) * z * 0.86)
			var b := Vector2(size.x / 2 + (k - (most - 1) / 2.0) * step + 20, ground - 250 + i * 128)
			var at := a.lerp(b, f)
			var alone: bool = f > 0.9 and k >= mini(q.a, q.b)
			if alone: draw_circle(at, step * 0.5, Color(0.91, 0.7, 0.23, 0.75), true, -1, true)
			elif f > 0.9 and i == 0: draw_line(at + Vector2(0, 34), at + Vector2(0, 94), Color(Art.INK, 0.5), 5, true)
			var hop := 0.0 if Art.calm() or not alone else absf(sin(t * 6 + k)) * 12
			pin(self, "e_" + q.pics[i], at - Vector2(0, hop), lerpf(z, minf(z, step * 0.86), f), 0.0, Color(1, 1, 1, f if q.cards[i] else 1.0))
