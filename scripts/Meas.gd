extends "res://scripts/Frac.gd"
## The Measuring World. Real tools to use: lay tiles, slide a ruler, snip a ribbon, balance a scale, read a dial, pour cups.
## Kinds: longer, tile, read, lineup, cut, heavier, weigh, dial, best, more, pour, level, trade, tool, feet, temp, set, wear, graph.
const CARDS := ["longer", "best", "more", "tool", "wear"]
const ANSWERS := ["read", "dial", "level", "temp", "graph"]
var n := 0                # tiles, cups in halves, inches or degrees, whatever is being set
var shown := 0.0          # the same, moving smoothly
var water := Slosh.new()
var slide := 0.0          # how far the ruler is from lined up, in inches
var tilt := 0.0
var spin := 0.0
var set_on: Array = []    # weights on the right pan
var still := 0.0
var dragging := false
var grab := 0.0

func mode_id() -> String:
	return "meas"

func recipe() -> Array:
	return MeasKit.make(level, salt).rounds

func pictured() -> bool:
	return q.kind not in ["longer", "more", "tool"]

func begin(i: int) -> void:
	var k: Dictionary = rounds[i]
	n = {tile = 1, feet = 1, cut = 1, set = 50}.get(k.kind, 0)
	shown = 50.0 if k.kind == "set" else 0.0
	water = Slosh.new()
	slide = k.get("start", 0.0)
	tilt = 0
	spin = 0
	set_on = []
	still = 0
	dragging = false
	super(i)

func ask_lines() -> Array:
	if stage == "ask": return ["howlong"] if q.kind == "lineup" else [q.line]
	if q.kind == "graph": return q.lines
	return [q.line]

func words() -> String:
	match q.kind:
		"longer": return "Tap the %s one" % ("shortest" if q.small else "longest")
		"tile": return "How many inches long?"
		"feet": return "How many feet long?"
		"read": return "How many inches long?"
		"lineup": return "Line up the zero" if stage == "play" else "How many inches long?"
		"cut": return "Cut %d %s of ribbon" % [q.n, "inch" if q.n == 1 else "inches"]
		"heavier": return "Which is %s?" % ("lighter" if q.light else "heavier")
		"weigh": return "Make it balance"
		"dial": return "How many %s?" % ("pounds" if q.unit == "lb" else "ounces")
		"best": return "Which makes sense?"
		"more": return "Which holds the %s?" % ("least" if q.least else "most")
		"pour": return "Pour %s %s" % [MeasKit.halves(q.h), "cup" if q.h <= 2 else "cups"]
		"level": return "How many cups?"
		"trade": return "How many %ss fill a %s?" % [MeasKit.TRADE[q.of][0], MeasKit.TRADE[q.of][1]]
		"tool": return MeasKit.TOOL_WORDS[q.ask]
		"temp": return "What temperature is it?"
		"set": return "Make it %d\u00b0F" % q.n
		"wear": return "What should you wear?"
		"graph": return q.words
	return ""

func fact() -> String:
	return {longer = "longer, shorter", tile = "inches", read = "inches", lineup = "inches", cut = "inches", feet = "feet", heavier = "heavier, lighter", weigh = "balancing", best = "sensible sizes", more = "cups to gallons",
		pour = "cups", level = "cups", trade = "cups to gallons", tool = "measuring tools", temp = "temperature", set = "temperature", wear = "temperature", graph = "graphs", dial = "pounds" if q.get("unit", "") == "lb" else "ounces"}[q.kind]

