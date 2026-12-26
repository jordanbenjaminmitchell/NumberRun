extends "res://tests/k2.gd"
## The reading world: thousands of questions, every spoken line, and every level played with a finger, with a miss first and without.
## Run with: godot --headless --fixed-fps 60 --script tests/abc.gd [-- questions|play] [act=Train]
var Dic: GDScript

func acts() -> Array:
	Dic = load("res://siren/scripts/ReadKit.gd")
	return super()

func mine(m: String) -> bool: return m in Lv.READING

func seen_words() -> void:
	# Everything that can be read has a picture or a recording
	var d: Dictionary = load("res://scripts/k2/Abc.gd").data()
	for w in d.words: check(have("wd_" + w), "no recording for the word " + w)
	for c in d.key: check(have("sd_" + c) and ResourceLoader.exists("res://art/e_%s.png" % d.key[c]), "a sound and a picture for " + c)
	for l in d.slide: for w in l:
		check("".join(w.parts.map(func(p): return p[0])) == w.word and ResourceLoader.exists("res://art/e_%s.png" % w.word), w.word + " is made of its parts")
		for p in w.parts: check(p[1] == "" or have("sd_" + p[1]), "a sound for %s in %s" % [p[1], w.word])
	for k in d.rimes: for w in d.rimes[k]: check(w.ends_with(k) and have("rm_" + k) and ResourceLoader.exists("res://art/e_%s.png" % w), "%s ends with %s" % [w, k])
	var per := {}
	for t in d.tales:
		per[t.level] = per.get(t.level, 0) + 1
		check(have(t.say) and t.pages.size() >= 3 and (t.asks.size() >= 2 or t.order.size() == 3), t.name)
		for p in t.pages: check(have(p.say) and p.art.all(func(a): return ResourceLoader.exists("res://art/e_%s.png" % a)), t.name + ": " + p.text)
		for a in t.asks:
			for v in a.voices: check(have(v), "%s: no recording %s" % [t.name, v])
			if a.pics: for w in a.answers: check(ResourceLoader.exists("res://art/e_%s.png" % w), w)
		for o in t.order: check(have(o.say) and ResourceLoader.exists("res://art/%s.png" % o.art), o.text)
	check(per.size() == 6 and per.values().all(func(n): return n == 4), "four stories in every level, %s" % per)
	# Every letter can be written, and stays in its box
	for c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ":
		var pen: Array = load("res://scripts/k2/Abc.gd").pen(c)
		check(pen.size() in [1, 2, 3, 4], c + " has strokes")
		for s in pen: for p in s: check(p[0] >= -0.01 and p[0] <= 1.01 and p[1] >= 0.02 and p[1] <= 1.5, "%s stays in the box, %s" % [c, p])

# ---------------------------------------------------------------- is every question fair?
func family(w: String) -> String: return load("res://scripts/k2/Abc.gd").ends(w)

func true_train(id: String, level: int, r: Dictionary) -> void:
	if r.how == "order":
		var a: Array = r.row.duplicate()
		a.sort()
		must(a == r.row and r.row.size() == 5 and r.pile.size() == 5, id + " in order")
		for c in r.row: must(r.row.count(c) == 1 and c in r.pile, id + " once")
	else:
		must(r.answers[r.right] == r.want, id + " right")
		must(r.how != "find" or "lt_" + r.want in r.lines, id + " says it")
		if r.how == "row": for i in 4: must(r.row[i + 1].unicode_at(0) - r.row[i].unicode_at(0) == 1, id + " next door")
	must(r.up or level != 1, id + " big")

func true_sand(id: String, level: int, r: Dictionary) -> void:
	must((r.c == r.c.to_upper()) == (level < 4) and r.word != "", id + " size")

func true_bubbles(id: String, level: int, r: Dictionary) -> void:
	var c: String = r.answers[r.right]
	if level in [3, 4, 5]:
		must(r.word.substr(r.at, c.length()) == c, id + " sits in the word")
		for a in r.answers: must(a == c or r.word.substr(r.at, a.length()) != a, id + " only one")
	else: must(r.sound == c and "sd_" + c in r.lines, id + " says the sound")
	must(not (c in ["c", "k"] and "c" in r.answers and "k" in r.answers), id + " c and k sound the same")

