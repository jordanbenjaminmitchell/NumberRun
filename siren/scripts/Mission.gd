extends "res://siren/scripts/Job.gd"
## A rescue with three rounds. Every level teaches one named standard, and every round is something to do with your hands.
## A miss never ends anything: it shows what happened, says why, and lets the child try again.
const Act = preload("res://scripts/Act.gd")
const CREAM := Color("fbf3e0")
const BLUE := Color("2f5d8a")
const GOLD := Color("e9b23b")
const GRAY := Color("8d867b")
var q := {}                  # the round being played
var bits: Array = []         # paper scraps, water and splashes
var tosses: Array = []       # things flying from one place to another
var anim := 0.0              # seconds since the round began or was won
var note := ""
var note_t := 0.0
var over := 0.0              # how long the end waited for the voice
var tried := {}              # answers that were tried in this round
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- levels and stars
static func star_key(pack: String, kind: String, l: int) -> String: return "%s_%s_%d" % [pack, kind, l]
static func stars_for(pack: String, kind: String, l: int) -> int: return Save.cfg.get_value("jobs", star_key(pack, kind, l), 0)

## Where to go on: the first level without two stars. Players from before the rebuild start near where they were.
static func next_level(pack: String, kind: String) -> int:
	var from := maxi(0, int(Save.cfg.get_value(pack, "level", 0)) - 1)
	for l in range(from, 6): if stars_for(pack, kind, l) < 2: return l
	for l in 6: if stars_for(pack, kind, l) < 2: return l
	return 5

static func all_stars(pack: String, kinds: Array) -> int:
	var n := 0
	for k in kinds: for l in 6: n += stars_for(pack, k, l)
	return n

## Copies the round into the job, where the town looks for the houses.
static func enter(j: Dictionary) -> void:
	var r: Dictionary = j.rounds[j.at]
	for k in ["answer", "choices", "word"]:
		if r.has(k): j[k] = r[k]
	j.fresh = true

static func fresh_job(pack: String, kind: String, l: int, rounds: Array) -> Dictionary:
	var j := {pack = pack, kind = kind, level = l, rounds = rounds, at = 0, slips = 0, right = false, fresh = true}
	enter(j)
	return j

## Each round counts for its standard: right only when the first try was right.
static func round_done(j: Dictionary) -> void:
	var r: Dictionary = j.rounds[j.at]
	# The hand pointed at the answer: that is practice, not proof
	if r.slips or not r.get("helped", false):
		Save.note_std(r.std if r.std is Array else [r.std], r.slips == 0)
		# Sounds are learned in one order, wherever the word came up
		# One lucky word from far ahead does not skip what lies between.
		if r.has("step") and r.step <= Phonics.step(): Phonics.note(r.step, r.slips == 0)

static func stars_won(j: Dictionary) -> int:
	return 3 if j.slips == 0 else 2 if j.slips <= 2 else 1

static func finish_job(j: Dictionary, kinds: Array) -> void:
	var won := stars_won(j)
	var k := star_key(j.pack, j.kind, j.level)
	var before: int = Save.cfg.get_value("jobs", k, 0)
	if won > before: Save.cfg.set_value("jobs", k, won)
	Save.earn(maxi(1, won - before))
	Save.cfg.set_value(j.pack, "next", (kinds.find(j.kind) + 1) % kinds.size())
	Save.fam_add(j.pack)
	Save.write()

# ---------------------------------------------------------------- the rounds
func tool_color() -> Color: return BLUE
func kinds() -> Array: return []
func badge_at(_p: Vector2) -> void: pass
func backdrop() -> String: return "town"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	resized.connect(func(): if is_inside_tree() and not q.is_empty(): build())
	begin()

func floor_y() -> float: return size.y - 156
func say_ask() -> void: Sound.say(q.ask)

func begin() -> void:
	enter(job)
	q = job.rounds[job.at]
	state = "play"
	anim = 0
	idle = 0
	tried = {}
	tosses.clear()
	call("start_" + q.toy)
	build()
	say_ask()

func start_none() -> void: pass

