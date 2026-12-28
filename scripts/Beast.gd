class_name Beast
extends RefCounted
## How a beast reacts when something hits it, lands near it or tickles it.
## It is all for fun: nothing here ever changes the math.
const TALL := 236.0
## In the 420 by 420 picture: the solid part of the body, then the point the stars circle around.
const BODY := {
	meadow = [48, 84, 372, 356, 210, 92], ocean = [92, 100, 328, 346, 210, 86], candy = [58, 100, 362, 356, 210, 92],
	space = [138, 34, 284, 296, 210, 54], town = [82, 66, 338, 344, 210, 62], snow = [70, 52, 350, 396, 210, 66],
	farm = [104, 34, 306, 344, 196, 44], num = [100, 80, 320, 400, 210, 40]}
## How each one moves: springiness, how soon it settles, sway size, sway speed.
const FEEL := {
	meadow = [260, 7, 0.09, 9], ocean = [320, 9, 0.12, 5], candy = [150, 3.4, 0.07, 6], space = [170, 4, 0.17, 4.2],
	town = [480, 8, 0.05, 15], snow = [190, 6, 0.11, 3.4], farm = [340, 7, 0.14, 7], num = [300, 7, 0.1, 6]}
const DIZZY := 3.6
var world := "meadow"
var sq := 0.0            # squash (minus) and stretch (plus)
var sqv := 0.0
var tip := 0.0           # leaning over, from the side of the hit
var tipv := 0.0
var hop := 0.0
var hopv := 0.0
var dizzy := 0.0
var giggle := 0.0
var hits := 0
var since := 9.0
var spoke := 9.0
var t := 0.0
var daze := 0            # hits that last, in a battle: more stars and more wobble each time
var lean := 0.0          # falling over
var bits: Array = []     # leaves, bubbles, springs: whatever this beast is made of

static func make(w: String) -> Beast:
	var b := Beast.new()
	b.world = w
	return b

## Where the picture point q lands on screen, for a beast standing at p.
static func at(q: Vector2, p: Vector2, tall := TALL) -> Vector2:
	return p + Vector2(q.x / 420 - 0.5, q.y / 420 - 0.972) * tall

func area(p: Vector2, tall := TALL) -> Rect2:
	var a := at(Vector2(BODY[world][0], BODY[world][1]), p, tall)
	return Rect2(a, at(Vector2(BODY[world][2], BODY[world][3]), p, tall) - a)

## Is q within r of the round body? The same shape is used by the physics.
func touches(q: Vector2, r: float, p: Vector2, tall := TALL) -> bool:
	var b := area(p, tall)
	var d := (q - b.get_center()) / (b.size / 2 + Vector2(r, r))
	return d.length() < 1

func outline(p: Vector2, tall := TALL) -> PackedVector2Array:
	var b := area(p, tall)
	var pts := PackedVector2Array()
	for i in 20: pts.append(Vector2.from_angle(TAU * i / 20) * b.size / 2)
	return pts

## Something hit it. from is -1 when it came from the left, 1 from the right.
func bonk(power := 1.0, from := -1.0, talk := true) -> bool:
	if since < 0.35: return false
	since = 0
	hits += 1
	dizzy = DIZZY
	giggle = 0
	sqv = -7.0 * power
	tipv = -from * 2.6 * power
	Sound.play("boing", randf_range(0.85, 1.15) * (0.8 if world in ["snow", "meadow"] else 1.0))
	Sound.play("dizzy")
	shed(7 + mini(hits, 4) * 2, power)
	if talk and spoke > 5 and Sound.quiet():
		spoke = 0
		Sound.say(["bonk%d" % ((hits - 1) % 4)])
	return true

## A friendly poke.
func tickle() -> void:
	if since < 0.25 or dizzy > 0: return
	since = 0
	giggle = 1.1
	sqv = 4.0
	Sound.play("giggle", randf_range(0.8, 1.05) if world in ["snow", "town", "meadow"] else randf_range(1.05, 1.35))
	shed(3, 0.6)
	if spoke > 6 and Sound.quiet():
		spoke = 0
		Sound.say(["tickle%d" % (randi() % 2)])

