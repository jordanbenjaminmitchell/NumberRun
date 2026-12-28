extends Control
## What every hands-on activity shares: short rounds, a question on a strip of paper, right and wrong, the beast, stars and the win.
## stage: play, ask, pause, win, and whatever else an activity needs.
var main
var mode := ""
var level := 1
var salt := 0
var place := ""
var boss := false
var rounds: Array = []
var round_i := 0
var q: Dictionary
var stage := "play"
var slips := 0
var t := 0.0
var wait := 0.0
var anim := 0.0           # seconds since the last thing happened
var msg := ""
var msg_t := 0.0
var box: Control
var bits: Array = []
var ground := 0.0
var mid := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var beast: Beast
var beast_at := Vector2.ZERO
var shots: Array = []
var fresh := true         # no slip yet in this round
var chosen := -1
var focus := ""           # one skill, when it is asked about in My Garden
var streak := 0           # rounds in a row that were right the first time

## Every activity changes some of these.
func mode_id() -> String: return mode
func recipe() -> Array: return []
func pictured() -> bool: return true
func shows_beast() -> bool: return true
## Which world is painted behind it.
func backdrop() -> String: return place
func words() -> String: return ""
func fact() -> String: return ""
func controls() -> void: clear_box()
func ask_lines() -> Array: return q.get("lines", [])
func begin(i: int) -> void:
	setup(i)
	build()

func _ready() -> void:
	rng.randomize()
	place = Levels.world(mode_id(), level)
	boss = Levels.boss(level) and focus == ""
	if boss: beast = Beast.make(place)
	rounds = recipe() if focus == "" else gathered()
	Sound.tune(place)
	resized.connect(build)
	begin(0)
	Sound.say((["boss"] if boss else []) + q.get("hello", []) + ask_lines())


## Only the rounds about one skill.
func gathered() -> Array: return Focus.gather(self, focus)

func setup(i: int) -> void:
	round_i = i
	q = rounds[i]
	stage = "play"
	fresh = true
	anim = 0
	msg_t = 0
	chosen = -1

func build() -> void:
	if stage == "win": return
	for c in get_children(): c.queue_free()
	box = null
	ground = size.y - 150
	mid = Vector2(size.x / 2, (120 + ground) / 2)
	beast_at = Vector2(size.x * 0.085, ground + 4)
	add_child(Btn.make(Rect2(48, 24, 88, 88), "grid", "", Color("2a7f7a"), to_map))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(ask_lines())))
	controls()


func to_map() -> void:
	if focus != "" and not main.trail: main.open("patch")
	elif main.tour: main.tour_home()
	else: main.open("map", {mode = mode_id(), page = (level - 1) / 6})


func clear_box() -> void:
	if box: box.queue_free()
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


func big_button(r: Rect2, icon: String, label: String, act: Callable) -> Btn:
	var b := Btn.make(r, icon, label, Color("4e7f4b"), act)
	b.size_px = 44
	return b


func tell(s: String, secs := 3.0) -> void:
	msg = s
	msg_t = secs


func right(line: String, text: String, secs := 2.4) -> void:
	stage = "pause"
	anim = 0
	wait = secs
	tell(text, 9.0)
	Sound.play("plus")
	Sound.say([line])
	Save.earn(1)
	streak = streak + 1 if fresh else 0
	if beast and boss: shots.append({t = 0.0, from = Vector2(size.x / 2, ground - 160), back = false})
	note(true)


## Each round counts once in the practice notes: right only when the first try was right.
func note(ok: bool) -> void:
	if not fresh: return
	fresh = false
	if fact() != "": Save.note(fact(), ok)
	if q.has("std"): Save.note_std(q.std, ok)
	if q.has("step"): Phonics.note(q.step, ok)


func next() -> void:
	if round_i + 1 < rounds.size():
		begin(round_i + 1)
		Sound.say(q.get("hello", []) + ask_lines())
	else: win()


