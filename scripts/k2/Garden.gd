extends "res://scripts/Act.gd"
## Graph Garden: friends line up in a picture graph, bars grow like hedges, and lengths make a line plot.
var set_to: Array = []       # how high each column is now
var line: Array = []         # L1: who is waiting
var hops: Array = []         # {pic, from, to, t, col, h}
var at := 0                  # plots: which thing is next
var marks := {}              # plots: length -> how many X's
var asking := false
var tried: Array = []
var pulling := -1
var wrong := -1
var wrong_t := 0.0
var stamp := {}              # the newest X
var show_grow: Array = []    # drawn heights
var fly_t := 0.0
const HEDGE := ["c4472d", "2f5d8a", "e9b23b", "7a3e5d"]

func recipe() -> Array: return Kit.garden((level - 1) % 6 + 1, salt)
func mode_id() -> String: return "meas"
func fact() -> String: return "picture graphs" if q.kind == "pict" else "bar graphs" if q.kind == "bar" else "line plots"
func words() -> String:
	if stage in ["pause", "win"] and asking: return q.ask.get("words", "")
	if asking: return q.ask.words
	match q.kind:
		"pict": return "Where does it go?"
		"bar": return "Count, then grow the bars"
		"plot": return "Put an X at %d inches" % q.lengths[at] if at < q.lengths.size() else ""
	return "How long is it? Tap the number."
func ask_lines() -> Array:
	return q.ask.lines if asking else q.lines

func begin(i: int) -> void:
	setup(i)
	asking = false
	tried = []
	at = 0
	marks = {}
	stamp = {}
	hops.clear()
	pulling = -1
	wrong_t = 0
	if q.has("counts"):
		set_to = q.counts.map(func(_v): return 0)
		show_grow = q.counts.map(func(_v): return 0.0)
		line.clear()
		for k in q.counts.size(): for n in q.counts[k]: line.append(k)
		line = Kit.mix(rng, line)
	build()

# ---------------------------------------------------------------- the graph
func plot() -> Rect2:
	if q.kind == "pict": return Rect2(size.x / 2 - 250, 200, minf(size.x / 2 + 200, 860), ground - 270)
	return Rect2(size.x / 2 - 20, 200, size.x / 2 - 40, ground - 280)

func top() -> int:
	return 5 if q.kind == "pict" else 8

func cell() -> Vector2:
	return Vector2(plot().size.x / q.counts.size(), plot().size.y / top())

func column(k: int) -> Rect2:
	var c := cell()
	return Rect2(plot().position.x + k * c.x, plot().position.y - 10, c.x, plot().size.y + 86)

func controls() -> void:
	clear_box()
	if stage != "play": return
	if asking:
		if q.ask.how != "top": answers(q.ask.answers, choose, 220, Callable(), 62, tried)
		return
	if q.kind == "bar": box.add_child(big_button(Rect2(size.x / 2 - 150, size.y - 140, 300, 124), "check", "Done", check))
	if q.kind == "pict":
		for k in q.things.size():
			var w := 200.0
			var b := Btn.make(Rect2(plot().position.x + (k + 0.5) * cell().x - w / 2, size.y - 140, w, 124), "", "", Color(HEDGE[k]), sort.bind(k))
			b.set_meta("read", Kit.PLURAL[q.things[k]])
			b.draw_more = func(n: Btn, c: Vector2): pin(n, "e_" + q.things[k], c, 96)
			box.add_child(b)

## Picture graph: the one in front goes where it belongs.
func sort(k: int) -> void:
	if stage != "play" or asking or line.is_empty(): return
	if line[0] != k:
		wrong = line[0]
		wrong_t = 1.4
		miss(["gg_notthere"], "Look for its picture.")
		return
	line.pop_front()
	set_to[k] += 1
	var h: int = set_to[k]
	hops.append({pic = "e_" + q.things[k], from = front(), to = seat(k, h - 1), t = 0.0, col = k})
	Sound.play("whoosh", 1.1)
	Sound.say(["n_%d" % h])
	if line.is_empty():
		get_tree().create_timer(0.9).timeout.connect(func(): if is_instance_valid(self) and stage == "play" and not asking: complete())

