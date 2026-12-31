extends "res://tests/fingers.gd"
## Mitchell Fam Town with real fingers: building, every toy, two walkers at once, decorating, the houses, and going out and back.
## Run with: godot --headless --fixed-fps 60 --script tests/town.gd [-- WxH]
var T: GDScript
var s

func have(line: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % line) or ResourceLoader.exists("res://voice/%s_liam.mp3" % line)

func hold(what: Callable, name: String, most := 1500) -> bool:
	for i in most:
		if what.call(): return true
		await process_frame
	return check(false, "waited too long: " + name)

## Taps a place in town, given in town pixels.
func poke(x: float, y: float) -> void:
	await tap(Vector2((x - s.cam) * s.k, y * s.k))
	await frames(2)

## Walks to a building by looking straight at it.
func go_to(i: int, off := -120.0) -> void:
	s.kids[s.lead].x = s.lot_x(i) + off
	s.kids[s.lead].to = s.kids[s.lead].x
	s.kids[s.lead].goal = {}
	s.look = false
	for w in s.pals: w.x = -9999.0; w.to = -9999.0; w.idle = 9999.0; w.plan = {}; w.inside = 0.0
	for w in s.kids: if w != s.kids[s.lead]:
		w.x = s.lot_x(i) + 9000.0
		w.to = w.x
		w.idle = 9999.0
	s.cars.clear()
	s.next_car = 999.0
	s.cam = clampf(s.kids[s.lead].x - s.wide() / 2, 0, maxf(0, s.land() - s.wide()))
	await frames(3)

func town() -> void:
	app.open("town")
	await until("town")
	s = app.screen
	s.hour = 12
	await frames(4)

func rules() -> void:
	# Everything that can be built has a picture, a voice and a place
	var sum := 0
	for id in T.KINDS:
		var q: Array = T.KINDS[id]
		sum += q[1]
		check(ResourceLoader.exists("res://art/%s.png" % q[2]), "a picture of " + id)
		check(have("tb_" + ("house" if id.begins_with("house") else id)), "a voice line for " + id)
	check(T.KINDS.size() == T.LOTS, "there is land for everything, %d and %d" % [T.KINDS.size(), T.LOTS])
	for l in ["tw_first", "tw_hi", "tw_build", "tw_more", "tw_pick", "tw_hammer", "tw_built", "tw_deco", "tw_full", "tw_two", "tw_home", "tw_blast", "tw_tall", "tw_room", "fam_town", "fs_fam_town"]: check(have(l), "voice line " + l)
	for d in T.DECO: check(ResourceLoader.exists("res://art/%s.png" % d[0]), "a picture of " + d[0])
	check(ResourceLoader.exists("res://art/sticker_fam_town.png"), "the town sticker")
	# Stars from anybody count, and building takes nothing out of a wallet
	var was: int = T.stars()
	check(was == T.GIFT, "a new town has a gift of %d, %d" % [T.GIFT, was])
	save.earn(30)
	check(T.stars() == was + 30, "stars from a game reach the town")
	save.buy("hat_cap", 5)
	check(T.stars() == was + 30, "shopping does not cost the town anything")
	var two: int = save.add_player(4, "Ezra")
	save.switch_to(two)
	save.earn(12)
	save.switch_to(1)
	check(T.stars() == was + 42, "both children build one town, %d" % T.stars())
	var wallet: int = save.wallet()
	check(T.start(0, "house1") and T.stars() == was + 32 and save.wallet() == wallet, "building uses town stars only")
	check(not T.start(0, "ice") and not T.start(1, "house1") and not T.start(1, "rocket"), "no building twice, on top of another, or without stars")
	check(T.has("house1") and not T.done("house1"), "it still has to be put up")
	for i in T.TAPS: check(T.hammer("house1") == (i == T.TAPS - 1), "tap %d" % i)
	check(T.done("house1") and not T.hammer("house1"), "done")
	T.forget()
	check(T.done("house1") and T.stars() == was + 32, "it is still there after a restart")
	save.remove_player(two)
	check(T.stars() == was + 32, "stars stay when a player leaves, %d" % T.stars())
	# The town moves to a new phone together with a player
	T.place(3, 500)
	var code: String = save.to_code()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE + ".bak"))
	T.forget()
	check(T.built().is_empty(), "an empty phone")
	var id: int = save.from_code(code)
	check(id == 2 and T.done("house1") and T.deco().size() == 1, "the town came along")
	check(T.stars() >= 0, "never less than no stars")
	for bad_town in [{}, {lots = []}, {lots = [1, 2]}, {lots = ["house1", "house1"]}, "town", {lots = range(16)}, {lots = ["castle"] + range(15).map(func(_x): return "")}]:
		var before: Array = T.lots()
		T.set_("lots", [])
		T.unpack(bad_town)
		check(T.built().is_empty(), "a broken town is not used: %s" % [bad_town])
		T.set_("lots", before)
	save.remove_player(id)
	# A new start for the rest
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE + ".bak"))
	T.forget()

