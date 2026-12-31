extends "res://tests/fingers.gd"
## The arcade and Munch Maze: every maze is whole, all the powers work, a robot child gets through, and home leads back to the arcade.
func bot(m) -> void:
	# Looks one crossing ahead, goes to the nearest cookie, and does not run into a monster it can see
	var here: Vector2i = m.wrap_x(m.me.at + m.me.dir)
	var map: PackedInt32Array = m.steps_from(here)
	var goal = null
	var far := 999
	for c in m.dots: if c != here and map[m.idx(c)] < far:
		far = map[m.idx(c)]
		goal = c
	if goal == null: return
	var from: PackedInt32Array = m.steps_from(goal)
	var best := 9999.0
	for d in m.DIRS: if m.can_go(here + d):
		var n: Vector2i = m.wrap_x(here + d)
		var cost: float = from[m.idx(n)]
		if not m.on.has("star") and not m.on.has("snow"): for f in m.foes: if not f.gone and not f.sent:
			var near: float = Vector2(f.at).distance_to(n)
			if near < 3.2: cost += 40 * (3.4 - near)
		if cost < best:
			best = cost
			m.want = d

func run() -> void:
	save = root.get_node("Save")
	root.size = Vector2i(2400, 1080)
	save.enlist(1, -1, "Liam")
	save.cfg.set_value("first", "on", false)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	for z in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = z
		await frames(6)
		app.open("arcade")
		await frames(8)
		var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var l := buttons(app.screen)
		check(l.size() == 9, "seven cabinets, home and the reader: %d" % l.size())
		for i in l.size():
			check(view.grow(3).encloses(l[i].get_global_rect()), "on the screen: %s" % l[i].get_global_rect())
			for j in i: check(not l[i].get_global_rect().grow(-5).intersects(l[j].get_global_rect().grow(-5)), "nothing overlaps")
		await tap(middle(l.filter(func(b): return b.get_meta("read", "") == "Munch Maze")[0]))
		await frames(8)
		check(app.where == "maze" and app.screen.state == "ready", "the maze opens")
		for b in buttons(app.screen): check(view.grow(3).encloses(b.get_global_rect()), "maze buttons fit")
		await tap(middle(buttons(app.screen).filter(func(b): return b.label == "Munch!")[0]))
		await frames(4)
		var m = app.screen
		check(m.state == "play" and not m.hard and m.foes.size() == 2, "it starts with two monsters")
		check(view.encloses(Rect2(m.o, Vector2(m.W, m.H) * m.k)), "the whole maze is on the screen")
		app.open("menu")
		await frames(6)
		check(app.where == "arcade", "home goes back to the arcade, " + app.where)
		app.open("menu")
		await until("hub")
		check(not app.in_arcade, "and then to the home screen")
	mazes()
	await play_through()
	await powers()
	await hearts()
	await slide()
	await others()
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))

func mazes() -> void:
	var m = load("res://scripts/Maze.gd").new()
	m.main = app
	for n in 300:
		m.rng.seed = n
		m.level = 1 + n % 12
		m.foes.clear()
		m.new_maze()
		var cells := 0
		for y in m.H: for x in m.W:
			var c := Vector2i(x, y)
			if not m.open[m.idx(c)]: continue
			cells += 1
			check(m.dist[m.idx(c)] < 999, "maze %d: everything can be reached, %s" % [n, c])
			check(m.open[m.idx(Vector2i(m.W - 1 - x, y))] == 1, "maze %d is a mirror" % n)
			var doors: int = m.DIRS.filter(func(d): return m.can_go(c + d)).size()
			check(doors >= 2, "maze %d: no dead end at %s" % [n, c])
			if y == 0 or y == m.H - 1: check(false, "maze %d is open at the edge" % n)
		check(cells > 90 and m.dots.size() == cells - 6, "maze %d: %d places and %d cookies" % [n, cells, m.dots.size()])
		check(m.foes.size() == mini(5, 2 + (m.level - 1) / 2), "level %d has %d monsters" % [m.level, m.foes.size()])
		for f in m.foes: check(m.can_go(f.at) and m.dist[m.idx(f.at)] > 3, "maze %d: a monster stands well at %s" % [n, f.at])
	m.free()

func play_through() -> void:
	app.arcade_game("maze")
	await frames(6)
	var m = app.screen
	m.rng.seed = 3
	m.start(false)
	for lv in 4:
		var tick := 0
		var caught := 0
		while m.state != "win" and tick < 60 * 400:
			tick += 1
			bot(m)
			var was: String = m.state
			await process_frame
			if was == "play" and m.state == "caught": caught += 1
			if tick % 30 == 0:
				check(m.can_go(m.me.at) and m.me.f >= 0 and m.me.f <= 1, "stays on the way")
				for f in m.foes: check(m.can_go(f.at) and f.f < 1.3, "monsters too")
				check(m.bits.size() < 400 and m.gifts.size() <= 4, "nothing piles up")
		check(m.state == "win", "maze %d is done after %d seconds, caught %d times" % [m.level, tick / 60, caught])
		print("maze %d: %d seconds, caught %d times, %d points" % [m.level, tick / 60, caught, m.score])
		await frames(4)
		await tap(middle(buttons(m).filter(func(b): return b.label == "Next maze!")[0]))
		await frames(3)
		check(m.state == "play" and m.dots.size() > 80, "the next one is full again")
	check(m.best(false) > 4000 and m.level == 5, "the best score is kept, %d" % m.best(false))