func front() -> Vector2:
	return Vector2(plot().position.x - 110, ground - 40)

func seat(k: int, h: int) -> Vector2:
	var c := cell()
	return Vector2(plot().position.x + (k + 0.5) * c.x, plot().end.y - (h + 0.5) * c.y)

func check() -> void:
	if stage != "play" or asking: return
	for k in q.counts.size():
		if set_to[k] != q.counts[k]:
			wrong = k
			wrong_t = 2.6
			miss(["gg_countagain", "tw_" + q.things[k]], "Count these again.", "bars")
			return
	complete()

## The graph is right. A kite sails by, and then a question about it.
func complete() -> void:
	fly_t = 3.0
	Sound.play("sparkle")
	burst(plot().get_center(), 18, 1.0)
	if q.ask.is_empty():
		yes()
		return
	asking = true
	Sound.say(["yes%d" % (round_i % 3)] + q.ask.lines)
	tell("Look at that!", 1.6)
	controls()

func choose(i: int) -> void:
	if stage != "play" or not asking: return
	if i != q.ask.right:
		tried.append(i)
		var line_id: String = {all = "gg_noall", both = "gg_noboth", more = "gg_nomore", fewer = "gg_nomore", most = "gg_nomost", count = "gg_nocount"}[q.ask.how]
		miss([line_id], {all = "Add every bar.", both = "Add the two bars.", more = "How much is sticking out?", fewer = "How much is sticking out?", most = "Find the tallest stack.", count = "Count the X's there."}[q.ask.how], "graph")
		controls()
		return
	yes()

func yes() -> void:
	clear_box()
	var ans: Variant = q.ask.answers[q.ask.right] if q.ask.has("answers") else null
	var text := ""
	if q.ask.has("on"):
		var parts: Array = q.ask.on.map(func(k): return str(q.counts[k]))
		text = (" + " if q.ask.how in ["all", "both"] else " \u2212 ").join(parts) + " = %d" % ans
	elif ans != null: text = "%d inches!" % ans if q.ask.how == "most" else "%d of them!" % ans
	else: text = "What a lovely graph!"
	right("yes%d" % (round_i % 3), text, 3.4)
	Sound.say(["yes%d" % (round_i % 3)] + (["n_%d" % ans] if ans != null else []))

# ---------------------------------------------------------------- line plots
func plot_x(v: int) -> float:
	var r := wide()
	return r.position.x + (v - q.lo + 0.5) * r.size.x / 5

func wide() -> Rect2:
	return Rect2(size.x / 2 - 470, 330, 940, ground - 390) if q.kind in ["plot", "measure"] else Rect2()

func put(v: int) -> void:
	if stage != "play" or asking or at >= q.lengths.size(): return
	var want: int = q.lengths[at]
	if v != want:
		miss(["gg_noruler" if q.kind == "measure" else "gg_nospot"] + ([] if q.kind == "measure" else ["n_%d" % want]), "Read the ruler at the tip." if q.kind == "measure" else "Find the %d on the line." % want, "ruler" if q.kind == "measure" else "")
		return
	marks[v] = marks.get(v, 0) + 1
	stamp = {v = v, t = 0.0}
	at += 1
	Sound.play("thud", 1.2)
	buzz()
	Sound.say(["in_%d" % v])
	burst(Vector2(plot_x(v), wide().end.y - marks[v] * x_tall()), 8, 0.6)
	if at >= q.lengths.size(): get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(self) and stage == "play" and not asking: complete())

func x_tall() -> float:
	return minf(48, (wide().size.y - 10) / 4.2)

# ---------------------------------------------------------------- touching
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		else: pulling = -1
	elif e is InputEventMouseMotion and pulling >= 0: pull(e.position)

