extends "res://tests/books.gd"
## Sounds in order: no word comes before its sounds, children move on when they are ready, and the little books are read with a finger.
## Run with: godot --headless --fixed-fps 60 --script tests/phonics.gd
var P: GDScript
var A: GDScript
var W: GDScript

func at_step(n: int) -> void:
	if save.cfg.has_section("phonics"): save.cfg.erase_section("phonics")
	save.cfg.set_value("phonics", "step", n)

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = flat
	P = load("res://scripts/Phonics.gd")
	A = load("res://scripts/k2/Abc.gd")
	W = load("res://scripts/Way.gd")
	order()
	growing()
	path_()
	if not "quick" in OS.get_cmdline_user_args(): await books_()
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))

## Every word that is asked is made of sounds from this step or earlier ones.
func order() -> void:
	var d: Dictionary = A.data()
	check(d.steps.size() == P.LAST and P.NAMES.size() == P.LAST, "nineteen steps")
	check(P.step() == 1, "a new child starts at the beginning")
	for l in 6: for w in d.slide[l] + d.more[l]:
		check(w.step >= P.BANDS[l][0] and w.step <= P.BANDS[l][1], w.word + " is in its level")
		check(have("wd_" + w.word), "a recording of " + w.word)
		for p in w.parts:
			check(p[1] == "" or have("sd_" + p[1]), "the sound of " + p[0])
			if p[1] != "": check(P.step_of(p[0]) <= w.step, "%s is taught before %s" % [p[0], w.word])
	var seen := {}
	for n in range(1, P.LAST + 1):
		at_step(n)
		for l in range(1, 7):
			var ok: Array = P.letters(P.top(l))
			for salt in 30:
				var got: Array = A.slide(l, salt)
				check(got.size() == 4 and got.map(func(q): return q.word).all(func(w): return got.filter(func(q): return q.word == w).size() == 1), "four different words at step %d level %d" % [n, l])
				for q in got:
					seen[q.word] = true
					check(q.step <= P.top(l), "%s waits for its turn at step %d" % [q.word, n])
					for v in q.get("hello", []): check(have(v), v)
				if salt == 0 and got[0].step == P.top(l) and not n in [12, 13]: check(got[0].step in [12, 13] or got[0].has("hello"), "new letters are shown first, step %d level %d" % [n, l])
				if l in [1, 2, 4, 5]: for q in A.bake(l, salt):
					check(q.step <= maxi(P.top(l), P.top(3) if l == 4 else 0), "%s is spelled in time" % q.word)
					if l < 3: for c in q.tray: check(c in ok or n < 3 and c in P.letters(3), "the cookie %s was taught at step %d" % [c, n])
				if l < 3: for q in A.bubbles(l, salt): check(q.answers[q.right] in ok, "the bubble %s was taught" % q.key)
	check(seen.size() > 100, "%d different words to slide down" % seen.size())

## Five good answers open the next step. Many misses go back one.
func growing() -> void:
	at_step(1)
	for n in range(1, P.LAST):
		var tries := 0
		while P.step() == n and tries < 20:
			P.note(n, true)
			tries += 1
		check(P.step() == n + 1 and tries == 5, "step %d opens after %d answers" % [n + 1, tries])
	for i in 9: P.note(P.LAST, true)
	check(P.step() == P.LAST, "and the last one stays")
	at_step(5)
	for r in [1, 0, 0, 1, 0, 0]: P.note(5, r == 1)
	check(P.step() == 4, "a hard time goes back one step")
	for r in [1, 1, 1, 1, 1]: P.note(4, r == 1)
	check(P.step() == 5, "and forward again")
	for r in [1, 0, 1, 0, 1, 0, 1, 0, 1, 0]: P.note(5, r == 1)
	check(P.step() == 5, "half right stays")
	P.note(2, false)
	P.note(2, false)
	check(P.step() == 5, "old words do not take anything away")
	# Somebody who was already sliding keeps their place
	var c := ConfigFile.new()
	check(P.step(c) == 1, "nothing yet")
	for l in [1, 2, 3]: c.set_value("stars", Lv_key(l), 3)
	check(P.step(c) == 12, "three levels of stars begin at step 12, %d" % P.step(c))

func Lv_key(l: int) -> String: return load("res://scripts/Levels.gd").star_key("word", l)

## My Path only sends a child to words that they have the sounds for.
func path_() -> void:
	seed(5)
	for who in ["little", "middle", "big"]:
		var c := ConfigFile.new()
		W.start(c, who)
		var was := 0
		var rode := 0
		for trip in 60:
			for s in 5:
				var n: Dictionary = W.now(c, true)
				if n.has("mode") and n.mode == "word" and n.level <= 12:
					check(P.gap(c, "word", (n.level - 1) / 6, (n.level - 1) % 6 + 1) <= 0, "%s: word level %d fits step %d" % [who, n.level, P.step(c)])
					rode += 1
					for k in 4: P.note(P.top((n.level - 1) % 6 + 1, P.step(c)), randf() < 0.9, c)
					save_star(c, n)
				elif n.has("mode"): save_star(c, n)
				check(P.step(c) >= was - 1, "no big steps back")
				was = P.step(c)
				W.finish(c, 3, "2026-01-01")
			W.next_leg(c)
		print(who, ": ", rode, " word stops, ends on step ", P.step(c))
		check(rode > 3, "%s gets words to sound out" % who)

