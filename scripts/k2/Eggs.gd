extends "res://scripts/Act.gd"
## Hen House: all the ways to share the eggs between two nests. Then the hen sits on some: how many is she hiding?
var side: Array = []         # 0 left nest, 1 right nest, for each egg
var at_p: Array = []         # where each egg is
var found: Array = []        # the smaller part of every way so far
var tried: Array = []
var lift := 0.0
var lifting := false

func recipe() -> Array: return Kit.eggs((level - 1) % 6 + 1, salt)
func fact() -> String: return "parts of %d" % q.n
func words() -> String:
	if stage in ["pause", "win"] and q.kind == "hide": return "%d + %d = %d" % [q.see, q.n - q.see, q.n]
	if q.kind == "ways": return "Ways to make %d" % q.n
	return "%d + ? = 10" % q.see if q.get("bare", false) or q.get("frame", false) else "%d eggs. How many are hiding?" % q.n

func begin(i: int) -> void:
	setup(i)
	tried = []
	found = []
	lift = 0
	lifting = false
	side.clear()
	at_p.clear()
	ground = size.y - 150
	if q.kind == "ways":
		for k in q.n:
			side.append(0)
			at_p.append(egg_at(k) - Vector2(0, 420 + k * 30))
	build()

func nest(s: int) -> Vector2: return Vector2(size.x / 2 + (s * 2 - 1) * minf(size.x * 0.17, 230) - 90, ground - 84)

func egg_at(k: int) -> Vector2:
	var s: int = side[k] if k < side.size() else 0
	var mine := 0
	for j in k: if side[j] == s: mine += 1
	var total := side.count(s)
	var row := 0 if mine < 5 else 1
	var in_row := mini(total, 5) if row == 0 else total - 5
	return nest(s) + Vector2((mine - row * 5 - (in_row - 1) / 2.0) * 56, -14 - row * 50)

func left() -> int: return side.count(0)

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.kind == "ways":
		var b := big_button(Rect2(size.x / 2 - 260, size.y - 140, 340, 124), "check", "This way!", keep)
		b.disabled = left() == 0 or left() == q.n
		b.modulate.a = 0.45 if b.disabled else 1.0
		box.add_child(b)
	else: answers(q.answers, choose, 220, Callable(), 62, tried)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	if q.kind == "hide":
		if e.position.distance_to(hen()) < 150: Sound.play("cluck")
		return
	var best := -1
	var far := 56.0
	for k in at_p.size():
		var d: float = at_p[k].distance_to(e.position)
		if d < far:
			far = d
			best = k
	if best < 0:
		# A tap on a nest sends one egg there
		for s in 2: if absf(e.position.x - nest(s).x) < 180 and e.position.y > ground - 340:
			best = side.rfind(1 - s)
			break
	if best < 0: return
	side[best] = 1 - side[best]
	Sound.play("whoosh", 1.3)
	Sound.say(["n_%d" % left(), "ui_and", "n_%d" % (q.n - left())])
	controls()

func keep() -> void:
	if stage != "play" or left() == 0 or left() == q.n: return
	var small := mini(left(), q.n - left())
	if found.has(small):
		miss(["eg_again"], "You found that one! Move another egg.", "splits")
		return
	found.append(small)
	Sound.play("cluck")
	burst(window(found.size() - 1), 14, 0.7)
	Sound.say(["n_%d" % left(), "ui_and", "n_%d" % (q.n - left()), "te_makes", "n_%d" % q.n] + (["eg_more"] if found.size() < q.ways else []))
	if found.size() >= q.ways:
		clear_box()
		right("yes%d" % (round_i % 3), "", 4.4)
		Sound.say(["n_%d" % left(), "ui_and", "n_%d" % (q.n - left()), "te_makes", "n_%d" % q.n, "yes%d" % (round_i % 3), "eg_all" if q.ways == q.n / 2 else "eg_three"])

func choose(i: int) -> void:
	if stage != "play": return
	var n: int = q.n - q.see
	if i == q.right:
		clear_box()
		lifting = true
		Sound.play("cluck")
		right("yes%d" % (round_i % 3), "", 3.2)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % q.see, "ui_and", "n_%d" % n, "te_makes", "n_%d" % q.n])
		return
	tried.append(i)
	lifting = true
	miss(["eg_counton", "n_%d" % q.see] + range(q.see + 1, q.n + 1).map(func(v): return "n_%d" % v), "Count on from %d." % q.see, "splits")
	controls()

