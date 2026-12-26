extends "res://scripts/Act.gd"
## True or False Machine: it prints a sentence with an equal sign, and the child pulls a lever. Then the scale shows both sides.
var tried: Array = []
var pull := [0.0, 0.0]
var shown := false           # the scale has weighed it
var tilt := 0.0
var strip := 0.0             # how much paper has come out
var put := -1                # the number tried in the gap

func recipe() -> Array: return Kit.truth((level - 1) % 6 + 1, salt)
func fact() -> String: return "what = means"
func words() -> String:
	if stage in ["pause", "win"]: return "Both sides are %d!" % Kit.side_value(q.lhs) if q.yes or q.kind == "fix" else "%d is not the same as %d" % [Kit.side_value(q.lhs), Kit.side_value(q.rhs)]
	return "Fix it! Which number makes it true?" if q.kind == "fix" else "True or false?"

func begin(i: int) -> void:
	setup(i)
	tried = []
	pull = [0.0, 0.0]
	shown = q.kind == "fix"     # the scale already shows that it is wrong
	strip = 0
	put = -1
	tilt = 0
	build()
	Sound.play("trade")

func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.kind == "fix":
		answers(q.answers, choose, 200, Callable(), 62, tried)
		return
	for i in 2:
		var b := Btn.make(Rect2(size.x / 2 - 310 + i * 320, size.y - 140, 300, 124), "", ["True", "False"][i], Color("8d867b") if tried.has(i) else Color(["4e7f4b", "d9692a"][i]), judge.bind(i == 0))
		b.size_px = 54
		box.add_child(b)

func judge(yes: bool) -> void:
	if stage != "play" or tried.has(int(not yes)): return
	pull[int(not yes)] = 1.0
	shown = true
	Sound.play("thud")
	if yes == q.yes:
		clear_box()
		won()
		return
	tried.append(int(not yes))
	miss(["tf_left", "n_%d" % Kit.side_value(q.lhs), "tf_right", "n_%d" % Kit.side_value(q.rhs)], "Look at the scale. %d and %d." % [Kit.side_value(q.lhs), Kit.side_value(q.rhs)], "same")
	controls()

func choose(i: int) -> void:
	if stage != "play" or tried.has(i): return
	shown = true
	put = q.answers[i]
	if i == q.right:
		clear_box()
		won()
		return
	tried.append(i)
	miss(["tf_left", "n_%d" % Kit.side_value(q.lhs), "tf_right", "n_%d" % (q.rhs[0] + put)], "%d and %d are not the same." % [Kit.side_value(q.lhs), q.rhs[0] + put], "same")
	controls()

func won() -> void:
	burst(Vector2(size.x / 2, 260), 20, 0.9)
	right("yes%d" % (round_i % 3), "", 3.6)
	Sound.say(["yes%d" % (round_i % 3), "tf_yes" if q.yes or q.kind == "fix" else "tf_no"])

func right_now() -> int: return Kit.side_value(q.rhs) if q.kind != "fix" else q.rhs[0] + (put if put >= 0 else q.rhs[2])

func _process(d: float) -> void:
	super(d)
	strip = minf(1, strip + d * 1.3)
	for i in 2: pull[i] = maxf(0, pull[i] - d * 1.2)
	var to := clampf((right_now() - Kit.side_value(q.lhs)) * 0.05, -0.15, 0.15) if shown else 0.0
	tilt = lerpf(tilt, to, 1 - pow(0.03, d))

func draw_judge() -> void: scene()
func draw_fix() -> void: scene()

func scene() -> void:
	var c := Vector2(size.x / 2 + (50 if beast else 0), 0)
	# The machine, with its paper strip
	var m := Rect2(c.x - 400, 168, 800, 150)
	Art.shadow(self, Vector2(c.x, m.end.y + 4), 700)
	Art.panel(self, m, Color("2a7f7a"))
	Art.panel(self, m.grow(-14), Color("3b3a48"))
	for k in 5: draw_circle(Vector2(m.position.x + 32, m.position.y + 30 + k * 23), 6, Color("e9b23b") if int(t * 4 + k) % 5 else Art.CREAM, true, -1, true)
	for k in 2:
		var gear := Vector2(m.end.x - 34, m.position.y + 46 + k * 58)
		draw_colored_polygon(Btn.star(gear, 27, 0.78, 9), Color("b9bcc0"))
		draw_circle(gear, 9, Color("6b6257"), true, -1, true)
	var paper := Rect2(m.position.x + 60, m.position.y + 24, (m.size.x - 130) * ease(strip, 0.5), 102)
	Art.panel(self, paper, Art.CREAM)
	if strip > 0.7:
		var parts: Array = (q.lhs + ["="] + q.rhs).map(func(x): return str(x))
		if q.kind == "fix": parts[-1] = str(put if put >= 0 else q.rhs[2])
		var x := paper.get_center().x - (parts.size() - 1) * 46.0
		for k in parts.size():
			var fix: bool = q.kind == "fix" and k == parts.size() - 1
			if fix: Art.panel(self, Rect2(x + k * 92 - 40, paper.position.y + 12, 80, 78), Color("e9b23b"))
			Art.text(self, parts[k], Vector2(x + k * 92, paper.get_center().y), 64, Color("c4472d") if parts[k] == "=" else Art.INK)
			if fix and stage == "play": draw_line(Vector2(x + k * 92 - 32, paper.end.y - 22), Vector2(x + k * 92 + 32, paper.position.y + 22), Color("c4472d"), 7, true)
	# The scale: a cube for every one
	var p := Vector2(c.x, ground - 74)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(56, 78), p + Vector2(-56, 78)]), Color("7a4e2c"))
	draw_set_transform(p, tilt)
	draw_rect(Rect2(-430, -18, 860, 20), Color("a8713f"))
	draw_circle(Vector2(0, -8), 17, Color("e9b23b"), true, -1, true)
	for s in 2:
		var side: Array = q.lhs if s == 0 else q.rhs
		if not shown:
			Art.text(self, "?", Vector2((s * 2 - 1) * 230, -66), 84, Art.CREAM, 18)
			continue
		var nums: Array = [side[0]] if side.size() == 1 else [side[0], side[2]]
		if s == 1 and q.kind == "fix": nums[1] = put if put >= 0 else side[2]
		var minus: bool = side.size() > 1 and side[1] != "+"
		var total: int = nums[0] if side.size() == 1 or minus else nums[0] + nums[1]
		var z := 34.0
		for k in total:
			var at := Vector2((s * 2 - 1) * 230 + (k % 10 - (mini(10, total) - 1) / 2.0) * z, -36 - (k / 10) * z)
			var gone: bool = minus and k >= nums[0] - nums[1]
			var col := Color("e07a2f") if k < nums[0] else Color("2f5d8a")
			draw_rect(Rect2(at - Vector2(z, z) / 2 + Vector2(1, 1), Vector2(z - 3, z - 3)), Color(col, 0.25) if gone else col)
			if gone: draw_line(at - Vector2(10, 10), at + Vector2(10, 10), Color("c4472d"), 4, true)
	draw_set_transform(Vector2.ZERO)
