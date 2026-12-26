extends "res://scripts/Act.gd"
## Dollar Store: real coins and paper money. Pay for a toy, find another way to pay, and see if there is enough.
const HOLD := 1.0
var paid: Array = []         # {k, t, from}
var tried: Array = []
var last_way: Array = []
var open := 0.0

func recipe() -> Array: return Kit.store((level - 1) % 6 + 1, salt)
func fact() -> String: return "money"
func worth(k: String) -> int: return Kit.COINS.get(k, Kit.BILLS.get(k, 0))
func total() -> int: return paid.reduce(func(s, p): return s + worth(p.k), 0)
func cash(n: int) -> String: return Kit.money(n, q.dollars)

func words() -> String:
	var done := stage in ["pause", "win"]
	match q.kind:
		"coins":
			if done: return "A %s is %d\u00a2" % [q.want, worth(q.want)]
			return {find = "Find the %s" % q.want, worth = "How much is a %s?" % q.want, more = "Which one is worth more?"}[q.ask]
		"pay": return "You paid %s!" % cash(q.price) if done else ("Another way to pay %s" if q.other else "Pay %s") % cash(q.price)
		"tale":
			if done: return "%s %s %s = %s" % [cash(q.nums[0]), "+" if q.how == "both" else "\u2212", cash(q.nums[1]), cash(q.n)]
			return {both = "How much for both?", left = "How much is left?", more = "How much more do you need?"}[q.how]
	if stage == "ask" or done: return ("%s left" if q.yes else "%s more") % cash(q.n) if done else ("How much is left?" if q.yes else "How much more do you need?")
	return "Do you have enough?"

func ask_lines() -> Array: return q.ask.lines if stage == "ask" else q.lines

func begin(i: int) -> void:
	setup(i)
	paid = []
	tried = []
	open = 0
	build()

func money_set() -> Array: return Kit.BILLS.keys() if q.dollars else Kit.COINS.keys()

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.ask.answers, choose, 220, func(b: Btn, c: Vector2, v: int): Art.text(b, cash(v), c, 56, Art.CREAM), 56, tried)
	elif stage != "play": return
	elif q.kind == "tale": answers(q.answers, choose, 220, func(b: Btn, c: Vector2, v: int): Art.text(b, cash(v), c, 56, Art.CREAM), 56, tried)
	elif q.kind == "enough":
		for i in 2:
			var b := Btn.make(Rect2(size.x / 2 - 250 + i * 256, size.y - 140, 244, 124), "", ["Yes", "No"][i], Color("8d867b") if tried.has(i) else Color(["4e7f4b", "c4472d"][i]), enough.bind(i == 0))
			b.size_px = 54
			box.add_child(b)
	elif q.kind == "coins":
		if q.ask == "worth": answers(q.answers, choose, 200, func(b: Btn, c: Vector2, v: int): Art.text(b, "%d\u00a2" % v, c, 60, Art.CREAM), 60, tried)
	else:
		var set_ := money_set()
		var w := 176.0 if not q.dollars else 190.0
		for i in 4:
			var k: String = set_[i]
			var b := Btn.make(Rect2(size.x / 2 - 540 + i * (w + 10), size.y - 142, w, 130), "", "", Color("e7dcc2"), pay.bind(k))
			b.set_meta("read", cash(worth(k)))
			b.draw_more = func(n: Btn, c: Vector2):
				piece(n, k, c - Vector2(0, 14 if not q.dollars else 8), 0.84)
				if not q.dollars: Art.text(n, "%d\u00a2" % worth(k), Vector2(c.x + 62, c.y + 40), 26, Art.INK)
			box.add_child(b)
		box.add_child(big_button(Rect2(size.x / 2 + 226 + (24 if q.dollars else -20), size.y - 142, 270, 130), "check", "Pay", check))
	if box: for i in box.get_child_count():
		var b := box.get_child(i)
		if q.kind == "tale" or stage == "ask" or q.kind == "coins": b.set_meta("read", cash((q.ask.answers if stage == "ask" else q.answers)[i]) if q.kind != "coins" else "%d\u00a2" % q.answers[i])

## A coin at its own size, or a bill with its number.
func piece(ci: CanvasItem, k: String, c: Vector2, s := 1.0) -> void:
	var tx := Art.pic("k_" + k)
	var z := tx.get_size() * s * (0.56 if k.begins_with("bill") else 0.6)
	ci.draw_texture_rect(tx, Rect2(c - z / 2, z), false)
	if k.begins_with("bill"):
		Art.text(ci, "$%d" % worth(k), c, int(38 * s), Art.INK)
		for e in [-1, 1]: Art.text(ci, str(worth(k)), c + Vector2(e * z.x * 0.35, -z.y * 0.2), int(15 * s), Art.INK)

