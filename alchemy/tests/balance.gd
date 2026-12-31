extends SceneTree
## How every night plays, for hands as slow as real ones. Prints a table: foes, most at once, hearts lost, nights lost, gold.
## child: a tap about every second, throws now and then, and buys little. grown: brews for tonight, and aims at crowds.
const Siege := preload("res://alchemy/engine/siege.gd")
const Setups := preload("res://alchemy/engine/potion_setups.gd")
const Ready := preload("res://alchemy/engine/readiness.gd")
const Prep := preload("res://alchemy/engine/preparation.gd")
var rng := RandomNumberGenerator.new()
var robots = preload("res://alchemy/tests/robots.gd")
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var runs := int(a[0]) if a.size() else 12
	for q in [["child", true], ["grown", true], ["child", false], ["grown", false]]:
		var rows := []
		for d in 10: rows.append({n = 0, lost = 0, foes = 0.0, most = 0.0, hurt = 0.0, gold = 0.0, left = 0.0, long = 0.0})
		var clean := 0
		var tries := 0
		for i in runs:
			rng.seed = 100 + i * 17
			var s := Siege.new(500 + i * 31)
			s.gentle = q[1]
			s.choose_route(Siege.Campaign.PLAYABLE[(i * 5) % 32])
			var fell := 0
			while s.day <= 9:
				night(s, q[0])
				var back: Dictionary = {hp = s.hp, stock = s.stock.duplicate(), gold = s.gold, mana = s.mana, dep = s.deployments_left}
				var hp0: float = s.hp
				var r = siege(s, q[0])
				var w: Dictionary = rows[s.day]
				w.n += 1
				w.foes += s.schedule.size()
				w.most += r.most
				w.hurt += hp0 - s.hp
				w.gold += s.gold - back.gold
				w.left += s.stock.values().reduce(func(x, y): return x + y, 0)
				w.long += r.real
				if not w.has("by"): w.by = {}
				for k in s.stats.tower_damage: w.by[k] = w.by.get(k, 0) + s.stats.tower_damage[k]
				if s.phase == "defeat":
					w.lost += 1
					fell += 1
					# The night again, the way the game gives it back
					if fell > 12: break
					var keep_day: int = s.day
					var again := s
					again.phase = "planning"; again.hp = maxf(60, back.hp); again.stock = back.stock; again.gold = back.gold; again.mana = back.mana; again.deployments_left = back.dep
					again.clock = 0.0; again.held = 0.0; again.held_all = 0.0; again.next_spawn = 0; again.actions = 0
					again.turret = {"pad": -1, "cooldown": 0.0, "load": "", "shots": 0, "target": -1, "life": 0.0, "duration": 10.0}
					again.stats = {"kills": 0, "reactions": 0, "throws": 0, "basic_casts": 0, "misses": 0, "damage": {}, "tower_damage": {}}
					again.spell_cooldowns.clear(); again.buffs.clear(); again.cast_cooldown = 0.0
					again.day = keep_day; again._build_schedule()
					continue
				if s.day == 9: break
				if not s.anchor_choices().is_empty(): s.claim_anchor(s.anchor_choices()[0].id)
				s.next_night()
			tries += fell
			clean += int(fell == 0)
		print("== %s, %s nights. Without losing one: %d of %d. Nights lost in all: %d" % [q[0], "easy" if q[1] else "full", clean, runs, tries])
		for d in range(1, 10):
			var w: Dictionary = rows[d]
			if w.n: print("  night %d: %3d foes, %2d at once, %3.0f s, -%2.0f hearts, lost %3.0f%%, +%3.0f gold, %2.0f bottles left" % [d, w.foes / w.n, w.most / w.n, w.long / w.n, w.hurt / w.n, 100.0 * w.lost / w.n, w.gold / w.n, w.left / w.n], w.by.keys().filter(func(k): return w.by[k] / w.n > 1.5).map(func(k): return "%s %d" % [k, w.by[k] / w.n]))
	quit()
func night(s, who: String) -> void:
	var r = robots.new()
	r.rng = rng
	r.night(s, who)
	r.free()
func siege(s, who: String) -> Dictionary:
	s.start()
	s.set_pace()
	var think := 1.2 if who == "child" else 0.8
	var bulb := 0.0
	var most := 0
	var real := 0.0
	while s.phase == "siege":
		s.tick(1.0 / 60)
		real += 1.0 / 60
		s.events.clear()
		think -= 1.0 / 60
		bulb -= 1.0 / 60
		most = maxi(most, s.enemies.size())
		if think > 0: continue
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 925)
		if foes.is_empty(): continue
		foes.sort_custom(func(a, b): return a.x < b.x)
		var off := Vector2(rng.randfn(0, 26 if who == "child" else 13), rng.randfn(0, 16 if who == "child" else 8))
		think = rng.randf_range(0.6, 1.2) if who == "child" else rng.randf_range(0.38, 0.62)
		if s.deployments_left > 0 and s.turret.life <= 0 and s.clock > (rng.randf() * 60 if who == "child" else 12.0):
			s.place_turret(rng.randi() % 3 if who == "child" else 1)
			continue
		if bulb <= 0 and foes.size() > 2 and rng.randf() < (0.2 if who == "child" else 0.4):
			var q: Dictionary = Setups.choose(s)
			if not q.is_empty() and q.kind != "Spell":
				s.cast(q.kind, q.point)
				bulb = 2.5
				think += 0.5
				continue
		if foes.size() >= 3 and rng.randf() < (0.15 if who == "child" else 0.35):
			var l: Array = s.stock.keys().filter(func(k): return s.stock[k] > 0)
			if l.size():
				var best: Dictionary = foes[0]
				var n := 0
				for a in foes:
					var c: int = foes.filter(func(b): return absf(b.x - a.x) < 80).size()
					if c > n:
						n = c
						best = a
				s.cast(l[rng.randi() % l.size()], clip(Vector2(best.x - 14, best.y - 14) + off))
				think += 0.9 if who == "child" else 0.5   # finding the bottle takes a moment
				continue
		s.cast("Spell", clip(Vector2(foes[0].x, foes[0].y - 17) + off))
	return {most = most, real = real}
func clip(p: Vector2) -> Vector2: return Vector2(clampf(p.x, 222, 931), clampf(p.y, 308, 460))
