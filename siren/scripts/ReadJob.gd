extends "res://siren/scripts/Job.gd"
## A word job at the end of a rescue: letters, words and short sentences. Everything on the screen can be tapped to hear it.
## A miss never ends the job: the voice reads what was tapped, and the child tries again.
const KINDS := ["sound", "house", "load", "spell", "ride", "read"]
const ABOUT := {sound = ["ambulance", "Letter Rescue"], house = ["mail_truck", "Word Mail"], load = ["dump_truck", "Load the Words"], spell = ["crane", "Build a Word"], ride = ["police_car", "Picture Match"], read = ["fire_truck", "Read and Find"]}
const TOP := 5
const PICK := "rr_pick"
const DONE := "rr_done"
const BLUE := Color("2f5d8a")
const CREAM := Color("fbf3e0")
const TINTS := {red = "c4472d", blue = "2f6f9f", yellow = "e9b23b", black = "2a2622", white = "ffffff", brown = "7a4e2c", green = "4e7f4b"}
## Words that sound the same can not be told apart by ear, so they never stand side by side.
const SAME := [["to", "too", "two"], ["by", "buy"], ["read", "red"], ["their", "there"], ["for", "four"], ["know", "no"], ["right", "write"], ["ate", "eight"], ["be", "bee"], ["our", "are"], ["a", "I"], ["its", "it"]]
const ALIKE := ["CKQSG", "GJ", "EIAY", "OU", "MN", "BDP", "FVTH"]      # letters that can stand for nearly the same sound

static var _data := {}
static var _last: Array = []        # words used a moment ago

# ---------------------------------------------------------------- the words
static func data() -> Dictionary:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://siren/data/words.json"))
	return _data

static func key(w: String) -> String:
	return w.to_lower().replace("'", "")

## All 250 words: five steps of common words, then the ones with a picture.
static func every() -> Array:
	var out: Array = []
	for s in data().steps: out += s
	return out + data().nouns.keys()

static func times_read(w: String) -> int:
	return Save.cfg.get_value("words", key(w), 0)

## A word counts as learned after it was right the first time, twice.
static func knows(w: String) -> bool:
	return times_read(w) >= 2

static func learned() -> int:
	return every().filter(knows).size()

static func sure(w: String) -> void:
	if w in every(): Save.cfg.set_value("words", key(w), mini(9, times_read(w) + 1))

static func picture(w: String) -> Texture2D:
	return Fam.pic("res://%s.png" % data().nouns.get(w, data().more.get(w, "")))

static func level() -> int:
	return clampi(Save.cfg.get_value("read", "level", 0), 0, TOP)

static func shift(by: int) -> void:
	Save.cfg.set_value("read", "level", clampi(level() + by, 0, TOP))
	Save.write()

static func up_next() -> String:
	return KINDS[int(Save.cfg.get_value("read", "next", 0)) % KINDS.size()]

## The words for a level: pictures first, then one more step of common words each time.
static func words_for(l: int) -> Array:
	var out: Array = data().nouns.keys()
	for i in l: out += data().steps[i]
	return out

## A word to practice. New ones and the ones still being learned come up most, and none comes back right away.
static func choose(from: Array, l: int) -> String:
	var fresh := from.filter(func(w): return not w in _last)
	if fresh.is_empty(): fresh = from
	var newest: Array = data().steps[l - 1] if l > 0 else []
	var total := 0
	var odds: Array = []
	for w in fresh:
		total += 1 + (0 if knows(w) else 3) + (3 if w in newest else 0)
		odds.append(total)
	var at := randi() % total
	var w: String = fresh[0]
	for i in odds.size():
		if at < odds[i]:
			w = fresh[i]
			break
	_last.append(w)
	while _last.size() > 14: _last.pop_front()
	return w

static func same_sound(a: String, b: String) -> bool:
	return key(a) == key(b) or SAME.any(func(q): return a in q and b in q)

static func alike(a: String, b: String) -> float:
	var x := key(a)
	var y := key(b)
	var n := 3.0 if x[0] == y[0] else 0.0
	if x[-1] == y[-1]: n += 1.5
	n -= absi(x.length() - y.length()) * 0.7
	for c in x: if y.contains(c): n += 0.6
	return n

