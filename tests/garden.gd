extends "res://tests/fingers.gd"
## My Garden, what counts as knowing something, and saves that can not lose anybody.
## Run with: godot --headless --fixed-fps 60 --script tests/garden.gd
var K: GDScript
var F: GDScript
var W: GDScript
var T: GDScript
var L: GDScript

func have(line: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % line)

func answers(c: ConfigFile, code: String, list: Array, day: int, part := "know") -> void:
	for v in list: K.note(c, code, v == 1, part, day)

# ---------------------------------------------------------------- what counts as knowing
func rules() -> void:
	var c := ConfigFile.new()
	check(K.state(c, "K.CC.1") == "none", "nothing asked yet")
	answers(c, "K.CC.1", [1, 1, 1], 100)
	check(K.state(c, "K.CC.1") == "new", "three right is too early to say")
	answers(c, "K.CC.1", [1, 1, 1, 1, 1, 1, 1], 100)
	check(not K.known(K.state(c, "K.CC.1")) and K.state(c, "K.CC.1") == "close", "one day is never enough")
	answers(c, "K.CC.1", [1], 101)
	check(K.state(c, "K.CC.1") == "solid", "a second day makes it known")
	check(not K.thirsty(c, "K.CC.1", "know", 103) and K.thirsty(c, "K.CC.1", "know", 104), "asked again after three days")
	answers(c, "K.CC.1", [0], 102)
	check(K.state(c, "K.CC.1") == "solid", "one slip does not take it away")
	answers(c, "K.CC.1", [1, 1, 1], 104)
	check(K.card(c, "K.CC.1").step == 2 and not K.thirsty(c, "K.CC.1", "know", 110) and K.thirsty(c, "K.CC.1", "know", 111), "then after a week")
	answers(c, "K.CC.1", [1, 0, 1], 111)
	check(K.state(c, "K.CC.1") == "strong" and K.thirsty(c, "K.CC.1", "know", 132), "two of three is enough, and then three weeks")
	answers(c, "K.CC.1", [0, 0], 140)
	check(K.state(c, "K.CC.1") == "shaky" and K.waiting(c, 500).is_empty(), "forgotten things go back to practice")
	answers(c, "K.CC.1", [1, 1, 1, 1, 1, 1, 1], 141)
	check(K.known(K.state(c, "K.CC.1")), "and can be earned again, %s" % K.card(c, "K.CC.1"))
	# Two misses close together take it away between checks as well
	answers(c, "K.CC.2", [1, 1, 1, 1], 100)
	answers(c, "K.CC.2", [1, 1, 1, 1], 101)
	check(K.known(K.state(c, "K.CC.2")), "known")
	answers(c, "K.CC.2", [0, 0], 102)
	check(not K.known(K.state(c, "K.CC.2")), "two misses in a row are a sign")
	# Answers from before the update count as one old day
	c.set_value("std", "1.OA.1", [1, 1, 1, 1, 1, 1])
	check(not K.known(K.state(c, "1.OA.1")) and K.state(c, "1.OA.1") == "close", "old marks are nearly there")
	answers(c, "1.OA.1", [1, 1], 100)
	check(K.known(K.state(c, "1.OA.1")), "and two more finish the job")
	answers(c, "8+5", [1, 1], 100, "knowfact")
	answers(c, "8+5", [1, 1], 103, "knowfact")
	check(K.known(K.state(c, "8+5", "knowfact")) and K.state(c, "8+5") == "none", "facts have a list of their own")
	check(K.day_number("2026-12-31") + 1 == K.day_number("2027-01-01") and K.day_number("2027-03-15") - K.day_number("2027-03-14") == 1, "days follow each other")

# ---------------------------------------------------------------- questions for every skill
func skills() -> Array: return load("res://scripts/Patch.gd").codes()

