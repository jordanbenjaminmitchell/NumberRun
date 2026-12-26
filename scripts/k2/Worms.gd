extends "res://scripts/Act.gd"
## Worm Line-Up: lay them straight on the starting line, then put them in order. Later a piece of string does the comparing.
var flat: Array = []         # 0 curly, 1 straight and lined up
var laid: Array = []
var picked: Array = []       # in the order they were tapped
var string := 0.0            # the string grows along the first thing
var cut := -1                # the thing it was cut for
var tested: Array = []       # the others that it was held against
var test_t := 0.0
const HUES := ["b0476a", "2f5d8a", "d9692a"]

func recipe() -> Array: return Kit.worms((level - 1) % 6 + 1, salt)
func fact() -> String: return "comparing lengths"
func words() -> String:
	if stage in ["pause", "win"]: return "That's the order!" if q.kind != "cord" else "The %s is the longest!" % q.things[best()][0] if q.long.size() > 2 else "The %s is longer!" % q.things[best()][0]
	if stage == "play": return "Tap from longest to shortest" if q.down else "Tap from shortest to longest"
	if q.kind == "cord":
		if stage == "ask": return "Which one is longer?" if q.long.size() == 2 else "Which one is the longest?"
		return "Tap one to cut a string" if cut < 0 else "Now hold the string on the other%s" % ("" if q.long.size() == 2 else "s")
	return "Tap each worm to lay it straight"
func ask_lines() -> Array:
	if q.kind == "clues": return q.lines
	if stage == "lay": return [q.lines[0]]
	return [q.lines[1]]

func best() -> int: return q.long.find(q.long.max())

func begin(i: int) -> void:
	setup(i)
	picked = []
	tested = []
	cut = -1
	string = 0
	test_t = 0
	if q.kind == "clues": q.long = q.items.map(func(k): return 0.4 + 0.14 * q.order.find(k))
	flat = q.long.map(func(_v): return 0.0)
	laid = q.long.map(func(_v): return q.kind == "clues")
	if q.kind != "clues": stage = "lay"
	build()

func room() -> float: return minf(size.x - 320, 980) / 1.05
func left() -> float: return size.x / 2 - room() * 0.5 + (50 if beast else 0)
func lane(i: int) -> float: return 230.0 + (i + 0.5) * (ground - 240) / 3

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if not stage in ["lay", "play", "ask"]: return
	for i in q.long.size(): if zone(i).has_point(e.position):
		touch(i)
		return

func zone(i: int) -> Rect2:
	if q.kind == "cord":
		var n: int = q.things.size()
		var w := minf(400, (size.x - 200) / n)
		return Rect2(size.x / 2 + (i - n / 2.0) * w + (50 if beast else 0), 170, w, ground - 160)
	if q.kind == "clues": return Rect2(size.x / 2 + (i - 1.5) * 300 + 10 + (40 if beast else 0), ground - 250, 280, 240)
	return Rect2(left() - 60, lane(i) - 56, room() + 200, 112)

func touch(i: int) -> void:
	if q.kind == "cord" and stage == "lay": return measure(i)
	if stage == "lay":
		if laid[i]: return
		laid[i] = true
		Sound.play("squeak", 1.2)
		burst(Vector2(left() + 60, lane(i)), 5, 0.4)
		if laid.all(func(x): return x):
			stage = "play"
			anim = 0
			Sound.add([q.lines[1]])
		return
	if stage == "ask":
		if i == best():
			burst(zone(i).get_center(), 20, 0.9)
			right("yes%d" % (round_i % 3), "", 3.0)
			Sound.say(["yes%d" % (round_i % 3), "wo_yes"])
		else: miss(["wo_lookstring"], "Look at the string marks.", "ends")
		return
	if picked.has(i): return
	var rest: Array = range(3).filter(func(k): return not picked.has(k))
	var next_: int = rest.reduce(func(a, b): return a if (q.long[a] > q.long[b]) == q.down else b)
	if i != next_:
		miss(["wo_nolonger" if q.down else "wo_noshorter"] if q.kind != "clues" else ["wo_clueagain"] + q.lines.slice(0, 6), ("Is there a longer one?" if q.down else "Is there a shorter one?") if q.kind != "clues" else "Read the clues again.", "ends")
		return
	picked.append(i)
	Sound.play("coin", 0.8 + picked.size() * 0.2)
	Sound.say(["n_%d" % picked.size()])
	if picked.size() == 3:
		burst(Vector2(size.x / 2, 360), 22, 1.0)
		right("yes%d" % (round_i % 3), "", 3.2)
		Sound.add(["yes%d" % (round_i % 3), "wo_done"])