func build() -> void:
	for c in get_children(): c.queue_free()
	btns.clear()
	add("home", Rect2(28, 20, 88, 88), "home", "", Color("2a7f7a"), func(): game.open_levels(job.kind))
	add("say", Rect2(size.x - 116, 20, 88, 88), "voice", "", Color("7a3e5d"), func():
		idle = 0
		if state == "play": say_ask())
	if state in ["play", "busy"] and has_method("build_" + q.toy): call("build_" + q.toy)

func finish() -> void:
	finish_job(job, kinds())

func tell(s: String, secs := 2.6) -> void:
	note = s
	note_t = secs

## A right round: cheer, show it for a moment, then go on.
func good(lines: Array, secs := 2.6) -> void:
	round_done(job)
	state = "won"
	anim = 0
	over = 0
	Sound.play("plus")
	GameManager.haptic(26)
	Sound.say(["yes%d" % (job.at % 3)] + lines)
	build()
	wait = secs
	then = next_round

func next_round() -> void:
	if job.at + 1 < job.rounds.size():
		job.at += 1
		begin()
		return
	state = "end"
	anim = 0
	job.right = true
	build()
	Sound.play("win")
	Sound.say(["win%d" % (randi() % 4)])
	for i in 60: bits.append({p = Vector2(randf() * size.x, -randf() * 300), v = Vector2(randf_range(-60, 60), randf_range(0, 200)), c = Color(Art.SCRAPS[randi() % 6]), r = randf_range(6, 12), g = 500.0})
	wait = 2.6
	then = func():
		finish()
		game.math_solved()

func bad(what: Variant, lines: Array, text := "", secs := 0.9) -> void:
	if what != null: tried[what] = true
	job.slips += 1
	q.slips += 1
	GameManager.haptic(20)
	Sound.play("bump")
	Sound.say(lines)
	if text != "": tell(text)
	build()
	later(secs, func(): state = "play")

func toss(draw: Callable, from: Vector2, to: Vector2, secs: float, done := Callable(), arc := 120.0) -> void:
	tosses.append({draw = draw, a = from, b = to, t = 0.0, secs = secs, done = done, arc = arc})

func burst(p: Vector2, n := 14, colors: Array = [], power := 1.0) -> void:
	if Art.calm(): return
	var pool: Array = colors if colors.size() else Art.SCRAPS
	for i in n: bits.append({p = p, v = Vector2.from_angle(randf() * TAU) * randf_range(80, 320) * power - Vector2(0, 200 * power), c = Color(pool[randi() % pool.size()]), r = randf_range(5, 10), g = 900.0})

func _process(d: float) -> void:
	t += d
	anim += d
	note_t = maxf(0, note_t - d)
	if state == "play" and Sound.quiet(): idle += d
	for x in bits:
		x.v.y += x.g * d
		x.p += x.v * d
	if bits.size(): bits = bits.filter(func(x): return x.p.y < size.y + 40)
	for i in range(tosses.size() - 1, -1, -1):
		var s: Dictionary = tosses[i]
		s.t += d / s.secs
		if s.t >= 1:
			tosses.remove_at(i)
			if s.done.is_valid(): s.done.call()
	if has_method("move_" + q.toy): call("move_" + q.toy, d)
	if wait > 0:
		wait -= d
		# The voice may finish its sentence, but nobody waits for long
		if state in ["won", "end"] and wait <= 0 and not Sound.quiet() and over < 3.0:
			over += d
			wait = 0.001
		if wait <= 0 and then.is_valid():
			var go := then
			then = Callable()
			go.call()
			if not is_inside_tree(): return
	queue_redraw()

# ---------------------------------------------------------------- drawing
func title() -> String: return q.get("words", "")