## A heavy thud nearby makes it jump.
func startle() -> void:
	if since < 0.5 or dizzy > 0 or Art.calm(): return
	since = 0
	hopv = 300
	sqv = 3.0

func shed(n: int, power: float) -> void:
	if Art.calm() or world == "num": return
	for i in n: bits.append({p = Vector2(randf_range(-60, 60), randf_range(-170, -90)), v = Vector2(randf_range(-240, 240), randf_range(-420, -160)) * power, r = randf_range(0, TAU), w = randf_range(-7, 7), s = randf_range(0.75, 1.25), i = i, t = 0.0})

func tick(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	since += d
	spoke += d
	dizzy = maxf(0, dizzy - d)
	giggle = maxf(0, giggle - d)
	var f: Array = FEEL[world]
	sqv += (-sq * f[0] - sqv * f[1]) * d
	sq = clampf(sq + sqv * d, -0.42, 0.42)
	tipv += (-tip * 60 - tipv * 4.5) * d
	tip = clampf(tip + tipv * d, -0.5, 0.5)
	if hop > 0 or hopv > 0:
		hopv -= 1500 * d
		hop += hopv * d
		if hop <= 0:
			hop = 0
			hopv = 0
			sqv -= 2.5
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b.t += d
		var light: bool = world in ["meadow", "farm", "snow"]
		b.v.y += (-140.0 if world == "ocean" else (420.0 if light else 1100.0)) * d
		if light or world == "ocean": b.v *= 1 - 1.8 * d
		b.p += b.v * d
		b.r += b.w * d
		if b.p.y > -6 and b.v.y > 0:
			b.p.y = -6
			b.v = Vector2(b.v.x * 0.6, -b.v.y * (0.5 if world in ["town", "candy", "space"] else 0.0))
			b.w *= 0.5
		if b.t > 1.7: bits.remove_at(i)

## 0 to 1: how dizzy it looks right now.
func wooze() -> float:
	return maxf(clampf(dizzy * 1.6, 0, 1), minf(1, daze * 0.24))

## Lean, squash and jump for whoever is being drawn at p.
func pose(ci: CanvasItem, p: Vector2, dance := 0.0) -> void:
	var still := Art.calm()
	var turn := lean
	var up := hop
	if dance > 0:
		up += absf(sin(dance * 7)) * 30
		turn += sin(dance * 7) * 0.13
	elif not still: turn += sin(Time.get_ticks_msec() * 0.0016) * 0.015
	if not still:
		turn += tip + sin(t * FEEL[world][3]) * FEEL[world][2] * wooze()
		if giggle > 0: turn += sin(t * 34) * 0.035 * minf(1, giggle * 2)
	var s := sq * (0.35 if still else 1.0)
	ci.draw_set_transform(p - Vector2(0, up), turn, Vector2(1 - s * 0.8, 1 + s))

func paint(ci: CanvasItem, p: Vector2, dance := 0.0, tall := TALL) -> void:
	var up := hop + absf(sin(dance * 7)) * 30
	Art.shadow(ci, p, tall * (0.92 - sq * 0.4) - up)
	stars(ci, p, false, tall)
	pose(ci, p, dance)
	ci.draw_texture_rect(Art.pic("monster_" + world + ("_dizzy" if dizzy > 0 or daze > 2 else "")), Rect2(-tall / 2, -tall * 0.972, tall, tall), false)
	ci.draw_set_transform(Vector2.ZERO)
	stars(ci, p, true, tall)
	for b in bits: _bit(ci, b, p)

## Stars go round the head: the far half behind it, the near half in front.
func stars(ci: CanvasItem, p: Vector2, near: bool, tall := TALL) -> void:
	if dizzy <= 0 and daze <= 0: return
	var k := tall / TALL
	var q: Vector2 = at(Vector2(BODY[world][4], BODY[world][5]), p, tall) + Vector2(sin(tip) * tall * 0.8, -hop - sq * tall * 0.8)
	var a := 1.0 if daze > 0 else wooze()
	var many := 5 if daze == 0 else 1 + daze
	if lean > 0.3: q = p + Vector2(tall * 0.9 * sin(lean), -tall * 0.9 * cos(lean) - 30)
	var spin := 0.6 if Art.calm() else t * 4.4
	for i in many:
		var o := Vector2.from_angle(spin + TAU * i / many)
		if (o.y > 0) != near: continue
		var c: Vector2 = q + Vector2(o.x * 82, o.y * 20) * k
		var r := (17 + o.y * 4) * k * a
		if r < 0.5: continue
		if i % 2:
			ci.draw_colored_polygon(Btn.star(c + Vector2(1, 3), r * 0.8), Color(0.13, 0.09, 0.12, 0.3 * a))
			ci.draw_colored_polygon(Btn.star(c, r * 0.8), Color(Art.CREAM, a))
		else: Art.star(ci, c, r)

func _bit(ci: CanvasItem, b: Dictionary, p: Vector2) -> void:
	var a := clampf((1.7 - b.t) * 3, 0, 1)
	var c: Vector2 = p + b.p
	var x := Vector2.from_angle(b.r)
	var y := Vector2(-x.y, x.x)
	var s: float = b.s
	match world:
		"meadow", "farm":   # leaves and feathers
			var col: Color = Color(["5d8a50", "7c9a4b", "356050"][b.i % 3] if world == "meadow" else ["2e3140", "444a5e", "d9a441"][b.i % 3], a)
			var l := (15.0 if world == "meadow" else 20.0) * s
			var w := (7.0 if world == "meadow" else 5.0) * s
			ci.draw_colored_polygon(PackedVector2Array([c - x * l, c - x * l * 0.2 + y * w, c + x * l, c - x * l * 0.2 - y * w]), col)
			ci.draw_line(c - x * l, c + x * l * 0.6, Color(Art.CREAM, 0.5 * a), 1.6, true)
		"ocean":
			ci.draw_colored_polygon(Art.snipped(c, 12 * s, 10), Color(Art.CREAM, 0.55 * a))
			ci.draw_circle(c - Vector2(4, 4) * s, 3 * s, Color(Art.CREAM, a), true, -1, true)
		"candy":
			if b.i % 3 == 0: ci.draw_colored_polygon(Art.snipped(c, 12 * s, 8), Color("e4848e", a))
			else: ci.draw_line(c - x * 9 * s, c + x * 9 * s, Color(["fbf3e0", "e9b23b", "2a7f7a", "2f5d8a"][b.i % 4], a), 6 * s, true)
		"space":
			ci.draw_colored_polygon(Art.snipped(c, 10 * s, 8), Color(["7f9a4e", "5f7a3c", "d9603b"][b.i % 3], a))
		"town":
			if b.i % 2:   # a spring
				var pts := PackedVector2Array()
				for k in 9: pts.append(c + x * (k - 4) * 5 * s + y * (9 if k % 2 else -9) * s)
				ci.draw_polyline(pts, Color("87867c", a), 4, true)
			else:         # a gear
				for k in 4: ci.draw_line(c - Vector2.from_angle(b.r + k * PI / 4) * 14 * s, c + Vector2.from_angle(b.r + k * PI / 4) * 14 * s, Color("d99a2b", a), 6 * s, true)
				ci.draw_circle(c, 10 * s, Color("e9b23b", a), true, -1, true)
				ci.draw_circle(c, 4 * s, Color("44505e", a), true, -1, true)
		"snow":
			ci.draw_colored_polygon(Art.snipped(c, 11 * s, 9), Color("fbf3e0" if b.i % 2 else "c3d3d3", a))