func true_rhyme(id: String, level: int, r: Dictionary) -> void:
	match r.how:
		"pick": for i in r.answers.size(): must((family(r.answers[i]) == r.rime) == (i == r.right), id + " one rhyme")
		"odd": for i in r.answers.size(): must((family(r.answers[i]) == r.rime) == (i != r.right), id + " one that does not")
		"put": must(r.answers[r.right] == r.signs[0] + r.signs[1], id + " put together")
		"change":
			var w: String = r.answers[r.right]
			must(w == r.signs[1] + r.rime and r.sign == r.signs[0] + r.rime and w != r.sign, id + " changed")
		"all":
			must(r.good.size() >= 2 and r.pile.size() == 6 and not r.sign in r.pile, id + " six cards")
			for w in r.pile: must((family(w) == r.rime) == (w in r.good), id + " rhymes")

func true_drum(id: String, level: int, r: Dictionary) -> void:
	must(r.n >= 1 and r.n <= 5, id + " taps")
	if r.sounds.size(): must(r.sounds.size() == r.n and "".join(r.letters) == r.word, id + " sounds")
	else:
		var beats: Dictionary = Dic.data().beats
		must(r.word in beats[str(r.n)], id + " beats")
		if r.how == "which": for i in 3: must((r.answers[i] in beats[str(r.n)]) == (i == r.right), id + " only one")

func true_slide(id: String, _level: int, r: Dictionary) -> void:
	must(r.answers[r.right] == r.word and "".join(r.parts.map(func(p): return p[0])) == r.word, id + " word")
	for w in r.answers: must(ResourceLoader.exists("res://art/e_%s.png" % w), id + " picture")

func true_bake(id: String, level: int, r: Dictionary) -> void:
	must("".join(r.parts) == r.word, id + " parts")
	if level == 3:
		must(r.from.left(r.at) == r.word.left(r.at) and r.from.substr(r.at + 1) == r.word.substr(r.at + 1) and r.from != r.word, id + " one letter")
		for c in r.tray: must((r.word.left(r.at) + c + r.word.substr(r.at + 1) == r.word) == (c == r.parts[r.at]), id + " one way")
	else:
		var left: Array = r.tray.duplicate()
		for p in r.parts: left.erase(p)
		must(left.size() == r.tray.size() - r.parts.size(), id + " enough cookies")
		must(r.tray.size() <= 7, id + " room for the cookies")
	if r.sounds.size(): must(r.sounds.size() == r.parts.size() and r.sounds.all(have), id + " sounds")

func true_glow(id: String, _level: int, r: Dictionary) -> void:
	must(r.answers[r.right] == r.word and have("wd_" + Dic.key(r.word)), id + " word")
	for w in r.answers: must(w == r.word or not Dic.same_sound(w, r.word), id + " sounds the same")

func true_swipe(id: String, level: int, r: Dictionary) -> void:
	must(r.items.size() == 6 and r.items.filter(func(x): return x.to == 0).size() == 3, id + " three each")
	for x in r.items:
		must(have("wd_" + Dic.key(x.w)), id + " says " + x.w)
		if level == 1: must((x.w[0] == r.signs[0]) == (x.to == 0) and x.w[0] in r.signs, id + " first letter")
		if level == 2: must(x.w.ends_with(r.signs[x.to].substr(1)), id + " family")
		if level == 5: must(x.w.ends_with(["ed", "ing"][x.to]), id + " when")

func true_silly(id: String, _level: int, r: Dictionary) -> void:
	must(have(r.whole), id + " is read out")
	match r.how:
		"build":
			must(" ".join(r.row) == r.text and r.pile.size() == r.row.size() and r.pile != r.row and r.row.size() <= 9, id + " words")
			must(r.text[0] == r.text[0].to_upper() and r.text[-1] in ".?!", id + " looks like a sentence")
		"mark": must(r.answers[r.right] == ("?" if "sl_q" in r.whole else "."), id + " mark")
		"join": must(r.answers[r.right] in r.full, id + " joins")
		"right": for a in r.answers: must(a == r.text or a[0] != a[0].to_upper() or not a[-1] in ".?!", id + " one way")

func true_doit(id: String, level: int, r: Dictionary) -> void:
	must(r.jobs.size() == (2 if level == 6 else 1) and r.toys.size() == 3, id + " jobs")
	for j in r.jobs:
		must(have(j.say) and j.text.ends_with("."), id + " is read out")
		for w in j.text.trim_suffix(".").split(" "): must(have("wd_" + w.to_lower()), id + ": no recording for " + w)
		if j.do == "ball": must(j.color in r.balls and r.balls.count(j.color) == 1, id + " one ball")
		else: must(j.what in r.toys, id + " toy")

