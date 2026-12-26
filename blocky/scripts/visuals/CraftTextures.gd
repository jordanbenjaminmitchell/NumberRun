class_name CraftTextures
extends RefCounted

## Loads real die-cut craft PNG art assets from res://blocky/assets/art/ (including 36 hand-illustrated
## die-cut stickers, 9 studio-photographed stationery fasteners, hand-torn kraft cardboard UI pieces,
## and matte chalk-painted beechwood grain textures) plus clean non-striped craft textures.

static var navy_paper: Texture2D = null
static var kraft_cardboard: Texture2D = null
static var notebook_paper: Texture2D = null
static var wood_textures: Array = []
static var wood_variants: Array = []   # [color_idx][0..5] -> ImageTexture

static var art_logo: Texture2D = null
static var art_saturn: Texture2D = null
static var art_rocket: Texture2D = null
static var art_pilots: Array[Texture2D] = []
static var art_pilot_nova_alt: Texture2D = null
static var art_bg_hills: Texture2D = null
static var art_bg_navy: Texture2D = null
static var art_board_tray: Texture2D = null
static var art_coaster: Texture2D = null
static var art_btn_pause: Texture2D = null
static var art_btn_settings: Texture2D = null
static var art_btn_replay: Texture2D = null
static var art_blocks: Array[Texture2D] = []
static var art_planks: Array[Texture2D] = []
static var art_wood: Array[Texture2D] = []
static var art_stickers: Array[Texture2D] = []
static var art_fasteners: Dictionary = {}
static var art_ui: Dictionary = {}

const WOOD_BASE := [
	Color("#e0625b"), # Matte Coral Red
	Color("#f2d558"), # Matte Butter Yellow
	Color("#77bd86"), # Matte Sage Green
	Color("#66a8d1")  # Matte Sky Blue
]

const WOOD_DARK := [
	Color("#ad433d"),
	Color("#be9c28"),
	Color("#4c8a5d"),
	Color("#3e749b")
]

const WOOD_LIGHT := [
	Color("#f28b85"),
	Color("#fce78c"),
	Color("#9dd8ab"),
	Color("#91c7e8")
]

