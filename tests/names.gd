extends "res://tests/fingers.gd"
## Who the voice talks to, saves that survive a dead battery, and the back swipe, all through the real app.
## Run with: godot --headless --fixed-fps 60 --script tests/names.gd
var snd
var gm

func said() -> String:
	return snd.voice.stream.resource_path.get_file().get_basename() if snd.voice.stream else ""

func town_said() -> String:
	var p = root.get_node("VoiceManager").player
	return p.stream.resource_path.get_file() if p.stream else ""

func file_of(words: String) -> String:
	return words.md5_text() + ".mp3"

func swipe() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(4)
	while app.where == "loading": await process_frame

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	gm = root.get_node("GameManager")
	root.size = flat

	# ---- recordings: every named line in every version
	var names := {}
	for f in DirAccess.get_files_at("res://voice"):
		var k := f.trim_suffix(".import").trim_suffix(".remap").trim_suffix(".mp3")
		# Words on buttons and words to read can end in a name too
		if k.begins_with("ui_") or k.begins_with("wd_") or k.begins_with("bk_"): continue
		for c in ["liam", "ezra", "both"]: if k.ends_with("_" + c): names[k.trim_suffix("_" + c)] = true
	check(names.size() >= 60, "%d lines know a name" % names.size())
	for k in names:
		for c in ["liam", "ezra", "both"]: check(ResourceLoader.exists("res://voice/%s_%s.mp3" % [k, c]), "recording %s for %s" % [k, c])
		if k != "hey": check(ResourceLoader.exists("res://voice/%s.mp3" % k), "plain recording of " + k)
	var lines := {}
	var finder := RegEx.create_from_string("\"([^\"]*\\{kid\\}[^\"]*)\"")
	for f in DirAccess.get_files_at("res://siren/scripts"):
		if f.ends_with(".gd"): for hit in finder.search_all(FileAccess.get_file_as_string("res://siren/scripts/" + f)): lines[hit.strings[1]] = true
	lines.erase("{kid}")
	lines.erase("Calling {kid}! ")
	lines.erase("You did it, {kid}! ")
	for s in gm.all_scenarios:
		lines["Calling {kid}! " + s.dispatch_script] = true
		lines["You did it, {kid}! " + s.celebration_line] = true
	for l in lines:
		for c in ["Liam", "Ezra", "Captain"]: check(ResourceLoader.exists("res://siren/voice/" + file_of(l.replace("{kid}", c))), "%s: %s" % [c, l])
	print(names.size(), " lines with names, and ", lines.size(), " more in Siren City")

	# ---- the first question
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	check(save.stranger(), "nobody has a name yet")
	await until("welcome")
	await frames(3)
	app.screen.kept = "ezra "
	app.screen.kept = app.screen.kept.strip_edges()
	app.screen.face = -2
	app.screen.finish()
	await until("tour")
	check(said() == "to_numbers", "the games are shown first, not " + said())
	await to_hub()
	save.cfg.set_value("first", "on", false)  # the first-time cards have a test of their own
	check(save.name_of() == "ezra" and save.call_of() == "ezra" and not save.stranger(), "Ezra is the player")
	check(said() == "hub_first", "home shows the way, not " + said())

	# ---- typed any way, it is still the same kid
	for n in ["liam", "LIAM", " Liam ", "Liam"]:
		save.enlist(1, 1, n)
		check(save.call_of() == "liam", "%s is Liam" % n)
		gm.read_save()
		check(gm.spoken_name() == "Liam", "Siren City knows " + n)
	save.enlist(1, 1, "Grandpa")
	check(save.call_of() == "name", "Grandpa has a name too")
	save.enlist(1, 1, "Zyler")
	check(save.call_of() == "none" and gm.has_method("read_name"), "no made up names")

	# ---- the setting, which every game has in its settings
	save.enlist(1, 1, "Liam")
	app.play("numbers", "settings")
	await until("numbers")
	await frames(20)
	var heard: Array = []
	for i in 4:
		var talk: Array = buttons(app.screen).filter(func(q): return q.label == load("res://scripts/Settings.gd").talk_words())
		if not check(talk.size() == 1, "the settings ask whose name to say"): break
		await tap(middle(talk[0]))
		await frames(3)
		heard.append(said())
	check(heard == ["hey_ezra", "hey_both", "hey_none", "hey_liam"], "the setting goes round, %s" % [heard])

	app.open("menu")
	await until("hub")
	await frames(20)

	# ---- ABC 123 Journey
	await tap(middle(app.screen.cards[0]))
	await until("numbers")
	m = app.screen
	for line in ["win0", "yes1", "bwin", "shapestar"]:
		snd.named_at = -99999
		snd.say([line])
		check(said() == line + "_liam", "ABC 123 Journey says %s with a name, %s" % [line, said()])
	snd.say(["yes1"])
	check(said() == "yes1", "but not in every sentence")
	m.open("duo")
	snd.named_at = -99999
	snd.say(["win0"])
	check(said() == "win0", "no single name while two are playing")
	m.open("settings")
	check(snd.names, "names come back after that")
	await frames(3)
	var was: String = save.call_of()
	for q in buttons(m.screen):
		if q.label == "Talk to Liam":
			await tap(middle(q))
			break
	check(was == "liam" and save.call_of() == "ezra", "ABC 123 Journey's settings change it too")

	# ---- Blocky Blaster
	app.open("menu")
	await until("hub")
	app.play("blocky")
	await until("blocky")
	b = app.screen
	snd.named_at = -99999
	b.start_run(0, 0)
	check(said() == "bb_go_ezra", "Blocky talks to Ezra, " + said())
	b._run_action("settings", null)
	await frames(8)
	for h in b.hit_rects:
		if h.action == "next_call":
			await tap(h.rect.get_center())
			break
	check(save.call_of() == "both", "Blocky's settings change it too, %s" % save.call_of())

	# ---- Siren City, where two kids take turns being named
	app.open("menu")
	await until("hub")
	app.play("siren")
	await until("siren")
	g = app.screen
	var turns := {}
	for i in 4:
		root.get_node("VoiceManager").named("Welcome, {kid}!")
		turns[town_said()] = true
	check(turns.size() == 2 and turns.has(file_of("Welcome, Liam!")) and turns.has(file_of("Welcome, Ezra!")), "both get a turn")
	g.settings()
	await frames(3)
	save.set_call("none")
	g.settings()
	await frames(3)
	for q in buttons(g.ui):
		if str(q.get_meta("tip", "")) == "talk":
			await tap(middle(q))
			break
	check(save.call_of() == "liam" and town_said() == file_of("Welcome, Liam!"), "Siren City's settings change it too, %s" % save.call_of())
	for s in gm.all_scenarios:
		if s.vehicle_type == "medevac_helicopter" and "{kid}" in s.celebration_line:
			root.get_node("VoiceManager").named("You did it, {kid}! " + s.celebration_line)
			check(town_said() == file_of("You did it, Liam! " + s.celebration_line.replace("{kid}", "Liam")), "Doctor Liam is not called Ezra")

	# ---- the back swipe, sent the way the phone sends it
	g.open_title()
	await swipe()
	await until("hub")
	check(app.screen != null and app.screen.is_inside_tree() and app.screen.get_child_count() > 3, "swiping back from town shows the home screen")
	app.play("blocky")
	await until("blocky")
	await swipe()
	check(app.where == "hub" and app.screen.is_inside_tree(), "swiping back from Blocky")
	app.open("players")
	await until("players")
	await swipe()
	check(app.where == "hub" and app.screen.is_inside_tree(), "swiping back from the players")
	app.play("numbers")
	await until("numbers")
	m = app.screen
	for k in m.SCREENS:
		if k in ["menu", "players"]: continue
		var mode: String = {puzzle = "puz", times = "times", frac = "frac", meas = "meas", act = "lab"}.get(k, "num")
		m.open(k, {mode = mode, level = 1} if k in ["run", "puzzle", "times", "frac", "meas", "battle", "act"] else {})
		await frames(4)
		await swipe()
		check(m.screen.is_inside_tree() and m.where != k and m.screen.get_parent() == m, "swiping back from %s, now %s" % [k, m.where])
	m.open("menu")
	await swipe()
	check(app.where == "hub" and app.screen.is_inside_tree(), "swiping back from ABC 123 Journey")

	# ---- a dead battery in the middle of saving
	save.earn(50)
	var stars: int = save.wallet()
	save.earn(1)
	for junk in ["", "[shop]\nstars=", "\u0001\u0002garbage"]:
		save.write_file(save.cfg, save.save_path())
		save.write_file(save.cfg, save.save_path())
		var f := FileAccess.open(save.save_path(), FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		save.open_save()
		check(save.wallet() == stars + 1, "stars survive a damaged file, %d" % save.wallet())
	save.write_file(save.people, save.LIST)
	save.write_file(save.people, save.LIST)
	var f2 := FileAccess.open(save.LIST, FileAccess.WRITE)
	f2.store_string("")
	f2.close()
	save.people = ConfigFile.new()
	save.read_file(save.people, save.LIST)
	check(save.name_of(1) == "Liam", "names survive a damaged file, %s" % save.name_of(1))

	# ---- moving to another phone keeps the setting
	save.set_call("both")
	var id: int = save.from_code(save.to_code())
	check(id > 1 and save.call_of(id) == "both", "a code carries the setting")

	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
