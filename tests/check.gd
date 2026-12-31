extends SceneTree
## The Skill Check: every question can be shown and answered, the levels follow the rules, a check can stop and go on, and the report is right.
var done := 0
var bad := 0
var save
var M
func _initialize() -> void: run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("WRONG: ", what)
		if bad > 30: quit(1)
func frames(n: int) -> void: for i in n: await process_frame
func have(k: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % k)
func tap(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at; e.pressed = down
		root.push_input(e, true)
		var m := InputEventMouseButton.new()
		m.position = at; m.global_position = at; m.button_index = MOUSE_BUTTON_LEFT; m.pressed = down
		root.push_input(m, true)
		await process_frame
func mid(b: Control) -> Vector2: return b.get_global_transform_with_canvas() * (b.size / 2)
func btns(n: Node) -> Array: return n.get_children().filter(func(x): return x is BaseButton)
## Answers one question by finger: i is the place in q.a, and -1 is "I don't know yet".
func reply(c, i: int) -> void:
	if i < 0:
		await tap(mid(btns(c).filter(func(b): return b.label == "?")[0]))
		return
	var spot: int = c.order.find(i)
	var three: Array = btns(c).filter(func(b): return b.draw_more.is_valid())
	check(three.size() == 3, "three answers")
	await tap(mid(three[spot]))
	check(c.chosen == spot, "the answer is picked, and nothing is said about it")
	await tap(mid(btns(c).filter(func(b): return b.icon_name == "next")[0]))
func pattern(m, code: String, list: Array, extra := {}) -> Object:
	m.open("check", {codes = [code]}.merged(extra))
	await frames(2)
	var c = m.screen
	c.begin()
	await frames(1)
	for i in list:
		check(c.stage == "ask", "%s still asks" % code)
		await reply(c, i)
	return c

func run() -> void:
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	save = root.get_node("Save"); var sound = root.get_node("Sound")
	M = load("res://scripts/Mastery.gd"); var K = load("res://scripts/Know.gd"); var G = load("res://scripts/Grown.gd"); var W = load("res://scripts/Way.gd"); var S = load("res://scripts/Stim.gd")
	save.enlist(save.who, 1, "Liam")
	while app.where != "hub": await process_frame
	app.play("numbers", "path")
	while app.where != "numbers": await process_frame
	await frames(5)
	var m = app.screen
	# ---- the bank
	var codes: Array = M.codes()
	check(codes.size() == 128, "128 standards")
	for k in ["sc_hi", "sc_how", "sc_next", "sc_more", "sc_bye", "ui_i_dont_know_yet", "ui_show_what_you_know"]: check(have(k), "voice " + k)
	for s in codes:
		check((M.bank(s).size() == 10) != (M.ask(s) != ""), "%s has ten questions or a grown-up prompt" % s)
		var ids := {}
		for q in M.bank(s):
			ids[q.id] = true
			check(q.a.size() == 3 and q.why.size() == 2, "three answers in " + q.id)
			for k in q.say + q.get("hear", []): check(have(k), "voice %s of %s" % [k, q.id])
			if q.draw == "pic": for v in q.a: check(ResourceLoader.exists("res://art/e_%s.png" % v), "picture " + v)
			if q.has("pic"):
				var p: Dictionary = q.pic
				if p.show in ["lengths", "ruler2"]: for v in p.pics: check(ResourceLoader.exists("res://art/long_%s.png" % v), "long " + v)
				if p.show in ["ruler", "tiles"]: check(ResourceLoader.exists("res://art/long_%s.png" % p.pic), "long " + p.pic)
				if p.show == "parts": check(S.PIECES.has(p.what), "pieces for " + p.what)
		check(M.bank(s).is_empty() or ids.size() == 10, "ten different ids")
	# ---- the rule
	for v in [[[1, 1, 1, 1], 3], [[1, 0, 1, 1, 1], 3], [[1, 1, 1, 0, 1], 3], [[0, 0], 1], [[1, 0, 0], 1], [[1, 1, 0, 0], 2], [[1, 1, 1, 0, 0], 2], [[1, 1, 1], -1], [[1, 1, 1, 0], -1], [[0], -1], [[], -1]]: check(M.verdict(v[0]) == v[1], "verdict %s" % [v])
	for n in 32:
		var a: Array = range(5).map(func(i): return (n >> i) & 1)
		check(range(6).any(func(i): return M.verdict(a.slice(0, i)) >= 0), "five questions always settle it")
	# ---- with fingers
	var stars: int = save.wallet()
	var c = await pattern(m, "K.OA.4", [0, 0, 0, 0])
	check(c.stage == "done" and M.level(save.cfg, "K.OA.4") == 3 and save.wallet() == stars + 5, "four right is Proficient, and five stars")
	check(K.card(save.cfg, "K.OA.4").a.size() == 4, "the answers count as practice too")
	stars = save.wallet()
	c = await pattern(m, "K.CC.7", [1, -1])
	check(c.stage == "done" and M.level(save.cfg, "K.CC.7") == 1 and save.wallet() == stars + 5, "two misses is Beginning, with the same stars")
	c = await pattern(m, "2.NBT.5", [0, 0, 2, 1])
	check(M.level(save.cfg, "2.NBT.5") == 2, "Developing")
	c = await pattern(m, "RF.K.2a", [0, 1, 0, 0, 0])
	check(M.level(save.cfg, "RF.K.2a") == 3, "one miss is still Proficient")
	# ---- a week later, with other questions
	var h: Dictionary = M.card(save.cfg, "K.OA.4").duplicate(true)
	h.h[0].day -= 6; save.cfg.set_value("check", "K.OA.4", h)
	check(not M.due(save.cfg, "K.OA.4"), "six days is too soon")
	h.h[0].day -= 1; save.cfg.set_value("check", "K.OA.4", h)
	check(M.due(save.cfg, "K.OA.4") and M.plan(save.cfg)[0] == "K.OA.4", "after a week it comes first")
	var before: Array = h.seen.duplicate()
	c = await pattern(m, "K.OA.4", [0, 0, 0, 0])
	check(M.level(save.cfg, "K.OA.4") == 4, "Mastered")
	check(M.card(save.cfg, "K.OA.4").h[-1].items.all(func(q): return not q[0] in before), "with new questions")
	check(not M.due(save.cfg, "K.OA.4") and M.due(save.cfg, "K.OA.4", K.now() + 60), "and again after two months")
	c = await pattern(m, "K.OA.4", [2, 1])
	check(M.level(save.cfg, "K.OA.4") == 1, "it can go down")
	c = await pattern(m, "K.OA.4", [0, 0, 0, 0])
	check(M.level(save.cfg, "K.OA.4") == 3, "and has to be proven again")
	# ---- the plan
	for start in ["little", "middle", "big"]:
		W.start(save.cfg, start)
		var p: Array = M.plan(save.cfg)
		check(p.size() == 3 and p.any(M.is_read) and not p.all(M.is_read), "math and reading: %s" % [p])
		check(p.all(func(s): return absi(M.grade(s) - ["little", "middle", "big"].find(start)) <= 1 or M.level(save.cfg, s) > 0 or K.state(save.cfg, s) != "none"), "near the grade: %s %s" % [start, p])
	# ---- stop, and go on
	m.open("check"); await frames(2)
	c = m.screen; c.begin(); await frames(1)
	var kept: Array = c.codes.duplicate()
	await reply(c, 0)
	var next_one: String = c.q.id
	m.back(); await frames(2)
	check(m.where == "path", "the back swipe goes to the path")
	m.open("check"); await frames(2)
	c = m.screen
	check(c.codes == kept and c.items.size() == 1, "it goes on where it stopped")
	c.begin(); await frames(1)
	check(c.q.id == next_one, "with the same next question")
	for s in 40:
		if c.stage == "done": break
		await reply(c, -1 if s % 2 else 0)
	check(c.stage == "done" and save.cfg.get_value("checknow", "run", {}).is_empty(), "and to the end")
	await tap(mid(btns(c).filter(func(b): return b.label == "All done")[0])); await frames(2)
	check(m.where == "path", "All done goes home")
	# ---- it speaks when the voice is off, and only here
	save.cfg.set_value("settings", "voice", false)
	m.open("check", {codes = ["RF.K.3a"]}); await frames(2)
	check(sound.talks(), "the check talks"); m.open("path"); check(not sound.talks(), "nothing else does")
	save.cfg.set_value("settings", "voice", true)
	# ---- every question on a phone and on a tablet
	for wide in [Vector2i(1600, 720), Vector2i(1280, 960)]:
		root.size = wide; root.content_scale_size = wide
		await frames(2)
		m.open("check", {codes = ["K.CC.2"]}); await frames(2); c = m.screen
		for s in codes: for q in M.bank(s):
			c.codes = [s]; c.at = 0; c.items = []; c.asks = [q, q, q, q, q]; c.stage = "ask"; c.ask()
			await process_frame
			var all: Array = btns(c)
			for i in all.size():
				var r := Rect2(all[i].position, all[i].size)
				check(Rect2(Vector2.ZERO, c.size).encloses(r), "inside the screen " + q.id)
				if q.has("pic") and all[i].position.y > 200: check(not c.stim_box().intersects(r), "the picture is free " + q.id)
				for j in i: check(not r.intersects(Rect2(all[j].position, all[j].size)), "buttons do not touch " + q.id)
			check(c.order.size() == 3 and c.order.has(0), "order")
		# ---- the page for grown-ups
		m.open("grown", {tab = "mastery"}); await frames(2)
		var page = m.screen.get_children().filter(func(x): return x.has_method("draw_skill"))[0]
		for s in codes:
			page.code = s; page.build(); await process_frame
			for b in btns(page): check(Rect2(Vector2.ZERO, page.size).encloses(Rect2(b.position, b.size)), "page button inside " + s)
		page.code = ""
		for g in 5: for l in 4:
			page.grade = g; page.leaf = l; page.build(); await process_frame
			var all: Array = btns(page)
			for i in all.size(): for j in i: check(not Rect2(all[i].position, all[i].size).intersects(Rect2(all[j].position, all[j].size)), "page buttons do not touch %d %d" % [g, l])
	# ---- a grown-up says how it went, also for another child
	save.add_player(2, "Ezra")
	m.open("grown", {tab = "mastery"}); await frames(2)
	var page = m.screen.get_children().filter(func(x): return x.has_method("draw_skill"))[0]
	page.who = save.players()[-1]; page.code = "K.CC.1"; page.build(); await frames(1)
	await tap(mid(btns(page).filter(func(b): return b.label == "On their own")[0])); await frames(2)
	check(M.level(save.file_of(page.who), "K.CC.1") == 3, "seen by a grown-up")
	check(m.screen.dismiss() and page.code == "" and not m.screen.dismiss(), "back closes the skill first")
	page.how = true; page.build(); await frames(2)
	# ---- the report
	var rep: String = M.report(save.cfg, "Liam")
	check("2.NBT.5" in rep and "Developing" in rep and "Mix-up" in rep and not "<null>" in rep, "the report")
	var tab: PackedStringArray = M.table(save.cfg, "Liam").split("\n")
	check(tab.size() == 129 and Array(tab).all(func(l): return l.split("\t").size() == 11), "the table has 128 rows")
	check(sound.missing.is_empty(), "no missing voice %s" % [sound.missing.slice(0, 5)])
	print(done, " checks, ", bad, " wrong")
	quit(1 if bad else 0)