static func _load_png(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var tex: Variant = ResourceLoader.load(res_path)
		if tex is Texture2D:
			return tex
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.new()
		if img.load(abs_p) == OK:
			return ImageTexture.create_from_image(img)
	return null

## Papers that used to be worked out dot by dot while the game waited. tools/bake_blocky.gd draws them once and for all.
static func baked(n: String, make: Callable) -> Texture2D:
	var p := "res://blocky/assets/art/baked/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else make.call()

static func ensure_loaded() -> void:
	if navy_paper != null:
		return
	navy_paper = baked("navy_paper", _make_navy_paper)
	kraft_cardboard = baked("kraft_cardboard", _make_kraft_cardboard)
	notebook_paper = baked("notebook_paper", _make_notebook_paper)

	art_logo = _load_png("res://blocky/assets/art/logo_blocky_blaster.png")
	art_saturn = _load_png("res://blocky/assets/art/prop_saturn.png")
	art_rocket = _load_png("res://blocky/assets/art/prop_rocket.png")
	art_pilots.clear()
	for i in range(6):
		art_pilots.append(_load_png("res://blocky/assets/art/pilot_%d.png" % i))
	art_pilot_nova_alt = _load_png("res://blocky/assets/art/pilot_5_nova.png")
	art_bg_hills = _load_png("res://blocky/assets/art/bg_cosmos_hills.png")
	art_bg_navy = _load_png("res://blocky/assets/art/bg_navy_paper.png")
	art_board_tray = _load_png("res://blocky/assets/art/board_box_tray.png")
	art_coaster = _load_png("res://blocky/assets/art/coaster_cardboard.png")
	art_btn_pause = _load_png("res://blocky/assets/art/btn_pause.png")
	art_btn_settings = _load_png("res://blocky/assets/art/btn_settings.png")
	art_btn_replay = _load_png("res://blocky/assets/art/btn_replay.png")

	art_blocks.clear()
	art_planks.clear()
	art_wood.clear()
	for c in range(4):
		art_blocks.append(_load_png("res://blocky/assets/art/block_%d.png" % c))
		art_planks.append(_load_png("res://blocky/assets/art/plank_%d.png" % c))
		art_wood.append(_load_png("res://blocky/assets/art/wood/wood_%d.png" % c))

	art_stickers.clear()
	for s_i in range(36):
		art_stickers.append(_load_png("res://blocky/assets/art/stickers/sticker_%d.png" % s_i))

	art_fasteners = {
		"paperclip_silver": _load_png("res://blocky/assets/art/fasteners/paperclip_silver.png"),
		"paperclip_brass": _load_png("res://blocky/assets/art/fasteners/paperclip_brass.png"),
		"pushpin_red": _load_png("res://blocky/assets/art/fasteners/pushpin_red.png"),
		"pushpin_yellow": _load_png("res://blocky/assets/art/fasteners/pushpin_yellow.png"),
		"pushpin_blue": _load_png("res://blocky/assets/art/fasteners/pushpin_blue.png"),
		"binder_clip": _load_png("res://blocky/assets/art/fasteners/binder_clip.png"),
		"tape_masking": _load_png("res://blocky/assets/art/fasteners/tape_masking.png"),
		"tape_washi_stars": _load_png("res://blocky/assets/art/fasteners/tape_washi_stars.png"),
		"brad_brass": _load_png("res://blocky/assets/art/fasteners/brad_brass.png")
	}

	art_ui = {
		"strip_score": _load_png("res://blocky/assets/art/ui/strip_score.png"),
		"strip_level": _load_png("res://blocky/assets/art/ui/strip_level.png"),
		"scrap_note": _load_png("res://blocky/assets/art/ui/scrap_note.png"),
		"cardboard_token": _load_png("res://blocky/assets/art/ui/cardboard_token.png"),
		"torn_hills_strip": _load_png("res://blocky/assets/art/ui/torn_hills_strip.png")
	}

## Paints the player's own design onto the four block colors. Only does work when the design has changed.
static var dressed := ""
static func dress(design: String) -> void:
	ensure_loaded()
	if design == dressed: return
	dressed = design
	var faces: GDScript = load("res://scripts/Fam.gd")
	for c in range(4):
		art_blocks[c] = _load_png("res://blocky/assets/art/block_%d.png" % c)
		art_wood[c] = _load_png("res://blocky/assets/art/wood/wood_%d.png" % c)
		if design == "": continue
		var face: Texture2D = faces.block_face(design, c)
		art_blocks[c] = _painted(art_blocks[c], face)
		art_wood[c] = _painted(art_wood[c], face)

static func _painted(base: Texture2D, face: Texture2D) -> Texture2D:
	if base == null or face == null: return base
	var im := _plain(base)
	var on := _plain(face)
	# The top of a block is square. What is left below it is the side, which stays plain.
	on.resize(im.get_width(), im.get_width(), Image.INTERPOLATE_LANCZOS)
	im.blend_rect(on, Rect2i(0, 0, im.get_width(), im.get_width()), Vector2i.ZERO)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func _plain(t: Texture2D) -> Image:
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGBA8)
	return im

static func get_wood_variant(color_idx: int, cell_seed: int) -> ImageTexture:
	ensure_loaded()
	var c := posmod(color_idx, WOOD_BASE.size())
	# Only made when the painted wood is missing
	while wood_variants.size() <= c:
		var row: Array = []
		for v in 6: row.append(_make_wood_tex(WOOD_BASE[wood_variants.size()], wood_variants.size() * 17 + v * 31, v >= 4))
		wood_variants.append(row)
	var vars: Array = wood_variants[c]
	return vars[posmod(cell_seed, vars.size())]

