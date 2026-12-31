class_name FireFx
extends Control
## Flames of cut paper rising from the bottom edge. "level" follows the Heat tiers: 0 none, 1 Warm (embers), 2 In stroke
## (low flames), 3 On fire (tall flames), 4 Dead stroke (a blue-white core).

const NAMES := ["", "Warm", "In stroke", "On fire", "Dead stroke"]
const HEIGHTS := [0.0, 0.2, 0.55, 0.85, 1.0]

var level := 0
var sides := Vector2.ZERO     # the share of the width left free on the left and the right
var t := 0.0


## Heat 1 Warm, 2 In stroke, 3-4 On fire, 5+ Dead stroke.
static func level_for(heat: int) -> int:
	if heat >= Scorer.HEAT_DEAD:
		return 4
	if heat >= Scorer.HEAT_FIRE:
		return 3
	if heat >= Scorer.HEAT_STROKE:
		return 2
	return 1 if heat >= 1 else 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if level > 0:
		t += delta
		queue_redraw()


func _draw() -> void:
	paint(self, Rect2(size.x * sides.x, 0, size.x * (1.0 - sides.x - sides.y), size.y), level, t)


## Draws flames into rect r on any canvas item, so the table can burn too: a red, an orange and a
## yellow sheet, each cut into tongues that sway on their own.
static func paint(ci: CanvasItem, r: Rect2, lvl: int, time: float, px: float = 3.0, alpha: float = 1.0) -> void:
	if lvl <= 0 or r.size.x < 4 or r.size.y < 4:
		return
	var max_h: float = HEIGHTS[lvl] * r.size.y
	if lvl >= 2:
		var cols := [Color("c4472d"), Color("d9692a"), Color("f0c04a")]
		if lvl >= 4: cols = [Color("d9692a"), Color("5f9cc9"), Color("e8f3f8")]
		var n := maxi(1, roundi(r.size.x / 26.0))
		for k in 3:
			var tall := max_h * (1.0 - k * 0.27)
			for g in n:
				var cx := r.position.x + (g + 0.5 + (0.25 if k == 1 else 0.0) * (1 if g < n - 1 else 0)) / n * r.size.x
				var hw := r.size.x / n * (0.72 - k * 0.16)
				var h := tall * (0.7 + 0.3 * (0.5 + 0.5 * sin(time * 5.3 + g * 2.9 + k)))
				var lean := sin(time * 3.1 + g + k * 0.7) * hw * 0.35
				var pts := PackedVector2Array()
				for q: Vector2 in TONGUE: pts.append(Vector2(clampf(cx + q.x * hw + lean * q.y * q.y, r.position.x, r.end.x), r.end.y - q.y * h))
				if Geometry2D.triangulate_polygon(pts).size() > 0: ci.draw_colored_polygon(pts, Color(cols[k], alpha))
	# Scraps drift up at every level (none with Particles at Minimum).
	for e in (0 if Fx.minimal_particles else 2 + lvl * 2):
		var ph := fmod(time * (0.45 + 0.1 * lvl) + e * 0.37, 1.0)
		var p := Vector2(r.position.x + fmod(e * 53.0 + sin(time * 1.3 + e) * 9.0 + r.size.x, r.size.x), r.end.y - ph * r.size.y * 1.2)
		var c := Color("cfe6f2") if lvl >= 4 and e % 2 == 0 else Color("f0a83a")
		var s := px * 0.6
		var a := time * 2.0 + e
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * s, p + Vector2.from_angle(a + 1.9) * s, p + Vector2.from_angle(a + 4.0) * s]), Color(c, (1.0 - ph) * alpha))

const TONGUE := [Vector2(-0.8, 0), Vector2(-1, 0.18), Vector2(-0.82, 0.38), Vector2(-0.45, 0.58), Vector2(-0.18, 0.8), Vector2(0.06, 1.0), Vector2(0.2, 0.76), Vector2(0.5, 0.55), Vector2(0.86, 0.36), Vector2(1, 0.16), Vector2(0.8, 0)]
