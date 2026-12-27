extends Control
## The Mastery tab for grown-ups: the level of every skill, and behind each one the questions, the answers and the mix-ups.
var main
var who := 0
static var grade := 0
var leaf := 0
var code := ""              # the skill that is open
var how := false            # the page that says how it works
var note := ""
var cfg: ConfigFile
var ROWS := 5               # skills in a column: four on a flat phone
const HEADS := ["Grade K", "Grade 1", "Grade 2", "Reading K", "Reading 1, 2"]
const Grown := preload("res://scripts/Grown.gd")

func _ready() -> void:
	who = Save.who
	resized.connect(build)
	build()

## The back swipe closes the open skill first.
func dismiss() -> bool:
	if code == "" and not how: return false
	code = ""
	how = false
	build()
	return true

func card() -> Rect2: return Rect2(size.x / 2 - 408, 8, 978, size.y - 44)
func list() -> Array: return Grown.STANDARDS[grade].keys()
func later() -> void: build.call_deferred()
func add(r: Rect2, icon: String, words: String, c: String, px: int, act: Callable) -> Btn:
	var b := Btn.make(r, icon, words, Color(c), act)
	b.size_px = px
	add_child(b)
	return b

func build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if not who in Save.players(): who = Save.who
	cfg = Save.file_of(who)
	var kids := Save.players()
	for i in kids.size():
		var id: int = kids[i]
		var b := add(Rect2(size.x / 2 - 570, 8 + i * 104, 150, 92), "", "", "7a3e5d" if who == id else "8d867b", 27, func():
			who = id
			note = ""
			later())
		b.picked = who == id
		b.set_meta("read", Save.name_of(id))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.number(q, Save.face(id), Vector2(30, c.y + 20), 40)
			var s := Save.name_of(id)
			var sz := 27
			while sz > 12 and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 88: sz -= 1
			Art.text(q, s, Vector2(98, c.y), sz, Art.CREAM)
	var r := card()
	var foot := r.end.y - 84
	if how:
		add(Rect2(r.position.x + 20, foot, 150, 68), "back", "", "2a7f7a", 27, func():
			how = false
			later())
	elif code != "": build_skill(r, foot)
	else:
		for i in 5:
			var b := add(Rect2(r.position.x + 18 + i * 189, 20, 181, 60), "", HEADS[i], "7a3e5d" if grade == i else "8d867b", 25, func():
				grade = i
				leaf = 0
				note = ""
				later())
			b.picked = grade == i
		var all := list()
		ROWS = 5 if (foot - 178) / 5 > 66 else 4
		var pages := ceili(all.size() / float(ROWS * 2))
		leaf = clampi(leaf, 0, pages - 1)
		var h := (foot - 14 - 164) / ROWS
		for i in ROWS * 2:
			var k := leaf * ROWS * 2 + i
			if k >= all.size(): break
			var s: String = all[k]
			var b := add(Rect2(r.position.x + 18 + (i / ROWS) * 474, 164 + (i % ROWS) * h, 466, h - 8), "", "", "efe4cb", 22, func():
				code = s
				note = ""
				later())
			b.set_meta("read", Grown.STANDARDS[grade][s])
			b.draw_more = func(q: Btn, _c: Vector2): row(q, s)
		add(Rect2(r.position.x + 18, foot, 210, 68), "", "Start a check", "4e7f4b", 27, start.bind([]))
		add(Rect2(r.position.x + 236, foot, 178, 68), "", "Copy report", "2f5d8a", 25, copy.bind(false))
		add(Rect2(r.position.x + 422, foot, 160, 68), "", "Copy table", "2f5d8a", 25, copy.bind(true))
		add(Rect2(r.position.x + 590, foot, 176, 68), "", "How it works", "8a5a3a", 25, func():
			how = true
			later())
		if pages > 1:
			for d in 2:
				var b := add(Rect2(r.end.x - 194 + d * 92, foot, 84, 68), ["back", "next"][d], "", "2a7f7a", 25, func():
					leaf = posmod(leaf + [-1, 1][d], pages)
					later())
				b.set_meta("read", ["Back", "Next"][d])
	queue_redraw()

func copy(as_table: bool) -> void:
	DisplayServer.clipboard_set(Mastery.table(cfg, Save.name_of(who)) if as_table else Mastery.report(cfg, Save.name_of(who)))
	note = "Copied! Paste it into a spreadsheet." if as_table else "Copied! Paste it into a message."
	queue_redraw()

func start(codes: Array) -> void:
	Save.switch_to(who)
	main.open.call_deferred("check", {codes = codes})

