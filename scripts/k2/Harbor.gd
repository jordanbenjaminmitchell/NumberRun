extends "res://scripts/Act.gd"
## Hundreds Harbor: load crates of a hundred, boxes of ten and single fish. Ten of one kind jump together into the next.
var load_up := [0, 0, 0]      # hundreds, tens, ones
var items: Array = []         # {place, p, v, still, i}
var sail := -1.0              # 0 to 1 while the ship leaves
var arrive := 0.0
var dip := 0.0
var merging := {}             # ten things flying together
var glow := -1                # the place that was wrong
var glow_t := 0.0
var smoke: Array = []
var open_parts := false
const PICS := ["k_crate", "k_tenbox", "e_fish"]
const SIZES := [74.0, 56.0, 42.0]
const WORTH := [100, 10, 1]

func recipe() -> Array: return Kit.harbor((level - 1) % 6 + 1, salt)
func backdrop() -> String: return "meadow"
func fact() -> String: return "hundreds, tens and ones"

func words() -> String:
	match q.kind:
		"merge": return "Load ten boxes of ten"
		"build": return "Load %d fish" % q.n
		"skip": return "Count by %d" % q.by
		"forms": return "Which is the same?"
		"worth": return "What is the %d worth?" % Kit.digit(q.n, 2 - q.at)
		"regroup": return "How many fish?"
	return ""

func begin(i: int) -> void:
	load_up = [0, 0, 0]
	items.clear()
	sail = -1
	arrive = 0
	merging = {}
	glow = -1
	open_parts = false
	super(i)
	if q.kind == "regroup":
		for k in q.h: drop(0, true)
		for k in q.tn: drop(1, true)

func controls() -> void:
	clear_box()
	if stage != "play": return
	match q.kind:
		"build", "merge":
			var from := 0 if q.kind == "build" else 1
			var many := 3 if q.kind == "build" else 1
			for k in many:
				var place_n := from + k
				var b := Btn.make(Rect2(40 + k * 236, size.y - 140, 224, 124), "", "", Color("2f5d8a"), func(): drop(place_n))
				b.set_meta("read", str(WORTH[place_n]))
				b.draw_more = func(n: Btn, c: Vector2):
					pin(n, PICS[place_n], c - Vector2(56, 0), 86)
					Art.text(n, str(WORTH[place_n]), c + Vector2(50, 0), 52, Art.CREAM)
				box.add_child(b)
			box.add_child(Btn.make(Rect2(40 + many * 236 + 4, size.y - 134, 108, 112), "undo", "", Color("d9692a"), undo))
			var go := big_button(Rect2(size.x - 366, size.y - 140, 330, 124), "check", "Set sail!", check)
			go.size_px = 40
			box.add_child(go)
		"forms": answers(q.answers.map(func(v): return Kit.parts(v) if q.pick == "parts" else str(v)), choose, 380 if q.pick == "parts" else 250, Callable(), 56)
		_: answers(q.answers, choose, 250)

func undo() -> void:
	if stage != "play" or items.is_empty() or not merging.is_empty(): return
	var it: Dictionary = items.pop_back()
	load_up[it.place] -= 1
	Sound.play("splash", 1.2)
	burst(it.p, 10, 0.7, ["8fc0c4", "fbf3e0", "57879a"])

func total() -> int:
	return load_up[0] * 100 + load_up[1] * 10 + load_up[2]

func drop(kind: int, quiet := false) -> void:
	if stage != "play" or not merging.is_empty(): return
	if load_up[kind] >= (9 if kind == 0 else (20 if quiet else 10)): return
	var i: int = load_up[kind]
	load_up[kind] += 1
	items.append({place = kind, i = i, p = slot(kind, i) - Vector2(0, 360 + items.size() * (16 if quiet else 0)), v = 0.0, still = false})
	if quiet: return
	Sound.play("whoosh", 1.3)
	var n := total()
	Sound.say(say_num(n))

