extends "res://tests/fingers.gd"
## Moon Bounce: a robot child climbs it many times. The way up never has a gap that is too big, a fall is always caught, every helper works, and stars are only ever added.
func run() -> void:
	save = root.get_node("Save")
	root.size = Vector2i(1080, 2400)
	save.enlist(1, 1, "Liam")
	for q in save.FAM: save.give_sticker(q)
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	await frames(5)
	for z in [Vector2i(1080, 2400), Vector2i(1536, 2048), Vector2i(1080, 1920)]:
		root.size = z
		for skill in [1.0, 0.45]: await trip(skill)
	heights()
	await no_more_bubbles()
	await helpers()
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))

## The heights are real ones, they only ever go up, and everything that is said about them exists.
func heights() -> void:
	var b = load("res://scripts/Bounce.gd").new()
	var last := -1.0
	for i in 1600:
		var ft: float = b.real(i * 20.0)
		check(ft > last, "higher is higher at %d" % i)
		last = ft
	for k in b.STOPS.size():
		check(absf(b.real(k * b.LEG) - b.STOPS[k]) < 1, "stop %d is at its height" % k)
		if k > 0: check(ResourceLoader.exists("res://voice/%s.mp3" % ("mb_stop%d" % k if k < b.MOON else "mb_moon")), "stop %d has words" % k)
	var said := {0: "0 feet", 1: "1,000 feet", 2: "1 mile", 3: "7 miles", 4: "31 miles", 5: "62 miles", 6: "250 miles", 7: "239,000 miles"}
	for k in said: check(b.say_height(b.STOPS[k], true) == said[k], "says %s, not %s" % [said[k], b.say_height(b.STOPS[k], true)])
	for q in b.SIGHTS:
		var y: float = b.place(q[0], q[1])
		check(int(y / b.LEG) == q[0] and absf(b.real(y) - q[1]) < q[1] * 0.001, q[4] + " is where it belongs")
		check(ResourceLoader.exists("res://voice/%s.mp3" % q[5]), q[4] + " has words")
	b.free()

func aim(b) -> float:
	# The next thing to land on that can be reached from here
	var reach: float = b.jump_height() * (1.6 if b.on.has("shoes") else 0.95)
	var pick := {}
	for s in b.spots:
		if s.gone > 0 or s.kind == "soap": continue
		if b.vel.y > 0:
			var peak: float = b.pos.y + b.vel.y * b.vel.y / 3000.0
			if s.y < peak - 12 and (pick.is_empty() or s.y > pick.y): pick = s
		elif s.y < b.pos.y - 4 and (pick.is_empty() or s.y > pick.y): pick = s
	return b.spot_x(pick) if not pick.is_empty() and pick.kind != "rest" else b.size.x / 2

