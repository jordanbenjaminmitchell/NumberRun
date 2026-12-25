extends "res://scripts/Act.gd"
## Toy Room: every toy goes in its bin, by kind, by color or by size. Drag it, or tap the toy and then the bin.
var toys: Array = []         # {pic, bin, size, p, home, done, k}
var held := -1
var drag := false
var from := Vector2.ZERO    # where the finger went down
var tried: Array = []
var order: Array = []        # bins in the order they were tapped
var inside: Array = []

func recipe() -> Array: return Kit.clean((level - 1) % 6 + 1, salt)
func mode_id() -> String: return "meas"
func fact() -> String: return "sorting"
const TINT := {red = "c4472d", yellow = "e9b23b", green = "4e7f4b", big = "2f5d8a", little = "7a3e5d"}
func words() -> String:
	if stage == "ask" or stage in ["pause", "win"] and q.then != "":
		match q.then:
			"many": return "How many in this bin?"
			"order": return "Tap from fewest to most"
			"all": return "How many toys in all?"
			"gap": return "How many more?"
	return {kind = "Sort the toys", color = "Sort them by color", size = "Big or little?"}[q.by]
func ask_lines() -> Array: return ["cu_" + q.then] if stage == "ask" else q.lines

func begin(i: int) -> void:
	setup(i)
	toys.clear()
	tried = []
	order = []
	held = -1
	ground = size.y - 150
	inside = q.bins.map(func(_b): return 0)
	var n: int = q.toys.size()
	var cols := int(ceil(n / 2.0))
	var room := size.x - 260 - (130 if beast else 0)
	for k in n:
		var h := Vector2(130 + (130 if beast else 0) + (k % cols + 0.5 + sin(k * 5.7) * 0.14) * room / cols, 232 + (k / cols) * 110 + cos(k * 3.1) * 12)
		toys.append(q.toys[k].duplicate())
		toys[k].merge({p = h - Vector2(0, 400), home = h, done = false, k = 0, tilt = sin(k * 9.0) * 0.4})
	build()

func bin(b: int) -> Rect2:
	var n: int = q.bins.size()
	var w := minf(300, (size.x - 340) / n - 20)
	return Rect2(size.x / 2 + (60 if beast else 0) + (b - n / 2.0) * (w + 20) + 10, ground - 168, w, 176)

func controls() -> void:
	clear_box()
	if stage == "ask" and q.then in ["many", "all", "gap"]: answers(q.answers, choose, 200, Callable(), 62, tried)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		elif drag: drop(e.position)
	elif e is InputEventMouseMotion and drag and held >= 0: toys[held].p = e.position

func over(p: Vector2) -> int:
	for b in q.bins.size(): if bin(b).grow(12).has_point(p) or absf(p.x - bin(b).get_center().x) < bin(b).size.x / 2 and p.y > bin(b).position.y - 20: return b
	return -1

func down(p: Vector2) -> void:
	if beast and beast.touches(p, 0, beast_at, 200): return beast.tickle()
	if stage == "ask" and q.then == "order":
		var o := over(p)
		if o >= 0: put_in_order(o)
		return
	if stage != "play": return
	var best := -1
	var far := 66.0
	for k in toys.size():
		if toys[k].done: continue
		var d: float = toys[k].p.distance_to(p)
		if d < far:
			far = d
			best = k
	if best >= 0:
		if held >= 0 and held != best: toys[held].p = toys[held].home
		held = best
		drag = true
		from = p
		Sound.play("pop", 1.2)
		return
	var b := over(p)
	if held >= 0 and b >= 0: put(held, b)

func drop(p: Vector2) -> void:
	drag = false
	if held < 0: return
	# A tap only picks it up. The next tap says which bin.
	if p.distance_to(from) < 24: return
	var b := over(p)
	if b >= 0: put(held, b)
	else: held = -1

func put(k: int, b: int) -> void:
	held = -1
	drag = false
	var o: Dictionary = toys[k]
	if o.bin != b:
		Sound.play("squeak")
		miss(["cu_no_" + q.by], {kind = "Look for the same toy.", color = "Look at its color.", size = "Look how big it is."}[q.by], "alike")
		return
	o.done = true
	o.k = inside[b]
	inside[b] += 1
	Sound.play("thud", 1.1)
	Sound.say(["n_%d" % inside[b]])
	burst(bin(b).position + Vector2(bin(b).size.x / 2, 0), 6, 0.5)
	if toys.all(func(x): return x.done):
		if q.then == "":
			right("yes%d" % (round_i % 3), "All clean!", 2.8)
			Sound.say(["yes%d" % (round_i % 3), "cu_clean"])
		else:
			stage = "ask"
			anim = 0
			Sound.play("sparkle")
			Sound.add(ask_lines())
			controls()

