extends "res://scripts/k2/ReadAct.gd"
## Read and Do: a note says what to do. The child reads it and makes it happen. Nothing is read out before it is asked for.
var job := 0
var picked: Array = []       # toys that were tapped
var hold := -1
var spot_ := {}              # where toys were dropped
var placed := -1
var helped := false
func recipe() -> Array: return Kit.doit((level - 1) % 6 + 1, salt)
func fact() -> String: return "reading and doing"
func words() -> String: return "Read it, then do it!"
func j() -> Dictionary: return q.jobs[mini(job, q.jobs.size() - 1)]
func ask_lines() -> Array: return ["do_read"] if not helped and fresh and slips == 0 and anim < 1 else ["do_help"] + q.jobs.map(func(x): return x.say)
func fresh_round() -> void:
	job = 0
	picked = []
	hold = -1
	spot_ = {}
	placed = -1
	helped = false
func toys() -> Array:
	var x: Dictionary = q.jobs[0]
	match x.do:
		"size": return [{w = x.what, s = 96.0, big = "little"}, {w = q.toys.filter(func(w): return w != x.what)[0], s = 130.0, big = ""}, {w = x.what, s = 190.0, big = "big"}]
		"many":
			var out: Array = []
			for i in x.n + 1: out.append({w = x.what, s = 100.0, big = ""})
			out.insert(1, {w = q.toys.filter(func(w): return w != x.what)[0], s = 110.0, big = ""})
			return out
		"ball": return []
	return q.toys.map(func(w): return {w = w, s = 104.0, big = ""})
func room() -> bool: return q.jobs[0].do == "put"
func controls() -> void:
	clear_box()
	if stage == "play" and j().do == "many": box.add_child(big_button(Rect2(size.x / 2 - 130, size.y - 134, 260, 110), "", "Done", counted))
func note_box() -> Rect2: return Rect2(center() - minf(520, (size.x - left() - 60) / 2), 164, minf(1040, size.x - left() - 60), 84 if q.jobs.size() == 1 else 128)
func box_at() -> Rect2: return Rect2(size.x * 0.6 - 110, ground - 226, 220, 134)
func home(i: int) -> Vector2:
	var n := toys().size()
	if room(): return Vector2(left() + 70 + i * minf(118, (size.x * 0.6 - 260 - left()) / 2.6), ground - 4 + (i % 2) * 12)
	return Vector2(center() + (i - (n - 1) / 2.0) * minf(200, (size.x - left() - 80) / n), ground - 24)
func toy_at(i: int) -> Vector2: return spot_.get(i, home(i))
func balls() -> Array: return q.balls if q.jobs.any(func(x): return x.do == "ball") else []
func ball_at(i: int) -> Vector2:
	if room(): return Vector2(size.x - 200 + (i % 2) * 110, ground - 206 + (i / 2) * 142)
	return Vector2(center() + (i - 1.5) * minf(210, (size.x - left() - 80) / 4), ground - 110)
func ball_r() -> float: return 46.0 if room() else 78.0
func spots() -> Array:
	var out: Array = []
	for i in balls().size(): out.append([ball_at(i), Vector2.ONE * (ball_r() + 6), "ball%d" % i])
	var all := toys()
	for i in all.size(): out.append([toy_at(i) - Vector2(0, all[i].s / 2), Vector2(minf(all[i].s / 2 + 8, 80), all[i].s / 2 + 8), i])
	# Every word on the note says itself
	for w in note_words(): out.append([w[1], w[2], "say " + w[0]])
	return out
func touch(w: Variant) -> void:
	if w is String and w.begins_with("say "): return Sound.say([say(w.substr(4))])
	if stage != "play": return
	var x := j()
	if w is String:
		var c: String = q.balls[int(w.substr(4))]
		if x.do == "ball" and x.color == c: return step(ball_at(int(w.substr(4))))
		return wrong([say(c)])
	var toy: Dictionary = toys()[w]
	match x.do:
		"put":
			hold = w
			Sound.say([say(toy.w)])
		"size":
			if toy.w == x.what and toy.big == x.size: step(toy_at(w) - Vector2(0, 60))
			else: wrong([say(toy.big), say(toy.w)] if toy.big != "" else [say(toy.w)])
		"many":
			if toy.w != x.what: return wrong([say(toy.w)])
			if w in picked: picked.erase(w)
			else: picked.append(w)
			Sound.play("pop", 0.9 + picked.size() * 0.1)
			Sound.say(["n_%d" % picked.size()])
		_: Sound.say([say(toy.w)])
func moved(p: Vector2) -> void: if hold >= 0: spot_[hold] = Vector2(clampf(p.x, left(), size.x - 40), clampf(p.y + 50, 240, ground + 10))
## Where a toy is, seen from the box.
func where(p: Vector2) -> String:
	var b := box_at()
	var c := p - Vector2(0, 50)
	if c.x > b.position.x - 10 and c.x < b.end.x + 10:
		if c.y < b.position.y + 6: return "on"
		return "in" if c.y < b.end.y - 6 else "under"
	return "next to" if c.x > b.position.x - 150 and c.x < b.end.x + 150 and c.y > b.position.y - 60 else ""
