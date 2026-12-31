extends Control
## The arcade: a row of paper cabinets, each with its best score and whose it is.
const Fam := preload("res://scripts/Fam.gd")
const Bounce := preload("res://scripts/Bounce.gd")
const App := preload("res://scripts/App.gd")
## what it opens, the name on two lines, colors, and the picture on its screen
const GAMES := [["maze", ["Munch", "Maze"], "3f7a45", "ar_maze"], ["blocky", ["Blocky", "Blaster"], "c08a52", "ar_blocky"], ["bounce", ["Moon", "Bounce"], "3b3f7d", "ar_bounce"], ["snow", ["Snowball", "Fight"], "6fb0cf", "ar_snow"], ["big", ["Big", "Number"], "d9692a", "ar_big"], ["pocket", ["Pocket", "Science"], "6b3d22", "ar_pocket"], ["alchemy", ["Alchemist", "Apprentice"], "5a4a78", "ar_alchemy"]]
## The sign of each cabinet, its letters, and the shelf with the controls
const LOOKS := {maze = ["f3e2bd", "2f6136", "28542f"], blocky = ["f0d3a0", "7a4a22", "8a5a30"], bounce = ["f6ecc8", "3b3f7d", "2a2d5e"], snow = ["f7fbfd", "3a7fa3", "4a8fb0"], big = ["fbf3e0", "b0476a", "a84a18"], pocket = ["1f7a55", "fbf3e0", "4a2815"], alchemy = ["efe2c4", "5a3a7d", "3d3158"]}
var main
var app
var t := 0.0
var tops := {}
var row: Array = []       # the cabinets that are here

func _ready() -> void:
	row = GAMES.filter(func(g): return not App.GUESTS.has(g[0]) or not App.guest(g[0]).is_empty())
	for g in row: tops[g[0]] = top(g[0])
	Sound.tune("candy")
	Sound.say(["ar_hi"])
	resized.connect(build)
	build()

## What one player reached in a game: [number to compare, words], or nothing yet.
static func score(what: String, id: int) -> Array:
	var c := Save.file_of(id)
	match what:
		"maze":
			var n := maxi(c.get_value("maze", "best", 0), c.get_value("maze", "best_hard", 0))
			if n > 0: return [n, Bounce.commas(n)]
		"bounce":
			var list: Array = [c.get_value("bounce", "jumps", 0), c.get_value("bounce", "jumps_hard", 0)].filter(func(q): return q > 0)
			if list.size(): return [100000 - int(list.min()), "%d jumps" % list.min()]
			var h: float = c.get_value("bounce", "best", 0.0)
			var b: Object = Bounce.new()
			var s: String = b.say_height(b.real(h * Bounce.LEG))
			b.free()
			if h > 0.02: return [h, s]
		"snow":
			var n: int = c.get_value("snow", "round", 0)
			if n > 0: return [n, "Round %d" % n]
		"big":
			# The fewest blocks to 999,999,999 wins. Whoever has not been there yet shows how far they came
			var few: int = c.get_value("mega", "fewest", 0)
			if few > 0: return [2000000000 - few, "%d blocks" % few]
			var n: int = c.get_value("mega", "best", 1)
			if n > 1: return [n, Bounce.commas(n)]
		"blocky":
			var path := Save.folder(id) + "blocky.json"
			var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
			if d is Dictionary and d.get("best") is Array:
				var n := 0
				for q in d.best: if q is float or q is int: n = maxi(n, int(q))
				if n > 0: return [n, Bounce.commas(n)]
		"pocket":
			# Tables cleared count first, then the best shot
			var f := ConfigFile.new()
			if f.load(PocketPaper.folder_of(Save, id) + "settings.cfg") == OK:
				var n: int = f.get_value("best", "tables", 0)
				var shot: int = f.get_value("best", "shot", 0)
				if n > 0: return [n * 10000000 + shot, "%d table%s" % [n, "" if n == 1 else "s"]]
				if shot > 0: return [shot, "Shot %s" % Bounce.commas(shot)]
		"alchemy":
			# Bound essences count first, then the furthest night
			var path: String = Save.folder(id) + "alchemy/grimoire.json"
			var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
			if d is Dictionary:
				var bound: int = d.bound_essences.size() if d.get("bound_essences") is Array else 0
				var night := int(d.get("furthest_night", 1))
				if bound > 0: return [bound * 100 + night, "%d essence%s" % [bound, "" if bound == 1 else "s"]]
				if night > 1: return [night, "Night %d" % night]
	return []

