extends SceneTree
## The night is never in a hurry: waves wait, foes slow down while a bottle is aimed, no rush means no rush, and a lost night comes back.
const Siege := preload("res://alchemy/engine/siege.gd")
var bad := 0
var done := 0
func _initialize() -> void: go()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("FAIL: ", what)
func wait(n: int) -> void: for i in n: await process_frame
func go() -> void:
	# The crowd grows a little every night, and never doubles from one to the next
	var last := 0
	for day in range(1, 10):
		var n: int = Siege.crowd(day, 0) + Siege.crowd(day, 1) + Siege.crowd(day, 2)
		check(n > last and n <= 45 and (last == 0 or n - last <= 4), "night %d has %d foes after %d" % [day, n, last])
		check(Siege.crowd(day, 0) < Siege.crowd(day, 1) and Siege.crowd(day, 1) < Siege.crowd(day, 2), "waves grow on night %d" % day)
		last = n
	# The next wave waits for this one, but not for ever
	var s := Siege.new(5)
	s.gentle = true
	s.set_pace()
	s.start()
	s.schedule.clear()
	s.spawn("bruiser", 900).base_speed = 0.0
	s.clock = 9.99
	for i in 60: s.tick(1.0 / 60)
	check(s.clock < 10 and s.held > 0.9 and s.wave() == 1, "wave two waits, %.2f %.2f" % [s.clock, s.held])
	s.enemies.clear()
	s.tick(1.0 / 60)
	check(s.clock >= 10 and s.held == 0 and s.events.any(func(e): return e.type == "wave" and e.n == 2), "and comes when the road is clear")
	s.spawn("bruiser", 900).base_speed = 0.0
	s.clock = 19.99
	for i in 60 * 20: s.tick(1.0 / 60)
	check(s.clock > 20, "it does not wait for ever")
	# In the game itself
	var m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	m.set_up.tale = true
	m.set_up.norush = true
	m.set_up.met = m.words.foes.keys()
	m.set_up.easy = true
	m.sim.gentle = true
	m.sim.stock.Fire = 5
	m.go("field")
	await wait(400)
	var f = m.page
	s = m.sim
	check(s.pace == 0 and s.enemies.any(func(e): return e.x < 915), "no rush: foes stand still")
	var at: Array = s.enemies.map(func(e): return e.x)
	var clock: float = s.clock
	await wait(600)
	check(s.enemies.map(func(e): return e.x) == at and s.clock == clock and s.hp == 100, "for as long as it takes")
	f.use("Spell", Vector2(600, 430))
	await wait(30)
	check(s.clock > clock, "and walk when the wand is used")
	f.wait_for_me = false
	await wait(5)
	var quick: float = s.pace
	f.chosen = "Fire"
	await wait(5)
	check(s.pace < quick * 0.4 and s.pace > 0, "slow while a bottle is aimed, %.2f and %.2f" % [s.pace, quick])
	f.chosen = "Spell"
	# Somebody new stops everything
	m.set_up.met = []
	for i in 900: if f.card == null: await wait(1)
	check(f.card != null and f.stranger != "", "a new foe has a card")
	clock = s.clock
	await wait(120)
	check(s.clock == clock, "and the night waits for it")
	f.meet_over(true)
	await wait(2)
	check(f.card == null and f.stranger == "" and m.set_up.met.size() >= 1, "it closes, and comes once")
	m.set_up.met = m.words.foes.keys()
	# A lost night
	s.hp = 1
	s.phase = "defeat"
	m.keep()
	var again = m.Keep.read_run()
	check(again != null and again.phase == "planning" and again.day == s.day, "closing the game keeps the night")
	m.go("dawn")
	await wait(5)
	m.try_again()
	check(m.sim.phase == "planning" and m.sim.day == 1 and m.sim.hp >= 70 and m.sim.stock.Fire == 6 and m.sim.clock == 0, "the same night, with one more bottle, %s" % [m.sim.stock])
	m.new_run()
	check(m.sim.day == 1 and m.sim.stock.Fire == 3, "or all of it from the start")
	# On full nights a lost tower ends the run, and only the book stays
	m.set_up.norush = false
	m.set_up.easy = false
	m.new_run()
	m.sim.day = 5
	m.sim.known_recipes.Steam = true
	m.go("field")
	await wait(5)
	m.sim.hp = 0
	m.sim.phase = "defeat"
	m.keep()
	check(m.Keep.read_run() == null, "a lost full run is gone")
	m.go("dawn")
	await wait(3)
	m.page.get_children().filter(func(q): return q.get("words") == "New run")[0].pressed.emit()
	await wait(3)
	check(m.where == "night" and m.sim.day == 1 and m.sim.known_recipes.has("Steam") and not m.sim.gentle, "a new run knows the old recipes")
	for q in ["brew", "gather", "mix", "read", "turret", "shop"]: check(m.page.locked(q) == 0 and (m.page.open(q) == null), q + " is open on night 1")
	# The three kinds of night
	m.go("title")
	await wait(3)
	var seen := []
	for i in 3:
		var b: Button = m.page.get_children().filter(func(q): return q.get_meta("id", "") == "kind" and not q.is_queued_for_deletion())[0]
		b.pressed.emit()
		await wait(3)
		seen.append([m.on("norush", false), m.on("easy"), m.sim.gentle])
	check([true, true, true] in seen and [false, true, true] in seen and [false, false, false] in seen, "no rush, easy and full, %s" % [seen])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
