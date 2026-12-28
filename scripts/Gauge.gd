class_name Gauge
## The measuring tools, drawn to scale: rulers, a dial scale, a balance, cups and jugs, a thermometer.
const WATER := Color("5b9fc0")
const GLASS := Color(0.86, 0.94, 0.94, 0.75)

## A long thing lying flat from x to x + w, resting on the line y.
static func lying(ci: CanvasItem, pic: String, x: float, y: float, w: float, tall := 104.0) -> void:
	var t := Art.pic("long_" + pic)
	var h := minf(tall, w * t.get_height() / t.get_width())
	ci.draw_rect(Rect2(x + 6, y - 3, w - 12, 6), Color(0.13, 0.09, 0.12, 0.22))
	ci.draw_texture_rect(t, Rect2(x, y - h, w, h), false)

## An inch ruler. Zero sits exactly at x, and px is one inch.
static func ruler(ci: CanvasItem, x: float, y: float, px: float, n := 12, tall := 88.0) -> void:
	var r := Rect2(x - px * 0.28, y, px * (n + 0.56), tall)
	Geo.cut(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color("e9b23b"), 6)
	for i in n * 4 + 1:
		var at := x + i * px / 4
		var l := tall * (0.36 if i % 4 == 0 else (0.25 if i % 2 == 0 else 0.13))
		if px < 40 and i % 2: continue
		ci.draw_line(Vector2(at, y), Vector2(at, y + l), Art.INK, 3.5 if i % 4 == 0 else 2.2)
	var sz := int(clampf(px * 0.46, 13, 32))
	for i in n + 1: Art.text(ci, str(i), Vector2(x + i * px, y + tall * 0.6), sz, Art.INK)
	if px > 40: Art.text(ci, "inches", Vector2(x + px * n / 2, y + tall * 0.87), 17, Color("8a5a1c"))

## A ruler seen from far away: exactly one foot.
static func foot(ci: CanvasItem, x: float, y: float, px: float, i: int) -> void:
	var p := PackedVector2Array([Vector2(x + 1.5, y), Vector2(x + px - 1.5, y), Vector2(x + px - 1.5, y + 54), Vector2(x + 1.5, y + 54)])
	Geo.cut(ci, p, Color("e9b23b") if i % 2 == 0 else Color("d99a2b"), 5)
	for k in 13: ci.draw_line(Vector2(x + 3 + (px - 6) * k / 12.0, y), Vector2(x + 3 + (px - 6) * k / 12.0, y + (11 if k % 3 else 17)), Art.INK, 2)
	Art.text(ci, "1 ft", Vector2(x + px / 2, y + 35), 24, Art.INK)

## One inch square.
static func tile(ci: CanvasItem, x: float, y: float, px: float, i: int) -> void:
	Geo.cut(ci, PackedVector2Array([Vector2(x + 1.5, y), Vector2(x + px - 1.5, y), Vector2(x + px - 1.5, y + px - 3), Vector2(x + 1.5, y + px - 3)]), Color("57a69a") if i % 2 == 0 else Color("2a7f7a"), 4)
	Art.text(ci, str(i + 1), Vector2(x + px / 2, y + px / 2), int(px * 0.44), Color.WHITE)

## A kitchen scale. c is the middle of the round face.
static func dial(ci: CanvasItem, c: Vector2, r: float, v: float, top: int, unit: String, pic := "") -> void:
	var k := r / 118.0
	ci.draw_texture_rect(Art.pic("dial"), Rect2(c - Vector2(208, 236) * k, Vector2(420, 400) * k), false)
	if pic != "": thing(ci, pic, c - Vector2(0, 205) * k, 172 * k)
	ci.draw_colored_polygon(Art.snipped(c + Vector2(1, 4), r, 30), Color(0.13, 0.09, 0.12, 0.28))
	Geo.cut(ci, Art.snipped(c, r, 30), Art.CREAM, 0)
	var every := 1 if top <= 10 else 2
	for i in top:
		var d := Vector2.from_angle(TAU * i / top - PI / 2)
		ci.draw_line(c + d * r * (0.8 if i % every == 0 else 0.86), c + d * r * 0.94, Art.INK, maxf(1.6, 4 * k) if i % every == 0 else maxf(1.2, 2.5 * k), true)
		if i % every == 0: Art.text(ci, str(i), c + d * r * 0.66, int(r * (0.23 if top <= 10 else 0.2)), Art.INK)
	Art.text(ci, {lb = "pounds", oz = "ounces"}[unit], c + Vector2(0, r * 0.33), int(maxf(12, r * 0.17)), Color("7a3e5d"))
	var a := TAU * v / top - PI / 2
	var d2 := Vector2.from_angle(a)
	var n := Vector2(-d2.y, d2.x) * r * 0.045
	ci.draw_colored_polygon(PackedVector2Array([c - d2 * r * 0.16 - n, c - d2 * r * 0.16 + n, c + d2 * r * 0.8]), Color("c4472d"))
	ci.draw_circle(c, r * 0.08, Art.INK, true, -1, true)