## The best one of the family.
static func top(what: String) -> Dictionary:
	var out := {}
	for id in Save.players():
		var s := score(what, id)
		if s.size() and (out.is_empty() or s[0] > out.n): out = {id = id, n = s[0], s = s[1]}
	return out

func go(what: String) -> void:
	Sound.hush()
	app.arcade_game(what)

func fit(s: String, w: float, sz: int) -> int:
	while sz > 14 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

## Two floors: the longer row stands upstairs. A cabinet can be wide this way, however many games there are.
func floors() -> Array:
	var up := ceili(row.size() / 2.0)
	return [row.slice(0, up), row.slice(up)]
var deck := 0.0           # where the floor of the balcony is

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(28, 22, 88, 88), "home", "", Color("c4472d"), func(): main.open("menu")))
	add_child(Reader.button(Rect2(132, 22, 88, 88)))
	var two := floors()
	var gap := 26.0
	var w := minf(370, (size.x - 72 - gap * (two[0].size() - 1)) / two[0].size())
	var h := minf((size.y - 158 - 64 - 22) / 2, w * 1.02)
	var spare := (size.y - 158 - 64 - 22 - h * 2) / 3
	for f in 2:
		var y := 158 + spare + f * (h + 64 + spare)
		if f == 0: deck = y + h
		for i in two[f].size():
			var g: Array = two[f][i]
			var x: float = size.x / 2 - (w * two[f].size() + gap * (two[f].size() - 1)) / 2 + i * (w + gap)
			var b := Btn.make(Rect2(x, y, w, h), "", "", Color(g[2]), go.bind(g[0]))
			b.set_meta("read", g[1][0] + " " + g[1][1])
			b.draw_more = cabinet.bind(g, w, h)
			add_child(b)
	queue_redraw()

