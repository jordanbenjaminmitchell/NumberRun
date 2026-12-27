extends "res://scripts/Act.gd"
## Story Theater: the curtain opens, paper actors play a number story, and the question comes at the end.
## Small numbers are actors that can be counted by touch. Big numbers are bars, as long as they are big.
var step := -1               # which sentence is being told
var step_t := 0.0
var curtain := 0.0           # 0 shut, 1 open
var groups: Array = []       # {pic, n, box, shown, dir, step, away, dark, who, label}
var touched := {}            # which actors have been counted
var count := 0
var tried: Array = []
var reveal := false
var card := ""               # the number card on the stage
var clap_t := 0.0
var kids := {liam = load("res://blocky/assets/art/pilot_0.png"), ezra = load("res://blocky/assets/art/pilot_1.png")}

func recipe() -> Array:
	var out: Array = Kit.story((level - 1) % 6 + 1, salt)
	if not Save.pals(): return out
	return out.map(func(s):
		var c: Dictionary = s.duplicate()
		c.text = s.text.map(func(x): return Save.cast(x))
		return c)
func fact() -> String: return "story problems"
func words() -> String:
	if step < 0: return "Story time!"
	if stage in ["pause", "win"]: return q.eq.replace("? + ?", "%d + %d" % [q.nums[0], q.nums[1]]).replace("?", str(q.n)).replace("-", "\u2212")
	return q.text[mini(step, 2)]

func ask_lines() -> Array: return []

func _ready() -> void:
	super()
	Sound.say((["boss"] if boss else []) + (["st_come"] if level == 1 or boss else []))

func begin(i: int) -> void:
	setup(i)
	stage = "tell"
	step = -1
	step_t = 0
	touched.clear()
	count = 0
	tried = []
	reveal = false
	card = ""
	cast()
	build()

## The voice button tells the whole story again.
func build() -> void:
	super()
	for c in get_children(): if c is Btn and c.icon_name == "voice":
		for x in c.pressed.get_connections(): c.pressed.disconnect(x.callable)
		c.pressed.connect(again)

func again() -> void:
	if stage in ["play", "tell"]: replay()

## Tells it from the start. The answers tried so far stay gray.
func replay() -> void:
	stage = "tell"
	step = -1
	step_t = 0.9
	touched.clear()
	count = 0
	card = ""
	for g in groups: g.t = 0.0
	clear_box()

## Who is on the stage, and when.
func cast() -> void:
	groups.clear()
	var n: Array = q.nums
	var p: Array = q.pics
	var last: String = p[p.size() - 1]
	var put := func(pic: String, many: int, hidden: bool, when: int, more := {}):
		var g := {pic = pic, n = many, hidden = hidden, step = when, t = 0.0, away = false, dark = false, who = "", sign = ""}
		g.merge(more, true)
		groups.append(g)
	match q.how:
		"add":
			put.call(p[0], n[0], q.unknown == "a", 0)
			put.call(p[0], n[1], q.unknown == "b", 1, {sign = "+"})
		"sub":
			# Those that stay, and those that go
			put.call(p[0], n[2], false, 0)
			put.call(p[0], n[1], q.unknown == "b", 0, {away = true, sign = "-"})
		"part":
			put.call(p[0], n[0], q.unknown == "a", 0 if q.unknown == "c" else 1)
			put.call(last, n[1], q.unknown == "b", 1, {sign = "+"})
		"split":
			put.call(p[0], n[0], false, 0, {dark = true})
			put.call(last, n[1], false, 0, {dark = true})
		"three": for i in 3: put.call(p[i], n[i], false, 0 if i == 0 else 1, {sign = "+" if i else ""})
		"comp":
			put.call(p[0], n[0], q.unknown == "big", 0 if q.unknown != "big" else 1, {who = q.who[0]})
			put.call(p[0], n[1], q.unknown == "small", 1 if q.unknown != "big" else 0, {who = q.who[1]})
		"two":
			for i in 3: put.call(p[0], n[i], false, 0 if i == 0 else 1, {sign = "" if i == 0 else q.unknown[i - 1], away = i > 0 and q.unknown[i - 1] == "-"})

func hall() -> Rect2:
	var side := 190.0 if beast else 120.0
	return Rect2(side, 158, size.x - side * 2 if not beast else size.x - side - 60, ground - 150)