func win() -> void:
	stage = "win"
	wait = 0
	anim = 0
	clear_box()
	var stars := 3 if slips == 0 else (2 if slips < 3 else 1)
	# A few questions in the garden are not a whole level
	if focus == "": Save.add_stars(mode_id(), level, stars)
	else: Save.watered(focus, stars)
	if main.get("errand"): Help.tick("act")
	Sound.play("win")
	Sound.say(["win%d" % (rng.randi() % 4)] + Battle.ending(self))
	if not Art.calm():
		for i in 90: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6]), r = rng.randf_range(6, 13)})
	get_tree().create_timer(3.0).timeout.connect(finish.bind(stars))


func finish(stars: int) -> void:
	if focus != "":
		main.open("patch", {grew = focus, trail_on = main.trail})
		return
	if main.get("errand"):
		Save.fam_tick("numbers")
		main.tour_home()
		return
	if Battle.follows(self, mode_id(), stars): return
	Result.open(self, Vector2(size.x / 2 - 350, size.y / 2 - 190), stars, to_map, func(): main.open(Levels.screen(mode_id(), level), {mode = mode_id(), level = level, salt = salt + 1}), func():
		var then := Way.after(Save.cfg, mode_id(), level)
		if then.size(): main.open(Levels.screen(then[0], then[1]), {mode = then[0], level = then[1]})
		else: to_map())


## Splits a long line near its middle, at a space.
static func halve(s: String) -> Array:
	var best := -1
	for i in s.length(): if s[i] == " " and (best < 0 or absi(i - s.length() / 2) < absi(best - s.length() / 2)): best = i
	return [s.left(best), s.substr(best + 1)] if best > 0 else []

func head() -> void:
	var s := words()
	var sz := int(46 * minf(Art.big(), 1.12))
	var room := size.x - 270 - 64 - rounds.size() * 44
	var two: Array = []
	if Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x > room - 64: two = halve(s)
	if two.size():
		sz = 34
		while sz > 24 and two.any(func(h): return Art.font.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - 64): sz -= 1
		s = two[0] if two[0].length() > two[1].length() else two[1]
	while sz > 24 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - 64: sz -= 2
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 64
	var c := Vector2(clampf(size.x / 2, 262 + w / 2, size.x - 60 - rounds.size() * 44 - w / 2), 67)
	Art.panel(self, Rect2(c.x - w / 2, 26, w, 82), Art.CREAM)
	if two.size(): for i in 2: Art.text(self, two[i], c + Vector2(0, -19 + i * 37), sz, Art.INK)
	else: Art.text(self, s, c, sz, Art.INK)
	for i in rounds.size(): Art.star(self, Vector2(size.x - 60 - (rounds.size() - 1 - i) * 44, 62), 18, i < round_i or i == round_i and stage in ["pause", "win"])
	if msg_t > 0 and msg != "": Art.text(self, msg, Vector2(size.x / 2, 146), 36, Art.INK, 16)


# ---------------------------------------------------------------- time and drawing
func pass_time(d: float) -> void:
	t += d
	anim += d
	msg_t = maxf(0, msg_t - d)
	if beast:
		beast.tick(d)
		for i in range(shots.size() - 1, -1, -1):
			var s: Dictionary = shots[i]
			s.t += d * 1.7
			if s.t >= 1 and not s.back:
				s.back = true
				beast.bonk(1.1, 1, false)
			if s.t > 1.9: shots.remove_at(i)
	for x in bits:
		x.v.y += 900 * d
		x.p += x.v * d
	if bits.size() and int(t * 4) != int((t - d) * 4): bits = bits.filter(func(x): return x.p.y < size.y + 60)
	match stage:
		"pause":
			wait -= d
			# Let the voice finish, also when it talks slowly
			if wait <= 0 and (Sound.quiet() or wait < -2.5): next()
		"win": wait += d
	if box: for b in box.get_children(): b.queue_redraw()
	queue_redraw()

