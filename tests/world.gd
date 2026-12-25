extends "res://tests/fingers.gd"
## The parts all three games share: one shop, one sticker book, the big journey, friends in town, and math rescues.
## Run with: godot --headless --fixed-fps 60 --script tests/world.gd [-- WxH]
var Fam: GDScript
const KINDS := ["house", "tank", "load", "crew", "ladder", "clock"]
var snd

func press(what: Callable, name: String) -> bool:
	for q in buttons(app.screen):
		if what.call(q):
			await tap(middle(q))
			return true
	return check(false, "no button for " + name)

func the_job():
	for c in g.ui.get_children(): if c.get("job") != null and not c.is_queued_for_deletion(): return c
	return null

func push(j, key: String) -> void:
	for i in 900:
		if j.state == "play" or not is_instance_valid(j): break
		await process_frame
	if check(j.btns.has(key) and is_instance_valid(j.btns[key]), "%s has a %s button" % [j.job.kind, key]): await tap(middle(j.btns[key]))

func settle(j) -> void:
	for i in 1500:
		if not is_instance_valid(j) or j.state != "busy": return
		await process_frame

## Does one job with a finger, first wrong if asked, then right.
func do_job(j, wrong_first: bool) -> void:
	var q: Dictionary = j.job
	var name := "%s at level %d" % [q.kind, q.level]
	if wrong_first:
		match q.kind:
			"tank":
				# Pour the biggest until it spills
				for i in 80:
					if q.slips or j.state == "won": break
					await push(j, "pick%d" % (q.steps.size() - 1))
					await settle(j)
			"load", "clock": await push(j, "go")
			"crew", "ladder": await push(j, "pick%d" % ((q.choices.find(q.answer) + 1) % 3))
		await settle(j)
		if not is_instance_valid(j) or j.state == "won": return
		if q.kind != "tank" or q.now != q.goal: check(q.slips >= 1 and j.state == "play", "%s: a miss is not the end, %s %d" % [name, j.state, q.slips])
	match q.kind:
		"tank":
			for i in 120:
				if not is_instance_valid(j) or j.state == "won": break
				var best := 0
				for k in q.steps.size(): if q.now + q.steps[k] <= q.goal: best = k
				await push(j, "pick%d" % best)
				await settle(j)
		"load":
			for b2 in q.beds.size():
				var want: int = q.each if q.has("groups") else q.goal
				for i in 60:
					if q.beds[b2] == want: break
					await push(j, ("more%d" if q.beds[b2] < want else "less%d") % b2)
				# One too many comes off again
				if want < 10:
					await push(j, "more%d" % b2)
					await push(j, "less%d" % b2)
				check(q.beds[b2] == want, "%s: rocks go on and come off, %d of %d" % [name, q.beds[b2], want])
			await push(j, "go")
		"crew", "ladder": await push(j, "pick%d" % q.choices.find(q.answer))
		"clock":
			for i in 40:
				if posmod(q.now / 60 - q.goal / 60, 12) == 0: break
				await push(j, "hour1")
			for i in 40:
				if q.now % 60 == q.goal % 60: break
				await push(j, "min1")
			await push(j, "go")
	await settle(j)

