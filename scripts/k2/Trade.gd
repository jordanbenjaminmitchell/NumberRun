extends "res://scripts/Act.gd"
## Trading Post: blocks on a mat. Slide a column together, and trade ten ones for a ten. Taking away can break a ten open.
var items: Array = []        # {place, p, to, g, k, gone}  g is the number it came with, k its place in that pile
var col := 0
var phase := "slide"         # slide, trade, take, pick, why
var joined := [false, false, false]
var fly := {}                # ten blocks on their way to become one, or one on its way to break
var taken := 0
var out_tried: Array = []
var hop := 0.0
var wrong_col := 0.0
const NAMES := ["ones", "tens", "hundreds"]
const PICS := ["k_one", "k_ten", "k_hun"]
const TINT := ["2a7f7a", "2f5d8a", "7a4e2c"]

func recipe() -> Array: return Kit.trade((level - 1) % 6 + 1, salt)
func fact() -> String: return "trading tens" if Kit.carries(q.nums) or q.op == "-" else "adding tens and ones"
func words() -> String:
	if phase == "why": return "Why did we trade?" if q.op == "+" else "Why did we break a ten?"
	return (" %s " % ("+" if q.op == "+" else "\u2212")).join(q.nums.map(func(v): return str(v))) + " = " + (str(q.n) if stage in ["pause", "win"] else "?")

func begin(i: int) -> void:
	setup(i)
	col = 0
	taken = 0
	out_tried = []
	joined = [false, false, false]
	fly = {}
	phase = "slide" if q.op == "+" else "take"
	items.clear()
	ground = size.y - 150
	for g in q.nums.size() if q.op == "+" else 1:
		for p in q.places: for k in Kit.digit(q.nums[g], p): items.append({place = p, g = g, k = k, p = Vector2.ZERO, to = Vector2.ZERO, gone = -1.0})
	if q.op == "-": joined = [true, true, true]
	arrange()
	for it in items: it.p = it.to - Vector2(0, 520 + it.k * 30 + it.g * 60)
	build()

func build() -> void:
	super()
	arrange()

# ---------------------------------------------------------------- where things lie
func mat(p: int) -> Rect2:
	var left := 196.0
	var w: float = (size.x - left - 36) / q.places
	return Rect2(left + (q.places - 1 - p) * w, 170, w - 12, ground - 178)

func cube() -> float:
	if q.places == 3 and q.op == "+": return (mat(0).size.y - 82) / 20.8
	return minf((mat(0).size.y - 84) / 10.6, (27.0 if q.places == 2 else 17.0) * maxf(1, size.y / 900))

func in_place(p: int) -> Array:
	return items.filter(func(it): return it.place == p and it.gone < 0)

func many(p: int) -> int:
	return in_place(p).size()

## Before they slide together every number keeps its own pile. After that they stand in neat fives.
func arrange() -> void:
	if q.is_empty(): return
	var s := cube()
	for p in q.places:
		var r := mat(p)
		var here := in_place(p)
		var floor_y := r.end.y - 14
		if joined[p]:
			for i in here.size(): here[i].to = spot(p, i, here.size(), r.get_center().x, floor_y, s)
			continue
		var groups: Array = []
		for g in q.nums.size() + 1:
			var mine := here.filter(func(it): return it.g == g)
			if mine.size(): groups.append(mine)
		if p == 2:
			for g in groups.size(): for i in groups[g].size(): groups[g][i].to = spot(p, i, groups[g].size(), r.get_center().x, floor_y - (groups.size() - 1 - g) * s * 10.4, s)
			continue
		var wide := func(n: int) -> float: return n * s * 1.18 if p == 1 else ceilf(n / 5.0) * s * 1.22
		var total: float = (groups.size() - 1) * s * 1.8
		for m in groups: total += wide.call(m.size())
		var x: float = r.get_center().x - total / 2
		for m in groups:
			var w: float = wide.call(m.size())
			for i in m.size(): m[i].to = spot(p, i, m.size(), x + w / 2, floor_y, s)
			x += w + s * 1.8