# ---------------------------------------------------------------- buttons
func controls() -> void:
	clear_box()
	var y := size.y - 124
	if q.kind in CARDS:
		cards()
		return
	if stage == "ask" or stage == "play" and q.kind in ANSWERS:
		answer_buttons()
		return
	if stage != "play": return
	match q.kind:
		"tile", "feet", "set", "pour":
			var by := 10 if q.kind == "set" else (1 if q.kind != "pour" or q.half else 2)
			# Tiles are counted out loud on their tag. Cups and degrees have to be read from the tool.
			var tag: bool = q.kind in ["tile", "feet"]
			for s in 2: box.add_child(Btn.make(Rect2(size.x / 2 - (330 if tag else 210) + s * (250 if tag else 116), y, 96 if tag else 106, 98), ["minus", "plus"][s], "", Color("d9692a") if s == 0 else Color("2f5d8a"), change.bind(by * (s * 2 - 1))))
			box.add_child(big_button(Rect2(size.x / 2 + 60, y, 270, 98), "check", "Done", done))
		"cut":
			for s in 2: box.add_child(Btn.make(Rect2(size.x / 2 - 210 + s * 116, y, 106, 98), ["back", "next"][s], "", Color("2f5d8a"), change.bind(s * 2 - 1)))
			box.add_child(big_button(Rect2(size.x / 2 + 60, y, 270, 98), "check", "Snip!", done))
		"lineup":
			for s in 2: box.add_child(Btn.make(Rect2(size.x / 2 - 170 + s * 180, y, 160, 98), ["back", "next"][s], "", Color("2f5d8a"), nudge.bind(0.5 * (s * 2 - 1))))
		"weigh":
			var many: int = q.sizes.size()
			for i in many:
				var v: int = q.sizes[i]
				var b := Btn.make(Rect2(size.x / 2 - (many * 150 + 130) / 2.0 + i * 150, size.y - 138, 138, 124), "", "", Color("2f5d8a"), add_weight.bind(v))
				b.draw_more = func(k: Btn, c: Vector2): brass(k, c + Vector2(0, 44), v, 96)
				box.add_child(b)
			box.add_child(Btn.make(Rect2(size.x / 2 + (many * 150 + 130) / 2.0 - 120, size.y - 130, 110, 110), "undo", "", Color("d9692a"), take_weight))
		"trade": box.add_child(big_button(Rect2(size.x / 2 - 160, y, 320, 98), "", "Pour", pour_one))

func answer_buttons() -> void:
	var many: int = q.answers.size()
	var w := 204.0 if many < 4 else 180.0
	for i in many:
		var v: Variant = q.answers[i]
		var b := Btn.make(Rect2(size.x / 2 - many * (w + 12) / 2 + i * (w + 12) + 6, size.y - 138, w, 122), "", "", Color("2f5d8a"), pick.bind(i))
		if not v is int: b.draw_more = func(k: Btn, c: Vector2): k.draw_texture_rect(Art.pic("sticker_" + v), Rect2(c - Vector2(52, 52), Vector2(104, 104)), false)
		else:
			b.label = say(v)
			b.size_px = 50
		box.add_child(b)

## A number with its unit.
func say(v: int) -> String:
	match q.kind:
		"read", "lineup": return MeasKit.halves(v) + " in"
		"level": return MeasKit.halves(v)
		"dial": return "%d %s" % [v, q.unit]
		"temp": return "%d\u00b0" % v
	return str(v)

func voice_for(v: int) -> String:
	match q.kind:
		"read", "lineup": return "in_%d" % (v / 2) if v % 2 == 0 else "inh_%d" % (v / 2)
		"level", "pour": return "cup_%d" % (v / 2) if v % 2 == 0 else "cuph_%d" % v
		"dial", "weigh": return "%s_%d" % [q.unit, v]
		"temp", "set": return "deg_%d" % v
	return "w_%d" % v

func card_rect(i: int) -> Rect2:
	if q.kind == "longer":
		var h := (ground - 190) / 3
		return Rect2(170 if beast else 60, 180 + i * h, size.x - (230 if beast else 120), h - 10)
	var side := (110.0 if beast else 0.0) + (300.0 if q.kind in ["best", "wear"] else 0.0)
	var many: int = q.cards.size()
	var w := minf(330, (size.x - 80 - side) / many - 22)
	var top := 184.0
	return Rect2(size.x / 2 + side / 2 + (i - many / 2.0) * (w + 22) + 11, top, w, minf(ground - top - 6, 390))

