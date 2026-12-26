extends "res://scripts/k2/ReadAct.gd"
## Sound Bubbles: listen, and pop the letter that makes the sound. Later the sound hides at the start, the end or the middle of a word.
var popped := -1
var pop_t := 0.0
func recipe() -> Array: return Kit.bubbles((level - 1) % 6 + 1, salt)
func fact() -> String: return "letter sounds"
func words() -> String:
	if q.at < 0: return "Pop the sound you hear" if Save.on("voice") else "Which letter is missing?"
	return "What sound comes first?" if q.at == 0 else "What sound is in the middle?" if q.at == 1 and level % 6 == 5 else "What sound comes last?"
func fresh_round() -> void:
	popped = -1
	pop_t = 0
func room() -> float: return size.x - left() - 420
func bubble_at(i: int) -> Vector2:
	var n: int = q.answers.size()
	var rise := pow(maxf(0, 1 - anim * 1.3 + i * 0.1), 2) * 460 if stage == "play" and tried.is_empty() else 0.0
	return Vector2(left() + 400 + (i + 0.5) * room() / n + sway(i, 12), 300 + (i % 2) * 118 + sway(i + 2.0, 18) + rise)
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
		Sound.play("squeak")
		miss(teams(c) + ["bb_says", "sd_" + c] + ask_lines().slice(-1 if q.at >= 0 else 1), "Listen again.", "first" if q.at == 0 else "")
		return
	popped = w
	pop_t = 0
	Sound.play("pop")
	burst(bubble_at(w), 20, 1.0, ["ffffff", "cfe9ee", "8fc0c4"])
	right("yes%d" % (round_i % 3), "", 3.4)
	Sound.say(["yes%d" % (round_i % 3)] + teams(c) + ["bb_says", "sd_" + q.sound] + ([say(q.word)] if q.word != "" else []))
## Two letters are named one by one.
static func teams(c: String) -> Array: return Array(c.split("")).map(func(x): return "lt_" + x)
func _process(d: float) -> void:
	super(d)
	pop_t += d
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
	for i in q.answers.size():
		if i == popped: continue
		var p := bubble_at(i) - Vector2(0, pop_t * 300 if popped >= 0 else 0.0)
		if p.y < 200: continue
		bubble(p, radius(), q.answers[i], i in tried)
func bubble(p: Vector2, r: float, w: String, off: bool) -> void:
	draw_circle(p, r, Color(1, 1, 1, 0.9) if not off else Color(0.8, 0.82, 0.8, 0.6), true, -1, true)
	draw_circle(p, r * 0.93, Color("bfe3ea") if not off else Color("b9c3c2"), true, -1, true)
	draw_arc(p, r * 0.78, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.95), r * 0.11, true)
	draw_circle(p + Vector2(r * 0.45, r * 0.5), r * 0.09, Color(1, 1, 1, 0.8), true, -1, true)
	ink(self, w, p, int(r * (1.15 if w.length() == 1 else 0.85)), Art.INK if not off else Color("6b6257"))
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