func spot(p: int, i: int, n: int, x: float, y: float, s: float) -> Vector2:
	match p:
		0:
			var cols := ceilf(n / 5.0)
			return Vector2(x + (i / 5 - (cols - 1) / 2) * s * 1.22, y - (i % 5 + 0.5) * s * 1.22)
		1: return Vector2(x + (i - (n - 1) / 2.0) * minf(s * 1.18, (mat(1).size.x - 30 - s) / maxi(1, n - 1)), y - s * 5)
	var step := minf(s * 1.4, (mat(2).size.x - 24 - s * 10) / maxi(1, n - 1))
	return Vector2(x + (i - (n - 1) / 2.0) * step, y - s * 5)

# ---------------------------------------------------------------- what to do
func controls() -> void:
	clear_box()
	if stage != "play" or not fly.is_empty(): return
	var y := size.y - 140
	var c := size.x / 2 + 80
	match phase:
		"slide": box.add_child(big_button(Rect2(c - 230, y, 460, 124), "", "Slide together", slide))
		"trade":
			var up: String = NAMES[col + 1] if col < 2 else ""
			var a := Btn.make(Rect2(c - 420, y, 410, 124), "", "Trade ten", Color("d9692a"), trade)
			a.size_px = 46
			box.add_child(a)
			var b := big_button(Rect2(c + 10, y, 410, 124), "check", "Keep them", keep)
			box.add_child(b)
		"take":
			var a := Btn.make(Rect2(c - 420, y, 410, 124), "", "Break a ten" if col == 0 or many(col + 1) else "Break it", Color("d9692a"), crack)
			if col == 1: a.label = "Break a hundred"
			a.size_px = 44
			if col + 1 < q.places: box.add_child(a)
			var b := big_button(Rect2(c + 10, y, 410, 124), "", "Take away %d" % Kit.digit(q.nums[1], col), take)
			box.add_child(b)
		"pick": answers(q.answers, choose, 250, Callable(), 62, out_tried)
		"why":
			var list := why_list()
			for i in 3:
				var w := (size.x - 60) / 3.0
				var b := Btn.make(Rect2(30 + i * w + 6, y - 6, w - 12, 130), "", list[i][1], Color("8d867b") if out_tried.has(i) else Color("2f5d8a"), because.bind(i))
				b.size_px = 34
				while Art.read.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > w - 44: b.size_px -= 1
				box.add_child(b)

## Three reasons to choose from. One is silly on purpose.
func why_list() -> Array:
	var list := [["wy_same", "Ten ones make one ten", true], ["wy_bigger", "To make it bigger", false], ["wy_bored", "The blocks were bored", false]] if q.op == "+" else [["wy_need", "We needed more ones", true], ["wy_smaller", "To make it smaller", false], ["wy_bored", "The blocks were bored", false]]
	var turn: int = q.n % 3
	return list.slice(turn) + list.slice(0, turn)

func slide() -> void:
	if phase != "slide" or not fly.is_empty(): return
	joined[col] = true
	arrange()
	Sound.play("whoosh")
	Sound.say(["n_%d" % many(col), "tr_%s" % NAMES[col]] if many(col) else ["n_0", "tr_%s" % NAMES[col]])
	hop = 0.5
	phase = "trade"
	# Nothing comes after the last place, so there is nothing to decide
	if col == q.places - 1: forward()
	else: controls()

func keep() -> void:
	if phase != "trade" or not fly.is_empty(): return
	if many(col) >= 10:
		miss(["tr_full"], "Ten or more? Trade ten!", "trade")
		wrong_col = 1.6
		return
	Sound.play("pop")
	forward()

func forward() -> void:
	col += 1
	if col >= q.places:
		phase = "pick"
		Sound.say(["tr_howmany"])
	elif q.op == "+":
		phase = "slide"
		if q.nums.all(func(v): return Kit.digit(v, col) == 0) and many(col) <= 1:
			joined[col] = true
			forward()
			return
	controls()

func trade() -> void:
	if phase != "trade" or not fly.is_empty(): return
	var here := in_place(col)
	if here.size() < 10:
		miss(["tr_notten"], "Not ten yet. Keep them.", "trade")
		wrong_col = 1.6
		return
	var ten := here.slice(0, 10)
	fly = {t = 0.0, how = "up", ten = ten, from = ten.map(func(it): return it.p)}
	Sound.play("sparkle")
	Sound.say(["tr_swap_%d" % col])
	clear_box()

