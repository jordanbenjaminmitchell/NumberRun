extends "res://scripts/Act.gd"
## Tile the Floor: cover it with equal squares in rows and columns, then count by rows.
var laid := {}               # cells with a tile
var lines: Array = []        # drawn lines: [true for up and down, which]
var tried: Array = []
var drag := false
var count_t := -1.0          # rows light up one by one

func recipe() -> Array: return Kit.tile((level - 1) % 6 + 1, salt)
func fact() -> String: return "rows and columns"
func words() -> String:
	if stage in ["pause", "win"]: return "%d %s of %d is %d" % [q.rows, "row" if q.rows == 1 else "rows", q.cols, q.n] if q.kind != "two" else "%d is more than %d" % [maxi(q.n, q.other[0] * q.other[1]), mini(q.n, q.other[0] * q.other[1])]
	if stage == "ask": return "How many tiles?" if q.kind != "draw" else "How many squares?"
	return {lay = "Cover the whole floor", draw = "Tap the marks to draw the lines", two = "Which floor needs more tiles?"}.get(q.kind, "")
func ask_lines() -> Array: return ["tl_howmany"] if stage == "ask" and q.kind in ["lay", "draw"] else q.lines

func begin(i: int) -> void:
	setup(i)
	laid = {}
	lines = []
	tried = []
	drag = false
	count_t = -1
	if q.kind in ["edge", "rug"]: stage = "ask"
	build()

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.answers, choose, 200, Callable(), 62, tried)

## The floor, and one square of it.
func floor_(which := 0) -> Rect2:
	var rows: int = q.rows if which == 0 else q.other[0]
	var cols: int = q.cols if which == 0 else q.other[1]
	var s := side()
	var c := Vector2(size.x / 2 + (50 if beast else 0), (170 + ground) / 2)
	if q.kind == "two": c.x += [-1, 1][which] * size.x * 0.21
	return Rect2(c - Vector2(cols, rows) * s / 2, Vector2(cols, rows) * s)
func side() -> float:
	if q.kind == "two": return minf((ground - 236) / 4, size.x * (0.3 if beast else 0.34) / 6)
	return minf(minf((ground - 236) / q.rows, 118), size.x * 0.6 / q.cols)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and drag: put(e.position)
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	drag = e.pressed and stage == "play" and q.kind == "lay"
	if not e.pressed: return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play": return
	match q.kind:
		"lay": put(e.position)
		"draw":
			for m in marks(): if m[2].distance_to(e.position) < 44: line(m[0], m[1])
		"two": for i in 2: if floor_(i).grow(30).has_point(e.position): pick(i)

func put(p: Vector2) -> void:
	if stage != "play" or not floor_().has_point(p): return
	var c := Vector2i((p - floor_().position) / side())
	if laid.has(c): return
	laid[c] = 0.0
	Sound.play("tap", 0.8 + laid.size() * 0.03)
	Sound.say(["n_%d" % laid.size()])
	buzz(10)
	if laid.size() == q.n: covered()

func covered() -> void:
	stage = "ask"
	drag = false
	Sound.play("sparkle")
	Sound.add(["tl_howmany"])
	controls()

## The marks along the edges: a tap draws a line all the way across.
func marks() -> Array:
	var f := floor_()
	var s := side()
	var out: Array = []
	for i in range(1, q.cols): out.append([true, i, f.position + Vector2(i * s, -26)])
	for i in range(1, q.rows): out.append([false, i, f.position + Vector2(-26, i * s)])
	return out

func line(up: bool, i: int) -> void:
	if lines.has([up, i]): return
	lines.append([up, i])
	Sound.play("whoosh", 1.3)
	if lines.size() == q.rows + q.cols - 2: covered()

func pick(i: int) -> void:
	var a: int = q.n
	var b: int = q.other[0] * q.other[1]
	if i == q.big:
		count_t = 0
		burst(floor_(i).get_center(), 20, 0.9)
		right("yes%d" % (round_i % 3), "", 3.4)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % maxi(a, b), "pl_ismore", "n_%d" % mini(a, b)])
		return
	count_t = 0
	miss(["tl_countrows"], "Count each floor by its rows.", "rows")

func choose(i: int) -> void:
	if stage != "ask" or tried.has(i): return
	if i == q.right:
		clear_box()
		count_t = 0
		burst(floor_().get_center(), 22, 1.0)
		right("yes%d" % (round_i % 3), "", 2.2 + q.rows * 0.7)
		Sound.say(["yes%d" % (round_i % 3)] + range(1, q.rows + 1).map(func(k): return "n_%d" % (k * q.cols)))
		return
	tried.append(i)
	count_t = 0
	miss(["tl_byrows"] + range(1, q.rows + 1).map(func(k): return "n_%d" % (k * q.cols)) if tried.size() > 1 or q.kind == "lay" else ["tl_samerow"], "Every row has %d." % q.cols, "rows")
	controls()

func _process(d: float) -> void:
	super(d)
	for k in laid: laid[k] += d
	if count_t >= 0: count_t += d

func square(r: Rect2, odd: bool, faint := false) -> void:
	var c := Color("e9b23b") if odd else Color("d9692a")
	if faint: c.a = 0.35
	draw_rect(r.grow(-2), c)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, r.size.y * 0.12)), Color(1, 1, 1, 0.25))