func _process(d: float) -> void:
	pass_time(d)

## A miss never ends anything: a bump, a reason, and another try. The first one brings a Remember card.
func miss(lines: Array, text: String, tip := "", slow := 1.4) -> void:
	slips += 1
	streak = 0
	Sound.play("bump")
	Sound.say(lines)
	tell(text, 4.0)
	note(false)
	var now := round_i
	if tip != "": Tip.after(self, tip, slow, func(): return stage in ["play", "ask"] and round_i == now)

## A miss that can be explained: what this answer means, from Why.gd. Without a reason it is an ordinary miss.
func explain(w: Dictionary, lines: Array, text: String, tip := "", slow := 1.4) -> void:
	if w.is_empty(): return miss(lines, text, tip, slow)
	var now := round_i
	var card := Tip.why(self, w, 0.7, func(): return stage in ["play", "ask"] and round_i == now)
	miss([] if card else w.lines, w.text)

## Answers in a row along the bottom. draw(button, middle, value) paints one that is not plain words.
func answers(list: Array, act: Callable, wide := 220.0, draw := Callable(), px := 62, tried: Array = []) -> void:
	clear_box()
	var n := list.size()
	wide = minf(wide, (size.x - 60) / n - 14)
	for i in n:
		var b := Btn.make(Rect2(size.x / 2 - n * (wide + 14) / 2 + i * (wide + 14) + 7, size.y - 140, wide, 124), "", "" if draw.is_valid() else str(list[i]), Color("8d867b") if i in tried else Color("2f5d8a"), act.bind(i))
		b.size_px = px
		while b.size_px > 22 and Art.font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > wide - 26: b.size_px -= 2
		if draw.is_valid(): b.draw_more = func(k: Btn, c: Vector2): draw.call(k, c, list[i])
		box.add_child(b)

## A tiny shake of the phone, for bites and thuds.
static func buzz(ms := 16) -> void:
	if OS.get_name() == "Android" and not Art.calm(): Input.vibrate_handheld(ms)

## A number said out loud, however big.
static func say_num(n: int) -> Array:
	return Kit.say_num(n)

## A picture with its feet on the point p.
static func stand(ci: CanvasItem, pic: String, p: Vector2, tall: float, tilt := 0.0, flip := 1.0, tint := Color.WHITE) -> void:
	var tx := Art.pic(pic)
	var w := tall * tx.get_width() / tx.get_height()
	ci.draw_set_transform(p, tilt, Vector2(flip, 1))
	ci.draw_texture_rect(tx, Rect2(-w / 2, -tall, w, tall), false, tint)
	ci.draw_set_transform(Vector2.ZERO)

## A picture with its middle on p, fitted into a square.
static func pin(ci: CanvasItem, pic: String, p: Vector2, s: float, tilt := 0.0, tint := Color.WHITE) -> void:
	var tx := Art.pic(pic)
	var z := tx.get_size() * s / maxf(tx.get_width(), tx.get_height())
	ci.draw_set_transform(p, tilt)
	ci.draw_texture_rect(tx, Rect2(-z / 2, z), false, tint)
	ci.draw_set_transform(Vector2.ZERO)