func cabinet(q: Btn, c: Vector2, g: Array, w: float, h: float) -> void:
	var dip := c.y - (h - 7) / 2
	var look: Array = LOOKS[g[0]]
	var move := 0.0 if Art.calm() else t
	q.draw_set_transform(Vector2(0, dip))
	body(q, g[0], w, h, move)
	# The sign, in one line
	var sign_ := Rect2(12, 9, w - 24, maxf(44, h * 0.18))
	Art.panel(q, sign_, Color(look[0]), 0, 0, false)
	var words: String = g[1][0] + " " + g[1][1]
	var px := fit(words, w - 52, 36)
	var ww := Art.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	q.draw_string(Art.font, sign_.get_center() + Vector2(-ww / 2, px * 0.33), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(look[1]))
	# The screen
	var low := maxf(62, h * 0.24)
	var s := Rect2(20, sign_.end.y + 13, w - 40, h - sign_.end.y - 13 - low - 26)
	q.draw_rect(s.grow(6), Color("1f2333"))
	var tx := Fam.pic("res://art/%s.jpg" % g[3])
	var z := maxf(s.size.x / tx.get_width(), s.size.y / tx.get_height())
	var part := s.size / z
	q.draw_texture_rect_region(tx, s, Rect2((Vector2(tx.get_size()) - part) / 2, part))
	q.draw_colored_polygon(PackedVector2Array([s.position, s.position + Vector2(s.size.x * 0.3, 0), s.position + Vector2(s.size.x * 0.14, s.size.y), s.position + Vector2(0, s.size.y)]), Color(1, 1, 1, 0.09))
	frame(q, g[0], s, move)
	# The shelf with the controls on the left, and on the right who is the best
	var cw := w * 0.45
	var y := h - 14 - low / 2
	q.draw_set_transform(Vector2(6, dip))
	q.draw_colored_polygon(PackedVector2Array([Vector2(8, y - 27), Vector2(cw - 6, y - 27), Vector2(cw, y + 27), Vector2(2, y + 27)]), Color(look[2]))
	controls(q, g[0], cw, y, move)
	q.draw_set_transform(Vector2(0, dip))
	topper(q, g[0], w, move)
	var r := Rect2(cw + 14, y - low / 2 + 2, w - cw - 26, low - 4)
	Art.panel(q, r, Art.CREAM, 0, 0, false)
	var top: Dictionary = tops[g[0]]
	if top.is_empty():
		Art.text(q, "No score yet", r.get_center(), fit("No score yet", r.size.x - 20, 24), Color("8d867b"))
		q.draw_set_transform(Vector2.ZERO)
		return
	var name: String = Save.people.get_value(str(top.id), "name", "")
	if name == "": name = "Player %d" % top.id
	var x := r.position.x + 68 + (r.size.x - 80) / 2
	Art.text(q, name, Vector2(x, r.position.y + r.size.y * 0.29), fit(name, r.size.x - 84, 22), Art.INK)
	var sz := fit(top.s, r.size.x - 84, 28)
	var sw := Art.font.get_string_size(top.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	q.draw_string(Art.font, Vector2(x - sw / 2, r.position.y + r.size.y * 0.68 + sz * 0.33), top.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("c4472d"))
	# The face moves the drawing place itself, so it comes last
	q.draw_set_transform(Vector2.ZERO)
	Art.number(q, Save.face(top.id), Vector2(r.position.x + 32, r.end.y - 8 + dip), minf(42, r.size.y * 0.72))

const DARK := Color(0.13, 0.09, 0.12, 0.28)
func blob(q: Btn, p: Vector2, r: float, c: Color, n := 9, lift := true) -> void:
	if lift: q.draw_colored_polygon(Art.snipped(p + Vector2(1, 3), r, n), DARK)
	q.draw_colored_polygon(Art.snipped(p, r, n), c)

func star(q: Btn, p: Vector2, r: float, c: Color) -> void: q.draw_colored_polygon(Btn.star(p, r), c)

func pool_ball(q: Btn, p: Vector2, r: float, n: int) -> void:
	var c := Color(["f7f3ea", "e9b23b", "2f5d8a", "c4472d", "6a4a86", "d9692a", "4e7f4b", "7a2f2a", "1f1d22", "e9b23b"][n])
	blob(q, p, r, Color("f7f3ea") if n > 8 else c, 18)
	if n > 8: q.draw_rect(Rect2(p - Vector2(r * 0.92, r * 0.45), Vector2(r * 1.84, r * 0.9)), c)
	if n == 0: return
	q.draw_circle(p, r * 0.5, Color("f7f3ea"), true, -1, true)
	var s := int(r * 0.85)
	var w := Art.font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	q.draw_string(Art.font, p + Vector2(-w / 2, s * 0.35), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, s, Art.INK)

## What the cabinet is made of.
func body(q: Btn, what: String, w: float, h: float, m: float) -> void:
	match what:
		"alchemy":
			# The stones of the tower, with a window that glows
			for y in 11: for x in 2:
				var p := Vector2((2 if x == 0 else w - 24) + (y % 2) * (4 if x == 0 else -4), 12 + y * (h - 34) / 11)
				q.draw_rect(Rect2(p, Vector2(22, (h - 34) / 11 - 4)), Color(["6d5c8e", "655485", "766598"][(x + y) % 3]))
		"maze":
			# A trimmed hedge, leaves all around
			for side in 2: for i in 13:
				var p := Vector2(3 if side == 0 else w - 3, 18 + i * (h - 44) / 12.0)
				blob(q, p + Vector2(sin(i * 2.1) * 3, 0), 11 + (i % 3) * 2, Color(["4e8f50", "3f7a45", "5f9f57"][(i + side) % 3]), 8)
		"blocky":
			# Planks with nails
			for i in range(1, 7): q.draw_line(Vector2(5, i * h / 7), Vector2(w - 5, i * h / 7 + (i % 2) * 2), Color(0.35, 0.2, 0.08, 0.45), 3)
			for i in 7: for x in [9, w - 9]: q.draw_circle(Vector2(x, (i + 0.5) * h / 7), 3, Color(0.3, 0.17, 0.08, 0.7), true, -1, true)
		"bounce":
			# Fins of a rocket, and the night
			for k in [-1, 1]:
				var x: float = 0.0 if k < 0 else w
				var fin := PackedVector2Array([Vector2(x - k * 6, h * 0.62), Vector2(x + k * 9, h * 0.8), Vector2(x + k * 9, h - 2), Vector2(x - k * 6, h - 22)])
				q.draw_colored_polygon(fin, Color("c4472d"))
			for i in 16:
				var p := Vector2(8 + fmod(i * 67.0, w - 16), 10 + fmod(i * 101.0, h - 30))
				star(q, p, 3.5 + 1.5 * sin(m * 2 + i), Color("fff3c4"))
		"snow":
			# Snowflakes fall down the sides
			for i in 12:
				var p := Vector2((7 if i % 2 else w - 7) + sin(m + i) * 3, fmod(i * 53.0 + m * 18, h - 24) + 8)
				for a in 3: q.draw_line(p - Vector2.from_angle(a * PI / 3 + m * 0.4) * 5, p + Vector2.from_angle(a * PI / 3 + m * 0.4) * 5, Color.WHITE, 2, true)
		"big":
			# Numbers climb up both sides
			for i in 14:
				var y := h - 26 - fmod(i * 46.0 + m * 14, h - 40)
				var s := str((i * 7 + 2) % 10)
				q.draw_string(Art.font, Vector2(1 if i % 2 else w - 14, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(["ffd77a", "fbf3e0", "f6b48a"][i % 3], 0.9))
		"pocket":
			# The rail of a pool table, with its diamonds
			q.draw_rect(Rect2(7, 9, w - 14, h - 26), Color("8a5230"), false, 3)
			for i in 9: for x in [5.0, w - 5.0]:
				var p := Vector2(x, 24 + i * (h - 60) / 8)
				q.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(4, 0), p + Vector2(0, 6), p + Vector2(-4, 0)]), Color("f3e2bd"))

