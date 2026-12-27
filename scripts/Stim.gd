class_name Stim
## The pictures of the Skill Check, cut from the same paper as everything else. Everything is drawn inside the box r.
const HUE := ["c4472d", "2f5d8a", "e9b23b", "4e7f4b"]
static func pic(ci: CanvasItem, n: String, c: Vector2, s: float) -> void:
	var tx := Art.pic("e_" + n)
	var z := tx.get_size() * s / maxf(tx.get_width(), tx.get_height())
	ci.draw_texture_rect(tx, Rect2(c - z / 2, z), false)
static func spots(n: int, how: String, r: Rect2) -> Array:
	var out: Array = []
	var c := r.get_center()
	match how:
		"line":
			var per := n if n <= 10 else ceili(n / 2.0)
			var g := minf(r.size.x / per, r.size.y / (1.2 if n <= 10 else 2.2))
			for i in n: out.append(c + Vector2((i % per - (per - 1) / 2.0) * g, 0.0 if n <= 10 else (i / per - 0.5) * g * 1.1))
			out.append(g * 0.86)
		"array":
			var per := 5
			var rows := ceili(n / 5.0)
			var g := minf(r.size.x / per, r.size.y / rows)
			for i in n: out.append(c + Vector2((i % per - 2) * g, (i / per - (rows - 1) / 2.0) * g))
			out.append(g * 0.84)
		"circle":
			var k := minf(r.size.x, r.size.y) * 0.4
			for i in n: out.append(c + Vector2.from_angle(TAU * i / n - PI / 2) * Vector2(k * 1.35, k))
			out.append(minf(k * 0.52, 74))
		_:
			# Scattered, but never on top of each other: every one has a place of its own on a crooked grid
			var w := r.size.x / 5
			var h := r.size.y / 2
			var at := [0, 7, 4, 5, 2, 9, 1, 8, 3, 6]
			for i in n: out.append(r.position + Vector2((at[i] % 5 + 0.5) * w, (at[i] / 5 + 0.5) * h) + Vector2(sin(i * 7.3) * w * 0.14, cos(i * 5.1) * h * 0.12))
			out.append(minf(w, h) * 0.68)
	return out
static func things(ci: CanvasItem, n: int, how: String, p: String, r: Rect2) -> void:
	var s := spots(n, how, r)
	var z: float = s.pop_back()
	for q in s: pic(ci, p, q, z)
static func block(ci: CanvasItem, r: Rect2, cols: int, rows: int, c: Color) -> void:
	ci.draw_rect(r, c)
	for i in range(1, cols): ci.draw_line(Vector2(r.position.x + r.size.x * i / cols, r.position.y), Vector2(r.position.x + r.size.x * i / cols, r.end.y), Color(Art.INK, 0.45), 1.5)
	for i in range(1, rows): ci.draw_line(Vector2(r.position.x, r.position.y + r.size.y * i / rows), Vector2(r.end.x, r.position.y + r.size.y * i / rows), Color(Art.INK, 0.45), 1.5)
	ci.draw_rect(r, Art.INK, false, 3)
static func model(ci: CanvasItem, v: Dictionary, c: Vector2, k: float) -> void:
	var n := int(v.b)
	var w: Array = FracKit.even(n)
	if not int(v.get("even", 1)): for i in n: w[i] = [1.0, 2.5, 0.7, 1.7][i]
	for i in n:
		var p := Geo.part(v.food, c, k, w, i)
		Geo.cut(ci, p, Color("e07a2f") if i < int(v.a) else Art.CREAM, 3)
		Geo.edge(ci, p, Art.INK, 3)
static func folded(s: String, f: Font, px: int, wide: float) -> Array:
	var out: Array = [""]
	for q in s.split(" "):
		var next: String = q if out[-1] == "" else out[-1] + " " + q
		if f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide and out[-1] != "": out.append(q)
		else: out[-1] = next
	return out