func controls() -> void:
	clear_box()
	if stage == "tell": return
	if stage == "play": answers(q.answers, choose, 260, Callable(), 62, tried)

func go_on() -> void:
	step += 1
	step_t = 0
	if step >= 3:
		step = 2
		stage = "play"
		controls()
		return
	Sound.say([q.lines[step]])
	if step == 1 and q.how in ["add", "sub"]: Sound.play("whoosh")

func choose(i: int) -> void:
	if stage != "play": return
	if i == q.right:
		reveal = true
		clear_box()
		clap_t = 2.6
		Sound.play("clap")
		right("yes%d" % (round_i % 3), "", 4.6)
		msg_t = 0
		Sound.say(["yes%d" % (round_i % 3)] + (["st_yes"] if q.how == "split" else say_num(q.n)))
		burst(Vector2(size.x / 2, 250), 24, 1.1)
		return
	tried.append(i)
	var why := Why.story(q, q.answers[i]) if q.answers[i] is int else {}
	miss(why.lines if why.has("lines") else ["st_no"], why.get("text", "Let's watch it again."))
	# The first miss plays the story once more. After that the pictures stay for counting.
	if tried.size() == 1: replay()
	else: controls()

func _process(d: float) -> void:
	super(d)
	step_t += d
	clap_t = maxf(0, clap_t - d)
	var open := 1.0 if stage in ["tell", "play"] or stage == "pause" and wait > 0.9 or stage == "win" else 0.0
	curtain = move_toward(curtain, open, d * (1.5 if not Art.calm() else 4.0))
	for g in groups: if step >= g.step and curtain > 0.5: g.t = minf(1.0, g.t + d * 1.2)
	if stage == "tell" and step_t > (2.4 if step >= 0 else 0.9) and Sound.quiet() or stage == "tell" and step_t > 9.0: go_on()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200):
		beast.tickle()
		return
	if stage == "tell" and step >= 0 and step_t > 0.4:
		# A tap moves the story along
		Sound.hush()
		go_on()
		return
	if stage != "play" or q.big: return
	var seats := layout()
	for k in range(seats.size() - 1, -1, -1):
		var s: Dictionary = seats[k]
		if not s.has("i") or s.p.distance_to(e.position) > s.s * 0.6: continue
		var id := "%d-%d" % [s.g, s.i]
		if touched.has(id): return
		count += 1
		touched[id] = count
		Sound.play("pop", 0.8 + count * 0.04)
		Sound.say(["n_%d" % count])
		return

# ---------------------------------------------------------------- the stage
## Every actor and card on the stage: {p, s, pic, g, i} or {p, s, q} for a hidden group.
func layout() -> Array:
	var out: Array = []
	var r := hall().grow_individual(-64, -104, -64, -44)
	if q.how == "comp":
		for gi in 2:
			var g: Dictionary = groups[gi]
			var most: int = groups.map(func(x): return x.n).max()
			var s := minf(r.size.y * 0.42, (r.size.x - 130) / maxf(5, most) * 0.98)
			var y := r.position.y + (gi + 0.5) * r.size.y / 2
			out.append({p = Vector2(r.position.x + 34, y), s = 86.0, face = g.who, g = gi})
			if g.hidden and not reveal:
				out.append({p = Vector2(r.position.x + 230, y), s = 92.0, q = true, g = gi})
				continue
			for i in g.n: out.append({p = Vector2(r.position.x + 120 + i * s * 1.02, y), s = s, pic = g.pic, g = gi, i = i})
		return out
	# Groups side by side, each in rows of up to five
	var w := r.size.x / groups.size()
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var c := Vector2(r.position.x + (gi + 0.5) * w, r.get_center().y)
		if g.hidden and not reveal:
			out.append({p = c, s = 150.0, q = true, g = gi})
			continue
		var cols := 5 if g.n > 9 else 4 if g.n > 6 else 3
		cols = mini(cols, maxi(1, g.n))
		var rows := int(ceil(g.n / float(cols)))
		var s := minf(minf((w - 50) / cols, r.size.y / rows), 104.0)
		for i in g.n:
			var in_row := mini(cols, g.n - i / cols * cols)
			out.append({p = c + Vector2((i % cols - (in_row - 1) / 2.0) * s, (i / cols - (rows - 1) / 2.0) * s), s = s * 0.92, pic = g.pic, g = gi, i = i})
	return out

