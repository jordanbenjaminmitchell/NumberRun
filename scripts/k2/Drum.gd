extends "res://scripts/k2/ReadAct.gd"
## Beat Band: one tap on the drum for every beat in a word, and later for every sound.
var taps := 0
var hit := 9.0
var show := 0.0             # the band plays the word back
func recipe() -> Array: return Kit.drum((level - 1) % 6 + 1, salt)
func fact() -> String: return "beats in words"
func words() -> String:
	if q.how == "which": return "Which one has %d beat%s?" % [q.n, "" if q.n == 1 else "s"]
	return "One tap for each %s" % ("sound" if q.sounds.size() else "beat")
func fresh_round() -> void:
	taps = 0
	hit = 9
	show = 0
func controls() -> void:
	clear_box()
	if stage != "play": return
	if q.how == "which": return picture_answers(q.answers, choose)
	box.add_child(big_button(Rect2(size.x / 2 + 20, size.y - 134, 260, 110), "", "Done", check))
	var no := Btn.make(Rect2(size.x / 2 - 260, size.y - 134, 260, 110), "again", "", Color("8d867b"), func():
		taps = 0
		Sound.say(ask_lines()))
	box.add_child(no)
func drum_at() -> Vector2: return Vector2(size.x * 0.68, ground - 130)
func spots() -> Array:
	var out: Array = [[Vector2(left() + 190, 330), Vector2(170, 150), "word"]]
	if q.how == "tap": out.push_front([drum_at(), Vector2(190, 150), "drum"])
	return out
func touch(w: Variant) -> void:
	if w == "word": return Sound.say([say(q.word)] if q.how == "tap" else ask_lines())
	if stage != "play" or taps >= 6: return
	taps += 1
	hit = 0
	Sound.play("thud", 0.85 + taps * 0.12)
	Sound.say(["n_%d" % taps])
	burst(drum_at() - Vector2(0, 90), 5, 0.5)
func check() -> void:
	if stage != "play": return
	if taps == q.n:
		clear_box()
		cheer(q.sounds + [say(q.word)] if q.sounds.size() else [say(q.word), "n_%d" % q.n], 2.2 + q.sounds.size() * 0.5)
		return
	taps = 0
	again(["dr_sounds"] + q.sounds + [say(q.word)] if q.sounds.size() and slips > 0 else ["dr_sounds" if q.sounds.size() else "dr_beats", say(q.word)], "Say it slowly, and try again.", "beats" if q.sounds.is_empty() else "blend")
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	if i != q.right:
		tried.append(i)
		return again(["dr_beats", say(q.answers[i])], "Clap it and count.", "beats")
	clear_box()
	cheer([say(q.word), "n_%d" % q.n])
func _process(d: float) -> void:
	super(d)
	hit += d
func draw_drum() -> void:
	var done := stage != "play"
	var c := Vector2(left() + 190, 320)
	if q.how == "tap" or done:
		card(c, Vector2(320, 270), "", q.word)
		ear(self, c + Vector2(130, -106), 0.9)
	else:
		card(c, Vector2(320, 270))
		Art.text(self, str(q.n), c - Vector2(0, 14), 170, Color("7a3e5d"))
	var p := drum_at()
	var squash := maxf(0, 1 - hit * 6) * 14
	Art.shadow(self, Vector2(p.x, ground), 280)
	pin(self, "e_drum", p + Vector2(0, squash), 260)
	if hit < 0.4 and not Art.calm(): for k in 2: draw_arc(p - Vector2(0, 60), 130 + hit * 300 + k * 26, PI * 1.12, PI * 1.88, 20, Color(1, 1, 1, 0.8 - hit * 2), 7, true)
	# A light for every tap, or what they have to be
	var many: int = q.n if done or q.get("help", false) or q.how == "which" else taps
	var gap := 78.0
	for i in maxi(many, taps):
		var at := Vector2(p.x + (i - (maxi(many, taps) - 1) / 2.0) * gap, 214)
		var on: bool = i < taps or done or q.how == "which"
		if done and int(anim * 2.2) == i: at.y -= 14
		draw_circle(at, 32, Color("e9b23b") if on else Color(1, 1, 1, 0.45), true, -1, true)
		if done and q.sounds.size(): ink(self, q.letters[i], at, 40 if q.letters[i].length() == 1 else 30)
		elif on: Art.text(self, str(i + 1), at, 36, Art.INK)