## Hundreds, tens and ones as blocks, centered on c. s is the size of one cube. Tens stand five to a group.
static func blocks(ci: CanvasItem, c: Vector2, n: int, s: float, gone := 0.0) -> void:
	var h := n / 100
	var tn := n / 10 % 10
	var o := n % 10
	var gap := s * 0.9
	var hw := h * s * 2.2 + s * 7.8 if h else 0.0
	var tw := tn * s * 1.22
	var ow := ceilf(o / 5.0) * s * 1.2
	var total := hw + (gap if h and (tn or o) else 0.0) + tw + (gap if tn and o else 0.0) + ow
	var x := c.x - total / 2
	var y := c.y + s * 5
	var keep := 1.0 - gone
	for i in h: if float(i) / h < keep: hundred(ci, Rect2(x + i * s * 2.2, y - s * 10, s * 10, s * 10))
	if h: x += hw + (gap if tn or o else 0.0)
	for i in tn: if float(i) / tn < keep: ci.draw_texture_rect(Art.pic("k_ten"), Rect2(x + i * s * 1.22, y - s * 10, s * 1.15, s * 10), false)
	if tn: x += tw + (gap if o else 0.0)
	for i in o: if float(i) / o < keep: ci.draw_texture_rect(Art.pic("k_one"), Rect2(x + (i / 5) * s * 1.2, y - (i % 5 + 1) * s * 1.2, s * 1.15, s * 1.15), false)

## How many cubes wide that picture is.
static func blocks_wide(n: int) -> float:
	var h := n / 100
	var tn := n / 10 % 10
	return (h * 2.2 + 7.8 + 0.9 if h else 0.0) + tn * 1.22 + (0.9 if tn else 0.0) + ceilf(n % 10 / 5.0) * 1.2

## A sheet of a hundred, with an edge so that a stack of them can be counted.
static func hundred(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(Rect2(r.position - Vector2(4, 0), r.size + Vector2(4, 0)), Color(0.13, 0.09, 0.12, 0.4))
	ci.draw_texture_rect(Art.pic("k_hun"), r, false)
	ci.draw_rect(r.grow(-1.5), Color("f0ecff"), false, 3)

## Eyes and a smile, for shapes that come to life.
func smile(c: Vector2) -> void:
	var shut_eyes := fposmod(t, 2.6) < 0.14
	for s in [-1, 1]:
		if shut_eyes: draw_line(c + Vector2(s * 17 - 8, -6), c + Vector2(s * 17 + 8, -6), Art.INK, 5, true)
		else:
			draw_circle(c + Vector2(s * 17, -6), 12, Color.WHITE, true, -1, true)
			draw_circle(c + Vector2(s * 17 + 2, -4), 6, Art.INK, true, -1, true)
	draw_arc(c + Vector2(0, 6), 12, 0.3, PI - 0.3, 12, Art.INK, 5, true)

## A handful of paper scraps bursts out of a point.
func burst(p: Vector2, n := 14, power := 1.0, colors: Array = []) -> void:
	if Art.calm(): return
	if bits.size() > 260: bits = bits.slice(120)
	var pool: Array = colors if not colors.is_empty() else Art.SCRAPS
	for i in n: bits.append({p = p, v = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90, 340) * power - Vector2(0, 220 * power), c = Color(pool[rng.randi() % pool.size()]), r = rng.randf_range(5, 11)})

func _draw() -> void:
	Art.scenery(self, size, level * 260.0, backdrop(), ground)
	var happy := stage == "win"
	if beast and shows_beast(): beast.paint(self, beast_at, 0.0, 200)
	if pictured(): call("draw_" + q.kind)
	for s in shots:
		var top := Vector2(beast.area(beast_at, 200).get_center().x, beast.area(beast_at, 200).position.y)
		var p: Vector2 = (s.from as Vector2).lerp(top, s.t) - Vector2(0, sin(s.t * PI) * 170) if not s.back else top + Vector2(-70 * (s.t - 1), -260 * (s.t - 1) + 900 * (s.t - 1) * (s.t - 1))
		Geo.cut(self, Geo.shape("star", p, Vector2(62, 62), s.t * 9), Color("e9b23b"))
	if happy:
		var hop := 0.0 if Art.calm() else absf(sin(wait * 6)) * 40
		Art.shadow(self, Vector2(size.x / 2, ground + 4), 140 - hop)
		Art.runner(self, "abc" if mode_id() in Levels.READING else "num", rounds.size(), Vector2(size.x / 2, ground - hop), 150, t * 5, hop > 6, true)
	head()
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

