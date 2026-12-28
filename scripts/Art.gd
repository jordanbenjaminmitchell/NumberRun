extends Node
## Shared drawing: painted digits, clock faces, characters and scenery.
const INK := Color("2a2622")
const CREAM := Color("fbf3e0")
const SCRAPS := ["c4472d", "e9b23b", "2f5d8a", "4e7f4b", "fbf3e0", "b0476a"]
const NAMES := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "clock"]
const BASE := {"0": "7a3e5d", "1": "c4472d", "2": "2f6f8f", "3": "4e7f4b", "4": "e07a2f", "5": "b0476a",
	"6": "2a7f7a", "7": "d99a2b", "8": "4a4e8a", "9": "8a5a3a", "clock": "fbf3e0"}
## Letters walk along with the numbers in the reading world.
const LETTERS := ["A", "B", "C"]
const HUES := {"A": "2f6f9f", "B": "e07a2f", "C": "4e7f4b"}
const S := 512
const FULL := Rect2i(0, 0, S, S)
const PLUS := Color("2f5d8a")
const LESS := Color("d9692a")
## Shoes are either the plain pair in another color, or a pair with its own picture.
const SHOES := {"": "c4472d", "blue": "2f5d8a", "gold": "e9b23b", "green": "4e7f4b", "rainbow": "b0476a"}
## Big words and all numbers are cut out. Small words use a face made for new readers.
var font: Font = load("res://fonts/Grandstander-Black.ttf")
var read: Font = load("res://fonts/Andika-Bold.ttf")
var cards := {}
var boxes: Dictionary
var masks := {}
var gloss := {}
var pics := {}
## Player two borrows a different outfit in two-player games
var outfit := {}
var edges := {}
var paint := {}
var tex := {}

func _ready() -> void:
	boxes = JSON.parse_string(FileAccess.get_file_as_string("res://art/boxes.json"))
	for n in NAMES + LETTERS:
		masks[n] = _img("res://art/mask_%s.png" % n)
		edges[n] = _img("res://art/edge_%s.png" % n)
		gloss[n] = _img("res://art/gloss_%s.png" % n)
	for n in LETTERS:
		paint[n] = Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
		compose(n)
	load_paint()

## Each player has painted their own numbers.
func load_paint() -> void:
	DirAccess.make_dir_recursive_absolute(Save.folder() + "paint")
	for n in NAMES:
		var path: String = Save.paint_path(n)
		var p: Image = null
		if FileAccess.file_exists(path): p = Image.load_from_file(path)
		if p == null or p.get_size() != Vector2i(S, S): p = Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
		p.convert(Image.FORMAT_RGBA8)
		paint[n] = p
		compose(n)

## Spring and fall share these with the meadow.
const SAME := {spring_sky = "meadow_sky", spring_far = "meadow_far", spring_ground = "meadow_ground", fall_ground = "meadow_ground"}
func pic(n: String) -> Texture2D:
	n = SAME.get(n, n)
	if not pics.has(n): pics[n] = load("res://art/%s.png" % n)
	return pics[n]

## World pictures are big. Let go of the old ones once a few worlds have been visited.
func tidy_pics() -> void:
	var big_ones: Array = pics.keys().filter(func(n): return n.ends_with("_sky") or n.ends_with("_far") or n.ends_with("_mid") or n.ends_with("_near") or n.ends_with("_ground"))
	if big_ones.size() > 12: for n in big_ones: pics.erase(n)

func wearing(slot: String) -> String:
	return outfit.get(slot, Save.wearing(slot))

