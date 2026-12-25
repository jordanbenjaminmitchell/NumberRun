extends "res://tests/world.gd"
## Reading rescues, the 250 words, and the app reading itself out loud.
## Run with: godot --headless --fixed-fps 60 --script tests/read.gd [-- WxH]
const WORK := ["sound", "house", "load", "spell", "ride", "read"]
var RJ: GDScript
var quiet_words := {}
var heard := 0

## Every word on every button that can be seen right now.
func look(where: String) -> void:
	await frames(3)
	for q in app.reader.seen():
		if q[1] == "": continue
		if app.reader.lines(q[1]).is_empty():
			var s: String = app.reader.slug(q[1])
			# Numbers on their own are part of a question, which is read out with it
			if RegEx.create_from_string("[a-z]{2}").search(s) and not q[1] in skip: quiet_words[q[1]] = where
		else: heard += 1
var skip := []

func read_all() -> void:
	var R: GDScript = app.reader.get_script()
	app.open("menu")
	await look("hub")
	for tab in 9:
		app.open("shop")
		app.screen.tab = app.screen.TABS[tab][0]
		app.screen.build()
		await look("shop")
	app.open("book")
	for k in ["numbers", "siren", "blocky", "family"]:
		app.screen.tab = k
		app.screen.build()
		await look("book")
	app.open("prize")
	await look("prize")
	app.open("players")
	await look("players")
	app.play("numbers")
	await until("numbers")
	await look("menu")
	var m = app.screen
	for w in ["settings", "daily", "arena", "duo", "make", "shapes", "stickers", "paint", "mega", "collect"]:
		m.open(w)
		await look(w)
	for i in 4:
		save.next_pace()
		m.open("settings")
		await look("settings")
		save.next_call()
	for i in 3:
		m.open("menu")
		m.screen.tab = i
		m.screen.build()
		await look("menu tab")
	for mode in load("res://scripts/Levels.gd").ACTS:
		for l in load("res://scripts/Levels.gd").count(mode):
			if load("res://scripts/Levels.gd").act(mode, l + 1) == "": continue
			m.open("act", {mode = mode, level = l + 1})
			await look(mode)
	for mode in load("res://scripts/Levels.gd").PLACES:
		m.open("map", {mode = mode})
		await look("map " + mode)
	for l in range(1, 25, 2):
		for w in ["puzzle", "times", "frac", "meas"]:
			m.open(w, {level = l, mode = {puzzle = "puz"}.get(w, w)})
			await look(w)
	await enter_town()
	g.open_title()
	await look("town title")
	for i in [0, 2, 3, 4, 7, 8]:
		g.garage(i)
		await look("garage %d" % i)
	g.settings()
	await look("town settings")
	for k in g.gm.profile: if g.gm.profile[k] is bool: g.gm.profile[k] = not g.gm.profile[k]
	g.gm.turn_taking = not g.gm.turn_taking
	for i in 8:
		root.get_node("MusicManager").next_track()
		g.settings()
		await look("town settings")
	for k in g.gm.profile: if g.gm.profile[k] is bool: g.gm.profile[k] = not g.gm.profile[k]
	g.gm.turn_taking = not g.gm.turn_taking
	for k in ["town", "moon", "dino", "bay", "train"]:
		g.open_stickers(k)
		await look("stickers")
	for i in 7:
		g.open_truck_builder(i)
		await look("builder")
	g.garage(3)
	g.pick("ambulance")
	for i in 4:
		g.set_tab(i)
		await look("paint")
	g.garage(2)
	g.pick("ambulance")
	await look("driving")
	g.open_math()
	await look("math")
	g.open_read()
	await look("read")
	g.start_train_mode()
	await look("train")
	g.garage(0)
	g.open_missions()
	for i in 20:
		await look("missions")
		g.open_missions(i)
	await to_hub()
	app.play("blocky")
	await until("blocky")
	await look("blocky")
	app.screen._run_action("settings", null)
	for a in ["toggle_music", "toggle_sfx", "toggle_beacon", "toggle_tts", "toggle_motion", "next_call"]:
		for i in 4 if a == "next_call" else 2:
			await look("blocky settings")
			app.screen._run_action(a, null)
	app.screen._run_action("settings_done", null)
	app.screen._run_action("pick_mode", 0)
	await look("blocky pilots")
	app.screen.begin("begin")
	await look("blocky board")
	app.screen._run_action("pause", null)
	await look("blocky pause")
	for w in ["Safe Route", "Meteor Shortcut", "Rotate Board", "Drop Gravity", "Reroll", "Swap Tray", "Flip", "Spark", "Hint", "Rocket", "U F O", "Continue", "Try again", "Play again", "Score details", "Close", "Done", "Resume"]:
		if app.reader.lines(w).is_empty(): quiet_words[w] = "blocky"
	app.open("menu")
	await until("hub")
	print(heard, " words on buttons with a recording")