func true_monster(id: String, level: int, r: Dictionary) -> void:
	if r.how == "all":
		must(r.pile.size() == 6 and r.good.size() == 3, id + " six cards")
		var of: Dictionary = Dic.data().groups.filter(func(g): return g.name == r.sign)[0]
		for w in r.pile: must((w in of.words) == (w in r.good), id + " belongs")
	elif level == 6: must(r.answers.size() == 3, id + " three")

func true_storytime(id: String, _level: int, r: Dictionary) -> void:
	if r.how == "order": must(r.pile.size() == 3 and r.pile != [0, 1, 2], id + " mixed")
	else:
		must(r.voices.size() == 3 and r.voices.values().all(have), id + " is read out")

# ---------------------------------------------------------------- with a finger
func choose_it(a, wrong: bool) -> void:
	if wrong:
		await press(a, (a.q.right + 1) % a.q.answers.size())
		await calm(a)
	await press(a, a.q.right)

## The button in the box that stands for number i, when some are already gone.
func nth(a, i: int, used: Array) -> void: await press(a, i - used.filter(func(k): return k < i).size())

func do_train(a, wrong: bool) -> void:
	if a.q.how != "order":
		await choose_it(a, wrong)
		return
	if wrong:
		await nth(a, a.q.pile.find(a.q.row[3]), [])
		await calm(a)
	for c in a.q.row:
		await nth(a, a.q.pile.find(c), a.used)
		await frames(3)

func do_sand(a, wrong: bool) -> void:
	if wrong:
		await touch(a, a.at(0, 0), true)
		for i in 14: await slide(a, a.at(0, 0) + Vector2(a.size.x * 0.05 * i, 0).rotated(-1.2 if a.at(0, 40).y > a.at(0, 0).y else 1.2))
		await touch(a, Vector2(900, 600), false)
		await calm(a, ["play"])
	for s in a.paths.size():
		await touch(a, a.at(s, 0) + Vector2(5, 6), true)
		var f := 0.0
		while f <= a.long(s) and a.stroke == s:
			await slide(a, a.at(s, f) + Vector2(sin(f * 0.1), cos(f * 0.13)) * 9)
			f += 18
		await slide(a, a.at(s, a.long(s)))
		await touch(a, a.at(s, a.long(s)), false)
		check(a.stroke == s + 1 or a.stage != "play", "%s: stroke %d is done, at %d" % [a.q.c, s, a.stroke])

func do_bubbles(a, wrong: bool) -> void:
	await frames(60)
	if wrong:
		await at(a, a.bubble_at((a.q.right + 1) % a.q.answers.size()))
		await calm(a)
	await at(a, a.bubble_at(a.q.right))

func do_rhyme(a, wrong: bool) -> void:
	if a.q.how != "all":
		await choose_it(a, wrong)
		return
	if wrong:
		for i in 6: if not a.q.pile[i] in a.q.good:
			await nth(a, i, [])
			break
		await calm(a)
	for i in 6: if a.q.pile[i] in a.q.good:
		await nth(a, i, a.got)
		await frames(3)

func do_drum(a, wrong: bool) -> void:
	if a.q.how == "which":
		await choose_it(a, wrong)
		return
	if wrong:
		for i in a.q.n + 1: await at(a, a.drum_at())
		await named(a, "Done")
		await calm(a)
	for i in a.q.n: await at(a, a.drum_at())
	check(a.taps == a.q.n, "the drum hears every tap")
	await named(a, "Done")

func do_slide(a, wrong: bool) -> void:
	var p: Vector2 = a.sled() - Vector2(0, 30)
	await touch(a, p, true)
	for i in 400:
		if a.asked: break
		p.x += 9
		await slide(a, p)
	await touch(a, p, false)
	check(a.asked, "the sled gets to the bottom of %s, at %.1f" % [a.q.word, a.at])
	await frames(4)
	await choose_it(a, wrong)

func do_bake(a, wrong: bool) -> void:
	if wrong:
		for i in a.q.tray.size(): if a.q.tray[i] != a.q.parts[a.need()]:
			await nth(a, i, [])
			break
		await calm(a)
	for k in (1 if a.only_one() else a.q.parts.size()):
		for i in a.q.tray.size(): if not i in a.put and a.q.tray[i] == a.q.parts[a.need()]:
			await nth(a, i, a.put)
			break
		await frames(3)

func do_glow(a, wrong: bool) -> void:
	if wrong:
		await at(a, a.bug_at((a.q.right + 1) % a.q.answers.size()))
		await calm(a)
	await at(a, a.bug_at(a.q.right))