## Other words to choose from: easy to tell apart at first, look-alikes later.
static func others(w: String, n: int, l: int, from: Array) -> Array:
	var pool := from.filter(func(x): return not same_sound(x, w))
	pool.shuffle()
	if l < 2: pool = pool.filter(func(x): return key(x)[0] != key(w)[0])
	elif l >= 3:
		pool.sort_custom(func(a, b): return alike(w, a) > alike(w, b))
		pool = pool.slice(0, n + 5)
		pool.shuffle()
	var out: Array = []
	for x in pool:
		if out.size() == n: break
		if not out.any(func(o): return same_sound(o, x)): out.append(x)
	return out

static func mixed(right, rest: Array) -> Array:
	var out := [right] + rest
	out.shuffle()
	return out

# ---------------------------------------------------------------- making a job
static func make(kind: String, l := -1) -> Dictionary:
	if l < 0: l = level()
	var j := {kind = kind, level = l, slips = 0, right = false, got = [], missed = []}
	var pool := words_for(l)
	match kind:
		"sound":
			var all: Array = data().nouns.keys() + data().more.keys()
			j.last = l >= 4 and randf() < 0.6
			if j.last: all = ["cat", "dog", "bus", "hat", "fox", "box", "sun", "star", "bird", "train", "robot", "boat", "bear", "moon", "van", "rocket", "rabbit", "magnet", "car", "rain", "door"]
			elif l < 2: all = all.filter(func(w): return not w in ["sheep", "owl", "ice", "crown", "truck", "train", "tree", "star"])
			j.word = choose(all, 0)
			j.answer = j.word.right(1).to_upper() if j.last else j.word.left(1).to_upper()
			var letters: Array = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ".split(""))
			letters.shuffle()
			letters = letters.filter(func(c): return c != j.answer and not ALIKE.any(func(q): return q.contains(c) and q.contains(j.answer)))
			j.choices = mixed(j.answer, letters.slice(0, 2 if l < 2 else 3))
		"house":
			j.word = choose(pool, l)
			j.answer = j.word
			j.choices = mixed(j.word, others(j.word, 2, l, pool))
		"load":
			var n: int = [3, 4, 5, 6, 6, 6][l]
			var first := choose(pool, l)
			j.crates = mixed(first, others(first, n - 1, 2, pool))
			j.asks = j.crates.duplicate()
			j.asks.shuffle()
			j.asks = j.asks.slice(0, [3, 3, 4, 4, 5, 5][l])
			j.loaded = []
			j.word = j.asks[0]
		"spell":
			var most: int = [3, 3, 4, 4, 5, 6][l]
			# Words that sound like another word can not be spelled by ear
			var ok := pool.filter(func(w): return w.length() >= 2 and w.length() <= most and not w.contains("'") and (l < 2 or not SAME.any(func(q): return w in q)))
			j.word = choose(ok, l)
			j.done = 0
			j.ghost = l < 2
			var tray: Array = Array(j.word.split(""))
			var extra: Array = Array("abcdefghilmnoprstuw".split("")).filter(func(c): return not c in tray)
			extra.shuffle()
			tray += extra.slice(0, [0, 1, 1, 2, 2, 2][l])
			tray.shuffle()
			j.tray = tray
			j.used = []
		"ride":
			j.word = choose(data().nouns.keys(), 0)
			j.answer = j.word
			# First find the picture for a word, later find the word for a picture
			j.turned = l >= 2 and randf() < 0.6
			j.choices = mixed(j.word, others(j.word, 2 if l < 2 else 3, l, data().nouns.keys()))
		"read":
			var top: int = [0, 0, 1, 2, 3, 4][l]
			var all: Array = data().sentences
			var ok: Array = []
			for i in all.size():
				if all[i].step > top or ("#%d" % i) in _last: continue
				ok.append(i)
				if all[i].step == top: ok += [i, i]
			j.line = ok.pick_random()
			_last.append("#%d" % j.line)
			while _last.size() > 14: _last.pop_front()
			var s: Dictionary = all[j.line]
			j.text = s.text
			j.word = s.get("what", "ball")
			j.choices = scenes_for(s)
			j.answer = j.choices[0]
			j.choices.shuffle()
	return j