func ball(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	ci.draw_texture_rect(pic("ball"), Rect2(p - Vector2(r, r) * 1.15, Vector2(r, r) * 2.3), false, c)

## A wooden ladder with its first rung at a and its last at b. Every tenth rung (or whichever `strong` says) is darker, to help counting.
## `past` is how far the rails go on beyond the last rungs.
const RAIL := Color("a4512e")
const RUNG := Color("f0c468")
const TENTH := Color("d9692a")
func ladder(ci: CanvasItem, a: Vector2, b: Vector2, wide: float, parts: int, past := 0.0, strong := 0) -> void:
	if a.distance_to(b) < 2: return
	var u := (b - a).normalized()
	var n := Vector2(-u.y, u.x)
	var gap := a.distance_to(b) / parts
	var thick := minf(wide * 0.2, gap * 0.42)
	var rail := maxf(5, wide * 0.17)
	var slab := func(p: Vector2, q: Vector2, w: float, c: Color):
		var m := (q - p).normalized().orthogonal() * w / 2
		ci.draw_colored_polygon(PackedVector2Array([p + m, q + m, q - m, p - m]), c)
		for e in [m, -m]: ci.draw_line(p + e, q + e, c, 1.2, true)
	var low := Vector2(3, 6)
	var ends := [a - u * (past + thick / 2), b + u * (past + thick / 2)]
	for s in [-1, 1]: slab.call(ends[0] + n * s * wide / 2 + low, ends[1] + n * s * wide / 2 + low, rail, Color(INK, 0.25))
	for i in parts + 1:
		var c := a.lerp(b, i / float(parts))
		slab.call(c - n * wide / 2 + low, c + n * wide / 2 + low, thick, Color(INK, 0.25))
		var tint := TENTH if strong and i % strong == 0 else RUNG
		slab.call(c - n * wide / 2, c + n * wide / 2, thick, tint.darkened(0.22))
		slab.call(c - n * wide / 2 + u * thick * 0.14, c + n * wide / 2 + u * thick * 0.14, thick * 0.62, tint)
	for s in [-1, 1]:
		slab.call(ends[0] + n * s * wide / 2, ends[1] + n * s * wide / 2, rail, RAIL)
		slab.call(ends[0] + n * s * wide / 2 - n * rail * 0.18, ends[1] + n * s * wide / 2 - n * rail * 0.18, rail * 0.3, RAIL.lightened(0.22))

func shadow(ci: CanvasItem, p: Vector2, w: float, a := 1.0) -> void:
	ci.draw_texture_rect(pic("shadow"), Rect2(p.x - w / 2, p.y - w * 0.12, w, w * 0.24), false, Color(1, 1, 1, a))

## A pointed star cut from yellow paper, with a little shadow.
func star(ci: CanvasItem, p: Vector2, r: float, on := true) -> void:
	if r < 2: return
	ci.draw_colored_polygon(Btn.star(p + Vector2(1, r * 0.1), r), Color(0.13, 0.09, 0.12, 0.28))
	ci.draw_colored_polygon(Btn.star(p, r), Color("e9b23b") if on else Color("c9bfa8"))

## A glow for the pieces that help: a ring of paper sun rays.
func halo(ci: CanvasItem, p: Vector2, r: float) -> void:
	var t := 0.0 if calm() else Time.get_ticks_msec() * 0.0006
	for i in 16:
		var a := TAU * i / 16 + t
		var d := Vector2.from_angle(a)
		var n := Vector2(-d.y, d.x) * r * 0.1
		ci.draw_colored_polygon(PackedVector2Array([p + d * r * 0.7 - n, p + d * r * 0.7 + n, p + d * r * 1.16]), Color("e9b23b"))
	ci.draw_colored_polygon(snipped(p, r * 0.86, 18), Color("f6d68a"))

func _img(path: String) -> Image:
	var i: Image = load(path).get_image()
	if i.is_compressed(): i.decompress()
	i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8)
	return i

## Bake the paint into the picture used everywhere in the game.
func compose(n: String) -> void:
	var c := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	c.fill(Color(BASE[n] if BASE.has(n) else HUES[n]))
	c.blend_rect(paint[n], FULL, Vector2i.ZERO)
	var out := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	out.blit_rect_mask(c, masks[n], FULL, Vector2i.ZERO)
	out.blend_rect(gloss[n], FULL, Vector2i.ZERO)
	out.blend_rect(edges[n], FULL, Vector2i.ZERO)
	out.generate_mipmaps()
	if tex.has(n): tex[n].set_image(out)
	else: tex[n] = ImageTexture.create_from_image(out)

