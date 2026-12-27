class_name Soapy
extends RefCounted
## Soap bubbles that behave like soap bubbles. Every game that has bubbles uses these.
## They rise, slow down in the air, drift on a breeze and wobble like jelly. They bump into each other and into walls, cling together
## with a flat film in between, get blown away by a finger, and burst from the spot that was touched.
## All of it is in pixels and seconds. Every bubble is a Dictionary, and `what` is whatever the game wants to keep in it.
const MOST := 48
const GOLD := 2.399963
var list: Array = []
var bursts: Array = []       # films that are pulling back: {p, r, a, t, off}
var drops: Array = []        # the wet bits of a burst: {p, v, r, t}
var room := Rect2(0, 0, 1280, 720)
var roof := true             # is there a ceiling?
var gust := 60.0             # how strong the breeze is
var lift := 90.0             # how much they want to go up
var sticky := false          # do they cling together?
var melt := false            # do two small ones become a bigger one?
var t := 0.0
var rng := RandomNumberGenerator.new()

func _init() -> void: rng.randomize()

func add(p: Vector2, r: float, v := Vector2.ZERO, what: Variant = null, grown := false) -> Dictionary:
	if list.size() >= MOST: list.pop_front()
	var b := {p = p, v = v, r = r if grown else r * 0.25, want = r, jelly = Vector2.ZERO, jv = Vector2.ZERO, seed = rng.randf() * TAU, age = 0.0, life = 9999.0,
		home = null, pull = 0.0, lift = 1.0, near = 0.0, off = false, what = what}
	list.append(b)
	return b

func find(what: Variant) -> Dictionary:
	for b in list: if b.what == what: return b
	return {}

## The bubble under a finger. The one in front comes first.
func at(p: Vector2, spare := 14.0) -> Dictionary:
	for i in range(list.size() - 1, -1, -1): if list[i].p.distance_to(p) < list[i].r + spare: return list[i]
	return {}

## A push out of shape. dir is the way it is pressed together, and a stretch has a minus.
static func dent(b: Dictionary, dir: Vector2, much: float) -> void:
	var a := dir.angle() * 2
	b.jv -= Vector2(cos(a), sin(a)) * much

## The air a moving finger, a ball or a child pushes along.
func breeze(p: Vector2, v: Vector2, wide := 170.0) -> void:
	for b in list:
		var d: float = maxf(0.0, b.p.distance_to(p) - b.r)
		if d > wide: continue
		var f := 1.0 - d / wide
		var push := v.limit_length(1400) * f * 0.09 * 60.0 / maxf(26.0, b.r)
		b.v = (b.v + push).limit_length(900)
		dent(b, v, minf(v.length() * f * 0.004, 2.4))

## Something solid that bubbles can not pass through.
func shove(c: Vector2, r: float, v := Vector2.ZERO) -> void:
	for b in list:
		var d: Vector2 = b.p - c
		var gap: float = d.length() - b.r - r
		if gap > 0: continue
		var n := d.normalized() if d.length() > 0.1 else Vector2.UP
		b.p -= n * gap * 0.5
		var into: float = (b.v - v).dot(n)
		if into < 0:
			b.v -= n * into * 1.3
			dent(b, n, minf(-into * 0.006, 2.5))

func pop(b: Dictionary, from: Variant = null) -> void:
	list.erase(b)
	var a: float = ((from as Vector2) - b.p).angle() if from is Vector2 and (from as Vector2).distance_to(b.p) > 4 else rng.randf() * TAU
	bursts.append({p = b.p, r = b.r, a = a, t = 0.0, off = b.off, seed = b.seed})
	var n := int(7 + b.r * 0.16)
	for i in n:
		# The film pulls back from the hole, so the wet bits fly to the far side
		var q := a + PI + (float(i) / n - 0.5) * TAU * 0.86
		var out := Vector2.from_angle(q)
		drops.append({p = b.p + out * b.r * 0.9, v = out * rng.randf_range(90, 250) - Vector2.from_angle(a) * 70 + b.v * 0.5, r = rng.randf_range(1.6, 3.4) + b.r * 0.022, t = 0.0})
	if drops.size() > 160: drops = drops.slice(-160)
	# Its neighbors feel it
	for o in list:
		var d: Vector2 = o.p - b.p
		var gap: float = d.length() - o.r - b.r
		if gap > 90: continue
		var f := 1.0 - maxf(0.0, gap) / 90.0
		o.v += d.normalized() * 130.0 * f * minf(1.6, b.r / maxf(20.0, o.r))
		dent(o, d, 2.2 * f)

## Higher for a small bubble, lower for a big one.
static func pitch(b: Dictionary) -> float: return clampf(1.9 - b.r * 0.011, 0.8, 1.75)

