extends Control
## Story books: the words light up as they are read, every word can be tapped, and each page asks one thing.
## Behind them is a shelf of little books that a child reads alone. Nothing is read out loud until the child has had a turn.
## They only use sounds that were taught (Phonics.gd). A tapped word is sounded out, letter by letter.
## The child in the story is Liam or Ezra, or for anybody else their own name and their own number.
const Act := preload("res://scripts/Act.gd")
const HubGd := preload("res://scripts/Hub.gd")
static var all: Array = []
static var times := {}       # when each word of a recording starts
static var star := ""        # liam, ezra or me
var main
var app
var t := 0.0
var state := "shelf"         # shelf, mine, read, ask, done, end. mine: the child is reading
var own := false             # which shelf
var sounding := -1           # the word that is being sounded out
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

## A book that was picked somewhere else, like at the fair.
static var wanted := -1

func _ready() -> void:
	list()
	var c := Save.call_of()
	if Save.pals(): star = "me"
	elif not star in ["liam", "ezra"] or c != "both": star = "ezra" if c == "ezra" else "liam"
	Sound.tune("farm")
	resized.connect(build)
	if wanted >= 0:
		own = false
		var b := wanted
		wanted = -1
		open_book(b)
		return
	build()
	Sound.say(["bk_shelf"])

## The shelf that is showing, as book numbers.
func shown() -> Array: return range(all.size()).filter(func(b): return all[b].has("own") == own)
func hi() -> String: return "bo_shelf" if own else "bk_shelf"
func mine() -> bool: return all[n].has("own")
func last() -> int: return all[n].pages.size() - 1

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
	sounding = -1
	state = "mine" if mine() else "read"
	wait = 0.5
	choices = page().get("answers", []).duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %d %d" % [n, i, stars(n)])
	choices = Kit.mix(r, choices)
	build()
	Sound.play("whoosh")
	if state == "mine": Sound.say(["bt_%d" % n, "bo_turn"] if i == 0 else [])
	else: Sound.say((["bt_%d" % n] if i == 0 else []) + says())

## The child has read the page. Now the voice reads it too, to compare.
func read_it() -> void:
	tapped = -1
	sounding = -1
	state = "read"
	wait = 0.5
	Save.earn(1)
	build()
	Sound.play("sparkle")
	Sound.say((["bo_check"] if i == 0 else []) + says())

func again() -> void:
	tapped = -1
	sounding = -1
	if state == "mine": return Sound.say(["bo_turn"])
	Sound.say(says() + (["bq_%d_%d" % [n, i]] if state == "ask" else []))

func ask() -> void:
	if not page().has("ask"):
		state = "done"
		return build()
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
	if i < last(): turn(i + 1)
	else: finish()

func finish() -> void:
	state = "end"
	var got := 3 if misses == 0 else 2 if misses < 4 else 1
	if stars(n) == 0: Save.earn(5)
	Save.cfg.set_value("books", str(n), maxi(got, stars(n)))
	Save.write()
	Save.path_break("book")
	Sound.play("win")
	Sound.say(["bo_end" if mine() else "bk_end"])
	for k in 5: burst(Vector2(size.x * (k + 0.5) / 5, 200))
	build()

func burst(p: Vector2) -> void:
	if Art.calm(): return
	for k in 18: bits.append({p = p, v = Vector2.from_angle(randf() * TAU) * randf_range(90, 330) - Vector2(0, 240), c = Color(Art.SCRAPS[k % Art.SCRAPS.size()]), r = randf_range(5, 11)})

# ---------------------------------------------------------------- where things are
func pic_box() -> Rect2: return Rect2(40, 16, size.x - 80, size.y - 352)
func text_box() -> Rect2: return Rect2(40, size.y - 328, size.x - 80, 116)