func keep(n: String) -> void:
	compose(n)
	paint[n].save_png(Save.paint_path(n))

## Words sit on paper. A wide edge means the words float over scenery, so they get their own strip of paper.
func text(ci: CanvasItem, s: String, at: Vector2, size: int, color := Color.WHITE, edge := 0, _edge_color := INK) -> void:
	if ci is Btn: ci.drawn(s)
	var f := font if size >= 36 or has_digit(s) else read
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if edge >= 16:
		var pad := size * 0.42
		panel(ci, Rect2(at.x - w / 2 - pad, at.y - size * 0.66, w + pad * 2, size * 1.32), CREAM)
		color = INK
	elif color == Color.WHITE: color = CREAM
	var drop := size * (0.33 if f == font else 0.36)
	ci.draw_string(f, at + Vector2(-w / 2, drop), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## A name cut out letter by letter, each on its own scrap of cream paper. at is the middle. Gives back the width.
func cut_title(ci: CanvasItem, words: String, at: Vector2, size: int, t: float) -> float:
	var total := 0.0
	var gap := size * 0.05
	for ch in words: total += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + (gap if ch != " " else 0.0)
	var x := at.x - total / 2
	for i in words.length():
		var ch := words[i]
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if ch != " ":
			var lift := 0.0 if calm() else sin(t * 1.6 - i * 0.5) * size * 0.04
			var base := Vector2(-w / 2, size * 0.33)
			ci.draw_set_transform(Vector2(x + w / 2, at.y + lift), sin(i * 2.3) * 0.07)
			ci.draw_string_outline(font, base + Vector2(3, 6) * size / 78.0, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.21), Color(0.13, 0.09, 0.12, 0.3))
			ci.draw_string_outline(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.21), CREAM)
			ci.draw_string(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(["c4472d", "2f5d8a", "4e7f4b", "d9692a", "7a3e5d"][i % 5]))
			ci.draw_set_transform(Vector2.ZERO)
		x += w + (gap if ch != " " else 0.0)
	return total

static func has_digit(s: String) -> bool:
	for ch in s: if ch >= "0" and ch <= "9": return true
	return false

## Blue rounded squares add. Orange circles take away. Shape, color and sign all say the same thing.
func piece(ci: CanvasItem, r: Rect2, plus: bool, faded := false, flat := 0) -> void:
	if flat == 0:
		ci.draw_texture_rect(pic(("plus" if plus else "minus") + ("_off" if faded else "")), r.grow(r.size.x * 0.045), false, Color(1, 1, 1, 0.6) if faded else Color.WHITE)
		return
	var c := Color("8d867b") if faded else (PLUS if plus else LESS)
	if plus: panel(ci, r, c)
	else:
		for q in [[Vector2(1, 4), Color(0.13, 0.09, 0.12, 0.28)], [Vector2.ZERO, c]]:
			var k: float = r.size.y / 2
			ci.draw_rect(Rect2(r.position + q[0] + Vector2(k, 0), r.size - Vector2(k * 2, 0)), q[1])
			for x in [r.position.x + k, r.end.x - k]: ci.draw_circle(Vector2(x, r.position.y + k) + q[0], k, q[1], true, -1, true)

func big() -> float:
	return 1.25 if Save.on("bigtext", false) else 1.0

func calm() -> bool:
	return Save.on("calm", false)

