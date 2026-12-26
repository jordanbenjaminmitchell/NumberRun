extends Control
## One page per world: a winding path with six stops and a boss at the end.
var main
var mode := "num"
var page := -1
var t := 0.0
var spots: Array = []
var beast: Beast

func _ready() -> void:
	if page < 0:
		page = 0
		while page < Levels.pages(mode) - 1 and Save.stars(mode, page * 6 + 6) > 0: page += 1
	resized.connect(build)
	build()
	enter(false)

func place() -> Array:
	return Levels.PLACES[mode][page]

func enter(speak := true) -> void:
	Sound.tune(place()[0])
	if speak: Sound.say([story()])
	else: Sound.add([story()])

func turn(by: int) -> void:
	page = posmod(page + by, Levels.pages(mode))
	enter()
	build.call_deferred()

func next_stop() -> int:
	for i in 6: if Save.stars(mode, page * 6 + i + 1) == 0: return i
	return 5

## How fast to run. Only the running maps have it.
func add_pace() -> void:
	var sp := Btn.make(Rect2(size.x - 136, 24, 88, 88), Save.pace(), "", Color("b55a1c"), func(): pass)
	sp.pressed.connect(func():
		sp.icon_name = Save.next_pace()
		Sound.say(["pace_" + sp.icon_name])
		sp.queue_redraw())
	add_child(sp)

func build() -> void:
	for c in get_children(): c.queue_free()
	spots.clear()
	beast = Beast.make(place()[0])
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	if Levels.screen(mode, page * 6 + 1) == "run": add_pace()
	add_child(Btn.make(Rect2(40, size.y - 124, 100, 100), "back", "", Color("7a3e5d"), turn.bind(-1)))
	add_child(Btn.make(Rect2(size.x - 140, size.y - 124, 100, 100), "next", "", Color("7a3e5d"), turn.bind(1)))
	var wide := minf(size.x - 300, 1240)
	for i in 6:
		var p := Vector2(size.x / 2 - wide / 2 + wide * i / 5.0, size.y * 0.645 + sin(i * 1.9 + 0.5) * size.y * 0.09)
		spots.append(p)
		var n := page * 6 + i + 1
		var b := Btn.make(Rect2(p - Vector2(60, 58), Vector2(120, 122)), "", "", Color("c4472d") if i == 5 else (Color("4e7f4b") if Save.stars(mode, n) > 0 else Color("2f5d8a")), func(): main.open(Levels.screen(mode, n), {mode = mode, level = n}))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.text(q, str(n), c - Vector2(0, 16), 56, Color.WHITE, 14)
			for s in 3:
				var o := c + Vector2((s - 1) * 33, 34)
				Art.star(q, o, 15, s < Save.stars(mode, n))
		add_child(b)
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed): return
	if spots.size() == 6 and beast.touches(e.position, 0, spots[5] - Vector2(0, 56)): beast.tickle()
	elif e.position.y < 220: enter()

func _process(d: float) -> void:
	t += d
	beast.tick(d)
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
	var under := PackedVector2Array()
	for q in line: under.append(q + Vector2(2, 7))
	draw_polyline(under, Color(0.13, 0.09, 0.12, 0.22), 40, true)
	draw_polyline(line, Color("f3e2bd"), 38, true)
	for i in range(1, 100, 4): draw_line(line[i], line[i + 1], Color("b98147"), 6, true)
	var boss: Vector2 = spots[5]
	var won := Save.stars(mode, page * 6 + 6) > 0
	beast.paint(self, boss + Vector2(0, -56), t * 0.5 if won and not Art.calm() else 0.0)
	if won: Art.buddy(self, boss + Vector2(-104, 34 - absf(sin(t * 4)) * (0.0 if Art.calm() else 14.0)), w, 84)
	var here := next_stop()
	if here < 5 or not won:
		var p: Vector2 = spots[here] + (Vector2(0, -60) if here < 5 else Vector2(-110, 30))
		Art.shadow(self, p + Vector2(0, 2), 100)
		Art.runner(self, "clock" if mode == "clock" else "abc" if mode in Levels.READING else "num", 185.0 if mode == "clock" else float(page) if mode in Levels.READING else ({num = 1.0, big = 10.0, puz = 7.0, clock = 1.0, times = 4.0, frac = 2.0, meas = 6.0, count = 8.0, lab = 5.0, story = 3.0, thou = 9.0, spot = 4.0}[mode]), p, 92, t * 6, false, false)
	var title := Rect2(size.x / 2 - 260, 18, 520, 118)
	Art.panel(self, title, Color("fbf3e0"), 34, 7)
	Art.text(self, place()[1], title.position + Vector2(260, 42), 52, Art.INK)
	Art.text(self, place()[2], title.position + Vector2(260, 88), 34, Color("7a3e5d"))
	var many := Levels.pages(mode)
	for i in many:
		draw_colored_polygon(Art.snipped(Vector2(size.x / 2 + (i - (many - 1) / 2.0) * 30, 160), 10 if i == page else 7, 9), Color("c4472d") if i == page else Art.CREAM)
	var say := Rect2(170, size.y - 104, size.x - 340, 64)
	Art.panel(self, say, Color("fbf3e0"), 26, 5)
	Art.text(self, place()[3], say.get_center(), 32, Art.INK)

## What the voice says about this place. Activities have a line of their own, so places can change order.
func story() -> String:
	var a := Levels.act(mode, page * 6 + 1)
	return "story_" + a.to_lower() if a != "" else "story_%s_%d" % [mode, page + 1]