## The big sheet of paper that the plan is drawn on, so that no floor hangs in the air.
func sheet() -> void:
	var x := size.x * 0.17 if beast else 60.0
	var r := Rect2(x, 158, size.x - x - 60, ground - 158 + (4 if stage == "ask" else 30))
	Art.shadow(self, Vector2(r.get_center().x, r.end.y), r.size.x * 0.9)
	Art.panel(self, r, Color("35607c"))
	for i in range(1, int(r.size.x / 44)): draw_line(Vector2(r.position.x + i * 44, r.position.y + 14), Vector2(r.position.x + i * 44, r.end.y - 14), Color(1, 1, 1, 0.07), 2)
	for i in range(1, int(r.size.y / 44)): draw_line(Vector2(r.position.x + 14, r.position.y + i * 44), Vector2(r.end.x - 14, r.position.y + i * 44), Color(1, 1, 1, 0.07), 2)

func bare(f: Rect2) -> void:
	draw_rect(Rect2(f.position + Vector2(6, 10), f.size).grow(8), Color(0.13, 0.09, 0.12, 0.25))
	draw_rect(f.grow(10), Color("7a4e2c"))
	draw_rect(f, Color("d8cfbd"))

## Which row is being counted, from the top.
func lit() -> int: return int(count_t / 0.62) if count_t >= 0 else -1

func rows_lit(f: Rect2, rows: int, cols: int) -> void:
	if lit() < 0: return
	for r in mini(rows, lit() + 1):
		var y := f.position.y + (r + 0.5) * side()
		if r == lit(): draw_rect(Rect2(f.position.x, f.position.y + r * side(), f.size.x, side()), Color(1, 1, 1, 0.3))
		draw_colored_polygon(Art.snipped(Vector2(f.end.x + 48, y), 30, 16), Color("4e7f4b"))
		Art.text(self, str((r + 1) * cols), Vector2(f.end.x + 48, y), 34, Art.CREAM)

func draw_lay() -> void:
	sheet()
	var f := floor_()
	var s := side()
	bare(f)
	for c in laid:
		var k: float = 1.0 + maxf(0, 0.2 - laid[c]) * 1.2
		var r := Rect2(f.position + Vector2(c) * s, Vector2(s, s))
		square(Rect2(r.get_center() - r.size * k / 2, r.size * k), (c.x + c.y) % 2 == 0)
	if laid.size() < q.n:
		for x in range(1, q.cols): draw_dashed_line(f.position + Vector2(x * s, 0), f.position + Vector2(x * s, f.size.y), Color(0.4, 0.35, 0.3, 0.4 if (level - 1) % 6 == 0 or slips else 0.16), 3, 9)
		for y in range(1, q.rows): draw_dashed_line(f.position + Vector2(0, y * s), f.position + Vector2(f.size.x, y * s), Color(0.4, 0.35, 0.3, 0.4 if (level - 1) % 6 == 0 or slips else 0.16), 3, 9)
	rows_lit(f, q.rows, q.cols)

func draw_draw() -> void:
	sheet()
	var f := floor_()
	var s := side()
	bare(f)
	for l in lines:
		if l[0]: draw_line(f.position + Vector2(l[1] * s, 0), f.position + Vector2(l[1] * s, f.size.y), Color("2f5d8a"), 7, true)
		else: draw_line(f.position + Vector2(0, l[1] * s), f.position + Vector2(f.size.x, l[1] * s), Color("2f5d8a"), 7, true)
	if stage == "play": for m in marks():
		if lines.has([m[0], m[1]]): continue
		var beat := 1.0 if Art.calm() else 1.0 + sin(t * 5 + m[1]) * 0.1
		draw_colored_polygon(Art.snipped(m[2], 22 * beat, 14), Color("e9b23b"))
	rows_lit(f, q.rows, q.cols)

func draw_edge() -> void:
	sheet()
	var f := floor_()
	var s := side()
	bare(f)
	for y in q.rows: for x in q.cols:
		var show: bool = x == 0 or y == 0 or stage != "ask" or slips > 1
		if show: square(Rect2(f.position + Vector2(x, y) * s, Vector2(s, s)), (x + y) % 2 == 0, not (x == 0 or y == 0) and stage == "ask")
	rows_lit(f, q.rows, q.cols)

func draw_rug() -> void:
	sheet()
	var f := floor_()
	var s := side()
	bare(f)
	for y in q.rows: for x in q.cols: square(Rect2(f.position + Vector2(x, y) * s, Vector2(s, s)), (x + y) % 2 == 0)
	var lift := minf(1, anim * 1.4) if stage != "ask" else 0.0
	var r := Rect2(f.position + Vector2(q.rug[0], q.rug[1]) * s, Vector2(q.rug[2], q.rug[3]) * s).grow(-3)
	r.position.y -= lift * 400
	if r.end.y > 0 and lift < 1:
		draw_rect(r, Color("7a3e5d"))
		draw_rect(r.grow(-9), Color("b0476a"))
		draw_rect(r.grow(-20), Color("e3cfa0"), false, 4)
		pin(self, "e_cat", r.get_center(), minf(r.size.x, r.size.y) * 0.8)
	rows_lit(f, q.rows, q.cols)

func draw_two() -> void:
	sheet()
	for i in 2:
		var f := floor_(i)
		var s := side()
		bare(f)
		var rows: int = q.rows if i == 0 else q.other[0]
		var cols: int = q.cols if i == 0 else q.other[1]
		for y in rows: for x in cols: square(Rect2(f.position + Vector2(x, y) * s, Vector2(s, s)), (x + y) % 2 == 0)
		if stage != "play" and i == q.big: draw_rect(f.grow(16), Color("4e7f4b"), false, 8)
		rows_lit(f, rows, cols)