# ---------------------------------------------------------------- answers
func pick(i: int) -> void:
	if not (stage == "ask" or stage == "play" and q.kind in ANSWERS) or i >= q.answers.size(): return
	if i != q.right:
		match q.kind:
			"read", "lineup":
				var from: int = q.get("from", 0)
				var trap := from > 0
				wrong("offset" if trap else "measno", "Count from %d to %d." % [from, from + q.n] if trap else "Look where it ends.")
			"graph": wrong("graphno", "Count again on the graph.")
			"trade": wrong("measno", "Count the pours again: you poured %d." % q.n)
			_: wrong("measno", "Look again at the numbers.")
		return
	match q.kind:
		"graph":
			if not q.answers[i] is int: right("yes%d" % (rng.randi() % 3), "%s: %d" % [MeasKit.GRAPH[q.answers[i]].capitalize(), q.counts[i]])
			else: right("w_%d" % q.answers[i], "Yes! %d" % q.answers[i])
		"trade": right("did_" + q.of, "%d %ss = 1 %s" % [q.n, MeasKit.TRADE[q.of][0], MeasKit.TRADE[q.of][1]], 3.2)
		"temp": right(voice_for(q.n), "%d degrees Fahrenheit" % q.n)
		"dial": right(voice_for(q.n), "%d %s" % [q.n, "pound" if q.n == 1 and q.unit == "lb" else ("pounds" if q.unit == "lb" else ("ounce" if q.n == 1 else "ounces"))], 2.6)
		"level": right(voice_for(q.h), "%s %s" % [MeasKit.halves(q.h), "cup" if q.h <= 2 else "cups"])
		_: right(voice_for(q.h), "%s %s long" % [MeasKit.halves(q.h), "inch" if q.h == 2 else "inches"])
	clear_box()

func choose(i: int) -> void:
	if stage != "play" or anim < 0.3 or i >= q.cards.size(): return
	chosen = i
	anim = 0
	var ok: bool = i == q.right
	match q.kind:
		"longer":
			if ok: right("in_%d" % q.cards[i][1], "It is %d inches long!" % q.cards[i][1], 2.8)
			else: wrong(q.line, "Look at both ends.")
		"heavier":
			if ok: right("bestyes", "The heavy side goes down.", 3.0)
			else: wrong("heavyno", "Look which side went down.")
		"best":
			if ok: right("bestyes", "%s makes sense!" % q.cards[i], 2.8)
			else: wrong("bestno", "Not %s!" % q.cards[i])
		"more":
			if ok: right("bestyes", "1 %s" % q.cards[i], 2.8)
			else: wrong("holdno", "Which takes more cups to fill?")
		"tool":
			if ok: right(q.cards[i] + "tool", {ruler = "A ruler!", scale = "A scale!", cup = "A measuring cup!", thermo = "A thermometer!"}[q.cards[i]])
			else: wrong("toolno", "That one measures something else.")
		"wear":
			if ok: right("brr" if q.n < 60 else "hot", "%d\u00b0F is %s!" % [q.n, "cold" if q.n < 60 else "hot"], 2.8)
			else: wrong("wearno", "Is %d\u00b0F hot or cold?" % q.n)

func change(by: int) -> void:
	if stage != "play": return
	var was := n
	match q.kind:
		"tile", "cut": n = clampi(n + by, 1, 12)
		"feet": n = clampi(n + by, 1, 10)
		"set": n = clampi(n + by, 0, 100)
		"pour": n = clampi(n + by, 0, int(q.top) * 2)
	if n != was: Sound.play("knock" if q.kind != "pour" else "tap", 0.8 + (n % 20) * 0.04)
	else: Sound.play("bump")

func done() -> void:
	if stage != "play": return
	match q.kind:
		"tile":
			if n == q.n: right("in_%d" % n, "%d inches long!" % n)
			elif n < q.n: wrong("tilefew", "Not all the way yet.")
			else: wrong("tilemany", "Those go past the end.")
		"feet":
			if n == q.n:
				right("ft_%d" % n, "%d feet, or %d inches" % [n, n * 12] if n != 3 else "3 feet, or 1 yard!", 3.2)
				if n == 3: Sound.add(["yard"])
			elif n < q.n: wrong("tilefew", "Not all the way yet.")
			else: wrong("tilemany", "Those go past the end.")
		"cut":
			if n == q.n: right("in_%d" % n, "Snip! %d %s" % [n, "inch" if n == 1 else "inches"])
			else: wrong("cutno", "That is %d %s." % [n, "inch" if n == 1 else "inches"])
		"set":
			if n == q.n: right("deg_%d" % n, "%d degrees Fahrenheit" % n)
			else: wrong("measno", "That is %d degrees." % n)
		"pour":
			if n == q.h: right(voice_for(n), "%s %s" % [MeasKit.halves(n), "cup" if n <= 2 else "cups"])
			else: wrong("pourno", "That is %s." % (MeasKit.halves(n) + (" cup" if n <= 2 else " cups")) if n else "It is still empty.")
	if stage != "play": clear_box()

