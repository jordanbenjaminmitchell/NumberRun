class_name BoardPaper
extends Control
## The inside of the cardboard box: the grid, and the wooden blocks that stand on it.
## It used to be a small live 3D scene. Some phones have a graphics driver that stops the whole app when a screen like that
## is drawn inside another one, so now everything is flat pictures, drawn from the back row to the front.
const CUBE_H := 0.58         # how tall a block is, compared with its width
const WALL := 0.175          # how much of its front can be seen
const FIT := 0.986
const LIGHT := Color(1.38, 1.33, 1.15)      # the lamp over the table
const DARK := Color(0.10, 0.06, 0.03, 0.40)

var geo: BoardGeo = null
var g := {}
var floor_tex: Texture2D = null
var kraft: Texture2D = null
var floor_id := -1
var snap := 0.0
var snapped: Array = []
var time := 0.0
var pops := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	kraft = load("res://blocky/assets/art/baked/plain_kraft.png")
	if DisplayServer.get_name() == "headless": visible = false

func cell(n: int) -> float: return size.y / (n + 0.44)
func corner(n: int) -> Vector2: return size / 2 - Vector2(0.5 * n, 0.5 * n + 0.077) * cell(n)

# ---- where things are, in the places of the whole screen
func project_floor_rect(gx: int, gy: int, n: int) -> Rect2:
	var c := cell(n)
	return Rect2(position + corner(n) + Vector2(gx, gy) * c, Vector2(c, c))

## The top of a block is drawn exactly over its square, and the front hangs below it.
func project_top_rect(gx: int, gy: int, n: int) -> Rect2: return project_floor_rect(gx, gy, n)
func project_cell_top_center(gx: int, gy: int, n: int) -> Vector2: return project_floor_rect(gx, gy, n).get_center()
func screen_to_grid_f(p: Vector2, n: int, _plane := 0.0) -> Vector2:
	if size.y < 4: return Vector2(-10, -10)
	return (p - position - corner(n)) / cell(n)

func sync_board(game: Dictionary, r: Rect2, snap_timer := 0.0, snap_cells: Array = [], anim_time := 0.0, pop_cells: Dictionary = {}) -> void:
	if game.is_empty(): return
	position = r.position
	size = r.size
	g = game
	geo = BoardGeo.get_board(int(g["board"]))
	if geo.id != floor_id:
		floor_id = geo.id
		floor_tex = load("res://blocky/assets/art/baked/grid_%d.png" % geo.id)
	snap = snap_timer
	snapped = snap_cells
	time = anim_time
	pops = pop_cells
	queue_redraw()

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	if geo == null or g.is_empty(): return
	var n := geo.size
	var c := cell(n)
	var o := corner(n)
	draw_texture_rect(kraft, Rect2(Vector2.ZERO, size), false, LIGHT)
	draw_texture_rect(floor_tex, Rect2(o, Vector2(n, n) * c), false, LIGHT)
	# The sides of the box keep the light away at the top and on the left
	for i in 4:
		draw_rect(Rect2(0, 0, size.x, o.y + c * (0.05 + i * 0.05)), Color(DARK, 0.14))
		draw_rect(Rect2(0, 0, o.x + c * (0.02 + i * 0.03), size.y), Color(DARK, 0.12))
	var b: Array = g["b"]
	for y in n: for x in n: shade(b, x, y, n, o, c)
	var armor: Dictionary = g.get("armor", {})
	var dim := -1
	if String(g.get("boss", "")) == "Cardboard Moon" and not bool(g.get("eclipse_lifted", false)): dim = int(g.get("dim", -1))
	for y in n: for x in n:
		var i := x + n * y
		if geo.mask[i] == 1 and b[i] != null: block(b[i], i, x, y, o, c, armor.has(i), dim)

func whole(b: Array, x: int, y: int, n: int) -> bool:
	if x < 0 or y < 0 or x >= n or y >= n: return false
	var q: Variant = b[x + n * y]
	return q != null and int(q.get("h", 0)) == 0

## The shadow on one empty square, from the blocks to the left, above, and in between. Each spot is only darkened once.
func shade(b: Array, x: int, y: int, n: int, o: Vector2, c: float) -> void:
	if whole(b, x, y, n): return
	var left := whole(b, x - 1, y, n)
	var top := whole(b, x, y - 1, n)
	var between := whole(b, x - 1, y - 1, n)
	var at := o + Vector2(x, y) * c
	var w := 0.18 * c
	var h := 0.36 * c
	if left:
		var from := 0.0 if between else 0.16 * c
		draw_rect(Rect2(at + Vector2(0, from), Vector2(w, c - from)), DARK)
	elif between and not top: draw_rect(Rect2(at, Vector2(w, h)), DARK)
	if top:
		var from := w if left else 0.0 if between else 0.16 * c
		draw_rect(Rect2(at + Vector2(from, 0), Vector2(c - from, h)), DARK)

