extends "res://scripts/k2/ReadAct.gd"
## Rhyme Rockets: words that rhyme are the fuel. Every right one lifts the rocket closer to the moon.
var up := 0.0
var got: Array = []
func recipe() -> Array: return Kit.rhyme((level - 1) % 6 + 1, salt)
func fact() -> String: return "rhymes"
func words() -> String:
	return {pick = "Which one rhymes?", odd = "Which one does not rhyme?", put = "Put the sounds together", change = "Change the first sound", all = "Find all the rhymes"}[q.how]
func fresh_round() -> void: got = []
func controls() -> void:
	clear_box()
	if stage != "play": return
	var list: Array = q.pile if q.how == "all" else q.answers
	picture_answers(list, choose, level % 6 in [3, 5, 0])
	if q.how == "all": for i in list.size(): if i in got: box.get_child(i).queue_free()
func choose(i: int) -> void:
	if stage != "play" or i in tried or i in got: return
	if q.how == "all":
		var w: String = q.pile[i]
		if not w in q.good:
			tried.append(i)
			return again([say(w), "ry_ends", say(q.sign)], "Listen to the end of the word.", "rhyme")
		got.append(i)
		Sound.play("sparkle")
		Sound.say([say(w), "ry_yes", say(q.sign)])
		if got.size() == q.good.size(): cheer(q.won)
		controls()
		return
	if i != q.right:
		tried.append(i)
		var w: String = q.answers[i]
		return again([say(w)] + ([say(q.sign), "ry_ends"] if q.how == "pick" else ["ry_ends"] if q.how == "odd" else q.lines.slice(-3 if q.how == "change" else 1)), "Listen again.", "rhyme" if q.how in ["pick", "odd"] else "blend" if q.how == "put" else "")
	clear_box()
	burst(rocket_at() + Vector2(0, 60), 18, 0.9, ["e9b23b", "e07a2f", "fbf3e0"])
	Sound.play("whoosh")
	cheer(q.won, 3.2)
func _process(d: float) -> void:
	super(d)
	var goal := (round_i + (1.0 if stage != "play" else 0.0)) / rounds.size()
	up = lerpf(up, goal, minf(1, d * 2.5))
func rocket_at() -> Vector2:
	return Vector2(size.x - 170, lerpf(ground - 90, 250, up)) - Vector2(0, pow(maxf(0, wait - 0.4), 2) * 300 if stage == "win" and not Art.calm() else 0.0)
func draw_rhyme() -> void:
	var x := size.x - 170
	pic(self, "moon", Vector2(x + 70, 210), 110)
	draw_dashed_line(Vector2(x, ground - 30), Vector2(x, 240), Color(1, 1, 1, 0.5), 5, 14)
	for i in rounds.size() + 1: draw_circle(Vector2(x, lerpf(ground - 90, 250, float(i) / rounds.size())), 9, Color("e9b23b") if i <= round_i + int(stage != "play") else Color(1, 1, 1, 0.5), true, -1, true)
	var p := rocket_at() + Vector2(sway(0, 4), 0)
	if stage != "play" or up * rounds.size() - round_i > 0.05:
		for k in 3: draw_circle(p + Vector2((k - 1) * 10, 74 + fposmod(t * 90 + k * 14, 40)), 13 - k * 2, Color(["e07a2f", "e9b23b", "c4472d"][k]), true, -1, true)
	pin(self, "sticker_rocket", p, 150)
	var c := Vector2((left() + size.x - 300) / 2, (180 + ground) / 2)
	match q.how:
		"pick", "all":
			card(c, Vector2(300, 280), q.sign, q.sign)
			ear(self, c + Vector2(120, -110), 0.9)
			if q.how == "all": for k in q.good.size():
				var at := c + Vector2(250 if k == 1 else -250, -70 if k < 2 else 80) if k < 2 else c + Vector2(-250, 90)
				if k < got.size(): card(at, Vector2(140, 140), "", q.pile[got[k]])
				else: draw_arc(at, 50, 0, TAU, 30, Color(1, 1, 1, 0.5), 5, true)
		"odd":
			var n: int = q.answers.size()
			for i in n:
				var on: bool = stage == "play" or i != q.right
				var at := c + Vector2((i - (n - 1) / 2.0) * minf(180, (size.x - left() - 340) / n), 0 if on else -30 - minf(anim, 1) * 60)
				card(at, Vector2(150, 170), q.answers[i] if stage != "play" else "", q.answers[i], Art.CREAM if on else Color("d8cfbd"))
		"put", "change":
			var done := stage != "play"
			var gap := lerpf(70, 0, minf(1, anim * 2.5)) if done else 70.0 + sway(0, 8)
			var first: String = q.signs[1] if q.how == "change" else q.signs[0]
			var rest: String = q.rime if q.how == "change" else q.signs[1]
			var px := 110
			var wa := maxf(wide(first, px) + 50, 120)
			var wb := wide(rest, px) + 50
			var full := wa + wb + gap
			var a := Vector2(c.x - full / 2 + wa / 2, c.y + (60 if done else 0))
			if q.how == "change" and not done:
				card(a, Vector2(wa, 150), q.signs[0], "", Color("d8cfbd"), Color("8a8072"))
				card(a - Vector2(0, 142 + sway(1, 6)), Vector2(wa * 0.8, 90), first, "", Color("f6d68a"), Color("c4472d"))
			else: card(a, Vector2(wa, 150), first, "", Color("f6d68a"), Color("c4472d"))
			card(Vector2(c.x + full / 2 - wb / 2, a.y), Vector2(wb, 150), rest)
			if done: pic(self, q.answers[q.right], c - Vector2(0, 110 + hop()), 150)
func spots() -> Array: return [[Vector2((left() + size.x - 300) / 2, (180 + ground) / 2), Vector2(200, 150), "ear"]]
func touch(_w: Variant) -> void: Sound.say([say(q.sign)] if q.how in ["pick", "all"] else q.lines)