func math_test() -> void:
	var MJ = load("res://siren/scripts/MathJob.gd")
	# Thousands of questions: all of them possible, and every line recorded
	var missing := {}
	var kinds := 0
	for l in 6:
		for k in KINDS:
			for i in 250:
				var j: Dictionary = MJ.make(k, l)
				kinds += 1
				match k:
					"house":
						var same := {}
						for c in j.choices: same[c] = true
						check(same.size() == 3 and j.answer in j.choices and j.choices.all(func(c): return c >= 1 and c <= 100), "houses %s" % [j])
					"tank": check(j.start > 0 and j.goal > j.start and j.goal <= j.top and 1 in j.steps, "tank %s" % [j])
					"load": check(j.goal >= 2 and j.goal <= 25 and (not j.has("groups") or (j.each >= 2 and j.each <= 5)), "load %s" % [j])
					"crew": check(j.answer >= 1 and j.answer + j.ride == j.all and j.choices.count(j.answer) == 1 and j.choices.size() == 3, "crew %s" % [j])
					"ladder": check(j.start >= 1 and j.start + j.answer == j.goal and j.choices.count(j.answer) == 1, "ladder %s" % [j])
					"clock": check(j.goal % j.step == 0 and j.goal >= 60 and j.goal < 720, "clock %s" % [j])
				var say: Array = []
				if k == "house": say = ["mr_house_%d" % j.answer]
				else:
					var n = MJ.new()
					n.job = j
					say = n.ask() + ["mr_call_" + k]
					n.free()
				match k:
					"tank": for v in range(j.start, j.goal + 1): say += ["have_%d" % v, "now_%d" % v]
					"load": if not j.has("groups"): say += ["have_%d" % j.goal, "now_%d" % j.goal]
				for line in say: if not ResourceLoader.exists("res://voice/%s.mp3" % line): missing[line] = true
	check(missing.is_empty(), "lines without a recording: %s" % [missing.keys()])
	print(kinds, " math rescues made and checked")

	# Pick a job from the menu with a finger, and see it start
	await enter_town()
	g.open_title()
	await frames(3)
	await press_town("open_math")
	check(g.stage == "mathpick", "Math Rescues opens")
	var was: int = MJ.level()
	await tap(Vector2(300 + 476 + 100, 668) + g.off)
	check(MJ.level() == mini(5, was + 1), "Harder works")
	await tap(Vector2(300 + 100, 668) + g.off)
	check(MJ.level() == was, "Easier works")
	var solved := 0
	for l in 6:
		for k in KINDS:
			if k == "house": continue
			for miss in [true, false]:
				save.cfg.set_value("math", "level", l)
				g.open_math()
				await frames(2)
				await press_town("start_math", [k])
				if not check(g.stage == "drive" and not g.math.is_empty(), k + " starts driving"): continue
				g.car.position = g.target
				for i in 200:
					if g.stage == "math": break
					await process_frame
				var j = the_job()
				if not check(g.stage == "math" and j != null, k + " job opens"): continue
				var count: int = save.fam_count("math")
				await do_job(j, miss)
				for i in 600:
					if g.stage == "win": break
					await process_frame
				if check(g.stage == "win" and save.fam_count("math") == count + 1, "%s at level %d, miss %s, is won, %s" % [k, l, miss, g.stage]): solved += 1
	print(solved, " math rescues solved by finger")
	await frames(20)
	await tap(Vector2(640, 613) + g.off)
	check(g.stage == "mathpick", "Next call goes back to the jobs, %s" % g.stage)

	# Finding the house: steer to a wrong one, hear it, then the right one
	var found := 0
	for l in [0, 3, 5]:
		save.cfg.set_value("math", "level", l)
		g.open_math()
		await frames(2)
		await press_town("start_math", ["house"])
		check(g.math_sites.size() == 3 and not g.beacon.visible, "three houses and no arrow that gives it away")
		for a in 3: for c in range(a + 1, 3): check(g.math_sites[a].at.distance_to(g.math_sites[c].at) > 9, "houses stand apart")
		var bad_one = g.math_sites.filter(func(x): return x.n != g.math.answer)[0]
		g.car.position = bad_one.at
		await frames(6)
		check(g.stage == "drive" and g.math.slips == 1 and snd.queue.size() + int(snd.voice.playing) > 0, "the wrong house says so, and the drive goes on")
		await drive_to(g.target)
		for i in 60:
			if g.stage == "win": break
			await process_frame
		if check(g.stage == "win", "house %d found by steering there, %s" % [g.math.get("answer", 0), g.stage]): found += 1
	print(found, " houses found by finger")
	# The level follows the child
	save.cfg.set_value("math", "level", 2)
	save.cfg.set_value("math", "run", 0)
	for i in 2: MJ.done(MJ.make("crew"))
	check(MJ.level() == 3, "two clean jobs make it harder")
	var hard: Dictionary = MJ.make("crew")
	hard.slips = 2
	MJ.done(hard)
	check(MJ.level() == 2, "a hard time makes it easier")
	# Ordinary rescues are still ordinary
	g.open_title()
	await frames(2)
	await press_town("garage", [0])
	check(g.math.is_empty() and g.stage == "garage", "Rescues still opens the garage")

func drive_to(goal: Vector3) -> void:
	var c = g.car
	var p := Vector2.ZERO
	var held := false
	for lap in 5400:
		if g.stage != "drive": break
		var next := goal
		if c.position.distance_to(goal) > 7:
			for q in g.district.directions(c.position, goal):
				var spot := Vector3(q.x, 0, q.y)
				if spot.distance_to(Vector3(c.position.x, 0, c.position.z)) > 2.5:
					next = spot
					break
		p = (g.cam.unproject_position(c.global_position) as Vector2) + Vector2(next.x - c.position.x, next.z - c.position.z).normalized() * 170
		if held: move(p)
		else: down(p)
		held = true
		await physics_frame
	if held: up(p)