## Where cargo rests on the deck. Crates by the bow, then boxes, then fish.
func slot(kind: int, i: int) -> Vector2:
	var k := scale_up()
	var s: float = SIZES[kind] * k
	var cols: int = [3, 3 if q.kind != "regroup" else 5, 3][kind]
	var left: float = [30.0, 262.0, 446.0][kind] * k if q.kind != "regroup" else [30.0, 270.0, 0.0][kind] * k
	return deck() + Vector2(left + (i % cols + 0.5) * s * (1.06 if kind < 2 else 0.92), -s * 0.46 - (i / cols) * s * (0.98 if kind == 0 else 0.8 if kind == 1 else 0.62))

func scale_up() -> float:
	return clampf((size.x - 330) / 1000.0, 0.86, 1.3)

func deck() -> Vector2:
	return ship_at() + Vector2(24, 258) * scale_up() * Vector2(1, 1)

func ship_at() -> Vector2:
	var k := scale_up()
	var x := size.x / 2 - 500 * k + 60
	if sail >= 0: x += pow(sail, 2.2) * size.x * 1.2
	x -= pow(1 - arrive, 2) * size.x
	var bob := 0.0 if Art.calm() else sin(t * 1.7) * 5
	return Vector2(x, ground - 360 * k - 26 + dip + bob)

func check() -> void:
	if stage != "play" or not merging.is_empty(): return
	if total() == q.n:
		off()
		return
	# Say which pile is wrong, biggest first
	var have := total()
	for k in 3:
		var want: int = q.n / WORTH[k] % 10
		if have / WORTH[k] % 10 != want or k == 0 and load_up[0] != q.n / 100:
			glow = k
			glow_t = 2.4
			miss(["hb_look_%d" % k, "hb_have"] + (say_num(have) if have else ["n_0"]), "That is %d. Look at the %s." % [have, ["hundreds", "tens", "ones"][k]], "places")
			return

func off() -> void:
	clear_box()
	Sound.play("toot")
	Sound.play("splash", 0.8)
	var line: Array = say_num(q.n)
	right("yes%d" % (round_i % 3), "%d fish are on their way!" % q.n if q.kind in ["build", "merge", "regroup"] else str(q.n), 4.6)
	Sound.say(["yes%d" % (round_i % 3)] + line + ["hb_sail"])
	sail = 0

func choose(i: int) -> void:
	if stage != "play": return
	if i == q.right:
		match q.kind:
			"skip":
				clear_box()
				Sound.play("splash")
				right("yes0", "%d, %d, %d" % [q.list[q.gap] - q.by, q.list[q.gap], q.list[q.gap] + q.by], 4.0)
				Sound.say(["yes%d" % (round_i % 3)] + say_num(q.list[q.gap]))
				return
			"worth":
				clear_box()
				open_parts = true
				right("yes0", "%d is %s" % [q.n, Kit.parts(q.n)], 4.4)
				Sound.say(["yes%d" % (round_i % 3)] + say_num(q.answers[q.right]))
				Sound.play("sparkle")
				return
			"regroup":
				pack(0)
				return
		off()
		return
	match q.kind:
		"skip": miss(["hb_skipno_%d" % q.by], "Each jump is %d." % q.by, "places")
		"worth":
			open_parts = true
			miss(["hb_worthno"], "Which place is it in?", "places")
		"forms": miss(["hb_formno"] + say_num(q.answers[i]), "Look at each place.", "places")
		"regroup": miss(["hb_packno"], "Ten boxes make one crate.", "places")

## Ten of one kind fly together and land as one of the next.
func pack(kind_up: int) -> void:
	var kind := kind_up + 1
	var ten: Array = items.filter(func(it): return it.place == kind).slice(0, 10)
	if ten.size() < 10: return
	merging = {t = 0.0, up = kind_up, ten = ten, from = ten.map(func(it): return it.p)}
	clear_box()
	Sound.play("sparkle")

func merged() -> void:
	var up: int = merging.up
	for it in merging.ten: items.erase(it)
	load_up[up + 1] -= 10
	# The rest close up
	var left := items.filter(func(it): return it.place == up + 1)
	for i in left.size():
		left[i].i = i
		left[i].still = false
		left[i].v = 0.0
	merging = {}
	var i: int = load_up[up]
	load_up[up] += 1
	items.append({place = up, i = i, p = slot(up, i) - Vector2(0, 170), v = 0.0, still = false})
	Sound.play("trade")
	if q.kind == "regroup": off()
	elif q.kind == "merge": off()
	else:
		Sound.say(["hb_ten_%d" % up] + say_num(total()))
		controls()

