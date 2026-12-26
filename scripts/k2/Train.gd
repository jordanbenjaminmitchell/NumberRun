extends "res://scripts/k2/ReadAct.gd"
## Alphabet Train: letters climb on board. First by name, then big with little, then in A B C order.
var aboard: Array = []       # letters that have a seat, in the levels that fill the train
var fly := 9.0               # seconds since the last one jumped on
var from := Vector2.ZERO
var used: Array = []

func recipe() -> Array: return Kit.train((level - 1) % 6 + 1, salt)
func fact() -> String: return "letters"
func shape(c: String) -> String: return c.to_upper() if q.up else c
func words() -> String: return {find = "Find the letter you hear", match = "Find the little letter", row = "Which letter is missing?", order = "A B C order"}[q.how]
func fresh_round() -> void:
	used = []
	fly = 9
	if q.how in ["row", "order"]: aboard = []

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.how == "order":
		word_answers(q.pile.map(shape), put, 150, 76)
		var all := box.get_children()
		for i in all.size(): if i in used: all[i].queue_free()
	else: word_answers(q.answers.map(shape), choose, 190, 82)

func put(i: int) -> void:
	if stage != "play" or i in used: return
	var c: String = q.pile[i]
	if c != q.row[aboard.size()]:
		again(["lt_" + c, "tn_no"], "Not yet! What comes first?", "abc")
		return
	used.append(i)
	seat(c, i, q.pile.size())
	Sound.say(["lt_" + c])
	if aboard.size() == 5: cheer(["tn_go"], 2.6)
	controls()

func seat(c: String, i: int, n: int) -> void:
	aboard.append(c)
	fly = 0
	from = Vector2(size.x / 2 + (i - (n - 1) / 2.0) * 170, size.y - 80)
	Sound.play("jump")

func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	var c: String = q.answers[i]
	if i != q.right:
		tried.append(i)
		again(["rr_thats", "lt_" + c] + q.lines.slice(-2 if q.how != "row" else -1), "That is %s." % shape(c), "abc" if q.how == "row" else "")
		return
	seat(c, i, q.answers.size())
	clear_box()
	cheer(["lt_" + c] + ([] if q.how == "row" else [say(Abc.data().key[c])]), 2.6)

func _process(d: float) -> void:
	super(d)
	fly += d
	if stage == "win" and int(wait * 3) != int((wait - d) * 3) and wait < 2: Sound.play("toot", 1.2)

func pitch() -> float: return minf(176, (size.x - left() - 250) / 5)
func car(i: int) -> Vector2:
	return Vector2(left() + 210 + (i + 0.5) * pitch() + away(), ground - 8)
func away() -> float: return -pow(maxf(0, wait - 0.3), 2) * 420 if stage == "win" and not Art.calm() else 0.0

func draw_train() -> void:
	# The track
	for k in int(size.x / 46) + 2: draw_rect(Rect2(k * 46 - 10, ground + 8, 26, 16), Color("7a4e2c"))
	draw_rect(Rect2(0, ground + 2, size.x, 9), Color("55606b"))
	var chug := 0.0 if Art.calm() else absf(sin(t * 9)) * (3.0 if stage == "win" else 0.8)
	var tx := Art.pic("r_engine")
	# It faces the way it leaves
	draw_set_transform(Vector2(left() + away() + 206, 0), 0, Vector2(-1, 1))
	draw_texture_rect(tx, Rect2(0, ground - 176 - chug, 210, 184), false)
	draw_set_transform(Vector2.ZERO)
	for k in 3:
		var u := fposmod(t * 0.5 + k / 3.0, 1.0)
		if not Art.calm(): draw_circle(Vector2(left() + away() + 46 + u * 60, ground - 190 - u * 90), 12 + u * 20, Color(1, 1, 1, 0.5 * (1 - u)), true, -1, true)
	# The seats
	for i in 5:
		var p := car(i)
		draw_line(p + Vector2(-pitch() / 2 - 14, -34), p + Vector2(-pitch() / 2 + 14, -34), Art.INK, 8, true)
		draw_texture_rect(Art.pic("r_car%d" % (i % 3)), Rect2(p + Vector2(-pitch() / 2 + 4, -92 - chug), Vector2(pitch() - 8, 100)), false)
		var c := ""
		if q.how == "row":
			if i != q.gap or stage != "play": c = q.row[i]
		elif i < aboard.size(): c = aboard[i]
		var at := p - Vector2(0, 130)
		if c != "":
			var newest: bool = i == (q.gap if q.how == "row" else aboard.size() - 1) and not aboard.is_empty()
			if newest and fly < 0.6:
				var u := fly / 0.6
				at = from.lerp(at, ease(u, 0.6)) - Vector2(0, sin(u * PI) * 120)
			at.y -= hop(i, 12) if stage in ["pause", "win"] and newest or stage == "win" else 0.0
			tile(at, shape(c), i)
		else:
			var next: bool = stage == "play" and (i == q.gap if q.how == "row" else i == aboard.size())
			draw_rect(Rect2(at - Vector2(46, 46), Vector2(92, 92)), Color(Art.CREAM, 0.85 if next else 0.45))
			draw_dashed_box(Rect2(at - Vector2(46, 46), Vector2(92, 92)), Color("c4472d") if next else Color(Art.INK, 0.35))
			if next: Art.text(self, "?", at, 62, Color("c4472d"))
	if q.how == "match":
		var c := Vector2(center(), 236)
		card(c, Vector2(170, 150), q.want.to_upper() + (q.want if stage != "play" else ""), "")
	elif q.how == "find" and stage == "play": ear(self, Vector2(center(), 236), 1.9)
	elif q.how == "find": card(Vector2(center(), 236), Vector2(210, 160), "", Abc.data().key[q.want])

func draw_dashed_box(r: Rect2, c: Color) -> void:
	for k in 4:
		var a: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][k]
		var b: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][k]
		draw_dashed_line(a, b, c, 5, 13)

func tile(at: Vector2, c: String, i: int) -> void:
	Art.panel(self, Rect2(at - Vector2(48, 50), Vector2(96, 98)), Color(["f6d68a", "cfe3dc", "f2c4b3"][i % 3]))
	ink(self, c, at, 78)

func spots() -> Array:
	if q.how == "row": return range(5).filter(func(i): return i != q.gap or stage != "play").map(func(i): return [car(i) - Vector2(0, 130), Vector2(50, 50), q.row[i]])
	if q.how in ["find", "match"]: return [[Vector2(center(), 236), Vector2(80, 80), ""]]
	return []
func touch(w: Variant) -> void: Sound.say(q.lines if w == "" else ["lt_" + w])
