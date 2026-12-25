extends "res://scripts/Act.gd"
## Stepping Stones: a number is missing from the path over the water. The right stone drops in, and the runner hops on.
var gap_i := 0
var tried: Array = []
var filled := {}             # which gaps are in: slot -> time
var spot := 0.0              # where the runner is, in stones
var splash := {}

func recipe() -> Array: return Kit.road((level - 1) % 6 + 1, salt)
func fact() -> String: return "counting on"
func backdrop() -> String: return "meadow"
func words() -> String: return {1: "What comes next?", 10: "Count by tens", -1: "Count back"}[q.by] if stage == "play" else "  ".join(q.row.map(func(v): return str(v)))
func ask_lines() -> Array:
	var out: Array = q.lines.duplicate()
	for k in q.gaps[gap_i]: out.append_array(say_num(q.row[k]))
	return out

func begin(i: int) -> void:
	setup(i)
	gap_i = 0
	tried = []
	filled = {}
	splash = {}
	spot = -0.7
	build()

func stone(k: int) -> Vector2:
	var step := minf(212, (size.x - 200) / 5)
	return Vector2(size.x / 2 + (k - 2) * step + (30 if beast else 0), ground - 74 + (18 if k % 2 else -12))

func controls() -> void:
	clear_box()
	if stage == "play": answers(q.sets[gap_i], choose, 230, func(b: Btn, c: Vector2, v: int): Art.text(b, str(v), c, 66 if v < 100 else 54, Art.CREAM), 62, tried)
	if stage == "play": for i in q.sets[gap_i].size(): box.get_child(i).set_meta("read", str(q.sets[gap_i][i]))

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	var v: int = q.sets[gap_i][i]
	var g: int = q.gaps[gap_i]
	if v != q.row[g]:
		tried.append(i)
		splash = {v = v, t = 0.0, at = stone(g)}
		Sound.play("splash")
		var back: Array = []
		for k in range(maxi(0, g - 3), g): back.append_array(say_num(q.row[k]))
		miss(["ro_listen"] + back, "Splash! Count with me.", "hop")
		controls()
		return
	filled[g] = 0.0
	Sound.play("thud", 0.8)
	buzz(20)
	burst(stone(g), 14, 0.8, ["ffffff", "8fc0c4", "57879a"])
	if gap_i + 1 < q.gaps.size():
		gap_i += 1
		tried = []
		Sound.say(say_num(v) + ["ro_next"])
		controls()
		return
	stage = "run"
	anim = 0
	clear_box()

func _process(d: float) -> void:
	super(d)
	for k in filled: filled[k] += d
	if splash: splash.t += d
	var goal: float = 5.9 if stage in ["run", "pause", "win"] else float(q.gaps[gap_i]) - 1.0
	var was := int(floor(spot + 0.02))
	spot = move_toward(spot, goal, d * 2.3)
	var now := int(floor(spot + 0.02))
	if now != was and now >= 0 and now < 5:
		Sound.play("jump", 1.1)
		if stage == "run": Sound.say(say_num(q.row[now]))
	if stage == "run" and spot > 4.6:
		right("yes%d" % (round_i % 3), "", 2.2)

func draw_road() -> void:
	# A river with stones
	var pts := PackedVector2Array()
	for i in 41: pts.append(Vector2(size.x * i / 40.0, ground - 118 + sin(i * 0.8 + (0.0 if Art.calm() else t * 1.4)) * 7))
	pts.append(Vector2(size.x, ground + 30))
	pts.append(Vector2(0, ground + 30))
	draw_colored_polygon(pts, Color("57879a"))
	for i in 9: draw_line(Vector2(size.x * (i + 0.5) / 9 - 40 + sin(t + i) * 14, ground - 90 + (i % 3) * 36), Vector2(size.x * (i + 0.5) / 9 + 30 + sin(t + i) * 14, ground - 90 + (i % 3) * 36), Color("8fc0c4"), 5, true)
	for k in 5:
		var p := stone(k)
		var hole: bool = q.gaps.has(k) and not filled.has(k)
		if hole:
			var me: bool = k == q.gaps[gap_i]
			draw_set_transform(p, 0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, 80, 0, TAU, 32, Color("e9b23b") if me else Color(1, 1, 1, 0.6), 9, true)
			draw_set_transform(Vector2.ZERO)
			Art.text(self, "?", p - Vector2(0, 4), 66, Art.CREAM, 0 if not me else 12)
			continue
		var fall := 0.0 if not filled.has(k) else pow(maxf(0, 1 - filled[k] * 3), 2) * -260
		var tx := Art.pic("k_stone")
		var w := 176.0
		draw_texture_rect(tx, Rect2(p.x - w / 2, p.y - w * tx.get_height() / tx.get_width() / 2 + fall, w, w * tx.get_height() / tx.get_width()), false)
		Art.text(self, str(q.row[k]), p + Vector2(0, fall), 62 if q.row[k] < 100 else 50, Art.INK, 12)
	if splash and splash.t < 1.2:
		var y: float = splash.t * 190
		draw_set_transform(splash.at + Vector2(0, y * 0.5 - 30), splash.t * 0.8)
		Art.text(self, str(splash.v), Vector2.ZERO, 60, Color(0.17, 0.14, 0.13, maxf(0, 1 - splash.t)))
		draw_set_transform(Vector2.ZERO)
	var k := clampf(spot, -0.7, 5.6)
	var a := stone(0) + Vector2((k) * (stone(1).x - stone(0).x), 0)
	var hop := absf(sin(k * PI)) * 74 if not Art.calm() and absf(k - roundf(k)) > 0.02 else 0.0
	Art.runner(self, "num", 1.0, Vector2(a.x, ground - 92 - hop), 118, t * 7, hop > 4, stage in ["pause", "win"])
