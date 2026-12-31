extends RefCounted
## Cut paper: the look of the Mitchellaneous Games. Everything is drawn from here.
const INK := Color("2a2622")
const CREAM := Color("fbf3e0")
const RED := Color("c4472d")
const ORANGE := Color("d9692a")
const GOLD := Color("e9b23b")
const GREEN := Color("4e7f4b")
const BLUE := Color("2f5d8a")
const PURPLE := Color("6a4a86")
const PINK := Color("b0476a")
const TEAL := Color("2a7f7a")
const GREY := Color("8d867b")
const SHADE := Color(0.13, 0.09, 0.12, 0.28)
static var font: Font = load("res://alchemy/fonts/Grandstander-Black.ttf")
static var read: Font = load("res://alchemy/fonts/Andika-Bold.ttf")
static var calm := false
static var kept := {}
static var cards := {}

static func pic(n: String) -> Texture2D:
	if not kept.has(n):
		var at := "res://alchemy/art/%s.png" % n
		if not ResourceLoader.exists(at): at = "res://alchemy/art/%s.jpg" % n
		kept[n] = load(at) if ResourceLoader.exists(at) else null
		if kept[n] == null: push_warning("No picture: " + n)
	return kept[n]

## The pictures are let go when the game closes, so the rest of the app has the memory back.
static func let_go() -> void:
	kept.clear()
	cards.clear()

## Fits a picture into a box with its middle at c.
static func fit(q: CanvasItem, n: String, c: Vector2, box: Vector2, tint := Color.WHITE) -> void:
	var tx := pic(n)
	if tx == null: return
	var z := tx.get_size() * minf(box.x / tx.get_width(), box.y / tx.get_height())
	q.draw_texture_rect(tx, Rect2(c - z / 2, z), false, tint)

static func has_digit(s: String) -> bool:
	for ch in s: if ch >= "0" and ch <= "9": return true
	return false

static func face_for(s: String, size: int) -> Font: return font if size >= 34 or has_digit(s) else read

static func wide(s: String, size: int) -> float: return face_for(s, size).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## The largest size that still fits.
static func size_for(s: String, w: float, size: int, least := 14) -> int:
	while size > least and wide(s, size) > w: size -= 1
	return size

