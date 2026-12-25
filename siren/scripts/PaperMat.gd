extends ShaderMaterial
## A sheet of colored paper. Works like the plain material it replaces: set albedo_color and albedo_texture.
const SHADER: Shader = preload("res://siren/shaders/paper.gdshader")
const GRAIN: Texture2D = preload("res://siren/art/grain.png")
const BOX := 1
const TUBE := 2
var albedo_color := Color.WHITE:
	set(c):
		albedo_color = c
		set_shader_parameter("albedo_color", tone(c, pull))
var pull := 0.72
var albedo_texture: Texture2D

func _init(c := Color.WHITE, cut := 0, how_much := 0.72) -> void:
	pull = how_much
	shader = SHADER
	set_shader_parameter("grain", GRAIN)
	set_shader_parameter("cut", cut)
	albedo_color = c

func wrap(t: Texture2D) -> void:
	albedo_texture = t
	set_shader_parameter("picture", t)
	set_shader_parameter("use_picture", 2)

func skin(t: Texture2D) -> void:
	albedo_texture = t
	set_shader_parameter("picture", t)
	set_shader_parameter("use_picture", 1)

static func cut_for(mesh: Mesh) -> int:
	return BOX if mesh is BoxMesh else (TUBE if mesh is CylinderMesh else 0)

## The sheets of paper in the box: the same ones every game here is cut from.
const SHEETS := ["2a2622", "3d4350", "59606e", "8d867b", "b9b0a0", "d8cfbd", "fbf3e0", "c4472d", "a63a2a", "b0476a", "e4848e", "d9692a", "e07a2f", "e9b23b", "f6d68a", "4e7f4b", "3f6b4c", "6f9a55", "8fbf7a", "2a7f7a", "57879a", "2f5d8a", "2f6f8f", "8fc0c4", "b4d6cc", "7a3e5d", "4a4e8a", "8d78a8", "8a5a3a", "6b4430", "a8703f", "d3b083"]
static var _sheets: Array = []
static var _toned := {}

static func lab(c: Color) -> Vector3:
	var h := c.ok_hsl_h * TAU
	return Vector3(c.ok_hsl_l * 0.9, cos(h) * c.ok_hsl_s * (1.0 - absf(c.ok_hsl_l * 2 - 1) * 0.6), sin(h) * c.ok_hsl_s * (1.0 - absf(c.ok_hsl_l * 2 - 1) * 0.6))

## Moves a color toward the closest sheet of paper.
static func tone(c: Color, amount := 0.72) -> Color:
	var key := c.to_html() + str(amount)
	if _toned.has(key): return _toned[key]
	if _sheets.is_empty():
		for h in SHEETS: _sheets.append([Color(h), lab(Color(h))])
	var me := lab(c)
	# Bright lawn green turns into the softer green of a paper field
	if c.g > c.r * 1.15 and c.g > c.b * 1.15 and c.s > 0.3: c = Color.from_hsv(lerpf(c.h, 0.29, 0.5), c.s * 0.82, c.v * 0.86, c.a)
	var best: Color = _sheets[0][0]
	var near := INF
	for q in _sheets:
		var d: Vector3 = me - q[1]
		d.x *= 1.5
		if d.length_squared() < near:
			near = d.length_squared()
			best = q[0]
	var out := c.lerp(best, amount)
	out.a = c.a
	_toned[key] = out
	return out