func build() -> void:
	# The alphabet lays itself out, so turning the phone does not mix the letters again
	if state == "alpha" and get_children().any(func(c): return c.has_method("mix_up") and not c.is_queued_for_deletion()): return
	for c in get_children(): c.queue_free()
	stage = null
	match state:
		"shelf": build_shelf()
		"end": build_end()
		"alpha":
			var a: Control = load("res://scripts/AlphaBook.gd").new()
			a.shut = func():
				state = "shelf"
				Sound.say([hi()])
				build.call_deferred()
			a.set_anchors_preset(PRESET_FULL_RECT)
			add_child(a)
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
	# Two shelves to choose from
	for k in 2:
		var tab := Btn.make(Rect2(size.x / 2 - 336 + k * 342, size.y - 104, 330, 88), "", ["Stories", "I can read"][k], Color("7a3e5d") if own == (k == 1) else Color("8d867b"), func():
			own = k == 1
			Sound.say([hi()])
			build.call_deferred())
		tab.size_px = 38
		tab.picked = own == (k == 1)
		add_child(tab)
	if own: return build_own()
	# Two rows: the alphabet and the first stories, and then the rest with one for every time of year
	var list := shown()
	var w := minf(214, (size.x - 60) / 6 - 14)
	var place := func(k: int) -> Rect2: return Rect2(size.x / 2 + (k % 6 - (6 if k < 6 else list.size() - 5) / 2.0) * (w + 14) + 7, own_rows()[k / 6], w, 208)
	# The first one is Liam's idea: an alphabet to put in order
	var abc := Btn.make(place.call(0), "", "", Color("d9772e"), func():
		state = "alpha"
		build.call_deferred())
	abc.set_meta("read", "Mixed-Up Alphabet")
	abc.draw_more = func(q: Btn, c: Vector2):
		Art.panel(q, Rect2(14, 12, w - 28, 96), Art.CREAM)
		for k in 3: Art.text(q, ["B", "A", "C"][k], Vector2(c.x + (k - 1) * w * 0.2 - 22, 50 + absf(k - 1) * 12 + (0.0 if Art.calm() else sin(t * 2.4 + k) * 4)), 48, Color(["c4472d", "2f5d8a", "4e7f4b"][k]))
		Act.pin(q, "e_jack", Vector2(w - 44, 78), 58)
		label(q, "Mixed-Up Alphabet", int(Save.cfg.get_value("books", "alpha_stars", 0)))
	add_child(abc)
	for k in list.size():
		var b: int = list[k]
		var book: Dictionary = all[b]
		var btn := Btn.make(place.call(k + 1), "", "", Color(book.tint), open_book.bind(b))
		btn.set_meta("read", book.name)
		btn.draw_more = func(q: Btn, c: Vector2):
			Art.panel(q, Rect2(14, 12, w - 28, 96), Art.CREAM)
			Act.pin(q, art(book.cover), Vector2(c.x, 60), 86, 0.0 if Art.calm() else sin(t * 2 + b) * 0.05)
			label(q, book.name, stars(b))
		add_child(btn)

func label(q: Btn, name: String, won: int) -> void:
	var two: Array = Act.halve(name)
	for j in 2: Art.text(q, two[j], Vector2(q.size.x / 2, 124 + j * 28), fit(two[j], q.size.x - 18, 27), Art.CREAM)
	for j in 3: Art.star(q, Vector2(q.size.x / 2 + (j - 1) * 34, 184), 13, j < won)

