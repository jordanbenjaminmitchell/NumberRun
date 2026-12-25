extends "res://scripts/Act.gd"
## Shell Cartons: ten shells fill a carton, and the lid snaps shut. Now it is one ten, and some more.
var full := 0                # closed cartons
var filling := 0             # shells in the open carton
var loose: Array = []        # {p, to, go}
var tried: Array = []
var lid := 0.0
var flying: Array = []       # {a, t, slot}
const SEE := 82.0

func recipe() -> Array: return Kit.tens((level - 1) % 6 + 1, salt)
func fact() -> String: return "ten and some more"
func words() -> String:
	if stage in ["pause", "win"]: return "%d = %d + %d" % [q.n, q.n / 10 * 10, q.n % 10] if q.n % 10 else "%d tens = %d" % [q.n / 10, q.n]
	match q.kind:
		"fill": return "Fill the carton" if stage == "play" else "How many shells?"
		"part": return "10 + ? = %d" % q.n
		"count": return "How many shells?"
		"make": return "Pack %d shells" % q.n
	return "%d tens and %d ones" % [q.t, q.o] if stage == "play" else "How many shells?"

func begin(i: int) -> void:
	setup(i)
	tried = []
	flying.clear()
	loose.clear()
	filling = 0
	lid = 0
	full = {fill = 0, part = 1, count = q.n / 10, make = 0, pack = q.get("t", 0)}[q.kind]
	var many: int = {fill = q.n, part = q.n - 10, count = 0, make = 0, pack = q.get("o", 0)}[q.kind]
	ground = size.y - 150
	for k in many: loose.append({p = seat(k, many) - Vector2(0, 460 + k * 22), to = seat(k, many)})
	if q.kind in ["part", "count"]: stage = "ask"
	build()

func ask_lines() -> Array:
	return ["te_howmany"] if stage == "ask" and q.kind in ["fill", "pack"] else q.lines

## The loose shells lie on the sand, in rows of five.
func seat(k: int, _many: int) -> Vector2:
	return Vector2(size.x - 390 + (k % 5) * 78, ground - 40 - (k / 5) * 74)

func carton() -> Rect2:
	return Rect2(size.x / 2 - 330 + (76 if beast else 0), ground - 214, 420, 196)

func cell(k: int) -> Vector2:
	var r := carton()
	return r.position + Vector2(r.size.x * (0.14 + (k % 5) * 0.18), r.size.y * (0.3 + (k / 5) * 0.38))

## Full cartons stand in a stack on the left.
func pile(k: int) -> Rect2:
	var w := 168.0
	var x := 212.0 if beast else 46.0
	if q.kind == "count":
		w = 190.0
		return Rect2(size.x / 2 + (k % 5 - (mini(5, q.n / 10) - 1) / 2.0) * 206 - 95, ground - 130 - (k / 5) * 150, w, 112)
	if q.kind == "make": return Rect2(x + (k % 4) * 176, ground - 118 - (k / 4) * 122, w, 100)
	if q.kind == "part": return carton()
	return Rect2(x, ground - 108 - k * 62, w, 96)

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.answers, choose, 220, Callable(), 62, tried)
	elif stage == "play" and q.kind == "make":
		var x := size.x / 2
		for s in 2:
			var b := Btn.make(Rect2(x - 420 + s * 226, size.y - 140, 214, 124), "", "", Color("2f5d8a"), more.bind(s))
			b.set_meta("read", ["10", "1"][s])
			b.draw_more = func(k: Btn, c: Vector2):
				var tx := Art.pic("k_tenbox" if s == 0 else "e_shell")
				var h := 76.0
				k.draw_texture_rect(tx, Rect2(c.x - 84, c.y - h / 2, h * tx.get_width() / tx.get_height(), h) if s else Rect2(c.x - 98, c.y - 32, 108, 108.0 * tx.get_height() / tx.get_width()), false)
				Art.text(k, "+10" if s == 0 else "+1", c + Vector2(56, 0), 48, Art.CREAM)
			box.add_child(b)
		box.add_child(Btn.make(Rect2(x + 32, size.y - 134, 112, 112), "undo", "", Color("d9692a"), back))
		box.add_child(big_button(Rect2(x + 160, size.y - 140, 270, 124), "check", "Done", check))

var steps: Array = []
func more(s: int) -> void:
	if stage != "play" or total() + (10 if s == 0 else 1) > 99: return
	if s == 0: full += 1
	else:
		if loose.size() >= 9: return Sound.say(["te_nine"])
		loose.append({p = Vector2(size.x - 200, 100), to = seat(loose.size(), 9)})
	steps.append(s)
	Sound.play("thud" if s == 0 else "pop", 1.1)
	Sound.say(["n_%d" % total()])

func back() -> void:
	if stage != "play" or steps.is_empty(): return
	if steps.pop_back() == 0: full -= 1
	else: loose.pop_back()
	Sound.play("minus")
	Sound.say(["n_%d" % total()])

func total() -> int: return full * 10 + filling + loose.size()

func check() -> void:
	if stage != "play": return
	if total() == q.n: yes()
	elif full != q.n / 10: miss(["te_tens"], "Look at the first digit. That many tens.", "teen")
	else: miss(["te_ones"], "Look at the last digit. That many ones.", "teen")

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or q.kind not in ["fill", "pack"] or lid > 0 or filling + flying.size() >= 10: return
	var best := -1
	var far := 62.0
	for k in loose.size():
		var d: float = loose[k].p.distance_to(e.position)
		if d < far:
			far = d
			best = k
	if best >= 0: pack(best)

func pack(k: int) -> void:
	var s: Dictionary = loose.pop_at(k)
	flying.append({a = s.p, t = 0.0, slot = filling + flying.size()})
	Sound.play("whoosh", 1.4)

