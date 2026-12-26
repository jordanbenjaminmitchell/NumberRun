extends "res://scripts/k2/ReadAct.gd"
## Story Time: a short story, page by page with the words lighting up, and then questions about it.
var page := -1               # the page that is open, or -1 while a question is out
var tale := -1
var put: Array = []
var back := false            # looking back in the middle of a question
var read_t := 0.0
func recipe() -> Array: return Kit.storytime((level - 1) % 6 + 1, salt)
func fact() -> String: return "stories"
func story() -> Dictionary: return Abc.data().tales[q.tale]
func words() -> String: return story().name if page >= 0 else "What happened first?" if q.how == "order" else "Think about the story"
func backdrop() -> String: return story().world
func ask_lines() -> Array: return [story().pages[page].say] if page >= 0 else q.lines
func fresh_round() -> void:
	put = []
	back = false
	if tale != q.tale:
		tale = q.tale
		page = 0
	else: page = -1
	read_t = 0
func _ready() -> void:
	super()
	Sound.say((["boss"] if boss else []) + ["ty_read", story().say, story().pages[0].say])
func next() -> void:
	super()
	if stage == "play" and page == 0: Sound.say([story().say, story().pages[0].say])
func controls() -> void:
	clear_box()
	if stage != "play": return
	if page >= 0:
		if page > 0: box.add_child(Btn.make(Rect2(size.x / 2 - 260, size.y - 134, 200, 110), "back", "", Color("7a3e5d"), turn.bind(-1)))
		box.add_child(big_button(Rect2(size.x / 2 - 30, size.y - 134, 290, 110), "next", "", turn.bind(1)))
		return
	if q.how != "order": offer()
	var look := Btn.make(Rect2(size.x - 236, 170, 190, 92), "", "", Color("7a3e5d"), look_back)
	look.draw_more = func(b: Btn, c: Vector2):
		pic(b, "book", c - Vector2(52, 0), 66)
		Art.text(b, "Look", c + Vector2(34, 0), 36, Art.CREAM)
	box.add_child(look)

func offer() -> void:
	if q.pics: picture_answers(q.answers, choose, true)
	else:
		answers(q.answers, choose, 400, func(b: Btn, c: Vector2, w: String):
			var two := halve(w) if wide(w, 34) > b.size.x - 30 else [w]
			var px := 36
			for s in two: px = mini(px, fit_px(s, b.size.x - 26, 36))
			for k in two.size(): ink(b, two[k], c + Vector2(0, (k - (two.size() - 1) / 2.0) * 42), px, Art.CREAM), 40, tried)
		name_buttons(q.answers)
func turn(by: int) -> void:
	page += by
	read_t = 0
	anim = 0
	Sound.play("whoosh", 1.3)
	if page >= story().pages.size():
		page = -1
		back = false
		Sound.say(q.lines)
	else: Sound.say([story().pages[page].say])
	controls()
	queue_redraw()
func look_back() -> void:
	page = 0
	back = true
	read_t = 0
	Sound.say(["ty_look", story().pages[0].say])
	controls()
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	var w: String = q.answers[i]
	if i != q.right:
		tried.append(i)
		return again([q.voices[w], "ty_look"], "Tap the book to look back.")
	clear_box()
	cheer([q.voices[w]], 3.2)
func order_at(k: int) -> Vector2: return Vector2(center() + (k - 1) * minf(330, (size.x - left() - 60) / 3), 402)
func spots() -> Array:
	if page >= 0 or stage != "play": return []
	if q.how == "order": return range(3).map(func(k): return [order_at(k), Vector2(140, 120), k])
	return [[Vector2(center(), 330), Vector2(360, 60), -1]]
func touch(k: Variant) -> void:
	if k == -1: return Sound.say(q.lines)
	var n: int = q.pile[k]
	if n in put: return
	var o: Dictionary = story().order[n]
	if n != put.size():
		miss([o.say, "ty_order"], "Not yet. What came before that?")
		return
	put.append(n)
	Sound.play("ding")
	Sound.say([o.say])
	if put.size() == 3: cheer([o.say], 3.0)
func _process(d: float) -> void:
	super(d)
	read_t += d
## How much of the page has been read, from 0 to 1.
func heard() -> float:
	if page < 0 or Sound.now != story().pages[page].say or not Sound.voice.playing: return -1.0
	return Sound.voice.get_playback_position() / maxf(0.1, Sound.voice.stream.get_length() - 0.15)
