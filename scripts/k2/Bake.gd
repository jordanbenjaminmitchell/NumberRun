extends "res://scripts/k2/ReadAct.gd"
## Cookie Words: letters are cookies, and a word is baked from left to right.
var put: Array = []          # which cookies are on the sheet
var fly := 9.0
func recipe() -> Array: return Kit.bake((level - 1) % 6 + 1, salt)
func fact() -> String: return "spelling"
func words() -> String:
	if stage != "play": return q.word
	return "Change  %s" % q.from if q.from != "" else "Bake the word you hear" if not q.ghost else "Bake  %s" % q.word
func fresh_round() -> void:
	put = []
	fly = 9
func only_one() -> bool: return q.from != ""
func need() -> int: return q.at if only_one() else put.size()
func controls() -> void:
	clear_box()
	if stage != "play": return
	word_answers(q.tray, choose, 170, 74)
	for i in q.tray.size(): if i in put: box.get_child(i).queue_free()
func choose(i: int) -> void:
	if stage != "play" or i in put or need() >= q.parts.size(): return
	var c: String = q.tray[i]
	if c != q.parts[need()]:
		return again(([q.sounds[need()]] if q.sounds.size() else []) + [say(q.word)], "Not that one. Listen again.", "quiet" if level % 6 == 5 else "blend" if slips else "")
	put.append(i)
	fly = 0
	Sound.play("tap", 0.8 + put.size() * 0.1)
	if q.sounds.size() and not str(q.sounds[need() - 1 if not only_one() else q.at]).begins_with("ck"): Sound.say([q.sounds[need() - 1 if not only_one() else q.at]])
	if put.size() == q.parts.size() or only_one():
		clear_box()
		Sound.play("ding")
		if fresh and not q.ghost: load("res://siren/scripts/ReadJob.gd").sure(q.word)
		cheer(["rr_spells", say(q.word)], 3.0)
	controls()
func _process(d: float) -> void:
	super(d)
	fly += d
func tray() -> Rect2:
	var h := minf(ground - 244, 350)
	return Rect2(left() + 336, ground - 8 - h, size.x - left() - 372, h)
func slot(i: int) -> Vector2:
	var k: int = q.parts.size()
	var from := left() + 340
	var g := minf(190, (size.x - from - 50) / k)
	return Vector2((from + size.x - 40) / 2 + (i - (k - 1) / 2.0) * g, tray().get_center().y)
func radius() -> float: return minf(84, (size.x - left() - 390) / q.parts.size() / 2 - 8)
func spots() -> Array:
	var out: Array = [[Vector2(left() + 160, tray().get_center().y - 40), Vector2(150, 150), -1]]
	for i in q.parts.size(): out.append([slot(i), Vector2.ONE * radius(), i])
	return out
func touch(w: Variant) -> void:
	if w == -1: Sound.say([say(q.word)])
	elif w < put.size() and q.sounds.size() and not only_one(): Sound.say([q.sounds[w]])
func draw_bake() -> void:
	var c := Vector2(left() + 160, tray().get_center().y - 40)
	card(c, Vector2(290, 270), "", q.word if q.pic and (not only_one() or stage != "play") else "")
	if not q.pic or only_one() and stage == "play": ear(self, c, 2.4)
	else: ear(self, c + Vector2(118, -106), 0.9)
	var r := tray()
	Art.panel(self, r, Color("8d97a0"))
	Art.panel(self, r.grow(-16), Color("b9c2c8"))
	if stage != "play": Art.panel(self, r.grow(-16), Color(0.95, 0.6, 0.2, 0.35 + (0.0 if Art.calm() else sin(t * 6) * 0.12)))
	for i in q.parts.size():
		var p := slot(i)
		var on: bool = i < put.size() and not only_one() or only_one() and (i != q.at or put.size() > 0)
		if on:
			if fly < 0.35 and i == (q.at if only_one() else put.size() - 1): p = p.lerp(Vector2(size.x / 2, size.y - 60), 1 - fly / 0.35)
			cookie(p - Vector2(0, hop(i, 14) if stage != "play" else 0.0), q.parts[i], stage != "play")
		else:
			draw_arc(p, radius(), 0, TAU, 40, Color("6f7a83"), 6, true)
			if q.ghost or only_one(): ink(self, q.parts[i] if q.ghost else q.from[i], p, int(radius()), Color(0.2, 0.22, 0.25, 0.35))
			if i == need(): draw_arc(p, radius() + 8 + sway(0, 3), 0, TAU, 40, Color("c4472d"), 5, true)
func cookie(p: Vector2, w: String, baked: bool) -> void:
	var r := radius()
	draw_colored_polygon(Art.snipped(p + Vector2(3, 8), r, 26), Color(0.13, 0.09, 0.12, 0.3))
	draw_colored_polygon(Art.snipped(p, r, 26), Color("a8662c") if baked else Color("d3a25e"))
	draw_colored_polygon(Art.snipped(p, r * 0.9, 22), Color("cf8f45") if baked else Color("ecc98c"))
	for k in 5: draw_circle(p + Vector2.from_angle(k * 1.26 + 0.4) * r * 0.74, r * 0.075, Color("5a3322"), true, -1, true)
	ink(self, w, p, int(r * (1.1 if w.length() == 1 else 0.86 if w.length() == 2 else 1.7 / w.length() + 0.12)), Art.INK)
