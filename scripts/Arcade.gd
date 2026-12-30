extends Control
## The arcade: a row of paper cabinets, each with its best score and whose it is.
const Fam := preload("res://scripts/Fam.gd")
const Bounce := preload("res://scripts/Bounce.gd")
## what it opens, the name on two lines, colors, and the picture on its screen
const GAMES := [["maze", ["Munch", "Maze"], "4e7f4b", "ar_maze"], ["blocky", ["Blocky", "Blaster"], "2f5d8a", "ar_blocky"], ["bounce", ["Moon", "Bounce"], "4a4e8a", "ar_bounce"], ["snow", ["Snowball", "Fight"], "4f93b5", "ar_snow"], ["add", ["Add", "It Up!"], "d9692a", "ar_add"]]
var main
var app
var t := 0.0
var tops := {}

func _ready() -> void:
	for g in GAMES: tops[g[0]] = top(g[0])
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
		"add":
			var n: int = c.get_value("add", "best", 1)
			if n > 1: return [n, Bounce.commas(n)]
		"blocky":
			var path := Save.folder(id) + "blocky.json"
			var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
			if d is Dictionary and d.get("best") is Array:
				var n := 0
				for q in d.best: if q is float or q is int: n = maxi(n, int(q))
				if n > 0: return [n, Bounce.commas(n)]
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

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(28, 22, 88, 88), "home", "", Color("c4472d"), func(): main.open("menu")))
	add_child(Reader.button(Rect2(132, 22, 88, 88)))
	var gap := 18.0
	var w := minf(290, (size.x - 60 - gap * 4) / 5)
	var h := minf(size.y - 178, w * 2.25)
	var left := size.x / 2 - (w * 5 + gap * 4) / 2
	for i in GAMES.size():
		var g: Array = GAMES[i]
		var b := Btn.make(Rect2(left + i * (w + gap), 138 + (size.y - 178 - h) / 2, w, h), "", "", Color(g[2]), go.bind(g[0]))
		b.set_meta("read", g[1][0] + " " + g[1][1])
		b.draw_more = cabinet.bind(g, w, h)
		add_child(b)

func cabinet(q: Btn, c: Vector2, g: Array, w: float, h: float) -> void:
	var dip := c.y - (h - 7) / 2
	# The lit sign on top
	Art.panel(q, Rect2(10, 12 + dip, w - 20, h * 0.2), Color("f3e2bd"), 0, 0, false)
	var px := mini(fit(g[1][0], w - 44, 36), fit(g[1][1], w - 44, 36))
	for i in 2: Art.text(q, g[1][i], Vector2(w / 2, 12 + dip + h * (0.055 + i * 0.09)), px, Color(g[2]).darkened(0.15))
	for i in 7:
		var lit := int(t * 3 + i) % 3 == 0 and not Art.calm()
		q.draw_circle(Vector2(22 + i * (w - 44) / 6.0, 20 + dip + h * 0.2), 5, Color("fff3c4") if lit else Color("e9b23b"))
	# The screen
	var s := Rect2(16, h * 0.265 + dip, w - 32, h * 0.35)
	q.draw_rect(s.grow(6), Color("1f2333"))
	var tx := Fam.pic("res://art/%s.jpg" % g[3])
	var z := maxf(s.size.x / tx.get_width(), s.size.y / tx.get_height())
	var part := s.size / z
	q.draw_texture_rect_region(tx, s, Rect2((Vector2(tx.get_size()) - part) / 2 + Vector2(sin(t * 0.7) * 0.0, 0), part))
	q.draw_colored_polygon(PackedVector2Array([s.position, s.position + Vector2(s.size.x * 0.4, 0), s.position + Vector2(s.size.x * 0.12, s.size.y), s.position + Vector2(0, s.size.y)]), Color(1, 1, 1, 0.09))
	# A stick and two buttons
	var y := h * 0.69 + dip
	q.draw_colored_polygon(PackedVector2Array([Vector2(10, y - 26), Vector2(w - 10, y - 26), Vector2(w - 2, y + 26), Vector2(2, y + 26)]), Color(g[2]).darkened(0.35))
	var tilt := 0.0 if Art.calm() else sin(t * 2.2 + w) * 9
	q.draw_line(Vector2(w * 0.3, y + 8), Vector2(w * 0.3 + tilt, y - 22), Color("d8cfbd"), 8, true)
	q.draw_circle(Vector2(w * 0.3 + tilt, y - 26), 13, Color("c4472d"), true, -1, true)
	for i in 2: q.draw_circle(Vector2(w * (0.62 + i * 0.17), y + 2), 12, Color(["e9b23b", "8fc4de"][i]), true, -1, true)
	# Who is the best
	var r := Rect2(12, h * 0.785 + dip, w - 24, h * 0.175)
	Art.panel(q, r, Art.CREAM, 0, 0, false)
	var top: Dictionary = tops[g[0]]
	if top.is_empty():
		Art.text(q, "No score yet", r.get_center(), fit("No score yet", r.size.x - 20, 26), Color("8d867b"))
		return
	Art.number(q, Save.face(top.id), Vector2(r.position.x + 36, r.end.y - 12), minf(50, r.size.y * 0.66))
	var x := r.position.x + 66 + (r.size.x - 74) / 2
	var name: String = Save.people.get_value(str(top.id), "name", "")
	if name == "": name = "Player %d" % top.id
	Art.text(q, name, Vector2(x, r.position.y + r.size.y * 0.3), fit(name, r.size.x - 82, 24), Art.INK)
	Art.text(q, top.s, Vector2(x, r.position.y + r.size.y * 0.68), fit(top.s, r.size.x - 82, 30), Color("c4472d"))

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
	var g := size.y - 116
	draw_rect(Rect2(0, g, size.x, 120), Color("2f284a"))
	for y in 3: for x in int(size.x / 64) + 2: if (x + y) % 2: draw_rect(Rect2(x * 64 - 32, g + y * 40, 64, 40), Color("5a4a80"))
	# Paper lights on a string
	var p := PackedVector2Array()
	for i in 33: p.append(Vector2(size.x * i / 32.0, 6 + absf(sin(i * PI / 8)) * 18))
	draw_polyline(p, Color("2f284a"), 3, true)
	for i in range(1, 32, 2): draw_colored_polygon(Art.snipped(p[i] + Vector2(0, 8), 8, 8), Color(["e9b23b", "c4472d", "6aa5c9", "7fae5e"][i / 2 % 4]).lightened(0.25 if not Art.calm() and (int(t * 2) + i / 2) % 4 == 0 else 0.0))
	Art.cut_title(self, "Arcade", Vector2(size.x / 2, 74), 74, t)