func block(tile: Dictionary, i: int, x: int, y: int, o: Vector2, c: float, frozen: bool, dim: int) -> void:
	var color := posmod(int(tile["c"]), 4)
	var half := int(tile.get("h", 0))
	var sp := int(tile.get("s", -1))
	var second := int(tile.get("c2", -1))
	var burning := sp == 8 or bool(tile.get("burn", false))
	var wide := 1.0
	var tall := 1.0
	var up := 0.0
	if snap > 0.0 and snapped.has(Vector2i(x, y)):
		var sq := sin(clampf(snap / 0.22, 0.0, 1.0) * PI)
		tall = 1.0 - sq * 0.45
		wide = 1.0 + sq * 0.03
	if pops.has(i):
		var bounce := sin(clampf(float(pops[i]), 0.0, 1.0) * PI) * 0.16
		wide += bounce * 0.65
		tall += bounce * 1.1
		up += bounce * 0.5
	if sp == 13:
		var jelly := sin(time * 5.8 + i * 0.9) * 0.055
		wide += jelly
		tall -= jelly * 3
	elif burning: tall += sin(time * 13.0 + i * 1.7) * 0.06
	elif sp == 15 or sp == 32: up += absf(sin(time * 7.0 + i)) * 0.05
	var tint := Color(1.06, 1.05, 1.03)
	if frozen: tint = Color(0.86, 1.02, 1.12)
	elif burning: tint = Color(1.15, 0.86, 0.62)
	elif dim >= 0 and color == dim: tint = Color(0.46, 0.48, 0.62)
	var edge := c * FIT * wide
	var r := Rect2(o + Vector2(x + 0.5, y + 0.5 - up) * c - Vector2(edge, edge) / 2, Vector2(edge, edge))
	var wall := WALL * c * tall
	var tex := CraftTextures.get_wood_swatch(color)
	if half:
		half_block(tex, r, half, wall, tint)
		return
	# The front in the shade, and the top in the light with a worn edge
	var z := tex.get_size()
	draw_texture_rect_region(tex, Rect2(r.position.x, r.end.y - 1, r.size.x, wall + 1), Rect2(0, z.y * 0.8, z.x, z.y * 0.2), Color(tint.r * 0.62, tint.g * 0.60, tint.b * 0.62))
	draw_texture_rect(tex, r, false, tint)
	if second >= 0 and second != int(tile["c"]):
		var p := CraftDraw._triangle_pts(r.grow(-1), 1)
		draw_colored_texture(CraftTextures.get_wood_swatch(posmod(second, 4)), r, p, tint)
	draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, c * 0.035))), Color(1, 0.98, 0.9, 0.34))
	draw_rect(Rect2(r.position, Vector2(maxf(1.0, c * 0.03), r.size.y)), Color(1, 0.98, 0.9, 0.2))
	draw_rect(Rect2(r.position.x, r.end.y - maxf(1.0, c * 0.03), r.size.x, maxf(1.0, c * 0.03)), Color(0.2, 0.1, 0.05, 0.22))
	if frozen:
		draw_rect(r.grow(c * 0.02), Color(0.74, 0.93, 1.0, 0.42))
		draw_rect(Rect2(r.position.x, r.end.y, r.size.x, wall), Color(0.6, 0.85, 1.0, 0.4))

func half_block(tex: Texture2D, r: Rect2, half: int, wall: float, tint: Color) -> void:
	var p := CraftDraw._triangle_pts(r, half)
	var under := PackedVector2Array()
	for v in p: under.append(v + Vector2(r.size.x * 0.17, r.size.y * 0.3))
	draw_colored_polygon(under, DARK)
	for s in [1.0, 0.66, 0.33]:
		var low := PackedVector2Array()
		for v in p: low.append(v + Vector2(0, wall * s))
		draw_colored_texture(tex, Rect2(r.position + Vector2(0, wall * s), r.size), low, Color(tint.r * 0.62, tint.g * 0.60, tint.b * 0.62))
	draw_colored_texture(tex, r, p, tint)

func draw_colored_texture(tex: Texture2D, r: Rect2, p: PackedVector2Array, tint: Color) -> void:
	var uv := PackedVector2Array()
	for v in p: uv.append((v - r.position) / r.size)
	draw_polygon(p, PackedColorArray([tint]), uv, tex)
