extends "res://scripts/Act.gd"
## Flip and Group: spin two towers around, and nothing changes. With three numbers, join the easy pair first.
var tried: Array = []
var spin := 0.0              # half turns so far
var spin_to := 0.0
var picks: Array = []        # the two that were joined first
var join := 0.0
const HUE := ["e07a2f", "2f5d8a", "4e7f4b"]

func recipe() -> Array: return Kit.flip((level - 1) % 6 + 1, salt)
func fact() -> String: return "adding in any order"
func words() -> String:
	var n: Array = q.nums
	if stage in ["pause", "win"]: return "%s = %d" % [" + ".join(n.map(func(v): return str(v))), q.n]
	match q.kind:
		"spin": return "%d + %d. Spin it!" % n if stage == "play" else "Now how many?"
		"big": return "%d + %d. Which one do we start with?" % n if stage == "play" else "Count on from %d" % n.max()
		"know": return "%d + %d = %d, so %d + %d = ?" % [n[0], n[1], q.n, n[1], n[0]]
	return "%d + %d + %d. Tap two to join" % n if stage == "play" else "How many in all?"
func ask_lines() -> Array: return ["fg_howmany"] if stage == "ask" and q.kind != "know" else q.lines

func begin(i: int) -> void:
	setup(i)
	tried = []
	picks = []
	join = 0
	spin = 0
	spin_to = 0
	if q.kind == "know": stage = "ask"
	build()

func controls() -> void:
	clear_box()
	if stage == "ask": answers(q.answers, choose, 200, Callable(), 62, tried)
	elif stage == "play" and q.kind == "spin": box.add_child(big_button(Rect2(size.x / 2 - 150, size.y - 140, 300, 124), "again", "Spin", turn))

func turn() -> void:
	if stage != "play" or spin_to > spin: return
	spin_to = 1.0
	Sound.play("whoosh")

func go_ask(lines: Array) -> void:
	stage = "ask"
	Sound.say(lines + ["fg_howmany"])
	controls()

func foot(i: int) -> Vector2:
	var k: int = q.nums.size()
	return Vector2(size.x / 2 + (i - (k - 1) / 2.0) * minf(330, (size.x - 260) / k) + (50 if beast else 0), ground - 26)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	if stage != "play" or not q.kind in ["big", "three"]: return
	for i in q.nums.size(): if absf(e.position.x - foot(i).x) < 150 and e.position.y > 150 and e.position.y < ground + 10:
		tap_tower(i)
		return

func tap_tower(i: int) -> void:
	if q.kind == "big":
		if q.nums[i] != q.nums.max():
			miss(["fg_smaller"], "Start with the bigger one. Then there is less to count.", "more")
			return
		Sound.play("sparkle")
		if i == 1: spin_to = 1.0
		else: go_ask(["fg_goodstart"])
		return
	if picks.has(i):
		picks.erase(i)
		Sound.play("minus")
		return
	picks.append(i)
	Sound.play("pop", 1.1)
	Sound.say(["n_%d" % q.nums[i]])
	if picks.size() < 2: return
	stage = "join"
	anim = 0
	var s: int = q.nums[picks[0]] + q.nums[picks[1]]
	Sound.add(["fg_ten"] if s == 10 else ["fg_double"] if q.nums[picks[0]] == q.nums[picks[1]] else ["fg_works", "n_%d" % s])
	if s == 10 or q.nums[picks[0]] == q.nums[picks[1]]:
		Sound.play("sparkle")
		burst((foot(picks[0]) + foot(picks[1])) / 2 - Vector2(0, 160), 26, 1.0)

func choose(i: int) -> void:
	if stage != "ask" or tried.has(i): return
	if i == q.right:
		clear_box()
		burst(Vector2(size.x / 2, 300), 18, 0.9)
		if q.kind == "know": spin_to = 1.0
		right("yes%d" % (round_i % 3), "", 3.4)
		Sound.say(["yes%d" % (round_i % 3), "n_%d" % q.n] + (["fg_nochange"] if q.kind in ["spin", "know"] else []))
		return
	tried.append(i)
	if q.kind in ["spin", "know"]: miss(["fg_nochange"], "The same blocks, turned around.", "flip")
	elif q.kind == "big": miss(["eg_counton", "n_%d" % q.nums.max()] + range(q.nums.max() + 1, q.n + 1).map(func(v): return "n_%d" % v), "Count on from %d." % q.nums.max(), "more")
	else:
		var s: int = q.nums[picks[0]] + q.nums[picks[1]]
		miss(["fg_pair", "n_%d" % s, "fg_nowadd", "n_%d" % (q.n - s)], "%d and %d more." % [s, q.n - s], "flip")
	controls()

