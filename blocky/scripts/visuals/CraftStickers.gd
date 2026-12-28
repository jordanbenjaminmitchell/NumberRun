class_name CraftStickers
extends RefCounted

## Real hand-illustrated die-cut paper craft stickers (res://blocky/assets/art/stickers/sticker_0..35.png),
## matching the exact warm inked paper-sticker aesthetic on wooden toy blocks, plus Boss Puppets
## and the stage-by-stage Cardboard Spaceship (zero emojis, zero fallback fonts).

const INK := Color("#2a1e16")
const CREAM := Color("#faf5e8")
const CORAL := Color("#e0625b")
const GOLD := Color("#f2d558")
const MINT := Color("#77bd86")
const SKY := Color("#66a8d1")
const PLUM := Color("#8b6c94")
const ORANGE := Color("#e58e49")
const KRAFT := Color("#c8a67c")

## Draws an illustrated die-cut paper sticker with slight organic tilt and soft peel-edge shadow.
static func draw_special_sticker(ci: CanvasItem, center: Vector2, radius: float, special_id: int, tilt: float = 0.0, alpha: float = 1.0) -> void:
	CraftTextures.ensure_loaded()
	# The block that picks up a column is a spaceship. The sparkle that was drawn for it belongs to the Wild Spark, number 36.
	var sid := 35 if special_id == 32 else 32 if special_id == 36 else special_id if special_id in [33, 34, 35] else posmod(special_id, 33)
	var tex := CraftTextures.get_sticker(sid)
	var sz := radius * 2.18
	if tex != null:
		ci.draw_set_transform(center, tilt, Vector2.ONE)
		var r := Rect2(Vector2(-sz * 0.5, -sz * 0.5), Vector2(sz, sz))
		# Soft contact shadow beneath the paper sticker
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(1.4, 2.2), r.size), false, Color(0.08, 0.05, 0.02, 0.26 * alpha))
		ci.draw_texture_rect(tex, r, false, Color(1.0, 1.0, 1.0, alpha))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	# Clean craft fallback if texture unavailable
	_die_cut_backing(ci, center, radius, tilt, alpha)
	_draw_star(ci, center, radius * 0.65, Color(GOLD, alpha), Color(INK, alpha))

## Draws a bonus craft badge sticker (33=3D Folded Gold Star, 34=Mini Rocket Charm, 35=Retro UFO).
static func draw_bonus_sticker(ci: CanvasItem, center: Vector2, radius: float, bonus_idx: int, tilt: float = 0.0, alpha: float = 1.0) -> void:
	CraftTextures.ensure_loaded()
	var tex := CraftTextures.get_sticker(clampi(bonus_idx, 33, 35))
	var sz := radius * 2.18
	if tex != null:
		ci.draw_set_transform(center, tilt, Vector2.ONE)
		var r := Rect2(Vector2(-sz * 0.5, -sz * 0.5), Vector2(sz, sz))
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(1.8, 2.8), r.size), false, Color(0.05, 0.07, 0.11, 0.34 * alpha))
		ci.draw_texture_rect(tex, r, false, Color(1.0, 1.0, 1.0, alpha))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_draw_star(ci, center, radius * 0.85, Color(GOLD, alpha), Color(INK, alpha))

