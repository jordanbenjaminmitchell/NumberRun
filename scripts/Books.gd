extends Control
## Story books: the words light up as they are read, every word can be tapped, and each page asks one thing.
## The child in the story is Liam or Ezra, or for anybody else their own name and their own number.
const Act := preload("res://scripts/Act.gd")
const HubGd := preload("res://scripts/Hub.gd")
static var all: Array = []
static var times := {}       # when each word of a recording starts
static var star := ""        # liam, ezra or me
var main
var app
var t := 0.0
var state := "shelf"         # shelf, read, ask, done, end
var n := 0                   # which book
var i := 0                   # which page
var misses := 0
var tried: Array = []
var choices: Array = []
var words: Array = []        # {s, at, px, say}
var tapped := -1
var stage: Control
var bumps := {}              # pictures that were tapped
var wait := 0.0
var bits: Array = []
var pics := {}

static func list() -> Array:
	if all.is_empty():
		all = JSON.parse_string(FileAccess.get_file_as_string("res://data/books.json"))
		if FileAccess.file_exists("res://data/book_times.json"): times = JSON.parse_string(FileAccess.get_file_as_string("res://data/book_times.json"))
	return all

static func art(name: String) -> String: return name.substr(1) if name.begins_with("@") else "e_" + name

static func stars(b: int) -> int: return Save.cfg.get_value("books", str(b), 0)

func _ready() -> void:
	list()
	var c := Save.call_of()
	if Save.pals(): star = "me"
	elif not star in ["liam", "ezra"] or c != "both": star = "ezra" if c == "ezra" else "liam"
	Sound.tune("farm")
	resized.connect(build)
	build()
	Sound.say(["bk_shelf"])

func who() -> String:
	if star != "me": return star.capitalize()
	var own := str(Save.people.get_value(str(Save.who), "name", "")).strip_edges()
	return own if own != "" else "My friend"

func page() -> Dictionary: return all[n].pages[i]

## The recordings for this page, with the child's name in front when it is a recording of its own.
func says() -> Array:
	var id := "bk_%d_%d" % [n, i]
	if not "{k}" in page().text: return [id]
	if star != "me": return [id + "_" + star]
	return ["name_first", id + "_rest"] if Save.call_of() == "name" else [id + "_friend"]

# ---------------------------------------------------------------- moving through a book
func open_book(b: int) -> void:
	n = b
	misses = 0
	turn(0)

func turn(to: int) -> void:
	i = to
	tried = []
	tapped = -1
	bumps = {}
	state = "read"
	wait = 0.5
	choices = page().answers.duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %d %d" % [n, i, stars(n)])
	choices = Kit.mix(r, choices)
	build()
	Sound.play("whoosh")
	Sound.say((["bt_%d" % n] if i == 0 else []) + says())

func again() -> void:
	tapped = -1
	Sound.say(says() + (["bq_%d_%d" % [n, i]] if state == "ask" else []))

func ask() -> void:
	state = "ask"
	build()
	Sound.say(["bq_%d_%d" % [n, i]])

func voice_of(a: String) -> String:
	return "wd_" + a if page().pics else "ba_" + Reader.slug(a)

func choose(k: int) -> void:
	if state != "ask" or tried.has(k): return
	var a: String = choices[k]
	var ok: bool = a == page().answers[0]
	if tried.is_empty(): Save.note_std([page().std], ok)
	if not ok:
		tried.append(k)
		misses += 1
		Sound.play("bump")
		Sound.say([voice_of(a), "bk_look"])
		build.call_deferred()
		return
	state = "done"
	Save.earn(1)
	Sound.play("plus")
	Sound.say(["yes%d" % (i % 3), voice_of(a)])
	burst(Vector2(size.x / 2, size.y - 160))
	build.call_deferred()

func go_on() -> void:
	if i < 7: turn(i + 1)
	else: finish()

func finish() -> void:
	state = "end"
	var got := 3 if misses == 0 else 2 if misses < 4 else 1
	if stars(n) == 0: Save.earn(5)
	Save.cfg.set_value("books", str(n), maxi(got, stars(n)))
	Save.write()
	Save.path_break("book")
	Sound.play("win")
	Sound.say(["bk_end"])
	for k in 5: burst(Vector2(size.x * (k + 0.5) / 5, 200))
	build()

func burst(p: Vector2) -> void:
	if Art.calm(): return
	for k in 18: bits.append({p = p, v = Vector2.from_angle(randf() * TAU) * randf_range(90, 330) - Vector2(0, 240), c = Color(Art.SCRAPS[k % Art.SCRAPS.size()]), r = randf_range(5, 11)})