## Three pictures for a sentence. The first is the right one, the others miss just the word that matters.
static func scenes_for(s: Dictionary) -> Array:
	var names: Array = data().nouns.keys()
	match s.kind:
		"count":
			var n := [1, 2, 3, 4, 5].filter(func(x): return x != int(s.n))
			n.shuffle()
			return [{what = s.what, n = int(s.n)}, {what = s.what, n = n[0]}, {what = s.what, n = n[1]}]
		"color":
			var c := TINTS.keys().filter(func(x): return x != s.color)
			c.shuffle()
			return [{ball = s.color}, {ball = c[0]}, {ball = c[1]}]
		"place": return [{what = s.what, where = s.where}] + ["in", "on", "under"].filter(func(w): return w != s.where).map(func(w): return {what = s.what, where = w})
		"size":
			var o: String = others(s.what, 1, 0, names)[0]
			return [{what = s.what, size = s.size}, {what = s.what, size = "big" if s.size == "little" else "little"}, {what = o, size = s.size}]
	# Nothing else that the sentence talks about may be among the pictures
	var free := names.filter(func(w): return not s.text.to_lower().contains(w))
	return [{what = s.what}] + others(s.what, 2, 0, free).map(func(w): return {what = w})

static func done(j: Dictionary) -> void:
	Save.cfg.set_value("read", "next", (KINDS.find(j.kind) + 1) % KINDS.size())
	var run: int = Save.cfg.get_value("read", "run", 0)
	run = run + 1 if j.slips == 0 else 0
	var l := level()
	if run >= 2 and l < TOP:
		l += 1
		run = 0
	elif j.slips >= 3 and l > 0: l -= 1
	Save.cfg.set_value("read", "level", l)
	Save.cfg.set_value("read", "run", run)
	# The words that went right the first time
	var words: Array = []
	if j.kind == "load": words = j.loaded.filter(func(w): return not w in j.missed)
	elif j.slips == 0 and j.kind == "read": words = pieces(j.text)
	elif j.slips == 0 and j.kind != "sound": words = [j.word]
	for w in words: sure(w)
	Save.fam_add("read")

## The words of a sentence, without the dots and commas.
static func pieces(s: String) -> Array:
	var out: Array = []
	for w in s.split(" "):
		var bare := w.rstrip(".,?!")
		out.append(bare if bare == "I" else bare.to_lower())
	return out

# ---------------------------------------------------------------- pictures shared with the map and the menu
static func badge(q: CanvasItem, at: Vector2, k: float) -> void:
	for i in 3:
		var p := at + Vector2((i - 1) * 38, -6 if i == 1 else 4) * k
		q.draw_colored_polygon(Art.snipped(p, 27 * k, 14), CREAM)
		Art.text(q, "abc"[i], p, int(44 * k), Color(["c4472d", "2f5d8a", "4e7f4b"][i]))

static func stars(q: CanvasItem, at: Vector2) -> void:
	for i in TOP + 1: Art.star(q, at + Vector2((i - TOP / 2.0) * 34, 0), 15, i <= level())

static func card(q: CanvasItem, r: Rect2, w: String, px: int, back := CREAM) -> void:
	Art.panel(q, r, back)
	while px > 16 and Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x * 0.9: px -= 1
	Art.text(q, w, r.get_center(), px, INK if back.get_luminance() > 0.5 else CREAM)

static func sample(q: CanvasItem, kind: String, c: Vector2) -> void:
	match kind:
		"sound":
			Fam.fit(q, picture("cat"), c + Vector2(-8, -30), Vector2(74, 74))
			for i in 3: card(q, Rect2(c + Vector2(-72 + i * 48, 14), Vector2(44, 48)), "CBS"[i], 32, GREEN if i == 0 else CREAM)
		"house": house(q, c, 1.0, "cat", Color("8fc0c4"))
		"load": for i in 3: crate(q, Rect2(c + [Vector2(-74, 6), Vector2(2, 6), Vector2(-36, -52)][i], Vector2(72, 54)), ["we", "go", "up"][i], 30)
		"spell": for i in 3: card(q, Rect2(c + Vector2(-78 + i * 52, [-6, -26, -6][i]), Vector2(48, 60)), "dog"[i], 40, [CREAM, CREAM, Color("f6d68a")][i])
		"ride":
			card(q, Rect2(c + Vector2(-74, -56), Vector2(148, 52)), "bus", 34)
			for i in 2: Fam.fit(q, picture(["bus", "bee"][i]), c + Vector2(-38 + i * 76, 32), Vector2(62, 62))
		"read":
			card(q, Rect2(c + Vector2(-78, -56), Vector2(156, 46)), "the big dog", 24)
			for i in 2: Fam.fit(q, picture("dog"), c + Vector2(-34 + i * 70, 32), Vector2.ONE * [70, 36][i])