## A thing to weigh, standing with its foot on p.
static func thing(ci: CanvasItem, pic: String, p: Vector2, s: float) -> void:
	ci.draw_texture_rect(Art.pic("w_" + pic), Rect2(p - Vector2(s / 2, s * 0.86), Vector2(s, s)), false)

## A two-pan balance. tilt is positive when the right side goes down. Returns where the two pans are.
static func pans(pivot: Vector2, arm: float, tilt: float) -> Array:
	return [pivot + Vector2(-cos(tilt), -sin(tilt)) * arm + Vector2(0, 150), pivot + Vector2(cos(tilt), sin(tilt)) * arm + Vector2(0, 150)]

static func balance(ci: CanvasItem, pivot: Vector2, arm: float, tilt: float, ground: float, front := false) -> void:
	var p := pans(pivot, arm, tilt)
	if not front:
		Art.shadow(ci, Vector2(pivot.x, ground + 4), 220)
		ci.draw_texture_rect(Art.pic("post"), Rect2(pivot.x - 88, pivot.y - 38, 176, ground - pivot.y + 46), false)
		for s in 2:
			var top := pivot + Vector2(cos(tilt), sin(tilt)) * arm * (-1 if s == 0 else 1)
			for q in [-1, 1]: ci.draw_line(top, p[s] + Vector2(q * 104, 0), Art.INK, 4.5, true)
		return
	for s in 2: ci.draw_texture_rect(Art.pic("pan"), Rect2(p[s] + Vector2(-120, -7), Vector2(240, 62)), false)
	ci.draw_set_transform(pivot, tilt)
	ci.draw_texture_rect(Art.pic("beam"), Rect2(-arm - 20, -27, arm * 2 + 40, 54), false)
	ci.draw_set_transform(Vector2.ZERO)

## A clear measuring jug with a line for every cup. v is how many cups are in it.
static func jug(ci: CanvasItem, r: Rect2, v: float, top: int, half := false, mark := -1.0, water: Slosh = null) -> void:
	ci.draw_arc(Vector2(r.end.x - 2, r.get_center().y), r.size.y * 0.24, -PI * 0.5, PI * 0.5, 20, Color("a9c9cf"), r.size.x * 0.09, true)
	Geo.cut(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), GLASS, 6)
	var floor_y := r.end.y - 8
	var step := (r.size.y - 34) / top
	var y := floor_y - v * step
	if v > 0.01:
		var top_line := water.top(r.position.x + 7, r.end.x - 7, y) if water else PackedVector2Array([Vector2(r.position.x + 7, y), Vector2(r.end.x - 7, y)])
		for i in top_line.size(): top_line[i].y = minf(top_line[i].y, floor_y - 1)
		Geo.cut(ci, top_line + PackedVector2Array([Vector2(r.end.x - 7, floor_y), Vector2(r.position.x + 7, floor_y)]), WATER, 0)
		for i in top_line.size(): top_line[i].y += 2
		ci.draw_polyline(top_line, Color("a9d3e4"), 5, true)
	for i in range(1, top * 2 + 1):
		var at := floor_y - i * step / 2
		if i % 2 and not half: continue
		ci.draw_line(Vector2(r.position.x + 8, at), Vector2(r.position.x + r.size.x * (0.34 if i % 2 == 0 else 0.22), at), Color("c4472d"), 4.5 if i % 2 == 0 else 3)
		if i % 2 == 0: Art.text(ci, str(i / 2), Vector2(r.position.x + r.size.x * 0.47, at), int(clampf(step * 0.62, 15, 32)), Art.INK)
	if r.size.x > 90: Art.text(ci, "cups", Vector2(r.position.x + r.size.x * 0.78, r.position.y + 20), 20, Color("7a3e5d"))
	if mark >= 0:
		var m := floor_y - mark * step
		ci.draw_dashed_line(Vector2(r.position.x - 24, m), Vector2(r.end.x + 24, m), Color("c4472d"), 5, 12)

## Half widths from the bottom to the top of each container, and how tall it is next to the others.
const SHAPE := {cup = [0.3, 0.36, 0.4], pint = [0.3, 0.33, 0.4], quart = [0.3, 0.3, 0.3, 0.3, 0.2, 0.2], gallon = [0.34, 0.36, 0.36, 0.36, 0.3, 0.12, 0.12]}
const TALL := {cup = 0.4, pint = 0.58, quart = 0.78, gallon = 1.0}

