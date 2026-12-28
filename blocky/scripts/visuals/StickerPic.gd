class_name StickerPic
extends RefCounted
## What a sticker does, as a picture that needs no reading: when this happens, you get that.
## The pictures are written in tools/stickers.py.
const WOOD := Color("#cfae82")
const BURST := [Color("#e8703a"), Color("#f2c84b"), Color("#fff3c4")]
static var all: Dictionary = {}

static func pics() -> Dictionary:
	if all.is_empty(): all = JSON.parse_string(FileAccess.get_file_as_string("res://blocky/data/pictures.json"))
	return all

static func has(id: int) -> bool: return pics().has(str(id))
static func say(id: int) -> String: return String(pics()[str(id)].say) if has(id) else String(CardCatalog.get_card(id).desc)
## A special block, like a bomb. Its picture and words are kept under "b0" and up.
static func block_say(sp: int) -> String: return String(pics()["b%d" % sp].say)

static func tier(id: int) -> int: return int(pics()[str(id)].tier) if has(id) else 2

static func draw(ci: CanvasItem, r: Rect2, id: int, t := 0.0) -> void: draw_key(ci, r, str(id), t)

static func draw_key(ci: CanvasItem, r: Rect2, key: String, t := 0.0) -> void:
	if not pics().has(key): return
	var p: Dictionary = pics()[key]
	var gap := minf(46.0, r.size.x * 0.13)
	var w := (r.size.x - gap) / 2
	side(ci, Rect2(r.position, Vector2(w, r.size.y)), p.when, 1.0)
	arrow(ci, r.get_center(), gap * 0.62)
	# What you get jumps a little, again and again, so the eye goes there last
	var beat := fmod(t, 2.4)
	side(ci, Rect2(r.position + Vector2(w + gap, 0), Vector2(w, r.size.y)), p.then, 1.0 + 0.09 * maxf(0.0, sin(beat * 7.0)) * (1.0 if beat < 0.45 else 0.0))

static func arrow(ci: CanvasItem, c: Vector2, s: float) -> void:
	var p := PackedVector2Array([c + Vector2(-s / 2, -s * 0.16), c + Vector2(s * 0.02, -s * 0.16), c + Vector2(s * 0.02, -s * 0.42), c + Vector2(s / 2, 0), c + Vector2(s * 0.02, s * 0.42), c + Vector2(s * 0.02, s * 0.16), c + Vector2(-s / 2, s * 0.16)])
	ci.draw_colored_polygon(p, Color("#3f7f57"))

static func rows_of(tok: String) -> PackedStringArray: return tok.substr(1).split("/")

## Splits "ww(15)" into single blocks: a letter each, or the number of a sticker.
static func cells(row: String) -> Array:
	var out := []
	var i := 0
	while i < row.length():
		if row[i] == "(":
			var e := row.find(")", i)
			out.append(int(row.substr(i + 1, e - i - 1)))
			i = e + 1
		else:
			out.append(row[i])
			i += 1
	return out

static func side(ci: CanvasItem, r: Rect2, toks: Array, grow: float) -> void:
	var n := toks.size()
	# Two or three lines go on top of each other, everything else side by side
	var lines := n > 1 and toks.all(func(x): return x[0] == "=")
	for i in n:
		var part := Rect2(r.position + Vector2(0, r.size.y * i / n), Vector2(r.size.x, r.size.y / n)) if lines else Rect2(r.position + Vector2(r.size.x * i / n, 0), Vector2(r.size.x / n, r.size.y))
		token(ci, part.grow(-2), String(toks[i]), grow)