func counter() -> Rect2: return Rect2(size.x / 2 - 250 + (50 if beast else 0), ground - 176, 640, 190)

func seat(i: int) -> Vector2:
	var r := counter()
	var cols := 5 if q.dollars else 8
	var step := Vector2(118, 74) if q.dollars else Vector2(76, 70)
	return r.position + Vector2(66 + (i % cols) * step.x, 46 + (i / cols) * step.y)

func pay(k: String) -> void:
	if stage != "play": return
	if paid.size() >= (10 if q.dollars else 16) or total() + worth(k) > 150:
		Sound.play("squeak")
		Sound.say(["mo_bigger"])
		return
	paid.append({k = k, t = 0.0})
	Sound.play("coin" if not q.dollars else "whoosh", 0.9 + worth(k) * 0.01)
	Sound.say(Kit.say_num(total()))

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	if q.kind == "coins" and q.ask != "worth":
		for i in q.coins.size(): if spot(i).distance_to(e.position) < 105: pick(i)
	elif q.kind == "pay":
		# A tap on the counter takes a coin back
		for i in range(paid.size() - 1, -1, -1): if seat(i).distance_to(e.position) < (50 if q.dollars else 38):
			paid.remove_at(i)
			Sound.play("minus")
			Sound.say(Kit.say_num(total()))
			return

func spot(i: int) -> Vector2:
	var n: int = q.coins.size()
	return Vector2(size.x / 2 + (i - (n - 1) / 2.0) * minf(260, (size.x - 200) / n) + (40 if beast else 0), ground - 170)

func pick(i: int) -> void:
	if tried.has(i): return
	if q.coins[i] == q.want:
		Sound.play("coin")
		burst(spot(i), 16, 0.8)
		right("yes%d" % (round_i % 3), "", 3.0)
		Sound.say(["yes%d" % (round_i % 3), "mo_is_" + q.want])
		return
	tried.append(i)
	miss(["mo_thatis_" + q.coins[i]] + (["mo_size"] if q.ask == "more" else []), "Bigger is not always worth more." if q.ask == "more" else "That is a %s." % q.coins[i], "coins")

func check() -> void:
	if stage != "play": return
	var n := total()
	if n != q.price:
		miss(["mo_youpaid"] + Kit.say_money(n, q.dollars) + ["mo_costs"] + Kit.say_money(q.price, q.dollars) if n else ["mo_putcoins"], "You have %s. It costs %s." % [cash(n), cash(q.price)], "coins")
		return
	var way: Array = paid.map(func(p): return p.k)
	way.sort()
	if q.other and way == last_way:
		miss(["mo_sameway"], "Same coins as before. Try others!", "")
		return
	last_way = way
	sold()

func sold() -> void:
	clear_box()
	Sound.play("trade")
	burst(Vector2(size.x / 2 + 200, ground - 220), 22, 1.0)
	right("yes%d" % (round_i % 3), "", 3.0)
	Sound.say(["yes%d" % (round_i % 3), "mo_yours"])

func enough(yes: bool) -> void:
	if stage != "play": return
	if yes != q.yes:
		tried.append(int(not yes))
		miss(["mo_purse"] + Kit.say_money(q.have, q.dollars) + ["mo_t_" + q.toy] + Kit.say_money(q.price, q.dollars), "You have %s." % cash(q.have), "coins")
		controls()
		return
	tried = []
	if q.n == 0:
		sold()
		return
	stage = "ask"
	Sound.play("sparkle")
	Sound.say(["yes%d" % (round_i % 3)] + q.ask.lines)
	controls()

func choose(i: int) -> void:
	if not stage in ["play", "ask"] or tried.has(i): return
	var o: Dictionary = q.ask if stage == "ask" else q
	if i == o.right:
		if q.kind == "coins":
			clear_box()
			Sound.play("coin")
			right("yes%d" % (round_i % 3), "", 3.0)
			Sound.say(["yes%d" % (round_i % 3), "mo_is_" + q.want])
			return
		clear_box()
		burst(Vector2(size.x / 2, ground - 240), 20, 0.9)
		right("yes%d" % (round_i % 3), "", 3.0)
		Sound.say(["yes%d" % (round_i % 3)] + Kit.say_money(q.n, q.dollars))
		return
	tried.append(i)
	if q.kind == "coins": miss(["mo_no_worth"], "Not that much.", "coins")
	else: miss(["mo_add" if q.kind == "tale" and q.how == "both" else "mo_countup"], "Tens first, then ones." if q.kind == "tale" else "Count up from the smaller one.", "coins")
	controls()

func _process(d: float) -> void:
	super(d)
	for p in paid: p.t += d
	if stage in ["pause", "win"]: open = minf(1, open + d * 2)