# ---------------------------------------------------------------- where things are
func pic_box() -> Rect2: return Rect2(40, 16, size.x - 80, size.y - 352)
func text_box() -> Rect2: return Rect2(40, size.y - 328, size.x - 80, 116)

func build() -> void:
	for c in get_children(): c.queue_free()
	stage = null
	match state:
		"shelf": build_shelf()
		"end": build_end()
		_: build_page()
	queue_redraw()

func build_shelf() -> void:
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	if star != "me":
		for k in 2:
			var kid: String = ["liam", "ezra"][k]
			var b := Btn.make(Rect2(size.x - 48 - 2 * 216 + k * 222, 20, 210, 96), "", "", Color(["2f5d8a", "c4472d"][k]) if star == kid else Color("8d867b"), func():
				star = kid
				Sound.say(["ui_" + kid])
				build.call_deferred())
			b.picked = star == kid
			b.set_meta("read", kid.capitalize())
			b.draw_more = func(q: Btn, c: Vector2):
				kid_pic(q, kid, Vector2(50, c.y), 84)
				Art.text(q, kid.capitalize(), Vector2(134, c.y), 36, Art.CREAM)
			add_child(b)
	var w := minf(200, (size.x - 60) / 6 - 14)
	for b in all.size():
		var book: Dictionary = all[b]
		var btn := Btn.make(Rect2(size.x / 2 + (b - 3) * (w + 14) + 7, size.y / 2 - 150, w, 330), "", "", Color(book.tint), open_book.bind(b))
		btn.set_meta("read", book.name)
		btn.draw_more = func(q: Btn, c: Vector2):
			Art.panel(q, Rect2(16, 18, w - 32, 152), Art.CREAM)
			Act.pin(q, art(book.cover), Vector2(c.x, 94), 120, 0.0 if Art.calm() else sin(t * 2 + b) * 0.05)
			var two: Array = Act.halve(book.name)
			for k in 2: Art.text(q, two[k], Vector2(c.x, 202 + k * 36), fit(two[k], w - 22, 34), Art.CREAM)
			for k in 3: Art.star(q, Vector2(c.x + (k - 1) * 40, 284), 17, k < stars(b))
		add_child(btn)

func build_page() -> void:
	stage = Control.new()
	stage.position = pic_box().position + Vector2(10, 10)
	stage.size = pic_box().size - Vector2(20, 20)
	stage.clip_contents = true
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.draw.connect(scene.bind(stage))
	add_child(stage)
	add_child(Btn.make(Rect2(60, 34, 88, 88), "back", "", Color("2a7f7a"), func():
		state = "shelf"
		Sound.say(["bk_shelf"])
		build.call_deferred()))
	add_child(Btn.make(Rect2(size.x - 148, 34, 88, 88), "voice", "", Color("7a3e5d"), again))
	lay_words()
	if state == "ask":
		var w := minf(400, (size.x - 80) / 3 - 14)
		if page().pics: w = minf(240, w)
		for k in 3:
			var a: String = choices[k]
			var b := Btn.make(Rect2(size.x / 2 + (k - 1.5) * (w + 14) + 7, size.y - 146, w, 132), "", "", (Color("cbbfa6") if tried.has(k) else Art.CREAM) if page().pics else (Color("8d867b") if tried.has(k) else Color("2f5d8a")), choose.bind(k))
			b.set_meta("read", a)
			b.draw_more = func(q: Btn, c: Vector2):
				if page().pics:
					Act.pin(q, art(all[n].skin.get(a, a)), c, 104)
					return
				var two: Array = Act.halve(a) if Art.font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > w - 40 else [a]
				for j in two.size(): Art.text(q, two[j], c + Vector2(0, (j - (two.size() - 1) / 2.0) * 42), fit(two[j], w - 30, 36), Art.CREAM)
			add_child(b)
	elif state == "done":
		var b := Btn.make(Rect2(size.x / 2 - 170, size.y - 140, 340, 122), "next", "Next" if i < 7 else "The end", Color("4e7f4b"), go_on)
		b.size_px = 48
		add_child(b)
	elif state == "read":
		var b := Btn.make(Rect2(size.x - 48 - 200, size.y - 136, 200, 112), "next", "", Color("8d867b"), ask)
		add_child(b)

func build_end() -> void:
	var a := Btn.make(Rect2(size.x / 2 - 400, size.y - 136, 390, 112), "again", "Read it again", Color("2f5d8a"), func(): open_book(n))
	var b := Btn.make(Rect2(size.x / 2 + 10, size.y - 136, 390, 112), "", "Books", Color("4e7f4b"), func():
		state = "shelf"
		Sound.say(["bk_shelf"])
		build.call_deferred())
	for x in [a, b]:
		x.size_px = 42
		add_child(x)

