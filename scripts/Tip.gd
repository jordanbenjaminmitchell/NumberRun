class_name Tip
extends Control
## A small "Remember" card after a miss: one picture and one idea, then try again.
## Each idea shows once in a level. The game waits while it is open, and a tap puts it away.
const SAY := {
	parts = "Part over whole", equal = "Fair parts are the same size", fold = "Each fold doubles the parts", bottoms = "Bigger bottom, smaller parts", whole = "Line them up and look", together = "The bottom stays the same",
	sides = "Count the sides", halves = "Both halves must match", ruler = "Start at zero", tiles = "End to end, no gaps", heavy = "Heavy goes down", cups = "Read the top of the water", warm = "Higher is hotter", graph = "Read across from the top",
	groups = "Times means equal groups", clock = "Short hand, long hand", tens = "Tens first, then ones", more = "Start big, count on", less = "Take away: count back", same = "Both sides are the same",
	compare = "Start with the biggest place", partners = "Two by two", places = "Every place has a job", trade = "Ten of these make one of those", bars = "Count, then match",
	each = "One touch, one number", match = "Extras mean more", hop = "Count on, hop by hop", teen = "Ten and some more", splits = "Many ways to make it", alike = "What is the same?", fits = "Match the sides",
	coins = "Every coin has its worth", ends = "Line up the ends", units = "Inches are small, feet are long", line = "Tens first, then ones", ampm = "a.m. and p.m.", flip = "Any order, same answer", chart = "Down is 10 more, up is 10 less", rows = "Count by rows",
	first = "Listen to the very first sound", rhyme = "Rhymes end the same way", beats = "One clap for every beat", blend = "Say the sounds, then say them fast", quiet = "Quiet e, long sound", sentence = "Big letter first, mark at the end", abc = "Sing the A B C song"}
const WIDE := 680.0
const TALL := 372.0
var host: Control
var key := ""
var other := false       # use the second example, so the card never shows the answer
var still := Callable()
var reason := {}         # from Why.gd: a card about this very answer, in place of an idea
var delay := 1.0
var t := 0.0
var up := false
var was_running := true
var was_keys := true

## Shows the card soon, unless this level has already had it. still says whether the moment is still right.
static func after(from: Control, id: String, wait := 1.0, still_ok := Callable(), use_other := false) -> bool:
	if not SAY.has(id): return false
	var seen: Array = from.get_meta("tips", [])
	if seen.has(id): return false
	if coming(from): return false
	from.set_meta("tips", seen + [id])
	var tip := Tip.new()
	tip.host = from
	tip.key = id
	tip.delay = wait
	tip.still = still_ok
	tip.other = use_other
	tip.set_anchors_preset(Control.PRESET_FULL_RECT)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	from.add_child(tip)
	return true

## A card about what this child just did. Each kind comes once in a level, and after that the voice says it.
static func why(from: Control, w: Dictionary, wait := 0.7, still_ok := Callable()) -> bool:
	if w.is_empty() or not w.has("sign") or coming(from): return false
	var id: String = "why_" + w.key
	if id in from.get_meta("tips", []): return false
	from.set_meta("tips", from.get_meta("tips", []) + [id])
	var tip := Tip.new()
	tip.host = from
	tip.key = id
	tip.reason = w
	tip.delay = wait
	tip.still = still_ok
	tip.set_anchors_preset(Control.PRESET_FULL_RECT)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	from.add_child(tip)
	return true

## True while a card is on its way or open.
static func coming(from: Control) -> bool:
	for c in from.get_children(): if c is Tip and not c.is_queued_for_deletion(): return true
	return false

func open() -> void:
	up = true
	t = 0
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	was_running = host.is_processing()
	was_keys = host.is_processing_unhandled_key_input()
	host.set_process(false)
	host.set_process_unhandled_key_input(false)
	Sound.say(["tip_" + key] if reason.is_empty() else reason.lines)

func close() -> void:
	if up:
		host.set_process(was_running)
		host.set_process_unhandled_key_input(was_keys)
		Sound.hush()
	up = false
	queue_free()

func _process(d: float) -> void:
	t += d
	if not up:
		# Let the quick word finish first, so nothing is cut off and nothing is missed
		if t < delay or t < delay + 2.5 and not (Sound.quiet() and (not still.is_valid() or still.call())): return
		if still.is_valid() and not still.call():
			# The moment has passed. Leave the idea for the next miss.
			host.set_meta("tips", host.get_meta("tips", []).filter(func(k): return k != key))
			close()
		else: open()
	elif t > 5.5 and Sound.quiet() or t > 14: close()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if up and t > 0.35 and e is InputEventMouseButton and e.pressed:
		accept_event()
		Sound.play("tap")
		close()

