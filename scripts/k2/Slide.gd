extends "res://scripts/k2/ReadAct.gd"
## Word Slide: a sled goes down the word, and every letter says its sound on the way. At the bottom the child says what the word was.
var at := 0.0                # how far down, in letters
var held := false
var said := 0
var asked := false
func recipe() -> Array: return Kit.slide((level - 1) % 6 + 1, salt)
func fact() -> String: return "reading words"
func words() -> String: return "Slide down the word" if not asked else "What word is it?" if stage == "play" else q.word
func ask_lines() -> Array: return q.lines if not asked else ["gl_which"]
func fresh_round() -> void:
	at = 0
	held = false
	said = 0
	asked = false
func controls() -> void:
	clear_box()
	if stage == "play" and asked: picture_answers(q.answers, choose)
func n() -> int: return q.parts.size()
func gap() -> float: return minf(200, (size.x - left() - 260) / n())
func hill(u: float) -> Vector2:
	var x := left() + 110 + u * gap()
	var w := gap() * n()
	return Vector2(x, lerpf(ground - 176, ground - 40, clampf((x - left()) / (w + 120), 0, 1.2)))
func spots() -> Array:
	var out: Array = []
	for i in n(): out.append([hill(i + 0.7) - Vector2(0, 116), Vector2(minf(56, gap() / 2), 62), i])
	return out
func sled() -> Vector2: return hill(at)
func touch(w: Variant) -> void: Sound.say(["sd_" + q.parts[w][1]] if q.parts[w][1] != "" else ["gl_e"])
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and stage == "play" and not asked and e.position.distance_to(sled() - Vector2(0, 30)) < 96:
		held = true
		return
	super(e)
func let_go(_p: Vector2) -> void: held = false
func moved(p: Vector2) -> void:
	if not held or stage != "play" or asked: return
	# Not faster than the sounds can be said
	at = clampf((p.x - left() - 110) / gap(), at, minf(at + 0.16, said + 1.0))
	while said < n() and at > said + 0.45:
		var s: String = q.parts[said][1]
		if s != "": Sound.add(["sd_" + s])
		Sound.play("whoosh", 1.1 + said * 0.1)
		burst(hill(said + 0.7) - Vector2(0, 20), 6, 0.4, ["ffffff", "dcecee"])
		said += 1
	if said == n() and at >= n() - 0.15:
		held = false
		asked = true
		anim = 0
		Sound.add(["gl_which"])
		controls()
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	if i != q.right:
		tried.append(i)
		return again(sounds() + ["tip_blend"] if slips == 0 else sounds(), "Listen to every sound.", "quiet" if level % 6 == 5 else "blend")
	clear_box()
	Sound.play("sparkle")
	cheer(sounds() + [say(q.word)], 2.4 + n() * 0.5)
func sounds() -> Array: return q.parts.filter(func(p): return p[1] != "").map(func(p): return "sd_" + p[1])
func draw_slide() -> void:
	var pts := PackedVector2Array([Vector2(left() - 30, ground + 20), Vector2(left() - 30, hill(-0.2).y - 8)])
	for k in 25: pts.append(hill(lerpf(-0.2, n() + 0.6, k / 24.0)))
	pts.append(Vector2(hill(n() + 0.6).x + 140, ground + 14))
	draw_colored_polygon(pts, Color("eef6f7"))
	# Soft folds in the snow, and tracks where the sled has been
	for k in 4:
		var fold := PackedVector2Array()
		for z in 9: fold.append(Vector2(lerpf(left() - 30, hill(n() * (0.78 - k * 0.2)).x, z / 8.0), hill(lerpf(-0.2, n() * (0.78 - k * 0.2), z / 8.0)).y + 34 + k * 26 + sin(z * 1.3 + k) * 5))
		draw_polyline(fold, Color("d5e6ea"), 6, true)
	draw_polyline(pts.slice(1, 27), Color("bcd6dc"), 8, true)
	if at > 0.05 or asked: draw_line(hill(0) + Vector2(0, 3), (hill(n() + 0.3) if asked else sled()) + Vector2(0, 3), Color("8fb3bd"), 5, true)
	for i in n():
		var p := hill(i + 0.7) - Vector2(0, 116)
		var on := i < said
		var quiet: bool = q.parts[i][1] == ""
		var lift := (14.0 if i == said - 1 and not asked else 0.0) + (hop(i, 12) if stage != "play" else 0.0)
		draw_line(p + Vector2(0, 50), p + Vector2(0, 112), Color("7a4e2c"), 8, true)
		card(p - Vector2(0, lift), Vector2(minf(118, gap() - 12), 124), q.parts[i][0], "", Color("f6d68a") if on else Art.CREAM, Color("a89c84") if quiet else Color("c4472d") if on else Art.INK)
		if i in q.get("news", []) and stage == "play":
			draw_arc(p - Vector2(0, lift), minf(62, gap() / 2), 0, TAU, 32, Color("e9b23b"), 7, true)
			Art.star(self, p + Vector2(minf(48, gap() / 2 - 10), -58 - lift), 20, true)
	var s := sled() - Vector2(0, 4)
	if asked: s = hill(n() + 0.3)
	Art.shadow(self, s, 120)
	pic(self, "sled", s - Vector2(0, 18), 100, 0.12)
	Art.runner(self, "abc", 0, s - Vector2(0, 26), 76, t * 2, false, asked)
	if stage == "play" and not asked and not held and anim > 1.0:
		var a := s + Vector2(74, -20 + sway(0, 4))
		draw_line(a, a + Vector2(56, 10), Color("c4472d"), 10, true)
		draw_colored_polygon(PackedVector2Array([a + Vector2(84, 15), a + Vector2(50, -12), a + Vector2(46, 34)]), Color("c4472d"))
	if stage != "play": pic(self, q.word, Vector2(size.x - 150, 270 - hop()), 170)
