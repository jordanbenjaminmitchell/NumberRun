extends "res://tests/books.gd"
## Every reason for a wrong answer is true, never gives the answer away, and is spoken. Then a few are looked at in the real app.
## Run with: godot --headless --fixed-fps 60 --script tests/why.gd
var Y: GDScript
var K: GDScript
var keys := {}
var with := {}
var all_ := {}

func look(place: String, w: Dictionary, n: int, may: Array = []) -> void:
	all_[place] = all_.get(place, 0) + 1
	if w.is_empty(): return
	with[place] = with.get(place, 0) + 1
	keys[w.key] = keys.get(w.key, 0) + 1
	check(w.text != "" and w.lines.size() > 0, "%s says something" % place)
	for l in w.lines: check(have(l), "%s: no recording %s" % [place, l])
	# The right answer is not in the words, unless it is one of the numbers in the question
	var digits := RegEx.create_from_string("\\d+")
	for m in digits.search_all(w.text): check(int(m.get_string()) != n or int(m.get_string()) in may, "%s gives it away: %s (%d)" % [place, w.text, n])
	for l in w.lines: if l.begins_with("n_"): check(int(l.substr(2)) != n or int(l.substr(2)) in may, "%s says the answer: %s" % [place, w.lines])

func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = flat
	Y = load("res://scripts/Why.gd")
	K = load("res://scripts/k2/Kit.gd")
	facts()
	examples()
	await app_()
	print("reasons: ", keys)
	for p in all_: print("%s: %d of %d wrong answers have a reason" % [p, with.get(p, 0), all_[p]])
	check(with.times >= all_.times * 0.97 and with.flash >= all_.flash * 0.6 and with.story >= all_.story * 0.75, "most wrong answers have a reason")
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))

func facts() -> void:
	for l in range(1, 7): for salt in 40: for q in K.flash(l, salt):
		for v in q.answers: if v != q.n: look("flash", Y.sum(q.a, "+" if q.d > 0 else "-", absi(q.d), v), q.n, [q.a, absi(q.d)])
	var r := RandomNumberGenerator.new()
	for a in range(1, 11): for b in range(1, 11):
		for k in 12: for v in load("res://scripts/TimesKit.gd").choices(a, b, r): if v != a * b: look("times", Y.times(a, b, v), a * b, [a, b])
		for v in range(0, 121): if v != a * b: look("any times", Y.times(a, b, v), a * b, [a, b, v, a + 1, a - 1, b + 1, b - 1])
	for l in range(1, 7): for salt in 40: for q in K.story(l, salt):
		for v in q.answers: if v is int and v != q.n: look("story", Y.story(q, v), q.n, q.nums)
	for mode in ["num", "big", "times", "puz", "count", "lab"]: for page in 4: for k in 60:
		var q: Dictionary = load("res://scripts/Quiz.gd").make(mode, page, r)
		for i in q.choices.size(): if i != q.right:
			var w: Dictionary = Y.quiz(q, q.choices[i])
			if q.get("why_op", "") != "": look("battle", w, q.choices[q.right], [q.pic.a, absi(q.pic.d)] if q.why_op != "missing" else [q.pic.a, q.pic.a + 1, q.pic.a + q.pic.d])
	for a in range(0, 100): for b in range(0, 100):
		if a + b <= 120: for v in [a + b - 10, a + b + 10, a + b - 1, a + b + 1, absi(a - b), a, b]: if v != a + b and v >= 0: look("any add", Y.sum(a, "+", b, v), a + b, [a, b, maxi(a, b) + 1])
		if a >= b: for v in [a - b - 10, a - b + 10, a - b + 1, a - b - 1, a + b, b, a]: if v != a - b and v >= 0: look("any take away", Y.sum(a, "-", b, v), a - b, [a, b, a - 1])
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json"))
	for j in jobs: for l in jobs[j]: for q in l.rounds: if q.toy == "tale": for v in q.choices: if v != q.answer: look("town", Y.steps(q.sum, int(v)), int(q.answer))