func down(p: Vector2) -> void:
	if beast and beast.touches(p, 0, beast_at, 200):
		beast.tickle()
		return
	if stage != "play": return
	if q.kind in ["plot", "measure"]:
		if asking or not wide().grow_individual(0, 30, 0, 80).has_point(p): return
		put(clampi(int((p.x - wide().position.x) / (wide().size.x / 5)), 0, 4) + q.lo)
		return
	for k in q.counts.size():
		if not column(k).has_point(p): continue
		if asking:
			if q.ask.how == "top": pick_top(k)
		elif q.kind == "bar":
			pulling = k
			pull(p)

func pick_top(k: int) -> void:
	if q.counts[k] != q.counts.max():
		wrong = k
		wrong_t = 1.4
		miss(["gg_nomost"], "Find the tallest one.")
		return
	clear_box()
	right("yes%d" % (round_i % 3), "%d is the most!" % q.counts[k], 3.2)
	Sound.say(["yes%d" % (round_i % 3), "tw_" + q.things[k]])
	burst(seat(k, set_to[k]), 16, 0.8)

func pull(p: Vector2) -> void:
	var h := clampi(int(ceil((plot().end.y - p.y) / cell().y)), 0, top())
	if h == set_to[pulling]: return
	Sound.play("pop", 0.7 + h * 0.08)
	set_to[pulling] = h
	Sound.say(["n_%d" % h])

func _process(d: float) -> void:
	super(d)
	wrong_t = maxf(0, wrong_t - d)
	fly_t = maxf(0, fly_t - d)
	if stamp: stamp.t += d
	for k in show_grow.size(): show_grow[k] = lerpf(show_grow[k], set_to[k], minf(1, d * 14))
	for h in hops: h.t = minf(1, h.t + d * 1.9)

# ---------------------------------------------------------------- drawing
func draw_pict() -> void:
	board(plot())
	# The line of friends waits on the left
	for i in range(mini(line.size(), 6) - 1, -1, -1):
		var p := front() - Vector2(i * 62, 0)
		if p.x < 40: continue
		var up := 0.0 if Art.calm() or i else absf(sin(t * 5)) * 16
		Art.shadow(self, p + Vector2(0, 46), 80 - up)
		stand(self, "e_" + q.things[line[i]], p + Vector2(0, 46 - up), 104 if i == 0 else 74)
	for h in hops:
		var p: Vector2 = (h.from as Vector2).lerp(h.to, ease(h.t, -1.8)) - Vector2(0, sin(h.t * PI) * 150)
		var sway := 0.0 if Art.calm() or h.t < 1 else sin(t * 3 + h.to.y) * 0.05
		pin(self, h.pic, p, minf(cell().y * 0.96, 78), sway)
	visitor()

func board(r: Rect2) -> void:
	Art.panel(self, r.grow_individual(56, 18, 14, 14), Art.CREAM)
	var c := cell()
	for i in top() + 1:
		var y := r.end.y - i * c.y
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(Art.INK, 0.8 if i == 0 else 0.16), 5 if i == 0 else 2)
		Art.text(self, str(i), Vector2(r.position.x - 28, y), 26, Art.INK)
	for k in q.counts.size():
		var on: bool = asking and (q.ask.get("on", []).has(k)) or wrong_t > 0 and wrong == k
		if on: draw_rect(Rect2(r.position.x + k * c.x + 4, r.position.y, c.x - 8, r.size.y), Color(0.91, 0.7, 0.23, 0.35))