func traded() -> void:
	for it in fly.ten: items.erase(it)
	var to := mat(col + 1)
	var it := {place = col + 1, g = q.nums.size(), k = 0, p = Vector2(to.get_center().x, 250), to = Vector2.ZERO, gone = -1.0, fresh = true}
	items.append(it)
	fly = {}
	Sound.play("trade")
	buzz(24)
	burst(it.p, 16, 0.8)
	hop = 0.6
	arrange()
	controls()

func take() -> void:
	if phase != "take" or not fly.is_empty(): return
	var need := Kit.digit(q.nums[1], col)
	var here := in_place(col)
	if here.size() < need:
		miss(["tr_short"], "Only %d here. Break one open!" % here.size(), "trade")
		wrong_col = 1.6
		return
	for i in need:
		here[here.size() - 1 - i].gone = 0.0
		here[here.size() - 1 - i].wait = i * 0.09
	Sound.play("whoosh")
	arrange()
	var left := here.size() - need
	Sound.say(["n_%d" % left, "tr_left"])
	col += 1
	hop = 0.5
	if col >= q.places or range(col, q.places).all(func(p): return Kit.digit(q.nums[1], p) == 0):
		phase = "pick"
		Sound.add(["tr_howmany"])
	controls()

## Breaks one block of the next place into ten. With none there, it has to come from one further.
func crack() -> void:
	if phase != "take" or not fly.is_empty(): return
	if many(col) >= maxi(1, Kit.digit(q.nums[1], col)):
		miss(["tr_enough"], "There are enough already.", "trade")
		return
	var from := col + 1
	if many(from) == 0:
		if from + 1 < q.places and many(from + 1):
			from += 1
			Sound.say(["tr_zero"])
			tell("No tens! Break a hundred first.", 3.0)
		else: return
	else: Sound.say(["tr_open_%d" % from])
	var one: Dictionary = in_place(from).back()
	fly = {t = 0.0, how = "down", ten = [one], from = [one.p], place = from}
	Sound.play("whoosh")
	clear_box()

func cracked() -> void:
	var from: int = fly.place
	var one: Dictionary = fly.ten[0]
	items.erase(one)
	for i in 10: items.append({place = from - 1, g = 0, k = 20 + i, p = one.p + Vector2(rng.randf_range(-70, 70), rng.randf_range(-90, 90)), to = Vector2.ZERO, gone = -1.0})
	Sound.play("trade")
	buzz(24)
	burst(one.p, 20, 1.0)
	fly = {}
	hop = 0.6
	arrange()
	controls()

func choose(i: int) -> void:
	if stage != "play" or phase != "pick": return
	if i != q.right:
		out_tried.append(i)
		miss(["tr_countit"], "Count the blocks: %s, then ones." % ("hundreds, tens" if q.places == 3 else "tens"), "trade")
		controls()
		return
	if q.why:
		phase = "why"
		out_tried = []
		Sound.play("plus")
		tell("Yes! %d." % q.n, 2.4)
		Sound.say(["yes%d" % (round_i % 3)] + say_num(q.n) + ["tr_why" if q.op == "+" else "tr_whybreak"])
		for w in why_list(): Sound.add([w[0]])
		controls()
		return
	yes()

func because(i: int) -> void:
	if stage != "play" or phase != "why": return
	var w: Array = why_list()[i]
	if w[2]: yes([w[0]])
	else:
		out_tried.append(i)
		miss(["tr_silly"] if w[0] == "wy_bored" else ["tr_nochange"], "Ha! Blocks don't get bored." if w[0] == "wy_bored" else "It is still the same number.")
		controls()

func yes(more: Array = []) -> void:
	clear_box()
	hop = 1.2
	burst(Vector2(size.x / 2 + 80, 330), 26, 1.2)
	right("yes%d" % (round_i % 3), "", 3.4 if q.n < 100 else 4.2)
	Sound.say(["yes%d" % ((round_i + 1) % 3)] + (more if more.size() else say_num(q.n)))