func draw_tale() -> void:
	var h := hall()
	# Boards, a backdrop and the paper sky
	Art.panel(self, h, Color("6b3a2a"))
	var back := h.grow(-16)
	draw_rect(back, Color("8fc0c4") if q.how != "comp" else Color("e3cfa0"))
	if q.how != "comp" and not q.big:
		var pts := PackedVector2Array()
		for i in 25: pts.append(Vector2(back.position.x + back.size.x * i / 24.0, back.end.y - 120 - sin(i * 0.55 + round_i) * 30))
		pts.append(back.end)
		pts.append(Vector2(back.position.x, back.end.y))
		draw_colored_polygon(pts, Color("a9bf7a") if not q.pics[0] in ["duck", "bluefish", "sailboat"] else Color("437388"))
	else: draw_rect(back, Color("f0e2c0"))
	draw_rect(Rect2(back.position.x, back.end.y - 26, back.size.x, 26), Color("a8713f"))
	if q.big: bars(back)
	else: actors(back)
	cards(back)
	drapes(h)

func ease_in(g: Dictionary) -> float:
	return ease(g.t, 0.4) if not Art.calm() else float(g.t > 0)

func actors(back: Rect2) -> void:
	for s in layout():
		var g: Dictionary = groups[s.g]
		if g.t <= 0 and not s.has("face"): continue
		var p: Vector2 = s.p
		var f := ease_in(g)
		var hop := 0.0 if Art.calm() else absf(sin(t * 2.4 + s.get("i", 0) * 0.9 + s.g)) * 5
		if s.has("face"):
			if step >= g.step: face_of(s.face, p, s.s)
			continue
		if s.has("q"):
			hidden(p, s.s, f, g.pic)
			continue
		var from := back.position.x - 60 if s.g == 0 else back.end.x + 60
		var a := 1.0
		if g.away:
			# They come in with the rest, and leave when the story says so
			p.x = lerpf(from, p.x, f)
			if (step >= 1) and not (stage in ["pause", "win"]):
				var go := clampf(step_t * 0.7 - s.i * 0.05, 0, 1) if step == 1 else 1.0
				p += Vector2(0, -sin(go * PI) * 60)
				a = 1 - go * 0.72
			elif stage in ["pause", "win"]: a = 0.28
		else:
			p.x = lerpf(from, p.x, f)
			hop += absf(sin(f * PI * 3)) * 26 * (1 - f)
		var tint := Color(0.2, 0.16, 0.2, a) if g.dark and not reveal else Color(1, 1, 1, a)
		if a > 0.5: Art.shadow(self, p + Vector2(0, s.s * 0.5), s.s * 0.7)
		pin(self, "e_" + s.pic, p - Vector2(0, hop), s.s, 0.0, tint)
		if a < 0.5: draw_line(p + Vector2(-s.s, s.s) * 0.3, p + Vector2(s.s, -s.s) * 0.3, Color("c4472d", 0.8), 6, true)
		var id := "%d-%d" % [s.g, s.i]
		if touched.has(id) and stage == "play":
			var c := p + Vector2(s.s * 0.3, -s.s * 0.34)
			draw_colored_polygon(Art.snipped(c, 19, 14), Color("c4472d"))
			Art.text(self, str(touched[id]), c, 22, Art.CREAM)
	if q.how != "comp" and q.who.size() and step >= 0: face_of(q.who[0], Vector2(back.position.x + 82, back.end.y - 66), 84)
	if q.how == "comp" and reveal: matched()
	if q.how == "three" and reveal: tens()

## Faces of the children and the friends.
func face_of(who: String, p: Vector2, s: float) -> void:
	draw_colored_polygon(Art.snipped(p + Vector2(2, 5), s * 0.6, 20), Color(0.13, 0.09, 0.12, 0.25))
	draw_colored_polygon(Art.snipped(p, s * 0.6, 20), Color("2a7f7a") if who == "liam" else Color("d9692a") if who == "ezra" else Art.CREAM)
	if who in ["liam", "ezra"]:
		var tx: Texture2D = kids[who]
		var k := s * 1.06 / maxf(tx.get_width(), tx.get_height())
		draw_texture_rect(tx, Rect2(p - tx.get_size() * k / 2, tx.get_size() * k), false)
		return
	stand(self, "buddy_" + who, p + Vector2(0, s * 0.42), s * 0.86)