static func pips(ci: CanvasItem, p: Vector2, lv: int) -> void:
	for i in 4: ci.draw_rect(Rect2(p + Vector2(i * 19, 0), Vector2(16, 14)), Color(Mastery.HUES[lv]) if i < lv else Color("cbbfa9"))

static func put(ci: CanvasItem, s: String, p: Vector2, sz: int, c: Color, wide := 0.0) -> void:
	while wide > 0 and sz > 13 and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > wide: sz -= 1
	ci.draw_string(Art.read, p + Vector2(0, sz * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func row(q: Btn, s: String) -> void:
	var lv := Mastery.level(cfg, s)
	var y := (q.size.y - 7) / 2
	pips(q, Vector2(14, y - 20), lv)
	var tag: String = Mastery.NAMES[lv]
	if Mastery.due(cfg, s): tag = "Ready to confirm" if lv == 3 else "Check again"
	elif lv == 0 and Mastery.ask(s) != "": tag = "You check this"
	put(q, tag, Vector2(14, y + 14), 16, Color(Mastery.HUES[lv]).darkened(0.25), 118)
	put(q, s, Vector2(142, y - 13), 18, Color("7a3e5d"))
	put(q, Grown.STANDARDS[grade][s], Vector2(142, y + 13), 23, Art.INK, 310)

# ---------------------------------------------------------------- one skill
func build_skill(r: Rect2, foot: float) -> void:
	add(Rect2(r.position.x + 20, foot, 110, 68), "back", "", "2a7f7a", 27, func():
		code = ""
		note = ""
		later())
	if Mastery.ask(code) == "":
		add(Rect2(r.position.x + 140, foot, 250, 68), "", "Check it now", "4e7f4b", 28, start.bind([code]))
		return
	for i in 3:
		add(Rect2(r.position.x + 140 + i * 226, foot, 216, 68), "", ["Not yet", "With some help", "On their own"][i], ["b5402a", "b55a1c", "4e7f4b"][i], 25, func():
			var c := Save.file_of(who)
			Mastery.keep(c, code, i + 1, [], "grown")
			if who == Save.who: Save.write()
			else: Save.keep_file(who, c)
			note = "Saved."
			later())

func _draw() -> void:
	var r := card()
	Art.panel(self, r, Art.CREAM)
	if how: return draw_how(r)
	if code != "": return draw_skill(r)
	var n := Mastery.tally(cfg, list())
	var x := r.position.x + 24
	for lv in [4, 3, 2, 1, 0]:
		draw_colored_polygon(Art.snipped(Vector2(x + 10, 110), 10, 12), Color(Mastery.HUES[lv]))
		put(self, "%s: %d" % [Mastery.NAMES[lv], n[lv]], Vector2(x + 28, 110), 22, Art.INK)
		x += 188
	var going: String = note
	if going == "":
		var last := ""
		for s in Mastery.codes():
			var h: Array = Mastery.card(cfg, s).h
			if not h.is_empty() and str(h[-1].date) > last: last = h[-1].date
		going = "Tap a skill to see every question and answer." if last != "" else "Nothing is checked yet. Start a check, and hand the phone to %s." % Save.name_of(who)
	put(self, going, Vector2(r.position.x + 24, 142), 20, Color("7a3e5d"), 930)

func draw_how(r: Rect2) -> void:
	Art.text(self, "How the Skill Check works", Vector2(r.get_center().x, 44), 36, Color("7a3e5d"))
	var L := ["Up to 5 new questions for each skill, read out loud. No hints, no clock, and no sign of right or wrong.",
		"Beginning: two misses before two right answers.", "Developing: two misses, after two or three right answers.", "Proficient: four right answers, with one miss at most.", "Mastered: Proficient again, a week or more later, with other questions.",
		"\"I don't know yet\" is always an answer. A child who only guesses gets to Proficient about 1 time in 22, and to Mastered about 1 time in 490.",
		"Some skills have to be heard or seen, like counting out loud, writing, or telling a story again. For those you get a prompt, and you say how it went.",
		"This is a home check with 5 questions a skill, not a school test. The last result counts, so a skill can also go down."]
	var y := 76.0
	var px := 23
	var side := func(i: int) -> float: return 126.0 if i in [1, 2, 3, 4] else 30.0
	var parts: Array = []
	var room := r.end.y - 96 - y
	var gap := 0.0
	while px > 15:
		parts = range(L.size()).map(func(i): return Stim.folded(L[i], Art.read, px, r.size.x - side.call(i) - 30))
		gap = (room - parts.reduce(func(n, p): return n + p.size(), 0) * px * 1.2) / L.size()
		if gap > 8: break
		px -= 1
	for i in L.size():
		var tall: float = parts[i].size() * px * 1.2 + gap
		if i in [1, 2, 3, 4]: pips(self, Vector2(r.position.x + 30, y + tall / 2 - 7), i)
		for k in parts[i].size(): put(self, parts[i][k], Vector2(r.position.x + side.call(i), y + tall / 2 + (k - (parts[i].size() - 1) / 2.0) * px * 1.2), px, Art.INK)
		y += tall

func draw_skill(r: Rect2) -> void:
	var lv := Mastery.level(cfg, code)
	var h: Array = Mastery.card(cfg, code).h
	put(self, code, Vector2(r.position.x + 28, 36), 24, Color("7a3e5d"))
	put(self, Grown.plain(code), Vector2(r.position.x + 28, 70), 34, Art.INK, 600)
	pips(self, Vector2(r.end.x - 260, 28), lv)
	put(self, Mastery.NAMES[lv], Vector2(r.end.x - 170, 35), 25, Color(Mastery.HUES[lv]).darkened(0.2))
	put(self, "In play: " + Mastery.play(cfg, code), Vector2(r.end.x - 260, 70), 20, Color("6b6257"))
	draw_line(Vector2(r.position.x + 24, 98), Vector2(r.end.x - 24, 98), Color("d8cbb0"), 3)
	var y := 120.0
	if Mastery.ask(code) != "":
		put(self, "This one has to be heard or seen, so you are the judge.", Vector2(r.position.x + 28, y), 22, Color("6b6257"))
		Stim.words(self, Mastery.ask(code), Rect2(r.position.x + 28, y + 20, r.size.x - 56, 110), 32, Art.INK)
		y += 156
		for i in mini(h.size(), 6):
			var x: Dictionary = h[h.size() - 1 - i]
			put(self, "%s: %s" % [x.date, ["", "Not yet", "With some help", "On their own"][int(x.lv)]], Vector2(r.position.x + 28, y + i * 30), 22, Art.INK)
		if note != "": put(self, note, Vector2(r.end.x - 130, y), 22, Color("4e7f4b"))
		return
	if h.is_empty():
		Art.text(self, "Not checked yet.", r.get_center() - Vector2(0, 20), 32, Art.INK)
		return
	put(self, "Checks:  " + ",   ".join(h.slice(-4).map(func(x): return "%s %s" % [x.date.substr(5).replace("-", "/"), Mastery.NAMES[int(x.lv)]])), Vector2(r.position.x + 28, y), 20, Color("6b6257"), r.size.x - 56)
	var items: Array = h[-1].items
	if Mastery.rushed(items): put(self, "Most answers came very fast. It may be good to check this again.", Vector2(r.position.x + 400, r.end.y - 50), 19, Color("b5402a"), 550)
	var top := y + 20
	var step := minf((r.end.y - 96 - top) / maxi(items.size(), 1), 96)
	for i in items.size():
		var q := Mastery.question(items[i][0])
		var p := Vector2(r.position.x + 28, top + i * step)
		draw_line(p, Vector2(r.end.x - 28, p.y), Color("e3d7bd"), 2)
		if q.is_empty(): continue
		var ok := int(items[i][2]) == 1
		var wide := 670.0
		if q.has("pic"):
			# The picture that belonged to it, very small
			var k := minf(230 / 1052.0, (step - 8) / 340.0)
			draw_set_transform(Vector2(r.end.x - 34 - 1052 * k, p.y + 4), 0, Vector2(k, k))
			Stim.paint(self, q.pic, Rect2(0, 0, 1052, 340))
			draw_set_transform(Vector2.ZERO)
		else: wide = 900
		draw_colored_polygon(Art.snipped(p + Vector2(12, step / 2), 12, 12), Color("4e7f4b" if ok else "c4472d"))
		put(self, q.q, p + Vector2(36, step / 2 - 13), 21, Art.INK, wide)
		var said := "I don't know yet" if int(items[i][1]) < 0 else Mastery.words(q.a[int(items[i][1])])
		var why: String = q.why[int(items[i][1]) - 1] if int(items[i][1]) > 0 else ""
		put(self, "Said: %s" % said + ("" if ok else ".   Right: %s" % Mastery.words(q.a[0])) + ("" if why == "" else ".   " + why.capitalize().left(1) + why.substr(1)), p + Vector2(36, step / 2 + 13), 19, Color("4e7f4b") if ok else Color("a83a24"), wide)