## A potion bottle with something bubbling in it.
func flask(q: Btn, foot: Vector2, k: float, c: Color, m: float) -> void:
	var p := foot - Vector2(0, 15) * k
	blob(q, p, 16 * k, Color("dfeaf0"), 14)
	q.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -12) * k, p + Vector2(5, -12) * k, p + Vector2(5, -28) * k, p + Vector2(-5, -28) * k]), Color("dfeaf0"))
	q.draw_rect(Rect2(p + Vector2(-6, -34) * k, Vector2(12, 8) * k), Color("9a6a3c"))
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(p + Vector2(cos(a), sin(a)) * 13 * k)
	pts.append(p + Vector2(-13, -2 + sin(m * 2) * 1.5) * k)
	pts.append(p + Vector2(13, -2 - sin(m * 2) * 1.5) * k)
	q.draw_colored_polygon(pts, c)
	for i in 3:
		var f := fmod(m * 0.6 + i * 0.37, 1.0)
		q.draw_circle(p + Vector2(sin(i * 2.4 + m) * 6, 8 - f * 16) * k, (1.4 + i * 0.5) * k, Color(1, 1, 1, 0.55), true, -1, true)
	q.draw_circle(p + Vector2(-6, -6) * k, 2.6 * k, Color(1, 1, 1, 0.8), true, -1, true)

