class_name CraftDraw
extends RefCounted

## Handmade 2.5D Space Cardboard & Painted-Wood Diorama drawing primitives.
## Powered by real studio-photographed craft fasteners (masking tape, starry washi tape,
## silver & brass paperclips, red/yellow/blue pushpins, black binder clip, brass brads),
## torn corrugated kraft strips, seamless orthographic painted-wood blocks, and warm
## top-left tabletop lighting matching the reference mockup 1:1.

const COL_INK := Color("2a2622")
const PAPER := ["c4472d", "e9b23b", "4e7f4b", "2f5d8a"]
const COL_PAPER := Color("fbf3e0")
const COL_TAPE := Color(0.95, 0.90, 0.72, 0.80)
const COL_FLUTE_DARK := Color("#6b4a2b")
const COL_FLUTE_MID := Color("#996d40")
const COL_FLUTE_LIGHT := Color("#d7b185")

## The paper studio that all three games share. Looked up when needed, so the tests can load this file by itself.
static func art() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Art")

static func draw_soft_shadow(ci: CanvasItem, rect: Rect2, offset: Vector2 = Vector2(4, 8), spread: float = 6.0, alpha: float = 0.34) -> void:
	for i in range(3):
		var t := float(i + 1) / 3.0
		var pad := spread * t
		var r := Rect2(rect.position + offset * t - Vector2(pad * 0.4, pad * 0.2), rect.size + Vector2(pad * 0.8, pad * 0.6))
		ci.draw_rect(r, Color(0.03, 0.05, 0.09, alpha * (1.0 - t * 0.62) * 0.48), true)

static func draw_corrugated_edge(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, COL_FLUTE_DARK, true)
	var step := 6.5
	var x := rect.position.x + 2.0
	var top_y := rect.position.y + 1.2
	var bot_y := rect.end.y - 1.2
	var pts := PackedVector2Array()
	var toggle := false
	while x < rect.end.x - 1.0:
		pts.append(Vector2(x, top_y if toggle else bot_y))
		toggle = not toggle
		x += step * 0.5
	if pts.size() >= 2:
		ci.draw_polyline(pts, COL_FLUTE_LIGHT, 1.4, true)
	ci.draw_line(Vector2(rect.position.x, rect.position.y), Vector2(rect.end.x, rect.position.y), Color(0.98, 0.92, 0.80, 0.35), 1.0)
	ci.draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), Color(0.18, 0.11, 0.06, 0.6), 1.2)

static func draw_cardboard_panel(ci: CanvasItem, rect: Rect2, lip_h: float = 7.0, tint: Color = Color.WHITE) -> void:
	# A cut card with a darker one behind it, like every button in the other games
	var col := Color("e6cfa3") * tint
	if lip_h > 0.0: art().panel(ci, Rect2(rect.position + Vector2(0, 5), rect.size), col.darkened(0.28))
	art().panel(ci, rect, col, 0, 0, lip_h <= 0.0)

