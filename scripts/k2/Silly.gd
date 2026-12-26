extends "res://scripts/k2/ReadAct.gd"
## Silly Sentences: words fell off the line. Hang them up again in order, then pick marks, little joining words, and the one that is written right.
var up: Array = []
func recipe() -> Array: return Kit.silly((level - 1) % 6 + 1, salt)
func fact() -> String: return "sentences"
func words() -> String: return {build = "Put the words in order", mark = "Which mark does it need?", join = "Which word fits?", right = "Which one is right?"}[q.how]
func fresh_round() -> void: up = []
func controls() -> void:
	clear_box()
	if stage != "play": return
	match q.how:
		"build":
			word_answers(q.pile, hang, 200, 50)
			for i in q.pile.size(): if i in up: box.get_child(i).queue_free()
		"mark":
			answers(["period", "question mark"], choose, 330, func(b: Btn, c: Vector2, w: String):
				Art.text(b, "." if w == "period" else "?", c - Vector2(0, 44 if w == "period" else 22), 110 if w == "period" else 78, Art.CREAM)
				ink(b, w, c + Vector2(0, 40), 28, Art.CREAM), 62, tried)
		"join": word_answers(q.answers, choose)
		"right": pass
func hang(i: int) -> void:
	if stage != "play" or i in up: return
	var w: String = q.pile[i]
	if w != q.row[up.size()]:
		var first := up.is_empty()
		return again([say(w)] + (["sl_cap"] if first else ["sl_end"] if w[-1] in ".?!" else [q.whole]), "Look for the big letter." if first else "Not yet. Listen again.", "sentence")
	up.append(i)
	Sound.play("tap", 0.9 + up.size() * 0.06)
	Sound.say([say(w)])
	if up.size() == q.row.size():
		clear_box()
		cheer([q.whole], 3.4)
	controls()
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	if i != q.right:
		tried.append(i)
		return again({mark = ["sl_askm" if q.right == 1 else "sl_tellm"], join = [say(q.answers[i]), "sl_join"] + q.lines.slice(1), right = ["sl_fix"]}[q.how], {mark = "Does it ask, or does it tell?", join = "Try another word.", right = "Look at the start and the end."}[q.how], "sentence" if q.how == "right" else "")
	clear_box()
	cheer([q.whole], 3.6)
func strip_at(i: int) -> Rect2: return Rect2(left() + 30, 184 + i * 122, size.x - left() - 80, 106)
func spots() -> Array:
	if q.how == "right" and stage == "play": return range(q.answers.size()).filter(func(i): return not i in tried).map(func(i): return [strip_at(i).get_center(), strip_at(i).size / 2, i])
	return [[Vector2(center(), 270), Vector2((size.x - left()) / 2 - 40, 70), -1]]
func touch(w: Variant) -> void:
	if w == -1: Sound.say(ask_lines().slice(1) if stage == "play" else [q.whole])
	else:
		Sound.play("tap")
		choose(w)
## Words with room between them, over as many lines as they need.
func line_up(list: Array, px: int, room: float) -> Array:
	var rows: Array = [[]]
	var x := 0.0
	for w in list:
		var wd := maxf(wide(w, px) + 40, 80)
		if x + wd > room and x > 0:
			rows.append([])
			x = 0
		rows[-1].append([w, wd])
		x += wd + 12
	return rows
func draw_silly() -> void:
	var done := stage != "play"
	if q.how == "right":
		for i in q.answers.size():
			var r := strip_at(i)
			if done and i == q.right: r.position.y -= hop(0, 8)
			Art.panel(self, r, Color("d8cfbd") if i in tried else Color("cfe3c4") if done and i == q.right else Art.CREAM)
			ink(self, q.answers[i], r.get_center(), fit_px(q.answers[i], r.size.x - 60, 56), Color("8a8072") if i in tried or done and i != q.right else Art.INK)
		return
	var y := 206.0
	draw_line(Vector2(left() - 20, y), Vector2(size.x - 20, y), Color("7a4e2c"), 6, true)
	if q.how == "build":
		var rows := line_up(q.row, 54, size.x - left() - 90)
		var n := 0
		for k in rows.size():
			var wd: float = rows[k].reduce(func(a, b): return a + b[1] + 12, -12.0)
			var x: float = center() - wd / 2
			if k: draw_line(Vector2(left() - 20, y + k * 122), Vector2(size.x - 20, y + k * 122), Color("7a4e2c"), 6, true)
			for w in rows[k]:
				var r := Rect2(x, y + k * 122 + 8, w[1], 92)
				if n < up.size():
					var tilt := sway(n, 3)
					Art.panel(self, Rect2(r.position + Vector2(tilt, hop(n, 10) if done else 0.0), r.size), Art.CREAM)
					ink(self, w[0], r.get_center() + Vector2(tilt, hop(n, 10) if done else 0.0), 54)
					for s in [0.25, 0.75]: draw_rect(Rect2(r.position.x + r.size.x * s - 5 + tilt, r.position.y - 16, 10, 30), Color("c4472d"))
				else: draw_dashed_box_(r, Color("c4472d") if n == up.size() else Color(Art.INK, 0.4))
				x += w[1] + 12
				n += 1
		if done or rows.size() == 1: pic(self, q.what, Vector2(center(), ground - 80 - (hop() if done else 0.0)), 150 if rows.size() == 1 else 120)
		return
	var s: String = q.text + (" " if q.how == "mark" and not done else "")
	if q.how == "mark" and done: s = q.text + q.answers[q.right]
	if q.how == "join" and done: s = q.full
	var px := fit_px(s, size.x - left() - 200, 66)
	var wd := wide(s, px) + 90
	Art.panel(self, Rect2(center() - wd / 2, y + 8, wd, 130), Art.CREAM)
	for u in [0.12, 0.88]: draw_rect(Rect2(center() - wd / 2 + wd * u - 6, y - 10, 12, 36), Color("c4472d"))
	ink(self, s, Vector2(center() - (14 if q.how == "mark" and not done else 0), y + 74), px)
	if q.how == "mark" and not done: draw_rect(Rect2(center() + wd / 2 - 66, y + 96, 36, 8), Color("c4472d"))
	stand(self, "buddy_town", Vector2(center(), ground - (hop() if done else 0.0)), 150)
func draw_dashed_box_(r: Rect2, c: Color) -> void:
	draw_rect(r, Color(Art.CREAM, 0.45))
	for a in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]: draw_dashed_line(a[0], a[1], c, 4, 12)
