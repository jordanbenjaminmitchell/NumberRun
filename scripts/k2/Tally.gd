extends "res://scripts/Act.gd"
## Counting Meadow: tap each one, and it hops with its own number. Then the wind mixes them up, and there are still just as many.
var things: Array = []      # {p, to, n, hop, wig, take}
var many := 0               # how many are counted or taken
var tried: Array = []
var gust := 0.0

func recipe() -> Array: return Kit.tally((level - 1) % 6 + 1, salt)
## Fish are counted by the sea, not on a hill.
func backdrop() -> String: return "ocean" if not q.is_empty() and q.pic == "fish" else place
func fact() -> String: return "counting to 20"
func words() -> String:
	if stage == "ask": return "One more comes. Now how many?" if q.kind == "give" else "How many are there?"
	if stage in ["pause", "win"]: return "%d!" % (q.n + int(q.kind == "give"))
	return "Put %d in the basket" % q.n if q.kind == "give" else "Tap each one to count"

func begin(i: int) -> void:
	setup(i)
	many = 0
	tried = []
	gust = 0
	things.clear()
	ground = size.y - 150
	var total: int = q.n + q.get("more", 0)
	for k in total:
		var h := home(k, total, q.layout)
		things.append({p = h - Vector2(0, 500 + k * 24), to = h, n = 0, hop = 0.0, wig = 0.0, take = false})
	build()

func field() -> Rect2:
	var left := 170.0 if beast else 60.0
	return Rect2(left, 176, size.x - left - (330 if q.kind == "give" else 60), ground - 196)

func px() -> float:
	var total: int = q.n + q.get("more", 0)
	return minf(118 if total <= 5 else 100 if total <= 10 else 84, field().size.y / 3.2)

func home(k: int, total: int, how: String) -> Vector2:
	var r := field()
	match how:
		"line":
			var cols := mini(total, 10)
			return Vector2(r.position.x + (k % cols + 0.5) * r.size.x / cols, r.get_center().y + sin(k * 0.9) * 26)
		"circle":
			var a := TAU * k / total - PI / 2
			return r.get_center() + Vector2(cos(a) * minf(r.size.x * 0.42, 440), 30 + sin(a) * (r.size.y * 0.5 - 74))
		"rows":
			var x := (k % 5 + 0.5) * minf(r.size.x / 5, 160)
			return Vector2(r.get_center().x - minf(r.size.x, 800) / 2 + x, r.position.y + (k / 5 + 0.5) * r.size.y / ceilf(total / 5.0))
	var rows := 2 if total <= 8 else 3
	var per := int(ceil(total / float(rows)))
	return r.position + Vector2((k % per + 0.5 + sin(k * 7.3 + salt) * 0.2) / per * r.size.x, (k / per + 0.5 + cos(k * 5.1 + salt) * 0.16) / rows * r.size.y)

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.answers, choose, 220, Callable(), 62, tried)
	elif stage == "play" and q.kind == "give": box.add_child(big_button(Rect2(size.x / 2 - 150, size.y - 140, 300, 124), "check", "Done", give))

func ask_lines() -> Array:
	return (["ta_onemore"] if q.kind == "give" else ["ta_still"]) if stage == "ask" else q.lines

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	var best := -1
	var far := px() * 0.72
	for k in things.size():
		var d: float = things[k].p.distance_to(e.position)
		if d < far:
			far = d
			best = k
	if best >= 0: touch(best)

func basket() -> Vector2: return Vector2(size.x - 180, ground - 20)

func touch(k: int) -> void:
	var o: Dictionary = things[k]
	if q.kind == "give":
		o.take = not o.take
		many += 1 if o.take else -1
		if o.take: o.to = basket() + Vector2((many - 1) % 4 * 50 - 76, -92 - (many - 1) / 4 * 38)
		else: o.to = home(k, things.size(), q.layout)
		Sound.play("whoosh" if o.take else "minus", 1.2)
		Sound.say(["n_%d" % many])
		return
	if o.n:
		# One number for each thing: a second tap just wiggles
		o.wig = 0.6
		Sound.play("squeak", 1.2)
		return
	many += 1
	o.n = many
	o.hop = 1.0
	Sound.play("pop", 0.8 + many * 0.035)
	Sound.say(["n_%d" % many])
	burst(o.p, 5, 0.5)
	if many == q.n:
		stage = "blow"
		anim = 0

func give() -> void:
	if stage != "play": return
	if many != q.n:
		miss(["ta_youhave", "n_%d" % many, "ta_need", "n_%d" % q.n], "You have %d. We need %d." % [many, q.n], "each")
		return
	stage = "blow"
	anim = 0
	clear_box()
	Sound.play("sparkle")
	Sound.say(["yes%d" % (round_i % 3)])