## Words in the middle of a box, as big as they fit.
static func words(ci: CanvasItem, s: String, r: Rect2, px: int, c: Color, f: Font = Art.read) -> void:
	var lines := folded(s, f, px, r.size.x)
	while px > 15 and (lines.size() * px * 1.28 > r.size.y or lines.any(func(q): return f.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x)):
		px -= 1
		lines = folded(s, f, px, r.size.x)
	for i in lines.size():
		var w := f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(f, r.get_center() + Vector2(-w / 2, (i - (lines.size() - 1) / 2.0) * px * 1.28 + px * 0.35), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

static func paint(ci: CanvasItem, p: Dictionary, r: Rect2) -> void:
	var c := r.get_center()
	match p.show:
		"dots": things(ci, int(p.n), p.how, p.pic, r)
		"groups":
			for i in 2: things(ci, int(p.n[i]), "line", p.pics[i], Rect2(r.position + Vector2(0, i * r.size.y / 2 + 4), Vector2(r.size.x, r.size.y / 2 - 8)))
		"frame":
			var top := maxi(int(p.a), int(p.a) + int(p.b))
			var frames := 1 if top <= 10 else 2
			var g := minf(r.size.x / (5 * frames + 1.5 * (frames - 1)), r.size.y / 2.1)
			for f in frames:
				var o := c + Vector2((f - (frames - 1) / 2.0) * g * 5.6 - g * 2.5, -g)
				for i in 10:
					var n := f * 10 + i
					var q := o + Vector2(i % 5 + 0.5, i / 5 + 0.5) * g
					ci.draw_rect(Rect2(q - Vector2(g, g) / 2, Vector2(g, g)), Art.INK, false, 3)
					if n < top: ci.draw_circle(q, g * 0.36, Color("e07a2f") if n < int(p.a) else Color("3f74a3"), true, -1, true)
					if int(p.b) < 0 and n < top and n >= top + int(p.b):
						for k in [-1, 1]: ci.draw_line(q - Vector2(g * 0.4, g * 0.4 * k), q + Vector2(g * 0.4, g * 0.4 * k), Art.INK, 7, true)
		"lengths", "ruler2":
			var n: int = p.n.size()
			var ruled: bool = p.show == "ruler2"
			var px := (r.size.x - 90) / 12.0
			var h := r.size.y / n
			for i in n:
				var y := r.position.y + h * (i + (0.52 if ruled else 0.86))
				Art.text(ci, "ABC"[i], Vector2(r.position.x + 26, y - h * 0.2), 40, Color("7a3e5d"))
				Gauge.lying(ci, p.pics[i], r.position.x + 74, y, px * int(p.n[i]), h * (0.46 if ruled else 0.72))
				if ruled: Gauge.ruler(ci, r.position.x + 74, y + 2, px, 12, minf(62, h * 0.4))
		"ruler":
			var px := (r.size.x - 40) / 12.6
			Gauge.lying(ci, p.pic, r.position.x + 24, c.y - 4, px * int(p.n), r.size.y * 0.42)
			Gauge.ruler(ci, r.position.x + 24, c.y, px, 12, minf(88, r.size.y * 0.42))
		"tiles":
			var g := minf((r.size.x - 20) / int(p.n), r.size.y * 0.42)
			var x := c.x - g * int(p.n) / 2
			Gauge.lying(ci, p.pic, x, c.y - 6, g * int(p.n), r.size.y * 0.44)
			for i in int(p.n): block(ci, Rect2(x + i * g + 1, c.y + 4, g - 2, g - 2), 1, 1, Color("57a69a") if i % 2 == 0 else Color("e9b23b"))
		"mix":
			var s := spots(p.pics.size(), "array", r)
			var z: float = s.pop_back()
			for i in s.size(): pic(ci, p.pics[i], s[i], z)
		"place":
			var b := r.size.y * 0.42
			var o := c + Vector2(0, r.size.y * (0.2 if p.how == "above" else -0.2 if p.how == "below" else 0.08))
			var at: Vector2 = {"above": o - Vector2(0, b * 1.02), "below": o + Vector2(0, b * 1.02), "beside": o + Vector2(b * 1.25, 0), "in": o - Vector2(0, b * 0.06), "front": o + Vector2(b * 0.3, b * 0.36), "behind": o + Vector2(b * 0.42, -b * 0.46)}[p.how]
			if p.how == "behind": pic(ci, p.pic, at, b * 0.95)
			var box := Rect2(o - Vector2(b, b) / 2, Vector2(b, b))
			ci.draw_rect(box, Color("a8713f"))
			if p.how == "in":
				ci.draw_rect(box.grow(-b * 0.09), Color("5f3f2c"))
				pic(ci, p.pic, at, b * 0.76)
				ci.draw_rect(Rect2(box.position + Vector2(0, b * 0.72), Vector2(b, b * 0.28)), Color("b98147"))
			else: ci.draw_line(box.position + Vector2(0, b * 0.3), box.position + Vector2(b, b * 0.3), Color("7a4e2c"), 6)
			ci.draw_rect(box, Art.INK, false, 4)
			if not p.how in ["behind", "in"]: pic(ci, p.pic, at, b * 0.9)
		"shape": ShapeKit.draw(ci, p.k, c, r.size.y * 0.42, 0.0, "", float(p.get("turn", 0)))
		"model": model(ci, p, c, r.size.y * (0.46 if p.food == "circle" else 0.3))
		"clock": Art.clock(ci, c, minf(r.size.y * 0.47, 170), int(p.v), true, false)
		"blocks":
			var u := minf(r.size.y / 10.5, r.size.x / (int(p.h) * 10.8 + int(p.t) * 1.9 + 9.0))
			var wide: float = int(p.h) * u * 10.8 + int(p.t) * u * 1.9 + ceili(int(p.o) / 5.0) * u * 2.0
			var x := c.x - wide / 2
			var y := c.y - u * 5
			for i in int(p.h):
				block(ci, Rect2(x, y, u * 10, u * 10), 10, 10, Color("8fbf7a"))
				x += u * 10.8
			for i in int(p.t):
				block(ci, Rect2(x, y, u * 1.3, u * 10), 1, 10, Color("e9b23b"))
				x += u * 1.9
			for i in int(p.o): block(ci, Rect2(x + (i / 5) * u * 2.0, y + (i % 5) * u * 2.05, u * 1.5, u * 1.5), 1, 1, Color("c4472d"))
		"graph":
			var n: int = p.vals.size()
			match p.how:
				"tally", "picture":
					var h := r.size.y / n
					for i in n:
						var y := r.position.y + h * (i + 0.5)
						ci.draw_line(Vector2(r.position.x, y + h / 2), Vector2(r.end.x, y + h / 2), Color(Art.INK, 0.2), 2)
						ci.draw_string(Art.read, Vector2(r.position.x + 8, y + 12), p.names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Art.INK)
						var x := r.position.x + 170
						var g := minf(h * 0.8, (r.size.x - 180) / 10.0)
						for k in int(p.vals[i]):
							if p.how == "picture": ci.draw_circle(Vector2(x + (k + 0.5) * g, y), g * 0.38, Color(HUE[i % 4]), true, -1, true)
							elif k % 5 == 4: ci.draw_line(Vector2(x + (k / 5) * 116 - 8, y + h * 0.28), Vector2(x + (k / 5) * 116 + 72, y - h * 0.28), Color("c4472d"), 6, true)
							else: ci.draw_line(Vector2(x + (k / 5) * 116 + (k % 5) * 18, y - h * 0.32), Vector2(x + (k / 5) * 116 + (k % 5) * 18, y + h * 0.32), Art.INK, 6, true)
				"bar":
					var base := r.end.y - 36
					var u := (r.size.y - 50) / 10.0
					for k in 11:
						ci.draw_line(Vector2(r.position.x + 44, base - k * u), Vector2(r.end.x, base - k * u), Color(Art.INK, 0.5 if k == 0 else 0.16), 2)
						if k % 2 == 0: Art.text(ci, str(k), Vector2(r.position.x + 20, base - k * u), 20, Art.INK)
					var g := (r.size.x - 60) / n
					for i in n:
						ci.draw_rect(Rect2(r.position.x + 52 + g * (i + 0.18), base - u * int(p.vals[i]), g * 0.64, u * int(p.vals[i])), Color(HUE[i % 4]))
						Art.text(ci, p.names[i], Vector2(r.position.x + 52 + g * (i + 0.5), base + 20), 24, Art.INK)
				"line":
					var base := r.end.y - 48
					var g := r.size.x / (n + 0.4)
					ci.draw_line(Vector2(r.position.x, base), Vector2(r.end.x, base), Art.INK, 4)
					for i in n:
						var x := r.position.x + g * (i + 0.7)
						ci.draw_line(Vector2(x, base - 9), Vector2(x, base + 9), Art.INK, 4)
						Art.text(ci, p.names[i], Vector2(x, base + 28), 30, Art.INK)
						for k in int(p.vals[i]): Art.text(ci, "X", Vector2(x, base - 32 - k * minf(44, (r.size.y - 70) / 4.0)), 36, Color("c4472d"))
		"array", "grid":
			var g := minf(r.size.y / int(p.a), r.size.x / int(p.b)) * 0.94
			for y in int(p.a): for x in int(p.b):
				var q := c + Vector2(x + 0.5 - int(p.b) / 2.0, y + 0.5 - int(p.a) / 2.0) * g
				if p.show == "grid": ci.draw_rect(Rect2(q - Vector2(g, g) / 2, Vector2(g, g)), Art.INK, false, 3)
				else: ci.draw_circle(q, g * 0.36, Color("3f74a3"), true, -1, true)
			if p.show == "grid": ci.draw_rect(Rect2(c - Vector2(int(p.b), int(p.a)) * g / 2, Vector2(int(p.b), int(p.a)) * g), Art.INK, false, 6)
		"pairs":
			var g := minf(r.size.x / ceili(int(p.n) / 2.0), r.size.y / 2.2)
			for i in int(p.n): ci.draw_circle(c + Vector2((i / 2 - (ceili(int(p.n) / 2.0) - 1) / 2.0) * g, (i % 2 - 0.5) * g), g * 0.36, Color("e07a2f"), true, -1, true)
		"line":
			var y := c.y + 26
			var g := (r.size.x - 70) / 10.0
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Art.INK, 5)
			for i in 11:
				var x := r.position.x + 35 + i * g
				ci.draw_line(Vector2(x, y - 14), Vector2(x, y + 14), Art.INK, 4)
				# Only the ends and one mark are named, so that the rest has to be worked out
				if i in [0, 1, 10]: Art.text(ci, str(int(p.lo) + i * int(p.step)), Vector2(x, y + 42), 32, Art.INK)
			var at := r.position.x + 35 + int(p.at) * g
			ci.draw_line(Vector2(at, y - 96), Vector2(at, y - 40), Color("c4472d"), 11)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(at - 22, y - 48), Vector2(at + 22, y - 48), Vector2(at, y - 18)]), Color("c4472d"))
		"coins":
			var g := r.size.x / maxf(5.0, p.c.size())
			for i in p.c.size():
				var tx := Art.pic({25: "k_quarter", 10: "k_dime", 5: "k_nickel", 1: "k_penny"}[int(p.c[i])])
				var z: float = minf(g * 0.92, r.size.y * 0.8) * {25: 1.0, 10: 0.74, 5: 0.87, 1: 0.78}[int(p.c[i])]
				ci.draw_texture_rect(tx, Rect2(c + Vector2((i - (p.c.size() - 1) / 2.0) * g, 0) - Vector2(z, z) / 2, Vector2(z, z)), false)
		"parts": parts(ci, p.what, r)
		"text": words(ci, p.t, r.grow(-10), 42, Art.INK)