## A cut paper card with a shadow. Thin things get a plain strip.
func panel(ci: CanvasItem, r: Rect2, color: Color, _radius := 0, _border := 0, lift := true) -> void:
	if minf(r.size.x, r.size.y) < 66 and maxf(r.size.x, r.size.y) < 90 and minf(r.size.x, r.size.y) >= 20:
		var q := PackedVector2Array([r.position + Vector2(1, 2), Vector2(r.end.x - 2, r.position.y), r.end - Vector2(0, 2), Vector2(r.position.x + 2, r.end.y)])
		if lift: ci.draw_colored_polygon(PackedVector2Array([q[0] + Vector2(1, 4), q[1] + Vector2(1, 4), q[2] + Vector2(1, 4), q[3] + Vector2(1, 4)]), Color(0.13, 0.09, 0.12, 0.28))
		ci.draw_colored_polygon(q, color)
		return
	if minf(r.size.x, r.size.y) < 40:
		if lift: ci.draw_rect(Rect2(r.position + Vector2(1, 3), r.size), Color(0.13, 0.09, 0.12, 0.28))
		ci.draw_rect(r, color)
		return
	var key := color.to_html() + str(lift)
	if not cards.has(key):
		var b := StyleBoxTexture.new()
		b.texture = pic("card" if lift else "card_flat")
		b.set_texture_margin_all(34)
		b.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		b.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		b.expand_margin_left = 14
		b.expand_margin_top = 12
		b.expand_margin_right = 18
		b.expand_margin_bottom = 20
		b.modulate_color = color
		cards[key] = b
	ci.draw_style_box(cards[key], r)

func number_width(v: int, h: float) -> float: return signs_width(str(v), h)
func signs_width(s: String, h: float) -> float:
	var w := 0.0
	for ch in s: w += (boxes[ch][2] - boxes[ch][0]) * h / 456.0
	return w - (s.length() - 1) * h * 0.05

## The crew as avatars. A player with one of these has a face below zero: -1 is the lion with Jack, and the lemur is -8.
## name, the middle of the body, the eyes, where a hat sits, and how wide the head is, in the pixels of art/av_N.png.
const CREW := [["Liam and Jack", 152, 90, 34, 110], ["Ezra", 140, 164, 60, 215], ["Mako", 153, 135, 62, 220], ["Omi", 208, 133, 50, 200], ["Opi", 134, 195, 85, 215], ["Lizzy", 189, 155, 70, 210], ["Lemur", 142, 75, 35, 100]]

static func crew_of(v: int) -> Array: return CREW[mini(-v, CREW.size()) - 1]
## Everybody who can be picked as a face.
const CREW_FACES := [-1, -2, -3, -4, -5, -6, -8]

## Painted number standing on the point "foot". Below zero it is somebody from the crew.
func number(ci: CanvasItem, v: int, foot: Vector2, h: float) -> void:
	if v >= 0: return signs(ci, str(v), foot, h)
	var tx := pic("av_%d" % -v)
	var z := tx.get_size() * minf(h * 1.32 / tx.get_height(), h * 1.4 / tx.get_width())
	ci.draw_texture_rect(tx, Rect2(foot + Vector2(-z.x / 2, h * 0.12 - z.y), z), false)

## The same crew on their feet: they bob, hop, and wear what was bought in the shop. Shoes stay their own.
func critter(ci: CanvasItem, v: int, foot: Vector2, h: float, phase: float, air: bool, happy: bool) -> void:
	var q: Array = crew_of(v)
	var tx := pic("av_%d" % -v)
	var s := h * 1.32 / tx.get_height()
	var k := h / 150.0
	var up := absf(sin(phase)) * 6 * k
	var lean := sin(phase) * 0.045 + (0.05 if happy else 0.0) * sin(phase * 2)
	var at := func(x: float, y: float) -> Vector2: return Vector2(x - q[1], y - tx.get_height()) * s
	ci.draw_set_transform_matrix(ci.get_meta("base", Transform2D.IDENTITY) * Transform2D(lean, Vector2(1, 1.04 if air else 1.0), 0, foot - Vector2(0, up)))
	var big: float = q[4] * s / 100.0
	on_back(ci, wearing("back"), at.call(q[1] - q[4] * 0.4, tx.get_height() * 0.62), k)
	ci.draw_texture_rect(tx, Rect2(at.call(0, 0), tx.get_size() * s), false)
	on_face(ci, wearing("face"), at.call(q[1], q[2]), big * 1.05)
	hat(ci, wearing("hat"), at.call(q[1], q[3]), big)
	ci.draw_set_transform_matrix(ci.get_meta("base", Transform2D.IDENTITY))