func _process(d: float) -> void:
	super(d)
	if arrive < 1: arrive = minf(1, arrive + d * 1.3)
	if stage in ["pause", "win"] and sail >= 0:
		if anim > 1.6: sail = minf(1, sail + d * 0.42)
		if sail > 0 and sail < 0.9 and rng.randf() < 0.2: smoke.append({p = ship_at() + Vector2(686, 40) * scale_up(), r = rng.randf_range(14, 26), t = 0.0})
	elif rng.randf() < 0.03: smoke.append({p = ship_at() + Vector2(686, 40) * scale_up(), r = rng.randf_range(8, 15), t = 0.0})
	for s in smoke:
		s.t += d
		s.p += Vector2(-26, -44) * d
	smoke = smoke.filter(func(s): return s.t < 2.2)
	glow_t = maxf(0, glow_t - d)
	dip = lerpf(dip, minf(total() / 1000.0, 1) * 34, minf(1, d * 4))
	for it in items:
		var goal := slot(it.place, it.i)
		if merging and merging.ten.has(it): continue
		if it.still: it.p = goal
		else:
			it.v += 2600 * d
			it.p = Vector2(lerpf(it.p.x, goal.x, minf(1, d * 9)), it.p.y + it.v * d)
			if it.p.y >= goal.y:
				it.p.y = goal.y
				if it.v > 420:
					it.v = -it.v * 0.24
					Sound.play("thud", [0.8, 1.05, 1.5][it.place])
					buzz()
					dip += [9.0, 4.0, 1.5][it.place]
				else: it.still = true
	if not merging.is_empty():
		merging.t += d * 1.5
		var goal := slot(merging.up, load_up[merging.up]) - Vector2(0, 170)
		for i in 10: merging.ten[i].p = (merging.from[i] as Vector2).lerp(goal, ease(minf(1, merging.t), -2)) - Vector2(0, sin(minf(1, merging.t) * PI) * 60)
		if merging.t >= 1: merged()
	elif stage == "play" and q.kind in ["build", "merge"]:
		for k in [2, 1]:
			if load_up[k] >= 10 and items.filter(func(it): return it.place == k and it.still).size() >= 10:
				pack(k - 1)
				break

func pictured() -> bool: return true
func draw_merge() -> void: harbor()
func draw_build() -> void: harbor()
func draw_regroup() -> void: harbor()

func water(front: bool) -> void:
	for i in [0, 1] if not front else [2, 3]:
		var y: float = ground - 52 + i * 26.0
		var pts := PackedVector2Array()
		for k in 41: pts.append(Vector2(size.x * k / 40.0, y + sin(k * 0.7 + t * (1.2 + i * 0.3) + i * 2) * 8))
		pts.append(Vector2(size.x, size.y))
		pts.append(Vector2(0, size.y))
		draw_colored_polygon(pts, Color(["6b9cae", "57879a", "4d7d92", "3f6f85"][i]))

func harbor() -> void:
	water(false)
	var k := scale_up()
	var at := ship_at()
	for s in smoke: draw_colored_polygon(Art.snipped(s.p, s.r * (1 + s.t), 10), Color(0.98, 0.95, 0.88, 0.85 - s.t * 0.38))
	draw_texture_rect(Art.pic("k_ship"), Rect2(at, Vector2(1000, 420) * k), false)
	if beast == null: stand(self, "buddy_ocean", at + Vector2(735, 172) * k, 84 * k, 0.0 if Art.calm() else sin(t * 3) * 0.06)
	var order := items.duplicate()
	order.sort_custom(func(a, b): return a.p.y > b.p.y)
	for it in items:
		var s: float = SIZES[it.place] * k
		if glow_t > 0 and glow == it.place: Art.halo(self, it.p, s * 0.72)
		pin(self, PICS[it.place], it.p, s * 1.04)
	water(true)
	# The count so far, by place, on flags along the hull
	if stage == "play" or stage == "pause":
		for i in 3:
			if q.kind == "regroup" and i == 2: continue
			var c := at + Vector2([130.0, 350.0, 510.0][i], 322) * k
			Art.panel(self, Rect2(c - Vector2(62, 32), Vector2(124, 62)), Color("f6d68a") if glow == i and glow_t > 0 else Art.CREAM)
			Art.text(self, str(load_up[i] * WORTH[i]), c, 40, [Color("7a4e2c"), Color("2f5d8a"), Color("2a7f7a")][i])
	if not merging.is_empty(): Art.text(self, "10 make 1!", Vector2(size.x / 2, 190), 56, Art.INK, 16)