## One line of words with its middle at the point.
static func text(q: CanvasItem, s: String, at: Vector2, size: int, color := CREAM, on_paper := false) -> void:
	var f := face_for(s, size)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if on_paper:
		var pad := size * 0.45
		panel(q, Rect2(at.x - w / 2 - pad, at.y - size * 0.72, w + pad * 2, size * 1.44), CREAM)
		color = INK
	q.draw_string(f, at + Vector2(-w / 2, size * (0.33 if f == font else 0.36)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func left(q: CanvasItem, s: String, at: Vector2, size: int, color := INK) -> float:
	var f := face_for(s, size)
	q.draw_string(f, at + Vector2(0, size * (0.33 if f == font else 0.36)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## Words over more lines, made smaller until they fit. Gives back how high they are.
static func para(q: CanvasItem, s: String, r: Rect2, size: int, color := INK, middle := false, least := 16) -> float:
	var h := 0.0
	while true:
		h = read.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, size).y
		if h <= r.size.y or size <= least: break
		size -= 1
	q.draw_multiline_string(read, r.position + Vector2(0, read.get_ascent(size)), s, HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT, r.size.x, size, -1, color)
	return h

static func title(q: CanvasItem, words: String, at: Vector2, size: int, t: float) -> float:
	var total := 0.0
	var gap := size * 0.05
	for ch in words: total += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + (gap if ch != " " else 0.0)
	var x := at.x - total / 2
	for i in words.length():
		var ch := words[i]
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if ch != " ":
			var base := Vector2(-w / 2, size * 0.33)
			q.draw_set_transform(Vector2(x + w / 2, at.y + (0.0 if calm else sin(t * 1.6 - i * 0.5) * size * 0.04)), sin(i * 2.3) * 0.07)
			q.draw_string_outline(font, base + Vector2(3, 6) * size / 78.0, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.21), Color(0.13, 0.09, 0.12, 0.3))
			q.draw_string_outline(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.21), CREAM)
			q.draw_string(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, [RED, BLUE, GREEN, ORANGE, PURPLE][i % 5])
			q.draw_set_transform(Vector2.ZERO)
		x += w + (gap if ch != " " else 0.0)
	return total

## A torn card with a shadow. Thin things get a plain strip.
static func panel(q: CanvasItem, r: Rect2, color: Color, lift := true) -> void:
	if minf(r.size.x, r.size.y) < 56:
		if lift: q.draw_rect(Rect2(r.position + Vector2(1, 3), r.size), SHADE)
		q.draw_rect(r, color)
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
	q.draw_style_box(cards[key], r)

static func star_points(c: Vector2, r: float, inner := 0.5, n := 5, turn := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2: p.append(c + Vector2.from_angle(TAU * i / (n * 2) - PI / 2 + turn) * (r if i % 2 == 0 else r * inner))
	return p

static func star(q: CanvasItem, p: Vector2, r: float, on := true) -> void:
	q.draw_colored_polygon(star_points(p + Vector2(1, r * 0.1), r), SHADE)
	q.draw_colored_polygon(star_points(p, r), GOLD if on else Color("c9bfa8"))

## A circle cut with scissors.
static func snipped(c: Vector2, r: float, n := 14, flat := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n: p.append(c + Vector2.from_angle(TAU * i / n) * Vector2(r, r * flat) * (1.0 + 0.014 * ((i * 7) % 3 - 1)))
	return p

## A splash of paper: rounded drops around a middle. It is the same every time for the same number.
static func splat(c: Vector2, r: float, seed_n := 0, flat := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 26: p.append(c + Vector2.from_angle(TAU * i / 26) * Vector2(r, r * flat) * (0.8 + 0.2 * sin(i * 1.93 + seed_n * 1.7) * cos(i * 0.71 + seed_n)))
	return p

static func ring(q: CanvasItem, c: Vector2, r: float, color: Color, w: float, flat := 1.0, from := 0.0, to := TAU) -> void:
	if r < 2: return
	var p := PackedVector2Array()
	var n := maxi(6, int(36 * absf(to - from) / TAU))
	for i in n + 1: p.append(c + Vector2.from_angle(lerpf(from, to, i / float(n))) * Vector2(r, r * flat))
	q.draw_polyline(p, color, w, true)

static func shadow(q: CanvasItem, p: Vector2, w: float, a := 1.0) -> void:
	q.draw_texture_rect(pic("shadow"), Rect2(p.x - w / 2, p.y - w * 0.12, w, w * 0.24), false, Color(1, 1, 1, a))

static func dashes(q: CanvasItem, a: Vector2, b: Vector2, color: Color, w: float, size := 12.0) -> void: q.draw_dashed_line(a, b, color, w, size, true, true)

## The apprentice: one of the crew, in the wizard hat. foot is where the shoes stand.
const CREW := {1: ["Liam and Jack", 152, 34, 110], 2: ["Ezra", 140, 60, 215], 3: ["Mako", 144, 58, 222], 4: ["Omi", 208, 50, 200], 5: ["Opi", 134, 85, 215], 6: ["Lizzy", 150, 78, 216], 8: ["Lemur", 142, 35, 100]}
static func hero(q: CanvasItem, who: int, foot: Vector2, h: float, phase := 0.0, lean := 0.0, happy := false) -> void:
	var c: Array = CREW.get(who, CREW[1])
	var tx := pic("av_%d" % (who if CREW.has(who) else 1))
	var s := h * 1.2 / tx.get_height()
	var up := 0.0 if calm else absf(sin(phase)) * h * (0.14 if happy else 0.03)
	q.draw_set_transform(foot - Vector2(0, up), lean + (0.0 if calm else sin(phase) * 0.03), Vector2.ONE)
	q.draw_texture_rect(tx, Rect2(Vector2(-c[1], -tx.get_height()) * s, tx.get_size() * s), false)
	var k: float = c[3] * s / 100.0 * 0.62
	q.draw_texture_rect(pic("hat_wizard"), Rect2(Vector2(0, c[2] - tx.get_height()) * s - Vector2(100, 156) * k, Vector2(200, 190) * k), false)
	q.draw_set_transform(Vector2.ZERO)