## Draws a physical 2.5D corrugated cardboard podium pedestal for animated pilots above the board!
static func draw_cardboard_podium(ci: CanvasItem, rect: Rect2, label: String, is_primary: bool = true) -> void:
	CraftTextures.ensure_loaded()
	CraftFonts.ensure_loaded()
	var top_h := rect.size.y * 0.56
	var lip_h := rect.size.y - top_h
	# Soft directional tabletop shadow on the dark navy paper
	draw_soft_shadow(ci, rect, Vector2(4, 7), 7.0, 0.42)
	# Perspective-trapezoid pale kraft top deck so the character looks physically standing ON it!
	var inset := 7.0
	var top_poly := PackedVector2Array([
		Vector2(rect.position.x + inset, rect.position.y),
		Vector2(rect.end.x - inset, rect.position.y),
		Vector2(rect.end.x, rect.position.y + top_h),
		Vector2(rect.position.x, rect.position.y + top_h)
	])
	var uvs := PackedVector2Array([Vector2(0.05, 0), Vector2(0.95, 0), Vector2(1, 0.5), Vector2(0, 0.5)])
	var top_col := Color("#e4c89e") if is_primary else Color("#d2b48a")
	ci.draw_polygon(top_poly, PackedColorArray([top_col, top_col, top_col, top_col]), uvs, CraftTextures.kraft_cardboard)
	ci.draw_line(top_poly[0], top_poly[1], Color(1.0, 0.97, 0.90, 0.42), 1.6)
	ci.draw_line(top_poly[3], top_poly[2], Color(0.24, 0.15, 0.08, 0.35), 1.2)
	# Thick corrugated fluted front face
	var front_r := Rect2(Vector2(rect.position.x, rect.position.y + top_h), Vector2(rect.size.x, lip_h))
	draw_corrugated_edge(ci, front_r)
	# Subtle brass brad on primary podium + compact name label strip
	if is_primary:
		draw_brass_brad(ci, Vector2(rect.end.x - 10.0, rect.position.y + top_h * 0.52), 11.0)
	if not label.is_empty():
		var fs := 10
		var tw := CraftFonts.button.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tag_r := Rect2(rect.position.x + (rect.size.x - tw - 14.0) * 0.5, rect.position.y + top_h - 2.0, tw + 14.0, 14.0)
		ci.draw_rect(Rect2(tag_r.position + Vector2(1.0, 1.8), tag_r.size), Color(0.04, 0.06, 0.10, 0.30), true)
		ci.draw_rect(tag_r, Color("#f7efdc"), true)
		ci.draw_rect(tag_r, Color("#b89164"), false, 1.0)
		ci.draw_string(CraftFonts.button, Vector2(tag_r.position.x + 7.0, tag_r.position.y + 10.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, COL_INK)

# === REAL PHOTOGRAPHED 2.5D HANDMADE FASTENERS (HAPHAZARD CRAFT PERSONALITY) ===

static func _draw_fastener_tex(ci: CanvasItem, key: String, center: Vector2, sz: Vector2, angle: float, sh_off: Vector2 = Vector2(2.5, 4.0), alpha: float = 1.0) -> bool:
	CraftTextures.ensure_loaded()
	var tex := CraftTextures.get_fastener(key)
	if tex == null:
		return false
	ci.draw_set_transform(center, angle, Vector2.ONE)
	var r := Rect2(-sz * 0.5, sz)
	ci.draw_texture_rect(tex, Rect2(r.position + sh_off, r.size), false, Color(0.04, 0.06, 0.10, 0.34 * alpha))
	ci.draw_texture_rect(tex, r, false, Color(1.0, 1.0, 1.0, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

static func draw_masking_tape(ci: CanvasItem, center: Vector2, size: Vector2, angle: float) -> void:
	# tape_masking.png is square-padded around a ~2.7:1 horizontal strip; scale height proportionally
	var draw_sz := Vector2(size.x * 1.15, maxf(size.y * 2.2, size.x * 0.85))
	if _draw_fastener_tex(ci, "tape_masking", center, draw_sz, angle, Vector2(1.5, 2.5), 0.94):
		return
	ci.draw_set_transform(center, angle, Vector2.ONE)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	ci.draw_rect(Rect2(-hw + 1.5, -hh + 3.0, size.x, size.y), Color(0.05, 0.08, 0.12, 0.22), true)
	ci.draw_rect(Rect2(-hw, -hh, size.x, size.y), COL_TAPE, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_washi_tape(ci: CanvasItem, center: Vector2, width: float, angle: float = -0.14) -> void:
	var draw_sz := Vector2(width * 1.12, width * 0.92)
	if _draw_fastener_tex(ci, "tape_washi_stars", center, draw_sz, angle, Vector2(1.5, 2.8), 0.96):
		return
	draw_masking_tape(ci, center, Vector2(width, width * 0.32), angle)

static func draw_thumbtack(ci: CanvasItem, center: Vector2, col_key: String = "red", sz: float = 26.0) -> void:
	var key := "pushpin_red"
	if col_key == "yellow":
		key = "pushpin_yellow"
	elif col_key == "blue":
		key = "pushpin_blue"
	if _draw_fastener_tex(ci, key, center, Vector2(sz, sz), 0.0, Vector2(2.6, 4.2), 1.0):
		return
	var col := Color("#e0625b") if col_key == "red" else (Color("#f2d558") if col_key == "yellow" else Color("#66a8d1"))
	ci.draw_circle(center + Vector2(2.2, 3.2), sz * 0.34, Color(0.04, 0.06, 0.10, 0.38))
	ci.draw_circle(center, sz * 0.32, col)

static func draw_paperclip(ci: CanvasItem, top_pos: Vector2, is_brass: bool = false, angle: float = 0.06, sz: float = 38.0) -> void:
	var key := "paperclip_brass" if is_brass else "paperclip_silver"
	if _draw_fastener_tex(ci, key, top_pos + Vector2(0.0, sz * 0.24), Vector2(sz, sz), angle, Vector2(2.0, 3.5), 1.0):
		return
	var wire := Color("#c6a04a") if is_brass else Color("#8a95a0")
	ci.draw_arc(top_pos, 6.0, PI, TAU, 12, wire, 2.4)
	ci.draw_line(top_pos + Vector2(-6.0, 0), top_pos + Vector2(-6.0, 22.0), wire, 2.4)
	ci.draw_line(top_pos + Vector2(6.0, 0), top_pos + Vector2(6.0, 18.0), wire, 2.4)
	ci.draw_arc(top_pos + Vector2(0, 22.0), 6.0, 0.0, PI, 12, wire, 2.4)

static func draw_binder_clip(ci: CanvasItem, center: Vector2, sz: float = 42.0, angle: float = 0.0) -> void:
	if _draw_fastener_tex(ci, "binder_clip", center, Vector2(sz, sz), angle, Vector2(2.8, 4.8), 1.0):
		return
	ci.draw_rect(Rect2(center - Vector2(12, 8), Vector2(24, 16)), Color("#242424"), true)

static func draw_brass_brad(ci: CanvasItem, center: Vector2, sz: float = 18.0) -> void:
	if _draw_fastener_tex(ci, "brad_brass", center, Vector2(sz, sz), 0.0, Vector2(1.4, 2.2), 1.0):
		return
	ci.draw_circle(center + Vector2(1.2, 2.0), sz * 0.38, Color(0.04, 0.06, 0.10, 0.34))
	ci.draw_circle(center, sz * 0.38, Color("#d4ad55"))

static func draw_staple(ci: CanvasItem, center: Vector2, angle: float = -0.12) -> void:
	ci.draw_set_transform(center, angle, Vector2.ONE)
	ci.draw_line(Vector2(-9, 1.8), Vector2(9, 1.8), Color(0.05, 0.07, 0.10, 0.38), 2.8)
	ci.draw_line(Vector2(-9, 0), Vector2(9, 0), Color("#bfc8d1"), 2.5)
	ci.draw_line(Vector2(-8, -0.8), Vector2(8, -0.8), Color(1, 1, 1, 0.68), 1.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_peeling_corner(ci: CanvasItem, rect: Rect2, curl_sz: float = 10.0) -> void:
	var br := rect.end
	var under := PackedVector2Array([br - Vector2(curl_sz, 0), br, br - Vector2(0, curl_sz)])
	ci.draw_colored_polygon(under, Color(0.06, 0.09, 0.14, 0.42))
	var flap := PackedVector2Array([br - Vector2(curl_sz, 0), br - Vector2(curl_sz * 0.72, curl_sz * 0.72), br - Vector2(0, curl_sz)])
	ci.draw_colored_polygon(flap, Color("#e8dec8"))

## Draws a photographed hand-torn kraft cardboard HUD strip (SCORE / LEVEL) with angled masking tape!
static func draw_torn_kraft_strip(ci: CanvasItem, rect: Rect2, is_score: bool, text: String, font_size: int = 22, tape_left: bool = true, tape_right: bool = true, progress: float = -1.0) -> void:
	CraftTextures.ensure_loaded()
	CraftFonts.ensure_loaded()
	var tex := CraftTextures.get_ui_art("strip_score" if is_score else "strip_level")
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(rect.position + Vector2(3.5, 6.0), rect.size), false, Color(0.03, 0.05, 0.09, 0.36))
		ci.draw_texture_rect(tex, rect, false)
	else:
		draw_cardboard_panel(ci, rect, 4.0)

	# Subtle integrated progress line etched cleanly along bottom inside edge of the torn strip (no extra bar!)
	if progress >= 0.0:
		var bar_x := rect.position.x + 14.0
		var bar_w := rect.size.x - 28.0
		var bar_y := rect.end.y - 6.5
		ci.draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w, bar_y), Color(0.24, 0.16, 0.09, 0.28), 3.0)
		var fill_w := bar_w * clampf(progress, 0.0, 1.0)
		if fill_w > 1.0:
			ci.draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + fill_w, bar_y), Color("#5ba66f"), 3.2)

	var tw := CraftFonts.heading.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var tx := rect.position.x + (rect.size.x - tw) * 0.5
	var ty := rect.position.y + rect.size.y * 0.56 + float(font_size) * 0.25
	ci.draw_string(CraftFonts.heading, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#2f2116"))

	# Jaunty angled masking tape strips pinning the cardboard onto the navy paper (matching mockup 1:1!)
	if tape_left:
		draw_masking_tape(ci, Vector2(rect.position.x + 6.0, rect.position.y + 8.0), Vector2(38.0, 13.0), -0.62)
	if tape_right:
		draw_masking_tape(ci, Vector2(rect.end.x - 6.0, rect.position.y + 8.0), Vector2(38.0, 13.0), 0.58)

## Draws a torn cream ruled notebook scrap pinned with a chosen fastener!
static func draw_torn_note_scrap(ci: CanvasItem, rect: Rect2, fastener: String = "pushpin_red") -> void:
	CraftTextures.ensure_loaded()
	var tex := CraftTextures.get_ui_art("scrap_note")
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(rect.position + Vector2(3, 6), rect.size), false, Color(0.03, 0.05, 0.09, 0.36))
		ci.draw_texture_rect(tex, rect, false)
	else:
		draw_soft_shadow(ci, rect, Vector2(3, 6), 5.0, 0.34)
		ci.draw_texture_rect(CraftTextures.notebook_paper, rect, true)
	match fastener:
		"pushpin_red": draw_thumbtack(ci, Vector2(rect.position.x + 18.0, rect.position.y + 10.0), "red", 22.0)
		"pushpin_yellow": draw_thumbtack(ci, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 8.0), "yellow", 22.0)
		"pushpin_blue": draw_thumbtack(ci, Vector2(rect.end.x - 18.0, rect.position.y + 10.0), "blue", 22.0)
		"paperclip_silver": draw_paperclip(ci, Vector2(rect.position.x + 22.0, rect.position.y - 4.0), false, -0.08, 34.0)
		"paperclip_brass": draw_paperclip(ci, Vector2(rect.end.x - 24.0, rect.position.y - 4.0), true, 0.10, 34.0)
		"washi": draw_washi_tape(ci, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 4.0), 68.0, -0.06)
		"tape": draw_masking_tape(ci, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 4.0), Vector2(56.0, 16.0), -0.08)