## Around the screen.
func frame(q: Btn, what: String, s: Rect2, m: float) -> void:
	var o := s.grow(5)
	match what:
		"alchemy": for i in 7:
			var a := Vector2(o.position.x + 8 + i * (o.size.x - 16) / 6, o.position.y)
			if i == 3:
				q.draw_circle(a, 9, Color("ffe9a8"), true, -1, true)
				q.draw_circle(a + Vector2(5, -2), 8, Color("1f2333"), true, -1, true)
			else: star(q, a, 6 if int(m * 2) % 7 == i else 4, Color("ffe9a8"))
		"maze": for i in 9:
			# A trail of cookie crumbs that somebody eats
			var on := i != int(m * 3) % 9
			if on: blob(q, Vector2(o.position.x + 6 + i * (o.size.x - 12) / 8, o.position.y), 4.5, Color("d8a25a"), 7, false)
		"blocky": for i in 8: q.draw_rect(Rect2(o.position.x + i * o.size.x / 8 + 1, o.position.y - 5, o.size.x / 8 - 2, 9), Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a"][(i + int(m * 1.5)) % 4]))
		"bounce": for i in 7: star(q, Vector2(o.position.x + 8 + i * (o.size.x - 16) / 6, o.position.y), 7 if int(m * 3) % 7 == i else 5, Color("ffe08a"))
		"snow": for i in 9:
			var x := o.position.x + (i + 0.5) * o.size.x / 9
			q.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, o.position.y - 4), Vector2(x + 8, o.position.y - 4), Vector2(x, o.position.y + 10 + (i * 5) % 11)]), Color("eef7fb"))
		"big":
			# One more nine lights up each time
			var on := int(m * 2.5) % 11
			for i in 9: q.draw_string(Art.font, Vector2(o.position.x + 4 + i * (o.size.x - 14) / 8.6, o.position.y + 6), "9", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe08a") if i < on or Art.calm() else Color("7d3512"))
		"pocket":
			for p in [o.position, Vector2(o.end.x, o.position.y), o.end, Vector2(o.position.x, o.end.y)]:
				q.draw_circle(p, 11, Color("8a5230"), true, -1, true)
				q.draw_circle(p, 8, Color("0f0c0c"), true, -1, true)

func controls(q: Btn, what: String, w: float, y: float, m: float) -> void:
	var tilt := sin(m * 2.2 + w) * 9
	match what:
		"alchemy":
			for i in 3: flask(q, Vector2(w * (0.22 + i * 0.28), y + 20 - (3 if int(m * 1.4) % 3 == i else 0)), 0.95, Color(["d9562d", "3f86c0", "5a9f4c"][i]), m + i)
		"maze":
			stick(q, Vector2(w * 0.3, y), tilt, Color("e9b23b"))
			for i in 2:
				var p := Vector2(w * (0.6 + i * 0.2), y + 2)
				blob(q, p, 13, Color("d8a25a"))
				for k in 4: q.draw_circle(p + Vector2.from_angle(k * 1.7 + i) * 6.5, 2, Color("5b3417"), true, -1, true)
		"blocky":
			for i in 4:
				var p := Vector2(w * (0.17 + i * 0.22), y + (3 if int(m * 2) % 4 == i else 0))
				q.draw_rect(Rect2(p + Vector2(-13, -9), Vector2(26, 26)), DARK)
				q.draw_rect(Rect2(p - Vector2(13, 13), Vector2(26, 26)), Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a"][i]))
				q.draw_rect(Rect2(p - Vector2(13, 13), Vector2(26, 7)), Color(1, 1, 1, 0.22))
		"bounce":
			# One big button to bounce on, and a spring
			var k := absf(sin(m * 2.6)) * 5
			for i in 4: q.draw_line(Vector2(w * 0.5 - 15, y + 16 - i * (4 + k * 0.6)), Vector2(w * 0.5 + 15, y + 13 - i * (4 + k * 0.6)), Color("cfd6e6"), 3, true)
			blob(q, Vector2(w * 0.5, y - 5 - k * 2), 16, Color("c4472d"), 14)
			for x in [0.2, 0.8]: q.draw_colored_polygon(PackedVector2Array([Vector2(w * x + (-13 if x < 0.5 else 13), y), Vector2(w * x + (7 if x < 0.5 else -7), y - 11), Vector2(w * x + (7 if x < 0.5 else -7), y + 11)]), Color("ffe08a"))
		"snow":
			for i in 3: blob(q, Vector2(w * (0.52 + i * 0.16), y + 8), 12, Color.WHITE)
			for i in 2: blob(q, Vector2(w * (0.6 + i * 0.16), y - 9), 12, Color.WHITE)
			# A mitten ready to throw
			var p := Vector2(w * 0.25, y - tilt * 0.4)
			blob(q, p, 15, Color("c4472d"), 14)
			blob(q, p + Vector2(14, 4), 7, Color("c4472d"), 10, false)
			q.draw_rect(Rect2(p + Vector2(-12, 12), Vector2(23, 9)), Art.CREAM)
		"big":
			for i in 2:
				var p := Vector2(w * (0.3 + i * 0.4), y)
				var press := 3.0 if int(m * 1.2) % 2 == i else 0.0
				q.draw_rect(Rect2(p + Vector2(-20, -13), Vector2(40, 32)), DARK)
				q.draw_rect(Rect2(p + Vector2(-20, -17 + press), Vector2(40, 32)), Color(["2f5d8a", "b0476a"][i]))
				var s: String = ["+", "\u00d7"][i]
				var ww := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
				q.draw_string(Art.font, p + Vector2(-ww / 2, 11 + press), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Art.CREAM)
		"pocket":
			# Lining up a shot
			var pull := absf(sin(m * 1.3)) * 12
			q.draw_rect(Rect2(8, y - 19, w - 16, 38), Color("1f7a55"))
			var tip := Vector2(w * 0.5 - pull, y + 1)
			q.draw_line(Vector2(14 - 2, y + 5), tip, Color("5b2c16"), 6, true)
			q.draw_line(Vector2(w * 0.22, y + 3.5), tip, Color("e6c48f"), 5, true)
			q.draw_circle(tip, 3, Color("5a92c4"), true, -1, true)
			pool_ball(q, Vector2(w * 0.6, y), 11, 0)
			pool_ball(q, Vector2(w * 0.83, y - 1), 11, 8)

func stick(q: Btn, p: Vector2, tilt: float, c: Color) -> void:
	q.draw_line(p + Vector2(0, 8), p + Vector2(tilt, -22), Color("d8cfbd"), 8, true)
	q.draw_circle(p + Vector2(tilt, -26), 13, c, true, -1, true)

## Something from the game stands on the roof.
func topper(q: Btn, what: String, w: float, m: float) -> void:
	var c := Vector2(w / 2, 6)
	match what:
		"alchemy":
			# A cone roof, and a big flask that steams in front of it
			q.draw_colored_polygon(PackedVector2Array([Vector2(-4, 14), Vector2(w * 0.5, -50), Vector2(w + 4, 14)]), Color("a8456b"))
			for i in 3: q.draw_line(Vector2(w * (0.13 + i * 0.12), 0 - i * 14), Vector2(w * (0.87 - i * 0.12), 0 - i * 14), Color(0, 0, 0, 0.16), 3)
			for i in 4:
				var f := fmod(m * 0.35 + i * 0.25, 1.0)
				q.draw_circle(Vector2(w / 2 + sin(m + i * 2) * 8, -44 - f * 34), 4 + f * 7, Color(0.75, 0.95, 0.8, 0.5 * (1 - f)), true, -1, true)
			flask(q, Vector2(w / 2, 12), 1.35, Color("6fbf73"), m)
		"maze":
			for i in 9: blob(q, Vector2(8 + i * (w - 16) / 8, 3 - (i % 2) * 5), 12 + (i % 3) * 2, Color(["4e8f50", "5f9f57", "3f7a45"][i % 3]), 8)
			# A monster looks over the hedge for the cookie
			var up := 6 + sin(m * 1.7) * 7
			var p := Vector2(w * 0.32, -10 - up)
			blob(q, p, 19, Color("7a4f9c"), 12)
			for k in [-1, 1]:
				q.draw_circle(p + Vector2(k * 7, -3), 6, Color.WHITE, true, -1, true)
				q.draw_circle(p + Vector2(k * 7 + 2, -2), 3, Art.INK, true, -1, true)
			for i in 5: blob(q, Vector2(w * 0.14 + i * 17, -2), 12, Color(["5f9f57", "4e8f50"][i % 2]), 8, false)
			var k2 := Vector2(w * 0.72, -13)
			blob(q, k2, 21, Color("d8a25a"), 13)
			for i in 6: q.draw_circle(k2 + Vector2.from_angle(i * 2.4) * (5 + i * 2), 3, Color("5b3417"), true, -1, true)
		"blocky":
			# Pieces on the roof, and one that is just landing
			var u := 21.0
			var set_ := [[0, 0, 0], [1, 0, 0], [2, 0, 0], [1, 1, 0], [4, 0, 1], [5, 0, 1], [5, 1, 1], [6, 0, 2], [7, 0, 2]]
			for b in set_: cube(q, Vector2(w / 2 - 4 * u + b[0] * u, 4 - (b[1] + 1) * u), u, b[2])
			var drop := fmod(m * 0.5, 1.6)
			var y := lerpf(-3.6, -2.0, clampf(drop * 1.4, 0, 1)) * u + 4
			for i in 2: cube(q, Vector2(w / 2 - 4 * u + (6 + i) * u, y), u, 3)
		"bounce":
			var p := c + Vector2(0, -20)
			blob(q, p, 34, Color("f1e4b4"), 22)
			for z in [[-12, -9, 7], [9, 4, 9], [-6, 13, 5], [15, -14, 4]]: q.draw_circle(p + Vector2(z[0], z[1]), z[2], Color("d9c78e"), true, -1, true)
			# A little rocket flies around it
			var a := m * 0.9
			var o := p + Vector2(cos(a) * 58, sin(a) * 17)
			if sin(a) > -0.35:
				var d := Vector2(-sin(a), cos(a) * 0.3).normalized()
				var n := d.orthogonal()
				q.draw_colored_polygon(PackedVector2Array([o + d * 15, o + n * 7, o - d * 10 + n * 7, o - d * 10 - n * 7, o - n * 7]), Art.CREAM)
				q.draw_colored_polygon(PackedVector2Array([o + d * 15, o + d * 4 + n * 6, o + d * 4 - n * 6]), Color("c4472d"))
				q.draw_colored_polygon(PackedVector2Array([o - d * 10 + n * 5, o - d * (20 + sin(m * 20) * 3), o - d * 10 - n * 5]), Color("e9b23b"))
		"snow":
			# A thick cap of snow with a snowman
			var pts := PackedVector2Array([Vector2(-5, 20), Vector2(-7, 4)])
			for i in 13: pts.append(Vector2(-5 + i * (w + 10) / 12.0, -5 - absf(sin(i * 1.3)) * 9))
			pts.append_array([Vector2(w + 7, 4), Vector2(w + 5, 20)])
			for i in 9: pts.append(Vector2(w + 5 - (i + 0.5) * (w + 10) / 9.0, 13 + (i * 7) % 11))
			q.draw_colored_polygon(pts, Color.WHITE)
			var p := c + Vector2(sin(m * 1.4) * 2, -22)
			blob(q, p, 21, Color("fbfdff"), 15)
			for k in [-1, 1]: q.draw_circle(p + Vector2(k * 7, -4), 2.6, Art.INK, true, -1, true)
			q.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -1), p + Vector2(17, 4), p + Vector2(0, 6)]), Color("d9692a"))
			q.draw_rect(Rect2(p + Vector2(-19, -22), Vector2(38, 6)), Art.INK)
			q.draw_rect(Rect2(p + Vector2(-12, -40), Vector2(24, 20)), Art.INK)
			q.draw_rect(Rect2(p + Vector2(-12, -27), Vector2(24, 5)), Color("c4472d"))
			q.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 13), p + Vector2(18, 13), p + Vector2(16, 21), p + Vector2(-16, 21)]), Color("4e7f4b"))
		"big":
			# Three nines, side by side, hop one after the other
			for i in 3:
				var hop := maxf(0, sin(m * 3 - i * 0.7)) * 9
				var p := Vector2(w / 2 + (i - 1) * 47, 8 - hop)
				var tx: Texture2D = Art.tex["9"]
				var b: Array = Art.boxes["9"]
				var src := Rect2(b[0], b[1], b[2], b[3])
				var k := 54.0 / src.size.y
				q.draw_texture_rect_region(tx, Rect2(p - Vector2(src.size.x * k / 2, 54), src.size * k), src)
				for e in [-1, 1]:
					q.draw_circle(p + Vector2(e * 6, -39), 5.5, Color.WHITE, true, -1, true)
					q.draw_circle(p + Vector2(e * 6 + 1.5, -38), 2.8, Art.INK, true, -1, true)
		"pocket":
			# The rack
			for b in [[0, 0, 5], [1, 0, 2], [2, 0, 9], [3, 0, 6], [0, 1, 3], [1, 1, 8], [2, 1, 4], [0, 2, 7], [1, 2, 1]]:
				pool_ball(q, Vector2(w / 2 + (b[0] - (3 - b[1]) / 2.0) * 27, -4 - b[1] * 22), 13.5, b[2])

