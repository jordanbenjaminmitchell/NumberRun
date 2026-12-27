extends Control
## The Skill Check: up to five questions for each of three skills, read out loud. No hints, no clock, and nothing says right or wrong.
## The rules are in Mastery.gd, the questions in data/check.json, and the pictures in Stim.gd.
const STARS := 5
var main
var codes: Array = []        # the skills to check. Empty means: pick them
var picked := false          # a grown-up picked them
var at := 0                  # which skill
var asks: Array = []         # the questions that are lined up for it
var items: Array = []        # the answers so far: [question, answer, right, seconds]
var q := {}
var order: Array = []        # how the three answers are laid out
var chosen := -1             # the place of the answer that is picked now
var stage := "hello"         # hello, ask, done
var t := 0.0
var since := 0.0
var walk := 0.0
var bits: Array = []
var rng := RandomNumberGenerator.new()

func _exit_tree() -> void: Sound.must = false
func _ready() -> void:
	Sound.must = true
	rng.randomize()
	picked = not codes.is_empty()
	var old: Dictionary = Save.cfg.get_value("checknow", "run", {})
	var going: bool = not picked and not old.is_empty() and int(old.get("day", 0)) == Know.now() and old.codes.size() > int(old.at) and old.codes.all(func(c): return not Mastery.bank(c).is_empty())
	if going:
		codes = old.codes.duplicate()
		at = int(old.at)
		items = old.items.duplicate(true)
		asks = old.asks.map(Mastery.question)
		picked = old.get("picked", false)
		if asks.any(func(x): return x.is_empty()) or items.size() >= asks.size():
			items = []
			asks = []
	elif not picked: codes = Mastery.plan(Save.cfg)
	walk = at
	resized.connect(build)
	build()
	Sound.say(["sc_more"] if going and (at or items.size()) else ["sc_hi", "sc_how"])

## Where this is, so that it can go on later today.
func keep() -> void:
	Save.cfg.set_value("checknow", "run", {day = Know.now(), codes = codes, at = at, items = items, asks = asks.map(func(x): return x.id), picked = picked})
	Save.write()

func home() -> void:
	main.open("path" if Way.started(Save.cfg) else "menu")

# ---------------------------------------------------------------- asking
func begin() -> void:
	stage = "ask"
	if asks.is_empty(): asks = Mastery.questions(Save.cfg, codes[at], rng)
	ask()

func ask(hello: Array = []) -> void:
	q = asks[items.size()]
	order = FracKit.mix(rng, [0, 1, 2])
	chosen = -1
	since = 0
	build()
	Sound.say(hello + lines())

func lines() -> Array:
	var out: Array = q.say.duplicate()
	# The answers are read too, when reading is not what is being checked
	if q.has("hear") and codes[at] != "RF.K.2c": for i in order: out.append(q.hear[i])
	return out

func pick(i: int) -> void:
	chosen = i
	var v: Variant = q.a[order[i]]
	if q.has("hear"): Sound.say([q.hear[order[i]]])
	elif codes[at].begins_with("K.") and q.draw == "num" and v is float and v <= 100: Sound.say(["n_%d" % int(v)])
	build()

## The answer is in. -1 is "I don't know yet".
func answer(i: int) -> void:
	if stage != "ask": return
	var ok := int(i == 0)
	items.append([q.id, i, ok, snappedf(since, 0.1)])
	Save.note_std([codes[at]], ok == 1)
	var lv := Mastery.verdict(items.map(func(x): return x[2]))
	if lv < 0 and items.size() < asks.size():
		keep()
		ask()
		return
	# Five questions always settle it, so this is never still open
	Mastery.keep(Save.cfg, codes[at], maxi(lv, 1), items)
	at += 1
	items = []
	asks = []
	if at < codes.size():
		asks = Mastery.questions(Save.cfg, codes[at], rng)
		keep()
		ask(["sc_next"])
		return
	finish()

func finish() -> void:
	stage = "done"
	q = {}
	Save.cfg.set_value("checknow", "run", {})
	Save.log_day("checks")
	Save.earn(STARS)
	build()
	Sound.play("win")
	Sound.say(["sc_bye"])
	if not Art.calm(): for i in 70: bits.append({p = Vector2(rng.randf() * size.x, -rng.randf() * 300), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(0, 200)), c = Color(Art.SCRAPS[rng.randi() % 6])})

# ---------------------------------------------------------------- the screen
func stim_box() -> Rect2: return Rect2(size.x / 2 - minf(size.x - 120, 1120) / 2, 134, minf(size.x - 120, 1120), size.y - 134 - 200)