## The pieces of "put these together", lying apart in a row.
const PIECES := {
	"two squares side by side": "sq sq", "two halves of a circle": "half half", "two triangles that are halves of a square": "tri tri2", "four small squares, two and two": "sq sq sq sq", "three squares in a row": "sq sq sq",
	"six triangles around one point": "even even even even even even", "four small triangles that make a big one": "even even even even", "two short rectangles, end to end": "rect rect", "four quarter circles": "quarter quarter quarter quarter",
	"two trapezoids, long sides together": "trap trap", "two triangles that are halves of a rectangle": "long long2", "a square and a rectangle, side by side": "sq rect", "two half circles, flat sides together": "half half2",
	"three triangles, side by side": "even even2 even", "eight cubes, two and two and two": "*cube *cube *cube *cube *cube *cube *cube *cube", "two cubes, side by side": "*cube *cube", "two short cylinders, one on top of the other": "*cylinder *cylinder", "two triangles that share a side": "even even2"}
static func parts(ci: CanvasItem, what: String, r: Rect2) -> void:
	var list: PackedStringArray = PIECES[what].split(" ")
	var g := minf(r.size.x / list.size(), 230)
	var k := minf(g * 0.4, r.size.y * 0.4)
	for i in list.size():
		var c := r.get_center() + Vector2((i - (list.size() - 1) / 2.0) * g, 0)
		var n := list[i]
		if n.begins_with("*"):
			ShapeKit.draw(ci, n.substr(1), c, k)
			continue
		var p := PackedVector2Array()
		match n.trim_suffix("2"):
			"sq": p = PackedVector2Array([Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)])
			"rect": p = PackedVector2Array([Vector2(-1, -0.6), Vector2(1, -0.6), Vector2(1, 0.6), Vector2(-1, 0.6)])
			"tri": p = PackedVector2Array([Vector2(-0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)])
			"long": p = PackedVector2Array([Vector2(-1, -0.6), Vector2(1, 0.6), Vector2(-1, 0.6)])
			"even": p = PackedVector2Array([Vector2(0, -0.866), Vector2(1, 0.866), Vector2(-1, 0.866)])
			"trap": p = PackedVector2Array([Vector2(-0.5, -0.43), Vector2(0.5, -0.43), Vector2(1, 0.43), Vector2(-1, 0.43)])
			"half": for j in 25: p.append(Vector2.from_angle(PI * j / 24 + PI) + Vector2(0, 0.42))
			"quarter":
				p.append(Vector2(-0.6, 0.6))
				for j in 13: p.append(Vector2.from_angle(PI / 2 * j / 12 - PI / 2) * 1.2 + Vector2(-0.6, 0.6))
		var turn := PI if n.ends_with("2") else 0.0
		for j in p.size(): p[j] = c + p[j].rotated(turn) * k
		Geo.cut(ci, p, Color(HUE[i % 4]), 4)