func _process(d: float) -> void:
	super(d)
	for k in at_p.size(): at_p[k] = (at_p[k] as Vector2).lerp(egg_at(k), 1 - pow(0.0015, d))
	lift = move_toward(lift, 1.0 if lifting else 0.0, d * 1.8)
	if lifting and stage == "play" and anim > 0 and Sound.quiet() and lift >= 1: lifting = false

func window(k: int) -> Vector2:
	return Vector2(size.x - 200 + (k % 2) * 110 - 55, 268 + (k / 2) * 96)

func hen() -> Vector2: return Vector2(size.x / 2 + 250, ground - 76 - lift * 130)

func egg(p: Vector2, s := 60.0, tilt := 0.0) -> void: pin(self, "e_egg", p, s, tilt)

func draw_ways() -> void:
	# The hen house: a window lights up for each way
	var x := size.x - 200
	draw_rect(Rect2(x - 128, 214, 256, ground - 214), Color("a8553f"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 156, 220), Vector2(x, 128), Vector2(x + 156, 220)]), Color("5b3f4a"))
	for k in q.ways:
		var p := window(k)
		var on = k < found.size()
		draw_rect(Rect2(p - Vector2(48, 40), Vector2(96, 80)), Art.CREAM)
		draw_rect(Rect2(p - Vector2(42, 34), Vector2(84, 68)), Color("f6d68a") if on else Color("3b3a48"))
		if on: Art.text(self, "%d+%d" % [found[k], q.n - found[k]], p, 34, Art.INK)
	stand(self, "e_rooster", Vector2(x, ground + 6), 120, 0.0 if Art.calm() else sin(t * 3) * 0.05)
	for s in 2:
		var n := nest(s)
		Art.shadow(self, n + Vector2(0, 30), 300)
		var tx := Art.pic("k_straw")
		draw_texture_rect(tx, Rect2(n.x - 160, n.y - 60, 320, 320.0 * tx.get_height() / tx.get_width()), false)
	for s in 2:
		var n := nest(s)
		var tx := Art.pic("k_nest")
		draw_texture_rect(tx, Rect2(n.x - 168, n.y - 40, 336, 336.0 * tx.get_height() / tx.get_width()), false)
		Art.panel(self, Rect2(n.x - 46, 200, 92, 84), Color(["8fc0c4", "f6d68a"][s]))
		Art.text(self, str(side.count(s)), Vector2(n.x, 242), 58, Art.INK)
	for k in range(at_p.size() - 1, -1, -1): egg(at_p[k])
	Art.text(self, "+", Vector2((nest(0).x + nest(1).x) / 2, 242), 66, Art.INK, 12)

func draw_hide() -> void:
	var h := hen()
	var n: int = q.n - q.see
	var foot := Vector2(h.x, ground - 30)
	if q.get("frame", false) or q.get("bare", false) and lift > 0:
		# Ten places: the empty ones are the answer
		var w := 84.0
		var o := Vector2(size.x / 2 - 450 + (70 if beast else 0), 220)
		Art.panel(self, Rect2(o - Vector2(14, 14), Vector2(w * 5 + 28, w * 2 + 28)), Art.CREAM)
		for k in 10:
			var p := o + Vector2(k % 5 + 0.5, k / 5 + 0.5) * w
			draw_rect(Rect2(p - Vector2(w, w) / 2, Vector2(w, w)), Color("a8713f"), false, 4)
			if k < q.see: egg(p, 70)
			elif lift > 0.5:
				draw_circle(p, 33, Color(0.91, 0.7, 0.23, 0.6), true, -1, true)
				Art.text(self, str(k - q.see + 1), p, 36, Art.INK)
	elif q.get("bare", false): Art.text(self, str(q.see), Vector2(size.x / 2 - 240, 380), 200, Art.CREAM, 24)
	else:
		for k in q.see: egg(Vector2(size.x / 2 - 420 + (k % 5) * 72 + (60 if beast else 0), ground - 26 - (k / 5) * 72), 72)
	var tx := Art.pic("k_nest")
	Art.shadow(self, foot + Vector2(0, 14), 320)
	draw_texture_rect(tx, Rect2(foot.x - 190, foot.y - 40, 380, 380.0 * tx.get_height() / tx.get_width()), false)
	for k in range(n - 1, -1, -1): if lift > 0.05: egg(foot + Vector2((k % 5 - (mini(5, n) - 1) / 2.0) * 56, -14 - (k / 5) * 50), 58)
	stand(self, "e_rooster", h + Vector2(0, 56 - lift * 40), 200, 0.0 if Art.calm() else sin(t * 4) * 0.04 + lift * 0.1)
	if lift < 0.3: Art.text(self, "?", h - Vector2(0, 176), 80, Art.CREAM, 14)