static func get_wood_swatch(color_idx: int) -> Texture2D:
	ensure_loaded()
	var c := posmod(color_idx, WOOD_BASE.size())
	if c < art_wood.size() and art_wood[c] != null:
		return art_wood[c]
	return get_wood_variant(c, 0)

static func get_sticker(idx: int) -> Texture2D:
	ensure_loaded()
	if idx >= 0 and idx < art_stickers.size():
		return art_stickers[idx]
	return null

static func get_fastener(key: String) -> Texture2D:
	ensure_loaded()
	return art_fasteners.get(key, null)

static func get_ui_art(key: String) -> Texture2D:
	ensure_loaded()
	return art_ui.get(key, null)

static func _hash(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float(n & 0xFFFF) / 65535.0

static func _make_navy_paper() -> ImageTexture:
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("#324455")
	for y in range(h):
		for x in range(w):
			var n := (_hash(x, y, 7) - 0.5) * 0.045
			var n2 := (_hash(x >> 1, y >> 1, 19) - 0.5) * 0.025
			var fleck := 0.032 if _hash(x, y, 29) > 0.988 else 0.0
			var v := n + n2 + fleck
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v, 0.0, 1.0),
				clampf(base.b + v * 1.08, 0.0, 1.0),
				1.0
			))
	return ImageTexture.create_from_image(img)

static func _make_kraft_cardboard() -> ImageTexture:
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("#c8a67c")
	for y in range(h):
		for x in range(w):
			var flute := sin(float(x) * 0.38) * 0.018
			var grain := (_hash(x, y, 13) - 0.5) * 0.055
			var fiber := (_hash(x >> 2, y, 53) - 0.5) * 0.022
			var speck := -0.065 if _hash(x, y, 41) > 0.984 else 0.0
			var v := flute + grain + fiber + speck
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v * 0.92, 0.0, 1.0),
				clampf(base.b + v * 0.80, 0.0, 1.0),
				1.0
			))
	return ImageTexture.create_from_image(img)

static func _make_notebook_paper() -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("#faf4e6")
	for y in range(h):
		var is_rule := (y % 20 == 18)
		for x in range(w):
			var n := (_hash(x, y, 91) - 0.5) * 0.024
			var c := Color(
				clampf(base.r + n, 0.0, 1.0),
				clampf(base.g + n, 0.0, 1.0),
				clampf(base.b + n, 0.0, 1.0),
				1.0
			)
			if is_rule:
				c = c.lerp(Color("#7aa5c9"), 0.28)
			elif x == 16:
				c = c.lerp(Color("#d97c7c"), 0.30)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func _make_wood_tex(base: Color, seed_v: int, has_chip: bool) -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var raw_wood := Color("#e2c49c")
	for y in range(s):
		var row_grain := (_hash(0, y, seed_v + 3) - 0.5) * 0.042
		for x in range(s):
			var streak := (_hash(x >> 3, y, seed_v + 7) - 0.5) * 0.036 + row_grain
			var fine := (_hash(x, y, seed_v) - 0.5) * 0.032
			var edge_wear := 0.0
			if x < 3 or y < 3 or x > s - 4 or y > s - 4:
				edge_wear = 0.04 * _hash(x, y, seed_v + 5)
			var c := Color(
				clampf(base.r + streak + fine + edge_wear, 0.0, 1.0),
				clampf(base.g + streak + fine + edge_wear * 0.9, 0.0, 1.0),
				clampf(base.b + streak + fine + edge_wear * 0.7, 0.0, 1.0),
				1.0
			)
			if has_chip:
				var chip_corner := seed_v % 4
				var dx := x if (chip_corner == 0 or chip_corner == 2) else (s - 1 - x)
				var dy := y if (chip_corner == 0 or chip_corner == 1) else (s - 1 - y)
				if dx + dy < 6 and _hash(x, y, seed_v + 19) > 0.28:
					c = c.lerp(raw_wood, 0.65)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