func signs(ci: CanvasItem, s: String, foot: Vector2, h: float) -> void:
	var x := foot.x - signs_width(s, h) / 2
	for ch in s:
		var b: Array = boxes[ch]
		var w: float = (b[2] - b[0]) * h / 456.0
		ci.draw_texture_rect_region(tex[ch], Rect2(x, foot.y - h, w, h), Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]))
		x += w - h * 0.05

func clock(ci: CanvasItem, c: Vector2, r: float, v: float, labels := false, minutes := true, hands := true) -> void:
	if labels and minutes:
		for q in [[Vector2(2, 6), Color(0.13, 0.09, 0.12, 0.28)], [Vector2.ZERO, CREAM]]: ci.draw_colored_polygon(snipped(c + q[0], r * 1.42, 22), q[1])
	var k := r / 224.0
	ci.draw_texture_rect(tex["clock"], Rect2(c - Vector2(S, S) * k / 2, Vector2(S, S) * k), false)
	for i in 12:
		var a := TAU * i / 12 - PI / 2
		var d := Vector2(cos(a), sin(a))
		if labels:
			text(ci, str(i if i else 12), c + d * r * 0.73, int(r * 0.27), INK)
			if minutes: text(ci, str(i * 5) if i else "0", c + d * r * 1.22, int(r * 0.2), Color("7a3e5d"))
		elif hands: ci.draw_line(c + d * r * 0.76, c + d * r * 0.88, INK, r * (0.08 if i % 3 == 0 else 0.045), true)
	if not hands: return
	_hand(ci, c, TAU * v / 720.0 - PI / 2, r * 0.42, r * 0.13, Color("c4472d"))
	_hand(ci, c, TAU * v / 60.0 - PI / 2, r * 0.68, r * 0.085, Color("2f5d8a"))
	ci.draw_circle(c, r * 0.085, INK, true, -1, true)

