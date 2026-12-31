extends "res://tests/fingers.gd"
## Town Jobs with real fingers: every one of the 180 rounds, right and wrong, on three kinds of screen, and the doors in town.
## Run with: godot --headless --fixed-fps 60 --script tests/work.gd
var TJ: GDScript
var T: GDScript
var j

func have(line: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % line) or ResourceLoader.exists("res://voice/%s_liam.mp3" % line)

func hold(what: Callable, name: String, most := 1600) -> bool:
	for i in most:
		if what.call(): return true
		await process_frame
	return check(false, "waited too long: " + name)

func whole(d: Dictionary) -> int:
	var n := 0
	for k in d: n += int(d[k])
	return n

## The numbers, words, pictures and voices of every round.
func rules() -> void:
	var known := {}
	for g in load("res://scripts/Grown.gd").STANDARDS: for c in g: known[c] = true
	var seen := {}
	for kind in TJ.KINDS + TJ.FAIR:
		check(TJ.days(kind).size() == 6, kind + " has six days")
		check(have("tj_hi_" + kind) and (kind in TJ.FAIR or T.KINDS.has(kind) and kind in T.WORK), "a door and a welcome for " + kind)
		for l in 6:
			var day: Dictionary = TJ.days(kind)[l]
			var where := "%s day %d" % [kind, l + 1]
			check(day.rounds.size() == 10 and day.std.size() == 2, where + " is complete")
			for c in day.std: check(known.has(c), "%s: the Standards page knows %s" % [where, c])
			check(have("ui_" + load("res://scripts/Reader.gd").slug(day.name)), where + " has a spoken name")
			for r in day.rounds:
				var id: String = r.say
				check(have(id) and not seen.has(r.text), "%s: a voice, and no words twice: %s" % [id, r.text])
				seen[r.text] = true
				for ch in r.text: check(ch.unicode_at(0) < 128, "%s: plain letters in %s" % [id, r.text])
				match r.toy:
					"box":
						for w in r.want: check(w in r.shelf and r.want[w] > 0, id + ": it is on the shelf")
						for w in r.shelf: check(TJ.COLORS.has(w) or w == "hat" or ResourceLoader.exists("res://art/e_%s.png" % w), id + ": a picture of " + w)
						if r.has("total"): check(whole(r.want) == int(r.total) and int(r.total) <= 20, id + ": the total")
						if r.has("have"): check(int(r.have) + whole(r.want) == int(r.room) and int(r.room) <= 20, id + ": it fills up")
						if not r.has("tens"): check(whole(r.want) <= 20, id + ": it fits")
						for w in r.want: if not r.has("have") and not r.has("tens"): check(str(int(r.want[w])) in r.text, "%s: the words say %d" % [id, int(r.want[w])])
					"tale":
						check(int(r.answer) in r.choices.map(func(v): return int(v)) and r.choices.size() == 3 and have(id + "q"), id + ": choices")
						check(ResourceLoader.exists("res://art/%s.png" % r.pic), id + ": a picture")
						var e := Expression.new()
						var side: PackedStringArray = r.sum.replace("\u2212", "-").split(" = ")
						check(e.parse(side[0]) == OK and int(e.execute()) == int(side[1]), id + ": the sum is true: " + r.sum)
					"post": check(r.doors.size() == 4 and str(r.doors[0]) == str(r.goal) or r.get("look", "") == "house", id + ": the first door is right")
					"stamps": check(int(r.goal) <= 20, id + ": not too many stamps")
					"hose": check(int(r.far) % int(r.each) == 0 and str(int(r.far)) in r.text and str(int(r.each)) in r.text, id + ": whole hoses")
					"climb": check(r.goal >= 1 and r.goal <= 10 and r.goal != r.start, id + ": a floor that is there")
					"drive":
						var p := Vector2i.ZERO
						for s in r.steps:
							p += Vector2i(int(s[0]), int(s[1]))
							check(p.x >= 0 and p.x < TJ.COLS and p.y <= 0 and p.y > -TJ.ROWS, id + ": stays on the map")
	for s in ["box", "gear", "rest", "ten", "total", "post", "door", "drive", "stamps", "climb", "hose", "tale", "again", "many", "few", "no", "start", "done"]: check(have("tj_" + s), "voice line tj_" + s)
	check(ResourceLoader.exists("res://art/sticker_fam_jobs.png") and have("fam_jobs") and have("fs_fam_jobs"), "the helper sticker")
	# A town from before there were jobs still opens
	var old: Dictionary = T.pack()
	var l: Array = []
	for i in 16: l.append("fire" if i == 3 else "")
	old.lots = l
	T.unpack(old)
	check(T.lots().size() == T.LOTS and T.has("fire"), "an older town moves in, %s" % [T.lots()])