static func fit(s: String, w: float, sz: int) -> int:
	while sz > 14 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

## Every word in its place, on one line or two, as big as fits.
func lay_words() -> void:
	words.clear()
	var text: String = page().text
	var list: Array = []
	if text.begins_with("{k} "):
		list.append(who())
		text = text.substr(4)
	list.append_array(Array(text.split(" ")))
	var r := text_box().grow_individual(-26, -8, -26, -8)
	for px in range(60, 21, -2):
		var gap := px * 0.32
		var wide: Array = list.map(func(w): return Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		# Breaks into lines
		var lines: Array = [[]]
		var x := 0.0
		for k in list.size():
			if x + wide[k] > r.size.x and x > 0:
				lines.append([])
				x = 0
			lines[-1].append(k)
			x += wide[k] + gap
		if lines.size() == 2:
			# Two lines of about the same length look better than one word alone
			var best: float = r.size.x
			for cut in range(1, list.size()):
				var a: float = wide.slice(0, cut).reduce(func(s, w): return s + w + gap, -gap)
				var b: float = wide.slice(cut).reduce(func(s, w): return s + w + gap, -gap)
				if maxf(a, b) < best:
					best = maxf(a, b)
					lines = [range(cut), range(cut, list.size())]
		if lines.size() * px * 1.2 > r.size.y + px * 0.2 or wide.max() > r.size.x: continue
		for l in lines.size():
			var total: float = lines[l].reduce(func(s, k): return s + wide[k] + gap, -gap)
			var at := r.get_center().x - total / 2
			for k in lines[l]:
				words.append({s = list[k], px = px, at = Rect2(at, r.get_center().y + (l - lines.size() / 2.0) * px * 1.2, wide[k], px * 1.2)})
				at += wide[k] + gap
		return

## Which word the voice is at.
func reading() -> int:
	if tapped >= 0:
		if Sound.voice.playing: return tapped
		tapped = -1
	if not Sound.voice.playing or Sound.voice.stream == null: return -1
	var mine := says()
	var at := mine.find(Sound.now)
	if at < 0: return -1
	if Sound.now == "name_first": return 0
	var from := 1 if mine.size() == 2 else 0
	var pos := Sound.voice.get_playback_position()
	var starts: Array = times.get(Sound.now, [])
	if starts.size() == words.size() - from:
		var k := 0
		while k + 1 < starts.size() and pos >= starts[k + 1] - 0.04: k += 1
		return from + k
	var all_len := 0.0
	for k in range(from, words.size()): all_len += words[k].s.length() + 1.6
	var part := pos / maxf(0.1, Sound.voice.stream.get_length())
	var run := 0.0
	for k in range(from, words.size()):
		run += (words[k].s.length() + 1.6) / all_len
		if part <= run: return k
	return words.size() - 1

func say_word(k: int) -> void:
	if state == "read": wait = 1.2
	tapped = k
	if k == 0 and "{k}" in page().text:
		Sound.say(["wd_" + star] if star != "me" else ["name_cheer"] if Save.call_of() == "name" else ["wd_friend"])
	else: Sound.say(["wd_" + Reader.slug(words[k].s)])

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or state in ["shelf", "end"]: return
	for k in words.size(): if words[k].at.grow_individual(8, 6, 8, 6).has_point(e.position):
		say_word(k)
		return
	if not pic_box().has_point(e.position): return
	var list: Array = page().art
	for k in range(list.size() - 1, -1, -1):
		var p := spot(list[k]) + stage.position
		var h: float = list[k][3] * scale_of()
		if e.position.distance_to(p - Vector2(0, h / 2)) < maxf(h * 0.6, 50):
			bumps[k] = 1.0
			Sound.play("boing", 1.2)
			return

func _process(d: float) -> void:
	t += d
	for k in bumps.keys():
		bumps[k] -= d * 1.6
		if bumps[k] <= 0: bumps.erase(k)
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.p.y < size.y + 40)
	wait = maxf(0, wait - d)
	# The question comes when the page has been read
	if state == "read" and wait == 0 and Sound.quiet(): ask()
	if stage: stage.queue_redraw()
	for c in get_children(): if c is Btn and state in ["shelf"]: c.queue_redraw()
	queue_redraw()

# ---------------------------------------------------------------- pictures
func scale_of() -> float: return stage.size.y / 350.0
func ground() -> float: return stage.size.y - 40 * scale_of()
func spot(a: Array) -> Vector2: return Vector2(stage.size.x * a[1], ground() - a[2] * scale_of())