func cube(q: Btn, p: Vector2, u: float, c: int) -> void:
	q.draw_rect(Rect2(p + Vector2(1, 3), Vector2(u, u)), DARK)
	q.draw_rect(Rect2(p, Vector2(u - 1, u - 1)), Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a"][c]))
	q.draw_rect(Rect2(p, Vector2(u - 1, 5)), Color(1, 1, 1, 0.25))

func _process(d: float) -> void:
	t += d
	for b in get_children(): if b is Btn and b.draw_more.is_valid(): b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("463a66"))
	# Rays of light behind the cabinets, and a checkered floor
	for i in 9:
		var a := -PI / 2 + (i - 4) * 0.34 + (0.0 if Art.calm() else sin(t * 0.3) * 0.05)
		var c := Vector2(size.x / 2, size.y * 0.9)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.07) * size.x, c + Vector2.from_angle(a + 0.07) * size.x]), Color(1, 0.9, 0.7, 0.05))
	# The balcony, with its rail and the lamps under it
	draw_rect(Rect2(0, deck - 10, size.x, 22), Color("6a5590"))
	draw_rect(Rect2(0, deck + 12, size.x, 9), Color("2f284a"))
	for x in range(0, int(size.x) + 60, 60): draw_rect(Rect2(x, deck - 10, 30, 22), Color("7d67a6"))
	for x in range(1, int(size.x / 220) + 1):
		var p := Vector2(x * size.x / (int(size.x / 220) + 1), deck + 21)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), p + Vector2(70, 190), p + Vector2(-70, 190)]), Color(1, 0.93, 0.7, 0.05))
		draw_circle(p + Vector2(0, 3), 7, Color("ffe9a8"), true, -1, true)
	var g := size.y - 116
	draw_rect(Rect2(0, g, size.x, 120), Color("2f284a"))
	for y in 3: for x in int(size.x / 64) + 2: if (x + y) % 2: draw_rect(Rect2(x * 64 - 32, g + y * 40, 64, 40), Color("5a4a80"))
	# Paper lights on a string
	var p := PackedVector2Array()
	for i in 33: p.append(Vector2(size.x * i / 32.0, 6 + absf(sin(i * PI / 8)) * 18))
	draw_polyline(p, Color("2f284a"), 3, true)
	for i in range(1, 32, 2): draw_colored_polygon(Art.snipped(p[i] + Vector2(0, 8), 8, 8), Color(["e9b23b", "c4472d", "6aa5c9", "7fae5e"][i / 2 % 4]).lightened(0.25 if not Art.calm() and (int(t * 2) + i / 2) % 4 == 0 else 0.0))
	Art.cut_title(self, "Arcade", Vector2(size.x / 2, 74), 74, t)