# ---------------------------------------------------------------- the words and the recordings
func said() -> String: return snd.now

func has_line(l: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % l)

func words_test() -> void:
	var all: Array = RJ.every()
	var keys := {}
	for w in all: keys[RJ.key(w)] = true
	check(all.size() == 250 and keys.size() == 250, "250 words, all different, %d" % keys.size())
	for w in all: check(has_line("wd_" + RJ.key(w)), "recording of " + w)
	for w in RJ.data().nouns.keys() + RJ.data().more.keys(): check(RJ.picture(w) != null and has_line("ls_" + w) and has_line("le_" + w) and has_line("wd_" + w), "picture and letters of " + w)
	for i in 26: check(has_line("lt_" + char(97 + i)), "letter " + char(97 + i))
	for s in RJ.data().sentences: for w in RJ.pieces(s.text): check(has_line("wd_" + RJ.key(w)), "word %s in a sentence" % w)
	var used := {}
	var made := 0
	for l in 6:
		for k in WORK:
			for i in 300:
				var j: Dictionary = RJ.make(k, l)
				made += 1
				used[RJ.key(j.word)] = true
				var name := "%s %d %s" % [k, l, j]
				var say: Array = RJ.call_out(j)
				if k != "house":
					var n = RJ.new()
					n.job = j
					say += n.ask()
					n.free()
				for q in say: check(has_line(q), "no recording of " + q)
				match k:
					"sound":
						check(j.choices.count(j.answer) == 1 and j.choices.size() in [3, 4] and (j.word.to_upper().ends_with(j.answer) if j.last else j.word.to_upper().begins_with(j.answer)), name)
					"house", "ride":
						check(j.choices.count(j.word) == 1 and j.choices.size() == (3 if k == "house" or l < 2 else 4), name)
						for a in j.choices: for b2 in j.choices: check(a == b2 or not RJ.same_sound(a, b2), "sound the same: " + name)
					"load":
						check(j.crates.size() == [3, 4, 5, 6, 6, 6][l] and j.asks.all(func(w): return w in j.crates), name)
						for a in j.crates: for b2 in j.crates: check(a == b2 or not RJ.same_sound(a, b2), "sound the same: " + name)
					"spell":
						var left: Array = j.tray.duplicate()
						for c in j.word: 
							check(c in left, name)
							left.erase(c)
						check(j.tray.size() <= 8 and j.word.length() <= 6, name)
						if l >= 2: check(not RJ.SAME.any(func(q): return j.word in q), "can not be told by ear: " + name)
					"read":
						check(j.choices.size() == 3 and j.choices.count(j.answer) == 1 and has_line("rs_%d" % j.line), name)
						for a in 3: for b2 in range(a + 1, 3): check(str(j.choices[a]) != str(j.choices[b2]), "two pictures are the same: " + name)
	print(made, " reading rescues made and checked, with ", used.size(), " different words")
	check(used.size() >= 245, "nearly every word comes up, %d" % used.size())

## Does one job with a finger, first wrong if asked, then right.
func read_job(j, wrong_first: bool) -> void:
	var q: Dictionary = j.job
	var name := "%s at level %d" % [q.kind, q.level]
	var right := func() -> int:
		match q.kind:
			"sound": return q.choices.find(q.answer)
			"ride", "read": return q.choices.find(q.answer)
			"load": return q.crates.find(q.word)
			"spell":
				for i in q.tray.size(): if not i in q.used and q.tray[i] == q.word[q.done]: return i
		return -1
	if wrong_first:
		var many: int = (q.tray if q.kind == "spell" else q.crates if q.kind == "load" else q.choices).size()
		for i in many:
			var ok: bool = q.tray[i] == q.word[q.done] if q.kind == "spell" else i == right.call()
			if ok: continue
			await push(j, "pick%d" % i)
			check(q.slips == 1 and j.state != "won" and snd.queue.size() + int(snd.voice.playing) > 0, "%s: a miss is not the end, and the voice helps" % name)
			await settle(j)
			break
	for i in 40:
		if not is_instance_valid(j) or j.state == "won" or g.stage != "math": break
		await push(j, "pick%d" % right.call())
		await settle(j)