## Draws a compact corrugated die-cut cardboard token button (matching Pause/Gear/Replay height & texture!).
static func draw_cardboard_token(ci: CanvasItem, rect: Rect2, label: String, sticker_id: int = -1, enabled: bool = true, charges: int = -1, max_charges: int = 3, brad: bool = true) -> void:
	CraftTextures.ensure_loaded()
	CraftFonts.ensure_loaded()
	var card_tint := Color.WHITE if enabled else Color(0.84, 0.80, 0.74, 0.92)
	var icon_alpha := 1.0 if enabled else 0.72
	var tex := CraftTextures.get_ui_art("cardboard_token")
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(rect.position + Vector2(3, 6), rect.size), false, Color(0.03, 0.05, 0.09, 0.36))
		ci.draw_texture_rect(tex, rect, false, card_tint)
	else:
		draw_cardboard_panel(ci, rect, 5.0, card_tint)

	if brad:
		draw_brass_brad(ci, Vector2(rect.end.x - 9.0, rect.position.y + 9.0), 12.0)

	if sticker_id >= 0:
		var ic := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.36)
		if sticker_id >= 33 and sticker_id != 36:
			CraftStickers.draw_bonus_sticker(ci, ic, minf(rect.size.x, rect.size.y) * 0.27, sticker_id, -0.05, icon_alpha)
		else:
			CraftStickers.draw_special_sticker(ci, ic, minf(rect.size.x, rect.size.y) * 0.27, sticker_id, -0.05, icon_alpha)

	if not label.is_empty():
		var fs := 10
		var tw := CraftFonts.button.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ly := rect.end.y - (16.5 if charges >= 0 else 10.0)
		ci.draw_string(CraftFonts.button, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(COL_INK, 0.95 if enabled else 0.78))

	if charges >= 0:
		var cy := rect.end.y - 8.5
		var sx := rect.position.x + rect.size.x * 0.5 - float(max_charges - 1) * 6.5
		for i in range(max_charges):
			var lx := sx + float(i) * 13.0
			ci.draw_circle(Vector2(lx, cy), 3.8, Color("#3a2a1d"))
			ci.draw_circle(Vector2(lx, cy), 2.6, Color("#ffdf5d") if i < charges else Color("#7d6750"))

static func draw_bottle_cap(ci: CanvasItem, center: Vector2, radius: float = 12.0, count_str: String = "") -> void:
	CraftTextures.ensure_loaded()
	CraftFonts.ensure_loaded()
	var cap_tex := CraftTextures.get_sticker(5) # Illustrated gold crimped bottle cap sticker!
	if cap_tex != null:
		var sz := radius * 2.4
		var r := Rect2(center - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz))
		ci.draw_texture_rect(cap_tex, Rect2(r.position + Vector2(1.5, 2.5), r.size), false, Color(0.03, 0.05, 0.09, 0.34))
		ci.draw_texture_rect(cap_tex, r, false)
	else:
		ci.draw_circle(center, radius, Color("#ebd05e"))
	if not count_str.is_empty():
		ci.draw_string(CraftFonts.button, Vector2(center.x + radius + 5.0, center.y + 5.0), count_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_PAPER)