# ---------------------------------------------------------------- lining up
func nudge(by: float) -> void:
	if stage != "play" or q.kind != "lineup": return
	slide = clampf(snappedf(slide + by, 0.5), -3, 3)
	Sound.play("tap")
	check_zero()

func check_zero() -> void:
	if absf(slide) > 0.13 or stage != "play": return
	slide = 0
	stage = "ask"
	anim = 0
	dragging = false
	Sound.play("knock", 1.3)
	Sound.say(["howlong"])
	controls()

# ---------------------------------------------------------------- balancing
func add_weight(v: int) -> void:
	if stage != "play" or total() > q.n + 12 or set_on.size() >= 14: return
	set_on.append(v)
	still = 0
	Sound.play("thud", 1.5 - v * 0.05)
	if total() > q.n:
		tell("Too heavy! Take some off.")
		Sound.say(["weighover"])

func take_weight() -> void:
	if stage != "play" or set_on.is_empty(): return
	set_on.pop_back()
	still = 0
	Sound.play("tap")

func total() -> int:
	return Puzzles.total(set_on)

func pour_one() -> void:
	if stage != "play" or shown < n - 0.05 or n >= q.n: return
	n += 1
	anim = 0
	Sound.play("jump", 0.8)
	Sound.say(["w_%d" % n])

# ---------------------------------------------------------------- touch
func down(p: Vector2) -> void:
	press = p
	if beast and beast.touches(p, 0, beast_at, 200):
		beast.tickle()
		return
	if stage != "play": return
	match q.kind:
		"heavier": for i in 2: if p.distance_to(pan_at()[i] - Vector2(0, 60)) < 130: choose(i)
		"lineup": if absf(p.y - ruler_y() - 44) < 90:
			dragging = true
			grab = p.x / inch() - slide
		"cut": if absf(p.y - ruler_y()) < 130:
			dragging = true
			drag_cut(p)

func up(_p: Vector2) -> void:
	if dragging and q.kind == "lineup": check_zero()
	dragging = false

func _gui_input(e: InputEvent) -> void:
	super(e)
	if e is InputEventMouseMotion and dragging and stage == "play":
		if q.kind == "lineup": slide = clampf(e.position.x / inch() - grab, -3, 3)
		else: drag_cut(e.position)

func drag_cut(p: Vector2) -> void:
	var v := clampi(roundi((p.x - left()) / inch()), 1, 12)
	if v != n: Sound.play("tap", 0.8 + v * 0.04)
	n = v

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	var i: int = e.keycode - KEY_1
	match e.keycode:
		KEY_ENTER, KEY_SPACE:
			done()
			if q.kind == "trade": pour_one()
		KEY_LEFT, KEY_RIGHT:
			var s := 1 if e.keycode == KEY_RIGHT else -1
			change(s * (10 if q.kind == "set" else (2 if q.kind == "pour" and not q.half else 1)))
			nudge(s * 0.5)
			if s < 0 and q.kind == "weigh": take_weight()
	if i < 0 or i > 8: return
	if q.kind in CARDS or q.kind == "heavier": choose(i)
	elif q.kind == "weigh": if i < q.sizes.size(): add_weight(q.sizes[i])
	else: pick(i)

# ---------------------------------------------------------------- time
func _process(d: float) -> void:
	super(d)
	match q.kind:
		"heavier", "weigh":
			var diff := 0.0
			if q.kind == "weigh": diff = total() - q.n
			elif chosen >= 0: diff = 9.0 if MeasKit.POUNDS[q.cards[1]] > MeasKit.POUNDS[q.cards[0]] else -9.0
			spin += ((0.26 * tanh(diff / 4.0) - tilt) * 30 - spin * 6) * minf(d, 0.05)
			tilt += spin * minf(d, 0.05)
			if q.kind == "weigh" and stage == "play":
				still = still + d if total() == q.n and absf(tilt) < 0.02 else 0.0
				if still > 0.5:
					right("lb_%d" % q.n, "It weighs %d %s!" % [q.n, "pound" if q.n == 1 else "pounds"], 2.8)
					clear_box()
		"trade":
			shown = move_toward(shown, n, d * 1.15)
			# The water arrives while the small one is tipped
			var f := fposmod(shown, 1.0) if shown < n else 0.0
			water.hit = 0.45
			water.step(d, (floorf(shown) + smoothstep(0.3, 0.72, f)) / q.n, 2.4 / q.n)
			if stage == "play" and n >= q.n and shown >= n and anim > 1.1:
				stage = "ask"
				anim = 0
				Sound.say(["howmany"])
				controls()
		"pour":
			water.step(d, n / 2.0, 1.1)
			shown = water.level
		"set": shown = move_toward(shown, n, d * 90)
		"dial", "temp", "wear": shown = lerpf(shown, q.n, minf(1, d * 5))
		"level":
			water.step(d, q.h / 2.0, 1.6)
			shown = water.level