# ---------------------------------------------------------------- moving and drawing
func _process(d: float) -> void:
	super(d)
	hop = maxf(0, hop - d)
	wrong_col = maxf(0, wrong_col - d)
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		if it.gone >= 0:
			it.wait = it.get("wait", 0.0) - d
			if it.wait > 0: continue
			if it.gone < 0.01: Sound.play("pop", 0.9 + rng.randf() * 0.3)
			it.gone += d * 1.8
			it.p = (it.p as Vector2).lerp(Vector2(size.x * 0.085 + 10, ground - 60), minf(1, d * 7))
			if it.gone > 1: items.remove_at(i)
		elif fly.is_empty() or not fly.ten.has(it): it.p = (it.p as Vector2).lerp(it.to, 1 - pow(0.0008, d))
	if fly.is_empty(): return
	fly.t += d * 1.25
	var s := cube()
	if fly.how == "up":
		# Ones line up into a ten, tens line up into a hundred, and then they jump over
		var a := mat(col).get_center() - Vector2(0, 20)
		var b := mat(col + 1).get_center() - Vector2(0, 40)
		var f := ease(clampf(fly.t * 2, 0, 1), -2)
		var g := ease(clampf(fly.t * 2 - 1, 0, 1), -2)
		for i in 10:
			var line: Vector2 = a + (Vector2(0, (4.5 - i) * s) if col == 0 else Vector2((i - 4.5) * s, 0))
			fly.ten[i].p = (fly.from[i] as Vector2).lerp(line, f) + (b - a) * g - Vector2(0, sin(g * PI) * 90)
		if fly.t >= 1: traded()
	else:
		var a: Vector2 = fly.from[0]
		var b := mat(fly.place - 1).get_center() - Vector2(0, 60)
		var g := ease(clampf(fly.t, 0, 1), -2)
		fly.ten[0].p = a.lerp(b, g) - Vector2(0, sin(g * PI) * 90)
		if fly.t >= 1: cracked()

func draw_add() -> void: shop()
func draw_sub() -> void: shop()

func shop() -> void:
	var s := cube()
	for p in q.places:
		var r := mat(p)
		var now: bool = p == col and stage == "play" and phase in ["slide", "trade", "take"]
		if now: Art.panel(self, r.grow(8), Color("e9b23b"))
		Art.panel(self, r, Color("fbf3e0") if p == col or phase in ["pick", "why"] or stage != "play" else Color("e6dbc2"))
		var tag := Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, 50))
		draw_colored_polygon(PackedVector2Array([tag.position, Vector2(tag.end.x, tag.position.y + 2), tag.end - Vector2(3, 0), Vector2(tag.position.x + 2, tag.end.y - 2)]), Color(TINT[p]))
		Art.text(self, NAMES[p], tag.get_center() - Vector2(38 if joined[p] else 0, 0), 34, Art.CREAM)
		if joined[p] and not (fly and fly.ten.any(func(it): return it.place == p)): Art.text(self, str(many(p)), Vector2(tag.end.x - 46, tag.get_center().y), 42, Color("f6d68a") if many(p) >= 10 or wrong_col > 0 and now else Art.CREAM)
	# Behind the counter: the keeper of the post, and the bin for what is taken away
	var k := Vector2(size.x * 0.085 + 8, ground - 74)
	if beast == null: stand(self, "buddy_farm", k - Vector2(0, absf(sin(hop * 12)) * 34 * minf(1, hop * 2)), 120)
	if beast == null:
		var cx := Art.pic("k_counter")
		var w := minf(176.0, size.x * 0.17 - 14)
		draw_texture_rect(cx, Rect2(k.x - w / 2, ground + 8 - w * cx.get_height() / cx.get_width(), w, w * cx.get_height() / cx.get_width()), false)
	var order := items.duplicate()
	order.sort_custom(func(a, b): return a.place > b.place if a.place != b.place else a.p.x < b.p.x)
	for it in order:
		var z := 1.0
		if it.gone > 0: z = maxf(0.1, 1 - it.gone * 0.8)
		var sz: Vector2 = [Vector2(1.12, 1.12), Vector2(1.12, 10), Vector2(10, 10)][it.place] * s * z
		if it.has("fresh") and stage == "play": draw_rect(Rect2(it.p - sz / 2 - Vector2(4, 4), sz + Vector2(8, 8)), Color("e9b23b"))
		if it.place == 2: hundred(self, Rect2(it.p - sz / 2, sz))
		else: draw_texture_rect(Art.pic(PICS[it.place]), Rect2(it.p - sz / 2, sz), false)
