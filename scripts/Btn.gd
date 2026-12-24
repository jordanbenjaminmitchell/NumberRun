class_name Btn
extends Button
## A chunky toy button with a drawn icon, so no reading is needed.
var icon_name := ""
var label := ""
var color := Color("2e86ff")
var size_px := 34
var off := false
var picked := false
var draw_more := Callable()

static func make(at: Rect2, icon: String, words: String, c: Color, act: Callable) -> Btn:
	var b := Btn.new()
	b.position = at.position
	b.size = at.size
	b.icon_name = icon
	b.label = words
	b.color = c
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		Sound.play("tap")
		act.call())
	b.button_down.connect(b.queue_redraw)
	b.button_up.connect(b.queue_redraw)
	return b

func _draw() -> void:
	var down := 5.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0
	var r := mini(26, int(size.y / 3))
	Art.panel(self, Rect2(0, 7, size.x, size.y - 7), color.darkened(0.35), r, 5)
	Art.panel(self, Rect2(0, down, size.x, size.y - 8), color, r, 5)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(1, 1, 1, 0.2)
	shine.set_corner_radius_all(maxi(4, r - 8))
	draw_style_box(shine, Rect2(9, down + 8, size.x - 18, (size.y - 8) * 0.36))
	if picked: Art.panel(self, Rect2(-5, down - 5, size.x + 10, size.y + 2), Color.TRANSPARENT, r + 4, 9)
	var c := Vector2(size.x / 2, (size.y - 8) / 2 + down)
	if draw_more.is_valid(): draw_more.call(self, c)
	if icon_name != "" and label != "" and size.y >= 130:
		glyph(c - Vector2(0, 28), 27)
		Art.text(self, label, c + Vector2(0, 34), size_px, Color.WHITE, 12)
	elif icon_name != "" and label != "":
		glyph(Vector2(size.y * 0.5, c.y), size.y * 0.24)
		Art.text(self, label, c + Vector2(size.y * 0.24, 0), size_px, Color.WHITE, 10)
	elif icon_name != "":
		glyph(c, minf(size.x, size.y) * 0.27)
	elif label != "":
		Art.text(self, label, c, size_px, Color.WHITE, 10)
	if off: draw_line(c + Vector2(-26, 26), c + Vector2(26, -26), Color("e8334a"), 9, true)

func poly(c: Vector2, k: float, pts: Array, col := Color.WHITE) -> void:
	var p := PackedVector2Array()
	for q in pts: p.append(c + Vector2(q[0], q[1]) * k)
	draw_colored_polygon(p, col)
	p.append(p[0])
	draw_polyline(p, Art.INK, 4, true)

static func star(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10 - PI / 2
		p.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.5))
	return p