func kid_pic(q: CanvasItem, kid: String, at: Vector2, h: float) -> void:
	if not pics.has(kid): pics[kid] = load(HubGd.KID_PICS[kid])
	var tx: Texture2D = pics[kid]
	var s := tx.get_size() * (h / tx.get_height())
	q.draw_texture_rect(tx, Rect2(at - s / 2, s), false)

## The child in the story, with both feet on the ground.
func child(q: CanvasItem, foot: Vector2, h: float, jump := 0.0) -> void:
	Art.shadow(q, foot + Vector2(0, 3), h * 0.6)
	if star == "me": Art.runner(q, "num", Save.face(), foot - Vector2(0, jump), h, t * 3, jump > 4, state in ["done", "end"])
	else: kid_pic(q, star, foot - Vector2(0, h * 0.62 * 1.18 - h * 0.13 + jump), h * 1.5)

func scene(q: Control) -> void:
	var p := page()
	var k := scale_of()
	Art.scenery(q, q.size, 300 + n * 420 + i * 160, p.world, ground())
	var calm := Art.calm()
	if p.kid >= 0: child(q, Vector2(q.size.x * p.kid, ground()), 170 * k, absf(sin(t * 6)) * 22 * k if state == "done" and not calm else 0.0)
	for j in p.art.size():
		var a: Array = p.art[j]
		var at := spot(a)
		var tilt := 0.0
		var u: float = t + j * 1.7
		if not calm: match a[4]:
			"sway": tilt = sin(u * 2) * 0.06
			"hop": at.y -= absf(sin(u * 3.2)) * 16 * k
			"fly": at += Vector2(sin(u * 1.3) * 16, cos(u * 2.1) * 12) * k
			"spin": tilt = sin(u * 0.9) * 0.4
			"shake": tilt = sin(u * 22) * 0.05 * maxf(0, sin(u * 2.2))
		var b: float = bumps.get(j, 0.0)
		at.y -= sin(b * PI) * 46 * k
		tilt += sin(b * 14) * 0.2 * b
		if a[2] < 6: Art.shadow(q, Vector2(q.size.x * a[1], ground() + 3), a[3] * 0.7 * k)
		var name: String = a[0]
		Act.stand(q, art(name), at, a[3] * k, tilt)
	# How far along the book is
	for j in 8: q.draw_circle(Vector2(q.size.x / 2 + (j - 3.5) * 30, 22), 9 if j != i else 12, Color("e9b23b") if j <= i else Color(1, 1, 1, 0.6), true, -1, true)

func _draw() -> void:
	match state:
		"shelf":
			Art.scenery(self, size, 500, "candy", size.y - 60)
			Art.text(self, "Story Books", Vector2(size.x / 2 if star == "me" else size.x * 0.42, 68), 62, Art.INK, 20)
			var y := size.y / 2 + 186
			draw_rect(Rect2(20, y, size.x - 40, 26), Color("a8713f"))
			draw_rect(Rect2(20, y, size.x - 40, 8), Color("c99a55"))
			draw_rect(Rect2(20, y + 26, size.x - 40, 10), Color(0.13, 0.09, 0.12, 0.25))
			for x in [60.0, size.x - 86]: draw_rect(Rect2(x, y + 26, 26, size.y - y), Color("7a4e2c"))
		"end":
			Art.scenery(self, size, 800, all[n].pages[7].world, size.y - 170)
			Art.text(self, "The End", Vector2(size.x / 2, 90), 90, Art.INK, 26)
			for k in 3: Art.star(self, Vector2(size.x / 2 + (k - 1) * 110, 200), 44, k < stars(n))
			var g := size.y - 170
			var hop := 0.0 if Art.calm() else absf(sin(t * 5)) * 40
			child(self, Vector2(size.x / 2 - 120, g), 200, hop)
			Act.stand(self, art(all[n].cover), Vector2(size.x / 2 + 130, g - (0.0 if Art.calm() else absf(sin(t * 5 + 1)) * 40)), 150)
		_:
			draw_rect(Rect2(Vector2.ZERO, size), Color("5b3f4a"))
			Art.panel(self, pic_box(), Art.CREAM)
			Art.panel(self, text_box(), Art.CREAM)
			var on := reading()
			for k in words.size():
				var w: Dictionary = words[k]
				if k == on: draw_rect(w.at.grow_individual(8, 0, 8, 0), Color("f3c64f"))
				Art.text(self, w.s, w.at.get_center(), w.px, Art.INK)
			if state != "read": Art.text(self, page().ask, Vector2(size.x / 2, size.y - 180), fit(page().ask, size.x - 100, 40), Art.CREAM)
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)