func jobs_test() -> void:
	await enter_town()
	g.open_title()
	await frames(3)
	await press_town("open_read")
	check(g.stage == "mathpick" and g.Kit == RJ, "Reading Rescues opens")
	save.cfg.set_value("read", "level", 0)
	await tap(Vector2(300 + 476 + 100, 668) + g.off)
	check(RJ.level() == 1, "Harder works")
	await tap(Vector2(300 + 100, 668) + g.off)
	check(RJ.level() == 0, "Easier works")
	var solved := 0
	for l in 6:
		for k in WORK:
			if k == "house": continue
			for miss in [true, false]:
				save.cfg.set_value("read", "level", l)
				g.open_read()
				await frames(2)
				await press_town("start_math", [k])
				if not check(g.stage == "drive" and not g.math.is_empty(), k + " starts driving"): continue
				g.car.position = g.target
				for i in 200:
					if g.stage == "math": break
					await process_frame
				var j = the_job()
				if not check(g.stage == "math" and j != null, k + " job opens"): continue
				# Tapping a word or the picture reads it
				if j.btns.has("hear"):
					await tap(middle(j.btns.hear))
					check(said() == "wd_" + RJ.key(j.job.word), "%s: a tap says %s, not %s" % [k, j.job.word, said()])
				if k == "read":
					var bare: Array = RJ.pieces(j.job.text)
					for i in bare.size():
						await tap(middle(j.btns["word%d" % i]))
						check(said() == "wd_" + RJ.key(bare[i]) and j.reading() == i, "tapping %s says it, not %s" % [bare[i], said()])
				for b2 in j.btns.values():
					var r: Rect2 = Rect2(b2.position, b2.size)
					check(Rect2(Vector2.ZERO, j.size).encloses(r), "%s %d: a button hangs off the screen %s" % [k, l, r])
				var count: int = save.fam_count("read")
				await read_job(j, miss)
				for i in 900:
					if g.stage == "win": break
					await process_frame
				if check(g.stage == "win" and save.fam_count("read") == count + 1, "%s at level %d, miss %s, is won, %s" % [k, l, miss, g.stage]): solved += 1
	print(solved, " reading rescues solved by finger")
	await frames(20)
	await tap(Vector2(640, 613) + g.off)
	check(g.stage == "mathpick" and g.Kit == RJ, "Next call goes back to the reading jobs")
	var found := 0
	for l in [0, 2, 5]:
		save.cfg.set_value("read", "level", l)
		g.open_read()
		await frames(2)
		await press_town("start_math", ["house"])
		check(g.math_sites.size() == 3 and not g.beacon.visible, "three houses with words")
		check(RJ.shows(g.math) == (l < 2), "the word shows only when it is easy")
		var bad_one = g.math_sites.filter(func(x): return x.n != g.math.answer)[0]
		g.car.position = bad_one.at
		await frames(6)
		check(g.stage == "drive" and g.math.slips == 1 and RJ.shows(g.math), "the wrong house reads its word, and now the right word shows")
		await drive_to(g.target)
		for i in 60:
			if g.stage == "win": break
			await process_frame
		if check(g.stage == "win", "word house found by steering there, %s" % g.stage): found += 1
	print(found, " word houses found by finger")

	# Learning a word, the level, and the book
	for k in save.cfg.get_section_keys("words"): save.cfg.set_value("words", k, 0)
	check(RJ.learned() == 0, "no words yet")
	for i in 2: RJ.done({kind = "spell", slips = 0, word = "cat"})
	check(RJ.knows("cat") and RJ.learned() == 1, "right twice is learned")
	RJ.done({kind = "spell", slips = 1, word = "dog"})
	check(RJ.times_read("dog") == 0, "a miss does not count")
	RJ.done({kind = "load", slips = 1, loaded = ["we", "go"], missed = ["go"], word = "go"})
	check(RJ.times_read("we") == 1 and RJ.times_read("go") == 0, "only the words that went right")
	save.cfg.set_value("read", "level", 2)
	save.cfg.set_value("read", "run", 0)
	for i in 2: RJ.done({kind = "ride", slips = 0, word = "sun"})
	check(RJ.level() == 3, "two clean jobs make it harder")
	RJ.done({kind = "ride", slips = 3, word = "sun"})
	check(RJ.level() == 2, "a hard time makes it easier")
	g.open_read()
	await frames(2)
	await press_town("open_words")
	check(g.stage == "words", "My Words opens")
	await frames(2)
	var book = g.ui.get_child(g.ui.get_child_count() - 1)
	var tapped := 0
	for i in 6:
		await tap(middle(book.btns["tab%d" % i]))
		await frames(3)
		for k in book.btns.keys():
			if not k.begins_with("word"): continue
			var w: String = book.btns[k].get_meta("read")
			await tap(middle(book.btns[k]))
			if check(said() == "wd_" + RJ.key(w), "My Words says %s, not %s" % [w, said()]): tapped += 1
	check(tapped == 250, "all 250 words can be tapped and heard, %d" % tapped)
	g.swipe_back()
	check(g.stage == "mathpick", "back from My Words")

