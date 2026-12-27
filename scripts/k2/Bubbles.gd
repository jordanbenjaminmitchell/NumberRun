extends "res://scripts/k2/ReadAct.gd"
## Sound Bubbles: listen, and pop the letter that makes the sound. Later the sound hides at the start, the end or the middle of a word.
var popped := -1
var pop_t := 0.0
var soap := Soapy.new()
var last := Vector2.ZERO
func recipe() -> Array: return Kit.bubbles((level - 1) % 6 + 1, salt)
func fact() -> String: return "letter sounds"
func words() -> String:
	if q.at < 0: return "Pop the sound you hear" if Save.on("voice") else "Which letter is missing?"
	return "What sound comes first?" if q.at == 0 else "What sound is in the middle?" if q.at == 1 and level % 6 == 5 else "What sound comes last?"
func fresh_round() -> void:
	popped = -1
	pop_t = 0
	soap.list.clear()
	soap.roof = true
	soap.gust = 85.0
	soap.lift = 40.0
	# They are blown in from below, one after another
	for i in q.answers.size():
		var b := soap.add(home(i) + Vector2(rng.randf_range(-40, 40), size.y - 230 + i * 70), radius(), Vector2(0, -300), i)
		b.pull = 1.4
	settle()
## Where each one likes to be. The screen can change its size.
func settle() -> void:
	soap.room = Rect2(left() + 366, 152, size.x - left() - 386, 2000)
	for b in soap.list:
		if popped < 0: b.home = home(b.what)
		b.want = radius()
func build() -> void:
	super()
	settle()
func room() -> float: return size.x - left() - 420
func home(i: int) -> Vector2: return Vector2(left() + 400 + (i + 0.5) * room() / q.answers.size(), 300 + (i % 2) * 118)
func bubble_at(i: int) -> Vector2:
	var b := soap.find(i)
	return b.p if not b.is_empty() else home(i)
func radius() -> float: return minf(82, room() / q.answers.size() * 0.46)
func spots() -> Array:
	var out: Array = [[Vector2(left() + 180, 330), Vector2(170, 150), "ear"]]
	if stage == "play": for i in q.answers.size(): out.append([bubble_at(i), Vector2.ONE * radius(), i])
	return out
func touch(w: Variant) -> void:
	if w is String: return Sound.say(ask_lines() if q.at < 0 else [say(q.word)])
	if w in tried: return
	var c: String = q.answers[w]
	if w != q.right:
		tried.append(w)
		# It only shakes its head
		var b := soap.find(w)
		b.off = true
		Soapy.dent(b, Vector2.RIGHT, 7.0)
		b.v += Vector2(0, -150)
		Sound.play("squeak")
		miss(teams(c) + ["bb_says", "sd_" + c] + ask_lines().slice(-1 if q.at >= 0 else 1), "Listen again.", "first" if q.at == 0 else "")
		return
	popped = w
	pop_t = 0
	Sound.play("pop")
	soap.pop(soap.find(w), finger)
	# The others are let go, and drift away over the top
	soap.roof = false
	for b in soap.list:
		b.home = null
		b.lift = rng.randf_range(4.0, 6.5)
	right("yes%d" % (round_i % 3), "", 3.4)
	Sound.say(["yes%d" % (round_i % 3)] + teams(c) + ["bb_says", "sd_" + q.sound] + ([say(q.word)] if q.word != "" else []))
## Two letters are named one by one.
static func teams(c: String) -> Array: return Array(c.split("")).map(func(x): return "lt_" + x)
func _process(d: float) -> void:
	super(d)
	pop_t += d
	for b in soap.list: b.pull = minf(5.0, b.pull + d * 1.6)
	soap.step(d)
## A finger that slides past blows them along.
func moved(p: Vector2) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and last != Vector2.ZERO: soap.breeze(p, (p - last) * 30.0)
	last = p
func let_go(_p: Vector2) -> void: last = Vector2.ZERO
func draw_bubbles() -> void:
	var c := Vector2(left() + 180, 300)
	Art.panel(self, Rect2(c - Vector2(170, 130), Vector2(340, 290)), Art.CREAM)
	var done := stage != "play"
	if q.at < 0:
		if done:
			pic(self, q.word, c - Vector2(0, 40 + hop()), 150)
			spell(c + Vector2(0, 104), q.word, q.word.find(q.answers[q.right]))
		elif not Save.on("voice"):
			pic(self, q.word, c - Vector2(0, 40), 150)
			spell(c + Vector2(0, 104), q.word, q.word.find(q.answers[q.right]), true)
		else:
			for k in 3: draw_arc(c + Vector2(20, 14), 70 + k * 26 + fposmod(t * 20, 26) * (0.0 if Art.calm() else 1.0), -0.7, 0.7, 14, Color("2a7f7a", 0.8 - k * 0.25), 8, true)
			ear(self, c + Vector2(-34, 14), 2.6)
	else:
		pic(self, q.word, c - Vector2(0, 40 + (hop() if done else 0.0)), 160)
		spell(c + Vector2(0, 104), q.word, q.at, not done)
		ear(self, c + Vector2(134, -96), 0.9)
	for b in soap.list:
		soap.paint_one(self, b, 0.8)
		var w: String = q.answers[b.what]
		# The letter hangs in the middle, and swings behind a little
		ink(self, w, b.p - (b.v * 0.02).limit_length(b.r * 0.16), int(b.r * (1.15 if w.length() == 1 else 0.85)), Art.INK if not b.off else Color("6b6257"))
	soap.paint_wet(self)
## The word with one part in red, or with a gap there.
func spell(p: Vector2, w: String, at: int, gap := false) -> void:
	var px := 66
	var many: int = q.answers[q.right].length()
	var x := p.x - wide(w, px) / 2
	for part in [[w.left(at), false], [w.substr(at, many), true], [w.substr(at + many), false]]:
		var wd := wide(part[0], px)
		if part[1] and gap: draw_rect(Rect2(x + 2, p.y + 24, maxf(26, wd) - 4, 8), Color("c4472d"))
		elif part[0] != "": ink(self, part[0], Vector2(x + wd / 2, p.y), px, Color("c4472d") if part[1] else Art.INK)
		x += maxf(26, wd) if part[1] and gap else wd