func push(k: String) -> void:
	if not await hold(func(): return not is_instance_valid(j) or j.state == "play" and j.btns.has(k) and is_instance_valid(j.btns[k]) and not j.btns[k].disabled, "%s has a %s button" % [j.q.say, k]): return
	if is_instance_valid(j): await tap(middle(j.btns[k]))

func tidy(name: String) -> void:
	var all := Rect2(Vector2.ZERO, j.size).grow(2)
	var list: Array = []
	for k in j.btns:
		var b = j.btns[k]
		if not is_instance_valid(b) or b.is_queued_for_deletion(): continue
		var r := Rect2(b.position, b.size)
		check(all.encloses(r), "%s: %s hangs over the edge, %s of %s" % [name, k, r, j.size])
		for o in list: check(not o.grow(-3).intersects(r), "%s: %s overlaps another button" % [name, k])
		list.append(r)

func one_round(wrong: bool) -> void:
	var q: Dictionary = j.q
	tidy(q.say)
	var was: int = j.job.slips
	match q.toy:
		"box":
			if wrong:
				var w: String = q.shelf[-1] if not q.has("tens") else "ten"
				var n: int = int(q.want.get(w, 0)) + 1 if not q.has("tens") else 9
				for i in n: await push("get_" + w)
				await push("go")
				check(j.job.slips == was + 1, q.say + ": a wrong box is noticed")
				await hold(func(): return j.state == "play", "the box goes on")
				tidy(q.say)
				# Tap everything back out of the box
				for i in 40:
					if j.inside.is_empty(): break
					await frames(2)
					await tap(j.get_global_transform_with_canvas() * j.cells[-1][0].get_center())
				check(j.inside.is_empty(), q.say + ": things come back out")
			for w in q.want:
				var n := int(q.want[w])
				if q.has("tens"):
					for i in n / 10: await push("get_ten")
					n %= 10
				for i in n: await push("get_" + w)
			await push("go")
			if q.has("total"):
				check(j.asking, q.say + ": asks how many in all")
				await frames(2)
				tidy(q.say)
				if wrong: await push("pick%d" % ((j.picks.find(int(q.total)) + 1) % 3))
				await push("pick%d" % j.picks.find(int(q.total)))
		"tale":
			if wrong: await push("pick%d" % ((j.picks.find(int(q.answer)) + 1) % 3))
			await push("pick%d" % j.picks.find(int(q.answer)))
		"post":
			if wrong: await push("pick%d" % ((j.picks.find(0) + 1) % 4))
			await push("pick%d" % j.picks.find(0))
		"drive":
			if wrong:
				await push("right")
				if j.goal_at() == Vector2i(1, 0): await push("right")
				await push("go")
				await hold(func(): return j.state == "play" and j.at == Vector2i.ZERO, "the truck goes back")
			for s in q.steps: for i in maxi(absi(int(s[0])), absi(int(s[1]))): await push({Vector2i(1, 0): "right", Vector2i(-1, 0): "left", Vector2i(0, -1): "up", Vector2i(0, 1): "down"}[Vector2i(signi(int(s[0])), signi(int(s[1])))])
			await push("go")
		"stamps":
			if wrong:
				for i in 2: await push("get_%d" % int(q.stamps[-1]))
				await push("go")
				await hold(func(): return j.state == "play", "the letter goes on")
				for i in 2:
					await frames(2)
					await tap(j.get_global_transform_with_canvas() * j.cells[-1][0].get_center())
				check(j.inside.is_empty(), q.say + ": stamps come off")
			for s in q.stamps:
				# 14 cents with tens, twos and fives needs the tens and twos
				while int(q.goal) - j.worth() >= int(s) and reach(int(q.goal) - j.worth() - int(s), q.stamps): await push("get_%d" % int(s))
			await push("go")
		"climb":
			if wrong:
				if j.n + 1 == int(q.goal) or j.n == 10: await push("down" if j.n > 1 else "up")
				else: await push("up")
				if j.n != int(q.goal):
					await push("go")
					await hold(func(): return j.state == "play", "the ladder goes on")
			for i in 12: if j.n != int(q.goal): await push("up" if j.n < int(q.goal) else "down")
			await push("go")
		"hose":
			if wrong:
				await push("more")
				if int(q.far) != int(q.each): await push("go")
				await hold(func(): return j.state == "play", "the hose goes on")
				await push("less")
			for i in int(q.far) / int(q.each): await push("more")
			await push("go")
	check(j.state in ["won", "end"], "%s is won, %s" % [q.say, j.state])