## A circle cut with scissors.
static func snipped(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n: p.append(c + Vector2.from_angle(TAU * i / n) * r * (1.0 + 0.012 * ((i * 7) % 3 - 1)))
	return p

func _hand(ci: CanvasItem, c: Vector2, a: float, l: float, w: float, color: Color) -> void:
	var d := Vector2.from_angle(a)
	var n := Vector2(-d.y, d.x) * w / 2
	var p := PackedVector2Array([c - d * w - n, c - d * w + n, c + d * l + n * 0.8, c + d * (l + w), c + d * l - n * 0.8])
	var sh := PackedVector2Array()
	for q in p: sh.append(q + Vector2(1, 2))
	ci.draw_colored_polygon(sh, Color(0.13, 0.09, 0.12, 0.25))
	ci.draw_colored_polygon(p, color)

## The whole character. foot is where the shoes touch the ground.
func runner(ci: CanvasItem, mode: String, v: float, foot: Vector2, h: float, phase: float, air := false, happy := false) -> void:
	if calm(): phase *= 0.5
	if v < 0 and mode == "num": return critter(ci, int(v), foot, h, phase, air, happy)
	var k := h / 150.0
	var leg := 34.0 * k
	var bob := absf(sin(phase)) * 5 * k
	var body := foot - Vector2(0, leg + bob)
	var digital := mode == "digital"
	if digital: mode = "clock"
	var who: String = LETTERS[int(v) % 3] if mode == "abc" else str(int(v))
	var w := h * 0.9 if mode == "clock" else signs_width(who, h)
	var spread := minf(w * 0.2, 26 * k)
	var kind := wearing("shoes")
	var sc := Color(SHOES.get(kind, "c4472d"))
	if kind == "rainbow": sc = Color.from_hsv(fposmod(phase * 0.05, 1), 0.55, 0.85)
	on_back(ci, wearing("back"), body + Vector2(-w * 0.26, -h * 0.45), k)
	for side in [-1, 1]:
		var sw := sin(phase + (PI if side > 0 else 0.0))
		if air: sw = side * 0.8
		var hip := body + Vector2(side * spread, -14 * k)
		var up := maxf(0, cos(phase + (PI if side > 0 else 0.0))) * 14 * k
		var shoe := foot + Vector2(side * spread + sw * 24 * k, -up - (12 * k if air else 0.0))
		ci.draw_line(hip, shoe + Vector2(0, -9 * k), INK, 7 * k, true)
		ci.draw_texture_rect(pic("shoe" if SHOES.has(kind) else "shoe_" + kind), Rect2(shoe + Vector2(-22, -26) * k, Vector2(51, 34) * k), false, sc if SHOES.has(kind) else Color.WHITE)
		var sh := body + Vector2(side * w * (0.06 if who == "1" and mode != "clock" else 0.3), -h * 0.42)
		var hand := body + Vector2(side * (w / 2 + 20 * k), -h * 0.42 + (-34.0 if air or happy else 20.0 - sw * 16) * k)
		ci.draw_line(sh, hand, INK, 6.5 * k, true)
		ci.draw_texture_rect(pic("mitt"), Rect2(hand - Vector2(15, 14) * k, Vector2(30, 30) * k), false)
	var eye := body - Vector2(0, h * 0.72)
	if mode == "clock":
		clock(ci, body - Vector2(0, h * 0.45), h * 0.48, v, false, true, not digital)
		if digital: text(ci, Levels.show("clock", int(round(v))), body - Vector2(0, h * 0.42), int(h * 0.3), INK)
		eye = body - Vector2(0, h * 0.97)
	else:
		signs(ci, who, body, h)
	for side in [-1, 1]:
		ci.draw_texture_rect(pic("eye_happy" if happy else "eye"), Rect2(eye + Vector2(side * 14.5 - 19, -19) * k, Vector2(38, 38) * k), false)
	on_face(ci, wearing("face"), eye, k)
	hat(ci, wearing("hat"), body - Vector2(0, h * (1.1 if mode == "clock" else 0.95)), k)

## Hats sit on the point p. Every hat picture is 200 by 190 and rests on (100, 160).
func hat(ci: CanvasItem, kind: String, p: Vector2, k: float) -> void:
	if kind != "": ci.draw_texture_rect(pic("hat_" + kind), Rect2(p - Vector2(100, 158) * 0.62 * k, Vector2(200, 190) * 0.62 * k), false)

## Glasses and noses, centered between the eyes.
func on_face(ci: CanvasItem, kind: String, p: Vector2, k: float) -> void:
	if kind != "": ci.draw_texture_rect(pic("face_" + kind), Rect2(p - Vector2(90, 50) * 0.62 * k, Vector2(180, 110) * 0.62 * k), false)

## Things worn on the back go behind the body, on the side away from the direction of travel.
func on_back(ci: CanvasItem, kind: String, p: Vector2, k: float) -> void:
	if kind != "": ci.draw_texture_rect(pic("back_" + kind), Rect2(p - Vector2(200, 120) * 0.62 * k, Vector2(240, 240) * 0.62 * k), false)

## Trails follow behind the runner. foot is the shoe point.
func trail(ci: CanvasItem, foot: Vector2, h: float, phase: float) -> void:
	var kind := wearing("trail")
	if kind == "": return
	for i in range(8, 0, -1):
		var x := foot.x - h * 0.3 - i * 30.0
		var y := foot.y - h * 0.5 + (0.0 if calm() else sin(phase * 0.7 + i * 0.9) * 12)
		bit(ci, kind, Vector2(x, y + (0 if kind == "rainbow" else (i % 3 - 1) * 28)), i, 1.0 - i / 9.0, phase)

## One piece of a trail. i counts away from the runner.
func bit(ci: CanvasItem, kind: String, p: Vector2, i: int, a := 1.0, phase := 0.0) -> void:
	var c := Color(SCRAPS[i % 6], a)
	var r := 19.0 - i
	match kind:
		"rainbow": for q in 5: ci.draw_rect(Rect2(p + Vector2(-2, -30 + q * 12), Vector2(33, 13)), Color(["c4472d", "e07a2f", "e9b23b", "4e7f4b", "2f5d8a"][q], a))
		"stars": ci.draw_colored_polygon(Btn.star(p, r + 1), Color("e9b23b", a))
		"bubbles":
			ci.draw_circle(p, r, Color(0.8, 0.93, 0.96, a * 0.4), true, -1, true)
			ci.draw_arc(p, r * 0.86, 0.3, 2.2, 12, Color(Color("f59fc0"), a * 0.6), 3, true)
			ci.draw_arc(p, r * 0.86, 2.9, 5.0, 12, Color(Color("7cc4ee"), a * 0.6), 3, true)
			ci.draw_arc(p, r, 0, TAU, 22, Color(1, 1, 1, a * 0.95), 2.4, true)
			ci.draw_arc(p, r * 0.66, PI * 1.1, PI * 1.42, 6, Color(1, 1, 1, a), 3.4, true)
		"hearts":
			var pts := PackedVector2Array()
			for q in 20:
				var t := TAU * q / 20
				pts.append(p + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * r / 15)
			ci.draw_colored_polygon(pts, Color("c4472d" if i % 2 else "e4848e", a))
		"leaves":
			var d := Vector2.from_angle(i * 1.3 + phase * 0.1) * r * 1.2
			var n := Vector2(-d.y, d.x) * 0.42
			ci.draw_colored_polygon(PackedVector2Array([p - d, p + n, p + d, p - n]), Color(["4e7f4b", "d9692a", "d99a2b"][i % 3], a))
		"snow":
			for q in 3:
				var d := Vector2.from_angle(q * PI / 3 + phase * 0.05) * r
				ci.draw_line(p - d, p + d, Color(CREAM, a), 5, true)
		"fire":
			for q in [[1.5, "c4472d"], [1.0, "e07a2f"], [0.55, "e9b23b"]]: ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 1.4, -4) * q[0], p + Vector2(0, -r * 0.8) * q[0], p + Vector2(r * 0.9, 0) * q[0], p + Vector2(0, r * 0.8) * q[0]]), Color(q[1], a))
		"notes":
			var n := Color("2f5d8a" if i % 2 else "7a3e5d", a)
			ci.draw_colored_polygon(snipped(p + Vector2(-4, r * 0.6), r * 0.55, 9), n)
			ci.draw_rect(Rect2(p + Vector2(r * 0.55 - 7, -r), Vector2(5, r * 1.6)), n)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.55 - 7, -r), p + Vector2(r * 0.55 + 9, -r * 0.6), p + Vector2(r * 0.55 + 7, -r * 0.1), p + Vector2(r * 0.55 - 5, -r * 0.5)]), n)
		"paint":
			ci.draw_colored_polygon(snipped(p, r, 11), c)
			ci.draw_colored_polygon(snipped(p + Vector2(r * 1.1, r * 0.7), r * 0.35, 7), c)
			ci.draw_colored_polygon(snipped(p + Vector2(-r * 0.6, -r * 1.1), r * 0.28, 7), c)
		"confetti": for q in 3: _scrap(ci, p + Vector2(q * 11 - 11, (q % 2) * 22 - 11), phase * 0.4 + i + q, 9, Color(SCRAPS[(i + q) % 6], a))