func build_test() -> void:
	await to_hub()
	check(app.screen.cards.size() == 4, "four windows")
	await tap(middle(app.screen.cards[2]))
	await until("town")
	s = app.screen
	s.hour = 12
	await frames(5)
	check(s.lots.count("") == T.LOTS, "nothing is built yet")
	await go_to(0, -200)
	await poke(s.lot_x(0), 420)
	check(s.state == "pick", "the sign opens the list")
	clear_of(s, "the list")
	var cards: Array = buttons(s).filter(func(b): return b.size.y == 330)
	check(cards.size() == 6, "six to choose from, %d" % cards.size())
	# Too dear: it says so, and nothing changes
	var had: int = s.pot
	for b in cards: if T.cost("play") > had and b.get_meta("read") == "Playground":
		await tap(middle(b))
		check(s.state == "pick" and T.built().is_empty(), "not enough stars")
	await tap(middle(cards[0]))
	await frames(4)
	check(s.state == "walk" and s.lots[0] == "house1" and s.work.has("house1"), "Liam's house has begun")
	for i in T.TAPS - 1: await poke(s.lot_x(0), 400)
	check(s.work.get("house1", 0) == T.TAPS - 1, "seven taps with the hammer, %s" % s.work)
	# Leaving in the middle of the work keeps it
	await town()
	await go_to(0, -200)
	check(s.work.get("house1", 0) == T.TAPS - 1, "half a house is kept")
	await poke(s.lot_x(0), 400)
	check(T.done("house1"), "the house is done")
	await frames(4)
	# Everything else
	save.earn(900)
	await town()
	var order: Array = T.KINDS.keys().filter(func(q): return not q.begins_with("house"))
	for i in order.size():
		var lot := i + 1
		check(lot < T.open_lots(), "there is always free land, %d of %d" % [lot, T.open_lots()])
		await go_to(lot, -200)
		await poke(s.lot_x(lot), 420)
		if not check(s.state == "pick", "list for " + order[i]): return
		var first: String = T.choices()[0]
		await tap(middle(buttons(s).filter(func(b): return b.size.y == 330)[0]))
		await frames(3)
		check(s.lots[lot] == first, "%s stands on land %d" % [first, lot])
		for n in T.TAPS: await poke(s.lot_x(lot), 400)
		check(T.done(first), first + " is up")
	check("fam_town" in save.stickers(), "six buildings earn the sticker")
	check(T.choices().is_empty(), "everything is built, %s" % [T.choices()])