func questions() -> void:
	var G = load("res://scripts/Grown.gd")
	check(skills().size() == 128, "128 skills, %d" % skills().size())
	for code in skills():
		check(F.can(code), code + " can be asked")
		check(have("ui_" + load("res://scripts/Reader.gd").slug(G.plain(code))), "the name of %s is spoken" % code)
		if not F.QUIZ.has(code): continue
		for salt in 25:
			var list: Array = F.quiz(code, salt)
			check(list.size() == 3 and list.all(func(q): return list.count(q) == 1), code + ": three different questions")
			for q in list:
				check(q.right >= 0 and q.right < q.choices.size() and q.choices.size() >= 2, "%s has its answer, %s" % [code, q.text])
				for v in q.choices: check(q.choices.count(v) == 1, "%s: %s twice" % [code, v])
				check(q.std == [code], code + " counts for itself")
				for l in q.lines + q.why_lines: check(have(l), "%s: no recording of %s" % [code, l])
				if q.draw == "tool": for v in q.choices: check(ResourceLoader.exists("res://art/tool_%s.png" % v), "tool " + v)
				if q.draw == "pic": for v in q.choices: check(ResourceLoader.exists("res://art/e_%s.png" % v), "picture " + v)
	var c := ConfigFile.new()
	var was := ""
	for i in 40:
		var w: Dictionary = F.pick(c, "K.OA.4")
		check(F.name_of(w) != was, "a different kind of question every time")
		was = F.name_of(w)
		F.remember(c, w)
	# The one that needs it most
	check(F.next(ConfigFile.new()) == "", "nothing to water yet")
	answers(c, "K.CC.3", [1, 1, 1, 1], K.now() - 9)
	answers(c, "K.CC.3", [1, 1, 1, 1], K.now() - 8)
	answers(c, "K.OA.1", [1, 1, 1, 1, 1], K.now() - 1)
	answers(c, "K.G.2", [1, 0, 0], K.now() - 1)
	check(F.next(c) == "K.CC.3", "a thirsty plant comes first, not %s" % F.next(c))
	check(F.next(c, "K.CC.3") == "K.OA.1", "then what is nearly known, not %s" % F.next(c, "K.CC.3"))
	W.start(c, "little")
	c.set_value("path", "i", 1)
	var stop: Dictionary = W.now(c)
	check(stop.get("focus", "") == "K.CC.3" and stop.kind == "again", "the path stops at a thirsty plant, %s" % stop)
	var other: Dictionary = W.swap(c)
	check(not other.has("focus") and other.has("mode"), "something else is not the garden")

# ---------------------------------------------------------------- nobody gets lost
func saves() -> void:
	save.earn(100 - save.earned())
	var had: int = T.stars()
	var code: String = save.to_code()
	var id: int = save.from_code(code)
	check(id > 0 and T.stars() == had, "a copied player brings no new stars to town: %d, then %d" % [had, T.stars()])
	save.remove_player(id)
	check(T.stars() == had, "and takes none away, %d" % T.stars())
	id = save.from_code(code)
	save.switch_to(id)
	save.earn(7)
	check(T.stars() == had + 7, "new stars count")
	save.switch_to(1)
	save.remove_player(id)
	check(T.stars() == had + 7, "they stay when the player leaves")
	# A new phone gets the town with the stars it had left, also when two players move
	for k in 40: if T.stars() > 60: T.pay(20)
	var left: int = T.stars()
	T.start(0, "house1")
	left = T.stars()
	code = save.to_code()
	var keep: ConfigFile = T.file
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE + ".bak"))
	T.forget()
	save.cfg.set_value("fam", "moved", save.earned())
	id = save.from_code(code)
	check(T.built() == ["house1"], "the town moved, %s" % [T.built()])
	check(T.stars() == maxi(left, T.GIFT), "with %d stars left, not %d" % [left, T.stars()])
	var two: int = save.from_code(code)
	check(T.stars() == maxi(left, T.GIFT), "only once, %d" % T.stars())
	save.remove_player(two)
	save.remove_player(id)
	save.cfg.set_value("fam", "moved", 0)
	T.file = keep
	T.write()
	# The list of players is damaged, and so is its copy
	id = save.add_player(4, "Ezra")
	save.switch_to(id)
	save.earn(3)
	save.switch_to(1)
	for p in [save.LIST, save.LIST + ".bak"]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("")
		f.close()
	save.people = ConfigFile.new()
	save.read_file(save.people, save.LIST)
	save.find_lost()
	check(save.players() == [1, id], "both are back, %s" % [save.players()])
	check(save.name_of(id) == "Ezra" and save.face(id) == 4 and save.name_of(1) == "Liam" and save.call_of(1) == "liam", "with their names and faces")
	save.people.set_value("now", "id", 1)
	save.keep_list()
	save.remove_player(id)
	save.find_lost()
	check(save.players() == [1], "somebody who was removed stays away")
	# Two switches in Siren City used to write the list the quick way
	for p in ["res://siren/scripts/GameManager.gd", "res://siren/scripts/MusicManager.gd"]: check(not "people.save(" in FileAccess.get_file_as_string(p), p + " saves the safe way")