# ---------------------------------------------------------------- the reader
func reader_test() -> void:
	await to_hub()
	var R = app.reader
	# The book button reads every button once, and a touch stops it
	var tapped := false
	for b2 in buttons(app.screen):
		if b2.has_meta("reads"):
			await tap(middle(b2))
			tapped = true
			break
	check(tapped and R.reading(), "the book button starts reading the home screen")
	var heard_now := {}
	var by := Time.get_ticks_msec() + 60000
	while R.reading() and Time.get_ticks_msec() < by:
		if snd.now != "": heard_now[snd.now] = true
		await process_frame
	for w in ["ui_number_journey", "ui_blocky_blaster", "ui_siren_city", "ui_big_journey_today", "ui_shop", "ui_stickers", "ui_talk_to_liam"]: check(heard_now.has(w), "the home screen reads %s, heard %s" % [w, heard_now.keys()])
	R.start()
	await frames(20)
	check(R.reading(), "reads again")
	down(Vector2(5, 5))
	await process_frame
	up(Vector2(5, 5))
	check(not R.reading() and app.where == "hub", "a touch stops the reading")
	# Holding a finger says the name, sliding off does not press
	snd.hush()
	var shop = null
	for b2 in buttons(app.screen): if R.words_on(b2) == "Shop": shop = b2
	if check(shop != null, "the shop button has words"):
		var p := middle(shop)
		down(p)
		await frames(50)
		check(snd.now == "ui_shop", "holding the shop says shop, not " + snd.now)
		move(p - Vector2(0, 400))
		await process_frame
		up(p - Vector2(0, 400))
		await frames(3)
		check(app.where == "hub", "sliding off does not press")
		await tap(p)
		await frames(3)
		check(app.where == "shop", "a tap still opens it")
	# A thing in the shop says its name when it is worn
	save.earn(500)
	app.open("shop")
	await frames(3)
	snd.hush()
	for b2 in buttons(app.screen):
		if R.words_on(b2) == "Baseball cap":
			await tap(middle(b2))
			break
	var ok := false
	for i in 30:
		if snd.now == "ui_baseball_cap": ok = true
		await process_frame
	check(ok, "buying a hat says what it is, not " + snd.now)
	# Voice off means quiet everywhere
	save.toggle("voice")
	snd.refresh()
	R.start()
	await frames(60)
	check(not snd.voice.playing, "nothing is read with the voice off")
	R.stop()
	save.toggle("voice")
	snd.refresh()
	# Numbers and measures are put together
	for q in [["+3", 2], ["7:30", 1], ["2 in", 2], ["1 lb", 2], ["47", 1], ["10 + 5", 3]]: check(R.lines(q[0]).size() == q[1], "%s is read as %s" % [q[0], R.lines(q[0])])

func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	Fam = load("res://scripts/Fam.gd")
	RJ = load("res://siren/scripts/ReadJob.gd")
	for a in OS.get_cmdline_user_args(): if "x" in a: flat = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	root.size = flat
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	save.enlist(save.who, 3, "Liam")
	save.set_call("liam")
	await frames(3)
	app.open("menu")
	words_test()
	await read_all()
	quiet_words.erase("")
	for w in quiet_words: print("QUIET\t%s\t%s" % [quiet_words[w], w])
	check(quiet_words.is_empty(), "%d words on buttons can not be read out loud" % quiet_words.size())
	await jobs_test()
	await reader_test()
	print("%d checks, %d bad" % [done, bad])
	quit(1 if bad else 0)
