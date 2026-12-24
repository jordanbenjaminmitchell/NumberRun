extends Node
## Shared drawing: painted digits, clock faces, characters and scenery.
const INK := Color("23204a")
const NAMES := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "clock"]
const BASE := {"0": "ff9f1c", "1": "ff5c5c", "2": "2e86ff", "3": "2ec46d", "4": "b05cff", "5": "ff7ab8",
	"6": "18b8c4", "7": "ffc93c", "8": "ff7a3d", "9": "6b74ff", "clock": "fff6df"}
const S := 512
const FULL := Rect2i(0, 0, S, S)
const PLUS := Color("1f6fe5")
const LESS := Color("e8590c")
const SHOES := {"": "e8334a", "blue": "2e6bff", "gold": "ffc21f", "green": "2ec46d", "rainbow": "ff5ad1"}
var font: Font = load("res://fonts/Fredoka-Bold.ttf")
var boxes: Dictionary
var masks := {}
var edges := {}
var paint := {}
var tex := {}

func _ready() -> void:
	boxes = JSON.parse_string(FileAccess.get_file_as_string("res://art/boxes.json"))
	DirAccess.make_dir_recursive_absolute("user://paint")
	for n in NAMES:
		masks[n] = _img("res://art/mask_%s.png" % n)
		edges[n] = _img("res://art/edge_%s.png" % n)
		var path := "user://paint/%s.png" % n
		var p: Image = null
		if FileAccess.file_exists(path): p = Image.load_from_file(path)
		if p == null or p.get_size() != Vector2i(S, S): p = Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
		p.convert(Image.FORMAT_RGBA8)
		paint[n] = p
		compose(n)

func _img(path: String) -> Image:
	var i: Image = load(path).get_image()
	if i.is_compressed(): i.decompress()
	i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8)
	return i

## Bake the paint into the picture used everywhere in the game.
func compose(n: String) -> void:
	var c := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	c.fill(Color(BASE[n]))
	c.blend_rect(paint[n], FULL, Vector2i.ZERO)
	var out := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	out.blit_rect_mask(c, masks[n], FULL, Vector2i.ZERO)
	out.blend_rect(edges[n], FULL, Vector2i.ZERO)
	out.generate_mipmaps()
	if tex.has(n): tex[n].set_image(out)
	else: tex[n] = ImageTexture.create_from_image(out)

func keep(n: String) -> void:
	compose(n)
	paint[n].save_png("user://paint/%s.png" % n)

func text(ci: CanvasItem, s: String, at: Vector2, size: int, color := Color.WHITE, edge := 0, edge_color := INK) -> void:
	if edge >= 16 and color == Color.WHITE and edge_color == INK and Save.on("contrast", false):
		color = INK
		edge_color = Color.WHITE
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w / 2, size * 0.35)
	if edge: ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, edge_color)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## Blue rounded squares add. Orange circles take away. Shape, color and sign all say the same thing.
func piece(ci: CanvasItem, r: Rect2, plus: bool, faded := false, border := 6) -> void:
	var c := PLUS if plus else LESS
	if faded: c = Color("8a8799")
	panel(ci, r, c, 26 if plus else int(r.size.y / 2), border)

func big() -> float:
	return 1.25 if Save.on("bigtext", false) else 1.0

func calm() -> bool:
	return Save.on("calm", false)

func panel(ci: CanvasItem, r: Rect2, color: Color, radius := 24, border := 5) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.set_border_width_all(border)
	b.border_color = INK
	ci.draw_style_box(b, r)

func number_width(v: int, h: float) -> float:
	var w := 0.0
	for ch in str(v): w += (boxes[ch][2] - boxes[ch][0]) * h / 456.0
	return w - (str(v).length() - 1) * h * 0.05

## Painted number standing on the point "foot".
func number(ci: CanvasItem, v: int, foot: Vector2, h: float) -> void:
	var x := foot.x - number_width(v, h) / 2
	for ch in str(v):
		var b: Array = boxes[ch]
		var w: float = (b[2] - b[0]) * h / 456.0
		ci.draw_texture_rect_region(tex[ch], Rect2(x, foot.y - h, w, h), Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]))
		x += w - h * 0.05