func draw_bar() -> void:
	# Everything to count is scattered on a blanket
	var b := Rect2(150 if beast else 48, 176, size.x / 2 - (260 if beast else 158), ground - 196)
	Art.panel(self, b, Color("d8e0c4"))
	var all: Array = []
	for k in q.counts.size(): for n in q.counts[k]: all.append(k)
	var cols := 6 if all.size() > 15 else 5
	var rows := maxi(3, int(ceil(all.size() / float(cols))))
	var gap := Vector2(b.size.x / cols, b.size.y / rows)
	for i in all.size():
		var j := (i * 7 + round_i * 3) % all.size() if all.size() % 7 else (i * 5 + round_i) % all.size()
		var p := b.position + Vector2((i % cols + 0.5) * gap.x, (i / cols + 0.5) * gap.y) + Vector2(sin(i * 5.1), cos(i * 3.7)) * 7
		if wrong_t > 0 and wrong == all[j]: Art.halo(self, p, minf(gap.x, gap.y) * 0.5)
		pin(self, "e_" + q.things[all[j]], p, minf(gap.x, gap.y) * 0.84)
	board(plot())
	var c := cell()
	for k in q.counts.size():
		var x: float = plot().position.x + (k + 0.5) * c.x
		var h: float = show_grow[k] * c.y
		var w := c.x * 0.62
		var y := plot().end.y
		if h > 3:
			var pts := PackedVector2Array([Vector2(x - w / 2, y), Vector2(x - w / 2 + 2, y - h + 2), Vector2(x + w / 2 - 1, y - h - 1), Vector2(x + w / 2, y)])
			draw_colored_polygon(pts, Color(HEDGE[k]))
			for i in range(1, int(round(show_grow[k]))): draw_line(Vector2(x - w / 2 + 6, y - i * c.y), Vector2(x + w / 2 - 6, y - i * c.y), Color(1, 1, 1, 0.3), 3)
		if stage in ["pause", "win"] or asking: pin(self, "e_" + Kit.FLOWERS[k], Vector2(x, y - h - 20), 60, 0.0 if Art.calm() else sin(t * 2 + k) * 0.12)
		elif stage == "play":
			# A handle to pull
			var g := Vector2(x, y - h - 2)
			draw_colored_polygon(Art.snipped(g + Vector2(2, 5), 23, 14), Color(0.13, 0.09, 0.12, 0.3))
			draw_colored_polygon(Art.snipped(g, 23, 14), Color("fbf3e0"))
			draw_polyline(PackedVector2Array([g + Vector2(-9, 3), g + Vector2(0, -8), g + Vector2(9, 3)]), Color(HEDGE[k]), 6, true)
		pin(self, "e_" + q.things[k], Vector2(x, y + 44), 60)
	if asking and stage != "play" and q.ask.how in ["more", "fewer"]: extra()
	visitor()

## The part that sticks out, once the answer is found.
func extra() -> void:
	var c := cell()
	var big: int = q.ask.on[0]
	var small: int = q.ask.on[1]
	var x := plot().position.x + (big + 0.5) * c.x
	draw_rect(Rect2(x - c.x * 0.36, plot().end.y - q.counts[big] * c.y, c.x * 0.72, (q.counts[big] - q.counts[small]) * c.y), Color("4e7f4b"), false, 8)

func visitor() -> void:
	if fly_t <= 0 and stage != "pause": return
	var f := t * 1.6
	pin(self, "e_kite", plot().get_center() + Vector2(cos(f) * plot().size.x * 0.4, sin(f * 1.7) * 90 - 60) if q.has("counts") else Vector2(size.x / 2 + cos(f) * 380, 300 + sin(f * 1.7) * 70), 62, sin(t * 14) * 0.2)

func draw_plot() -> void:
	xplot()
	if at < q.lengths.size():
		# Six cards, the next one in front
		for i in range(at, q.lengths.size()):
			var c := Vector2(size.x / 2 - (q.lengths.size() - 1) * 82 + i * 164, 236)
			var me := i == at
			Art.panel(self, Rect2(c - Vector2(74, 52 + (10 if me else 0)), Vector2(148, 104)), Color("f6d68a") if me else Art.CREAM)
			pin(self, "e_" + q.pic, c - Vector2(38, 6 if me else 0), 58)
			Art.text(self, "%d in" % q.lengths[i], c + Vector2(28, -6 if me else 4), 34, Art.INK)