## The beast that holds every sixth gate. p is on the ground. dance is 0 while it waits.
func monster(ci: CanvasItem, p: Vector2, world: String, dance: float, tall := 236.0) -> void:
	var up := absf(sin(dance * 7)) * 30
	var turn := sin(dance * 7) * 0.13 if dance > 0 else (0.0 if calm() else sin(Time.get_ticks_msec() * 0.0016) * 0.015)
	shadow(ci, p, tall * 0.92 - up)
	ci.draw_set_transform(p - Vector2(0, up), turn)
	ci.draw_texture_rect(pic("monster_" + world), Rect2(-tall / 2, -tall * 0.972, tall, tall), false)
	ci.draw_set_transform(Vector2.ZERO)

func buddy(ci: CanvasItem, foot: Vector2, world: String, h := 92.0, tilt := 0.0) -> void:
	ci.draw_set_transform(foot, tilt)
	ci.draw_texture_rect(pic("buddy_" + world), Rect2(-h * 0.47, -h * 0.97, h * 0.94, h * 1.034), false)
	ci.draw_set_transform(Vector2.ZERO)

## Painted layers slide at different speeds. The top of the track is at height ground.
func scenery(ci: CanvasItem, size: Vector2, cam: float, world: String, ground: float, sky := "") -> void:
	if size.x < 50 or ground < 200: return
	if Save.on("contrast", false):
		ci.draw_rect(Rect2(Vector2.ZERO, size), Color("fffbea") if world != "town" else Color("e6eef2"))
		ci.draw_rect(Rect2(0, ground, size.x, size.y - ground), Color("1d1a18"))
		return
	var k := maxf(size.x / 1600, ground / 800)
	ci.draw_texture_rect(pic((sky if sky != "" else world) + "_sky"), Rect2(0, minf(0, (ground - 900 * k) * 0.3), 1600 * k, 900 * k), false)
	var still := calm()
	_strip(ci, world + "_far", cam * (0.0 if still else 0.1), ground + 6, size.x)
	_strip(ci, world + "_mid", cam * 0.32, ground + 6, size.x)
	_strip(ci, world + "_near", cam, ground + 4, size.x)
	var t := pic(world + "_ground")
	var h := maxf(300, size.y - ground)
	var x := -fposmod(cam, 2048)
	while x < size.x:
		ci.draw_texture_rect(t, Rect2(x, ground, 2048, h), false)
		x += 2048
	if not still: _weather(ci, size, cam, world, ground)