func save_star(c: ConfigFile, n: Dictionary) -> void:
	c.set_value("stars", load("res://scripts/Levels.gd").star_key(n.mode, n.level), 3)
	W.learn(c, n.mode, n.level, 3)

func books_() -> void:
	var B: GDScript = load("res://scripts/Books.gd")
	var all: Array = B.list()
	var mine: Array = range(all.size()).filter(func(n): return all[n].has("own"))
	check(mine.size() == 13, "thirteen little books")
	for n in mine:
		check(have("bt_%d" % n), "title %d" % n)
		var asks := 0
		for i in all[n].pages.size():
			var p: Dictionary = all[n].pages[i]
			var id := "bk_%d_%d" % [n, i]
			check(have(id) and B.times.get(id, []).size() == p.text.split(" ").size(), id + " is read and lights up")
			check(p.cuts.size() == p.text.split(" ").size(), id + " has sounds for every word")
			for k in p.cuts.size():
				var w: String = p.text.split(" ")[k]
				check(have("wd_" + load("res://scripts/Reader.gd").slug(w)), "word " + w)
				var letters := w.to_lower()
				for x in ".,!?": letters = letters.replace(x, "")
				if p.cuts[k].size(): check("".join(p.cuts[k].map(func(q): return q[0])) == letters, "%s is cut right, %s" % [w, p.cuts[k]])
				else: check(letters in all[n].heart, w + " is a word to know by heart")
				for q in p.cuts[k]:
					check(q[1] == "" or have("sd_" + q[1]) and P.step_of(q[0]) <= int(all[n].step), "%s in %s was taught before book %d" % [q[0], w, n])
			for a in p.art: check(ResourceLoader.exists("res://art/%s.png" % B.art(a[0])), "picture %s" % a[0])
			if p.has("ask"):
				asks += 1
				check(have("bq_%d_%d" % [n, i]) and p.answers.size() == 3, "question " + id)
				for a in p.answers: check(have("wd_" + a) and ResourceLoader.exists("res://art/e_%s.png" % a), "answer " + a)
		check(asks == 3, "three questions in " + all[n].name)

	# ---- which book is next
	at_step(1)
	check(P.book() == -1, "no book before the first sounds")
	for n in mine:
		at_step(int(all[n].step))
		check(P.book() == n, "%s is next at step %d" % [all[n].name, all[n].step])
		save.cfg.set_value("books", str(n), 3)
	at_step(19)
	check(P.book() == -1, "all of them are read")
	save.cfg.erase_section("books")

	# ---- reading them
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]
	for turn in mine.size():
		var n: int = mine[turn]
		root.size = sizes[turn % 4]
		app.open("menu")
		await until("hub")
		app.open("books")
		await until("books")
		await frames(8)
		var b = app.screen
		await press(b, "I can read")
		await frames(4)
		check(b.own and buttons(b).size() == 13 + 2 + 2 + 2, "%d buttons on the shelf" % buttons(b).size())
		await press(b, all[n].name)
		for i in all[n].pages.size():
			var p: Dictionary = all[n].pages[i]
			check(b.state == "mine" and b.i == i, "page %d of %s is for the child, %s" % [i, all[n].name, b.state])
			await frames(4)
			inside(b, "%s page %d" % [all[n].name, i])
			check(b.words.size() == p.cuts.size(), "all words are on the page")
			for w in b.words: check(b.text_box().encloses(w.at), "%s fits in the box" % w.s)
			if i == 1:
				check(not snd.now.begins_with("bk_"), "nobody reads it for the child")
				# Every sound of a word, then the word
				var k: int = b.words.size() - 1
				await tap(b.get_global_transform_with_canvas() * b.words[k].at.get_center())
				check(b.sounding == k, "a tapped word is sounded out")
				if p.cuts[k].size():
					var most := [-1]
					await hold(func():
						if b.step < 99: most[0] = maxi(most[0], b.step)
						return b.step == 99, "the whole word comes last")
					check(most[0] >= p.cuts[k].filter(func(q): return q[1] != "").size() - 1, "every sound lights up, %d of %s" % [most[0], p.cuts[k]])
				await hold(func(): return b.sounding < 0, "and it is quiet again")
			await press(b, "I read it!")
			check(b.state == "read", "now the voice reads")
			if i == 0: await hold(func(): return snd.now == "bk_%d_0" % n, "page 0 is read out")
			elif turn == 0: await hold(func(): return b.state != "read", "it goes on by itself")
			if b.state == "read": await tap(middle(buttons(b)[-1]))
			await frames(3)
			if p.has("ask"):
				check(b.state == "ask", "a question on page %d" % i)
				inside(b, "%s question %d" % [all[n].name, i])
				await tap(middle(buttons(b)[2 + b.choices.find(p.answers[0])]))
				await frames(3)
			check(b.state == "done", "page %d is done, %s" % [i, b.state])
			await press(b, "Next" if i < all[n].pages.size() - 1 else "The end")
			await frames(3)
		check(b.state == "end" and B.stars(n) == 3, "%s is read" % all[n].name)
		await press(b, "Books")
		await frames(3)
		check(b.state == "shelf" and b.own, "back to the same shelf")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