func clock(ci: CanvasItem, c: Vector2, r: float, v: float, labels := false, minutes := true, hands := true) -> void:
	var k := r / 224.0
	ci.draw_texture_rect(tex["clock"], Rect2(c - Vector2(S, S) * k / 2, Vector2(S, S) * k), false)
	for i in 12:
		var a := TAU * i / 12 - PI / 2
		var d := Vector2(cos(a), sin(a))
		if labels:
			text(ci, str(i if i else 12), c + d * r * 0.74, int(r * 0.25), INK, int(r * 0.08), Color.WHITE)
			var minute := str(i * 5) if i else "0"
			if minutes: text(ci, minute, c + d * r * 1.24, int(r * 0.21), INK if Save.on("contrast", false) else Color.WHITE, 0 if Save.on("contrast", false) else int(r * 0.1))
		else:
			if hands: ci.draw_line(c + d * r * 0.76, c + d * r * 0.88, INK, r * (0.09 if i % 3 == 0 else 0.05), true)
	if not hands: return
	var ha := TAU * v / 720.0 - PI / 2
	var ma := TAU * v / 60.0 - PI / 2
	_hand(ci, c, ha, r * 0.44, r * 0.13, Color("e8334a"))
	_hand(ci, c, ma, r * 0.72, r * 0.085, Color("2e6bff"))
	ci.draw_circle(c, r * 0.09, INK, true, -1, true)

func _hand(ci: CanvasItem, c: Vector2, a: float, l: float, w: float, color: Color) -> void:
	var e := c + Vector2(cos(a), sin(a)) * l
	for q in [[w + 5, Color.WHITE], [w, color]]:
		ci.draw_line(c, e, q[1], q[0], true)
		ci.draw_circle(e, q[0] / 2, q[1], true, -1, true)

## The whole character. foot is where the shoes touch the ground.
func runner(ci: CanvasItem, mode: String, v: float, foot: Vector2, h: float, phase: float, air := false, happy := false) -> void:
	if calm(): phase *= 0.5
	var k := h / 150.0
	var leg := 34.0 * k
	var bob := absf(sin(phase)) * 5 * k
	var body := foot - Vector2(0, leg + bob)
	var digital := mode == "digital"
	if digital: mode = "clock"
	var w := h * 0.9 if mode == "clock" else number_width(int(v), h)
	for side in [-1, 1]:
		var sw := sin(phase + (PI if side > 0 else 0.0))
		if air: sw = side * 0.8
		var lean := w * 0.16 if mode == "num" and int(v) == 1 else 0.0
		var hip := body + Vector2(side * minf(w * 0.2, 26 * k) + lean, -14 * k)
		var shoe := foot + Vector2(side * minf(w * 0.2, 26 * k) + lean + sw * 24 * k, -maxf(0, cos(phase + (PI if side > 0 else 0.0))) * 14 * k - 7 * k)
		if air: shoe.y += -12 * k
		ci.draw_line(hip, shoe, INK, 9 * k, true)
		var kind := Save.wearing("shoes")
		var sc := Color(SHOES.get(kind, "e8334a"))
		if kind == "rainbow": sc = Color.from_hsv(fposmod(phase * 0.08 + side * 0.2, 1), 0.7, 1)
		ci.draw_circle(shoe + Vector2(5 * k, 0), 14 * k, INK, true, -1, true)
		ci.draw_circle(shoe + Vector2(5 * k, 0), 11 * k, sc, true, -1, true)
		var sh := body + Vector2(lean if lean > 0 else side * w * 0.3, -h * 0.42)
		var hand := body + Vector2(side * (w / 2 + 18 * k), -h * 0.42) + Vector2(0, (-34.0 if air or happy else 20.0 - sw * 16) * k)
		ci.draw_line(sh, hand, INK, 8 * k, true)
		ci.draw_circle(hand, 9 * k, Color.WHITE, true, -1, true)
		ci.draw_arc(hand, 9 * k, 0, TAU, 20, INK, 3 * k, true)
	var eye := body - Vector2(0, h * 0.72)
	if mode == "clock":
		clock(ci, body - Vector2(0, h * 0.45), h * 0.48, v, false, true, not digital)
		if digital: text(ci, Levels.show("clock", int(round(v))), body - Vector2(0, h * 0.42), int(h * 0.3), INK, int(h * 0.07), Color.WHITE)
		eye = body - Vector2(0, h * 0.99)
	else:
		number(ci, int(v), body, h)
	for side in [-1, 1]:
		var p := eye + Vector2(side * 17 * k, 0)
		ci.draw_circle(p, 17 * k, INK, true, -1, true)
		ci.draw_circle(p, 13.5 * k, Color.WHITE, true, -1, true)
		if happy: ci.draw_arc(p + Vector2(0, 4 * k), 8 * k, PI, TAU, 14, INK, 4 * k, true)
		else: ci.draw_circle(p + Vector2(4 * k, 1 * k), 7 * k, INK, true, -1, true)

	var top := body - Vector2(0, h * (1.1 if mode == "clock" else 0.97))
	if mode == "num" and int(v) == 1: top.x += w * 0.12
	hat(ci, Save.wearing("hat"), top, k)

