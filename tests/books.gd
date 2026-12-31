extends "res://tests/fingers.gd"
## Story books, and names that are not Liam or Ezra, through the real app.
## Run with: godot --headless --fixed-fps 60 --script tests/books.gd
var snd
var heard: Array = []        # every recording that was played

func have(clip: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % clip)
func clip() -> String:
	return snd.voice.stream.resource_path.trim_prefix("res://voice/").get_basename() if snd.voice.stream else ""

func listen() -> void:
	if snd.voice.playing and (heard.is_empty() or heard[-1] != clip()): heard.append(clip())

func press(b, label: String) -> bool:
	for q in buttons(b): if q.label == label or str(q.get_meta("read", "")) == label or label in q.get_meta("drawn", []):
		await tap(middle(q))
		return true
	return check(false, "a button that says " + label)

func hush() -> void:
	snd.hush()
	snd.named_at = -99999

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = flat
	var Books = load("res://scripts/Books.gd")
	var all: Array = Books.list()
	var Reader = load("res://scripts/Reader.gd")

	# ---- every page can be read, asked and answered out loud
	check(all.filter(func(b): return not b.has("own")).size() == 10, "ten story books. The little ones are in tests/phonics.gd")
	var known := {}
	for g in load("res://scripts/Grown.gd").STANDARDS: for c in g: known[c] = true
	for n in 6:
		check(have("bt_%d" % n) and all[n].pages.size() == 8, "book %d has a title and eight pages" % n)
		for i in 8:
			var p: Dictionary = all[n].pages[i]
			var id := "bk_%d_%d" % [n, i]
			for v in ["_liam", "_ezra", "_friend", "_rest"] if "{k}" in p.text else [""]:
				check(have(id + v), "recording " + id + v)
				var many: int = p.text.split(" ").size() - (1 if v == "_rest" else 0)
				var at: Array = Books.times.get(id + v, [])
				check(at.size() == many, "%s lights up %d words, %d" % [id + v, many, at.size()])
				for k in range(1, at.size()): check(at[k] >= at[k - 1], "%s goes forward" % [id + v])
			check(have("bq_%d_%d" % [n, i]) and known.has(p.std), "question %s, %s" % [id, p.std])
			check(p.answers.size() == 3 and p.answers[0] != p.answers[1] and p.answers[1] != p.answers[2] and p.answers[0] != p.answers[2], "answers " + id)
			for a in p.answers:
				check(have("wd_" + a if p.pics else "ba_" + Reader.slug(a)), "answer " + a)
				if p.pics: check(ResourceLoader.exists("res://art/%s.png" % Books.art(all[n].skin.get(a, a))), "picture " + a)
			for a in p.art: check(ResourceLoader.exists("res://art/%s.png" % Books.art(a[0])), "picture %s" % a[0])
			for w in p.text.replace("{k} ", "").split(" "): check(have("wd_" + Reader.slug(w)), "word " + w)

	# ---- every name in the bank has three recordings
	save.said_name()
	check(save.bank.size() >= 500, "%d names" % save.bank.size())
	for k in save.bank: for v in ["first", "cheer", "hi"]: check(have("names/%s_%s" % [k, v]), "%s for %s" % [v, k])
	for k in save.bank:
		var long: Array = ["first", "cheer", "hi"].map(func(v): return load("res://voice/names/%s_%s.mp3" % [k, v]).get_length())
		check(long[0] < long[1] * 1.5 + 0.2 and long[0] > long[1] * 0.5 and long[2] > long[1] and long[2] < long[1] + 0.8, "%s is cut in the right place, %s" % [k, long])
	for q in [["Maya", "maya"], [" MAYA ", "maya"], ["Zo\u00eb", "zoe"], ["Jos\u00e9", "jose"], ["Zyler", ""], ["", ""], ["Liam", "liam"]]: check(save.known(q[0]) == q[1], "%s is %s" % q)
	for line in snd.places(): check(have(line) or line == "hey", "plain line " + line)

	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	app.open("players")
	await until("players")
	await frames(3)

	# ---- somebody else types a name first
	await press(app.screen, "Change")
	await frames(4)
	check(app.screen.typed != null and app.screen.editing == save.who, "someone else can type a name")
	app.screen.typed.text = "Maya"
	app.screen.name_row()
	await frames(3)
	await press(app.screen, "Hear it")
	check(clip() == "names/maya_hi", "the voice says Maya, " + clip())
	await press(app.screen, "OK")
	app.open("menu")
	await until("hub")
	check(save.name_of() == "Maya" and save.call_of() == "name" and not save.stranger(), "Maya is playing, %s" % save.call_of())

	# ---- the name in every kind of line
	for q in [["yes0", ["yes0", "names/maya_cheer"]], ["dailyall", ["dailyall", "names/maya_cheer"]], ["bb_go", ["names/maya_first", "bb_go"]], ["win0", ["win0", "names/maya_cheer"]], ["boss", ["names/maya_first", "boss"]], ["fam_pick", ["names/maya_hi", "fam_pick"]], ["hey", ["names/maya_hi"]], ["yes1", ["yes1", "names/maya_cheer"]]]:
		hush()
		var order: Array = []
		snd.say([q[0]])
		var stop := Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < stop:
			if snd.voice.playing and (order.is_empty() or order[-1] != clip()): order.append(clip())
			await process_frame
			if snd.quiet() and stop - Time.get_ticks_msec() < 8700: break
		check(order == q[1], "%s: %s, not %s" % [q[0], q[1], order])
	var Settings = load("res://scripts/Settings.gd")
	check(Settings.talk_words() == "Talk to Maya", Settings.talk_words())
	var round_: Array = []
	for i in 5:
		save.next_call()
		round_.append(save.call_of())
	check(round_ == ["liam", "ezra", "both", "none", "name"], "the setting goes round with her name, %s" % [round_])

	# ---- the voice never says a wrong name
	for who in [["Maya", true], ["Zyler", false], ["Bartholomew the 3", false]]:
		save.enlist(save.who, 4, who[0])
		check(save.call_of() == ("name" if who[1] else "none") and save.pals(), "%s: %s" % [who[0], save.call_of()])
		check(save.name_of() == who[0].left(16), "%s keeps the whole name, %s" % [who[0], save.name_of()])
		var Kit = load("res://scripts/k2/Kit.gd")
		for s in Kit.tales if Kit.tales.size() else JSON.parse_string(FileAccess.get_file_as_string("res://data/stories.json")):
			for i in s.text.size(): if "Liam" in s.text[i] or "Ezra" in s.text[i]:
				check(snd.clip_of("sm_%d" % int(s.say[i])) == "sm_%d" % int(s.say[i]), "%s hears about Liam and Ezra too" % who[0])
		for w in ["ui_liam", "ui_ezra", "wd_liam", "wd_ezra"]: check(snd.clip_of(w) == w, w)
		var Cards = load("res://blocky/scripts/core/CardCatalog.gd")
		check(Cards.get_pilot_info(0).name == "Liam" and Cards.get_pilot_info(1).name == "Ezra", "the crew keeps its names")
	save.enlist(save.who, 1, "Liam")
	check(load("res://blocky/scripts/core/CardCatalog.gd").get_pilot_info(0).name == "Liam" and snd.clip_of("ui_liam") == "ui_liam", "Liam keeps everything")

	# ---- the two brothers get their own faces once, and a face that was picked stays
	for q in [["Ezra", 4, -2], ["Ezra", -5, -5], ["Maya", 4, 4]]:
		save.enlist(save.who, q[1], q[0])
		save.people.set_value("now", "eagle", false)
		save.eagle_for_ezra()
		check(save.face() == q[2], "%s has face %d, not %d" % [q[0], q[2], save.face()])
	save.enlist(save.who, 4, "Ezra")
	save.eagle_for_ezra()
	check(save.face() == 4, "and it only happens once")

	# ---- Siren City says the name, then its own line for a Captain
	var town = root.get_node("VoiceManager")
	save.enlist(save.who, 4, "Maya")
	root.get_node("GameManager").read_name()
	town.muted = false
	town.named("Welcome, {kid}!")
	await frames(2)
	check(town.player.stream.resource_path.ends_with("names/maya_hi.mp3"), "Siren City says hi to Maya, " + town.player.stream.resource_path)
	await hold(func(): return town.player.stream.resource_path.ends_with("Welcome, Captain!".md5_text() + ".mp3"), "and goes on", 6)
	town.stop()

	# ---- a name that a grown-up recorded in an older version still plays
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(22050 * 2 * 2)
	for i in range(18000, 26000): bytes.encode_s16(i * 2, int(9000 * sin(i * 0.2)))
	tone.data = bytes
	save.enlist(save.who, 4, "Zyler")
	tone.save_to_wav(save.own_name())
	check(save.call_of() == "name" and snd.clip_of("name_cheer") == save.own_name(), "Zyler has a recording")
	hush()
	snd.say(["yes0"])
	await hold(func(): return snd.now == "name_cheer", "the name comes", 6)
	check(snd.now == "name_cheer" and snd.voice.stream is AudioStreamWAV, "and it is played")
	save.enlist(save.who, 4, "Maya")
	check(not FileAccess.file_exists(save.own_name()), "a new name drops the old recording")

	# ---- reading whole books with a finger
	process_frame.connect(listen)
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536), Vector2i(1920, 1200)]
	var kids := ["Liam", "Ezra", "Maya", "Zyler", "", "Liam"]
	for n in 6:
		root.size = sizes[n % 4]
		save.enlist(save.who, 4, kids[n])
		app.open("menu")
		await until("hub")
		await frames(16)
		await press(app.screen, "Books") if n else await tap(middle(buttons(app.screen).filter(func(b): return b.position.x > app.screen.size.x * 0.4)[2]))
		if app.where != "books": app.open("books")
		await until("books")
		var b = app.screen
		await frames(16)
		check(buttons(b).size() == (15 if b.star == "me" else 17), "%d buttons on the shelf for %s" % [buttons(b).size(), kids[n]])
		heard.clear()
		await press(b, all[n].name)
		for i in 8:
			check(b.state in ["read", "ask"] and b.i == i, "page %d of book %d" % [i, n])
			await frames(10)
			# Two books are heard to the end of every page. In the others, the button goes on to the question.
			if n in [0, 2]: await hold(func(): return b.state == "ask", "the question comes on page %d" % i)
			elif b.state == "read":
				await hold(func(): return "bk_" in clip(), "page %d is read" % i)
				await tap(middle(buttons(b)[-1]))
				check(b.state == "ask", "the button goes on to the question")
			await frames(3)
			inside(b, "book %d page %d for %s" % [n, i, kids[n]])
			var right: int = b.choices.find(b.page().answers[0])
			if i == 3:
				await tap(b.get_global_transform_with_canvas() * b.words[-1].at.get_center())
				check(b.tapped == b.words.size() - 1, "a tapped word lights up")
				await pick(b, (right + 1) % 3)
				check(b.misses == 1 and b.state == "ask", "a miss tries again")
			await pick(b, right)
			await frames(3)
			check(b.state == "done", "the right answer, page %d" % i)
			await press(b, "Next" if i < 7 else "The end")
			await frames(3)
		check(b.state == "end" and Books.stars(n) == 2, "book %d is read, %d stars" % [n, Books.stars(n)])
		var bad: Array = heard.filter(func(h): return h.ends_with("_liam") and kids[n] != "Liam" or h.ends_with("_ezra") and kids[n] != "Ezra" or h.begins_with("names/") and kids[n] != "Maya")
		check(bad.is_empty(), "%s heard somebody else: %s" % [kids[n], bad])
		if kids[n] == "Maya": check(heard.has("names/maya_first") and heard.any(func(h): return h.ends_with("_rest")), "her name starts the sentence")
		if kids[n] in ["", "Zyler"]: check(heard.any(func(h): return h.ends_with("_friend")), "my friend")
		await press(b, "Books")
		await frames(3)
		check(b.state == "shelf", "back to the shelf")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))

func hold(what: Callable, name: String, secs := 25.0) -> bool:
	# Sound plays in real time, however fast the frames go
	var stop := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < stop:
		if what.call(): return true
		await process_frame
	return check(false, name)

func pick(b, k: int) -> void:
	var list: Array = buttons(b).filter(func(q): return q.position.y > b.size.y - 160 and q.has_meta("read"))
	if check(list.size() == 3, "three answers, %d" % list.size()): await tap(middle(list[k]))

func inside(b, name: String) -> void:
	var box: Rect2 = b.text_box()
	check(b.words.size() > 2, name + " has words")
	for w in b.words: check(box.encloses(w.at), "%s: %s is on the page" % [name, w.s])
	var list: Array = []
	for q in buttons(b):
		var r := Rect2(q.position, q.size)
		check(Rect2(Vector2.ZERO, b.size).grow(1).encloses(r), "%s: a button at %s" % [name, r])
		for o in list: check(not o.grow(-3).intersects(r), "%s: buttons overlap" % name)
		list.append(r)