func _process(d: float) -> void:
	super(d)
	if spin < spin_to:
		spin = minf(spin_to, spin + d * 1.1)
		if spin >= spin_to and stage == "play": go_ask(["fg_same"] if q.kind == "spin" else ["fg_goodstart"])
	if picks.size() == 2: join = minf(1, join + d * 1.6)
	if stage == "join" and anim > 1.6 and (Sound.quiet() or anim > 5): go_ask([])

## A tower of cubes, with its number under it.
func tower(at: Vector2, n: int, c: Color, s: float, hot := false) -> void:
	for k in n:
		var r := Rect2(at.x - s * 0.95, at.y - (k + 1) * s, s * 1.9, s - 2)
		draw_rect(r, c)
		draw_rect(Rect2(r.position, Vector2(r.size.x, s * 0.2)), c.lightened(0.25))
		if hot: draw_rect(r.grow(2), Color("e9b23b"), false, 4)

func draw_spin() -> void: pair()
func draw_big() -> void: pair()
func draw_know() -> void: pair()

func pair() -> void:
	var c := Vector2(size.x / 2 + (50 if beast else 0), ground - 76)
	draw_set_transform(c, 0, Vector2(1, 0.24))
	draw_circle(Vector2(0, 30), 330, Color(0.13, 0.09, 0.12, 0.25), true, -1, true)
	draw_circle(Vector2.ZERO, 330, Color("7a4e2c"), true, -1, true)
	draw_circle(Vector2(0, -26), 318, Color("a8713f"), true, -1, true)
	for k in 8: draw_line(Vector2(0, -26), Vector2(0, -26) + Vector2.from_angle(spin * PI + k * TAU / 8) * 300, Color(0.4, 0.25, 0.12, 0.35), 8, true)
	draw_set_transform(Vector2.ZERO)
	var a := ease(fposmod(spin, 2.0) if spin < 1 else 1.0, -1.6) * PI
	var s := minf(30, (ground - 330) / 9.0)
	var list: Array = [0, 1]
	list.sort_custom(func(x, y): return sin(a + x * PI) < sin(a + y * PI))
	for i in list:
		var p := c + Vector2(-cos(a + i * PI) * 170, -8 + sin(a + i * PI) * 40)
		var hot: bool = q.kind == "big" and stage != "play" and q.nums[i] == q.nums.max()
		tower(p, q.nums[i], Color(HUE[i]), s * (1 + sin(a + i * PI) * 0.12), hot)
		var at := p - Vector2(0, q.nums[i] * s + 40)
		draw_colored_polygon(Art.snipped(at, 32, 18), Art.CREAM)
		Art.text(self, str(q.nums[i]), at, 42, Art.INK)
	Art.text(self, "+", c - Vector2(0, 70), 80, Art.CREAM, 18)

func draw_three() -> void:
	draw_rect(Rect2(0, ground - 26, size.x, 50), Color("a8713f"))
	draw_rect(Rect2(0, ground - 26, size.x, 8), Color("c99a55"))
	var s := minf(30, (ground - 290) / 10.0)
	for i in 3:
		var p := foot(i)
		if picks.size() == 2 and picks.has(i):
			# The second one jumps on top of the first
			var f := ease(join, -2)
			if i == picks[1]: p = p.lerp(foot(picks[0]) - Vector2(0, q.nums[picks[0]] * s), f) - Vector2(0, sin(f * PI) * 60)
		tower(p, q.nums[i], Color(HUE[i]), s, picks.has(i))
		if picks.size() == 2 and picks.has(i) and join > 0.6:
			if i == picks[0]:
				var sum: int = q.nums[picks[0]] + q.nums[picks[1]]
				var at := foot(i) - Vector2(0, sum * s + 42)
				draw_colored_polygon(Art.snipped(at, 38, 18), Color("e9b23b"))
				Art.text(self, str(sum), at, 48, Art.INK)
			continue
		var at := p - Vector2(0, q.nums[i] * s + 40)
		draw_colored_polygon(Art.snipped(at, 32, 18), Art.CREAM)
		Art.text(self, str(q.nums[i]), at, 42, Art.INK)
	for i in 2: if picks.size() < 2: Art.text(self, "+", (foot(i) + foot(i + 1)) / 2 - Vector2(0, 70), 70, Art.CREAM, 18)