## Hats sit on the point p.
func hat(ci: CanvasItem, kind: String, p: Vector2, k: float) -> void:
	match kind:
		"cap":
			_shape(ci, p, k, [[-32, 4], [-30, -16], [-16, -32], [10, -32], [26, -16], [28, -4], [56, 0], [56, 8], [-32, 8]], Color("e8334a"))
			ci.draw_circle(p + Vector2(-3, -32) * k, 5 * k, INK, true, -1, true)
		"party":
			_shape(ci, p, k, [[-26, 6], [0, -64], [26, 6]], Color("b05cff"))
			for q in [[-8, -10], [9, -4], [2, -30]]: ci.draw_circle(p + Vector2(q[0], q[1]) * k, 5 * k, Color("ffe14d"), true, -1, true)
			ci.draw_circle(p + Vector2(0, -64) * k, 10 * k, Color("ff7ab8"), true, -1, true)
		"crown":
			_shape(ci, p, k, [[-36, 6], [-40, -36], [-19, -16], [0, -46], [19, -16], [40, -36], [36, 6]], Color("ffc21f"))
			for x in [-20, 0, 20]: ci.draw_circle(p + Vector2(x, -4) * k, 5 * k, Color("e8334a"), true, -1, true)
		"wizard":
			_shape(ci, p, k, [[-26, 0], [-8, -46], [22, -72], [12, -44], [26, 0]], Color("3d4fd1"))
			_shape(ci, p, k, [[-50, 6], [-26, -6], [26, -6], [50, 6]], Color("3d4fd1"))
			ci.draw_colored_polygon(Btn.star(p + Vector2(2, -26) * k, 11 * k), Color("ffe14d"))
		"bow":
			_shape(ci, p, k, [[0, -8], [-38, -30], [-38, 14]], Color("ff7ab8"))
			_shape(ci, p, k, [[0, -8], [38, -30], [38, 14]], Color("ff7ab8"))
			ci.draw_circle(p + Vector2(0, -8) * k, 10 * k, Color("e8334a"), true, -1, true)

func _shape(ci: CanvasItem, p: Vector2, k: float, pts: Array, c: Color) -> void:
	var a := PackedVector2Array()
	for q in pts: a.append(p + Vector2(q[0], q[1]) * k)
	ci.draw_colored_polygon(a, c)
	a.append(a[0])
	ci.draw_polyline(a, INK, 5 * k, true)

## Trails follow behind the runner. foot is the shoe point.
func trail(ci: CanvasItem, foot: Vector2, h: float, phase: float) -> void:
	var kind := Save.wearing("trail")
	if kind == "": return
	for i in range(1, 9):
		var x := foot.x - h * 0.3 - i * 30.0
		var y := foot.y - h * 0.62 + (0.0 if calm() else sin(phase * 0.7 + i * 0.9) * 12)
		var a := 1.0 - i / 9.0
		match kind:
			"rainbow":
				for c in 5: ci.draw_line(Vector2(x, y - 24 + c * 12), Vector2(x + 31, y - 24 + c * 12), Color(Color.from_hsv(c * 0.17, 0.75, 1), a), 12)
			"stars": ci.draw_colored_polygon(Btn.star(Vector2(x, y + (i % 3 - 1) * 26), 20 - i), Color(1, 0.88, 0.3, a))
			"bubbles":
				ci.draw_circle(Vector2(x, y + (i % 3 - 1) * 28), 18 - i, Color(1, 1, 1, a * 0.45), true, -1, true)
				ci.draw_arc(Vector2(x, y + (i % 3 - 1) * 28), 18 - i, 0, TAU, 20, Color(0.1, 0.5, 0.9, a), 3, true)

