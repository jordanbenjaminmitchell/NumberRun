extends Button
## A chunky paper button. Whatever is on it is drawn by the page that made it.
const P := preload("res://alchemy/scripts/paper.gd")
var color := P.BLUE
var words := ""
var sign := ""
var size_px := 34
var picked := false
var faint := false
var draw_more := Callable()
var tap := Callable()

static func make(r: Rect2, sign_name: String, label: String, c: Color, act: Callable) -> Button:
	var b: Button = (load("res://alchemy/scripts/key.gd") as GDScript).new()
	b.position = r.position
	b.size = r.size
	b.sign = sign_name
	b.words = label
	b.color = c
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(act)
	b.button_down.connect(b.queue_redraw)
	b.button_up.connect(b.queue_redraw)
	return b

func _draw() -> void:
	var down := 4.0 if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else 0.0
	var c := color.lerp(Color("8d867b"), 0.75) if faint else color
	if picked: P.panel(self, Rect2(-8, -8, size.x + 16, size.y + 12), P.GOLD)
	P.panel(self, Rect2(0, 6, size.x, size.y - 6), c.darkened(0.3))
	P.panel(self, Rect2(0, down, size.x, size.y - 7), c, false)
	var m := Vector2(size.x / 2, (size.y - 7) / 2 + down)
	if draw_more.is_valid(): draw_more.call(self, m)
	var ink := P.INK if c.get_luminance() > 0.62 else P.CREAM
	if sign != "" and words != "":
		glyph(sign, Vector2(size.y * 0.52, m.y), size.y * 0.22, ink)
		P.text(self, words, Vector2((size.y * 0.9 + size.x) / 2 - 6, m.y), P.size_for(words, size.x - size.y * 0.9 - 18, size_px), ink)
	elif sign != "": glyph(sign, m, minf(size.x, size.y) * 0.27, ink)
	elif words != "": P.text(self, words, m, P.size_for(words, size.x - 28, size_px), ink)

func poly(c: Vector2, k: float, pts: Array, col: Color) -> void:
	var p := PackedVector2Array()
	for q in pts: p.append(c + Vector2(q[0], q[1]) * k)
	draw_colored_polygon(p, col)

func glyph(what: String, c: Vector2, k: float, W: Color) -> void:
	match what:
		"home": poly(c, k, [[0, -1.1], [1.1, -.1], [.75, -.1], [.75, .9], [-.75, .9], [-.75, -.1], [-1.1, -.1]], W)
		"next": poly(c, k, [[-.8, -1], [1, 0], [-.8, 1]], W)
		"back": poly(c, k, [[.8, -1], [-1, 0], [.8, 1]], W)
		"wait": for x in [-.42, .42]: draw_line(c + Vector2(x * k, -k * .85), c + Vector2(x * k, k * .85), W, k * .42)
		"music":
			draw_line(c + Vector2(k * .35, k * .6), c + Vector2(k * .35, -k), W, k * .22, true)
			draw_line(c + Vector2(k * .3, -k * .9), c + Vector2(k, -k * .5), W, k * .32, true)
			draw_circle(c + Vector2(0, k * .65), k * .42, W, true, -1, true)
		"voice":
			poly(c, k, [[-1, -.4], [-.5, -.4], [.1, -.95], [.1, .95], [-.5, .4], [-1, .4]], W)
			for r in [.5, .9]: draw_arc(c + Vector2(k * .1, 0), k * r, -.8, .8, 14, W, k * .18, true)
		"gear":
			for i in 8: draw_line(c, c + Vector2.from_angle(TAU * i / 8) * k * 1.1, W, k * .36, true)
			draw_circle(c, k * .8, W, true, -1, true)
			draw_circle(c, k * .34, color, true, -1, true)
		"bulb":
			draw_circle(c - Vector2(0, k * .25), k * .78, P.GOLD if color != P.GOLD else W, true, -1, true)
			draw_rect(Rect2(c + Vector2(-k * .34, k * .5), Vector2(k * .68, k * .5)), W)
			for i in 5: draw_line(c - Vector2(0, k * .25) + Vector2.from_angle(PI + i * PI / 4) * k * 1.0, c - Vector2(0, k * .25) + Vector2.from_angle(PI + i * PI / 4) * k * 1.32, W, k * .16, true)
		"cross": for f in [1, -1]: draw_line(c + Vector2(-k * .7, -k * .7 * f), c + Vector2(k * .7, k * .7 * f), W, k * .4, true)