## What to do, across the top while driving.
static func banner(m) -> void:
	badge(m.ui, Vector2(452, 60), 0.8)
	var j: Dictionary = m.math
	if j.kind != "house":
		m.label(ABOUT[j.kind][1], 506, 76, 376, 32)
		return
	# The easy ones show the word. Later it has to be found by ear, and shows after a miss.
	m.label("Find  " + j.word if shows(j) else "Which word?", 500, 78, 300, 38)

static func shows(j: Dictionary) -> bool:
	return j.level < 2 or j.slips > 0 or not Save.on("voice")

static func call_out(j: Dictionary) -> Array:
	return ["rr_house", "wd_" + key(j.word)] if j.kind == "house" else ["rr_call_" + j.kind]

static func not_here(j: Dictionary, n) -> Array:
	return ["rr_that", "wd_" + key(str(n)), "rr_find", "wd_" + key(j.word)]

static func crate(q: CanvasItem, r: Rect2, w: String, px := 54, c := Color("b98147")) -> void:
	Art.panel(q, r, c)
	for y in 2: q.draw_rect(Rect2(r.position + Vector2(8, 7 + y * (r.size.y - 26)), Vector2(r.size.x - 16, 7)), c.darkened(0.22))
	if w != "":
		var edge := r.size.x * 0.05
		card(q, Rect2(r.position + Vector2(edge, r.size.y * 0.2), Vector2(r.size.x - edge * 2, r.size.y * 0.56)), w, px)

# ---------------------------------------------------------------- the job itself
var bad := {}                # answers that were tried
var lit := ""                # the word card that is being read
var hop := 0.0               # a crate on its way to the truck
var hopping := ""
var over := 0.0              # how long the cheer waited for the voice

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	build()
	Sound.say(ask())

func finish() -> void:
	done(job)

func ask() -> Array:
	var w := "wd_" + key(job.word)
	match job.kind:
		"sound": return [w, "rr_last" if job.last else "rr_first"]
		"load": return ["rr_find", w]
		"spell": return ["rr_build", w]
		"ride": return [w, "rr_which"] if not job.turned else ["rr_word", w]
		"read": return ["rs_%d" % job.line, "rr_goes"]
	return []

func words() -> String:
	match job.kind:
		"sound": return "What letter does it end with?" if job.last else "What letter does it start with?"
		"load": return "Find the word  " + job.word if shows(job) else "Find the word you hear"
		"spell": return "Build the word  " + job.word if job.ghost else "Build the word you hear"
		"ride": return "Which word is it?" if job.turned else "Which picture is it?"
		"read": return "Which picture goes with it?"
	return ""

func say_word(w: String) -> void:
	if state == "won": return
	idle = 0
	Sound.say(["wd_" + key(w)])