func _strip(ci: CanvasItem, n: String, off: float, bottom: float, w: float) -> void:
	var x := -fposmod(off, 2048)
	while x < w:
		ci.draw_texture(pic(n), Vector2(x, bottom - 460))
		x += 2048

## Scraps of paper drift through every world.
func _weather(ci: CanvasItem, size: Vector2, cam: float, world: String, ground: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in 18:
		var a := fposmod(i * 0.618, 1.0)
		var b := fposmod(i * 0.377 + 0.2, 1.0)
		var x := fposmod(a * size.x * 1.3 - cam * (0.3 + b * 0.4) + sin(t + i) * 26, size.x + 60) - 30
		var fall := Vector2(x, fposmod(b * ground + t * (30 + a * 34), ground))
		match world:
			"snow": ci.draw_colored_polygon(snipped(fall, 3.5 + a * 4, 6), CREAM)
			"ocean": ci.draw_colored_polygon(snipped(Vector2(x, ground - fall.y), 4 + a * 7, 8), Color(0.75, 0.9, 0.86, 0.4))
			"meadow", "farm": if i < 9: _scrap(ci, fall, t + i, 7, Color(["fbf3e0", "e9b23b", "e4848e"][i % 3]) if world == "meadow" else Color(["d9a441", "e6bb62"][i % 2]))
			"spring": if i < 14: _scrap(ci, fall, t + i, 6, Color(["f3c3d2", "fbf3e0", "e4848e"][i % 3]))
			"fall": if i < 14: _scrap(ci, fall, t * 0.8 + i, 9, Color(["c4472d", "e07a2f", "e9b23b", "8a5a3a"][i % 4]))
			"candy": if i < 10: _scrap(ci, fall, t + i, 5, Color(["c4472d", "2a7f7a", "e9b23b", "fbf3e0"][i % 4]))
			"town": if i < 8: _scrap(ci, fall, t + i, 7, Color(["c9705a", "d9b45f", "8a5a3a"][i % 3]))
			"space": if i < 9: ci.draw_colored_polygon(Btn.star(Vector2(a * size.x, b * ground * 0.6), 4 + 3 * absf(sin(t * 1.2 + i)), 0.4, 4), Color("f6d68a"))

func _scrap(ci: CanvasItem, p: Vector2, t: float, r: float, c: Color) -> void:
	var d := Vector2.from_angle(t * 0.9) * r
	var n := Vector2(-d.y, d.x) * (0.25 + 0.6 * absf(sin(t * 1.7)))
	ci.draw_colored_polygon(PackedVector2Array([p - d, p + n, p + d, p - n]), c)