## A bush with a question mark: somebody is in there, but how many?
func hidden(p: Vector2, s: float, f: float, _pic: String) -> void:
	var shake := 0.0 if Art.calm() else sin(t * 9) * 3 * maxf(0, sin(t * 1.3))
	pin(self, "k_bush", p + Vector2(shake, (1 - f) * 200), s * 1.5)
	Art.text(self, "?", p + Vector2(shake, (1 - f) * 200), int(s * 0.7), Art.CREAM)

## Matching partners, so the extra ones stand out.
func matched() -> void:
	var a := layout().filter(func(s): return s.g == 0 and s.has("i"))
	var b := layout().filter(func(s): return s.g == 1 and s.has("i"))
	for i in a.size():
		if i < b.size(): draw_line(a[i].p + Vector2(0, a[i].s * 0.45), b[i].p - Vector2(0, b[i].s * 0.45), Color(Art.INK, 0.4), 5, true)
		else: draw_arc(a[i].p, a[i].s * 0.52, 0, TAU, 24, Color("c4472d"), 6, true)

## Two of the three make ten: that is the quick way.
func tens() -> void:
	for pair in [[0, 1], [1, 2], [0, 2]]:
		if groups[pair[0]].n + groups[pair[1]].n != 10: continue
		var seats := layout()
		for gi in pair:
			var mine := seats.filter(func(s): return s.g == gi)
			var r := Rect2(mine[0].p, Vector2.ZERO)
			for m in mine: r = r.merge(Rect2(m.p - Vector2(m.s, m.s) / 2, Vector2(m.s, m.s)))
			draw_rect(r.grow(5), Color("e9b23b"), false, 7)
		var c := hall()
		Art.text(self, "%d + %d = 10" % [groups[pair[0]].n, groups[pair[1]].n], Vector2(c.get_center().x, c.end.y - 60), 38, Art.INK, 14)
		return

## Big numbers: bars that are as long as they are big, one under the other.
func bars(back: Rect2) -> void:
	var r := back.grow_individual(-150, -96, -40, -46)
	var most := 1.0
	var whole: bool = q.how in ["add", "sub", "part"]
	var total: int = q.nums.max()
	if q.how == "two": total = maxi(q.nums[0], q.nums[0] + (q.nums[1] if q.unknown[0] == "+" else 0) + (q.nums[2] if q.unknown == "++" else 0))
	most = r.size.x / total
	var rows := groups.size() + (1 if whole else 0)
	var tall := minf(82, r.size.y / rows - 12)
	var y := r.position.y + (r.size.y - rows * (tall + 12)) / 2
	var x := r.position.x
	if whole:
		# The whole on top, its two parts below
		var hide: bool = {add = q.unknown == "c", part = q.unknown == "c", sub = q.unknown == "a"}[q.how] and not reveal
		var first := 0 if q.how == "sub" or q.how == "part" and q.unknown == "b" else 1
		var n: int = q.nums[0] if q.how == "sub" else q.nums[2]
		if step >= first: bar(Rect2(x, y, n * most, tall), n, hide, "2f5d8a", q.pics[0] if q.how != "part" else "")
		y += tall + 12
		var two: Array = [groups[0], groups[1]]
		var hides := [q.how == "add" and q.unknown == "a" or q.how == "sub" and q.unknown == "c", q.unknown == "b"]
		for i in 2:
			var g: Dictionary = two[i]
			if step >= g.step and (q.how != "sub" or step >= 1): bar(Rect2(x, y, g.n * most * ease_in(g), tall), g.n, hides[i] and not reveal, ["4e7f4b", "e07a2f"][i] if not g.away else "c4472d", g.pic)
			x += g.n * most
		return
	var run := 0
	for i in groups.size():
		var g: Dictionary = groups[i]
		var left := x
		if q.how == "two" and i:
			if g.away:
				run -= g.n
				left = x + run * most
			else:
				left = x + run * most
				run += g.n
		else: run = g.n
		if step >= g.step:
			bar(Rect2(left, y, g.n * most * ease_in(g), tall), g.n, g.hidden and not reveal, "c4472d" if g.away else ["2f5d8a", "4e7f4b", "d9692a"][i], g.pic, g.sign if q.how == "two" else "")
			if g.who != "": face_of(g.who, Vector2(back.position.x + 74, y + tall / 2), minf(84, tall))
		y += tall + 12
	if q.how == "comp" and (reveal or q.unknown != "d"):
		# The gap between them
		var small: int = mini(groups[0].n, groups[1].n)
		var yy := r.position.y + (r.size.y - rows * (tall + 12)) / 2 + (tall + 12)
		if step >= 1: bar(Rect2(x + small * most, yy, (total - small) * most, tall), total - small, false, "8d867b", "")
	if q.how == "two" and reveal: Art.text(self, "%d" % q.n, Vector2(back.end.x - 80, back.end.y - 66), 70, Color("c4472d"), 14)