## Numbers on buoys. The whale jumps through the gap.
func draw_skip() -> void:
	water(false)
	var w := (size.x - 160) / 5.0
	for i in 5:
		var p := Vector2(80 + (i + 0.5) * w, ground - 60 + sin(t * 1.8 + i) * (0.0 if Art.calm() else 9.0))
		var hole: bool = i == q.gap and stage == "play"
		if i:
			var a := Vector2(p.x - w * 0.5, ground - 190)
			draw_arc(a + Vector2(0, 60), w * 0.36, -PI * 0.86, -PI * 0.14, 20, Color("e07a2f"), 7, true)
			Art.text(self, "+%d" % q.by, a - Vector2(0, 34), 34, Art.INK, 16)
		draw_colored_polygon(Art.snipped(p + Vector2(3, 9), 78, 20), Color(0.13, 0.09, 0.12, 0.28))
		draw_colored_polygon(Art.snipped(p, 78, 20), Color("c4472d"))
		draw_colored_polygon(Art.snipped(p, 63, 20), Color("f6d68a") if hole else Art.CREAM)
		Art.text(self, "?" if hole else str(q.list[i]), p, 54 if q.list[i] < 1000 else 46, Art.INK)
	if stage in ["pause", "win"]:
		var f := clampf(anim / 1.3, 0, 1)
		var x: float = 80 + (q.gap + 0.5) * w
		pin(self, "e_whale", Vector2(x + lerpf(-w, w, f), ground - 60 - sin(f * PI) * 250), 170, lerpf(-0.6, 0.6, f))
	else: pin(self, "e_whale", Vector2(fposmod(t * 40, size.x + 300) - 150, ground - 12), 120)
	water(true)

func draw_forms() -> void:
	water(false)
	var k := scale_up() * 0.86
	var at := Vector2(size.x / 2 - 500 * k, ground - 330 * k + sin(t * 1.7) * (0.0 if Art.calm() else 5.0)) + (Vector2(pow(maxf(0, sail), 2.2) * size.x * 1.2, 0))
	draw_texture_rect(Art.pic("k_ship"), Rect2(at, Vector2(1000, 420) * k), false)
	var c := at + Vector2(310, 130) * k
	Art.panel(self, Rect2(c - Vector2(270, 105) * k, Vector2(540, 200) * k), Art.CREAM)
	match q.show:
		"num": Art.text(self, str(q.n), c, int(130 * k), Art.INK)
		"parts": Art.text(self, Kit.parts(q.n), c, int(76 * k), Art.INK)
		"words":
			var w := in_words(q.n)
			Art.text(self, w[0], c - Vector2(0, 34) * k, int(58 * k), Art.INK)
			Art.text(self, w[1], c + Vector2(0, 40) * k, int(58 * k), Art.INK)
	water(true)

const ONES := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
static func in_words(n: int) -> Array:
	var r := n % 100
	return [ONES[n / 100] + " hundred", ONES[r] if r < 20 else TENS[r / 10] + ("-" + ONES[r % 10] if r % 10 else "")]

## The number opens up into its places.
func draw_worth() -> void:
	water(false)
	var s := str(q.n)
	var c := Vector2(size.x / 2, 300)
	var wide := 170.0
	for i in 3:
		var p := c + Vector2((i - 1) * wide, 0)
		var me: bool = i == q.at
		Art.panel(self, Rect2(p - Vector2(74, 98), Vector2(148, 196)), Color("f6d68a") if me else Art.CREAM)
		Art.text(self, s[i], p - Vector2(0, 8), 130, Color("c4472d") if me else Art.INK)
		if open_parts:
			Art.text(self, ["hundreds", "tens", "ones"][i], p + Vector2(0, 126), 30, Art.INK, 16)
			pin(self, PICS[i], p + Vector2(0, 178), 62)
	water(true)