func shop_test() -> void:
	await to_hub()
	save.earn(5000)
	await press(func(q): return q.size.y == 112 and absf(middle(q).x - app.screen.size.x * 0.66) < 60, "the shop")
	await until("shop")
	var all: Array = app.screen.all_items()
	check(all.size() >= 90, "%d things in the shop" % all.size())
	var ids := {}
	for it in all:
		ids[it[0] + "_" + it[1]] = true
		if it[0] in ["rider", "puff"] or it[0] in ["sky"]: check((Fam.rider(it[1]) if it[0] == "rider" else Fam.puff(it[1]) if it[0] == "puff" else Fam.pic("res://art/%s_sky.png" % it[1])) != null, "picture of %s %s" % [it[0], it[1]])
		if it[0] == "block": for c in 4: check(Fam.block_face(it[1], c) != null, "blocks %s %d" % [it[1], c])
	check(ids.size() == all.size(), "no two things share a name")
	for i in app.screen.TABS.size():
		var tab: String = app.screen.TABS[i][0]
		await press(func(q): return q.label == app.screen.TABS[i][1], "tab " + tab)
		await frames(3)
		check(app.screen.tab == tab, "tab %s opens" % tab)
		var mine: Array = all.filter(func(it): return it[0] == tab)
		var things := buttons(app.screen).filter(func(q): return q.position.y >= 130 and not q.has_meta("reads"))
		if not check(things.size() == mine.size(), "%s shows %d of %d" % [tab, things.size(), mine.size()]): continue
		for n in [0, mine.size() - 1]:
			things = buttons(app.screen).filter(func(q): return q.position.y >= 130 and not q.has_meta("reads"))
			await tap(middle(things[n]))
			await frames(3)
			check(save.owns(tab + "_" + mine[n][1]) and save.wearing(tab) == mine[n][1], "buying %s %s" % [tab, mine[n][1]])
	check("fam_shop" in save.stickers(), "shopping for all three games earns its sticker")
	app.open("menu")
	await until("hub")

func book_test() -> void:
	await to_hub()
	await press(func(q): return q.size.y == 112 and middle(q).x > app.screen.size.x * 0.75, "the sticker book")
	await until("book")
	for k in ["numbers", "siren", "blocky", "family"]:
		var i: int = ["numbers", "siren", "blocky", "family"].find(k)
		await tap(middle(buttons(app.screen).filter(func(q): return q.position.x == 40)[i]))
		await frames(3)
		check(app.screen.tab == k, "page %s opens" % k)
		var d: Dictionary = app.screen.data[k]
		check(d.all.size() == {numbers = 36, siren = 47, blocky = 96, family = 10}[k], "%d stickers on %s" % [d.all.size(), k])
		for id in d.all: check(Fam.sticker(id) != null, "picture for sticker " + id)
		if k == "family": for id in d.all: check(ResourceLoader.exists("res://voice/fs_%s.mp3" % id), "how to get " + id)
		var pages := {}
		for n in 12:
			pages[app.screen.first] = true
			var next := buttons(app.screen).filter(func(q): return q.icon_name == "next")
			if next.is_empty(): break
			await tap(middle(next[0]))
			await frames(3)
		check(pages.size() == ceili(d.all.size() / float(app.screen.grid().many)), "all pages of %s, %d" % [k, pages.size()])
	# Stickers from every game go on the same picture
	await press(func(q): return q.label == "Make a picture", "making a picture")
	await until("numbers")
	m = app.screen
	await frames(4)
	check(m.where == "stickers" and m.screen.tray.any(func(s): return s.begins_with("k:")) and m.screen.tray.any(func(s): return s.begins_with("s:")), "stickers from the other games are in the tray, %s" % [m.screen.tray.size()])
	await tap(m.screen.slot(0))
	await frames(3)
	check(m.screen.placed.size() >= 1, "one goes on the page")
	await press(func(q): return q.icon_name == "back" and q.position.x < 60, "back")
	await until("book")
	app.open("menu")
	await until("hub")