static func draw_foil_star(ci: CanvasItem, center: Vector2, radius: float, rot: float = 0.0) -> void:
	CraftTextures.ensure_loaded()
	var star_tex := CraftTextures.get_sticker(33) # 3D folded gold foil star!
	if star_tex != null and radius >= 11.0:
		var sz := radius * 2.35
		ci.draw_set_transform(center, rot, Vector2.ONE)
		var r := Rect2(Vector2(-sz * 0.5, -sz * 0.5), Vector2(sz, sz))
		ci.draw_texture_rect(star_tex, Rect2(r.position + Vector2(2.0, 3.2), r.size), false, Color(0.03, 0.05, 0.09, 0.38))
		ci.draw_texture_rect(star_tex, r, false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var pts := PackedVector2Array()
	var sh_pts := PackedVector2Array()
	for i in range(10):
		var a := float(i) * PI / 5.0 - PI * 0.5 + rot
		var r := radius * 0.44 if (i % 2 == 1) else radius
		var v := center + Vector2(cos(a) * r, sin(a) * r)
		pts.append(v)
		sh_pts.append(v + Vector2(1.8, 3.0))
	ci.draw_colored_polygon(sh_pts, Color(0.04, 0.06, 0.10, 0.36))
	ci.draw_colored_polygon(pts, Color("#ebd05e"))
	var facet := PackedVector2Array([center, pts[9], pts[0], pts[1]])
	ci.draw_colored_polygon(facet, Color("#fff2b2"))

## Mechanical kitchen timer for Cosmic Rush!
static func draw_kitchen_timer(ci: CanvasItem, center: Vector2, radius: float, secs: float, frozen: bool) -> void:
	CraftFonts.ensure_loaded()
	ci.draw_circle(center + Vector2(2.5, 4.5), radius, Color(0.04, 0.06, 0.10, 0.38))
	ci.draw_circle(center, radius, Color("#9ad5f5") if frozen else Color("#faf5e8"))
	ci.draw_arc(center, radius, 0.0, TAU, 24, Color("#e0625b") if secs < 15.0 else Color("#4a3828"), 3.0)
	for i in range(12):
		var a := float(i) * TAU / 12.0
		ci.draw_line(center + Vector2(cos(a), sin(a)) * (radius * 0.72), center + Vector2(cos(a), sin(a)) * (radius * 0.88), COL_INK, 1.3)
	var ang := -PI * 0.5 + clampf(secs / 60.0, 0.0, 1.0) * TAU
	ci.draw_line(center, center + Vector2(cos(ang), sin(ang)) * (radius * 0.62), Color("#e0625b"), 2.2)
	var txt := "%ds" % maxi(0, int(ceil(secs)))
	var tw := CraftFonts.heading.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	ci.draw_string(CraftFonts.heading, Vector2(center.x - tw * 0.5, center.y + 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_INK)

## Draws a unified soft tabletop shadow pass beneath a polyomino piece (so shadows never overlap sibling blocks!).
static func draw_polyomino_shadow(ci: CanvasItem, cells_rects: Array[Rect2], lift: float = 0.0, alpha: float = 1.0) -> void:
	for rect in cells_rects:
		var s := rect.size.x
		var extrude := s * 0.21
		var off := Vector2(s * 0.13 + lift * 0.45, s * 0.18 + lift)
		var sh_outer := Rect2(rect.position + off, Vector2(s * 1.02, s + extrude))
		ci.draw_rect(sh_outer, Color(0.06, 0.04, 0.02, 0.22 * alpha), true)
		var sh_core := Rect2(rect.position + off * 0.55, Vector2(s * 1.00, s + extrude * 0.96))
		ci.draw_rect(sh_core, Color(0.08, 0.05, 0.02, 0.26 * alpha), true)

## Seamless Orthographic 2.5D Matte-Painted Wooden Cube (zero skew, zero baked shadow artifacts).
## Top face fills rect (s x s); shaded 3D front wooden wall projects s * 0.21 downward.
static func draw_wood_cube(ci: CanvasItem, rect: Rect2, color_idx: int, half_mode: int, special_id: int, mood: String, cell_seed: int = 0, c2: int = -1, alpha: float = 1.0, draw_shadow: bool = true) -> void:
	CraftTextures.ensure_loaded()
	var ci_idx := posmod(color_idx, CraftTextures.WOOD_BASE.size())
	var s := rect.size.x
	var extrude := maxf(4.0, s * 0.21)
	var mod_col := Color(1.0, 1.0, 1.0, alpha)

	if half_mode == 0:
		if draw_shadow:
			var sh1 := Rect2(rect.position + Vector2(s * 0.11, s * 0.15), Vector2(s * 1.00, s + extrude))
			ci.draw_rect(sh1, Color(0.08, 0.05, 0.02, 0.24 * alpha), true)
			var sh2 := Rect2(rect.position + Vector2(s * 0.05, s * 0.08), Vector2(s * 1.00, s + extrude * 0.98))
			ci.draw_rect(sh2, Color(0.08, 0.05, 0.02, 0.16 * alpha), true)

		var block_tex: Texture2D = CraftTextures.art_blocks[ci_idx] if ci_idx < CraftTextures.art_blocks.size() else null
		if block_tex != null:
			# Crisp orthographic 2.5D wooden cube (top face = s x s, front 3D wall = s x extrude)
			var cube_r := Rect2(rect.position, Vector2(s, s + extrude))
			ci.draw_texture_rect(block_tex, cube_r, false, mod_col)
			# Subtle 1px wood-block seam outline so adjacent blocks read as real packed wooden pieces
			ci.draw_rect(Rect2(rect.position + Vector2(0.5, 0.5), Vector2(s - 1.0, s - 1.0)), Color(0.18, 0.11, 0.06, 0.18 * alpha), false, 1.0)
			if c2 >= 0 and c2 != color_idx:
				var c2_idx := posmod(c2, CraftTextures.WOOD_BASE.size())
				var tri := PackedVector2Array([
					rect.position + Vector2(1.0, 1.0),
					Vector2(rect.end.x - 1.0, rect.position.y + 1.0),
					Vector2(rect.position.x + 1.0, rect.end.y - 1.0)
				])
				var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
				var cols := PackedColorArray([mod_col, mod_col, mod_col])
				ci.draw_polygon(tri, cols, uvs, CraftTextures.get_wood_swatch(c2_idx))
				ci.draw_line(Vector2(rect.end.x - 1.0, rect.position.y + 1.0), Vector2(rect.position.x + 1.0, rect.end.y - 1.0), Color(COL_INK, 0.30 * alpha), 1.4)
		else:
			var wall_rect := Rect2(Vector2(rect.position.x, rect.end.y), Vector2(s, extrude))
			ci.draw_rect(wall_rect, Color(CraftTextures.WOOD_DARK[ci_idx], alpha), true)
			ci.draw_texture_rect(CraftTextures.get_wood_swatch(ci_idx), rect, false, mod_col)
	else:
		# Textured matte painted-wood Half-Triangle piece with real 3D bottom wooden bevel wall!
		var pts := _triangle_pts(rect, half_mode)
		if draw_shadow:
			var sh_pts := PackedVector2Array([pts[0] + Vector2(s * 0.10, extrude + s * 0.08), pts[1] + Vector2(s * 0.10, extrude + s * 0.08), pts[2] + Vector2(s * 0.10, extrude + s * 0.08)])
			ci.draw_colored_polygon(sh_pts, Color(0.08, 0.05, 0.02, 0.26 * alpha))
		# 3D extruded front face of triangle
		var ext_pts := PackedVector2Array([pts[0], pts[1], pts[2], pts[2] + Vector2(0, extrude * 0.85), pts[1] + Vector2(0, extrude * 0.85), pts[0] + Vector2(0, extrude * 0.85)])
		ci.draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(0, extrude * 0.82), pts[1] + Vector2(0, extrude * 0.82), pts[2] + Vector2(0, extrude * 0.82)]), Color(CraftTextures.WOOD_DARK[ci_idx], alpha))
		for ei in range(3):
			var p_a := pts[ei]
			var p_b := pts[(ei + 1) % 3]
			ci.draw_colored_polygon(PackedVector2Array([p_a, p_b, p_b + Vector2(0, extrude * 0.82), p_a + Vector2(0, extrude * 0.82)]), Color(CraftTextures.WOOD_DARK[ci_idx], alpha))
		var uvs := PackedVector2Array([
			(pts[0] - rect.position) / maxf(1.0, s),
			(pts[1] - rect.position) / maxf(1.0, s),
			(pts[2] - rect.position) / maxf(1.0, s)
		])
		var cols := PackedColorArray([mod_col, mod_col, mod_col])
		ci.draw_polygon(pts, cols, uvs, CraftTextures.get_wood_swatch(ci_idx))
		ci.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(CraftTextures.WOOD_DARK[ci_idx], 0.55 * alpha), 1.4, true)
		var _unused := ext_pts

	var center := rect.position + Vector2(s * 0.5, s * 0.48)
	if half_mode != 0:
		var pts_c := _triangle_pts(rect, half_mode)
		center = (pts_c[0] + pts_c[1] + pts_c[2]) / 3.0
	if special_id >= 0 and special_id < CardCatalog.SPECIAL_NAMES.size():
		var tilt := float((cell_seed % 7) - 3) * 0.028
		CraftStickers.draw_special_sticker(ci, center, s * (0.36 if half_mode == 0 else 0.24), special_id, tilt, alpha)
	elif half_mode == 0 and mood != "none":
		_draw_living_face(ci, center, s, mood, alpha)