## The silly monster that holds every sixth gate.
func monster(ci: CanvasItem, p: Vector2, level: int, dance: float) -> void:
	var c := Color(["7bd13f", "ff8ac2", "4ecbe0", "ffa53d"][(level / 6 - 1) % 4])
	var sway := sin(dance * 7) * 18
	var up := absf(sin(dance * 7)) * 26
	p += Vector2(sway, -up)
	for s in [-1, 1]:
		ci.draw_line(p + Vector2(s * 26, -30), p + Vector2(s * 32 - sway, up - 6), INK, 16, true)
		ci.draw_line(p + Vector2(s * 58, -84), p + Vector2(s * 92, -130 if dance > 0 else -58), INK, 16, true)
		ci.draw_circle(p + Vector2(s * 92, -132 if dance > 0 else -56), 13, c, true, -1, true)
		_shape(ci, p, 1.0, [[s * 24, -146], [s * 52, -190], [s * 52, -132]], Color("fff6df"))
	var body := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40
		body.append(p + Vector2(cos(a) * 72, -88 + sin(a) * 74 + sin(a * 10) * 4))
	ci.draw_colored_polygon(body, c)
	body.append(body[0])
	ci.draw_polyline(body, INK, 6, true)
	for q in [[-26, -112, 19], [26, -112, 19], [0, -138, 15]]:
		ci.draw_circle(p + Vector2(q[0], q[1]), q[2], Color.WHITE, true, -1, true)
		ci.draw_circle(p + Vector2(q[0] - 5, q[1] + 2), q[2] * 0.48, INK, true, -1, true)
	ci.draw_arc(p + Vector2(0, -78), 32, 0.15, PI - 0.15, 20, INK, 7, true)
	for x in [-14, 14]: _shape(ci, p, 1.0, [[x - 7, -50], [x + 7, -50], [x, -64]], Color.WHITE)

func scenery(ci: CanvasItem, size: Vector2, cam: float, mode: String, ground: float) -> void:
	if size.x < 50 or ground < 200: return
	var day := mode != "clock"
	if Save.on("contrast", false):
		ci.draw_rect(Rect2(Vector2.ZERO, size), Color("fffbea") if day else Color("e4e0ff"))
		ci.draw_rect(Rect2(0, ground, size.x, size.y - ground), Color("15132f"))
		return
	var top := Color("4fbcff") if day else Color("6a4fc4")
	var low := Color("d9f6ff") if day else Color("ffc08a")
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, ground), Vector2(0, ground)]), PackedColorArray([top, top, low, low]))
	var sun := Vector2(size.x * 0.8, ground * (0.5 if day else 0.78))
	ci.draw_circle(sun, 92, Color(1, 1, 1, 0.22), true, -1, true)
	ci.draw_circle(sun, 68, Color("fff0a0") if day else Color("ff7a5c"), true, -1, true)
	for i in 5:
		var x := fposmod(i * 430.0 - (0.0 if calm() else cam * 0.08), size.x + 500) - 200
		var y := 200.0 + (i * 83) % 150
		for q in [[0, 0, 34], [38, -16, 42], [84, -4, 34], [44, 12, 34]]:
			ci.draw_circle(Vector2(x + q[0], y + q[1]), q[2], Color(1, 1, 1, 0.85 if day else 0.35), true, -1, true)
	var cols := [Color("9fe08a"), Color("5cc46a")] if day else [Color("a55a9c"), Color("5d3f8c")]
	for l in 2:
		var pts := PackedVector2Array([Vector2(0, ground)])
		var speed := 0.18 + l * 0.22
		var x := 0.0
		while x <= size.x + 24:
			var wx := x + cam * speed
			pts.append(Vector2(x, minf(ground - 6, ground - 95 + l * 45 - sin(wx * 0.0052 + l * 2) * 42 - sin(wx * 0.011) * 16)))
			x += 24
		pts.append(Vector2(x - 24, ground))
		ci.draw_colored_polygon(pts, cols[l])
	var first := int(floor(cam * 0.6 / 330.0))
	for i in range(first - 1, first + int(size.x / 330) + 3):
		var x := i * 330.0 - cam * 0.6 + posmod(i * 97, 120)
		var th := 80.0 + posmod(i * 53, 50)
		ci.draw_line(Vector2(x, ground), Vector2(x, ground - th), Color("8a5a3c") if day else Color("3a2560"), 14)
		var leaf := Color("2f9e57") if day else Color("432f73")
		ci.draw_circle(Vector2(x, ground - th - 20), 44, leaf, true, -1, true)
		ci.draw_circle(Vector2(x - 12, ground - th - 32), 24, leaf.lightened(0.14), true, -1, true)
	# The track: a giant ruler by day, a paved street for clocks
	ci.draw_rect(Rect2(0, ground, size.x, size.y - ground), Color("ffcf4d") if day else Color("3b3a68"))
	ci.draw_rect(Rect2(0, ground, size.x, 9), INK)
	var step := 40.0
	var n := int(floor(cam / step))
	for i in range(n, n + int(size.x / step) + 2):
		var x := i * step - cam
		if day:
			var tall := 46 if posmod(i, 10) == 0 else (34 if posmod(i, 5) == 0 else 22)
			ci.draw_line(Vector2(x, ground + 8), Vector2(x, ground + 8 + tall), INK, 4)
		elif posmod(i, 3) == 0:
			ci.draw_line(Vector2(x, ground + 30), Vector2(x + 62, ground + 30), Color("ffd98a"), 8)