func still(m) -> void:
	# Everybody stands where they are told
	m.start(false)
	m.next_gift = 999
	for f in m.foes: f.rest = 999.0

func powers() -> void:
	var m = app.screen
	for kind in m.POWERS:
		still(m)
		check(ResourceLoader.exists("res://voice/mz_%s.mp3" % kind), "a voice for " + kind)
		var f: Dictionary = m.foes[0]
		m.gifts = {m.me.at: kind}
		m.take(m.me.at)
		check(m.gifts.is_empty(), "it is taken")
		match kind:
			"star":
				f.at = m.me.at
				var s: int = m.score
				m.meet(f)
				check(f.sent and m.state == "play" and m.score == s + 200, "a star sends monsters home, for points")
				m.meet(m.foes[1])
				check(m.score == s + 600, "and more for the second")
				f.rest = 0
				f.at = Vector2i(1, 1)
				for i in 600:
					await process_frame
					if not f.sent: break
				check(not f.sent and f.at == m.HOME, "it finds the way home")
			"snow":
				check(m.foes.all(func(q): return q.ice > 5), "all are frozen")
				f.at = m.me.at
				await frames(20)
				check(m.state == "play", "and they do nothing")
				await frames(400)
				check(f.ice == 0, "until it melts")
			"shoes":
				var fast: float = m.fast_me()
				m.on.erase("shoes")
				check(fast > m.fast_me() * 1.4, "faster")
			"jack":
				var n: int = m.dots.size()
				await frames(5)
				check(m.dots.size() < n - 2, "Jack brings cookies, %d" % (n - m.dots.size()))
			"bubble":
				m.meet(f)
				check(m.state == "play" and not m.on.has("bubble") and f.sent, "it keeps safe one time")
			"poison":
				await frames(80)
				check(m.foes.filter(func(q): return q.gone).size() == 1, "one monster is gone")
				m.put_all()
				check(m.foes.filter(func(q): return not q.gone).size() == 1, "and stays away in this maze")

func hearts() -> void:
	var m = app.screen
	# Easy: caught, and nothing is lost
	still(m)
	m.eat(m.dots.keys()[0])
	var n: int = m.dots.size()
	for i in 5:
		m.meet(m.foes[0])
		check(m.state == "caught", "caught")
		await frames(100)
		check(m.state == "play" and m.dots.size() == n and m.me.at == m.START, "again from the bottom, with everything")
	# Hard: three hearts
	m.start(true)
	check(m.hard and m.foes.size() == 3, "hard has one monster more")
	for i in 3:
		m.foes[0].ice = 0.0
		m.on.clear()
		m.meet(m.foes[0])
		check(m.hearts == 2 - i, "%d hearts" % m.hearts)
		await frames(100)
	check(m.state == "over", "and it is over, " + m.state)
	await tap(middle(buttons(m).filter(func(b): return b.label == "Try again!")[0]))
	await frames(4)
	check(m.state == "play" and m.hard and m.hearts == 3 and m.score < 60, "from the beginning")

func slide() -> void:
	var m = app.screen
	still(m)
	var p: Vector2 = m.get_global_transform_with_canvas() * m.spot(m.me)
	m.turn(Vector2(-10, 2))
	check(m.want == Vector2i.LEFT, "a slide to the left")
	m.turn(Vector2(3, -40))
	check(m.want == Vector2i.UP, "a slide up")
	await frames(3)
	await tap(p + Vector2(300, 20))
	check(m.want == Vector2i.RIGHT, "a tap on the right side runs there, %s" % m.want)
	# Through the tunnel and out on the other side
	still(m)
	m.me.at = Vector2i(1, 5)
	m.want = Vector2i.LEFT
	for i in 60:
		await process_frame
		if m.me.at.x > 15: break
	check(m.me.at.x > 15, "through the tunnel, now at %s" % m.me.at)

func others() -> void:
	for q in [["bounce", "bounce"], ["snow", "snow"], ["blocky", "blocky"], ["big", "numbers"]]:
		app.open("arcade")
		await frames(4)
		app.arcade_game(q[0])
		await until(q[1])
		await frames(10)
		check(app.where == q[1], q[0] + " opens")
		if q[0] == "blocky": check(app.screen.view == "home", "with all its games, " + app.screen.view)
		if q[0] == "big": check(app.screen.where == "mega", "Big Number")
		if q[0] == "blocky": app.screen._run_action("leave", null)
		elif q[0] == "big": app.screen.open("menu")
		elif q[0] == "snow": app.screen.leave()
		else: app.open("menu")
		await frames(10)
		check(app.where == "arcade", "home from %s is the arcade, %s" % [q[0], app.where])
	# The best of the family
	var ar = load("res://scripts/Arcade.gd")
	var id: int = save.add_player(-2, "Ezra")
	var mine: int = save.cfg.get_value("maze", "best", 0)
	save.switch_to(id)
	save.cfg.set_value("maze", "best", mine + 1000)
	save.cfg.set_value("bounce", "jumps", 300)
	save.write()
	save.switch_to(1)
	save.cfg.set_value("bounce", "jumps", 250)
	save.write()
	check(ar.top("maze").id == id, "Ezra has more points")
	check(ar.top("bounce").id == 1 and ar.top("bounce").s == "250 jumps", "Liam has fewer jumps")
	for q in ["ar_hi", "fam_arcade", "to_arcade", "mz_hi", "mz_hi_pc", "mz_oops", "mz_win", "mz_over", "mz_best"]: check(ResourceLoader.exists("res://voice/%s.mp3" % q), "words: " + q)