func bar(r: Rect2, n: int, hide: bool, c: String, pic: String, sign_text := "") -> void:
	if r.size.x < 4: return
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(3, 8), Vector2(r.end.x + 3, r.position.y + 9), r.end + Vector2(3, 7), Vector2(r.position.x + 3, r.end.y + 7)]), Color(0.13, 0.09, 0.12, 0.25))
	draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y + 1), r.end, Vector2(r.position.x + 1, r.end.y - 1)]), Color(c) if not hide else Color("cbbfa9"))
	if hide: draw_rect(r.grow(-4), Color(Art.INK, 0.5), false, 4)
	var s := "?" if hide else str(n)
	if sign_text != "": s = ("\u2212 " if sign_text == "-" else "+ ") + s
	var c2 := r.get_center()
	if pic != "" and r.size.x > 170:
		pin(self, "e_" + pic, Vector2(r.position.x + r.size.y * 0.55, c2.y), r.size.y * 0.78)
		c2.x += r.size.y * 0.35
	Art.text(self, s, c2, int(minf(r.size.y * 0.7, maxf(26, r.size.x * 0.6))), Art.CREAM if not hide else Art.INK)

## Number cards on the edge of the stage: what the whole was, or is now.
func cards(back: Rect2) -> void:
	var s := ""
	if not q.big:
		match q.how:
			"add": if step >= 1 and q.unknown != "c": s = "%d now" % q.nums[2]
			"sub":
				if q.unknown != "a": s = "%d at first" % q.nums[0]
				elif step >= 1: s = "%d left" % q.nums[2]
			"part": if q.unknown == "b": s = "%d in all" % q.nums[2]
			"split": s = "%d in all" % q.nums[2]
			"comp":
				if step >= 1 and q.unknown == "big": s = "%d apart" % q.nums[2]
				elif step >= 1 and q.unknown == "small": s = "%d apart" % q.nums[2]
	if s == "" or step < 0: return
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 48
	var c := Vector2(back.get_center().x, back.end.y - 40)
	Art.panel(self, Rect2(c - Vector2(w / 2, 30), Vector2(w, 60)), Color("f6d68a"))
	Art.text(self, s, c, 40, Art.INK)

func drapes(h: Rect2) -> void:
	var half := h.size.x / 2 + 20
	var open := ease(curtain, -1.8)
	var w := lerpf(half, 62, open)
	var tx := Art.pic("k_curtain")
	draw_texture_rect(tx, Rect2(h.position.x - 8, h.position.y + 4, w, h.size.y - 2), false)
	draw_set_transform(Vector2(h.end.x + 8, 0), 0, Vector2(-1, 1))
	draw_texture_rect(tx, Rect2(0, h.position.y + 4, w, h.size.y - 2), false)
	draw_set_transform(Vector2.ZERO)
	var v := Art.pic("k_valance")
	draw_texture_rect(v, Rect2(h.position.x - 18, h.position.y - 12, h.size.x + 36, 74), false)
	# The audience claps
	if clap_t > 0 or stage == "win":
		for i in 6:
			var up := 0.0 if Art.calm() else absf(sin(t * 9 + i * 1.3)) * 22
			stand(self, "buddy_" + ["meadow", "ocean", "farm", "snow", "town", "candy"][i], Vector2(size.x / 2 + (i - 2.5) * 130, size.y + 14 - up), 104)