func closed() -> void:
	full += 1
	filling = 0
	lid = 0
	Sound.play("thud", 0.8)
	buzz(24)
	burst(carton().get_center(), 20, 1.0)
	for i in loose.size(): loose[i].to = seat(i, loose.size())
	stage = "ask"
	Sound.say(["te_ten", "te_howmany"])
	controls()

func choose(i: int) -> void:
	if stage != "ask": return
	if i == q.right:
		yes()
		return
	tried.append(i)
	miss(["te_countten"] + range(full).map(func(k): return "n_%d" % ((k + 1) * 10)) + (["te_thenones"] if loose.size() else []), "Tens first, then the rest.", "teen")
	controls()

func yes() -> void:
	clear_box()
	steps = []
	right("yes%d" % (round_i % 3), "", 3.4)
	Sound.say(["yes%d" % (round_i % 3)] + (["n_%d" % (q.n / 10 * 10), "ui_and", "n_%d" % (q.n % 10), "te_makes"] if q.n % 10 else []) + ["n_%d" % q.n])

func _process(d: float) -> void:
	super(d)
	for s in loose: s.p = (s.p as Vector2).lerp(s.to, 1 - pow(0.002, d))
	for i in range(flying.size() - 1, -1, -1):
		flying[i].t += d * 2.6
		if flying[i].t >= 1:
			flying.remove_at(i)
			filling += 1
			Sound.play("pop", 0.8 + filling * 0.05)
			Sound.say(["n_%d" % filling])
			if filling == 10: lid = 0.01
	if lid > 0:
		lid += d * 1.4
		if lid >= 1: closed()

func shell(p: Vector2, s := SEE) -> void: pin(self, "e_shell", p, s)

func box_closed(r: Rect2) -> void:
	Art.shadow(self, Vector2(r.get_center().x, r.end.y), r.size.x * 0.8)
	draw_texture_rect(Art.pic("k_carton"), r, false)
	draw_texture_rect(Art.pic("k_lid"), Rect2(r.position - Vector2(6, r.size.y * 0.16), Vector2(r.size.x + 12, r.size.y * 0.72)), false)
	Art.text(self, "10", r.get_center() - Vector2(0, r.size.y * 0.02), int(r.size.y * 0.42), Art.INK, 10)

func draw_fill() -> void: scene()
func draw_part() -> void: scene()
func draw_count() -> void: scene()
func draw_make() -> void: scene()
func draw_pack() -> void: scene()

func scene() -> void:
	for k in full: box_closed(pile(k) if q.kind != "fill" else carton())
	if q.kind in ["fill", "pack"] and stage == "play":
		var r := carton()
		Art.shadow(self, Vector2(r.get_center().x, r.end.y), r.size.x * 0.8)
		draw_texture_rect(Art.pic("k_carton"), r, false)
		for k in 10: draw_circle(cell(k), 31, Color(0.2, 0.14, 0.1, 0.22), true, -1, true)
		for k in filling: shell(cell(k), 66)
		for f in flying: shell((f.a as Vector2).lerp(cell(f.slot), f.t) - Vector2(0, sin(f.t * PI) * 120), 74)
		if lid > 0: draw_texture_rect(Art.pic("k_lid"), Rect2(r.position - Vector2(8, r.size.y * 0.16 + pow(1 - lid, 2) * 300), Vector2(r.size.x + 16, r.size.y * 0.72)), false)
	var hidden: bool = q.kind == "part" and stage == "ask" and slips == 0
	if q.kind == "part" and hidden:
		pin(self, "k_bush", Vector2(size.x - 270, ground - 90), 260, 0.0 if Art.calm() else sin(t * 3) * 0.02)
		Art.text(self, "?", Vector2(size.x - 270, ground - 90), 110, Art.CREAM)
	elif loose.size():
		# A bank of sand, so nothing hangs in the water
		var rows: float = loose.map(func(s): return (ground - 40 - s.to.y) / 74.0).max() + 1
		var c := Vector2(seat(2, 5).x, ground)
		var bank := PackedVector2Array()
		for i in 25:
			var u := i / 24.0
			bank.append(c + Vector2(lerpf(-226, 226, u), -pow(sin(u * PI), 0.3) * (rows * 74 + 40) + 14))
		draw_colored_polygon(bank, Color("d9b877"))
		draw_polyline(bank, Color("b8935a"), 6, true)
		for s in loose: shell(s.p)
	# The number itself: the one hides on top of the zero
	if stage in ["pause", "win"] or q.kind in ["part", "make"]: number_cards()

## 14 is a 10 card with a 4 card on it. They slide apart when the answer is right.
func number_cards() -> void:
	var f := ease(clampf(anim * 1.1 - 0.3, 0, 1), -2) if stage in ["pause", "win"] else 0.0
	var c := Vector2(size.x / 2, 240)
	var tens_text := str(q.n / 10 * 10)
	Art.panel(self, Rect2(c.x - 110 - f * 90, c.y - 72, 220, 144), Color("8fc0c4"))
	Art.text(self, tens_text[0], c + Vector2(-50 - f * 90, 0), 116, Art.INK)
	Art.text(self, "0", c + Vector2(54 - f * 90, 0), 116, Art.INK)
	if q.n % 10 == 0: return
	Art.panel(self, Rect2(c.x + 2 + f * 130, c.y - 72, 108, 144), Color("f6d68a"))
	Art.text(self, str(q.n % 10), c + Vector2(56 + f * 130, 0), 116, Art.INK)
	if f > 0.8: Art.text(self, "+", c + Vector2(70, 0), 80, Art.INK, 12)