func choose(i: int) -> void:
	if stage != "ask": return
	if i == q.right:
		clear_box()
		var n: int = q.answers[i]
		for k in things.size(): things[k].hop = 1.0 + k * 0.05
		right("yes%d" % (round_i % 3), "" if q.kind == "give" else "Still %d!" % n, 3.0)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % n])
		return
	tried.append(i)
	miss(["ta_again"], "Watch the numbers come back.", "each")
	# The tags fly back on, one by one
	var c := 0
	for o in things:
		if q.kind == "give" and not o.take: continue
		c += 1
		o.n = c
	controls()

func _process(d: float) -> void:
	super(d)
	for o in things:
		o.p = (o.p as Vector2).lerp(o.to, 1 - pow(0.002, d))
		o.hop = maxf(0, o.hop - d * 1.8)
		o.wig = maxf(0, o.wig - d)
	if stage == "blow" and anim > 1.1:
		stage = "ask"
		if q.kind == "give":
			things = things.filter(func(o): return o.take)
			many += 1
			things.append({p = Vector2(size.x + 80, 300), to = basket() + Vector2((many - 1) % 4 * 50 - 76, -92 - (many - 1) / 4 * 38), n = 0, hop = 1.0, wig = 0.0, take = true})
		else:
			# Whoosh! Nothing was added and nothing went away
			Sound.play("whoosh")
			gust = 1.2
			for k in things.size():
				things[k].n = 0
				things[k].to = home((k * 7 + 3) % things.size() if things.size() % 7 else (k * 5 + 2) % things.size(), things.size(), "scatter")
		Sound.say(ask_lines())
		controls()
	gust = maxf(0, gust - d)

func draw_give() -> void:
	var b := basket()
	Art.shadow(self, b + Vector2(0, 6), 230)
	field_things()
	var tx := Art.pic("basket")
	var w := 280.0
	draw_texture_rect(tx, Rect2(b.x - w / 2, b.y - w * tx.get_height() / tx.get_width() * 0.62, w, w * tx.get_height() / tx.get_width()), false)
	Art.panel(self, Rect2(b.x - 52, 176, 104, 88), Color("4e7f4b") if many == q.n or stage != "play" else Art.CREAM)
	Art.text(self, str(many) if stage != "ask" else "?", Vector2(b.x, 220), 62, Art.CREAM if many == q.n or stage != "play" else Art.INK)

func draw_tap() -> void:
	field_things()
	if gust > 0 and not Art.calm(): for i in 5:
		var y := 220 + i * 70.0
		var x := size.x * (1.2 - gust) + sin(i * 3.0) * 120
		draw_polyline(PackedVector2Array([Vector2(x - 180, y), Vector2(x - 60, y - 12), Vector2(x + 60, y + 8), Vector2(x + 120, y - 6)]), Color(1, 1, 1, 0.6), 6, true)

func field_things() -> void:
	var s := px()
	var r := field()
	var hill := PackedVector2Array()
	for i in 33:
		var u := i / 32.0
		hill.append(Vector2(lerpf(r.position.x - 70, r.end.x + 70, u), r.position.y + 30 - sin(u * PI) * 62 + pow(absf(u - 0.5) * 2, 6) * (r.size.y - 20)))
	hill.append(Vector2(r.end.x + 70, ground + 8))
	hill.append(Vector2(r.position.x - 70, ground + 8))
	var sea: bool = q.pic == "fish"
	if not sea:
		draw_colored_polygon(hill, Color("86a862"))
		draw_polyline(hill.slice(0, 33), Color("6d9150"), 8, true)
		for i in 14:
			var g := r.position + Vector2(r.size.x * (0.08 + 0.84 * fposmod(i * 0.37, 1.0)), r.size.y * (0.22 + 0.74 * fposmod(i * 0.61 + 0.1, 1.0)))
			for b in [-1, 0, 1]: draw_line(g, g + Vector2(b * 9, -20 + absf(b) * 5), Color("6d9150"), 5, true)
	for k in things.size():
		var o: Dictionary = things[k]
		var z: float = 58.0 if o.take else s
		var up := absf(sin(minf(o.hop, 1.0) * PI)) * 54
		var wob := sin(o.wig * 30) * 0.2 if o.wig > 0 else 0.0 if Art.calm() else sin(t * 2 + k) * 0.04
		if not o.take and not sea: Art.shadow(self, o.p + Vector2(0, z * 0.5), z * 0.7 - up * 0.3)
		pin(self, "e_" + q.pic, o.p - Vector2(0, up), z, wob)
		if o.n:
			var c: Vector2 = o.p + Vector2(z * 0.34, -z * 0.4 - up)
			draw_colored_polygon(Art.snipped(c, 24, 14), Color("c4472d"))
			Art.text(self, str(o.n), c, 28, Art.CREAM)
	# A circle has no beginning, so one of them gets a flag
	if q.layout == "circle" and stage == "play" and things.size():
		var p: Vector2 = things[0].p
		draw_line(p + Vector2(0, -s * 0.4), p + Vector2(0, -s * 0.95), Art.INK, 5)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 0.95), p + Vector2(42, -s * 0.8), p + Vector2(0, -s * 0.66)]), Color("4e7f4b"))
