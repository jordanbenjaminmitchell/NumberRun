extends Control
## One page per world: a winding path with six stops and a boss at the end.
var main
var mode := "num"
var page := -1
var t := 0.0
var spots: Array = []

func _ready() -> void:
	if page < 0:
		page = 0
		while page < 3 and Save.stars(mode, page * 6 + 6) > 0: page += 1
	resized.connect(build)
	build()
	enter(false)

func place() -> Array:
	return Levels.PLACES[mode][page]

func enter(speak := true) -> void:
	Sound.tune(place()[0])
	if speak: Sound.say(["story_%s_%d" % [mode, page + 1]])
	else: Sound.add(["story_%s_%d" % [mode, page + 1]])

func turn(by: int) -> void:
	page = posmod(page + by, 4)
	enter()
	build.call_deferred()

func next_stop() -> int:
	for i in 6: if Save.stars(mode, page * 6 + i + 1) == 0: return i
	return 5

func build() -> void:
	for c in get_children(): c.queue_free()
	spots.clear()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("18b8c4"), func(): main.open("menu")))
	var sp := Btn.make(Rect2(size.x - 136, 24, 88, 88), Save.pace(), "", Color("c2410c"), func(): pass)
	sp.pressed.connect(func():
		sp.icon_name = Save.next_pace()
		Sound.say(["pace_" + sp.icon_name])
		sp.queue_redraw())
	if mode != "puz": add_child(sp)
	add_child(Btn.make(Rect2(40, size.y - 124, 100, 100), "back", "", Color("8a45d6"), turn.bind(-1)))
	add_child(Btn.make(Rect2(size.x - 140, size.y - 124, 100, 100), "next", "", Color("8a45d6"), turn.bind(1)))
	var wide := minf(size.x - 300, 1240)
	for i in 6:
		var p := Vector2(size.x / 2 - wide / 2 + wide * i / 5.0, size.y * 0.645 + sin(i * 1.9 + 0.5) * size.y * 0.09)
		spots.append(p)
		var n := page * 6 + i + 1
		var b := Btn.make(Rect2(p - Vector2(60, 58), Vector2(120, 122)), "", "", Color("e8334a") if i == 5 else (Color("1f9e55") if Save.stars(mode, n) > 0 else Color("1f6fe5")), func(): main.open("puzzle" if mode == "puz" else "run", {level = n} if mode == "puz" else {mode = mode, level = n}))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.text(q, str(n), c - Vector2(0, 16), 56, Color.WHITE, 14)
			for s in 3:
				var o := c + Vector2((s - 1) * 33, 34)
				q.draw_colored_polygon(Btn.star(o, 17), Art.INK)
				q.draw_colored_polygon(Btn.star(o, 13), Color("ffe14d") if s < Save.stars(mode, n) else Color("7d7a94"))
		add_child(b)
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.position.y < 220: enter()

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	var w: String = place()[0]
	Art.scenery(self, size, page * 700.0 + 200, w, size.y - 150)
	if spots.size() < 6: return
	var line := PackedVector2Array()
	for i in 101:
		var f := i / 100.0 * 5
		var a := mini(int(f), 4)
		var s: float = f - a
		var u: float = s * s * (3 - 2 * s)
		line.append(Vector2(lerpf(spots[a].x, spots[a + 1].x, s), lerpf(spots[a].y, spots[a + 1].y, u) + 24))
	for q in [[44, Art.INK], [34, Color("fff0c9")]]: draw_polyline(line, q[1], q[0], true)
	for i in range(1, 100, 3): draw_circle(line[i], 5, Color("e0a84f"), true, -1, true)
	var boss: Vector2 = spots[5]
	var won := Save.stars(mode, page * 6 + 6) > 0
	Art.monster(self, boss + Vector2(0, -56), w, t * 0.5 if won and not Art.calm() else 0.0)
	if won: Art.buddy(self, boss + Vector2(-104, 34 - absf(sin(t * 4)) * (0.0 if Art.calm() else 14.0)), w, 84)
	var here := next_stop()
	if here < 5 or not won:
		var p: Vector2 = spots[here] + (Vector2(0, -60) if here < 5 else Vector2(-110, 30))
		Art.shadow(self, p + Vector2(0, 2), 100)
		Art.runner(self, "clock" if mode == "clock" else "num", 185.0 if mode == "clock" else ({num = 1.0, big = 10.0, puz = 7.0, clock = 1.0}[mode]), p, 92, t * 6, false, false)
	var title := Rect2(size.x / 2 - 260, 18, 520, 118)
	Art.panel(self, title, Color("fff6df"), 34, 7)
	Art.text(self, place()[1], title.position + Vector2(260, 42), 52, Art.INK)
	Art.text(self, place()[2], title.position + Vector2(260, 88), 34, Color("8a45d6"))
	for i in 4:
		draw_circle(Vector2(size.x / 2 - 45 + i * 30, 156), 11, Art.INK, true, -1, true)
		draw_circle(Vector2(size.x / 2 - 45 + i * 30, 156), 7.5, Color("ffe14d") if i == page else Color.WHITE, true, -1, true)
	var say := Rect2(170, size.y - 104, size.x - 340, 64)
	Art.panel(self, say, Color("fff6df"), 26, 5)
	Art.text(self, place()[3], say.get_center(), 32, Art.INK)
