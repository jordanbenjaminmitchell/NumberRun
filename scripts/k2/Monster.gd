extends "res://scripts/k2/ReadAct.gd"
## Word Monster: he only eats the right words. Everything else is yucky.
var got: Array = []
var bite := {}               # what flies into his mouth
var chew := 9.0
var yuck := 9.0
var full := 0.0
func recipe() -> Array: return Kit.monster((level - 1) % 6 + 1, salt)
func fact() -> String: return "what words mean"
func words() -> String:
	return ["Feed him %s" % ("toy animals" if q.sign == "animals" else q.sign), "What is the opposite?", "What am I?", "What means the same?", "Put them together", "One word that means..."][(level - 1) % 6]
func fresh_round() -> void:
	got = []
	bite = {}
func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.how == "all":
		picture_answers(q.pile, feed)
		for i in q.pile.size(): if i in got: box.get_child(i).queue_free()
	elif q.pics: picture_answers(q.answers, choose, true)
	else: word_answers(q.answers, choose, 300)
func mouth() -> Vector2: return Vector2(size.x * 0.7, ground - 150)
func throw(i: int, n: int, w: String) -> void:
	bite = {w = w, from = Vector2(size.x / 2 + (i - (n - 1) / 2.0) * 240, size.y - 80), t = 0.0}
	Sound.play("whoosh", 1.2)
func feed(i: int) -> void:
	if stage != "play" or i in got or i in tried: return
	var w: String = q.pile[i]
	if not w in q.good:
		tried.append(i)
		yuck = 0
		Sound.play("squeak")
		return again([say(w), "mn_yuck"] + q.lines, "Yuck!")
	got.append(i)
	throw(i, q.pile.size(), w)
	Sound.say([say(w), "mn_yum"])
	if got.size() == q.good.size(): cheer([say(w), "mn_yum"], 3.0)
	controls()
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	if i != q.right:
		tried.append(i)
		yuck = 0
		return again([say(q.answers[i]), "mn_yuck"] + q.lines, "Yuck!")
	throw(i, q.answers.size(), q.answers[i])
	clear_box()
	cheer(q.won, 3.2)
func _process(d: float) -> void:
	super(d)
	chew += d
	yuck += d
	full = lerpf(full, float(round_i) / rounds.size(), minf(1, d * 2))
	if not bite.is_empty():
		bite.t += d * 1.9
		if bite.t >= 1:
			bite = {}
			chew = 0
			Sound.play("chomp")
			burst(mouth(), 8, 0.5, ["e9b23b", "fbf3e0"])
func spots() -> Array: return [[Vector2((left() + size.x * 0.52) / 2, 320), Vector2(size.x * 0.24, 130), 0]]
func touch(_w: Variant) -> void: Sound.say(q.lines)
func draw_monster() -> void:
	var open: bool = not bite.is_empty() or chew < 0.9 and fposmod(chew * 5, 1) < 0.5 or stage == "play" and fposmod(t, 4) > 3.5
	var p := Vector2(size.x * 0.7, ground + 8)
	var shake := sin(yuck * 40) * 10 * maxf(0, 1 - yuck * 2)
	var tx := Art.pic("r_monster_open" if open and yuck > 0.6 else "r_monster_yuck" if yuck < 0.9 else "r_monster")
	var s := (0.92 + full * 0.16) * minf(1.0, (ground - 150) / 400.0)
	var jig := 0.0 if Art.calm() else sin(t * 2.6) * 0.02
	Art.shadow(self, p, 330 * s)
	draw_set_transform(p + Vector2(shake, 0), 0, Vector2(s * (1 + jig), s * (1 - jig)))
	draw_texture_rect(tx, Rect2(-tx.get_width() / 2.0, -tx.get_height(), tx.get_width(), tx.get_height()), false)
	draw_set_transform(Vector2.ZERO)
	# What he is asking for
	var r := Rect2(left(), 186, size.x * 0.52 - left(), 236)
	Art.panel(self, r, Art.CREAM)
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 6, 300), Vector2(r.end.x + 46, 330), Vector2(r.end.x - 6, 350)]), Art.CREAM)
	ear(self, Vector2(r.end.x - 40, r.position.y + 38), 0.9)
	var c := r.get_center()
	var done := stage != "play"
	if q.how == "all":
		ink(self, q.sign, c - Vector2(0, 62), fit_px(q.sign, r.size.x - 110, 54), Color("7a3e5d"))
		for k in q.good.size():
			var at := c + Vector2((k - 1) * 120, 40)
			if k < got.size(): pic(self, q.pile[got[k]], at, 92)
			else: draw_arc(at, 42, 0, TAU, 30, Color("b9ae98"), 5, true)
	elif done:
		ink(self, q.answers[q.right], c - Vector2(0, 0 if not Abc.has_pic(q.answers[q.right]) else -66), fit_px(q.answers[q.right], r.size.x - 60, 70), Color("4e7f4b"))
		if Abc.has_pic(q.answers[q.right]): pic(self, q.answers[q.right], c - Vector2(0, 40), 120)
	elif (level - 1) % 6 == 4 and Abc.has_pic(q.sign.split(" + ")[0]) and Abc.has_pic(q.sign.split(" + ")[1]):
		var two: PackedStringArray = q.sign.split(" + ")
		for k in 2:
			pic(self, two[k], c + Vector2(k * 220 - 110, -34), 110)
			ink(self, two[k], c + Vector2(k * 220 - 110, 62), 44)
		Art.text(self, "+", c, 60, Color("c4472d"))
	else:
		var px := fit_px(q.sign, r.size.x - 80, 72)
		if px < 40:
			var two := halve(q.sign)
			for k in 2: ink(self, two[k], c + Vector2(0, k * 62 - 26), fit_px(two[k], r.size.x - 60, 50))
		else: ink(self, q.sign, c + Vector2(0, 8), px)
	if not bite.is_empty():
		var u: float = bite.t
		var at: Vector2 = bite.from.lerp(mouth(), u) - Vector2(0, sin(u * PI) * 160)
		if q.pics: pic(self, bite.w, at, 110 * (1 - u * 0.4), u * 3)
		else: card(at, Vector2(wide(bite.w, 44) + 50, 76) * (1 - u * 0.3), bite.w)