func toys_test() -> void:
	await town()
	for i in s.lots.size():
		var id: String = s.lots[i]
		if id == "": continue
		await go_to(i, 150.0 if id in ["fire", "clock"] else -150.0)
		var q: Dictionary = s.toy(id)
		var kid: Dictionary = s.kids[s.lead]
		match id:
			"house1":
				await poke(s.lot_x(i), 330)
				check(q.on, "the lights go on")
				await poke(s.lot_x(i), 330)
				check(not q.on, "and off")
			"ice":
				for n in 7: await poke(s.lot_x(i), 400)
				check(kid.treat == 5, "five scoops at most, %d" % kid.treat)
				await hold(func(): return kid.treat == 0, "the ice cream is eaten")
			"pond":
				await poke(s.lot_x(i) + 60, 520)
				check(q.list.size() == 1 and q.v > 0, "a splash")
			"fire", "wheel", "rocket", "play":
				await poke(s.lot_x(i) + (60 if id == "rocket" else -80), 420)
				check(q.on and kid.ride == id, "%s takes the child along" % id)
				var far := 0.0
				var from: Vector2 = Vector2(kid.x, 598)
				for n in 1200:
					await process_frame
					if not q.on: break
					if n > 5: far = maxf(far, from.distance_to(kid.at))
				check(not q.on and kid.ride == "" and q.riders.is_empty(), "%s brings everybody back" % id)
				check(far > 180, "%s really goes somewhere, %d" % [id, far])
				check(absf(kid.x - s.lot_x(i)) < 330, "%s: back at the start, %d away" % [id, absf(kid.x - s.lot_x(i))])
			"tower":
				for n in T.BLOCKS:
					await hold(func(): return q.list.all(func(b): return b.y == 0), "a block lands")
					await poke(s.lot_x(i), 360)
					check(q.n == n + 1, "block %d, %d" % [n + 1, q.n])
				await hold(func(): return q.n == 0, "the tower comes down")
				check(T.get_("towers", 0) == 1, "and counts")
			"school", "library", "shop":
				await poke(s.lot_x(i), 350)
				check(q.v > 0.5, id + " does something")
			"clock":
				await poke(s.lot_x(i), 300)
				check(q.n >= 1, "the clock strikes")
				await hold(func(): return q.n == 0 and q.v == 0, "and stops")
			"band":
				for b in 8:
					var r: Rect2 = s.bar(i, b)
					await poke(r.get_center().x, r.position.y + 40)
					check(q.list.any(func(v): return v.b == b), "bar %d rings" % b)
				await poke(s.lot_x(i), 200)
				check(q.on, "the tune starts")
				await hold(func(): return not q.on, "and ends")
	# From far away the child walks up first, and then rides
	var w: int = s.lots.find("wheel")
	await go_to(w, -420)
	s.cam = s.lot_x(w) - s.wide() / 2
	await poke(s.lot_x(w), 420)
	check(not s.toy("wheel").on and not s.kids[s.lead].goal.is_empty(), "walks up to the wheel")
	await hold(func(): return s.kids[s.lead].ride == "wheel", "and gets on")
	# A tap on the ground is a walk, a drag looks around
	await town()
	await go_to(2, 0)
	var at: float = s.kids[s.lead].x
	await poke(at + 300, 690)
	await frames(80)
	check(absf(s.kids[s.lead].x - at - 300) < 8, "walks to the finger, %d" % (s.kids[s.lead].x - at))
	var cam: float = s.cam
	var p := Vector2(root.get_visible_rect().size.x * 0.7, 300)
	down(p)
	for n in 12:
		p.x -= 30
		move_by(p, Vector2(-30, 0))
		await process_frame
	up(p)
	await frames(5)
	check(s.look and absf(s.cam - cam) > 100, "looking around, %d" % (s.cam - cam))
	# Trucks drive by, and honk
	s.cars.append({pic = "ambulance", x = s.cam + s.wide() / 2, dir = 1, v = 0.0, hop = 0.0})
	await poke(s.cars[-1].x, s.ROAD - 40)
	check(s.cars.any(func(c): return c.hop > 0), "a truck honks")

