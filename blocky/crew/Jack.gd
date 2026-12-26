extends Node2D
## Jack, the puppy in the pumpkin mask. His ears, head and chest move by bending the picture a little.
## The bending is worked out here and not on the graphics chip, which some phones can not handle.
const NX := 8
const NY := 10
var tex: Texture2D
var head_tilt := 0.0
var head_bob := 0.0
var ear_l := 0.0
var ear_r := 0.0
var breath := 0.0
var uvs := PackedVector2Array()
var order := PackedInt32Array()
var tint := PackedColorArray()

func _ready() -> void:
	for y in NY + 1: for x in NX + 1:
		uvs.append(Vector2(x / float(NX), y / float(NY)))
		tint.append(Color.WHITE)
	for y in NY: for x in NX:
		var a := y * (NX + 1) + x
		order.append_array([a, a + 1, a + NX + 2, a, a + NX + 2, a + NX + 1])

func bend(uv: Vector2, z: Vector2) -> Vector2:
	var p := (uv - Vector2(0.5, 0.5)) * z
	for e in [[0.30, ear_l, smoothstep(0.42, 0.24, uv.x)], [0.70, ear_r, smoothstep(0.58, 0.76, uv.x)]]:
		var w: float = e[2] * smoothstep(0.44, 0.22, uv.y)
		if w > 0.001:
			var ear := (Vector2(e[0], 0.34) - Vector2(0.5, 0.5)) * z
			p = p.lerp(ear + (p - ear).rotated(e[1]), w)
	var h := smoothstep(0.60, 0.45, uv.y)
	if h > 0.001:
		var neck := (Vector2(0.50, 0.56) - Vector2(0.5, 0.5)) * z
		p = p.lerp(neck + (p - neck).rotated(head_tilt) + Vector2(0, head_bob * z.y), h)
	var chest := smoothstep(0.92, 0.72, uv.y) * smoothstep(0.46, 0.62, uv.y)
	return Vector2(p.x * (1 + breath * chest), p.y - breath * 0.45 * z.y * chest)

func _draw() -> void:
	if tex == null: return
	var z := tex.get_size()
	var p := PackedVector2Array()
	for uv in uvs: p.append(bend(uv, z))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, p, tint, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