func measure(i: int) -> void:
	if cut < 0:
		cut = i
		string = 0
		Sound.play("whoosh")
		Sound.say(["wo_cut"])
		return
	if i == cut or tested.has(i) or string < 1: return
	tested.append(i)
	test_t = 0
	Sound.play("tap")
	Sound.say(["wo_longerthan" if q.long[i] > q.long[cut] else "wo_shorterthan"])
	if tested.size() == q.long.size() - 1:
		stage = "ask"
		Sound.add([q.lines[1]])

func _process(d: float) -> void:
	super(d)
	test_t += d
	if cut >= 0: string = minf(1, string + d * 1.6)
	for i in flat.size(): flat[i] = move_toward(flat[i], 1.0 if laid[i] else 0.0, d * 2.2)

## A worm of a set length. The curlier it is, the less room it takes.
func worm(at: Vector2, long: float, curl: float, c: Color, i: int) -> Vector2:
	var pts := PackedVector2Array()
	var wide := long * (1 - 0.34 * curl)
	var n := 40
	var wig := 0.0 if Art.calm() else sin(t * 5 + i * 2) * 3 * curl
	for k in n + 1:
		var u := k / float(n)
		pts.append(at + Vector2(u * wide, sin(u * TAU * 2 + t * 2 * curl) * (34 * curl) + wig * sin(u * 9)))
	var sh := PackedVector2Array()
	for p in pts: sh.append(p + Vector2(3, 8))
	draw_polyline(sh, Color(0.13, 0.09, 0.12, 0.25), 34, true)
	for q2 in [[c.darkened(0.25), 36.0], [c, 30.0]]:
		draw_polyline(pts, q2[0], q2[1], true)
		for e in [pts[0], pts[n]]: draw_circle(e, q2[1] / 2, q2[0], true, -1, true)
	for k in range(4, n - 3, 4): draw_circle(pts[k], 5, c.lightened(0.25), true, -1, true)
	var h := pts[n]
	draw_circle(h, 24, c, true, -1, true)
	for s in [-1, 1]:
		draw_circle(h + Vector2(4 + s * 8, -8), 7, Color.WHITE, true, -1, true)
		draw_circle(h + Vector2(6 + s * 8, -7), 3.5, Art.INK, true, -1, true)
	draw_arc(h + Vector2(5, 4), 8, 0.2, PI - 0.2, 10, Art.INK, 3.5, true)
	return h

func badge(i: int, at: Vector2) -> void:
	var k := picked.find(i)
	if k < 0: return
	draw_colored_polygon(Art.snipped(at, 30, 16), Color("4e7f4b"))
	Art.text(self, str(k + 1), at, 36, Art.CREAM)

func draw_order() -> void:
	Art.panel(self, Rect2(left() - 70, 176, room() + 230, ground - 176), Color("a9825a"))
	draw_line(Vector2(left(), 190), Vector2(left(), ground - 14), Color("c4472d"), 6, true)
	for i in 3:
		var y := lane(i)
		draw_line(Vector2(left(), y + 48), Vector2(left() + room() + 60, y + 48), Color(0.3, 0.2, 0.12, 0.2), 3)
		var f := ease(flat[i], -2.0)
		var x: float = left() + 18 + (q.shift[i] * room() + 40) * (1 - f)
		var h := worm(Vector2(x, y), q.long[i] * room() - 42, q.curl[i] * (1 - f), Color(HUES[i]), i)
		badge(i, h + Vector2(66, 0))
		if stage != "lay" and flat[i] >= 1: draw_dashed_line(Vector2(h.x + 24, y - 40), Vector2(h.x + 24, y + 44), Color(1, 1, 1, 0.5), 3, 8)