func build() -> void:
	for c in get_children(): c.queue_free()
	btns.clear()
	var cx := mid()
	add("home", Rect2(cx - 614, 20, 88, 88), "home", "", Color("2a7f7a"), func(): game.open_jobs())
	add("say", Rect2(cx + 526, 20, 88, 88), "voice", "", Color("7a3e5d"), func():
		idle = 0
		Sound.say(ask()))
	if job.kind == "read": sentence()
	if state == "won": return
	match job.kind:
		"sound":
			for i in job.choices.size():
				var c: String = job.choices[i]
				var three: bool = job.choices.size() == 3
				var r := Rect2(cx + 20, 164 + i * 180, 460, 164) if three else Rect2(cx + 10 + (i % 2) * 262, 180 + (i / 2) * 260, 246, 236)
				add("pick%d" % i, r, "", c + " " + c.to_lower(), Color("8d867b") if bad.has(c) else BLUE, letter.bind(c), 96)
			hear(Rect2(cx - 500, 170, 440, 400), job.word)
		"load":
			for i in job.crates.size():
				var w: String = job.crates[i]
				if w in job.loaded or w == hopping: continue
				var b := add("pick%d" % i, crate_box(i), "", "", Color("b98147"), take.bind(w))
				b.set_meta("read", w)
				b.draw_more = func(q: Btn, _c: Vector2): crate(q, Rect2(Vector2.ZERO, q.size - Vector2(0, 6)), w, 62, Color("8d867b") if bad.has(w) else Color("b98147"))
		"spell":
			var n: int = job.tray.size()
			var w := minf(132, 1060.0 / n - 14)
			for i in n:
				if i in job.used: continue
				var c: String = job.tray[i]
				add("pick%d" % i, Rect2(cx - n * (w + 14) / 2 + i * (w + 14) + 7, 540, w, 146), "", c, Color("f6d68a"), lift.bind(i), 96)
			hear(Rect2(cx - 210, 144, 420, 176), job.word)
		"ride":
			var n: int = job.choices.size()
			for i in n:
				var w: String = job.choices[i]
				var r := Rect2(cx - 545 + i * 366, 336, 350, 346) if n == 3 else Rect2(cx - 545 + i * 274, 380, 262, 290)
				if job.turned: r = Rect2(cx + 6 + (0 if n == 3 else (i % 2) * 268), 170 + (i * 172 if n == 3 else (i / 2) * 258), 530 if n == 3 else 258, 158 if n == 3 else 240)
				var b := add("pick%d" % i, r, "", w if job.turned else "", (Color("8d867b") if bad.has(w) else BLUE) if job.turned else (Color("cbbfa6") if bad.has(w) else CREAM), match_up.bind(w), 80)
				if not job.turned: b.draw_more = func(q: Btn, c: Vector2): Fam.fit(q, picture(w), c, q.size - Vector2(60, 60))
			if job.turned: hear(Rect2(cx - 530, 170, 510, 500), job.word)
			else: hear(Rect2(cx - 300, 142, 600, 176 if n == 3 else 214), job.word)
		"read":
			for i in 3:
				var q: Dictionary = job.choices[i]
				var b := add("pick%d" % i, Rect2(cx - 545 + i * 366, 326, 350, 362), "", "", Color("cbbfa6") if bad.has(i) else CREAM, point.bind(i))
				b.draw_more = func(on: Btn, c: Vector2): scene(on, q, c, on.size - Vector2(36, 40))

## An invisible button over a word or a picture, so a tap reads it.
func hear(r: Rect2, w: String) -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.set_meta("quiet", true)
	b.pressed.connect(say_word.bind(w))
	add_child(b)
	btns["hear"] = b

## The sentence: every word is its own button.
var spots: Array = []
func sentence() -> void:
	spots.clear()
	var parts: PackedStringArray = job.text.split(" ")
	var px := 66
	var gap := 0.0
	var total := 0.0
	while px > 30:
		gap = px * 0.34
		total = -gap
		for w in parts: total += Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap
		if total <= 1050: break
		px -= 1
	var x := mid() - total / 2
	var bare := pieces(job.text)
	for i in parts.size():
		var w := Art.font.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		spots.append({at = Rect2(x, 150, w, 150), say = parts[i], px = px})
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.position = Vector2(x - gap / 2, 150)
		b.size = Vector2(w + gap, 150)
		b.set_meta("quiet", true)
		b.pressed.connect(func():
			idle = 0
			lit = str(i)
			Sound.say(["wd_" + key(bare[i])]))
		add_child(b)
		btns["word%d" % i] = b
		x += w + gap

## Which word of the sentence the voice is at, by how long the words are.
func reading() -> int:
	if Sound.now == "rs_%d" % job.line and Sound.voice.playing and Sound.voice.stream:
		var part: float = Sound.voice.get_playback_position() / maxf(0.1, Sound.voice.stream.get_length()) * 1.06 - 0.03
		var all := 0.0
		for q in spots: all += q.say.length() + 1.6
		var run := 0.0
		for i in spots.size():
			run += (spots[i].say.length() + 1.6) / all
			if part <= run: return i
		return spots.size() - 1
	if lit != "" and Sound.voice.playing: return int(lit)
	lit = ""
	return -1

# ---- answers
func letter(c: String) -> void:
	if not ready_now(): return
	if c == job.answer:
		win(["yes0", ("le_" if job.last else "ls_") + key(job.word)])
		wait = 3.6
		return
	miss(c, ["rr_thats", "lt_" + c.to_lower(), "wd_" + key(job.word)])

func match_up(w: String) -> void:
	if not ready_now(): return
	if w == job.word:
		win(["yes0", "wd_" + key(w)])
		return
	miss(w, ["rr_that" if job.turned else "rr_this", "wd_" + key(w), "rr_find", "wd_" + key(job.word)])

func point(i: int) -> void:
	if not ready_now(): return
	if job.choices[i] == job.answer:
		win(["yes0", "rs_%d" % job.line])
		wait = 4.2
		return
	miss(i, ["rr_almost", "rs_%d" % job.line])