func draw_measure() -> void:
	xplot()
	if at >= q.lengths.size(): return
	var n: int = q.lengths[at]
	var inch := 74.0
	var r := Rect2(size.x / 2 - 5 * inch, 252, inch * 10, 54)
	# The thing starts at zero and ends on its length
	var tx := Art.pic("e_" + q.pic)
	draw_set_transform(Vector2(r.position.x, 214))
	var len_px := n * inch
	match q.pic:
		"carrot":
			draw_colored_polygon(PackedVector2Array([Vector2(26, -26), Vector2(len_px, -2), Vector2(len_px, 4), Vector2(26, 26), Vector2(14, 0)]), Color("e07a2f"))
			for i in 4: draw_line(Vector2(50 + i * len_px * 0.16, -18 + i * 3), Vector2(60 + i * len_px * 0.16, -4), Color("b85a1e"), 4)
			for i in 3: draw_colored_polygon(PackedVector2Array([Vector2(22, -6 + i * 6), Vector2(0, -26 + i * 24), Vector2(6, -12 + i * 14)]), Color("4e7f4b"))
		"crayon":
			draw_rect(Rect2(0, -22, len_px - 26, 44), Color("7a3e5d"))
			draw_colored_polygon(PackedVector2Array([Vector2(len_px - 26, -18), Vector2(len_px, -5), Vector2(len_px, 5), Vector2(len_px - 26, 18)]), Color("7a3e5d").lightened(0.15))
			draw_rect(Rect2(22, -22, len_px - 78, 44), Color("fbf3e0"))
			draw_rect(Rect2(30, -14, len_px - 94, 28), Color("b0476a"))
		_:
			draw_rect(Rect2(0, -18, 24, 36), Color("c98a93"))
			draw_rect(Rect2(24, -18, 12, 36), Color("8d867b"))
			draw_rect(Rect2(36, -18, len_px - 68, 36), Color("e9b23b"))
			draw_rect(Rect2(36, -5, len_px - 68, 10), Color("d69a22"))
			draw_colored_polygon(PackedVector2Array([Vector2(len_px - 32, -18), Vector2(len_px, 0), Vector2(len_px - 32, 18)]), Color("f3e2bd"))
			draw_colored_polygon(PackedVector2Array([Vector2(len_px - 11, -6), Vector2(len_px, 0), Vector2(len_px - 11, 6)]), Art.INK)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(r.position.x + len_px, 214), Vector2(r.position.x + len_px, 252), Color(Art.INK, 0.35), 3)
	Art.panel(self, Rect2(r.position - Vector2(16, 0), r.size + Vector2(32, 0)), Color("f6d68a"))
	for i in 11:
		var x := r.position.x + i * inch
		draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y + 18), Art.INK, 4)
		if i < 10: draw_line(Vector2(x + inch / 2, r.position.y), Vector2(x + inch / 2, r.position.y + 10), Art.INK, 2)
		Art.text(self, str(i), Vector2(x, r.position.y + 35), 26, Art.INK)

func xplot() -> void:
	var r := wide()
	Art.panel(self, Rect2(r.position - Vector2(20, -4), r.size + Vector2(40, 84)), Art.CREAM)
	draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Art.INK, 6)
	for i in 5:
		var v: int = q.lo + i
		var x := plot_x(v)
		draw_line(Vector2(x, r.end.y - 10), Vector2(x, r.end.y + 10), Art.INK, 5)
		Art.text(self, str(v), Vector2(x, r.end.y + 38), 46, Art.INK)
		for k in marks.get(v, 0):
			var p := Vector2(x, r.end.y - 14 - (k + 0.5) * x_tall())
			var z := 1.0
			if stamp and stamp.v == v and k == marks[v] - 1: z = 1.0 + maxf(0, 1 - stamp.t * 5) * 1.2
			var h := x_tall() * 0.34 * z
			draw_line(p - Vector2(h, h), p + Vector2(h, h), Color("c4472d"), 9 * z, true)
			draw_line(p + Vector2(h, -h), p + Vector2(-h, h), Color("c4472d"), 9 * z, true)
	Art.text(self, "inches", Vector2(r.position.x + 40, r.end.y + 66), 24, Art.INK)
	visitor()