static func _draw_living_face(ci: CanvasItem, center: Vector2, s: float, mood: String, alpha: float) -> void:
	var ink := Color(COL_INK, alpha)
	var ex := s * 0.15
	var ey := -s * 0.05
	match mood:
		"excited":
			ci.draw_circle(center + Vector2(-ex, ey), s * 0.055, ink)
			ci.draw_circle(center + Vector2(ex, ey), s * 0.055, ink)
			ci.draw_circle(center + Vector2(-ex * 1.4, ey + s * 0.08), s * 0.05, Color(0.88, 0.40, 0.38, 0.48 * alpha))
			ci.draw_circle(center + Vector2(ex * 1.4, ey + s * 0.08), s * 0.05, Color(0.88, 0.40, 0.38, 0.48 * alpha))
			ci.draw_arc(center + Vector2(0, s * 0.03), s * 0.085, 0.2, PI - 0.2, 10, ink, maxf(1.5, s * 0.035), true)
		"nervous":
			ci.draw_circle(center + Vector2(-ex, ey), s * 0.06, Color(COL_PAPER, alpha))
			ci.draw_circle(center + Vector2(ex, ey), s * 0.06, Color(COL_PAPER, alpha))
			ci.draw_circle(center + Vector2(-ex, ey), s * 0.03, ink)
			ci.draw_circle(center + Vector2(ex, ey), s * 0.03, ink)
			ci.draw_line(center + Vector2(-s * 0.09, s * 0.09), center + Vector2(s * 0.09, s * 0.07), ink, 1.5)
		"sleeping":
			ci.draw_arc(center + Vector2(-ex, ey + 1), s * 0.055, 0.2, PI - 0.2, 8, ink, maxf(1.5, s * 0.03), true)
			ci.draw_arc(center + Vector2(ex, ey + 1), s * 0.055, 0.2, PI - 0.2, 8, ink, maxf(1.5, s * 0.03), true)
			ci.draw_circle(center + Vector2(0, s * 0.08), s * 0.03, ink)
		"surprised":
			ci.draw_circle(center + Vector2(-ex, ey), s * 0.05, ink)
			ci.draw_circle(center + Vector2(ex, ey), s * 0.05, ink)
			ci.draw_arc(center + Vector2(0, s * 0.08), s * 0.065, 0.0, TAU, 10, ink, 1.6)
		"dizzy":
			for sx in [-1.0, 1.0]:
				var ec := center + Vector2(sx * ex, ey)
				ci.draw_line(ec + Vector2(-3, -3), ec + Vector2(3, 3), ink, 1.5)
				ci.draw_line(ec + Vector2(3, -3), ec + Vector2(-3, 3), ink, 1.5)
			ci.draw_arc(center + Vector2(0, s * 0.09), s * 0.07, PI + 0.3, TAU - 0.3, 8, ink, 1.5)

static func _triangle_pts(r: Rect2, h: int) -> PackedVector2Array:
	var tl := r.position + Vector2(1, 1)
	var tr := Vector2(r.end.x - 1, r.position.y + 1)
	var br := r.end - Vector2(1, 1)
	var bl := Vector2(r.position.x + 1, r.end.y - 1)
	match h:
		1: return PackedVector2Array([tl, tr, bl])
		2: return PackedVector2Array([tl, tr, br])
		3: return PackedVector2Array([tr, br, bl])
		_: return PackedVector2Array([tl, br, bl])

## Draws warm matte hand-brushed marker ink soaked directly into painted wood or kraft cardboard
## (no glossy vector stroke or white+black mobile-game outline!).
static func draw_marker_ink(ci: CanvasItem, font: Font, pos: Vector2, text: String, size_px: int, light_ink: bool = false, alpha: float = 1.0) -> void:
	if light_ink:
		# Matte warm cream chalk-paint on darker coral wood (gentle wood-grain recess shadow)
		ci.draw_string(font, pos + Vector2(1.0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(0.24, 0.08, 0.06, 0.28 * alpha))
		ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color("#f7eed8", 0.94 * alpha))
	else:
		# Matte dark espresso felt-tip marker ink on light painted wood or kraft cardboard
		ci.draw_string(font, pos + Vector2(0.0, 1.1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(1.0, 0.97, 0.88, 0.22 * alpha))
		ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color("#2c1b0e", 0.91 * alpha))