## The little books, in the order of their sounds. Jack sits on the one that fits this child best.
func own_rows() -> Array: return [size.y / 2 - 222, size.y / 2 + 22]
func build_own() -> void:
	var list := shown()
	var best := Phonics.book()
	var w := minf(196, (size.x - 60) / 7 - 12)
	for k in list.size():
		var b: int = list[k]
		var book: Dictionary = all[b]
		var row := k / 7
		var in_row := 7 if row == 0 else list.size() - 7
		var btn := Btn.make(Rect2(size.x / 2 + (k % 7 - in_row / 2.0) * (w + 12) + 6, own_rows()[row], w, 208), "", "", Color(book.tint), open_book.bind(b))
		btn.set_meta("read", book.name)
		btn.draw_more = func(q: Btn, c: Vector2):
			Art.panel(q, Rect2(14, 12, w - 28, 96), Art.CREAM)
			Act.pin(q, art(book.cover), Vector2(c.x, 60), 86, 0.0 if Art.calm() else sin(t * 2 + b) * 0.05)
			var two: Array = Act.halve(book.name)
			for j in 2: Art.text(q, two[j], Vector2(c.x, 124 + j * 28), fit(two[j], w - 18, 27), Art.CREAM)
			for j in 3: Art.star(q, Vector2(c.x + (j - 1) * 34, 184), 13, j < stars(b))
			if b == best: Act.pin(q, "e_jack", Vector2(w - 22, 14 - (0.0 if Art.calm() else absf(sin(t * 3)) * 10)), 74)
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
		Sound.say([hi()])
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
		var b := Btn.make(Rect2(size.x / 2 - 170, size.y - 140, 340, 122), "next", "Next" if i < last() else "The end", Color("4e7f4b"), go_on)
		b.size_px = 48
		add_child(b)
	elif state == "mine":
		var b := Btn.make(Rect2(size.x / 2 - 210, size.y - 140, 420, 122), "check", "I read it!", Color("4e7f4b"), read_it)
		b.size_px = 48
		add_child(b)
	elif state == "read":
		var b := Btn.make(Rect2(size.x - 48 - 200, size.y - 136, 200, 112), "next", "", Color("8d867b"), ask)
		add_child(b)

func build_end() -> void:
	var a := Btn.make(Rect2(size.x / 2 - 400, size.y - 136, 390, 112), "again", "Read it again", Color("2f5d8a"), func(): open_book(n))
	var b := Btn.make(Rect2(size.x / 2 + 10, size.y - 136, 390, 112), "", "Books", Color("4e7f4b"), func():
		state = "shelf"
		Sound.say([hi()])
		build.call_deferred())
	for x in [a, b]:
		x.size_px = 42
		add_child(x)

static func fit(s: String, w: float, sz: int) -> int:
	while sz > 14 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

