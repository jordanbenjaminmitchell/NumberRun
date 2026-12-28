class_name Slosh
extends RefCounted
## Water in a container: it pours in as a stream, the top rocks and settles, and drops jump where the stream lands.
const N := 15
var level := 0.0
var going := 0.0          # speed of the level
var flow := 0.0           # how thick the stream is, 0 to 1
var hit := 0.7            # where the stream lands, from left to right
var h := PackedFloat32Array()
var v := PackedFloat32Array()
var drops: Array = []     # [place, speed], in pixels from where the stream lands
var t := 0.0

func _init(at := 0.0) -> void:
	level = at
	h.resize(N)
	v.resize(N)

## want is the new level, rate how much of it goes in per second.
func step(d: float, want: float, rate: float) -> void:
	d = minf(d, 0.05)
	t += d
	var far := absf(want - level)
	# A long way goes faster, and the end of a pour is a trickle
	going = move_toward(going, rate * maxf(1.0, far / maxf(rate, 0.01) * 1.6) if far > 0.0005 else 0.0, d * rate * 9)
	level = move_toward(level, want, maxf(going, rate * 0.3) * d)
	var pours := want - level > 0.0005
	flow = move_toward(flow, 1.0 if pours else 0.0, d * (7 if pours else 9))
	if Art.calm():
		h.fill(0)
		drops.clear()
		return
	if flow > 0.3 and level > 0:
		var c := clampi(int(hit * N), 1, N - 2)
		v[c] += (330 + 260 * sin(t * 31)) * d * flow
		if randf() < d * 26 * flow: drops.append([Vector2(randf_range(-5, 5), 0), Vector2(randf_range(-90, 90), randf_range(-210, -90))])
	for q in drops:
		q[1].y += 760 * d
		q[0] += q[1] * d
	drops = drops.filter(func(q): return q[0].y < 6)
	for n in 2:
		var s := d / 2
		var sum := 0.0
		for i in N:
			var a := h[maxi(i - 1, 0)]
			var b := h[mini(i + 1, N - 1)]
			v[i] += ((a + b - 2 * h[i]) * 900 - h[i] * 26 - v[i] * 2.3) * s
		for i in N:
			h[i] = clampf(h[i] + v[i] * s, -16, 16)
			sum += h[i]
		# Water does not come from nowhere
		for i in N: h[i] -= sum / N

## A push from the side, for a container that was moved or set down.
func rock(by: float) -> void:
	if Art.calm(): return
	for i in N: v[i] += by * (float(i) / (N - 1) - 0.5) * 2

## The top of the water from left to right.
func top(x0: float, x1: float, y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in N: out.append(Vector2(lerpf(x0, x1, i / float(N - 1)), y + h[i]))
	return out

## The stream, from a spout to the water, with the drops it throws up.
func stream(ci: CanvasItem, from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	if flow < 0.02 and drops.is_empty(): return
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 9:
		var f := i / 8.0
		var p := Vector2(lerpf(from.x, to.x, 1 - pow(1 - f, 2.0)), lerpf(from.y, to.y, f * f * 0.6 + f * 0.4))
		var w := wide * flow * lerpf(0.62, 0.4, f) * (1 + (0.0 if Art.calm() else sin(t * 26 - f * 9) * 0.1))
		l.append(p - Vector2(w, 0))
		r.append(p + Vector2(w, 0))
	r.reverse()
	if flow > 0.02:
		ci.draw_colored_polygon(l + r, color)
		ci.draw_polyline(l, color.lightened(0.45), 3, true)
	for q in drops: ci.draw_colored_polygon(Art.snipped(to + q[0], 5, 6), color.lightened(0.2))