func miss(what, lines: Array) -> void:
	bad[what] = true
	slip()
	Sound.say(lines)
	build()
	later(0.7, func(): state = "play")

func crate_box(i: int) -> Rect2:
	var n: int = job.crates.size()
	var row := 3 if n in [3, 5, 6] else 2
	var here := mini(row, n - i / row * row)
	return Rect2(mid() + (i % row - here / 2.0) * 348 + 12, 146 + (i / row) * 142 + (64 if n == 3 else 0), 324, 128)

func take(w: String) -> void:
	if not ready_now(): return
	if w != job.word:
		if not job.word in job.missed: job.missed.append(job.word)
		miss(w, ["rr_that", "wd_" + key(w), "rr_find", "wd_" + key(job.word)])
		return
	Sound.play("thud")
	Sound.say(["yes0"] if job.loaded.size() + 1 < job.asks.size() else ["wd_" + key(w)])
	hopping = w
	hop = 0
	bad.clear()
	build()
	state = "busy"
	wait = 1.0
	then = func():
		job.loaded.append(hopping)
		hopping = ""
		if job.loaded.size() == job.asks.size():
			win(["rr_loaded"])
			return
		job.word = job.asks[job.loaded.size()]
		state = "play"
		build()
		Sound.say(ask())

func lift(i: int) -> void:
	if not ready_now(): return
	var c: String = job.tray[i]
	if c != job.word[job.done].to_lower() and c != job.word[job.done]:
		slip()
		job.hint = true      # now the letter shows faintly in its place
		Sound.say(["rr_thats", "lt_" + c.to_lower(), "rr_need", "lt_" + job.word[job.done].to_lower()])
		later(0.7, func(): state = "play")
		return
	job.used.append(i)
	job.done += 1
	job.hint = false
	Sound.play("thud")
	build()
	if job.done == job.word.length():
		win(["lt_" + c.to_lower(), "rr_spells", "wd_" + key(job.word)])
		wait = 3.4
	else: Sound.say(["lt_" + c.to_lower()])

# ---------------------------------------------------------------- moving and drawing
func _process(d: float) -> void:
	t += d
	hop = minf(1, hop + d * 1.4)
	if state == "play" and Sound.quiet(): idle += d
	if wait > 0:
		wait -= d
		# Let the voice finish the last word before the cheer
		if state == "won" and wait <= 0 and not Sound.quiet() and over < 3.0:
			over += d
			wait = 0.001
		if wait <= 0 and then.is_valid():
			var go := then
			then = Callable()
			go.call()
			if not is_inside_tree(): return
	queue_redraw()

func _draw() -> void:
	var cx := mid()
	Art.panel(self, Rect2(cx - 514, 18, 1028, 92), CREAM)
	badge(self, Vector2(cx - 440, 66), 0.8)
	var say := words()
	var sz := 44
	while sz > 20 and Art.font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 830: sz -= 1
	Art.text(self, say, Vector2(cx + 60, 64), sz, INK)
	Art.panel(self, Rect2(cx - 560, 126, 1120, 584), Color("e8d9b5"))
	call("draw_" + job.kind)
	if state == "won":
		# Stars dance where there are no words to cover
		for i in 12:
			var side := -1 if i % 2 else 1
			var p := Vector2(cx + side * (400 + sin(i * 2.1) * 110), 520 + cos(i * 1.7) * 140)
			match job.kind:
				"spell": p = Vector2(cx + (i - 5.5) * 84, 590 + sin(i * 2.3) * 60)
				"sound": p = Vector2(cx + 60 + i * 38, 640 + sin(i * 2.3) * 24)
				"load": p = Vector2(cx + 110 + (i % 6) * 72, 440 + (i / 6) * 66 + sin(i * 2.3) * 14)
			if not Art.calm(): p += Vector2(sin(t * 2 + i) * 8, cos(t * 2.6 + i) * 10)
			Art.star(self, p, 15 + i % 3 * 6)

## A little speaker, on things that talk when they are tapped.
func ear(at: Vector2) -> void:
	draw_circle(at, 24, Color("7a3e5d"), true, -1, true)
	for q in [[-11, -5, -5, 10], [-5, -10, 6, 20]]: draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2] if q[2] > 0 else 6, q[3])), CREAM)
	draw_arc(at + Vector2(3, 0), 11, -0.8, 0.8, 10, CREAM, 3, true)