func _draw() -> void:
	if q.is_empty(): return
	Art.scenery(self, size, 700.0 + job.at * 60, backdrop(), floor_y())
	call("draw_" + q.toy)
	for s in tosses:
		var p: Vector2 = (s.a as Vector2).lerp(s.b, s.t) - Vector2(0, sin(s.t * PI) * s.arc)
		s.draw.call(p, s.t)
	# What to do
	var room := size.x - 420.0
	var words := title()
	var sz := 46
	var f: Font = Art.font
	while sz > 30 and f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - 50: sz -= 1
	var two: Array = [words]
	if f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room - 50: two = Act.halve(words)
	var w := 0.0
	for s in two: w = maxf(w, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
	w = minf(w, room - 50)
	var c := Vector2(size.x / 2 - 68, 64)
	if words != "":
		Art.panel(self, Rect2(c.x - w / 2 - 30, 22, w + 60, 84), CREAM)
		for i in two.size(): Art.text(self, two[i], c + Vector2(0, 0 if two.size() == 1 else -19 + i * 37), sz if two.size() == 1 else 32, INK)
	# Three lights for the three rounds
	for i in job.rounds.size():
		var done: bool = i < job.at or i == job.at and state in ["won", "end"]
		Art.star(self, Vector2(size.x - 146 - (job.rounds.size() - 1 - i) * 44, 64), 19 + (6 * maxf(0, 1 - anim * 2) if done and i == job.at else 0.0), done)
	if note_t > 0: Art.text(self, note, Vector2(size.x / 2, 142), 36, INK, 16)
	if state == "end": ending()
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

func ending() -> void:
	var won := stars_won(job)
	var c := Vector2(size.x / 2, size.y / 2 - 20)
	Art.panel(self, Rect2(c - Vector2(250, 110), Vector2(500, 220)), CREAM)
	for i in 3:
		var pop := clampf(anim * 3 - i * 0.6, 0, 1)
		Art.star(self, c + Vector2((i - 1) * 140, 4), 30 + 28 * ease(pop, 0.4), i < won and pop > 0)

## A picture for a word, by its name.
static func picture(w: String) -> Texture2D:
	var p := "res://art/e_%s.png" % w
	return Fam.pic(p)

func pin(w: String, p: Vector2, s: float, tilt := 0.0, tint := Color.WHITE) -> void:
	var tx := picture(w)
	if tx == null: return
	var z := tx.get_size() * s / maxf(tx.get_width(), tx.get_height())
	draw_set_transform(p, tilt)
	draw_texture_rect(tx, Rect2(-z / 2, z), false, tint)
	draw_set_transform(Vector2.ZERO)

func vehicle(id: String, foot: Vector2, wide: float, flip := false) -> void:
	var tx := Fam.pic("res://siren/art/%s.png" % id)
	var h := wide * tx.get_height() / tx.get_width()
	Art.shadow(self, foot + Vector2(0, -4), wide * 0.8)
	draw_set_transform(foot, 0, Vector2(-1 if flip else 1, 1))
	draw_texture_rect(tx, Rect2(-wide / 2, -h, wide, h), false)
	draw_set_transform(Vector2.ZERO)

func card(r: Rect2, w: String, px: int, back := CREAM) -> void:
	Art.panel(self, r, back)
	while px > 16 and Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x * 0.9: px -= 1
	Art.text(self, w, r.get_center(), px, INK if back.get_luminance() > 0.5 else CREAM)

## Buttons in a row along the bottom.
func row(list: Array, act: Callable, wide := 230.0, paint := Callable(), px := 62) -> void:
	var n := list.size()
	wide = minf(wide, (size.x - 60) / n - 14)
	for i in n:
		var b := add("pick%d" % i, Rect2(size.x / 2 - n * (wide + 14) / 2 + i * (wide + 14) + 7, size.y - 146, wide, 128), "", "" if paint.is_valid() else str(list[i]), GRAY if tried.has(list[i]) else BLUE, act.bind(list[i]), px)
		while b.size_px > 22 and Art.font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > wide - 24: b.size_px -= 2
		if paint.is_valid(): b.draw_more = func(on: Btn, c: Vector2): paint.call(on, c, list[i])

## The sum at the end, down where the buttons were.
func cheer(s: String) -> void:
	sum_at(s, Rect2(size.x / 2 - 300, size.y - 132, 600, 104), GREEN)

## A quiet sky behind thin things.
func sky() -> void:
	Art.panel(self, Rect2(20, 116, size.x - 40, floor_y() - 112), Color("bfdcdd"))

## A light tray, so gray rocks stand out.
func tray(r: Rect2) -> void:
	Art.panel(self, r, Color("e8d9b5"))

func help(k: String) -> void:
	if state == "play" and btns.has(k) and is_instance_valid(btns[k]) and idle > (4.0 if q.slips else 9.0): hand(top_of(k))