func draw_clues() -> void:
	for k in 2:
		var c: Array = q.clues[k]
		var r := Rect2(size.x / 2 - 420 + (40 if beast else 0), 170 + k * 66, 840, 58)
		Art.panel(self, r, Art.CREAM)
		Art.text(self, "The %s is %s than the %s." % c, r.get_center(), 34, Art.INK)
	var show := stage in ["pause", "win"]
	for i in 3:
		var r := zone(i)
		Art.panel(self, r, Color("e9b23b") if picked.has(i) else Art.CREAM)
		var full: float = q.long[i] * 340 if show else 150.0
		var tx := Art.pic("long_" + q.items[i])
		var w := full
		var h := w * tx.get_height() / tx.get_width()
		draw_texture_rect(tx, Rect2(r.get_center().x - w / 2, r.get_center().y - 26 - h / 2, w, h), false)
		Art.text(self, q.items[i], Vector2(r.get_center().x, r.end.y - 40), 34, Art.INK)
		badge(i, r.position + Vector2(30, 24))

## The part of a picture that is not empty, so that a string can be exactly as long.
static var cuts := {}
static func seen(k: String) -> Rect2:
	if not cuts.has(k):
		var im := Art.pic("e_" + k).get_image()
		if im.is_compressed(): im.decompress()
		cuts[k] = Rect2(im.get_used_rect())
	return cuts[k]

func draw_cord() -> void:
	var tall := minf(ground - 230, 330)
	for i in q.things.size():
		var r := zone(i)
		var c := Vector2(r.get_center().x, ground - 14)
		var up: bool = q.things[i][1]
		var tx := Art.pic("e_" + q.things[i][0])
		var len_: float = q.long[i] * minf(tall, r.size.x * 0.96)
		# The thing fills its length exactly, up or across
		var used := seen(q.things[i][0])
		var s := Vector2(len_ * 0.62, len_) if up else Vector2(len_, len_ * 0.62)
		var k := (s.y / used.size.y) if up else (s.x / used.size.x)
		s = used.size * k
		Art.shadow(self, c, s.x * 0.8)
		var box_ := Rect2(c.x - s.x / 2, c.y - s.y, s.x, s.y)
		draw_texture_rect_region(tx, box_, used)
		if stage == "lay" and cut < 0 or stage == "ask":
			var beat := 0.0 if Art.calm() else sin(t * 4 + i) * 4
			draw_arc(Vector2(c.x, box_.position.y - 52 + beat), 15, 0, TAU, 20, Color("e9b23b"), 7, true)
		if cut < 0: continue
		var on: bool = i == cut or tested.has(i)
		if not on: continue
		var most: float = q.long[cut] * minf(tall, r.size.x * 0.96) * (ease(string, -2) if i == cut else ease(minf(1, test_t * 2) if tested[-1] == i else 1.0, -2))
		var a := Vector2(box_.end.x + 16, c.y) if up else Vector2(box_.position.x, box_.position.y - 18)
		var b := a - Vector2(0, most) if up else a + Vector2(most, 0)
		draw_line(a + Vector2(2, 4), b + Vector2(2, 4), Color(0.13, 0.09, 0.12, 0.3), 9, true)
		draw_line(a, b, Color("f6d68a"), 8, true)
		for e in [a, b]: draw_circle(e, 9, Color("c4472d"), true, -1, true)
		# What sticks out past the string, or is missing
		if i != cut and test_t > 0.5 or i != cut and tested[-1] != i:
			var z := Vector2(a.x, c.y - len_) if up else Vector2(box_.position.x + len_, a.y)
			draw_dashed_line(b, z, Color("c4472d"), 6, 10)