## Things that must not give credit for knowing something.
func credit() -> void:
	var J = load("res://siren/scripts/ReadJob.gd")
	save.cfg.erase_section("words") if save.cfg.has_section("words") else null
	J.learn({slips = 0, toy = "read", lines = ["The dog is under the box."]})
	check(J.times_read("the") == 0, "a story that is read aloud teaches no words by itself")
	J.learn({slips = 0, toy = "drive", word = "the", helped = true})
	check(J.times_read("the") == 0, "neither does the pointing hand")
	J.learn({slips = 0, toy = "drive", word = "the"})
	check(J.times_read("the") == 1, "reading it does")
	var M = load("res://siren/scripts/Mission.gd")
	save.cfg.set_value("std", "1.NBT.3", [])
	M.round_done({at = 0, rounds = [{std = "1.NBT.3", slips = 0, helped = true}]})
	check(save.std("1.NBT.3").is_empty(), "help is not proof")
	M.round_done({at = 0, rounds = [{std = "1.NBT.3", slips = 0}]})
	check(save.std("1.NBT.3") == [1], "without help it is")
	var before: int = save.std("2.OA.4").size()
	save.add_stars("times", 9, 2)
	check(L.act("times", 9) == "" and save.std("2.OA.4").size() == before and save.std("3.OA.7").all(func(v): return v == 1), "a level with misses does not count as known")
	# The first letter alone never gives a firefly word away
	var Kit = load("res://scripts/k2/Abc.gd")
	for l in range(1, 7):
		var alone := 0
		var n := 0
		for salt in 200:
			for q in Kit.glow(l, salt):
				n += 1
				if q.answers.filter(func(w): return w[0].to_lower() == q.word[0].to_lower()).size() < 2: alone += 1
		print("Firefly Words %d: first letter is enough in %d of %d" % [l, alone, n])
		check(alone * 20 < n, "Firefly Words %d needs more than the first letter, %d of %d" % [l, alone, n])
	# The copy of a save survives a damaged file, twice
	var c := ConfigFile.new()
	c.set_value("a", "b", 1)
	for k in 2: save.write_file(c, "user://twice.cfg")
	FileAccess.open("user://twice.cfg", FileAccess.WRITE).close()
	var d := ConfigFile.new()
	save.read_file(d, "user://twice.cfg")
	check(d.get_value("a", "b", 0) == 1, "back from the copy")
	save.write_file(d, "user://twice.cfg")
	var e := ConfigFile.new()
	check(e.load("user://twice.cfg.bak") == OK and e.get_value("a", "b", 0) == 1, "and the copy is still good")
	# Ladder jobs are not always about a cat
	var gm = root.get_node("GameManager")
	var seen := {}
	var last := ""
	for k in 60:
		var s: Dictionary = gm.pick_scenario_by_id(1 + k % 2)
		if k % 2 == 0:
			check(s.title != last, "not the same story twice")
			last = s.title
		seen[s.title] = true
		for n in ["Liam", "Ezra", "Captain"]:
			for t in ["Calling %s! " % n + s.dispatch_script, "You did it, %s! " % n + s.celebration_line, s.wrong_vehicle_hint + " Try the Fire Truck!"]: check(ResourceLoader.exists("res://siren/voice/%s.mp3" % t.md5_text()), "recording: " + t)
		check(ResourceLoader.exists("res://siren/art/%d.png" % s.pic.unicode_at(0)), "picture for " + s.title)
	check(seen.size() == 9, "nine ladder stories, %s" % [seen.keys()])
	for l in 5:
		for salt in 30:
			var who := {}
			for q in load("res://siren/scripts/MathKit.gd").rounds("ladder", l, salt):
				who[q.who] = true
				check(ResourceLoader.exists("res://art/e_%s.png" % q.who), "picture of " + q.who)
				for v in q.ask + q.won: check(have(v), "recording " + v)
			check(who.size() == 3, "somebody else every time")
	# After a crash in Blocky Blaster the board is drawn the easy way
	Crumbs.open()
	check(Crumbs.simple == 0 and Crumbs.stops().is_empty(), "no crashes yet")
	Crumbs.at("town")
	Crumbs.clear()
	Crumbs.open()
	check(Crumbs.stops().is_empty(), "leaving is not a crash")
	Crumbs.at("blocky play", 6)
	Crumbs.open()
	check(Crumbs.simple == 1 and Crumbs.stops().size() == 1 and "blocky play" in Crumbs.stops()[0] and "blocky play" in Crumbs.report(), "but this is: %s" % [Crumbs.stops()])
	for k in 2:
		Crumbs.at("blocky play", 9, "idle 9.0")
		Crumbs.open()
	check(Crumbs.simple == 2 and "idle 9.0" in Crumbs.report(), "every stop makes it simpler, and says what was going on")
	# A phone that had trouble with an older version starts one step down
	Crumbs.book.clear()
	Crumbs.book.set_value("log", "careful", true)
	Crumbs.book.save(Crumbs.FILE)
	Crumbs.open()
	check(Crumbs.simple == 1, "trouble from before counts")
	check(Crumbs.readable("abc\u0001signal 11 (SIGSEGV)\u0002libGLES_mali.so\u0003hello there".to_utf8_buffer()) == ["signal 11 (SIGSEGV)", "libGLES_mali.so"], "the telling words of a crash record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Crumbs.FILE))
	Crumbs.simple = 0
	for k in ["know", "std"]: if save.cfg.has_section(k): save.cfg.erase_section(k)

func blocky() -> void:
	app.play("blocky")
	await until("blocky")
	var b = app.screen
	b.save_data["found"] = [1, 2, 3]
	b._write_save()
	b._write_save()
	check(FileAccess.file_exists(b.SAVE_PATH + ".bak"), "Blocky Blaster keeps a copy")
	var f := FileAccess.open(b.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{\"found\":[1,2")
	f.close()
	b.save_data["found"] = []
	b._load_save()
	check(b.save_data["found"] == [1, 2, 3], "and reads it when the file is damaged, %s" % [b.save_data["found"]])
	b._write_save()
	check(b._read_save(b.SAVE_PATH + ".bak") != null, "a damaged file never replaces the copy")
	app.open("menu")
	await until("hub")

# ---------------------------------------------------------------- the real screens
func every_way() -> void:
	# Every skill, in every activity that can ask about it: three rounds that are drawn, then back to the garden
	var m = app.screen
	var opened := 0
	for code in skills():
		var ways: Array = ([["water", "num", 1]] if F.QUIZ.has(code) else []) + F.levels(code).map(func(q): return ["act", q[0], q[1]])
		for w in ways:
			var id := "%s in %s %d" % [code, w[1] if w[0] == "act" else "quiz", w[2]]
			m.open(w[0], {mode = w[1], level = w[2], salt = 77 + opened, focus = code})
			opened += 1
			await frames(1)
			var s = m.screen
			if not check(s.rounds.size() >= 1, id + " has rounds"): continue
			for r in s.rounds: check(code in r.std, id + " is about the skill")
			for i in range(1, s.rounds.size()):
				s.begin(i)
				await frames(1)
			check(not s.boss, id + " has no beast")
	print("%d ways to ask" % opened)
	check(opened > 300, "many ways to ask, %d" % opened)

func screens() -> void:
	app.play("numbers", "patch")
	await until("numbers")
	var m = app.screen
	await frames(3)
	check(m.where == "patch" and buttons(m.screen).filter(func(b): return b.has_meta("pot")).size() == 3, "three seeds to begin with")
	for code in ["K.CC.1", "K.OA.1", "K.G.1", "RF.K.2a"]:
		answers(save.cfg, code, [1, 1, 1, 1], K.now() - 9)
		answers(save.cfg, code, [1, 1, 1, 1], K.now() - 8)
	answers(save.cfg, "K.OA.2", [1, 1, 1, 1, 1, 1], K.now())
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]:
		root.size = z
		flat = z
		await frames(4)
		for tab in 5:
			m.open("patch")
			m.screen.tab = tab
			m.screen.build()
			await frames(3)
			clear_of(m.screen, "garden %d %s" % [tab, z])
	flat = Vector2i(2400, 1080)
	root.size = flat
	m.open("patch")
	await frames(3)
	check(m.screen.tab == 0 and m.screen.list().size() == 5 and m.screen.chosen in K.waiting(save.cfg), "thirsty plants are on the first shelf")
	var pots: Array = buttons(m.screen).filter(func(b): return b.has_meta("pot"))
	await tap(middle(pots[1]))
	await frames(3)
	check(m.screen.chosen == pots_code(m, 1), "a tap picks a plant")
	var code: String = m.screen.chosen
	await tap(middle(buttons(m.screen).filter(func(b): return b.get_meta("read", "") == "Water it")[0]))
	await frames(3)
	check(m.where in ["act", "water"] and m.screen.focus == code, "it opens three questions about " + code)
	# The quiz, played with a finger: one miss, then right
	code = "K.OA.1"
	m.open("water", {mode = "num", level = 1, salt = 5, focus = code})
	await frames(3)
	var s = m.screen
	var stars_before: int = save.stars("num", 1)
	for i in 3:
		var n: int = s.q.choices.size()
		var row: Array = buttons(s).filter(func(b): return b.position.y > s.size.y - 160)
		check(row.size() == n, "%d answers to tap" % n)
		row.sort_custom(func(a, b): return a.position.x < b.position.x)
		if i == 0:
			await tap(middle(row[(s.q.right + 1) % n]))
			await frames(8)
			check(s.stage == "play" and s.tried.size() == 1, "a miss lets the child try again")
			row = buttons(s).filter(func(b): return b.position.y > s.size.y - 160)
			row.sort_custom(func(a, b): return a.position.x < b.position.x)
		await tap(middle(row[s.q.right]))
		await frames(2)
		check(s.stage == "pause", "right")
		for w in 400:
			if s.stage != "pause": break
			await process_frame
	check(s.stage == "win", "three and it is done")
	for w in 400:
		if m.where == "patch": break
		await process_frame
	check(m.where == "patch" and m.screen.grew == code, "back in the garden")
	check(save.stars("num", 1) == stars_before, "no level was won by it")
	check(not K.thirsty(save.cfg, code), "it had its water: %s" % K.card(save.cfg, code))
	await frames(200)
	m.screen.go_back()
	await frames(3)
	check(m.where == "path", "and on to the path")
	# As a stop on the path
	W.start(save.cfg, "little")
	save.cfg.set_value("path", "i", 1)
	save.cfg.set_value("path", "marks", [3])
	save.cfg.set_value("path", "now", {})
	m.open("path")
	await frames(3)
	check(m.screen.stop.has("focus") and m.screen.place()[1] == "My Garden", "the garden is a stop, %s" % m.screen.stop)
	m.screen.go()
	await frames(3)
	check(m.trail and m.screen.focus == m.screen.focus and m.where in ["act", "water"], "it opens")
	m.screen.to_map()
	await frames(3)
	check(m.where == "path" and W.at(save.cfg) == 1, "leaving keeps the stop")
	var f: String = m.screen.stop.focus
	m.screen.go()
	await frames(3)
	m.screen.win()
	check(W.at(save.cfg) == 2, "the stop is done")
	m.screen.finish(3)
	await frames(3)
	check(m.where == "patch" and m.screen.trail_on and m.screen.grew == f, "the plant is shown")
	await tap(middle(buttons(m.screen).filter(func(b): return b.icon_name == "next" and b.label != "")[0]))
	await frames(3)
	check(m.where == "path", "and the path goes on")
	# What grown-ups read
	m.open("grown")
	await frames(3)
	for page in ["path", "standards", "facts", "week"]:
		m.screen.tab = page
		m.screen.build()
		await frames(3)
	var words: String = m.screen.path_words(save.who)
	check("Known so far" in words, words)
	check("Time to check again" in words, "it says what is waiting: " + words)

func pots_code(m, i: int) -> String: return m.screen.list()[i]

func clear_of(s: Node, what: String) -> void:
	var list := buttons(s)
	var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for i in list.size():
		var a := Rect2(list[i].global_position, list[i].size)
		check(all.grow(2).encloses(a), "%s: button %s is off the screen" % [what, a])
		for j in i: check(not a.grow(-3).intersects(Rect2(list[j].global_position, list[j].size).grow(-3)), "%s: %s lies on another" % [what, a])

func run() -> void:
	K = load("res://scripts/Know.gd")
	F = load("res://scripts/Focus.gd")
	W = load("res://scripts/Way.gd")
	T = load("res://scripts/Town.gd")
	L = load("res://scripts/Levels.gd")
	save = root.get_node("Save")
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	rules()
	questions()
	saves()
	credit()
	print("logic done, %d checks, %d bad" % [done, bad])
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	await blocky()
	await screens()
	await every_way()
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED" % bad)
	quit(bad)