func glyph(c: Vector2, k: float) -> void:
	var W := Color.WHITE
	match icon_name:
		"home": poly(c, k, [[0, -1.1], [1.1, -.1], [.75, -.1], [.75, .9], [-.75, .9], [-.75, -.1], [-1.1, -.1]])
		"next": poly(c, k, [[-.8, -1], [1, 0], [-.8, 1]])
		"back": poly(c, k, [[.8, -1], [-1, 0], [.8, 1]])
		"again", "undo":
			var f := 1.0 if icon_name == "again" else -1.0
			for q in [[k * .36 + 7, Art.INK], [k * .36, W]]:
				draw_arc(c, k * .75, 0.0 if f > 0 else PI, (0.0 if f > 0 else PI) + f * TAU * .72, 28, q[1], q[0], true)
			var e := c + Vector2(0, -k * .75)
			poly(e, k, [[-.15 * f, -.55], [.65 * f, 0], [-.15 * f, .55]])
		"music":
			draw_line(c + Vector2(k * .35, k * .6), c + Vector2(k * .35, -k), W, k * .22, true)
			draw_line(c + Vector2(k * .3, -k * .9), c + Vector2(k, -k * .5), W, k * .32, true)
			draw_circle(c + Vector2(0, k * .65), k * .42, W, true, -1, true)
		"voice":
			poly(c, k, [[-1, -.4], [-.5, -.4], [.1, -.95], [.1, .95], [-.5, .4], [-1, .4]])
			draw_arc(c + Vector2(k * .1, 0), k * .5, -.8, .8, 12, W, k * .18, true)
			draw_arc(c + Vector2(k * .1, 0), k * .9, -.8, .8, 14, W, k * .18, true)
		"slow":
			for x in [-.55, .45]: draw_line(c + Vector2(x * k, 0), c + Vector2(x * k, k * .75), Color("c9f27b"), k * .3)
			draw_circle(c + Vector2(k * 1.05, 0), k * .32, Color("c9f27b"), true, -1, true)
			var shell := PackedVector2Array()
			for i in 17: shell.append(c + Vector2(-cos(PI * i / 16) * .95, .35 - sin(PI * i / 16) * 1.05) * k)
			draw_colored_polygon(shell, Color("2f9e57"))
			draw_circle(c + Vector2(k * 1.12, -k * .06), k * .08, Art.INK)
		"fast":
			for x in [.0, .35]: draw_line(c + Vector2(x * k, -k * .2), c + Vector2((x - .25) * k, -k * 1.1), W, k * .28, true)
			draw_circle(c + Vector2(-k * .35, k * .4), k * .62, W, true, -1, true)
			draw_circle(c + Vector2(k * .35, -k * .05), k * .46, W, true, -1, true)
			draw_circle(c + Vector2(k * .5, -k * .12), k * .09, Art.INK)
		"brush":
			draw_line(c + Vector2(k, -k), c + Vector2(-k * .1, k * .1), Color("ffcf4d"), k * .36, true)
			poly(c, k, [[-.3, -.2], [.25, .35], [-.2, .85], [-1, 1], [-.8, .2]])
		"fill":
			poly(c, k, [[-.8, -.5], [.4, -.9], [.9, .5], [-.3, .95]])
			draw_circle(c + Vector2(k * 1.05, k * .8), k * .24, W, true, -1, true)
		"trash":
			poly(c, k, [[-.65, -.5], [.65, -.5], [.5, 1], [-.5, 1]])
			draw_line(c + Vector2(-k * .9, -k * .72), c + Vector2(k * .9, -k * .72), W, k * .26, true)
		"star":
			draw_colored_polygon(star(c, k * 1.25), Art.INK)
			draw_colored_polygon(star(c, k * .95), Color("ffe14d"))
		"grid":
			for x in 2:
				for y in 2: draw_rect(Rect2(c + Vector2(x - .95, y - .95) * k, Vector2(.8, .8) * k), W)
		"wait":
			for x in [-.42, .42]: draw_line(c + Vector2(x * k, -k * .85), c + Vector2(x * k, k * .85), W, k * .42)
		"jump":
			draw_arc(c + Vector2(-k * .1, k * .75), k * 1.15, PI, TAU * .95, 24, W, k * .3, true)
			poly(c + Vector2(k * 1.0, k * .55), k, [[-.55, -.3], [.55, -.3], [0, .55]])
		"grab":
			draw_line(c + Vector2(-k * 1.1, 0), c + Vector2(k * .2, 0), W, k * .4)
			poly(c + Vector2(k * .45, 0), k, [[-.3, -.8], [.8, 0], [-.3, .8]])
		"gear":
			for i in 8: draw_line(c, c + Vector2.from_angle(TAU * i / 8) * k * 1.1, W, k * .36, true)
			draw_circle(c, k * .8, W, true, -1, true)
			draw_circle(c, k * .34, Art.INK, true, -1, true)
		"mic":
			draw_line(c + Vector2(0, -k * .6), c + Vector2(0, 0), W, k * .7, true)
			for y in [-.6, 0]: draw_circle(c + Vector2(0, y * k), k * .35, W, true, -1, true)
			draw_arc(c, k * .62, 0, PI, 16, W, k * .17, true)
			draw_line(c + Vector2(0, k * .6), c + Vector2(0, k * 1.05), W, k * .17, true)
		"people":
			for q in [[-.5, 1.0], [.6, .75]]:
				draw_circle(c + Vector2(q[0], .15 - q[1] * .55) * k, k * .45 * q[1], W, true, -1, true)
				draw_circle(c + Vector2(q[0], .75) * k, k * .66 * q[1], W, true, -1, true)
		"hint":
			draw_circle(c + Vector2(0, -k * .25), k * .75, Color("ffe14d"), true, -1, true)
			draw_arc(c + Vector2(0, -k * .25), k * .75, 0, TAU, 28, Art.INK, 4, true)
			for y in [.65, .95]: draw_line(c + Vector2(-k * .32, k * y), c + Vector2(k * .32, k * y), W, k * .2, true)