func do_swipe(a, wrong: bool) -> void:
	if wrong:
		await at(a, a.basket_at(1 - a.q.items[0].to))
		await calm(a)
		# The Remember card can still be on its way
		for k in 1200:
			await put_away()
			await process_frame
			if not a.get_children().any(func(c): return c.get("up") != null and not c.is_queued_for_deletion()): break
	for i in a.q.items.size():
		await frames(20)
		var to: int = a.q.items[i].to
		if i % 2:
			await touch(a, a.card_at(), true)
			for k in 12: await slide(a, a.card_at() + Vector2((to * 2 - 1) * 15, 0))
			await touch(a, a.card_at() + Vector2((to * 2 - 1) * 15, 0), false)
		else: await at(a, a.basket_at(to))
		check(a.k == i + 1, "card %d is in a basket, %d" % [i, a.k])

func do_silly(a, wrong: bool) -> void:
	match a.q.how:
		"build":
			if wrong:
				for i in a.q.pile.size(): if a.q.pile[i] != a.q.row[0]:
					await nth(a, i, [])
					break
				await calm(a)
			for w in a.q.row:
				for i in a.q.pile.size(): if not i in a.up and a.q.pile[i] == w:
					await nth(a, i, a.up)
					break
				await frames(3)
		"right":
			if wrong:
				await at(a, a.strip_at((a.q.right + 1) % a.q.answers.size()).get_center())
				await calm(a)
			await at(a, a.strip_at(a.q.right).get_center())
		_: await choose_it(a, wrong)

func do_doit(a, wrong: bool) -> void:
	if wrong:
		var j: Dictionary = a.j()
		if j.do == "ball": await at(a, a.ball_at((a.q.balls.find(j.color) + 1) % 4))
		elif j.do == "put":
			var i: int = a.toys().find_custom(func(x): return x.w == j.what)
			await carry(a, i, "on" if j.where != "on" else "under")
		else: await at(a, a.toy_at(1) - Vector2(0, 40))
		await calm(a)
	for n in a.q.jobs.size():
		var j: Dictionary = a.j()
		match j.do:
			"ball": await at(a, a.ball_at(a.q.balls.find(j.color)))
			"size": await at(a, a.toy_at(a.toys().find_custom(func(x): return x.w == j.what and x.big == j.size)) - Vector2(0, 40))
			"many":
				var many := 0
				for i in a.toys().size(): if a.toys()[i].w == j.what and many < j.n:
					many += 1
					await at(a, a.toy_at(i) - Vector2(0, 40))
				await named(a, "Done")
			"put": await carry(a, a.toys().find_custom(func(x): return x.w == j.what), j.where)
		await frames(4)

func carry(a, i: int, to: String) -> void:
	var from: Vector2 = a.toy_at(i) - Vector2(0, 50)
	var b: Rect2 = a.box_at()
	var end: Vector2 = {"in": b.get_center(), "on": Vector2(b.get_center().x, b.position.y - 40), "under": Vector2(b.get_center().x, b.end.y + 50), "next to": Vector2(b.position.x - 70, b.end.y + 20)}[to]
	await touch(a, from, true)
	for k in 12: await slide(a, from.lerp(end, (k + 1) / 12.0))
	await touch(a, end, false)

func do_monster(a, wrong: bool) -> void:
	if a.q.how != "all":
		await choose_it(a, wrong)
		return
	if wrong:
		for i in 6: if not a.q.pile[i] in a.q.good:
			await nth(a, i, [])
			break
		await calm(a)
	for i in 6: if a.q.pile[i] in a.q.good:
		await nth(a, i, a.got)
		await frames(3)

func do_storytime(a, wrong: bool) -> void:
	for i in 8:
		if a.page < 0: break
		await press(a, a.box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion()).size() - 1)
		await frames(6)
	check(a.page < 0, "the story comes to its end")
	if a.q.how == "order":
		if wrong:
			await at(a, a.order_at(a.q.pile.find(2)))
			await calm(a)
		for n in 3:
			await at(a, a.order_at(a.q.pile.find(n)))
			await frames(3)
		return
	if wrong:
		await press(a, (a.q.right + 1) % 3)
		await calm(a)
		await press(a, 3)
		await frames(5)
		check(a.page == 0, "looking back opens the story")
		for i in 8:
			if a.page < 0: break
			await press(a, a.box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion()).size() - 1)
			await frames(6)
	await press(a, a.q.right)