func journey_test() -> void:
	await to_hub()
	# News of a sticker in the middle of a level must not take the child out of it
	app.news.clear()
	app.play("numbers", "run", {mode = "num", level = 1})
	await until("numbers")
	app.tell("sticker", "fam_math")
	await frames(90)
	if check(app.note != null, "sticker news shows"): await tap(middle(app.note))
	await frames(5)
	check(app.where == "numbers" and app.screen.where == "run", "and tapping it stays in the level, %s" % app.where)
	app.news.clear()
	app.close_note()
	app.open("menu")
	await until("hub")
	if save.cfg.has_section_key("fam", "day"): save.cfg.erase_section_key("fam", "day")
	var trip := func(q): return q.size.y == 112 and middle(q).x < app.screen.size.x * 0.5
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the big journey")
	await until("numbers")
	check(app.screen.where != "menu", "the first stop opens right away, %s" % app.screen.where)
	var stars: int = save.wallet()
	load("res://scripts/Result.gd").open(app.screen.screen, Vector2(300, 200), 3, func(): pass, func(): pass, func(): pass)
	check(save.fam_day().done == ["numbers"], "first stop is ticked off")
	await frames(80)
	if check(app.note != null, "good news slides in"): await tap(middle(app.note))
	await until("hub")
	await frames(3)
	await press(trip, "the second stop")
	await until("siren")
	g = app.screen
	check(g.stage == "mathpick", "the second stop is a math rescue")
	save.fam_tick("siren")
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the third stop")
	await until("blocky")
	check(app.screen.view == "play", "the third stop is a board, %s" % app.screen.view)
	save.fam_tick("blocky")
	save.fam_tick("blocky")
	check(save.fam_day().done.size() == 3 and save.fam_count("trips") >= 1 and "fam_trio" in save.stickers(), "all three make a journey and its sticker")
	app.open("menu")
	await until("hub")
	await frames(3)
	await press(trip, "the prize")
	await until("prize")
	await frames(3)
	var have: int = save.stickers().size()
	await tap(middle(buttons(app.screen).filter(func(q): return q.size.y == 270)[1]))
	await frames(4)
	check(save.stickers().size() == have + 1 and save.fam_day().prize and save.wallet() >= stars + 5, "one sticker and five stars")
	save.take_prize("pizza")
	check(save.stickers().size() == have + 1, "only one prize a day")
	app.open("menu")
	await until("hub")
	await frames(3)

func town_life_test() -> void:
	await enter_town()
	g.garage(2)
	g.pick("fire_truck")
	await frames(20)
	check(g.car.model.get_node_or_null("Rider") != null, "the friend from the shop rides along")
	check(g.car.model.get_node("Driver").texture == root.get_node("Art").tex[str(save.face())], "the player's own number drives")
	check(g.friends.list.size() == 12, "twelve friends in town")
	for f in g.friends.list:
		check(g.district.valid(f.node.position * Vector3(1, 0, 1), 0.8), "%s stands in the clear at %s" % [f.id, f.node.position])
		check(ResourceLoader.exists("res://voice/fr_%s.mp3" % f.id), "voice for " + f.id)
		g.car.position = f.node.position + Vector3(3, 0, 0)
		await frames(4)
		check(f.hop > 0, f.id + " says hi")
	check(save.friends().size() == 12 and "fam_crew" in save.stickers(), "meeting friends earns a sticker, %d" % save.friends().size())
	g.car.position = Vector3.ZERO
	await frames(20)
	await steer(Vector2.RIGHT, 60)
	check(g.puffs.kind != "", "puffs are picked")
	# Every vehicle takes a rider, without errors
	for t in g.gm.VEHICLE_CATALOG:
		g.car.configure_vehicle(t)
		check(g.car.model.get_node_or_null("Rider") != null, "rider on " + t)
	app.open("menu")
	await until("hub")

func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	Fam = load("res://scripts/Fam.gd")
	for a in OS.get_cmdline_user_args(): if "x" in a: flat = Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))
	root.size = flat
	save.enlist(1, 1, "Liam")
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	await shop_test()
	await town_life_test()
	# A little of everything for the book
	var gm = root.get_node("GameManager")
	gm.read_save()
	for t in ["fire_truck", "police_car"]: gm.add_sticker("town", t)
	gm.save_profile()
	app.play("blocky")
	await until("blocky")
	check(load("res://blocky/scripts/visuals/CraftTextures.gd").dressed == "trucks" and load("res://blocky/scripts/visuals/CraftDraw.gd").place == "space", "Blocky wears what was bought")
	app.screen.start_run(0, 0)
	await frames(10)
	app.open("menu")
	await until("hub")
	await book_test()
	await journey_test()
	await math_test()
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