## A toy with a price tag on a string.
func toy(k: String, c: Vector2, s: float, price := "") -> void:
	c.y = ground - 12 - s * 0.5      # it stands on the shelf
	Art.shadow(self, c + Vector2(0, s * 0.5), s * 0.8)
	pin(self, "e_" + k, c - Vector2(0, open * 30), s, 0.0 if Art.calm() else sin(t * 2) * 0.03)
	if price == "": return
	var g := c + Vector2(s * 0.62, s * 0.2)
	draw_line(c + Vector2(s * 0.3, -s * 0.1), g - Vector2(50, 0), Art.INK, 3, true)
	Geo.cut(self, PackedVector2Array([g + Vector2(-58, 0), g + Vector2(-36, -34), g + Vector2(74, -34), g + Vector2(74, 34), g + Vector2(-36, 34)]), Art.CREAM, 4)
	draw_circle(g + Vector2(-40, 0), 6, Art.INK, true, -1, true)
	Art.text(self, price, g + Vector2(18, 0), 42, Color("c4472d"))

func shelf() -> void:
	draw_rect(Rect2(0, ground - 10, size.x, 40), Color("a8713f"))
	draw_rect(Rect2(0, ground - 10, size.x, 9), Color("c99a55"))

func draw_coins() -> void:
	shelf()
	Art.panel(self, Rect2(120 + (110 if beast else 0), ground - 330, size.x - 240 - (110 if beast else 0), 320), Color("4f7f78"))
	for i in q.coins.size():
		var k: String = q.coins[i]
		var c := spot(i)
		var hot: bool = k == q.want and (q.ask == "worth" or stage != "play")
		if hot: draw_circle(c, 122, Color("e9b23b"), true, -1, true)
		var tx := Art.pic("k_" + k)
		var z := tx.get_size() * 1.06
		draw_texture_rect(tx, Rect2(c - z / 2, z), false, Color(1, 1, 1, 0.4) if tried.has(i) and q.ask != "worth" else Color.WHITE)
		if stage != "play" or tried.size() and q.ask != "worth" and tried.has(i): Art.text(self, "%d\u00a2" % worth(k), c + Vector2(0, 128), 44, Art.CREAM, 14)

func draw_pay() -> void:
	shelf()
	var r := counter()
	toy(q.toy, Vector2(r.position.x - 180, ground - 120), 170, cash(q.price))
	var reg := Art.pic("k_register")
	draw_texture_rect(reg, Rect2(r.end.x - 250, r.position.y - 156, 232, 166), false)
	Art.panel(self, r, Color("4f7f78"))
	# The register shows what is on the counter
	Art.text(self, cash(total()), Vector2(r.end.x - 134, r.position.y - 122), 30, Color("4e7f4b") if total() == q.price else Art.INK)
	for i in paid.size():
		var p: Dictionary = paid[i]
		var f := ease(minf(1, p.t * 4), 0.4)
		piece(self, p.k, Vector2(size.x / 2, size.y - 80).lerp(seat(i), f), 1.0)
	if paid.is_empty() and stage == "play": Art.text(self, "Put your money here", r.get_center(), 34, Color(1, 1, 1, 0.6))

func purse(r: Rect2, list: Array) -> void:
	Art.panel(self, r, Color("7a3e5d"))
	Art.panel(self, r.grow(-10), Color("93506f"))
	var cols := 4 if q.dollars else 6
	for i in list.size(): piece(self, list[i], r.position + Vector2(66 + (i % cols) * (92 if q.dollars else 66), 50 + (i / cols) * 58), 0.78)

func draw_enough() -> void:
	shelf()
	toy(q.toy, Vector2(size.x / 2 - 300 + (80 if beast else 0), ground - 130), 190, cash(q.price))
	var r := Rect2(size.x / 2 + 40 + (30 if beast else 0), ground - 270, 440, 260)
	purse(r, q.purse)
	if stage != "play" or slips: Art.text(self, cash(q.have), Vector2(r.get_center().x, r.position.y - 26), 48, Art.CREAM, 16)

func draw_tale() -> void:
	shelf()
	var c := size.x / 2 + (40 if beast else 0)
	if q.how == "both":
		toy(q.toy, Vector2(c - 300, ground - 130), 180, cash(q.nums[0]))
		toy(q.toy2, Vector2(c + 180, ground - 130), 180, cash(q.nums[1]))
		return
	var price: int = q.nums[1] if q.how == "left" else q.nums[0]
	var have: int = q.nums[0] if q.how == "left" else q.nums[1]
	toy(q.toy, Vector2(c - 300, ground - 130), 190, cash(price))
	var r := Rect2(c + 40, ground - 270, 440, 260)
	purse(r, Kit.change(have, q.dollars))
	Art.text(self, cash(have), Vector2(r.get_center().x, r.position.y - 26), 48, Art.CREAM, 16)