# ---------------------------------------------------------------- drawing
func shift() -> float:
	return 70.0 if beast else 0.0

func inch() -> float:
	return minf(78, (size.x - 230 - shift() * 2) / 12.6)

func left() -> float:
	return size.x / 2 + shift() - inch() * 6

func ruler_y() -> float:
	return mid.y + 34

func table(h := 0.0) -> void:
	var w := inch() * 12.6 + 90
	Art.panel(self, Rect2(size.x / 2 + shift() - w / 2, 180, w, ground - 190 - h), Color("e8d9b5"))

func draw_tile() -> void:
	table()
	Gauge.lying(self, q.pic, left(), ruler_y() - 8, inch() * q.n)
	for i in n: Gauge.tile(self, left() + i * inch(), ruler_y() + 4, inch(), i)
	draw_dashed_line(Vector2(left(), ruler_y() - 130), Vector2(left(), ruler_y() + 100), Color(Art.INK, 0.35), 3, 10)
	counter("%d in" % n)

func draw_feet() -> void:
	table()
	var px := inch() * 1.2
	Gauge.lying(self, q.pic, left(), ruler_y() - 8, px * q.n, 150)
	for i in n: Gauge.foot(self, left() + i * px, ruler_y() + 4, px, i)
	draw_dashed_line(Vector2(left(), ruler_y() - 130), Vector2(left(), ruler_y() + 80), Color(Art.INK, 0.35), 3, 10)
	counter("%d ft" % n)

## What has been set so far, between the minus and plus buttons.
func counter(s: String) -> void:
	if stage != "play": return
	var tag := Rect2(size.x / 2 - 226, size.y - 112, 138, 74)
	Art.panel(self, tag, Art.CREAM)
	Art.text(self, s, tag.get_center(), 36, Color("7a3e5d"))

func draw_read() -> void:
	table()
	Gauge.ruler(self, left(), ruler_y(), inch())
	var x: float = left() + q.from * inch()
	var w: float = q.h * inch() / 2
	Gauge.lying(self, q.pic, x, ruler_y() - 5, w)
	if stage == "pause" or not fresh:
		for v in [x, x + w]: draw_dashed_line(Vector2(v, ruler_y() - 124), Vector2(v, ruler_y() + 30), Color("c4472d"), 4, 9)
		if q.from: for i in int(q.n): Art.text(self, str(i + 1), Vector2(x + (i + 0.5) * inch(), ruler_y() - 128), 28, Color("c4472d"))

func draw_lineup() -> void:
	table()
	Gauge.ruler(self, left() + slide * inch(), ruler_y(), inch())
	Gauge.lying(self, q.pic, left(), ruler_y() - 5, inch() * q.n)
	draw_dashed_line(Vector2(left(), ruler_y() - 130), Vector2(left(), ruler_y() + 6), Color("c4472d"), 4, 9)
	if stage == "play":
		var z := left() + slide * inch()
		Art.halo(self, Vector2(z, ruler_y() + 53), 24)
		Art.text(self, "0", Vector2(z, ruler_y() + 53), 32, Color("c4472d"))