const REST := {"in": Vector2(0, 98), "on": Vector2(0, 2), "under": Vector2(0, 222), "next to": Vector2(-170, 222)}
func let_go(p: Vector2) -> void:
	if hold < 0: return
	var i := hold
	hold = -1
	if not spot_.has(i) or stage != "play": return
	var at := where(p + Vector2(0, 50))
	var x := j()
	if at == "": spot_.erase(i)
	elif toys()[i].w == x.what and at == x.where:
		var b := box_at()
		var to: Vector2 = Vector2(b.get_center().x, b.position.y) + REST[at]
		if at == "next to" and p.x > b.get_center().x: to.x = b.end.x + 60
		spot_[i] = to
		placed = i
		step(to - Vector2(0, 50))
	else:
		spot_.erase(i)
		wrong([say(toys()[i].w)] + ([say("next"), say("to")] if at == "next to" else [say(at)]))
func counted() -> void:
	if stage != "play": return
	if picked.size() == j().n: return step(Vector2(center(), ground - 100))
	var n := picked.size()
	wrong(["n_%d" % n])
	picked = []
func wrong(lines: Array) -> void:
	helped = true
	miss(lines + ["do_help", j().say], "Let's read it together.")
func step(p: Vector2) -> void:
	burst(p, 16, 0.8)
	Sound.play("sparkle")
	if job + 1 < q.jobs.size():
		job += 1
		Sound.say(["yes%d" % (round_i % 3)])
		controls()
		return
	clear_box()
	cheer(q.jobs.map(func(x): return x.say), 2.4 + q.jobs.size() * 1.6)
func note_words() -> Array:
	var out: Array = []
	var r := note_box()
	for k in q.jobs.size():
		var s: String = q.jobs[k].text
		var px := fit_px(s, r.size.x - 130, 54)
		var gap := wide(" ", px)
		var x := r.get_center().x - wide(s, px) / 2
		var y: float = r.position.y + (r.size.y / 2 if q.jobs.size() == 1 else 38.0 + k * 54)
		for w in s.split(" "):
			var wd := wide(w, px)
			out.append([w.rstrip(".").to_lower(), Vector2(x + wd / 2, y), Vector2(wd / 2 + 6, 27), px, w, k])
			x += wd + gap
	return out
const TINT := {red = "c4472d", blue = "2f6f9f", yellow = "e9b23b", green = "4e7f4b", black = "2a2622", white = "ffffff"}
func draw_doit() -> void:
	# A wooden floor and a wall
	draw_rect(Rect2(0, 124, size.x, ground - 150), Color("e8d2a6"))
	for i in int(size.x / 90) + 1: draw_rect(Rect2(i * 90, 124, 42, ground - 150), Color("e2c994"))
	draw_rect(Rect2(0, ground - 34, size.x, 14), Color("8a5a3a"))
	draw_rect(Rect2(0, ground - 20, size.x, 60), Color("b98147"))
	Art.panel(self, note_box(), Art.CREAM)
	for w in note_words(): ink(self, w[4], w[1], w[3], Color("b9ae98") if w[5] < job or stage != "play" and w[5] < job + 1 else Art.INK)
	if room() and balls().size():
		var y := ground - 160
		draw_rect(Rect2(size.x - 262, y, 232, 14), Color("8a5a3a"))
		for s in [0.0, 1.0]: draw_colored_polygon(PackedVector2Array([Vector2(size.x - 244 + s * 180, y + 14), Vector2(size.x - 226 + s * 180, y + 14), Vector2(size.x - 244 + s * 180, y + 40)]), Color("6f4526"))
	for i in balls().size():
		var p := ball_at(i)
		var c := Color(TINT[q.balls[i]])
		var r := ball_r()
		if stage != "play" and j().get("color", "") == q.balls[i]: p.y -= hop(0, 26)
		Art.shadow(self, Vector2(p.x, p.y + r), r * 2)
		draw_circle(p, r, c.darkened(0.25), true, -1, true)
		draw_circle(p - Vector2(2, 3), r * 0.95, c, true, -1, true)
		draw_arc(p, r * 0.72, PI * 1.05, PI * 1.5, 12, Color(1, 1, 1, 0.5 if q.balls[i] != "white" else 0.0), r * 0.13, true)
		if q.balls[i] == "white": draw_arc(p, r * 0.96, 0, TAU, 40, Color("b9ae98"), 4, true)
	var all := toys()
	if room():
		var b := box_at()
		Art.shadow(self, Vector2(b.get_center().x, ground + 4), 330)
		for s in [0.0, 1.0]: draw_rect(Rect2(lerpf(b.position.x + 4, b.end.x - 26, s), b.end.y - 4, 22, 100), Color("7a4e2c"))
		Art.panel(self, b, Color("8a5a2c"))
		if placed >= 0 and j().get("where", q.jobs[0].where) == "in" or placed >= 0 and q.jobs[0].where == "in": toy(placed, all)
		Art.panel(self, Rect2(b.position + Vector2(-6, 62), b.size - Vector2(-12, 62)), Color("d8a869"))
		draw_rect(Rect2(b.position + Vector2(94, 66), Vector2(32, b.size.y - 74)), Color("c28f4f"))
	for i in all.size():
		if room() and i == placed and q.jobs[0].where == "in" or i == hold: continue
		toy(i, all)
	if hold >= 0: toy(hold, all)
func toy(i: int, all: Array) -> void:
	var p := toy_at(i)
	var on := i in picked
	if stage != "play" and (i == placed or on or q.jobs[0].do == "size" and all[i].big == q.jobs[0].size): p.y -= hop(i, 14)
	if hold != i and i != placed: Art.shadow(self, p + Vector2(0, 2), all[i].s)
	if on: draw_circle(p - Vector2(0, all[i].s / 2), all[i].s * 0.62, Color("e9b23b", 0.8), true, -1, true)
	pic(self, all[i].w, p - Vector2(0, all[i].s / 2 - (8 if hold != i and i != placed else 0)), all[i].s)