# ---------------------------------------------------------------- moving
func step(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	var n := 2 if d > 0.012 else 1
	for i in n: _move(d / n)
	for q in bursts: q.t += d
	bursts = bursts.filter(func(q): return q.t < 0.2)
	for q in drops:
		q.t += d
		q.v.y += 700 * d
		q.v *= exp(-d * 1.6)
		q.p += q.v * d
	drops = drops.filter(func(q): return q.t < 0.8)
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i]
		if b.age > b.life: pop(b)
		elif not roof and b.p.y < room.position.y - b.r * 1.5: list.remove_at(i)

func wind(p: Vector2, s: float) -> Vector2:
	return Vector2(sin(p.y * 0.007 + t * 0.61) + 0.6 * sin(p.x * 0.004 - t * 0.37 + s), 0.7 * cos(p.x * 0.006 - t * 0.47) + 0.4 * sin(t * 0.9 + s)) * gust * (0.25 if Art.calm() else 1.0)

func _move(d: float) -> void:
	for b in list:
		b.age += d
		b.near = maxf(0.0, b.near - d)
		b.r = lerpf(b.r, b.want, 1 - exp(-d * 5))
		# Small ones are stopped by the air sooner, and big ones rise faster
		var size: float = clampf(b.r / 50.0, 0.35, 2.2)
		var drag := 2.6 / size
		b.v += ((wind(b.p, b.seed) - b.v) * drag + Vector2(0, -lift * b.lift * sqrt(size) * drag)) * d
		if b.home != null: b.v += ((b.home as Vector2) - b.p) * b.pull * d
		b.p += b.v * d
		# Jelly: a spring that is slower in a big bubble. Moving fast stretches it
		var hard := 420.0 / size
		var fast: float = minf(b.v.length() * 0.00035, 0.14)
		var way: float = b.v.angle() * 2
		b.jv += ((Vector2(cos(way), sin(way)) * fast - b.jelly) * hard - b.jv * 4.2) * d
		b.jelly = (b.jelly + b.jv * d).limit_length(0.27)
		walls(b)
	for i in list.size():
		var a: Dictionary = list[i]
		for j in range(i + 1, list.size()):
			var b: Dictionary = list[j]
			if absf(a.p.x - b.p.x) < a.r + b.r + 8: touch(a, b, d)
	if melt: _melt()

func walls(b: Dictionary) -> void:
	var r: float = b.r
	for q in [[Vector2.RIGHT, room.position.x + r - b.p.x], [Vector2.LEFT, b.p.x - room.end.x + r], [Vector2.DOWN, room.position.y + r - b.p.y if roof else -1.0], [Vector2.UP, b.p.y - room.end.y + r]]:
		if q[1] <= 0: continue
		var n: Vector2 = q[0]
		# It gives way a little before it bounces back
		b.p += n * q[1] * 0.35
		var into: float = b.v.dot(n)
		if into < 0:
			b.v -= n * into * 1.55
			dent(b, n, minf(-into * 0.008, 3.0))

func touch(a: Dictionary, b: Dictionary, d: float) -> void:
	var way: Vector2 = b.p - a.p
	var far := way.length()
	var sum: float = a.r + b.r
	if far > sum + 6: return
	var n := way / far if far > 0.01 else Vector2.from_angle(a.seed)
	var ma: float = a.r * a.r
	var mb: float = b.r * b.r
	var into: float = (b.v - a.v).dot(n)
	# Clinging bubbles share a piece of film, so they sit a little into each other
	var rest := sum * (0.86 if sticky else 1.0)
	if far < rest:
		var fix := (rest - far) * minf(1.0, d * (9.0 if sticky else 22.0))
		a.p -= n * fix * mb / (ma + mb)
		b.p += n * fix * ma / (ma + mb)
		if into < 0:
			var hit := -into * (1.1 if sticky else 1.6)
			a.v -= n * hit * mb / (ma + mb)
			b.v += n * hit * ma / (ma + mb)
			var much := minf(-into * 0.009, 3.0)
			dent(a, n, much)
			dent(b, n, much)
	elif sticky and far < sum:
		# Pull gently, and slow down together
		var hold := (far - rest) * 26.0 * d
		a.v += n * hold * mb / (ma + mb)
		b.v -= n * hold * ma / (ma + mb)
		var same: Vector2 = (b.v - a.v) * minf(1.0, d * 5.0)
		a.v += same * mb / (ma + mb)
		b.v -= same * ma / (ma + mb)
	if far < sum:
		a.near = minf(a.near + d * 1.5, 9.0)
		b.near = minf(b.near + d * 1.5, 9.0)