## Every word in its place, on one line or two, as big as fits.
func face() -> Font: return Art.read if mine() else Art.font
func lay_words() -> void:
	words.clear()
	var text: String = page().text
	var list: Array = []
	if text.begins_with("{k} "):
		list.append(who())
		text = text.substr(4)
	list.append_array(Array(text.split(" ")))
	var r := text_box().grow_individual(-26, -8, -26, -8)
	# Words to sound out have marks under them, so they need more air
	var high := 1.42 if mine() else 1.2
	for px in range(66 if mine() else 60, 21, -2):
		var gap := px * (0.5 if mine() else 0.32)
		var wide: Array = list.map(func(w): return face().get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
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
		if lines.size() * px * high > r.size.y + px * 0.2 or wide.max() > r.size.x: continue
		for l in lines.size():
			var total: float = lines[l].reduce(func(s, k): return s + wide[k] + gap, -gap)
			var at := r.get_center().x - total / 2
			for k in lines[l]:
				words.append({s = list[k], px = px, at = Rect2(at, r.get_center().y + (l - lines.size() / 2.0) * px * high, wide[k], px * high)})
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

## Where one sound of a word sits: how far in, and how wide.
func piece(k: int, j: int) -> Vector2:
	var cut: Array = page().cuts[k]
	var before := "".join(cut.slice(0, j).map(func(p): return p[0]))
	var from := face().get_string_size(words[k].s.left(before.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, words[k].px).x
	return Vector2(from, face().get_string_size(words[k].s.left(before.length() + cut[j][0].length()), HORIZONTAL_ALIGNMENT_LEFT, -1, words[k].px).x - from)

## Sound by sound, and then the whole word. Little words that do not play fair are just said.
var step := -1               # which sound is being said
var heard := ""
var heard_at := 0.0
var told := false
func sound_out(k: int) -> void:
	sounding = k
	step = -1
	heard = ""
	var word := "wd_" + Reader.slug(words[k].s)
	var cut: Array = page().cuts[k]
	if cut.is_empty():
		Sound.say(([] if told else ["bo_heart"]) + [word])
		told = true
	else: Sound.say(cut.filter(func(p): return p[1] != "").map(func(p): return "sd_" + p[1]) + [word])

func follow() -> void:
	if sounding < 0: return
	if not Sound.voice.playing and Sound.quiet():
		sounding = -1
		return
	var pos := Sound.voice.get_playback_position()
	if Sound.now.begins_with("sd_") and (Sound.now != heard or pos < heard_at - 0.05):
		var cut: Array = page().cuts[sounding]
		step += 1
		while step < cut.size() - 1 and cut[step][1] == "": step += 1
	elif Sound.now.begins_with("wd_"): step = 99
	heard = Sound.now
	heard_at = pos

func say_word(k: int) -> void:
	if state == "mine": return sound_out(k)
	if state == "read": wait = 1.2
	tapped = k
	if k == 0 and "{k}" in page().text:
		Sound.say(["wd_" + star] if star != "me" else ["name_cheer"] if Save.call_of() == "name" else ["wd_friend"])
	else: Sound.say(["wd_" + Reader.slug(words[k].s)])

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or state in ["shelf", "end", "alpha"]: return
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
	follow()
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

## On top of the water, which the other pictures of the sea are not: sky, sun, clouds, three paper waves and a bit of beach.
func sea(q: Control) -> void:
	var s := q.size
	var g := ground()
	var k := scale_of()
	q.draw_rect(Rect2(Vector2.ZERO, s), Color("bfe0e2"))
	if not page().world.ends_with("night"): q.draw_colored_polygon(Art.snipped(Vector2(s.x * 0.16, 74 * k), 40 * k, 14), Color("e9b23b"))
	for c in [[0.3, 60, 1.0], [0.62, 44, 0.8], [0.88, 86, 1.1]]:
		for b in [[-46, 8, 26], [0, -6, 38], [48, 8, 28]]: q.draw_colored_polygon(Art.snipped(Vector2(s.x * c[0], c[1] * k) + Vector2(b[0], b[1]) * c[2] * k, b[2] * c[2] * k, 10), Color("fbf3e0"))
	for w in 3:
		var top := g + (-86 + w * 40) * k
		var pts := PackedVector2Array([Vector2(s.x, s.y), Vector2(0, s.y)])
		var way := 0.0 if Art.calm() else sin(t * 0.9 + w * 2) * 10 * k
		for x in 41: pts.append(Vector2(s.x * x / 40.0, top + absf(sin(x * 0.55 + w * 1.1 + way * 0.02)) * -13 * k + way * 0.3))
		var under := PackedVector2Array()
		for v in pts: under.append(v - Vector2(0, 5 * k) if v.y < s.y else v)
		q.draw_colored_polygon(under, Color(0.13, 0.09, 0.12, 0.13))
		q.draw_colored_polygon(pts, Color(["8fc4cb", "57979f", "2f7d86"][w]))
	if n >= 0 and page().art.any(func(a): return a[0] == "coat" or a[0] == "soap"):
		var shore := PackedVector2Array([Vector2(s.x, s.y), Vector2(s.x * 0.42, s.y)])
		for x in 13: shore.append(Vector2(s.x * lerpf(0.42, 1.0, x / 12.0), g + lerpf(34, -14, minf(1, x / 4.0)) * k + sin(x * 1.7) * 2 * k))
		q.draw_colored_polygon(shore, Color("ead3a0"))

func scene(q: Control) -> void:
	var p := page()
	var k := scale_of()
	var world: String = p.world.split(" ")[0]
	if world == "sea": sea(q)
	else: Art.scenery(q, q.size, 300 + n * 420 + i * 160, world, ground(), "space" if p.world.ends_with("night") else "")
	if p.world.ends_with("night"): q.draw_rect(Rect2(Vector2.ZERO, q.size), Color(0.07, 0.09, 0.27, 0.62 if world == "sea" else 0.42))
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
	for j in all[n].pages.size(): q.draw_circle(Vector2(q.size.x / 2 + (j - last() / 2.0) * 30, 22), 9 if j != i else 12, Color("e9b23b") if j <= i else Color(1, 1, 1, 0.6), true, -1, true)

func _draw() -> void:
	match state:
		"alpha": pass
		"shelf":
			Art.scenery(self, size, 500, "candy", size.y - 60)
			Art.text(self, "I Can Read" if own else "Story Books", Vector2(size.x / 2 if star == "me" else size.x * 0.42, 68), 62, Art.INK, 20)
			var rows: Array = own_rows().map(func(v): return v + 212) if own else [size.y / 2 + 166]
			for x in [60.0, size.x - 86]: draw_rect(Rect2(x, rows[0] + 20, 26, size.y - rows[0]), Color("7a4e2c"))
			for y in rows:
				var thick := 18 if own else 26
				draw_rect(Rect2(20, y, size.x - 40, thick), Color("a8713f"))
				draw_rect(Rect2(20, y, size.x - 40, 7), Color("c99a55"))
				draw_rect(Rect2(20, y + thick, size.x - 40, 10), Color(0.13, 0.09, 0.12, 0.25))
		"end":
			Art.scenery(self, size, 800, "ocean" if "sea" in all[n].pages[-1].world else all[n].pages[-1].world.split(" ")[0], size.y - 170)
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
				if mine():
					draw_mine(k, on)
					continue
				if k == on: draw_rect(w.at.grow_individual(8, 0, 8, 0), Color("f3c64f"))
				Art.text(self, w.s, w.at.get_center(), w.px, Art.INK)
			if state in ["ask", "done"] and page().has("ask"): Art.text(self, page().ask, Vector2(size.x / 2, size.y - 180), fit(page().ask, size.x - 100, 40), Art.CREAM)
	for b in bits: Art._scrap(self, b.p, b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

## A word to read alone. A dot sits under every letter that makes a sound, a line under letters that work as a team,
## and a heart under a word that has to be known by sight.
func draw_mine(k: int, on: int) -> void:
	var w: Dictionary = words[k]
	var cut: Array = page().cuts[k]
	var lit := k == on or (k == sounding and (step == 99 or cut.is_empty()))
	if lit: draw_rect(w.at.grow_individual(8, 0, 8, 0), Color("f3c64f"))
	elif k == sounding and step >= 0 and step < cut.size():
		var p := piece(k, step)
		draw_rect(Rect2(w.at.position.x + p.x - 2, w.at.position.y, p.y + 4, w.at.size.y), Color("f3c64f"))
	var base: float = w.at.position.y + w.px * 0.98
	draw_string(Art.read, Vector2(w.at.position.x, base), w.s, HORIZONTAL_ALIGNMENT_LEFT, -1, w.px, Art.INK)
	var y: float = w.at.position.y + w.px * 1.3
	if cut.is_empty():
		Geo.cut(self, Geo.shape("heart", Vector2(w.at.get_center().x, y - 1), Vector2(17, 16)), Color("c4472d"))
		return
	for j in cut.size():
		var p := piece(k, j)
		var x: float = w.at.position.x + p.x + p.y / 2
		if cut[j][1] == "": draw_arc(Vector2(x, y), 4.5, 0, TAU, 14, Color("a89c84"), 2, true)
		elif cut[j][0].length() > 1: draw_line(Vector2(x - p.y / 2 + 4, y), Vector2(x + p.y / 2 - 4, y), Color("2f5d8a"), 6, true)
		else: draw_circle(Vector2(x, y), 5.5, Color("2f5d8a"), true, -1, true)
