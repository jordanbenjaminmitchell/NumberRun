extends "res://scripts/k2/ReadAct.gd"
## Two Baskets: every card goes in one of two baskets. Tap a basket, or push the card.
var k := 0                   # the card that is out
var in_: Array = [[], []]
var off := 0.0               # how far the card is pushed
var held := false
var from_x := 0.0
var fly := 9.0
var last := {}
func recipe() -> Array: return Kit.swipe((level - 1) % 6 + 1, salt)
func fact() -> String: return "sorting words"
func words() -> String: return {sp_first = "Which sound comes first?", sp_family = "Look at the end of the word", sp_vowel = "Which one sounds the same?", sp_when = "Yesterday, or right now?", sp_many = "Just one, or more?", sp_thing = "A thing, or something you do?"}[q.line]
func ask_lines() -> Array: return q.lines + ([say(q.items[k].w)] if k < q.items.size() else [])
func fresh_round() -> void:
	k = 0
	in_ = [[], []]
	off = 0
	held = false
	fly = 9
func basket_at(s: int) -> Vector2: return Vector2(lerpf(left(), size.x - 44, 0.17 + s * 0.66), ground - 70)
func card_at() -> Vector2: return Vector2(center() + off, 320)
func spots() -> Array:
	if stage != "play": return []
	return [[basket_at(0) - Vector2(0, 40), Vector2(160, 150), 0], [basket_at(1) - Vector2(0, 40), Vector2(160, 150), 1], [card_at(), Vector2(130, 120), 2]]
func touch(w: Variant) -> void:
	if w == 2:
		held = true
		from_x = finger.x - off
		return
	drop(w)
func moved(p: Vector2) -> void: if held and stage == "play": off = clampf(p.x - from_x, -340, 340)
func let_go(_p: Vector2) -> void:
	if not held: return
	held = false
	if absf(off) > 110: drop(int(off > 0))
	else:
		if absf(off) < 12: Sound.say([say(q.items[k].w)])
		off = 0
func drop(s: int) -> void:
	if stage != "play" or k >= q.items.size() or fly < 0.25: return
	var it: Dictionary = q.items[k]
	if it.to != s:
		off = 0
		miss([say(it.w), "sp_no"], "Try the other basket.", {sp_first = "first", sp_family = "rhyme"}.get(q.line, ""))
		return
	last = {w = it.w, from = card_at(), s = s}
	in_[s].append(it.w)
	fly = 0
	off = 0
	k += 1
	Sound.play("thud", 1.3)
	if k == q.items.size():
		cheer([], 2.0)
		return
	Sound.say(["yes%d" % (k % 3)] if k == 3 else [])
	Sound.add([say(q.items[k].w)])
func _process(d: float) -> void:
	super(d)
	fly += d
func face(p: Vector2, w: String, s := 1.0) -> void:
	card(p, Vector2(230, 200) * s, "" if q.pics else w, w if q.pics and Abc.has_pic(w) else "")
func draw_swipe() -> void:
	for s in 2:
		var b := basket_at(s)
		var near: bool = held and (off > 110 if s == 1 else off < -110)
		Art.shadow(self, b + Vector2(0, 66), 260)
		for i in in_[s].size(): if not (fly < 0.45 and last.get("s", -1) == s and i == in_[s].size() - 1):
			var p := b + (Vector2((i - 1) * 74, -78 - i % 2 * 14) if q.pics else Vector2(0, -80 - i * 46))
			if q.pics: pic(self, in_[s][i], p, 70)
			else:
				Art.panel(self, Rect2(p - Vector2(80, 22), Vector2(160, 42)), Art.CREAM)
				ink(self, in_[s][i], p, fit_px(in_[s][i], 140, 32))
		draw_texture_rect(Art.pic("basket"), Rect2(b - Vector2(140, 60 + (10 if near else 0)), Vector2(280, 140)), false)
		var sign_: String = q.signs[s]
		var w := maxf(wide(sign_, 44) + 40, 100)
		var c := b + Vector2(0, 28)
		if q.sign_pics:
			Art.panel(self, Rect2(c - Vector2(100, 44), Vector2(200, 88)), Color("f6d68a"))
			pic(self, sign_, c - Vector2(56, 0), 72)
			ink(self, sign_, c + Vector2(38, 0), 40)
		else:
			w = minf(w, 270)
			Art.panel(self, Rect2(c - Vector2(w / 2, 36), Vector2(w, 72)), Color("f6d68a"))
			ink(self, sign_, c, fit_px(sign_, w - 24, 48))
	if fly < 0.45 and not last.is_empty():
		var u := fly / 0.45
		face(last.from.lerp(basket_at(last.s) - Vector2(0, 80), u) - Vector2(0, sin(u * PI) * 60), last.w, 1 - u * 0.6)
	if k < q.items.size():
		for i in mini(2, q.items.size() - k - 1): Art.panel(self, Rect2(Vector2(center() - 115 + (i + 1) * 10, 220 + (i + 1) * 10), Vector2(230, 200)), Color("e7dcc2"))
		face(card_at() + Vector2(0, sway(0, 4) if not held else 0.0), q.items[k].w)
		for s in [-1, 1]:
			var a := Vector2(center() + s * 172, 320)
			draw_colored_polygon(PackedVector2Array([a + Vector2(s * 30, 0), a + Vector2(0, -26), a + Vector2(0, 26)]), Color(Art.INK, 0.45))