func _unhandled_key_input(e: InputEvent) -> void:
	if up and t > 0.35 and e.pressed and not e.is_echo():
		get_viewport().set_input_as_handled()
		close()

func _draw() -> void:
	if not up: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.09, 0.12, 0.34 * minf(1, t * 5)))
	var k := 1.0 if Art.calm() else minf(1, 0.86 + t * 0.9)
	draw_set_transform(size / 2 * (1 - k), 0, Vector2(k, k))
	var r := Rect2((size - Vector2(WIDE, TALL)) / 2, Vector2(WIDE, TALL))
	Art.panel(self, r.grow(10), Color("e9b23b"))
	Art.panel(self, r, Art.CREAM)
	var c := r.get_center()
	if not reason.is_empty():
		var two: Array = [reason.text]
		if Art.font.get_string_size(reason.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > WIDE - 70: 
			var stop: int = reason.text.find(". ") if ". " in reason.text else reason.text.find("! ")
			two = [reason.text.left(stop + 1), reason.text.substr(stop + 2)] if stop > 0 and absi(stop * 2 - reason.text.length()) < 22 else Act.halve(reason.text)
		for i in two.size(): Art.text(self, two[i], Vector2(c.x, r.position.y + 58 + (i - (two.size() - 1) / 2.0) * 42), 36, Art.INK)
		Why.paint(self, reason, Vector2(c.x, r.position.y + 218), t)
		Art.text(self, "Tap to go on", Vector2(c.x, r.end.y - 24), 22, Color("6b6257"))
		draw_set_transform(Vector2.ZERO)
		return
	draw_circle(Vector2(c.x - 112, r.position.y + 33), 13, Color("e9b23b"), true, -1, true)
	draw_line(Vector2(c.x - 117, r.position.y + 51), Vector2(c.x - 107, r.position.y + 51), Art.INK, 4)
	Art.text(self, "Remember", Vector2(c.x + 8, r.position.y + 38), 30, Color("7a3e5d"))
	Art.text(self, SAY[key], Vector2(c.x, r.position.y + 84), 42 if SAY[key].length() < 24 else 37, Art.INK)
	picture(Vector2(c.x, r.position.y + 226))
	Art.text(self, "Tap to go on", Vector2(c.x, r.end.y - 24), 22, Color("6b6257"))
	draw_set_transform(Vector2.ZERO)

const Act := preload("res://scripts/Act.gd")
const ONE := Color("e07a2f")
const TWO := Color("2a7f7a")

func arrow(a: Vector2, b: Vector2, col := Art.INK) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_line(a, b - d * 12, col, 5, true)
	draw_colored_polygon(PackedVector2Array([b, b - d * 18 + n * 10, b - d * 18 - n * 10]), col)

func note(s: String, at: Vector2, col := Art.INK, sz := 28) -> void:
	Art.text(self, s, at, sz, col)

func picture(c: Vector2) -> void:
	match key:
		"parts":
			var a := 2 if other else 3
			var b := 3 if other else 4
			var on: Array = []
			for i in b: on.append(i < a)
			Geo.model(self, "circle", c - Vector2(214, 0), 84, on)
			Art.text(self, str(a), c + Vector2(-60, -40), 64, ONE)
			draw_rect(Rect2(c.x - 92, c.y - 4, 64, 7), Art.INK)
			Art.text(self, str(b), c + Vector2(-60, 46), 64, Art.INK)
			note("colored parts", c + Vector2(158, -38), Color("b55a1c"), 28)
			note("equal parts in all", c + Vector2(186, 46), Art.INK, 28)
			for y: int in [-38, 46]: arrow(c + Vector2(50, y), c + Vector2(-14, y), Color("b55a1c") if y < 0 else Art.INK)
		"equal":
			for s in 2:
				var m := c + Vector2(-150 + s * 300, -8)
				var w: Array = [1.0, 1.0, 1.0] if s == 0 else [1.0, 2.4, 0.9]
				for i in 3:
					var p := Geo.part("circle", m + Geo.away("circle", w, i) * 3, 76, w, i)
					Geo.cut(self, p, ONE if s == 0 else Color("d8cfbd"), 4)
					Geo.edge(self, p, Color(Art.INK, 0.6), 2.5)
				mark(m + Vector2(104, 44), s == 0)
		"fold":
			for k in 3:
				var m := c + Vector2((k - 1) * 200, -4)
				var n: int = [1, 2, 4][k]
				for i in n:
					var s := Vector2(120, 120) / Vector2(2 if n > 1 else 1, 2 if n > 2 else 1)
					var at := m - Vector2(60, 60) + Vector2(i % 2, i / 2) * s
					Geo.cut(self, PackedVector2Array([at, at + Vector2(s.x, 0), at + s, at + Vector2(0, s.y)]), ONE.lightened(0.28 if (i % 2 + i / 2) % 2 else 0.0), 3)
				note(str(n), m + Vector2(0, 0), Art.INK, 44)
				if k < 2: arrow(m + Vector2(72, 0), m + Vector2(128, 0))
		"bottoms":
			for k in 2:
				var b: int = [3, 8][k]
				var y := c.y - 58 + k * 84
				Geo.fraction(self, 1, b, Vector2(c.x - 270, y + 30), 28, Art.INK)
				Geo.strip(self, Rect2(c.x - 228, y, 500, 62), 1, b, ONE if k == 0 else TWO)
		"whole":
			for k in 2:
				var f: Array = [[2, 3], [3, 8]][k]
				var y := c.y - 58 + k * 84
				Geo.fraction(self, f[0], f[1], Vector2(c.x - 270, y + 30), 28, Art.INK)
				Geo.strip(self, Rect2(c.x - 228, y, 500, 62), f[0], f[1], ONE if k == 0 else TWO)
				var x: float = c.x - 228 + 500.0 * f[0] / f[1]
				draw_dashed_line(Vector2(x, c.y - 70), Vector2(x, c.y + 98), Color("c4472d"), 4, 9)
		"together":
			var b := 7 if not other else 9
			var x := c.x - 210
			for f in [[2, ONE], [3, TWO], [5, Color("4e7f4b")]]:
				Geo.fraction(self, f[0], b, Vector2(x, c.y - 20), 56, f[1])
				x += 210
			Art.text(self, "+", c + Vector2(-105, -20), 60, Art.INK)
			Art.text(self, "=", c + Vector2(105, -20), 60, Art.INK)
			for k in 3: draw_arc(Vector2(c.x - 210 + k * 210, c.y + 18), 29, 0, TAU, 30, Color("c4472d"), 5, true)
			note("same size parts", c + Vector2(0, 76), Color("c4472d"), 28)
		"sides":
			var p := Geo.shape("pentagon" if other else "triangle", c - Vector2(0, 14), Vector2(148, 128))
			Geo.cut(self, p, ONE, 5)
			for i in p.size():
				var m := (p[i] + p[(i + 1) % p.size()]) / 2
				Art.text(self, str(i + 1), m + (m - c + Vector2(0, 14)).normalized() * 28, 36, Color("7a3e5d"))
		"halves":
			for s in 2:
				var m := c + Vector2(-150 + s * 300, 0)
				var p := Geo.shape("heart" if s == 0 else "para", m, Vector2(150, 150) if s == 0 else Vector2(180, 110))
				Geo.cut(self, p, Color("b0476a") if s == 0 else Color("d8cfbd"), 4)
				Geo.dashes(self, m - Vector2(0, 88), m + Vector2(0, 88), Art.INK, 4)
				mark(m + Vector2(106, 46), s == 0)
		"ruler":
			var px := 74.0
			var x := c.x - px * 3
			Gauge.lying(self, "pencil", x, c.y + 4, px * (4 if other else 5), 70)
			Gauge.ruler(self, x, c.y + 8, px, 6, 74)
			for v in [x, x + px * (4 if other else 5)]: draw_dashed_line(Vector2(v, c.y - 60), Vector2(v, c.y + 40), Color("c4472d"), 4, 8)
		"tiles":
			var px := 66.0
			var x := c.x - px * 2
			Gauge.lying(self, "worm", x, c.y - 8, px * 4, 74)
			for i in 4: Gauge.tile(self, x + i * px, c.y, px, i)
		"heavy":
			var piv := c + Vector2(0, -56)
			var tilt := 0.17
			draw_line(piv, piv + Vector2(0, 150), Color("2a7f7a"), 16)
			for s: int in [-1, 1]:
				var e := piv + Vector2.from_angle(tilt) * 190 * s
				for q: int in [-1, 1]: draw_line(e, e + Vector2(q * 52, 74), Art.INK, 3, true)
				Gauge.thing(self, "brick" if s > 0 else "feather", e + Vector2(0, 74), 92)
				Geo.cut(self, Geo.shape("rectangle", e + Vector2(0, 80), Vector2(124, 14)), Color("c4472d"), 3)
			draw_line(piv - Vector2.from_angle(tilt) * 196, piv + Vector2.from_angle(tilt) * 196, Color("a8703f"), 14, true)
		"cups":
			Gauge.jug(self, Rect2(c.x - 74, c.y - 82, 128, 164), 2 if other else 3, 4)
			var y: float = c.y + 74 - (2 if other else 3) * 32.5
			arrow(Vector2(c.x - 190, y), Vector2(c.x - 82, y), Color("c4472d"))
		"warm":
			for s in 2:
				Gauge.thermo(self, Rect2(c.x - 178 + s * 236, c.y - 88, 100, 178), 25 if s == 0 else 85)
				draw_texture_rect(Art.pic("sticker_snowman" if s == 0 else "sticker_sun"), Rect2(c.x - 74 + s * 236, c.y - 46, 96, 96), false)
		"graph":
			for i in 5:
				draw_line(Vector2(c.x - 120, c.y + 74 - i * 34), Vector2(c.x + 180, c.y + 74 - i * 34), Color(Art.INK, 0.8 if i == 0 else 0.2), 3)
				note(str(i), Vector2(c.x - 146, c.y + 74 - i * 34), Art.INK, 24)
			var h := 2 if other else 3
			for k in 2: Geo.cut(self, PackedVector2Array([Vector2(c.x - 40 + k * 110, c.y + 74 - [h, 1][k] * 34), Vector2(c.x + 20 + k * 110, c.y + 74 - [h, 1][k] * 34), Vector2(c.x + 20 + k * 110, c.y + 74), Vector2(c.x - 40 + k * 110, c.y + 74)]), ONE if k == 0 else TWO, 3)
			arrow(Vector2(c.x - 44, c.y + 74 - h * 34), Vector2(c.x - 124, c.y + 74 - h * 34), Color("c4472d"))
		"groups":
			var b := 4 if other else 2
			for g in 3:
				var m := c + Vector2((g - 1) * 176, -22)
				Geo.cut(self, Geo.shape("oval", m, Vector2(158, 112)), Color("e8d9b5"), 4)
				for i in b: Art.ball(self, m + Vector2((i % 2 - 0.5) * 54, 0 if b == 2 else (i / 2 - 0.5) * 48), 20, ONE)
			note("3 groups of %d is 3 \u00d7 %d" % [b, b], c + Vector2(0, 74), Color("7a3e5d"), 34)
		"clock":
			Art.clock(self, c - Vector2(150, 0), 84, 240 if other else 180, true, false)
			note("short: hours", c + Vector2(122, -30), Color("c4472d"), 36)
			note("long: minutes", c + Vector2(130, 34), Color("2f5d8a"), 36)
		"tens":
			for i in 3:
				draw_rect(Rect2(c.x - 214 + i * 26, c.y - 66, 19, 110), ONE)
				for k in range(1, 10): draw_line(Vector2(c.x - 214 + i * 26, c.y - 66 + k * 11), Vector2(c.x - 195 + i * 26, c.y - 66 + k * 11), Color(Art.INK, 0.4), 1.5)
			for i in 4: Art.ball(self, c + Vector2(60 + (i % 2) * 38, -28 + (i / 2) * 38), 16, TWO)
			note("3 tens", c + Vector2(-178, 74), Color("b55a1c"), 32)
			note("4 ones", c + Vector2(80, 74), Color("1f6b67"), 32)
			Art.text(self, "34", c + Vector2(226, 0), 84, Color("7a3e5d"))
		"more", "less":
			var from: int = (6 if other else 8) if key == "more" else (7 if other else 9)
			var lo := from if key == "more" else from - 3
			var x := func(v: int) -> float: return c.x - 168 + (v - lo) * 112.0
			draw_line(Vector2(c.x - 230, c.y + 26), Vector2(c.x + 230, c.y + 26), Art.INK, 5)
			for v in range(lo, lo + 4):
				draw_line(Vector2(x.call(v), c.y + 14), Vector2(x.call(v), c.y + 38), Art.INK, 4)
				Art.text(self, str(v), Vector2(x.call(v), c.y + 66), 40, Color("c4472d") if v == from else Art.INK)
			for i in 3:
				var a := lo + i
				var pts := PackedVector2Array()
				for k in 15: pts.append(Vector2(lerpf(x.call(a) + 8, x.call(a + 1) - 8, k / 14.0), c.y + 8 - sin(PI * k / 14) * 54))
				draw_polyline(pts, TWO if key == "more" else ONE, 7, true)
				Art.text(self, ("+1" if key == "more" else "\u22121"), Vector2((x.call(a) + x.call(a + 1)) / 2, c.y - 66), 28, Color("1f6b67") if key == "more" else Color("b55a1c"))
		"same":
			for s in 2:
				Geo.cut(self, Geo.shape("rectangle", c + Vector2(-160 + s * 320, 0), Vector2(210, 110)), Color("e8d9b5"), 4)
				for i in 6: Art.ball(self, c + Vector2(-160 + s * 320 + (i % 3 - 1) * 54, -26 + (i / 3) * 52), 20, ONE if s == 0 or i < 4 else TWO)
			Art.text(self, "=", c, 80, Art.INK)
			note("6", c + Vector2(-160, 78), Art.INK, 34)
			note("4 + 2", c + Vector2(160, 78), Art.INK, 34)

		"compare":
			for s in 2:
				var n: String = ["52", "38"][s] if not other else ["41", "29"][s]
				var m := c + Vector2(-150 + s * 300, -14)
				Art.text(self, n[0], m - Vector2(34, 0), 110, Color("c4472d"))
				Art.text(self, n[1], m + Vector2(34, 0), 110, Color("b9ae98"))
				draw_rect(Rect2(m + Vector2(-66, 58), Vector2(62, 9)), Color("c4472d"))
			Art.text(self, ">", c - Vector2(0, 14), 90, Art.INK)
			note("tens first", c + Vector2(0, 86), Color("c4472d"), 30)
		"partners":
			for s in 2:
				var n: int = [6, 7][s]
				var x := c.x - 270 + s * 320
				for i in n: Art.ball(self, Vector2(x + (i / 2) * 58, c.y - 46 + (i % 2) * 56), 22, TWO if i < 6 else ONE)
				for i in 3: draw_rect(Rect2(x - 27 + i * 58, c.y - 75, 54, 114), Color(Art.INK, 0.5), false, 3)
				note(["6 is even", "7 is odd"][s], Vector2(x + 60, c.y + 74), Color("1f6b67") if s == 0 else Color("b55a1c"), 32)
		"places":
			for i in 3:
				var m := c + Vector2((i - 1) * 190, 0)
				Art.panel(self, Rect2(m - Vector2(78, 84), Vector2(156, 176)), Color("f6d68a"))
				Art.text(self, ["2", "4", "6"][i], m - Vector2(0, 26), 100, [Color("7a4e2c"), Color("2f5d8a"), Color("1f6b67")][i])
				note(["200", "40", "6"][i], m + Vector2(0, 56), Art.INK, 38)
		"trade":
			for i in 10: draw_texture_rect(Art.pic("k_one"), Rect2(c.x - 250 + (i % 5) * 38, c.y - 40 + (i / 5) * 38, 34, 34), false)
			arrow(c + Vector2(-36, 0), c + Vector2(66, 0))
			draw_texture_rect(Art.pic("k_ten"), Rect2(c.x + 130, c.y - 88, 19, 170), false)
			note("10 ones", c + Vector2(-160, 74), Color("1f6b67"), 32)
			note("1 ten", c + Vector2(216, 0), Color("b55a1c"), 36)
		"bars":
			for i in 3: Act.pin(self, "e_apple", c + Vector2(-210 + i * 62, 0), 58)
			arrow(c + Vector2(-20, 0), c + Vector2(60, 0))
			for i in 3: Geo.cut(self, PackedVector2Array([Vector2(c.x + 120, c.y + 70 - i * 48), Vector2(c.x + 200, c.y + 70 - i * 48), Vector2(c.x + 200, c.y + 26 - i * 48), Vector2(c.x + 120, c.y + 26 - i * 48)]), ONE, 3)
			for i in 3: note(str(i + 1), Vector2(c.x + 90, c.y + 48 - i * 48), Art.INK, 28)

		"each":
			for i in 5:
				var p := c + Vector2(-230 + i * 115, 0)
				Act.pin(self, "e_duck", p, 84)
				draw_colored_polygon(Art.snipped(p + Vector2(28, -46), 25 if i < 4 else 34, 14), Color("c4472d") if i < 4 else Color("4e7f4b"))
				Art.text(self, str(i + 1), p + Vector2(28, -46), 28 if i < 4 else 40, Art.CREAM)
			note("5 in all", c + Vector2(0, 80), Color("4e7f4b"), 34)
		"match":
			for s in 2: for i in [3, 5][s]:
				var p := c + Vector2(-190 + i * 78, -46 + s * 92)
				if i >= 3: draw_circle(p, 40, Color("e9b23b"), true, -1, true)
				elif s == 0: draw_line(p + Vector2(0, 32), p + Vector2(0, 60), Art.INK, 5, true)
				Act.pin(self, ["e_cookie", "e_apple"][s], p, 62)
			note("extra", c + Vector2(83, -16), Color("b55a1c"), 30)
			note("3", c + Vector2(-252, -46), Art.INK, 52)
			note("5", c + Vector2(-252, 46), Art.INK, 52)
		"hop":
			for i in 4:
				var p := c + Vector2(-210 + i * 140, 34)
				draw_circle(p, 38, Color("b9ae98") if i < 3 else Color("4e7f4b"), true, -1, true)
				Art.text(self, str((27 if other else 7) + i), p, 40, Art.INK if i < 3 else Art.CREAM)
				if i < 3:
					draw_arc(p + Vector2(70, -36), 62, PI + 0.25, TAU - 0.25, 20, ONE, 7, true)
					note("+1", p + Vector2(70, -116), Color("b55a1c"), 26)
		"teen":
			for i in 10: Art.ball(self, c + Vector2(-250 + (i % 5) * 44, -22 + (i / 5) * 44), 19, TWO)
			draw_rect(Rect2(c.x - 276, c.y - 48, 228, 96), Art.INK, false, 5)
			for i in 4: Art.ball(self, c + Vector2(10 + i * 44, 0), 19, ONE)
			note("10", c + Vector2(-162, 82), Color("1f6b67"), 38)
			note("4", c + Vector2(76, 82), Color("b55a1c"), 38)
			note("= 14", c + Vector2(248, 0), Art.INK, 52)
		"splits":
			for s in 3:
				var y := c.y - 58 + s * 60
				for i in 5: Art.ball(self, Vector2(c.x - 210 + i * 52 + (26 if i > s else 0), y), 21, TWO if i <= s else ONE)
				note("%d + %d = 5" % [s + 1, 4 - s], Vector2(c.x + 190, y), Art.INK, 38)
		"alike":
			for s in 3:
				var m := c + Vector2(-210 + s * 210, 0)
				for i in 2: Act.pin(self, ["e_car", ["e_strawberry", "e_apple"][i], "e_ball"][s], m + Vector2(-38 + i * 76, -14), [64, 64, [84, 40][i]][s])
				note(["same kind", "same color", "big, little"][s], m + Vector2(0, 70), [ONE.darkened(0.2), Color("c4472d"), Color("1f6b67")][s], 28)

		"fits":
			for s in 2:
				var m := c + Vector2(-160 + s * 320, 0)
				var hex := Geo.shape("hexagon", m - Vector2(50, 0), Vector2(150, 150))
				Geo.cut(self, hex, Color("d8cfbd"), 3)
				Geo.edge(self, hex, Color("6b6257"), 5)
				Geo.cut(self, Geo.shape("triangle" if s == 0 else "square", m + Vector2(76, 0), Vector2(74, 66)), Color("4e7f4b") if s == 0 else Color("d9692a"), 4)
				mark(m + Vector2(76, 74), s == 0)

		"coins":
			for i in 4:
				var p := c + Vector2(-225 + i * 150, -14)
				var tx := Art.pic("k_" + ["quarter", "dime", "nickel", "penny"][i])
				draw_texture_rect(tx, Rect2(p - tx.get_size() * 0.33, tx.get_size() * 0.66), false)
				note(["25\u00a2", "10\u00a2", "5\u00a2", "1\u00a2"][i], p + Vector2(0, 88), Color("b55a1c"), 38)
		"ends":
			for s in 2:
				var x := c.x - 270 + s * 310
				draw_line(Vector2(x, c.y - 62), Vector2(x, c.y + 50), Color("c4472d"), 5, true)
				for i in 2:
					var a := x + (0 if s == 0 else i * 60) + 6
					draw_line(Vector2(a, c.y - 34 + i * 54), Vector2(a + [150, 100][i], c.y - 34 + i * 54), [ONE, TWO][i], 24, true)
				mark(Vector2(x + 90, c.y + 74), s == 0)
		"units":
			Gauge.tile(self, c.x - 250, c.y - 40, 34, 0)
			note("1 inch", c + Vector2(-232, 40), Art.INK, 30)
			Gauge.foot(self, c.x - 150, c.y - 48, 408, 0)
			note("1 foot = 12 inches", c + Vector2(54, 40), Art.INK, 30)
		"line":
			var y := c.y + 34
			draw_line(Vector2(c.x - 260, y), Vector2(c.x + 260, y), Art.INK, 6, true)
			var x := c.x - 230
			for i in 5:
				var w := 150.0 if i < 2 else 40.0
				draw_arc(Vector2(x + w / 2, y), w / 2, PI, TAU, 20, ONE if i < 2 else TWO, 7, true)
				note("+10" if i < 2 else "+1", Vector2(x + w / 2, y - w / 2 - 22), Color("b55a1c") if i < 2 else Color("1f6b67"), 28 if i < 2 else 20)
				x += w
			note("23 = 10 + 10 + 3", c + Vector2(0, 76), Art.INK, 32)
		"flip":
			for s in 2: for i in 5:
				draw_rect(Rect2(c.x - 236 + s * 266 + i * 42, c.y - 30, 39, 39), ONE if (i < 2) == (s == 0) and s == 0 or s == 1 and i >= 3 else TWO)
			Art.text(self, "=", c + Vector2(0, -10), 56, Art.INK)
			note("2 + 3", c + Vector2(-131, 48), Art.INK, 40)
			note("3 + 2", c + Vector2(135, 48), Art.INK, 40)
		"chart":
			for y in 3: for x in 5:
				var n := 23 + y * 10 + x
				var b := Rect2(c.x - 170 + x * 68, c.y - 84 + y * 56, 66, 54)
				draw_rect(b, Color("f6d68a") if n == 35 else Color("cfe3dc") if n in [25, 45, 34, 36] else Color("efe3c6"))
				note(str(n), b.get_center(), Art.INK, 30)
			for v in [Vector2(0, -1), Vector2(0, 1)]: arrow(Vector2(c.x + 28, c.y) + v * 14, Vector2(c.x + 28, c.y) + v * 44, Color("c4472d"))
			note("10 less", c + Vector2(244, -56), Color("b55a1c"), 28)
			note("10 more", c + Vector2(244, 56), Color("1f6b67"), 28)
		"rows":
			for y in 3:
				for x in 4: draw_rect(Rect2(c.x - 130 + x * 50, c.y - 84 + y * 50, 47, 47), ONE if (x + y) % 2 else Color("e9b23b"))
				note(str((y + 1) * 4), Vector2(c.x + 104, c.y - 60 + y * 50), Color("4e7f4b"), 38)
			note("4, 8, 12", c + Vector2(0, 88), Art.INK, 32)
		"ampm":
			for s in 2:
				var m := c + Vector2(-150 + s * 300, -16)
				Act.pin(self, ["e_sun", "e_moon"][s], m - Vector2(0, 20), 96)
				note(["a.m. midnight to noon", "p.m. noon to midnight"][s], m + Vector2(0, 74), [Color("b55a1c"), Color("4a4e8a")][s], 27)

		"first":
			Act.pin(self, "e_" + ("dog" if other else "sun"), c - Vector2(180, 4), 130)
			var w := "dog" if other else "sun"
			for i in 3: tile(w[i], c + Vector2(-10 + i * 104, 0), i == 0)
			arrow(c + Vector2(-10, 96), c + Vector2(-10, 58), Color("c4472d"))
		"rhyme":
			for k in 3:
				var w: String = ["cat", "hat", "bat"][k]
				var m := c + Vector2((k - 1) * 200, 0)
				Act.pin(self, "e_" + w, m - Vector2(0, 38), 92)
				letters_at([[w[0], Art.INK], ["at", Color("c4472d")]], m + Vector2(0, 50), 60)
		"beats":
			Act.pin(self, "e_rabbit", c - Vector2(200, 0), 130)
			for k in 2:
				var m := c + Vector2(20 + k * 170, -8)
				Art.panel(self, Rect2(m - Vector2(76, 48), Vector2(152, 96)), Color("f6d68a"))
				letters_at([[["rab", "bit"][k], Art.INK]], m, 60)
				Art.text(self, str(k + 1), m + Vector2(0, 76), 38, Color("c4472d"))
		"blend":
			for i in 3: tile("map"[i], c + Vector2(-240 + i * 96, 0), false)
			arrow(c + Vector2(36, 0), c + Vector2(104, 0), Color("c4472d"))
			letters_at([["map", Color("c4472d")]], c + Vector2(200, 0), 92)
		"quiet":
			for k in 2:
				var m := c + Vector2(-160 + k * 320, 0)
				letters_at([[["c", "c"][k], Art.INK], ["a", Color("c4472d")], [["p", "p"][k], Art.INK]] + ([["e", Color("a89c84")]] if k else []), m, 96)
			arrow(c + Vector2(-50, 0), c + Vector2(40, 0))
		"sentence":
			letters_at([["T", Color("c4472d")], ["he cat can nap", Art.INK], [".", Color("c4472d")]], c - Vector2(0, 14), 62)
		"abc":
			letters_at([["a b c d e f g h i j k l m", Art.INK]], c - Vector2(0, 38), 46)
			letters_at([["n o p q r s t u v w x y z", Art.INK]], c + Vector2(0, 32), 46)

func tile(s: String, m: Vector2, hot: bool) -> void:
	Art.panel(self, Rect2(m - Vector2(44, 46), Vector2(88, 92)), Color("f6d68a"))
	letters_at([[s, Color("c4472d") if hot else Art.INK]], m, 72)

## Pieces of a word side by side, each in its own color.
func letters_at(parts: Array, m: Vector2, sz: int) -> void:
	var w := 0.0
	for p in parts: w += Art.read.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := m.x - w / 2
	for p in parts:
		draw_string(Art.read, Vector2(x, m.y + sz * 0.34), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, p[1])
		x += Art.read.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func mark(p: Vector2, ok: bool) -> void:
	if ok: draw_polyline(PackedVector2Array([p + Vector2(-16, 0), p + Vector2(-4, 14), p + Vector2(20, -16)]), Color("4e7f4b"), 10, true)
	else: for d in [Vector2(14, 14), Vector2(14, -14)]: draw_line(p - d, p + d, Color("c4472d"), 9, true)

# ---------------------------------------------------------------- which idea fits
## For a round in Fractions or Measure. asking is true while a share is being named.
static func for_round(q: Dictionary, asking := false) -> String:
	match q.kind:
		"name", "color": return "parts"
		"share": return "parts" if asking else "equal"
		"fair": return "equal"
		"fold": return "fold"
		"compare": return "whole" if q.get("same", false) else "bottoms"
		"sizes": return "whole"
		"add", "sub": return "together"
		"find": return "" if q.want in ["circle", "oval", "half circle"] else "sides"
		"fill": return "sides"
		"line", "mirror": return "halves"
		"read", "lineup", "cut": return "ruler"
		"tile", "feet": return "tiles"
		"heavier": return "heavy"
		"pour", "level": return "cups"
		"temp", "set", "wear": return "warm"
		"graph": return "graph"
	return ""

## For a battle question.
static func for_quiz(q: Dictionary, mode: String) -> String:
	var show: String = q.pic.get("show", "")
	match show:
		"model": return "parts"
		"fsum": return "together"
		"fpair": return "whole"
		"ruler": return "ruler"
		"jug": return "cups"
		"thermo": return "warm"
		"clock": return "clock"
	match q.draw:
		"face": return "clock"
		"line": return "halves"
	match mode:
		"times": return "groups"
		"puz": return "same"
		"big": return "tens"
		"num": return "more" if q.pic.get("d", 1) > 0 else "less"
	return ""

## True when the first example on a card would give this answer away.
static func shows_answer(id: String, q: Dictionary) -> bool:
	match id:
		"parts": return q.get("a", 0) == 3 and q.get("b", 0) == 4
		"together": return false
		"sides": return q.get("sides", 0) == 3 or q.get("want", "") == "triangle"
		"ruler": return q.get("n", 0) == 5
		"cups": return q.get("h", 0) == 6 or q.get("n", 0) == 3
		"graph": return true
		"groups": return q.get("a", 0) == 3 and q.get("b", q.get("d", 0)) == 2
		"clock": return q.get("v", -1) == 180
		"more": return q.get("a", 0) == 8 and q.get("d", 0) == 3
		"less": return q.get("a", 0) == 9 and q.get("d", 0) == -3
	return false