static func draw_wood_button(ci: CanvasItem, rect: Rect2, color_idx: int, title: String, subtitle: String, enabled: bool = true, charges: int = -1, max_charges: int = 3) -> void:
	CraftFonts.ensure_loaded()
	var alpha := 1.0 if enabled else 0.5
	var col := Color(PAPER[posmod(color_idx, PAPER.size())], alpha)
	var top := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 6.0))
	art().panel(ci, Rect2(rect.position + Vector2(0, 6), Vector2(rect.size.x, rect.size.y - 6.0)), Color(col.darkened(0.3), alpha))
	art().panel(ci, top, col, 0, 0, false)
	var ink := Color(COL_INK if col.get_luminance() > 0.5 else COL_PAPER, alpha)
	var fs := 32 if rect.size.y >= 84.0 else 27 if rect.size.y >= 62.0 else 22
	while fs > 13 and CraftFonts.craft_brush.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect.size.x - 34.0: fs -= 1
	var tw := CraftFonts.craft_brush.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ty := top.position.y + (top.size.y * 0.43 if not subtitle.is_empty() else (top.size.y * 0.44 if charges >= 0 else top.size.y * 0.52)) + float(fs) * 0.31
	ci.draw_string(CraftFonts.craft_brush, Vector2(top.position.x + (top.size.x - tw) * 0.5, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if not subtitle.is_empty():
		var sfs := 18 if rect.size.y >= 84.0 else 15 if rect.size.y >= 62.0 else 12
		while sfs > 9 and CraftFonts.craft_hand.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x > rect.size.x - 26.0: sfs -= 1
		var sw := CraftFonts.craft_hand.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
		ci.draw_string(CraftFonts.craft_hand, Vector2(top.position.x + (top.size.x - sw) * 0.5, ty + float(sfs) + 3.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color(ink, 0.9 * alpha))
	if charges >= 0:
		for i in range(max_charges):
			var at := Vector2(top.get_center().x + (float(i) - float(max_charges - 1) * 0.5) * 18.0, top.end.y - 11.0)
			ci.draw_colored_polygon(art().snipped(at, 6.0, 9), COL_INK)
			ci.draw_colored_polygon(art().snipped(at, 4.2, 9), Color("e9b23b") if i < charges else Color("8d867b"))

## Rarity-treated Boost Sticker Card with varied physical fasteners per rarity!
static func draw_rarity_sticker_card(ci: CanvasItem, rect: Rect2, card: Dictionary, anim_time: float, show_speaker: bool = true) -> Rect2:
	CraftFonts.ensure_loaded()
	var rank := int(card.get("rank", 0))
	draw_soft_shadow(ci, rect, Vector2(4, 8), 6.0, 0.40)

	match rank:
		0: # Common: matte cream sticker held by silver paperclip
			ci.draw_rect(rect, COL_PAPER, true)
			ci.draw_rect(rect, Color("#d4c7b0"), false, 1.5)
		1: # Uncommon: sage craft paper border held by starry washi tape
			ci.draw_rect(rect, Color("#77bd86"), true)
			ci.draw_rect(rect.grow(-4.0), COL_PAPER, true)
		2: # Rare: silver foil edge held by sky-blue pushpin
			ci.draw_rect(rect, Color("#c7d2dc"), true)
			ci.draw_rect(rect.grow(-4.5), COL_PAPER, true)
			ci.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color(1, 1, 1, 0.8), 2.0)
		3: # Epic: holographic paper border held by brass paperclip
			ci.draw_rect(rect, Color("#b998d6"), true)
			var shim := 0.5 + 0.5 * sin(anim_time * 2.5)
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * shim, 4.0)), Color("#8cd8e6", 0.7), true)
			ci.draw_rect(rect.grow(-5.0), COL_PAPER, true)
		_: # Legendary: gold foil with animated shimmer held by brass paperclip + corner washi
			ci.draw_rect(rect, Color("#e8be42"), true)
			var sx := fmod(anim_time * 90.0, rect.size.x + 60.0) - 30.0
			ci.draw_line(Vector2(rect.position.x + sx, rect.position.y), Vector2(rect.position.x + sx - 20.0, rect.end.y), Color(1, 0.98, 0.84, 0.72), 14.0)
			ci.draw_rect(rect.grow(-5.5), COL_PAPER, true)

	draw_peeling_corner(ci, rect, 11.0)
	match rank:
		0: draw_paperclip(ci, Vector2(rect.position.x + 24.0, rect.position.y - 4.0), false, -0.08, 36.0)
		1: draw_washi_tape(ci, Vector2(rect.position.x + 38.0, rect.position.y + 4.0), 54.0, -0.18)
		2: draw_thumbtack(ci, Vector2(rect.position.x + 18.0, rect.position.y + 10.0), "blue", 22.0)
		3: draw_paperclip(ci, Vector2(rect.position.x + 24.0, rect.position.y - 4.0), true, 0.09, 36.0)
		_:
			draw_paperclip(ci, Vector2(rect.position.x + 24.0, rect.position.y - 4.0), true, -0.06, 38.0)
			draw_thumbtack(ci, Vector2(rect.end.x - 54.0, rect.position.y + 10.0), "yellow", 20.0)

	var id := int(card.get("id", 0))
	var tx := rect.position.x + 50.0
	var spk_r := Rect2(rect.end.x - 50.0, rect.position.y + 6.0, 44.0, 40.0)
	var known := StickerPic.has(id)
	# How rare it is, in stars
	ci.draw_string(CraftFonts.button, Vector2(tx, rect.position.y + 27.0), String(card["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COL_INK)
	var nw := CraftFonts.button.get_string_size(String(card["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	for i in rank + 1: draw_foil_star(ci, Vector2(tx + nw + 16.0 + i * 15.0, rect.position.y + 21.0), 7.0)
	var words := StickerPic.say(id)
	var lh := 24.0 if known else rect.size.y - 40.0
	if known: StickerPic.draw(ci, Rect2(rect.position + Vector2(18, 38), Vector2(rect.size.x - 36, rect.size.y - 38 - lh - 8)), id, anim_time)
	var fs := 16
	while fs > 12 and CraftFonts.body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect.size.x - 28.0: fs -= 1
	if known:
		var ww := minf(rect.size.x - 24.0, CraftFonts.body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		ci.draw_string(CraftFonts.body, Vector2(rect.get_center().x - ww / 2, rect.end.y - 11.0), words, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, fs, Color("#4a3828"))
	else:
		ci.draw_multiline_string(CraftFonts.body, Vector2(tx, rect.position.y + 58.0), words, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 80.0, 13, 3, Color("#4a3828"))
	if show_speaker:
		var sc := spk_r.get_center()
		ci.draw_circle(sc, 16.0, Color("#3f7f57"))
		var p := PackedVector2Array()
		for v in [Vector2(-6, -3), Vector2(-2, -3), Vector2(2, -6), Vector2(2, 6), Vector2(-2, 3), Vector2(-6, 3)]: p.append(sc + v * 1.3 - Vector2(2, 0))
		ci.draw_colored_polygon(p, COL_PAPER)
		ci.draw_arc(sc + Vector2(1, 0), 7.0, -0.8, 0.8, 8, COL_PAPER, 2.0)
	return spk_r

static func draw_logo_craft(ci: CanvasItem, rect: Rect2) -> void:
	CraftTextures.ensure_loaded()
	if CraftTextures.art_logo != null:
		ci.draw_texture_rect(CraftTextures.art_logo, Rect2(rect.position + Vector2(4, 7), rect.size), false, Color(0.03, 0.05, 0.09, 0.34))
		ci.draw_texture_rect(CraftTextures.art_logo, rect, false)
	else:
		draw_cardboard_panel(ci, rect, 8.0)

## Draws the pale tan corrugated cardboard box tray + all 4 diagonal masking-tape corners (matching mockup 1:1)!
static func draw_board_box_tray(ci: CanvasItem, rect: Rect2) -> void:
	CraftTextures.ensure_loaded()
	draw_soft_shadow(ci, rect, Vector2(6, 12), 10.0, 0.44)
	if CraftTextures.art_board_tray != null:
		ci.draw_texture_rect(CraftTextures.art_board_tray, rect, false)
	else:
		draw_cardboard_panel(ci, rect, 9.0)
	# Photographed masking tape across TL, BL, BR corners (TR already has real tape on board_box_tray.png!)
	var ts := Vector2(rect.size.x * 0.145, rect.size.x * 0.048)
	var off := rect.size.x * 0.045
	draw_masking_tape(ci, Vector2(rect.position.x + off, rect.position.y + off), ts, -0.74)
	draw_masking_tape(ci, Vector2(rect.position.x + off, rect.end.y - off - 6.0), ts, 0.72)
	draw_masking_tape(ci, Vector2(rect.end.x - off, rect.end.y - off - 6.0), ts, -0.76)

static func draw_coaster(ci: CanvasItem, rect: Rect2, highlighted: bool = false) -> void:
	CraftTextures.ensure_loaded()
	draw_soft_shadow(ci, rect, Vector2(4, 8), 6.0, 0.38)
	var tint := Color("#fff3d4") if highlighted else Color.WHITE
	if CraftTextures.art_coaster != null:
		ci.draw_texture_rect(CraftTextures.art_coaster, rect, false, tint)
	else:
		draw_cardboard_panel(ci, rect, 6.0, tint)

static func draw_icon_button(ci: CanvasItem, rect: Rect2, tex: Texture2D, alpha: float = 1.0) -> void:
	draw_soft_shadow(ci, rect, Vector2(3, 6), 5.0, 0.38 * alpha)
	if tex != null:
		ci.draw_texture_rect(tex, rect, false, Color(1.0, 1.0, 1.0, alpha))
	else:
		draw_cardboard_panel(ci, rect, 5.0, Color(1.0, 1.0, 1.0, alpha))

## Full 2.5D Paper-Craft Space Backdrop - used across Gameplay AND Home/Menus so the world stays 100% cohesive!
static var place := ""      # the world picked in the shop, or nothing for the usual sky
static func draw_cosmos_backdrop(ci: CanvasItem, vp: Vector2, show_sky_props: bool, anim_time: float, compact_gameplay_sky: bool = false, show_planets: bool = true) -> void:
	CraftTextures.ensure_loaded()
	# Base full-bleed matte dark slate-navy construction paper
	if CraftTextures.art_bg_navy != null:
		ci.draw_texture_rect(CraftTextures.art_bg_navy, Rect2(Vector2.ZERO, vp), false)
	else:
		ci.draw_texture_rect(CraftTextures.navy_paper, Rect2(Vector2.ZERO, vp), true)

	if place != "":
		# A world from ABC 123 Journey, after dark
		load("res://scripts/Fam.gd").night(ci, place, Rect2(Vector2.ZERO, vp))
		show_sky_props = false
	if show_sky_props and CraftTextures.art_bg_hills != null:
		# Scale the top torn-paper sky & purple/peach hills cleanly into the top ~26% (gameplay) or ~35% (home)
		var sky_h := vp.y * (0.72 if compact_gameplay_sky else 1.0)
		var sky_y := (-vp.y * 0.032) if compact_gameplay_sky else 0.0
		ci.draw_texture_rect(CraftTextures.art_bg_hills, Rect2(0.0, sky_y, vp.x, sky_h), false)
		# Fill lower area cleanly with navy paper beneath the clipped sky art
		if sky_y + sky_h < vp.y:
			var lower_y := sky_y + sky_h - 4.0
			if CraftTextures.art_bg_navy != null:
				ci.draw_texture_rect_region(CraftTextures.art_bg_navy, Rect2(0.0, lower_y, vp.x, vp.y - lower_y), Rect2(0.0, 400.0, float(CraftTextures.art_bg_navy.get_width()), float(CraftTextures.art_bg_navy.get_height()) - 400.0))

		if show_planets:
			# Floating die-cut cardboard Saturn (top-center) & Rocket (top-right) matching mockup 1:1!
			var bob := sin(anim_time * 1.4) * (2.0 if compact_gameplay_sky else 3.2)
			if CraftTextures.art_saturn != null:
				var sw := 124.0 if compact_gameplay_sky else 150.0
				var sh := sw * 0.62
				var sy := (vp.y * 0.004 if compact_gameplay_sky else vp.y * 0.020) + bob
				var sr := Rect2(vp.x * 0.5 - sw * 0.5, sy, sw, sh)
				ci.draw_texture_rect(CraftTextures.art_saturn, Rect2(sr.position + Vector2(4, 7), sr.size), false, Color(0.03, 0.05, 0.09, 0.34))
				ci.draw_texture_rect(CraftTextures.art_saturn, sr, false)

			if CraftTextures.art_rocket != null:
				var rw := 62.0 if compact_gameplay_sky else 72.0
				var rh := rw * 1.24
				var rx := vp.x * 0.725
				var ry := (vp.y * 0.052 if compact_gameplay_sky else vp.y * 0.064) - bob
				var rr := Rect2(rx, ry, rw, rh)
				ci.draw_texture_rect(CraftTextures.art_rocket, Rect2(rr.position + Vector2(3, 6), rr.size), false, Color(0.03, 0.05, 0.09, 0.34))
				ci.draw_texture_rect(CraftTextures.art_rocket, rr, false)

	# Scattered little glued-on gold foil stars around the outer margins
	var star_pts := [
		Vector2(0.06, 0.31), Vector2(0.94, 0.30), Vector2(0.95, 0.34),
		Vector2(0.06, 0.80), Vector2(0.94, 0.78), Vector2(0.10, 0.94)
	]
	for idx in range(star_pts.size()):
		var sp: Vector2 = star_pts[idx]
		draw_foil_star(ci, Vector2(sp.x * vp.x, sp.y * vp.y), 5.5 if idx % 2 == 0 else 3.8, float(idx) * 0.45)

## What a special block does, as a picture with one short sentence. The voice reads the same words.
static func draw_block_tip(ci: CanvasItem, vp: Vector2, anchor: Vector2, title: String, sp: int, lift: float, desc: String) -> void:
	var w := minf(344.0, vp.x - 28.0)
	var h := 152.0
	var above := anchor.y - lift - h >= 14.0
	var r := Rect2(clampf(anchor.x - w / 2, 14.0, vp.x - w - 14.0), anchor.y - lift - h if above else minf(vp.y - h - 14.0, anchor.y + 34.0), w, h)
	draw_soft_shadow(ci, r, Vector2(4, 7), 7.0, 0.42)
	ci.draw_rect(r, COL_PAPER)
	ci.draw_rect(r, Color("#f2b632"), false, 3.0)
	var x := clampf(anchor.x, r.position.x + 18.0, r.end.x - 18.0)
	var y := r.end.y - 1.0 if above else r.position.y + 1.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x + 9, y), Vector2(x, y + (10.0 if above else -10.0))]), Color("#f2b632"))
	ci.draw_string(CraftFonts.button, r.position + Vector2(14, 24), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, COL_INK)
	if "Frozen" in desc: CraftStickers.draw_special_sticker(ci, Vector2(r.end.x - 22.0, r.position.y + 20.0), 13.0, 7)
	StickerPic.draw_key(ci, Rect2(r.position + Vector2(14, 32), Vector2(w - 28, 84)), "b%d" % sp, Time.get_ticks_msec() / 1000.0)
	var words := StickerPic.block_say(sp)
	var fs := 15
	while fs > 11 and CraftFonts.body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 20.0: fs -= 1
	var ww := CraftFonts.body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(CraftFonts.body, Vector2(r.get_center().x - ww / 2, r.end.y - 12.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#4a3828"))

## Tactile handmade craft tooltip note for mouse hover & thumb press/tap over anything special!
static func draw_craft_tooltip(ci: CanvasItem, vp: Vector2, anchor: Vector2, title: String, desc: String, sticker_id: int = -1, lift_px: float = 54.0) -> void:
	CraftFonts.ensure_loaded()
	if title.ends_with(" Block") and CardCatalog.SPECIAL_NAMES.has(title.trim_suffix(" Block")):
		draw_block_tip(ci, vp, anchor, title.trim_suffix(" Block"), sticker_id, lift_px, desc)
		return
	var has_icon := sticker_id >= 0
	var pad_l := 58.0 if has_icon else 14.0
	var pad_r := 14.0
	var max_w := minf(318.0, vp.x - 28.0)
	var text_w := max_w - pad_l - pad_r
	var title_w := CraftFonts.button.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var desc_sz := CraftFonts.body.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, 4)
	var box_w := clampf(maxf(title_w, desc_sz.x) + pad_l + pad_r, 170.0, max_w)
	var box_h := maxf(58.0 if has_icon else 48.0, 30.0 + desc_sz.y + 14.0)

	# Position above anchor by default (never covered by thumb!), flip below only if clipped at top
	var bx := clampf(anchor.x - box_w * 0.5, 14.0, vp.x - box_w - 14.0)
	var above := (anchor.y - lift_px - box_h) >= 14.0
	var by := (anchor.y - lift_px - box_h) if above else minf(vp.y - box_h - 14.0, anchor.y + 30.0)
	var r := Rect2(bx, by, box_w, box_h)

	# Soft tabletop shadow + warm cream paper note with kraft border
	draw_soft_shadow(ci, r, Vector2(4, 7), 7.0, 0.42)
	ci.draw_rect(r, COL_PAPER, true)
	ci.draw_rect(r, Color("#b89164"), false, 2.0)

	# Little cream paper pointer arrow aiming cleanly at the inspected item
	var tip_x := clampf(anchor.x, r.position.x + 18.0, r.end.x - 18.0)
	if above:
		var tri := PackedVector2Array([Vector2(tip_x - 8.0, r.end.y - 1.0), Vector2(tip_x + 8.0, r.end.y - 1.0), Vector2(tip_x, r.end.y + 8.0)])
		ci.draw_colored_polygon(tri, COL_PAPER)
		ci.draw_line(tri[0], tri[2], Color("#b89164"), 1.8)
		ci.draw_line(tri[1], tri[2], Color("#b89164"), 1.8)
	else:
		var tri := PackedVector2Array([Vector2(tip_x - 8.0, r.position.y + 1.0), Vector2(tip_x + 8.0, r.position.y + 1.0), Vector2(tip_x, r.position.y - 8.0)])
		ci.draw_colored_polygon(tri, COL_PAPER)
		ci.draw_line(tri[0], tri[2], Color("#b89164"), 1.8)
		ci.draw_line(tri[1], tri[2], Color("#b89164"), 1.8)

	# Cute tiny yellow pushpin pinning the top corner of the tooltip!
	draw_thumbtack(ci, Vector2(r.end.x - 12.0, r.position.y + 8.0), "yellow", 15.0)

	if has_icon:
		var ic := Vector2(r.position.x + 30.0, r.position.y + box_h * 0.52)
		if sticker_id >= 33 and sticker_id != 36:
			CraftStickers.draw_bonus_sticker(ci, ic, 19.0, sticker_id, -0.05, 1.0)
		else:
			CraftStickers.draw_special_sticker(ci, ic, 19.0, sticker_id, -0.05, 1.0)

	ci.draw_string(CraftFonts.button, Vector2(r.position.x + pad_l, r.position.y + 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COL_INK)
	ci.draw_multiline_string(CraftFonts.body, Vector2(r.position.x + pad_l, r.position.y + 39.0), desc, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_l - pad_r, 12, 4, Color("#4a3828"))