static func _die_cut_backing(ci: CanvasItem, c: Vector2, r: float, tilt: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	var sh := PackedVector2Array()
	var n := 14
	for i in range(n):
		var a := float(i) * TAU / float(n) + tilt
		var wobble := 1.0 + sin(float(i) * 2.7 + tilt * 5.0) * 0.05
		var v := c + Vector2(cos(a), sin(a)) * (r * wobble)
		pts.append(v)
		sh.append(v + Vector2(1.4, 2.2))
	ci.draw_colored_polygon(sh, Color(0.10, 0.06, 0.02, 0.28 * alpha))
	ci.draw_colored_polygon(pts, Color(CREAM, alpha))
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	ci.draw_polyline(outline, Color(INK, 0.22 * alpha), 1.1, true)

static func draw_boss_puppet(ci: CanvasItem, center: Vector2, r: float, boss_name: String) -> void:
	CraftTextures.ensure_loaded()
	# Map each cardboard boss to its closest hand-illustrated space sticker + angry craft eyebrows!
	var sid := 16 # Meteor default
	if boss_name == "Cardboard Moon":
		sid = 1
	elif boss_name == "Paint Chameleon":
		sid = 27
	elif boss_name == "Paper-Ball Tosser":
		sid = 16
	elif boss_name == "Papier-Mâché Planet" or boss_name.contains("Planet"):
		sid = 28
	elif boss_name == "Fridge-Box Monster":
		sid = 7
	elif boss_name == "Torn-Paper Hole":
		sid = 9
	elif boss_name.contains("Clock") or boss_name.contains("Sprinter") or boss_name.contains("Bell"):
		sid = 26
	draw_special_sticker(ci, center, r * 1.08, sid, -0.06, 1.0)

## Draws Liam & Ezra's homemade cardboard spaceship growing piece-by-piece across stages 1..10!
static func draw_spaceship(ci: CanvasItem, center: Vector2, scale_v: float, stages_built: int) -> void:
	CraftTextures.ensure_loaded()
	var s := scale_v
	var c := center
	# Stage 1+: Corrugated milk-carton cardboard hull with cast shadow
	var hull := Rect2(c + Vector2(-24 * s, -22 * s), Vector2(48 * s, 54 * s))
	ci.draw_rect(Rect2(hull.position + Vector2(4 * s, 6 * s), hull.size), Color(0.04, 0.06, 0.10, 0.34), true)
	ci.draw_texture_rect(CraftTextures.kraft_cardboard, hull, true)
	ci.draw_rect(hull, INK, false, 1.8)
	# Stage 2+: Painted red wooden cone nose
	if stages_built >= 2:
		var nose := PackedVector2Array([c + Vector2(0, -52 * s), c + Vector2(26 * s, -22 * s), c + Vector2(-26 * s, -22 * s)])
		ci.draw_colored_polygon(nose, CORAL)
		_stroke_poly(ci, nose, INK, 1.8)
	# Stage 3+: Bottle-cap porthole window
	if stages_built >= 3:
		ci.draw_circle(c + Vector2(0, -4 * s), 13 * s, GOLD)
		ci.draw_circle(c + Vector2(0, -4 * s), 9 * s, SKY)
		ci.draw_arc(c + Vector2(0, -4 * s), 13 * s, 0.0, TAU, 16, INK, 1.6)
	# Stage 4+: Toilet-paper-tube side boosters + brass brads
	if stages_built >= 4:
		for sx in [-1.0, 1.0]:
			var tube := Rect2(c + Vector2(sx * 28 * s - 7 * s, 4 * s), Vector2(14 * s, 32 * s))
			ci.draw_rect(Rect2(tube.position + Vector2(2 * s, 3 * s), tube.size), Color(0.04, 0.06, 0.10, 0.28), true)
			ci.draw_texture_rect(CraftTextures.kraft_cardboard, tube, true, Color(0.88, 0.80, 0.72))
			ci.draw_rect(tube, INK, false, 1.5)
	# Stage 5+: Tin-foil cardboard wings
	if stages_built >= 5:
		var wl := PackedVector2Array([c + Vector2(-24 * s, 4 * s), c + Vector2(-50 * s, 32 * s), c + Vector2(-24 * s, 30 * s)])
		var wr := PackedVector2Array([c + Vector2(24 * s, 4 * s), c + Vector2(50 * s, 32 * s), c + Vector2(24 * s, 30 * s)])
		ci.draw_colored_polygon(wl, Color("#d4dde4"))
		ci.draw_colored_polygon(wr, Color("#d4dde4"))
		_stroke_poly(ci, wl, INK, 1.5)
		_stroke_poly(ci, wr, INK, 1.5)
	# Stage 6+: String & paperclip antenna
	if stages_built >= 6:
		ci.draw_line(c + Vector2(0, -52 * s), c + Vector2(0, -72 * s), INK, 2.0)
		ci.draw_circle(c + Vector2(0, -74 * s), 5 * s, GOLD)
	# Stage 7+: Paper flames underneath
	if stages_built >= 7:
		var fl := PackedVector2Array([c + Vector2(-14 * s, 32 * s), c + Vector2(0, 56 * s), c + Vector2(14 * s, 32 * s)])
		ci.draw_colored_polygon(fl, ORANGE)
		var fl2 := PackedVector2Array([c + Vector2(-7 * s, 32 * s), c + Vector2(0, 46 * s), c + Vector2(7 * s, 32 * s)])
		ci.draw_colored_polygon(fl2, GOLD)
	# Stage 8+: Little paper pennant flag on the side
	if stages_built >= 8:
		ci.draw_line(c + Vector2(24 * s, -16 * s), c + Vector2(46 * s, -24 * s), INK, 1.8)
		var flag := PackedVector2Array([c + Vector2(32 * s, -20 * s), c + Vector2(52 * s, -28 * s), c + Vector2(44 * s, -12 * s)])
		ci.draw_colored_polygon(flag, MINT)
	# Stage 9+: Illustrated smiling gold star sticker on hull!
	if stages_built >= 9:
		draw_special_sticker(ci, c + Vector2(0, 16 * s), 10 * s, 2, -0.08, 1.0)
	# Stage 10+: Twin side mini-rockets
	if stages_built >= 10:
		for sx in [-1.0, 1.0]:
			var fls := PackedVector2Array([c + Vector2(sx * 28 * s - 5 * s, 36 * s), c + Vector2(sx * 28 * s, 50 * s), c + Vector2(sx * 28 * s + 5 * s, 36 * s)])
			ci.draw_colored_polygon(fls, CORAL)

static func _draw_star(ci: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := float(i) * PI / 5.0 - PI * 0.5
		var rad := r * 0.45 if (i % 2 == 1) else r
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	ci.draw_colored_polygon(pts, fill)
	_stroke_poly(ci, pts, stroke, 1.3)

static func _stroke_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	ci.draw_polyline(closed, col, w, true)