## A cup, pint, quart or gallon standing on p. s is the height of a gallon. fill runs from 0 to 1. When it is tipped by turn, the water inside stays level.
static func vessel(ci: CanvasItem, kind: String, p: Vector2, s: float, fill: float, turn := 0.0, water: Slosh = null) -> void:
	var h: float = s * TALL[kind]
	var w: float = s * {cup = 0.62, pint = 0.68, quart = 0.95, gallon = 1.0}[kind]
	var a: Array = SHAPE[kind]
	var out := PackedVector2Array()
	for i in a.size(): out.append(p + Vector2(a[i] * w, -h * i / (a.size() - 1)))
	for i in range(a.size() - 1, -1, -1): out.append(p + Vector2(-a[i] * w, -h * i / (a.size() - 1)))
	if kind in ["cup", "gallon"]: ci.draw_arc(p + Vector2(a[1] * w + s * 0.01, -h * 0.52), h * (0.24 if kind == "cup" else 0.17), -PI * 0.55, PI * 0.55, 18, Color("a9c9cf"), s * 0.045, true)
	Geo.cut(ci, out, GLASS, 5)
	if fill > 0.01:
		var top := p.y - h * minf(fill, 1) * 0.94
		var line := PackedVector2Array([Vector2(p.x - s, top), Vector2(p.x + s, top)])
		if water: line = water.top(p.x - w * 0.4, p.x + w * 0.4, top)
		if turn != 0:
			var e := Vector2.from_angle(-turn) * s * 1.5
			line = PackedVector2Array([Vector2(p.x, top) - e, Vector2(p.x, top) + e])
		var under := Vector2(0, s * 1.5).rotated(-turn) if turn != 0 else Vector2(0, h + 40)
		for x in Geometry2D.intersect_polygons(Geometry2D.offset_polygon(out, -4)[0], line + PackedVector2Array([line[line.size() - 1] + under, line[0] + under])): Geo.cut(ci, x, WATER, 0)
	Geo.edge(ci, out, Color("7fa9b0"), 3.5)

## Degrees Fahrenheit, from 0 to 100.
static func thermo(ci: CanvasItem, r: Rect2, v: float) -> void:
	var w := r.size.x
	var bulb := Vector2(r.position.x + w * 0.3, r.end.y - w * 0.28)
	var y0 := r.end.y - w * 0.66
	var y1 := r.position.y + w * 0.16
	Geo.cut(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Art.CREAM, 6)
	ci.draw_line(Vector2(bulb.x, bulb.y), Vector2(bulb.x, y1 - 4), Color("d8cfbd"), w * 0.17, true)
	ci.draw_circle(bulb, w * 0.2, Color("d8cfbd"), true, -1, true)
	ci.draw_circle(bulb, w * 0.15, Color("c4472d"), true, -1, true)
	ci.draw_line(bulb, Vector2(bulb.x, lerpf(y0, y1, v / 100.0)), Color("c4472d"), w * 0.09, true)
	for i in 21:
		var y := lerpf(y0, y1, i / 20.0)
		ci.draw_line(Vector2(bulb.x + w * 0.12, y), Vector2(bulb.x + w * (0.27 if i % 2 == 0 else 0.2), y), Art.INK, 3 if i % 2 == 0 else 2)
		if i % 2 == 0 and (w > 130 or i % 4 == 0): Art.text(ci, str(i * 5), Vector2(bulb.x + w * 0.47, y), int(clampf((y0 - y1) / (10.8 if w > 130 else 6.5), 14, 28)), Art.INK)
	if w > 90: Art.text(ci, "\u00b0F", Vector2(r.end.x - w * 0.15, r.end.y - w * 0.22), int(w * 0.17), Color("7a3e5d"))

## Small versions for the question card in a battle.
static func small(ci: CanvasItem, p: Dictionary, c: Vector2) -> void:
	match p.show:
		"ruler":
			var px := 200.0 / 9
			lying(ci, p.pic, c.x - 100, c.y + 6, px * p.n, 74)
			ruler(ci, c.x - 100, c.y + 8, px, 9, 62)
		"dial": dial(ci, c + Vector2(0, 14), 76, p.n, p.top, p.unit)
		"jug": jug(ci, Rect2(c - Vector2(66, 88), Vector2(118, 176)), p.n, p.top)
		"thermo": thermo(ci, Rect2(c - Vector2(56, 98), Vector2(112, 196)), p.n)