func build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), home))
	if stage != "done": add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(["sc_hi", "sc_how"] if stage == "hello" else lines())))
	if stage == "hello":
		var b := Btn.make(Rect2(size.x / 2 - 180, size.y - 150, 360, 116), "next", "Start", Color("4e7f4b"), begin)
		b.size_px = 50
		add_child(b)
	elif stage == "done":
		var b := Btn.make(Rect2(size.x / 2 - 180, size.y - 150, 360, 116), "check", "All done", Color("4e7f4b"), home)
		b.size_px = 44
		add_child(b)
	else:
		var tall := q.has("pic")
		var h := 150.0 if tall else minf(290, size.y - 330)
		var y := size.y - 28 - h if tall else 270 + (size.y - 270 - h) / 2
		var room := size.x - 2 * 176.0
		var w := minf(room / 3 - 18, 330)
		for i in 3:
			var v: Variant = q.a[order[i]]
			var b := Btn.make(Rect2(size.x / 2 + (i - 1.5) * (w + 18) + 9, y, w, h), "", "", Color("2f5d8a") if q.draw != "model" and q.draw != "shape" else Color("e8dcc0"), pick.bind(i))
			b.picked = i == chosen
			b.set_meta("quiet", true)
			b.draw_more = func(k: Btn, c: Vector2): paint(k, c, v)
			add_child(b)
		var no := Btn.make(Rect2(40, size.y - 146, 118, 118), "", "?", Color("8a5a3a"), func(): answer(-1))
		no.size_px = 64
		no.set_meta("read", "I don't know yet")
		no.set_meta("quiet", true)
		add_child(no)
		if chosen >= 0:
			var go := Btn.make(Rect2(size.x - 158, size.y - 146, 118, 118), "next", "", Color("4e7f4b"), func(): answer(order[chosen]))
			go.set_meta("quiet", true)
			add_child(go)
	queue_redraw()

static func paint(k: Btn, c: Vector2, v: Variant) -> void:
	var s := k.size
	var kind: String = k.get_parent().q.get("draw", "") if k.get_parent() else ""
	match kind:
		"num":
			var words := str(int(v)) if v is float else str(v).replace("-", "\u2212")
			var px := int(minf(s.y * 0.62, 96))
			while px > 20 and Art.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > s.x - 34: px -= 1
			Art.text(k, words, c, px, Color.WHITE)
		"word": Stim.words(k, str(v), Rect2(c - Vector2(s.x / 2 - 18, s.y / 2 - 16), Vector2(s.x - 36, s.y - 32)), int(minf(s.y * 0.36, 58) if str(v).length() > 2 else minf(s.y * 0.6, 120)), Art.CREAM)
		"pic":
			Art.panel(k, Rect2(c - Vector2(s.x / 2 - 14, s.y / 2 - 12), Vector2(s.x - 28, s.y - 24)), Art.CREAM, 0, 0, false)
			Stim.pic(k, v, c, minf(s.x, s.y) - 44)
		"tool":
			var tx := Art.pic("tool_" + v)
			var z := tx.get_size() * minf((s.x - 40) / tx.get_width(), (s.y - 34) / tx.get_height())
			k.draw_texture_rect(tx, Rect2(c - z / 2, z), false)
		"shape": ShapeKit.draw(k, v.k, c - Vector2(0, s.y * 0.02), minf(s.x, s.y) * 0.38, 0.0, "", float(v.get("turn", 0)))
		"model": Stim.model(k, v, c, minf(s.y * 0.4, s.x * 0.38) if v.food == "circle" else minf(s.x * 0.24, s.y * 0.5))

func _process(d: float) -> void:
	t += d
	since += d
	walk = move_toward(walk, at, d * 1.4)
	for x in bits:
		x.v.y += 700 * d
		x.p += x.v * d
	bits = bits.filter(func(x): return x.p.y < size.y + 60)
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	# Stepping stones: one for each skill. The player walks on when a skill is done, however it went
	var n := codes.size()
	for i in n + 1:
		var p := Vector2(size.x - 62 - (n - i) * 74, 92)
		draw_colored_polygon(Art.snipped(p, 26, 11), Color("8d867b") if i < n else Color("e9b23b"))
		draw_colored_polygon(Art.snipped(p - Vector2(0, 4), 24, 11), Color("cfc5b0") if i < n else Color("f6d68a"))
	var hop := absf(sin(fposmod(walk, 1.0) * PI)) * 26
	Art.number(self, Save.face(), Vector2(size.x - 62 - (n - walk) * 74, 90 - hop), 62)
	match stage:
		"hello":
			Art.panel(self, Rect2(size.x / 2 - 440, 150, 880, size.y - 330), Art.CREAM)
			Art.text(self, "Show what you know", Vector2(size.x / 2, 206), 58, Color("7a3e5d"))
			var r := Rect2(size.x / 2 - 390, 256, 780, size.y - 456)
			Stim.words(self, "Some will be easy, and some will be new. Just do your best. If you don't know it yet, tap the question mark. That is fine too!", r, 38, Art.INK)
		"done":
			Art.panel(self, Rect2(size.x / 2 - 440, 150, 880, size.y - 330), Art.CREAM)
			Art.text(self, "Thank you!", Vector2(size.x / 2, 220), 66, Color("7a3e5d"))
			Art.number(self, Save.face(), Vector2(size.x / 2 - 120, size.y / 2 + 90), 150)
			Art.star(self, Vector2(size.x / 2 + 70, size.y / 2 + 20), 46)
			Art.text(self, "+%d" % STARS, Vector2(size.x / 2 + 170, size.y / 2 + 22), 66, Art.INK)
		"ask":
			var left := 258.0
			var right := size.x - 112 - n * 74
			var r := Rect2(left, 24, right - left, 90 if q.has("pic") else 226)
			Art.panel(self, r, Art.CREAM)
			Stim.words(self, str(q.q).replace("___", "____"), r.grow_individual(-24, -4 if q.has("pic") else -18, -24, -4 if q.has("pic") else -18), 44 if q.has("pic") else 74, Art.INK)
			if q.has("pic"):
				var b := stim_box()
				Art.panel(self, b, Art.CREAM)
				Stim.paint(self, q.pic, b.grow_individual(-34, -22, -34, -22))
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02, 8, x.c)