## Two small ones that stayed together for a while become one, with as much soap as before.
func _melt() -> void:
	for i in list.size():
		var a: Dictionary = list[i]
		if a.near < 1.1 or a.want > 30 or a.home != null: continue
		for j in range(i + 1, list.size()):
			var b: Dictionary = list[j]
			if b.want > 30 or b.home != null or a.p.distance_to(b.p) > (a.r + b.r) * 0.93: continue
			var ma: float = a.want * a.want
			var mb: float = b.want * b.want
			var n: Vector2 = (b.p - a.p).normalized()
			a.p = (a.p * ma + b.p * mb) / (ma + mb)
			a.v = (a.v * ma + b.v * mb) / (ma + mb)
			a.want = sqrt(ma + mb)
			a.life = maxf(a.life - a.age, b.life - b.age) + a.age
			a.near = 0.0
			# It starts long and swings back to round
			dent(a, n, -5.5)
			list.remove_at(j)
			return

# ---------------------------------------------------------------- the picture
## The outline: round, pushed out of shape, and flat where it leans on a neighbor or a wall.
func outline(b: Dictionary, k := 1.0) -> PackedVector2Array:
	var n := clampi(int(b.r * 0.55), 16, 40)
	var flats: Array = []
	for o in list:
		if is_same(o, b): continue
		var way: Vector2 = o.p - b.p
		var far := way.length()
		if far >= b.r + o.r or far < 1: continue
		flats.append([way.angle(), clampf((far * far + b.r * b.r - o.r * o.r) / (2 * far), b.r * 0.4, b.r)])
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var r: float = b.r * (1 + b.jelly.x * cos(a * 2) + b.jelly.y * sin(a * 2))
		for f in flats:
			var c := cos(a - f[0])
			if c > 0.05: r = minf(r, f[1] / c)
		out.append(b.p + Vector2.from_angle(a) * r * k)
	return out

const FILM := ["f59fc0", "f7d774", "8fe0b0", "7cc4ee", "c3a2ee"]
## fill is how solid it looks: letters need a lighter ground to stand on than bath bubbles do.
func paint_one(ci: CanvasItem, b: Dictionary, fill := 0.3, tint := Color("cdeef5")) -> void:
	var p := outline(b)
	var body := Color(tint, fill) if not b.off else Color(0.76, 0.79, 0.78, maxf(fill, 0.5))
	ci.draw_colored_polygon(p, body)
	var n := p.size()
	var ring := p.duplicate()
	ring.append(p[0])
	if not b.off:
		# The film shines in bands of color that slowly slide down
		for band in 2:
			var inner := PackedVector2Array()
			var hues := PackedColorArray()
			var k := 0.93 - band * 0.1
			for i in n + 1:
				var q := p[i % n]
				inner.append(b.p + (q - b.p) * k)
				var up: float = (q.y - b.p.y) / b.r
				var h: float = fposmod(up * 1.7 + b.seed + band * 0.9 + (0.0 if Art.calm() else t * 0.22) + sin(TAU * i / n + b.seed) * 0.7, 5.0)
				hues.append(Color(Color(FILM[int(h)]).lerp(Color(FILM[(int(h) + 1) % 5]), fposmod(h, 1.0)), 0.62 - band * 0.3))
			ci.draw_polyline_colors(inner, hues, maxf(2.0, b.r * 0.1), true)
	ci.draw_polyline(ring, Color(1, 1, 1, 0.92 if not b.off else 0.6), maxf(1.6, b.r * 0.045), true)
	# A window in the corner, and its small twin across
	var lean: float = b.jelly.x * 0.5
	ci.draw_arc(b.p, b.r * (0.73 + lean), PI * 1.08, PI * 1.42, 9, Color(1, 1, 1, 0.95), maxf(2.0, b.r * 0.115), true)
	ci.draw_arc(b.p, b.r * (0.75 - lean), PI * 0.2, PI * 0.34, 6, Color(1, 1, 1, 0.7), maxf(1.5, b.r * 0.06), true)

func paint(ci: CanvasItem, fill := 0.3, tint := Color("cdeef5"), inside := Callable()) -> void:
	for b in list:
		if inside.is_valid(): inside.call(b)
		paint_one(ci, b, fill, tint)
	paint_wet(ci, tint)

func paint_wet(ci: CanvasItem, tint := Color("cdeef5")) -> void:
	for q in bursts:
		# The hole opens from the spot that was touched, and the rim gets thicker as it runs away
		var u: float = q.t / 0.2
		var open := PI * minf(0.98, 0.15 + u * 0.9)
		if open < PI * 0.97: ci.draw_arc(q.p, q.r * (1.0 + u * 0.07), q.a + open, q.a + TAU - open, 22, Color(1, 1, 1, 0.95 * (1 - u * 0.6)), maxf(2.0, q.r * (0.05 + u * 0.1)), true)
	for q in drops:
		var a := clampf(1.5 - q.t * 1.9, 0, 1)
		ci.draw_circle(q.p, q.r * (0.6 + a * 0.4), Color(tint.lightened(0.35), a), true, -1, true)