func help(right: int) -> void:
	if state == "play" and right >= 0 and btns.has("pick%d" % right) and idle > (5.0 if job.slips else 9.0): hand(top_of("pick%d" % right))

func draw_sound() -> void:
	var cx := mid()
	Art.panel(self, Rect2(cx - 500, 170, 440, 400), CREAM)
	Fam.fit(self, picture(job.word), Vector2(cx - 280, 366), Vector2(320, 320))
	ear(Vector2(cx - 98, 208))
	# The letter that is asked for stays a gap until it is found
	var w: String = job.word
	var at := w.length() - 1 if job.last else 0
	var px := 84
	while px > 30 and Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 400: px -= 1
	var x := cx - 280 - Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2 - 8
	for i in w.length():
		var z := Art.font.get_string_size(w[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if i == at:
			z = maxf(z, 44)
			if state != "won": draw_rect(Rect2(x, 668, z, 9), RED)
		if i != at or state == "won": Art.text(self, w[i], Vector2(x + z / 2, 634), px, RED if i == at else INK)
		x += z + 3
	if state == "won": card(self, Rect2(cx + 60, 230, 420, 360), job.answer + " " + job.answer.to_lower(), 170, GREEN)
	else: help(job.choices.find(job.answer))

func draw_load() -> void:
	var cx := mid()
	var foot := Vector2(cx - 200, 572)
	Fam.fit(self, Fam.pic("res://siren/art/dump_truck.png"), foot, Vector2(420, 256))
	for i in job.loaded.size(): crate(self, bed(i), job.loaded[i], 26)
	if hopping != "":
		var from := crate_box(job.crates.find(hopping))
		var to := bed(job.loaded.size())
		var k := ease(hop, -1.8)
		var r := Rect2(from.position.lerp(to.position, k) - Vector2(0, sin(k * PI) * 60), from.size.lerp(to.size, k))
		crate(self, r, hopping, int(lerpf(62, 26, k)))
	for i in job.asks.size(): Art.star(self, Vector2(cx + 200 + i * 66, 610), 28, i < job.loaded.size())
	if state == "won": card(self, Rect2(cx - 420, 180, 840, 190), "All loaded!", 100, GREEN)
	else: help(job.crates.find(job.word))

func bed(i: int) -> Rect2:
	var row := mini(3, maxi(job.asks.size(), 1)) if i < 3 else 2
	return Rect2(mid() - 106 + (i % 3 - row / 2.0) * 94, 456 - (i / 3) * 45, 92, 46)

func draw_spell() -> void:
	var cx := mid()
	var pic := picture(job.word) if job.word in data().nouns else null
	if state != "won":
		Art.panel(self, Rect2(cx - 210, 144, 420, 176), CREAM)
		if pic: Fam.fit(self, pic, Vector2(cx, 232), Vector2(150, 150))
		else:
			ear(Vector2(cx, 226))
			Art.text(self, "Tap to hear it", Vector2(cx, 286), 30, INK)
		if pic: ear(Vector2(cx + 168, 184))
	var n: int = job.word.length()
	var w := minf(150, 1040.0 / n - 14)
	var y := 334.0 if state != "won" else 300.0
	for i in n:
		var r := Rect2(cx - n * (w + 14) / 2 + i * (w + 14) + 7, y, w, 170)
		var c: String = job.word[i]
		if i < job.done: card(self, r, c, 116, GREEN if state == "won" else Color("f6d68a"))
		else:
			draw_rect(r, CREAM if i == job.done else Color("d9c89c"))
			draw_rect(r, Color("b98147"), false, 6 if i == job.done else 3)
			if job.ghost or (i == job.done and job.get("hint", false)): Art.text(self, c, r.get_center(), 116, Color(0.16, 0.14, 0.13, 0.26))
	if state == "won":
		if pic: Fam.fit(self, pic, Vector2(cx, 214), Vector2(150, 150))
		return
	for i in job.tray.size():
		if not i in job.used and job.tray[i] == job.word[job.done]:
			help(i)
			break

func draw_ride() -> void:
	var cx := mid()
	if state == "won":
		card(self, Rect2(cx - 330, 540, 660, 140), job.word, 100, GREEN)
		Fam.fit(self, picture(job.word), Vector2(cx, 330), Vector2(360, 360))
		return
	if job.turned:
		Art.panel(self, Rect2(cx - 530, 170, 510, 500), CREAM)
		Fam.fit(self, picture(job.word), Vector2(cx - 275, 420), Vector2(380, 380))
		ear(Vector2(cx - 60, 210))
	else:
		var r := Rect2(cx - 300, 142, 600, 176 if job.choices.size() == 3 else 214)
		card(self, r, job.word, 130)
		ear(Vector2(r.end.x - 36, r.position.y + 38))
	help(job.choices.find(job.answer))

func draw_read() -> void:
	var cx := mid()
	Art.panel(self, Rect2(cx - 545, 142, 1090, 168), GREEN if state == "won" else CREAM)
	var on := reading()
	for i in spots.size():
		var q: Dictionary = spots[i]
		if i == on: draw_rect(Rect2(q.at.position + Vector2(-9, 34), q.at.size + Vector2(18, -64)), Color("e9b23b"))
		Art.text(self, q.say, q.at.get_center(), q.px, INK if i == on or state != "won" else CREAM)
	if state == "won":
		Art.panel(self, Rect2(cx - 250, 326, 500, 362), CREAM)
		scene(self, job.answer, Vector2(cx, 504), Vector2(440, 320))
	else: help(job.choices.find(job.answer))

## One picture that a sentence can be about.
func scene(q: CanvasItem, s: Dictionary, c: Vector2, box: Vector2) -> void:
	if s.has("ball"):
		var r := minf(box.x, box.y) * 0.36
		q.draw_colored_polygon(Art.snipped(c + Vector2(4, 9), r + 5, 40), Color(0.16, 0.14, 0.13, 0.35))
		q.draw_colored_polygon(Art.snipped(c, r + 5, 40), Color("59606e") if s.ball == "white" else Color("fffaf0"))
		q.draw_colored_polygon(Art.snipped(c, r, 40), Color(TINTS[s.ball]))
		q.draw_colored_polygon(Art.snipped(c - Vector2(r, r) * 0.36, r * 0.2, 14), Color(1, 1, 1, 0.45) if s.ball != "white" else Color("d8cfbd"))
		return
	var tx := picture(s.what)
	if s.has("n"):
		var n: int = s.n
		var row := 1 if n == 1 else 2 if n in [2, 4] else 3
		var z := box.x / maxf(row, 1.6)
		for i in n:
			var here := mini(row, n - i / row * row)
			var rows := (n + row - 1) / row
			Fam.fit(q, tx, c + Vector2((i % row - (here - 1) / 2.0) * z, (i / row - (rows - 1) / 2.0) * z * 1.05), Vector2.ONE * (z - 10))
	elif s.has("size"):
		var z := minf(box.x, box.y) * (1.0 if s.size == "big" else 0.3)
		# The ground shows how big it is
		q.draw_rect(Rect2(c + Vector2(-box.x / 2, box.y * 0.47), Vector2(box.x, 8)), Color("6f9a55"))
		Fam.fit(q, tx, c + Vector2(0, box.y * 0.47 - z / 2), Vector2(z, z))
	elif s.has("where"):
		var w := box.x * 0.62
		var h := box.y * 0.36
		var a := minf(box.x, box.y) * 0.5
		match s.where:
			"in":
				q.draw_rect(Rect2(c + Vector2(-w / 2 + 6, -h * 0.1), Vector2(w - 12, h)), Color("6b4430"))
				Fam.fit(q, tx, c + Vector2(0, -h * 0.2), Vector2(a, a))
				crate(q, Rect2(c + Vector2(-w / 2, h * 0.28), Vector2(w, h)), "")
			"on":
				crate(q, Rect2(c + Vector2(-w / 2, h * 0.32), Vector2(w, h)), "")
				Fam.fit(q, tx, c + Vector2(0, h * 0.36 - a / 2), Vector2(a, a))
			"under":
				# The box stands on four legs, like a table
				for x in [-0.44, 0.4]: q.draw_rect(Rect2(c + Vector2(w * x * 1.3, -h * 0.4), Vector2(16, h * 1.8)), Color("6b4430"))
				crate(q, Rect2(c + Vector2(-w * 0.65, -h * 1.3), Vector2(w * 1.3, h)), "")
				Fam.fit(q, tx, c + Vector2(0, h * 1.36 - a / 2), Vector2(a, a))
	else: Fam.fit(q, tx, c, box * 0.92)