func draw_cut() -> void:
	table()
	Gauge.ruler(self, left(), ruler_y(), inch())
	var c := Color(q.tint)
	var y := ruler_y() - 34
	var e := left() + n * inch()
	var snipped := stage in ["pause", "win"]
	var gap := minf(anim * 90, 34) if snipped else 0.0
	Geo.cut(self, PackedVector2Array([Vector2(left(), y - 20), Vector2(e, y - 20), Vector2(e, y + 20), Vector2(left(), y + 20)]), c, 5)
	Geo.cut(self, PackedVector2Array([Vector2(left(), y - 4), Vector2(e, y - 4), Vector2(e, y + 4), Vector2(left(), y + 4)]), c.lightened(0.45), 0)
	# The rest of the roll waits past the cut
	var stop := left() + 12.4 * inch()
	if e + gap + 10 < stop: Geo.cut(self, PackedVector2Array([Vector2(e + gap, y - 20), Vector2(stop, y - 20), Vector2(stop, y + 20), Vector2(e + gap, y + 20)]), Color(c.lightened(0.5), 0.6), 0)
	Geo.cut(self, Art.snipped(Vector2(stop + 6, y - 18), 44, 18), c.darkened(0.12), 5)
	Geo.cut(self, Art.snipped(Vector2(stop + 6, y - 18), 15, 10), Art.CREAM, 0)
	scissors(Vector2(e, y), 0.12 if snipped and anim < 0.4 else 0.42 + (0.0 if Art.calm() else sin(t * 3) * 0.06))

func scissors(p: Vector2, open: float) -> void:
	for s in [-1, 1]:
		draw_set_transform(p + Vector2(0, -26), s * open)
		Geo.cut(self, PackedVector2Array([Vector2(-5, 40), Vector2(5, 40), Vector2(7, -6), Vector2(-7, -6)]), Color("b8b7ac"), 0)
		draw_arc(Vector2(s * 4, -26), 17, 0, TAU, 22, Color("2f5d8a"), 9, true)
		draw_set_transform(Vector2.ZERO)
	draw_circle(p + Vector2(0, -26), 5, Art.INK, true, -1, true)

func pivot() -> Vector2:
	return Vector2(size.x / 2 + shift(), ground - 300)

func pan_at() -> Array:
	return Gauge.pans(pivot(), minf(300, size.x * 0.24), tilt)

func draw_heavier() -> void:
	var arm := minf(300, size.x * 0.24)
	Gauge.balance(self, pivot(), arm, tilt, ground)
	for i in 2: Gauge.thing(self, q.cards[i], pan_at()[i] + Vector2(0, 2), 156)
	Gauge.balance(self, pivot(), arm, tilt, ground, true)
	if stage == "play" and chosen < 0: Art.text(self, "Tap one", Vector2(size.x / 2, size.y - 74), 40, Art.INK, 16)

func brass(ci: CanvasItem, p: Vector2, v: int, s: float) -> void:
	ci.draw_texture_rect(Art.pic("weight"), Rect2(p - Vector2(s / 2, s * 0.94), Vector2(s, s)), false)
	Art.text(ci, "%d lb" % v, p - Vector2(0, s * 0.36), int(s * 0.27), Art.INK)

func draw_weigh() -> void:
	var arm := minf(300, size.x * 0.24)
	Gauge.balance(self, pivot(), arm, tilt, ground)
	var p := pan_at()
	Gauge.thing(self, q.pic, p[0] + Vector2(0, 2), 156)
	for i in set_on.size():
		var row := i / 4
		var here := mini(4, set_on.size() - row * 4)
		brass(self, p[1] + Vector2((i % 4 - (here - 1) / 2.0) * 50, 2 - row * 52), set_on[i], 58)
	Gauge.balance(self, pivot(), arm, tilt, ground, true)
	Art.text(self, "? lb" if stage == "play" else "%d lb" % q.n, p[0] + Vector2(0, 92), 36, Art.INK, 16)
	Art.text(self, "%d lb" % total(), p[1] + Vector2(0, 92), 36, Art.INK, 16)

func draw_dial() -> void:
	var c := Vector2(size.x / 2 + shift(), ground - 142)
	Art.shadow(self, Vector2(c.x, ground + 4), 380)
	Gauge.dial(self, c, 118, shown, q.top, q.unit, q.pic)

func side_mat() -> Vector2:
	var r := card_rect(0)
	var m := Rect2(r.position.x - 300, r.position.y, 280, r.size.y - 7)
	Art.panel(self, m, Color("e8d9b5"))
	return m.get_center()