static func token(ci: CanvasItem, r: Rect2, tok: String, grow: float) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	match tok[0]:
		"=", "|", "#", "~", "%": board(ci, r, tok, grow)
		"s":
			if tok == "save": CraftStickers.draw_special_sticker(ci, c, s * 0.46 * grow, 31)
			else: sticker(ci, c, s * 0.47 * grow, int(tok.substr(1).get_slice(":", 0)))
		"c":
			if tok == "cap": CraftStickers.draw_special_sticker(ci, c, s * 0.46 * grow, 5)
			else: CraftStickers.draw_special_sticker(ci, c, s * 0.46 * grow, 26)
		"p":
			var many := int(tok[1])
			var label := tok.get_slice(":", 1) if ":" in tok else ""
			var sr := minf(r.size.x / (many * 2.1), r.size.y * (0.3 if label != "" else 0.4)) * grow
			for i in many: CraftDraw.draw_foil_star(ci, c + Vector2((i - (many - 1) / 2.0) * sr * 1.95, -r.size.y * (0.16 if label != "" else 0.0)), sr, -0.06 + 0.06 * i)
			if label != "":
				var fs := int(clampf(r.size.y * 0.3, 11, 19))
				var w := CraftFonts.heading.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				ci.draw_string(CraftFonts.heading, Vector2(c.x - w / 2, r.end.y - 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CraftDraw.COL_INK)
		"n":
			var many := int(tok.substr(1))
			if many < 2:
				CraftStickers.draw_special_sticker(ci, c, s * 0.42, 30)
				return
			var d := minf(r.size.x / (many + 0.6), s * 0.4)
			for i in many:
				var last := i == many - 1
				var q := Rect2(c + Vector2((i - many / 2.0) * d, -d / 2), Vector2(d, d)).grow(-d * 0.09 if last else -d * 0.2)
				if last: ci.draw_rect(q.grow(d * 0.13), Color("#f2b632"))
				block(ci, q, "w")

static func sticker(ci: CanvasItem, c: Vector2, rad: float, id: int) -> void:
	if id > 32 and id != 36: CraftStickers.draw_bonus_sticker(ci, c, rad, id)
	else: CraftStickers.draw_special_sticker(ci, c, rad, id)

static func board(ci: CanvasItem, r: Rect2, tok: String, grow: float) -> void:
	var kind := tok[0]
	var rows := []
	if kind == "|":
		for x in cells(tok.substr(1)): rows.append([x])
	else:
		for x in rows_of(tok): rows.append(cells(x))
	var wide := 0
	for x in rows: wide = maxi(wide, x.size())
	var pad := 6.0 if kind in ["=", "|", "~"] else 3.0
	var d := minf(minf((r.size.x - pad * 2) / wide, (r.size.y - pad * 2) / rows.size()), r.size.y * 0.52) * (grow if kind != "=" else 1.0)
	var o := r.get_center() - Vector2(wide, rows.size()) * d / 2
	var all_of := Rect2(o, Vector2(wide, rows.size()) * d)
	match kind:
		"=", "|": ci.draw_rect(all_of.grow(4), Color("#f2b632"))      # a full line shines
		"#": ci.draw_rect(all_of.grow(3), Color("#a98660"))            # the box
		"~":                                                            # the cardboard a new piece lies on
			ci.draw_rect(Rect2(all_of.grow(7).position + Vector2(0, 4), all_of.grow(7).size), Color("#8d6b45"))
			ci.draw_rect(all_of.grow(7), Color("#e0c294"))
	for y in rows.size(): for x in rows[y].size():
		var q := Rect2(o + Vector2(x, y) * d, Vector2(d, d)).grow(-0.6)
		var v: Variant = rows[y][x]
		if kind == "#" and (v is int or v in [".", "*"] or true): ci.draw_rect(q, Color("#d9bd92"))
		if v is int:
			block(ci, q, "w")
			sticker(ci, q.get_center(), d * 0.44, v)
		elif v == "*": burst(ci, q.get_center(), d * 0.62)
		elif v != ".": block(ci, q, v)

static func block(ci: CanvasItem, q: Rect2, v: String) -> void:
	var placed := v != v.to_lower()
	if placed: ci.draw_rect(q.grow(2.5), Color.WHITE)
	var k := "rygb".find(v.to_lower())
	if v in ["1", "2", "3", "4"]:
		half(ci, q, int(v) - 1, 1)
		return
	if v in ["5", "8"]:
		half(ci, q, int(v) - 5, 3)
		return
	if v == "m":
		half(ci, q, 0, 1)
		half(ci, q, 1, 3)
		return
	if k < 0:
		ci.draw_rect(q, WOOD)
		ci.draw_rect(Rect2(q.position.x, q.end.y - q.size.y * 0.16, q.size.x, q.size.y * 0.16), WOOD.darkened(0.28))
		ci.draw_rect(q, Color(0.35, 0.24, 0.14, 0.45), false, 1.0)
		return
	var tex := CraftTextures.get_wood_swatch(k)
	ci.draw_texture_rect(tex, q, false)
	ci.draw_rect(Rect2(q.position.x, q.end.y - q.size.y * 0.16, q.size.x, q.size.y * 0.16), Color(0.1, 0.05, 0.02, 0.32))
	ci.draw_rect(q, Color(0.2, 0.12, 0.06, 0.4), false, 1.0)

static func half(ci: CanvasItem, q: Rect2, k: int, h: int) -> void:
	var p := CraftDraw._triangle_pts(q, h)
	var uv := PackedVector2Array()
	for x in p: uv.append((x - q.position) / q.size)
	ci.draw_polygon(p, PackedColorArray([Color.WHITE]), uv, CraftTextures.get_wood_swatch(k))
	p.append(p[0])
	ci.draw_polyline(p, Color(0.2, 0.12, 0.06, 0.5), 1.0, true)

static func burst(ci: CanvasItem, c: Vector2, s: float) -> void:
	for k in 3:
		var p := PackedVector2Array()
		for i in 16: p.append(c + Vector2.from_angle(i * TAU / 16 + k * 0.2) * s * [1.0, 0.72, 0.4][k] * (1.0 if i % 2 == 0 else 0.55))
		ci.draw_colored_polygon(p, BURST[k])