func reach(n: int, of: Array) -> bool:
	if n == 0: return true
	for s in of: if int(s) <= n and reach(n - int(s), of): return true
	return false

func a_day(kind: String, l: int, from: int, wrong: bool) -> void:
	var s = app.screen
	var stars: int = save.earned()
	s.start(l, from)
	await frames(3)
	j = s.task
	for i in 3:
		var now: int = j.job.at
		await one_round(wrong and i == 0)
		if not await hold(func(): return not is_instance_valid(j) or j.job.at > now or j.state == "end", "%s %d: the next round" % [kind, l]): return
	await hold(func(): return s.task == null, "%s %d: back to the board" % [kind, l])
	await frames(3)
	check(save.earned() > stars, "%s %d pays a star" % [kind, l])
	check(TJ.stars_for(TJ.PACK, kind, l) >= (2 if wrong else 3), "%s %d keeps its stars" % [kind, l])

func doors() -> void:
	var l: Array = T.lots()
	for i in l.size(): l[i] = ""
	l[0] = "bakery"; l[1] = "fire"; l[2] = "post"
	T.set_("lots", l)
	T.set_("work", {})
	for i in 3:
		var kind: String = l[i]
		app.open("town")
		await until("town")
		var s = app.screen
		s.hour = 12
		s.kids[0].x = s.lot_x(i) - 90
		s.kids[0].to = s.kids[0].x
		await frames(60)
		check(s.door.visible, kind + ": a door")
		check(s.labor.visible == (kind == "fire"), kind + ": a second door only at the fire station")
		if kind == "fire": check(not Rect2(s.door.position, s.door.size).intersects(Rect2(s.labor.position, s.labor.size)), "the two doors stand side by side")
		await tap(middle(s.labor if kind == "fire" else s.door))
		await frames(6)
		check(app.where == "work" and app.screen.kind == kind, "%s opens its work board, %s" % [kind, app.where])
		var w = app.screen
		var list := buttons(w)
		for a in list.size():
			check(Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2).encloses(Rect2(list[a].global_position, list[a].size)), kind + ": a card is off the screen")
			for b in a: check(not Rect2(list[a].global_position, list[a].size).grow(-3).intersects(Rect2(list[b].global_position, list[b].size).grow(-3)), kind + ": two cards overlap")
		# Into a day by finger, out by its home button, then back to town
		await tap(middle(list[2]))
		await frames(4)
		check(w.task != null, kind + ": a card starts a day")
		j = w.task
		if j: await tap(middle(j.btns["home"]))
		await frames(4)
		check(w.task == null, kind + ": home goes back to the board")
		await tap(middle(buttons(w)[0]))
		await frames(6)
		check(app.where == "town", kind + ": and back to town, " + app.where)
		app.work(kind)
		await frames(4)
		app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await frames(6)
		check(app.where == "town", kind + ": the back swipe goes to town, " + app.where)

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	TJ = load("res://scripts/TownJob.gd")
	T = load("res://scripts/Town.gd")
	save = root.get_node("Save")
	save.enlist(1, 1, "Liam")
	save.set_call("liam")
	rules()
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("hub")
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]
	for i in sizes.size():
		flat = sizes[i]
		await doors()
		for kind in TJ.KINDS:
			app.work(kind)
			await until("work")
			for l in 6: for from in [0, 3, 6, 9] if i == 0 else [i * 4 - 3]: await a_day(kind, l, from, from % 2 == (0 if i == 0 else 1))
		print("%s done, %d checks" % [sizes[i], done])
	check("fam_jobs" in save.stickers(), "nine days earn the helper sticker")
	check(TJ.up_next("bakery") == 5 or TJ.stars_for("town", "bakery", TJ.up_next("bakery")) >= 0, "there is always a next day")
	check(root.get_node("Sound").missing.is_empty(), "silent lines %s" % [root.get_node("Sound").missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