func move_by(p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = glass(p)
	e.relative = rel
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func pair_test() -> void:
	var two: int = save.add_player(4, "Ezra")
	await town()
	check(s.kids.size() == 2, "two children in town")
	var b: Array = buttons(s).filter(func(q): return q.icon_name == "people")
	check(b.size() == 1, "a button for two")
	await tap(middle(b[0]))
	await frames(4)
	check(s.two, "two can play")
	clear_of(s, "two players")
	for w in 2: for i in 3:
		check(Rect2(Vector2.ZERO, s.size).encloses(s.pad(w, i)), "pad %d %d is on the screen" % [w, i])
		for q in buttons(s): check(not s.pad(w, i).intersects(Rect2(q.position, q.size)), "pad %d %d is clear" % [w, i])
	check(not s.pad(0, 2).intersects(s.pad(1, 0)), "the pads are apart")
	# Both walk at the same time, with two fingers
	var i: int = s.lots.find("pond")
	s.kids[0].x = s.lot_x(i) - 60
	s.kids[1].x = s.lot_x(i) + 60
	var from := [s.kids[0].x, s.kids[1].x]
	down(s.pad(0, 0).get_center(), 0)
	await process_frame
	down(s.pad(1, 1).get_center(), 1)
	await frames(30)
	var mine: Array = s.walkers()
	check(s.kids[mine[0]].x < from[mine[0]] - 100 and s.kids[mine[1]].x > from[mine[1]] + 100, "one goes left and one goes right, %d and %d" % [s.kids[mine[0]].x - from[mine[0]], s.kids[mine[1]].x - from[mine[1]]])
	await frames(400)
	check(absf(s.kids[0].x - s.kids[1].x) < s.wide() - 150, "nobody leaves the picture, %d of %d" % [absf(s.kids[0].x - s.kids[1].x), s.wide()])
	up(s.pad(0, 0).get_center(), 0)
	up(s.pad(1, 1).get_center(), 1)
	await frames(4)
	var rest: float = s.kids[0].x
	await frames(20)
	check(absf(s.kids[0].x - rest) < 1 and s.held.is_empty(), "letting go stops")
	# Two on one ride
	var r: int = s.lots.find("rocket")
	for w in s.kids:
		w.x = s.lot_x(r) - 50
		w.to = w.x
	await frames(3)
	await tap(s.pad(0, 2).get_center(), 0)
	await tap(s.pad(1, 2).get_center(), 1)
	await frames(3)
	check(s.toy("rocket").riders.size() == 2, "two fly together, %s" % s.toy("rocket"))
	await hold(func(): return not s.toy("rocket").on, "and land")
	check(s.kids.all(func(w): return w.ride == ""), "both are out")
	await tap(middle(buttons(s).filter(func(q): return q.icon_name == "people")[0]))
	await frames(4)
	check(not s.two, "back to one")
	# A tap on the other child makes that one the walker, and they go in as themselves
	s.kids[1].x = s.kids[0].x + 120
	s.kids[1].to = s.kids[1].x
	s.kids[1].idle = 99.0
	s.look = false
	await frames(40)
	await poke(s.kids[1].x, s.WALK - 50)
	check(s.lead == 1, "Ezra walks now")
	var e: int = s.lots.find("school")
	await go_to(e, 0)
	await frames(3)
	check(s.door.visible, "the school has a door")
	await tap(middle(s.door))
	await until("numbers")
	check(save.who == two and app.screen.where == "path", "Ezra goes to his own path")
	app.screen.leave()
	await until("town")
	check(app.screen.kids.size() == 2 and app.screen.kids[app.screen.lead].id == two, "and comes back to town")
	save.switch_to(1)

func doors_test() -> void:
	for q in [["fire", "siren"], ["tower", "blocky"], ["library", "books"], ["shop", "shop"]]:
		await town()
		await go_to(s.lots.find(q[0]), 0)
		await frames(3)
		if not check(s.door.visible, "a door on the " + q[0]): continue
		await tap(middle(s.door))
		await until(q[1])
		await frames(8)
		if q[1] == "siren": app.screen.go_home()
		elif q[1] == "blocky": app.screen.go_back()
		else: app.screen.main.open("menu")
		await until("town")
		check(root.content_scale_size == Vector2i(1280, 720), "town has its shape back after " + q[1])
	s = app.screen
	await go_to(s.lots.find("pond"), 0)
	await frames(3)
	check(not s.door.visible, "a pond has no door")
	app.open("menu")
	await until("hub")
	app.open("shop")
	await until("shop")
	app.open("menu")
	await until("hub")

func garden_test() -> void:
	await town()
	await tap(middle(buttons(s).filter(func(q): return q.get_meta("read", "") == "Decorate")[0]))
	await frames(4)
	check(s.state == "deco", "decorating")
	var pot: int = T.stars()
	# The first page: four for the season, and eight more. tests/help.gd looks at the presents
	var n_deco := 12
	for i in n_deco:
		check(Rect2(Vector2.ZERO, s.size).encloses(s.tray(i)), "thing %d is on the screen" % i)
		var from: Vector2 = s.tray(i).get_center()
		var to := Vector2(140 + (i % 6) * 150, 380)
		down(from)
		await process_frame
		for n in 6:
			move(from.lerp(to, (n + 1) / 6.0))
			await process_frame
		up(to)
		await frames(2)
		check(T.deco().size() == i + 1, "thing %d stands in town" % i)
	check(T.stars() == pot - n_deco * T.DECO_COST, "each costs a little")
	# Pick one up again and put it back in the box
	var last: Array = s.deco[-1]
	var at := Vector2((last[1] - s.cam) * s.k, (s.deco_y(s.deco.size() - 1) - 24) * s.k)
	var bin: Vector2 = s.tray(n_deco).get_center()
	down(at)
	await process_frame
	for n in 6:
		move(at.lerp(bin, (n + 1) / 6.0))
		await process_frame
	up(bin)
	await frames(2)
	check(T.deco().size() == n_deco - 1 and T.stars() == pot - (n_deco - 1) * T.DECO_COST, "and the stars come back, %d things" % T.deco().size())
	# Dropped on the tray from the tray: nothing happens
	down(s.tray(0).get_center())
	await process_frame
	up(s.tray(0).get_center())
	await frames(2)
	check(T.deco().size() == n_deco - 1, "a tap on the box puts nothing down")

func room_test() -> void:
	await town()
	await go_to(s.lots.find("house1"), 0)
	await frames(3)
	await tap(middle(s.door))
	await until("room")
	var r = app.screen
	await frames(5)
	clear_of(r, "the room")
	check(r.kids.size() == save.players().size(), "everybody is home")
	var all := Rect2(0, 0, r.wide(), r.tall())
	for q in [r.bed(), r.lamp(), r.pane(), r.telly(), r.fridge(), r.tub(), r.box()]: check(all.grow(20).encloses(q), "%s stands in the room" % q)
	r.kids[0].p.x = r.mid() - 60
	if r.kids.size() > 1: r.kids[1].p.x = r.mid() + 60
	var on := func(p: Vector2): return p * r.k
	await tap(on.call(r.fridge().get_center() - Vector2(0, 70)))
	check(r.open and r.things.size() == 1 and r.things[0].food, "the fridge opens and something falls out")
	for n in 12: await tap(on.call(r.box().get_center()))
	check(r.things.filter(func(q): return not q.food).size() <= 7, "never too many toys, %d" % r.things.size())
	var ch: int = r.show_n
	await tap(on.call(r.telly().position + Vector2(40, 60)))
	check(r.show_n == ch + 1, "the television goes on")
	await tap(on.call(r.lamp().position + Vector2(40, 40)))
	check(r.dim, "the light goes off")
	await tap(on.call(r.lamp().position + Vector2(40, 40)))
	await tap(on.call(r.pane().get_center()))
	check(r.sky == 1, "it rains outside")
	await tap(on.call(r.tub().get_center() + Vector2(0, 20)))
	check(r.soap.list.size() >= 5, "bubbles")
	for i in 8:
		await tap(on.call(r.bar(i).get_center()))
		check(r.bars.get(i, 0) > 0, "bar %d rings" % i)
	# Feed somebody
	await frames(200)
	var food: Dictionary = r.things.filter(func(q): return q.food)[0]
	r.things = [food]
	food.p = Vector2(r.mid() - 200, r.FLOOR + 24)
	food.v = Vector2.ZERO
	r.cat.x = 5000.0
	r.cat.to = 5000.0
	r.cat.idle = 999.0
	var from: Vector2 = on.call(food.p - Vector2(0, 30))
	var mouth: Vector2 = on.call(r.kids[0].p - Vector2(0, 90))
	down(from)
	await process_frame
	check(food.held, "food can be picked up")
	for n in 8:
		move(from.lerp(mouth, (n + 1) / 8.0))
		await process_frame
	up(mouth)
	await frames(2)
	check(r.things.is_empty() and r.kids[0].fun > 0, "and is eaten, %d left" % r.things.size())
	# Drop a child on the bed: bounce, bounce, nap. Two fingers can carry two children.
	var a: Vector2 = on.call(r.kids[0].p - Vector2(0, 60))
	var bed: Vector2 = on.call(Vector2(r.bed().get_center().x, 300))
	down(a, 0)
	await process_frame
	if r.kids.size() > 1:
		var b: Vector2 = on.call(r.kids[1].p - Vector2(0, 60))
		var tub: Vector2 = on.call(Vector2(r.tub().get_center().x, 330))
		down(b, 1)
		await process_frame
		check(r.kids[0].held and r.kids[1].held, "two at once")
		for n in 8:
			move(b.lerp(tub, (n + 1) / 8.0), 1)
			move(a.lerp(bed, (n + 1) / 8.0), 0)
			await process_frame
		up(tub, 1)
	else:
		for n in 8:
			move(a.lerp(bed, (n + 1) / 8.0), 0)
			await process_frame
	up(bed, 0)
	await hold(func(): return r.kids[0].sit == "bed", "a nap after a few jumps")
	if r.kids.size() > 1: await hold(func(): return r.kids[1].sit == "tub", "a bath")
	await tap(on.call(r.kids[0].p - Vector2(0, 40)))
	check(r.kids[0].sit == "", "waking up")
	var paint: int = T.get_("walls", {}).get(1, 0)
	await tap(middle(buttons(r).filter(func(q): return q.icon_name == "brush")[0]))
	check(T.get_("walls", {}).get(1, 0) != paint, "a new color on the wall")
	await tap(middle(buttons(r).filter(func(q): return q.icon_name == "home")[0]))
	await until("town")

## A thousand quick pokes at everything, with several fingers.
func wild(n: int, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	for i in n:
		if app.where == "loading":
			await process_frame
			continue
		if not app.where in ["town", "room"]:
			app.in_town = false
			app.open("menu")
			await frames(2)
			if r.randf() < 0.3 and T.done("house1"): app.visit(1)
			else: app.open("town")
			await frames(2)
		var z := root.get_visible_rect().size
		var f := r.randi() % 3
		var p := Vector2(r.randf() * z.x, r.randf() * z.y)
		down(p, f)
		for k in r.randi() % 6:
			p += Vector2(r.randf_range(-80, 80), r.randf_range(-80, 80))
			move(p, f)
			await process_frame
		if r.randf() < 0.9: up(p, f)
		await process_frame
	for f in 3: up(Vector2(5, 300), f)
	check(T.stars() >= 0 and T.lots().size() == T.LOTS, "the town is still sound")

func clear_of(n: Node, what: String) -> void:
	var list := buttons(n)
	var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for i in list.size():
		var a := Rect2(list[i].global_position, list[i].size)
		check(all.grow(2).encloses(a), "%s: button %s is off the screen" % [what, a])
		for j in i: check(not a.grow(-3).intersects(Rect2(list[j].global_position, list[j].size).grow(-3)), "%s: two buttons overlap at %s" % [what, a])

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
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
		if i:
			for id in save.players(): if id != 1: save.remove_player(id)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(T.FILE + ".bak"))
			T.forget()
			T.bank(-T.stars() + T.GIFT)
		await build_test()
		await toys_test()
		await pair_test()
		await doors_test()
		await garden_test()
		await room_test()
		print("%s done, %d checks" % [sizes[i], done])
	await wild(1500, 11)
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED" % bad)
	quit(bad)