## What the right words are for well known mistakes.
func examples() -> void:
	for e in [[Y.times(3, 4, 7), "You added 3 and 4. Make 3 groups of 4."], [Y.times(3, 4, 8), "That is 2 groups of 4. We need 3."], [Y.times(3, 4, 16), "That is 4 groups of 4. We need 3."], [Y.times(3, 4, 15), "That is 3 groups of 5. Every group has 4."], [Y.times(2, 5, 5), "That is 1 group of 5. We need 2."],
		[Y.sum(8, "+", 3, 5), "You took away. This sign says add."], [Y.sum(8, "+", 3, 10), "So close! You are on 8. The first hop goes to 9."], [Y.sum(3, "+", 8, 10), "So close! You are on 8. The first hop goes to 9."], [Y.sum(8, "-", 3, 11), "You added. This sign says take away."], [Y.sum(8, "-", 3, 6), "So close! You are on 8. The first hop goes to 7."],
		[Y.sum(8, "-", 1, 8), "Nothing went away yet. Take away 1."], [Y.sum(9, "-", 3, 3), "3 went away. How many are left?"], [Y.sum(27, "+", 5, 22), "You took away. This sign says add."], [Y.sum(27, "+", 6, 23), "The ones are right! There is one more ten."], [Y.sum(42, "-", 17, 35), "2 ones are not enough. Open a ten first."],
		[Y.sum(9, "+", 4, 31), "The numbers got turned around. Tens come first."], [Y.missing(5, 9, 14), "You added them. 9 is already everything."], [Y.missing(5, 9, 9), "9 is everything. How much is still missing?"], [Y.steps("12 \u2212 5 + 4 = 11", 7), "That is only the first part. Then one more thing happened."], [Y.steps("9 - 2 = 7", 11), "You added. In this story, some went away."]]:
		check(e[0].get("text", "") == e[1], "%s, not %s" % [e[1], e[0].get("text", "nothing")])
	for right in [Y.times(3, 4, 12), Y.sum(8, "+", 3, 11), Y.sum(8, "-", 3, 5), Y.missing(5, 9, 4), Y.steps("9 - 2 = 7", 7), Y.sum(5, "+", 5, 17)]: check(right.is_empty(), "no reason is needed, %s" % right)

func app_() -> void:
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	app.open("menu")
	await until("hub")
	app.play("numbers", "menu")
	await until("numbers")
	var m = app.screen
	# ---- Fact Birds: every miss with a reason shows one card, and the game goes on after it
	for size_ in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = size_
		m.open("act", {mode = "lab", level = 11})
		await frames(4)
		var s = m.screen
		var cards := 0
		for turn in 10:
			await hold(func(): return s.stage == "play", "the next bird")
			var i: int = range(3).filter(func(k): return k != s.q.right)[0]
			var w: Dictionary = Y.sum(s.q.a, "+" if s.q.d > 0 else "-", absi(s.q.d), s.q.answers[i])
			s.choose(i)
			check(s.slips > 0 and s.stage == "play", "a miss goes on")
			if w.size(): check(s.msg == w.text, "%s is written, not %s" % [w.text, s.msg])
			var tip: Array = s.get_children().filter(func(c): return c.get("reason") != null and not c.is_queued_for_deletion())
			if tip.size():
				await hold(func(): return tip[0].up, "the card opens")
				cards += 1
				await frames(30)
				check(not s.is_processing(), "the game waits")
				tip[0].close()
				await frames(2)
				check(s.is_processing(), "and goes on")
			s.choose(s.q.right)
			await frames(2)
			check(s.stage in ["pause", "win"], "the right answer still wins")
			if s.stage == "win" or s.round_i >= 6: break
		check(cards >= 1, "%d cards" % cards)
	# ---- the times tables
	m.open("times", {mode = "times", level = 19})
	await frames(4)
	var s = m.screen
	check(s.kind == "facts" and s.state == "ask", "a times table is asked")
	s.answer(s.a + s.b if s.a + s.b != s.n else s.n + s.b)
	check(s.msg.begins_with("You added") or s.msg.begins_with("That is") or s.msg.begins_with("So close"), "it says what happened: " + s.msg)
	await hold(func(): return s.get_children().any(func(c): return c.get("reason") != null and c.up), "with a card")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