func draw_best() -> void:
	var c := side_mat()
	match q.pic:
		"door":
			Geo.cut(self, Geo.shape("rectangle", c, Vector2(130, 270)), Color("8a5a3a"), 6)
			for y in [-66, 62]: Geo.cut(self, Geo.shape("rectangle", c + Vector2(0, y), Vector2(86, 96)), Color("a8703f"), 3)
			draw_circle(c + Vector2(46, 4), 8, Color("e9b23b"), true, -1, true)
		"tub":
			for i in 6: Geo.cut(self, Art.snipped(c + Vector2(i * 34 - 86, -34 - (i % 2) * 14), 24, 12), Color("cfe3e2"), 2)
			Geo.cut(self, Geo.shape("half", c + Vector2(0, 40), Vector2(236, 120), PI), Art.CREAM, 6)
			Geo.cut(self, Geo.shape("rectangle", c + Vector2(0, -18), Vector2(250, 20)), Color("d8cfbd"), 4)
		"gallon", "cup": Gauge.vessel(self, q.pic, c + Vector2(0, 120 if q.pic == "gallon" else 90), 250 if q.pic == "gallon" else 420, 0.85)
		_:
			var x := Art.pic(q.pic)
			var k := minf(250.0 / x.get_width(), 240.0 / x.get_height())
			draw_texture_rect(x, Rect2(c - x.get_size() * k / 2, x.get_size() * k), false)

func draw_wear() -> void:
	var c := side_mat()
	Gauge.thermo(self, Rect2(c - Vector2(80, 160), Vector2(160, 320)), shown)

func jug_box() -> Rect2:
	var h := ground - 196
	return Rect2(size.x / 2 + shift() - h * 0.36, 186, h * 0.72, h)

func draw_pour() -> void:
	draw_jug()

## The jug, with a cup that leans over the edge while the water runs.
func draw_jug() -> void:
	var r := jug_box()
	var x := r.position.x + r.size.x * 0.74
	water.hit = 0.74
	Gauge.jug(self, r, shown, q.top, q.half, -1.0, water)
	var top: float = r.end.y - 8 - shown * (r.size.y - 34) / q.top
	var out := clampf(water.flow * 1.6, 0, 1)
	if out > 0.01:
		var lip := Vector2(x + 10, r.position.y - 6)
		water.stream(self, lip, Vector2(x, top), 9, Gauge.WATER)
		var turn := -1.25 * out
		# The cup turns around its own lip
		draw_set_transform(lip + Vector2(4, 4) + Vector2(90, 0) * (1 - out), turn, Vector2.ONE)
		Gauge.vessel(self, "cup", Vector2(38, 84), 200, 0.62, turn)
		draw_set_transform(Vector2.ZERO)
	else: water.stream(self, Vector2(x, top), Vector2(x, top), 9, Gauge.WATER)

func draw_level() -> void: draw_jug()

func draw_trade() -> void:
	var tr: Array = MeasKit.TRADE[q.of]
	var s := minf(330, ground - 200)
	var big_at := Vector2(size.x / 2 + shift() + 130, ground)
	var small_at := Vector2(size.x / 2 + shift() - 190, ground)
	Art.shadow(self, big_at + Vector2(0, 4), s)
	Art.shadow(self, small_at + Vector2(0, 4), s * 0.6)
	Gauge.vessel(self, tr[1], big_at, s, water.level, 0.0, water)
	var going := shown < n
	var f := fposmod(shown, 1.0) if going else 0.0
	if going:
		# Tip it over the big one, then set it back full
		var over: Vector2 = big_at - Vector2(s * 0.16, s * Gauge.TALL[tr[1]] + 26)
		var at: Vector2 = small_at.lerp(over, clampf(sin(f * PI) * 1.6, 0, 1))
		var turn := 1.05 * smoothstep(0.35, 1.0, sin(f * PI))
		var left := 1.0 - smoothstep(0.3, 0.72, f)
		var tall: float = s * Gauge.TALL[tr[0]]
		var lip := at + Vector2(s * Gauge.SHAPE[tr[0]][-1] * {cup = 0.62, pint = 0.68, quart = 0.95, gallon = 1.0}[tr[0]], -tall).rotated(turn)
		var top := Vector2(big_at.x - s * 0.02, big_at.y - s * Gauge.TALL[tr[1]] * maxf(water.level, 0.02) * 0.94)
		water.stream(self, lip, top, 8, Gauge.WATER)
		draw_set_transform(at, turn)
		Gauge.vessel(self, tr[0], Vector2.ZERO, s, left, turn)
		draw_set_transform(Vector2.ZERO)
	else: Gauge.vessel(self, tr[0], small_at, s, 1.0 if n < q.n else 0.0)
	Art.text(self, tr[0], small_at - Vector2(0, 26), 30, Art.INK, 16)
	Art.text(self, tr[1], big_at - Vector2(0, 26), 30, Art.INK, 16)
	if n: Art.text(self, str(n), big_at + Vector2(s * 0.66, -s * 0.4), 80, Art.INK, 20)

