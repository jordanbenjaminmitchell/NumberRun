extends "res://alchemy/tests/monkey.gd"
## One finger plays a whole name through the real pages: nine nights, two anchors, the binding, and on to the next name.
func tap(p: Vector2, hold := 2) -> void:
	press(p, true)
	await wait(hold)
	press(p, false)
	await wait(3)
func find(w: String) -> Button:
	for b in m.page.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.get("words") == w or b.get_meta("id", "") == w): return b
	return null
func hit(w: String) -> bool:
	var b := find(w)
	if b == null:
		bad += 1
		print("NO KEY ", w, " on ", m.where, " night ", m.sim.day)
		return false
	await tap(b.get_global_rect().get_center())
	await wait(4)
	return true
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)
func go() -> void:
	RenderingServer.render_loop_enabled = false
	rng.seed = 5
	await open()
	m.set_up.voice = false
	await tap(m.page.get_children().filter(func(b): return b.get("picked"))[0].get_global_rect().get_center())
	await wait(5)
	for w in ["Next", "Next", "Start!"]: await hit(w)
	var anchors := 0
	var safety := 0
	while m.sim.bound_essences.is_empty() and safety < 1500:
		safety += 1
		match m.where:
			"night":
				if m.page.mode == "anchor":
					anchors += 1
					check(m.page.items.size() > 0, "anchors to pick from")
					await hit("Keep it forever")
				elif not m.page.pop.is_empty(): await tap(m.size / 2, 3)
				elif m.sim.actions > 0:
					var s = m.sim
					var ready: Dictionary = m.page.Prep.ready_experiment(s)
					if not ready.is_empty():
						await hit("mix")
						for k in ready.ingredients: await hit(k)
						await hit("Mix!")
					elif s.day in [2, 4] and s.actions == 2:
						await hit("read" if s.day == 2 else "turret")
						await hit("Keep it!")
					elif s.day in [3, 5, 7] and s.actions == 2:
						await hit("gather")
						await hit("Take it!")
					else:
						await hit("brew")
						await hit("Brew %d" % s.brew_output())
					await wait(20)
				else:
					if m.sim.hp < 75 and m.sim.gold >= 25 and m.sim.purchases.count("repair") < 2 and m.sim.day > 1:
						await hit("shop")
						await tap(find("repair").get_global_rect().get_center())
						await hit("Buy it")
						m.step_back()
						await wait(4)
						continue
					if m.sim.day == 4 and m.sim.night_contract == "":
						await hit("deal")
						await hit("It's a deal")
						await wait(20)
						continue
					await hit("door")
					await wait(5)
					check(m.where == "field", "the door goes to the tower")
			"field": await fight()
			"dawn":
				# Losing a night is part of the game. The robot tries again, like a child would
				if m.sim.phase == "defeat": print("lost night %d, once more" % m.sim.day)
				await hit("Next night" if m.sim.phase == "victory" else "Try again")
			"stone":
				check(m.sim.day == 9, "nine nights")
				await hit("Say the name!")
			_:
				print("lost on ", m.where)
				break
	check(anchors in [1, 2], "an anchor for every rival that was routed, %d" % anchors)
	check(m.sim.bound_essences == ["Fire"], "Fire is bound")
	check(m.sim.route != "Fire" and m.sim.day == 1, "a new name is ready: " + m.sim.route)
	check(m.where == "stone", "and the stone shows it")
	var book = JSON.parse_string(FileAccess.get_file_as_string((str(Engine.get_meta("alchemy_home", "user://")) + "grimoire.json")))
	check(book.bound_essences == ["Fire"] and book.furthest_night == 9, "the book knows, for the cabinet")
	await hit("Play this one")
	check(m.where == "night" or m.where == "tale", "and it starts")
	check(m.step_back() and m.where == "title", "back goes to the title")
	check(not m.step_back(), "and then out")
	print("CAMPAIGN: %d problems, hearts at the end %d" % [bad, m.sim.hp])
	quit(bad)
func fight() -> void:
	var f = m.page
	var s = m.sim
	while m.where == "field" and is_instance_valid(f) and s.phase == "siege":
		if f.resting: await tap(f.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		await wait(rng.randi_range(8, 18))
		if m.where != "field" or s.phase != "siege": break
		if f.coach in ["bottle", "steam", "water", "turret"]:
			var want: String = {bottle = "Fire", steam = "Fire", water = "Water", turret = "Turret"}[f.coach]
			await tap(spot(f, want) if f.chosen != want else f.hand_at())
			continue
		if s.clock > 18 and s.deployments_left > 0 and s.turret.life <= 0:
			await tap(spot(f, "Turret"))
			await tap(f.px(s.PADS[1]))
			continue
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 925)
		if foes.is_empty(): continue
		if foes.size() > 3 and rng.randf() < 0.3:
			if rng.randf() < 0.5 and f.help_rest <= 0:
				await tap(spot(f, "bulb"))
				continue
			for q in f.slots: if s.POTIONS.has(q[1]) and rng.randf() < 0.4:
				await tap(q[0].get_center())
				await tap(f.px(Vector2(foes[foes.size() / 2].x - 20, 430)))
				break
			continue
		foes.sort_custom(func(a, b): return a.x < b.x)
		await tap(f.px(Vector2(foes[0].x, foes[0].y - 17)), 14)
	for i in 400:
		if m.where != "field": return
		await process_frame
	check(false, "the siege ends")
func spot(f, w: String) -> Vector2:
	for q in f.slots: if q[1] == w: return q[0].get_center()
	return Vector2(1, 400)
