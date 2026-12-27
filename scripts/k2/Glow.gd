extends "res://scripts/k2/ReadAct.gd"
## Firefly Words: words that come up all the time, carried by fireflies. Listen, and catch the right one in the jar.
var caught: Array = []
var fly := 9.0
var from := Vector2.ZERO
func recipe() -> Array: return Kit.glow((level - 1) % 6 + 1, salt)
func fact() -> String: return "sight words"
func words() -> String: return q.word if stage != "play" else "Catch the word you hear" if Save.on("voice") else "Catch  %s" % q.word
func jar() -> Vector2: return Vector2(left() + 100, ground - 100)
func bug_at(i: int) -> Vector2:
	var n: int = q.answers.size()
	var room := size.x - left() - 260
	var hx := room / n
	return Vector2(left() + 230 + (i + 0.5) * hx + sway(i * 1.3, hx * 0.12), 290 + (i % 2) * 150 + sway(i * 2.1 + 1, 24))
func half() -> Vector2: return Vector2(minf(112, (size.x - left() - 260) / q.answers.size() * 0.56), 46)
func spots() -> Array:
	return range(q.answers.size()).filter(func(i): return stage == "play" and not i in tried).map(func(i): return [bug_at(i), half() + Vector2(4, 26), i])
func touch(i: Variant) -> void:
	if stage != "play": return
	var w: String = q.answers[i]
	if i != q.right:
		tried.append(i)
		miss(["rr_that", say(w), rk_().where(q.word, w)] + q.lines, "That word is %s." % w)
		return
	caught.append(w)
	from = bug_at(i)
	fly = 0
	Sound.play("sparkle")
	if fresh: load("res://siren/scripts/ReadJob.gd").sure(w)
	burst(from, 12, 0.7, ["f6e27a", "fbf3e0"])
	cheer([say(w)], 2.2)
func _process(d: float) -> void:
	super(d)
	fly += d
func draw_glow() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.09, 0.2, 0.72))
	for i in 26: draw_circle(Vector2(fposmod(i * 271.7, size.x), 130 + fposmod(i * 97.3, 170)), 2.5 + i % 3, Color(1, 1, 0.9, 0.5 + 0.4 * sin(t * 2 + i) * (0.0 if Art.calm() else 1.0)), true, -1, true)
	var j := jar()
	draw_texture_rect(Art.pic("r_jar"), Rect2(j - Vector2(90, 120), Vector2(180, 220)), false)
	for i in caught.size():
		var p := j + Vector2(sin(i * 2.4 + t * (0.0 if Art.calm() else 0.8)) * 42, 60 - i * 26)
		if i == caught.size() - 1 and fly < 0.7: p = from.lerp(p, ease(fly / 0.7, 0.5)) - Vector2(0, sin(fly / 0.7 * PI) * 90)
		light(p, 14, i)
	for i in q.answers.size():
		if stage != "play" and i == q.right: continue
		var p := bug_at(i) - Vector2(0, anim * 200 if stage != "play" else 0.0)
		var off: bool = i in tried
		if not off: light(p - Vector2(0, 58), 20, i)
		draw_line(p - Vector2(0, 40), p - Vector2(0, 24), Color("d8cfbd"), 3)
		var w: String = q.answers[i]
		Art.panel(self, Rect2(p - half() + Vector2(0, 16), half() * 2), Art.CREAM if not off else Color("8d867b"))
		ink(self, w, p + Vector2(0, 16), fit_px(w, half().x * 2 - 24, 60))
func light(p: Vector2, r: float, i: int) -> void:
	var g := 0.8 if Art.calm() else 0.65 + 0.35 * sin(t * 3 + i * 1.3)
	for k in 3: draw_circle(p, r * (3.2 - k * 0.8), Color(0.98, 0.9, 0.45, 0.13 * g + k * 0.06), true, -1, true)
	draw_circle(p, r, Color("f6e27a"), true, -1, true)
	draw_circle(p - Vector2(0, r * 0.9), r * 0.62, Color("4a3b2c"), true, -1, true)
	var flap := 0.0 if Art.calm() else sin(t * 26 + i) * 0.5
	for s in [-1, 1]: draw_set_transform(p + Vector2(s * r * 0.9, -r * 0.6), s * (0.6 + flap), Vector2(1, 0.5)); draw_circle(Vector2.ZERO, r * 0.8, Color(1, 1, 1, 0.65), true, -1, true); draw_set_transform(Vector2.ZERO)
static func rk_() -> GDScript: return load("res://siren/scripts/ReadKit.gd")
