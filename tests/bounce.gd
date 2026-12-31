extends "res://tests/fingers.gd"
## Moon Bounce: a robot child climbs it many times. The way up never has a gap that is too big, a fall is always caught, every helper works, and stars are only ever added.
func run() -> void:
	save = root.get_node("Save")
	root.size = Vector2i(1080, 2400)
	save.enlist(1, 1, "Liam")
	for q in save.FAM: save.give_sticker(q)
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	await frames(5)
	for z in [Vector2i(1080, 2400), Vector2i(1536, 2048), Vector2i(1080, 1920)]:
		root.size = z
		for skill in [1.0, 0.45]: await trip(skill)
	heights()
	await records()
	await hard_mode()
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
	# The record is the fewest jumps from the Earth, and it only ever gets better
	var had: int = b.fewest()
	check(b.jumps > 40 and had > 0 and had <= b.jumps, "%d jumps, and the record is %d" % [b.jumps, had])
	check(b.record == (had == b.jumps), "a new record is said to be one")
	# And past the Moon
	b.go_on()
	for i in 1500:
		b.steer = aim(b)
		await process_frame
	check(b.high > (b.MOON + 0.15) * b.LEG and b.state in ["play", "save"], "the way goes on past the Moon, %.2f" % (b.high / b.LEG))
	app.open("menu")
	await frames(4)
	check(app.where == "hub" and app.screen.size.x > app.screen.size.y or root.size.x < root.size.y, "home again")

## Arrives at the Moon without the long way up, after so many jumps.
func land_there(at: int, n: int) -> Node:
	app.open("bounce")
	await frames(5)
	var b = app.screen
	b.start(at)
	b.jumps = n
	b.stop = b.MOON - 1
	b.arrive(b.MOON)
	await frames(6)
	return b
func records() -> void:
	save.cfg.set_value("bounce", "jumps", 0)
	var b = await land_there(0, 150)
	check(b.fewest() == 150 and b.record, "the first trip is a record")
	b = await land_there(0, 180)
	check(b.fewest() == 150 and not b.record, "more jumps do not count")
	b = await land_there(0, 150)
	check(b.fewest() == 150 and not b.record, "the same is not better")
	b = await land_there(5, 20)
	check(b.fewest() == 150 and not b.record, "only from the Earth")
	b = await land_there(0, 120)
	check(b.fewest() == 120 and b.record, "fewer jumps win")
	for q in ["mb_took", "mb_jumps", "mb_record", "mb_hi_pc"]: check(ResourceLoader.exists("res://voice/%s.mp3" % q), "words: " + q)
	await tap(middle(buttons(b).filter(func(q): return q.label == "Beat my record!")[0]))
	await frames(4)
	check(b.state == "play" and b.jumps <= 1 and b.from_stop == 0, "again from the Earth, and counting from zero")
	# Out of bubbles on the way: it goes on from the rest stop with the same count
	b.jumps = 70
	b.stop = 3
	b.state = "over"
	b.again()
	check(b.jumps == 70 and b.from_stop == 0 and b.stop == 3, "the counting goes on after the last bubble")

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

## Hard mode: three hearts, a monster from below takes one, on top it still bounces. Snowballs knock monsters off.
func hard_mode() -> void:
	app.open("bounce")
	await frames(5)
	var b = app.screen
	await tap(middle(buttons(b).filter(func(q): return q.get_meta("read", "") == "Hard mode")[0]))
	await frames(3)
	check(b.hard and b.state == "play" and b.bubbles == 3, "hard mode has three hearts")
	check(not b.endless(), "also when the clock is off")
	var q0: float = b.quick()
	b.high = 6 * b.LEG
	check(b.quick() > q0 + 0.2, "it gets faster, %.2f to %.2f" % [q0, b.quick()])
	b.hard = false
	check(b.quick() > 1.15 and b.quick() < 1.4, "the easy one too, a little less: %.2f" % b.quick())
	for from_top in [false, true]:
		b.start(2, true)
		await frames(3)
		b.foes.clear()
		b.foes.append({p = Vector2(b.size.x / 2, b.pos.y + 400), b = load("res://scripts/Beast.gd").make("town"), ph = 0.0, hit = 0.0})
		var f: Dictionary = b.foes[0]
		var at: Vector2 = b.foe_at(f)
		b.pos = at + Vector2(0, 90 if from_top else -20)
		b.vel = Vector2(0, -300 if from_top else 300)
		b.touch_things(0.01)
		check(b.bubbles == (3 if from_top else 2), "from the %s: %d hearts" % ["top" if from_top else "bottom", b.bubbles])
		if from_top: check(b.vel.y > 800, "and up it goes")
		else:
			f.hit = 0.0
			b.touch_things(0.01)
			check(b.bubbles == 2, "not twice in a row")
	b.start(2, true)
	for i in 3:
		b.state = "play"
		b.on.clear()
		b.safe = 0
		b.fall()
	check(b.state == "over" and b.falls == 3, "three falls and it is over, " + b.state)
	await frames(4)
	await tap(middle(buttons(b).filter(func(q): return q.label == "Try again!")[0]))
	await frames(3)
	check(b.hard and b.stop == 0 and b.bubbles == 3, "again from the Earth")
	var easy_one: int = b.fewest(false)
	b.jumps = 99
	b.stop = b.MOON - 1
	b.arrive(b.MOON)
	check(b.fewest(true) == 99 and b.fewest(false) == easy_one, "hard mode has its own record")
	# Snowballs
	b.start(3, false)
	await frames(3)
	check(not b.throw_at(b.middle(), 2000), "no snowballs yet")
	for kind in ["snow", "poison"]:
		b.start(3, true)
		await frames(3)
		b.take(kind)
		b.foes.clear()
		b.foes.append({p = Vector2(b.size.x / 2, b.pos.y + 300), b = load("res://scripts/Beast.gd").make("snow"), ph = 0.0, hit = 0.0})
		var f: Dictionary = b.foes[0]
		var n: float = b.on[kind]
		var stars: int = b.got
		check(b.armed() == kind and not b.throw_at(b.foe_mid(f) + Vector2(300, 0)), "a tap next to it does not throw")
		await tap(b.get_global_transform_with_canvas() * b.at(b.foe_mid(f)))
		check(b.on[kind] == n - 1, "a tap on a monster throws " + kind)
		b.pos.x = 60
		await frames(40)
		check(b.got > stars, kind + " hits")
		if kind == "poison": check(not b.foes.any(func(q): return is_same(q, f)) or f.down > 0, "the monster is gone")
		else:
			check(f.has("ice"), "the monster is frozen")
			var where: Vector2 = b.foe_at(f)
			await frames(20)
			check(b.foe_at(f) == where, "and stays where it is")
			var hearts: int = b.bubbles
			b.pos = where - Vector2(0, 20)
			b.vel = Vector2(0, 300)
			b.touch_things(0.01)
			check(b.bubbles == hearts and b.vel.y == 300, "from below it does nothing")
			b.pos = where + Vector2(0, 100)
			b.vel = Vector2(0, -300)
			b.touch_things(0.01)
			check(b.vel.y > b.JUMP * 1.4, "and on top the ice throws higher than ever")
	for q in ["mb_hard", "mb_snow_pc", "mb_poison", "mb_poison_pc"]: check(ResourceLoader.exists("res://voice/%s.mp3" % q), "words: " + q)