func trip(skill: float) -> void:
	app.open("bounce")
	await frames(6)
	var b = app.screen
	check(app.where == "bounce" and b.state == "ready", "it opens")
	check(b.size.y > b.size.x, "and it stands upright, %s" % b.size)
	b.rng.seed = 7 + done
	b.start(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stars: int = save.wallet()
	var off := 0.0
	var tick := 0
	var highest := -INF
	var saved := 0
	while b.state != "moon" and tick < 60 * 60 * 12:
		tick += 1
		if tick % 40 == 0: off = rng.randf_range(-190, 190) if rng.randf() > skill else 0.0
		b.steer = clampf(aim(b) + off, 0, b.size.x)
		await process_frame
		if b.state == "save": saved += 1
		if not is_instance_valid(b) or b.state == "over": break
		if tick % 30 == 0:
			check(b.pos.is_finite() and b.pos.x >= 30 and b.pos.x <= b.size.x - 30, "stays on the screen %s" % b.pos)
			check(b.cam >= highest, "the view never goes back down")
			highest = b.cam
			check(b.spots.size() < 90 and b.bits.size() < 400, "nothing piles up, %d" % b.spots.size())
			# The chain: from every place the next one is within a jump
			var chain: Array = b.spots.filter(func(s): return s.kind != "soap" and s.y > b.cam - 60)
			for i in range(1, chain.size()): check(chain[i].y - chain[i - 1].y < b.jump_height() * 0.8, "a gap of %d" % (chain[i].y - chain[i - 1].y))
	check(b.state == "moon", "skill %.2f gets to the moon, now %s at %.1f" % [skill, b.state, b.high / b.LEG])
	print("skill %.2f: moon after %d seconds, %d falls, %d stars" % [skill, tick / 60, b.falls, b.got])
	check(save.wallet() > stars and b.farthest() >= b.MOON and b.best() >= b.MOON, "stars, the stop and the best are kept")
	# And past the Moon
	b.go_on()
	for i in 1500:
		b.steer = aim(b)
		await process_frame
	check(b.high > (b.MOON + 0.15) * b.LEG and b.state in ["play", "save"], "the way goes on past the Moon, %.2f" % (b.high / b.LEG))
	app.open("menu")
	await frames(4)
	check(app.where == "hub" and app.screen.size.x > app.screen.size.y or root.size.x < root.size.y, "home again")

func no_more_bubbles() -> void:
	# With a clock there are three bubbles, and then the trip is over, but nothing is lost
	while save.pace() == "wait": save.next_pace()
	app.open("bounce")
	await frames(5)
	var b = app.screen
	b.start(2)
	check(absf(b.real(b.pos.y) - 5280.0) < 1 and b.say_height(b.real(b.pos.y), true) == "1 mile", "starts at the rest stop")
	var before: int = save.wallet()
	var ends := 0
	for i in 4000:
		b.steer = b.size.x if i % 200 < 100 else 0.0
		if b.state == "play": b.pos.y = minf(b.pos.y, b.cam + 300)
		# Nothing to land on
		if b.state == "play": for s in b.spots: if s.y < b.cam + 330: s.gone = 0.5
		await process_frame
		if b.state == "over":
			ends += 1
			break
	check(ends == 1 and b.falls >= 4 and b.falls <= 6, "three bubbles, and any found on the way, then it is over: %s after %d falls" % [b.state, b.falls])
	check(save.wallet() >= before, "stars stay")
	await frames(5)
	await tap(middle(buttons(b).filter(func(q): return q.label == "Bounce again!")[0]))
	await frames(5)
	check(b.state == "play" and b.bubbles == 3 and b.high >= 2 * b.LEG, "again, from the last stop: %s %.2f" % [b.state, b.high / b.LEG])
	while save.pace() != "wait": save.next_pace()

func helpers() -> void:
	app.open("bounce")
	await frames(5)
	var b = app.screen
	for k in b.HELP:
		b.start(1)
		await frames(20)
		var y: float = b.pos.y
		b.take(k)
		check(b.on.has(k) and ResourceLoader.exists("res://voice/mb_%s.mp3" % k), k + " starts and has a voice")
		match k:
			"rocket":
				await frames(120)
				check(b.pos.y > y + 1300, "the rocket goes up, %d" % (b.pos.y - y))
			"bubble":
				b.pos.y = b.cam - 200
				for i in 60:
					await process_frame
					if b.state == "save": break
				check(b.state == "save" and not b.on.has("bubble"), "the bubble catches")
			"blocks":
				await frames(60)
				check(b.wide > 1.5, "everything is wider")
			"shoes":
				var top := 0.0
				b.spots.append(b.rest(1))
				for i in 200:
					b.steer = aim(b)
					await process_frame
					top = maxf(top, b.vel.y)
				check(top > 1000, "higher jumps, %d" % top)
			"hat":
				var fast := 0.0
				for i in 120:
					await process_frame
					fast = minf(fast, b.vel.y)
				check(fast >= -260, "slow falls, %d" % fast)
			"jack":
				b.stars.append({p = b.middle() + Vector2(0, 380), t = 0.0})
				var had: int = b.got
				await frames(90)
				check(b.got > had, "Jack brings the star")
	app.open("menu")
	await until("hub")