func draw_storytime() -> void:
	if page >= 0: return draw_page()
	var c := center()
	if q.how == "order":
		for k in 3:
			var n: int = q.pile[k]
			var o: Dictionary = story().order[n]
			var p := order_at(k) - Vector2(0, hop(k, 10) if stage != "play" else 0.0)
			var s := Vector2(minf(300, (size.x - left() - 90) / 3), 250)
			Art.panel(self, Rect2(p - s / 2, s), Color("cfe3c4") if n in put else Art.CREAM)
			pin(self, o.art, p - Vector2(0, 38), 130)
			ink(self, o.text, p + Vector2(0, 84), fit_px(o.text, s.x - 24, 34))
			if n in put:
				draw_circle(p + Vector2(-s.x / 2 + 26, -s.y / 2 + 24), 28, Color("4e7f4b"), true, -1, true)
				Art.text(self, str(n + 1), p + Vector2(-s.x / 2 + 26, -s.y / 2 + 24), 36, Art.CREAM)
		return
	var w := minf(860, size.x - left() - 90)
	Art.panel(self, Rect2(c - w / 2, 276, w, 116), Art.CREAM)
	ink(self, q.ask_text, Vector2(c, 334), fit_px(q.ask_text, w - 110, 52))
	ear(self, Vector2(c + w / 2 - 30, 300), 0.8)
	if stage != "play" and q.pics: pic(self, q.answers[q.right], Vector2(c, ground - 70 - hop()), 130)
	else: stand(self, "buddy_" + story().world, Vector2(c, ground - (hop() if stage != "play" else 0.0)), 130)
func draw_page() -> void:
	var p: Dictionary = story().pages[page]
	var n: int = p.art.size()
	var floor_ := ground + 6
	for i in n:
		var s: float = [210.0, 170.0, 140.0][mini(n - 1, 2)] * (1.0 if i == 0 else 0.86)
		var x := center() + (i - (n - 1) / 2.0) * minf(280, (size.x - left() - 100) / n)
		var high: bool = p.art[i] in ["sun", "moon", "rain", "kite", "bird", "balloon", "globe", "bee", "note", "heart", "rocket", "snow"]
		var up := minf(1, anim * 2.4 - i * 0.25)
		if up <= 0: continue
		if high: pic(self, p.art[i], Vector2(x, 360 + sway(i, 10)), s * 0.86 * up)
		else:
			Art.shadow(self, Vector2(x, floor_), s)
			pic(self, p.art[i], Vector2(x, floor_ - s / 2 - (hop(i * 2, 8) if i == 0 else 0.0)), s * up)
	# The words, with the one that is being read on a yellow strip
	var px := 46
	var room := size.x - left() - 130
	# Two lines of about the same length look better than a long one and a word
	var long := wide(p.text, px)
	if long > room: room = minf(room, long / ceilf(long / room) * 1.14)
	var rows: Array = [[]]
	var x := 0.0
	for w in p.text.split(" "):
		if x + wide(w, px) > room and x > 0:
			rows.append([])
			x = 0
		rows[-1].append(w)
		x += wide(w + " ", px)
	var wd := 0.0
	for r in rows: wd = maxf(wd, wide(" ".join(r), px))
	Art.panel(self, Rect2(center() - wd / 2 - 36, 160, wd + 72, rows.size() * 58 + 26), Art.CREAM)
	var h := heard()
	var far := 0.0
	var all: float = p.text.length() + 1
	for k in rows.size():
		var at := center() - wide(" ".join(rows[k]), px) / 2
		for w in rows[k]:
			var on: bool = h >= far / all and h < (far + w.length() + 1) / all
			if on: draw_rect(Rect2(at - 5, 178 + k * 58 - 4, wide(w, px) + 10, 54), Color("f6d060"))
			ink(self, w, Vector2(at + wide(w, px) / 2, 200 + k * 58), px)
			at += wide(w + " ", px)
			far += w.length() + 1
	for i in story().pages.size(): draw_circle(Vector2(size.x - 60 - (story().pages.size() - 1 - i) * 26, size.y - 80), 8, Color("c4472d") if i == page else Color(1, 1, 1, 0.7), true, -1, true)