func put_in_order(b: int) -> void:
	if order.has(b): return
	var rest := range(q.bins.size()).filter(func(x): return not order.has(x))
	var least: int = rest.map(func(x): return q.counts[x]).min()
	if q.counts[b] != least:
		miss(["cu_order_no"], "Is there one with fewer?", "alike")
		return
	order.append(b)
	Sound.play("coin", 0.8 + order.size() * 0.2)
	Sound.say(["n_%d" % q.counts[b]])
	if order.size() == q.bins.size():
		right("yes%d" % (round_i % 3), "", 2.8)
		Sound.add(["yes%d" % (round_i % 3)])

func choose(i: int) -> void:
	if stage != "ask": return
	if i == q.right:
		clear_box()
		right("yes%d" % (round_i % 3), "", 2.8)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % q.answers[i]])
		return
	tried.append(i)
	miss(["cu_count"], "Count them in the picture.", "alike")
	controls()

func _process(d: float) -> void:
	super(d)
	for k in toys.size():
		var o: Dictionary = toys[k]
		if k == held and drag: continue
		var to: Vector2 = o.home - Vector2(0, 14 if k == held else 0)
		if o.done:
			var r := bin(o.bin)
			# Once they are all in, they stand up in a column to be counted
			var each := minf(64, r.size.x / 3.3)
			to = Vector2(r.get_center().x + (o.k % 3 - 1) * each, r.position.y - 24 - (o.k / 3) * each)
		o.p = (o.p as Vector2).lerp(to, 1 - pow(0.002, d))

func draw_clean() -> void:
	draw_rect(Rect2(0, ground - 14, size.x, 50), Color("a8713f"))
	if stage == "play":
		# The play rug
		var rug := Rect2(70 + (130 if beast else 0), 168, size.x - 140 - (130 if beast else 0), 226)
		draw_rect(rug, Color("57879a"))
		draw_rect(rug.grow(-10), Color("8fc0c4"))
		draw_rect(rug.grow(-22), Color("6fa6ae"), false, 5)
		for i in 24:
			var y := rug.position.y + (i + 0.5) * rug.size.y / 24
			draw_line(Vector2(rug.position.x - 12, y), Vector2(rug.position.x, y), Art.CREAM, 4)
			draw_line(Vector2(rug.end.x, y), Vector2(rug.end.x + 12, y), Art.CREAM, 4)
	for k in toys.size(): if toys[k].done: toy(k)
	for b in q.bins.size():
		var r := bin(b)
		var lit: bool = stage == "ask" and (q.then == "many" and b == q.about or q.then == "gap" and b in q.two) or held >= 0
		if lit: Art.panel(self, r.grow(9), Color("e9b23b"))
		var tx := Art.pic("k_bin")
		draw_texture_rect(tx, r, false, Color(TINT[q.bins[b]]).lightened(0.35) if TINT.has(q.bins[b]) else Color.WHITE)
		var name: String = q.bins[b]
		var c := r.get_center() + Vector2(0, 6)
		Art.panel(self, Rect2(c - Vector2(r.size.x * 0.38, 40), Vector2(r.size.x * 0.76, 80)), Art.CREAM)
		if q.by == "kind": pin(self, "e_" + name, c, 72)
		elif q.by == "color":
			draw_colored_polygon(Art.snipped(c - Vector2(r.size.x * 0.24, 0), 25, 14), Color(TINT[name]))
			Art.text(self, name, c + Vector2(26, 0), 38, Art.INK)
		else:
			pin(self, "e_" + q.toy, c - Vector2(62, 0), 76 if name == "big" else 40)
			Art.text(self, name, c + Vector2(36, 0), 38, Art.INK)
		if order.has(b) or stage in ["pause", "win"]:
			var top := r.position - Vector2(-r.size.x / 2, 200)
			draw_colored_polygon(Art.snipped(top, 34, 16), Color("4e7f4b"))
			Art.text(self, str(q.counts[b]), top, 42, Art.CREAM)
	for k in toys.size(): if not toys[k].done and k != held: toy(k)
	if held >= 0: toy(held)

func toy(k: int) -> void:
	var o: Dictionary = toys[k]
	var s: float = 96 * o.size if not o.done else minf(62, bin(o.bin).size.x / 3.4) * (1.1 if o.size > 1 else 0.7 if o.size < 1 else 1.0)
	if k == held: Art.halo(self, o.p, s * 0.66)
	if not o.done: Art.shadow(self, o.p + Vector2(0, s * 0.5), s * 0.7)
	pin(self, "e_" + o.pic, o.p, s * (1.15 if k == held else 1.0), 0.0 if o.done else o.tilt * 0.5)