func draw_temp() -> void:
	Gauge.thermo(self, Rect2(size.x / 2 + shift() - 92, 176, 184, ground - 184), shown)

func draw_set() -> void:
	draw_temp()

func draw_graph() -> void:
	var w := minf(820, size.x - 260)
	var r := Rect2(size.x / 2 + shift() - w / 2, 178, w, ground - 186)
	Art.panel(self, r, Art.CREAM)
	var top := 8
	var cell := (r.size.y - 78) / top
	var y0 := r.end.y - 60
	var gap := (w - 90) / 4
	for i in top + 1:
		var y := y0 - i * cell
		draw_line(Vector2(r.position.x + 62, y), Vector2(r.end.x - 24, y), Color(Art.INK, 0.75 if i == 0 else 0.14), 3 if i == 0 else 2)
		Art.text(self, str(i), Vector2(r.position.x + 38, y), 20, Art.INK)
	for i in 4:
		var x := r.position.x + 62 + gap * (i + 0.5)
		var many: int = q.counts[i]
		if q.bars:
			var h := many * cell
			Geo.cut(self, PackedVector2Array([Vector2(x - 36, y0 - h), Vector2(x + 36, y0 - h), Vector2(x + 36, y0), Vector2(x - 36, y0)]), Color(["c4472d", "2f5d8a", "e07a2f", "4e7f4b"][i]), 4)
		else: for k in many: draw_texture_rect(Art.pic("sticker_" + q.items[i]), Rect2(x - cell * 0.62, y0 - (k + 1) * cell - cell * 0.1, cell * 1.24, cell * 1.24), false)
		if stage == "pause": Art.text(self, str(many), Vector2(x + 58, y0 - many * cell + 12), 28, Color("c4472d"))
		draw_texture_rect(Art.pic("sticker_" + q.items[i]), Rect2(x - 27, y0 + 3, 54, 54), false)

func draw_card(b: Btn, c: Vector2, i: int) -> void:
	if i >= q.cards.size(): return
	var room := Vector2(b.size.x, b.size.y - 7)
	match q.kind:
		"longer":
			var px := (room.x - 90) / 13.6
			var x: float = 40 + q.push[i] * room.x
			Gauge.lying(b, q.cards[i][0], x, c.y + room.y * 0.34, px * q.cards[i][1], room.y * 0.66)
			if stage == "pause" or not fresh: Art.text(b, "%d in" % q.cards[i][1], Vector2(room.x - 56, room.y * 0.28), 28, Color("7a3e5d"))
		"best":
			var s: String = q.cards[i]
			var two := s.split(" ")
			if two.size() == 2:
				Art.text(b, two[0], c - Vector2(0, 44), 92, Art.INK)
				Art.text(b, two[1], c + Vector2(0, 46), 44, Color("7a3e5d"))
			else: fit_label(b, s, c, room.x - 30, 40 if s.length() > 6 else 80)
		"more":
			var k: String = q.cards[i]
			Gauge.vessel(b, k, Vector2(c.x, room.y - 66), minf(room.y - 110, room.x * 0.92), 0.0 if stage != "pause" else clampf(anim * 1.4, 0, 0.92))
			Art.text(b, k, Vector2(c.x, room.y - 32), 32, Art.INK)
			if stage == "pause" or not fresh: Art.text(b, "%d %s" % [{cup = 1, pint = 2, quart = 4, gallon = 16}[k], "cup" if k == "cup" else "cups"], Vector2(c.x, 32), 30, Color("c4472d"))
		"tool", "wear":
			var x := Art.pic(("tool_" if q.kind == "tool" else "") + q.cards[i])
			var k := minf(room.x * 0.78 / x.get_width(), room.y * 0.7 / x.get_height())
			b.draw_texture_rect(x, Rect2(c - x.get_size() * k / 2, x.get_size() * k), false)

func fit_label(ci: CanvasItem, s: String, at: Vector2, room: float, sz: int) -> void:
	while sz > 18 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room: sz -= 2
	Art.text(ci, s, at, sz, Art.INK)
