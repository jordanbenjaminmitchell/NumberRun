extends SceneTree
## Robot players run whole campaigns on the engine, with hands about as good as a person's.
## child: picks anything at night, taps near the first foe, throws now and then. grown: brews what helps tonight and aims at crowds.
const Keep := preload("res://alchemy/scripts/keep.gd")
const Siege := preload("res://alchemy/engine/siege.gd")
const Setups := preload("res://alchemy/engine/potion_setups.gd")
const Ready := preload("res://alchemy/engine/readiness.gd")
const Prep := preload("res://alchemy/engine/preparation.gd")
var rng := RandomNumberGenerator.new()
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var runs := int(a[0]) if a.size() else 6
	for q in [["child", true], ["grown", true], ["child", false], ["grown", false]]:
		var ends := []
		var hearts := []
		var wins := 0
		for i in runs:
			rng.seed = 100 + i * 17
			var route: String = Siege.Campaign.PLAYABLE[(i * 5) % 32]
			var s := Siege.new(500 + i * 31)
			s.gentle = q[1]
			s.choose_route(route)
			while true:
				night(s, q[0])
				siege(s, q[0])
				if s.phase == "defeat": break
				hearts.append(s.hp)
				if not s.pending_binding.is_empty(): break
				if not s.anchor_choices().is_empty(): s.claim_anchor(s.anchor_choices()[0].id)
				s.next_night()
			ends.append(s.day if s.phase == "defeat" else 10)
			wins += int(s.phase == "victory")
		print("%s, %s nights: %d of %d campaigns won. Lost on night: %s" % [q[0], "easy" if q[1] else "full", wins, runs, ends.filter(func(e): return e < 10)])
	quit()
func night(s, who: String) -> void:
	if who == "child":
		for i in 6:
			if s.actions <= 0: break
			match rng.randi() % 4:
				0:
					var o: Array = s.get_offers("gather")
					if o.size(): s.choose_offer("gather", o[rng.randi() % o.size()].id)
				1:
					var l: Array = s.POTIONS.keys().filter(func(k): return s.can_brew(k))
					s.brew(l[rng.randi() % l.size()])
				2:
					var o: Array = s.get_offers("read") if s.day > 1 else []
					if o.size(): s.choose_offer("read", o[rng.randi() % o.size()].id)
				3:
					var r: Dictionary = Prep.ready_experiment(s)
					if not r.is_empty(): s.test_combo(r.ingredients[0], r.ingredients[1])
		if rng.randf() < 0.5 and s.hp < 80: s.buy("repair")
		return
	while s.hp < 78 and s.buy("repair"): pass
	if s.day in [2, 4, 6]: s.choose_offer("read" if s.day != 4 else "turret", s.get_offers("read" if s.day != 4 else "turret")[0].id)
	var r: Dictionary = Prep.ready_experiment(s)
	if not r.is_empty() and s.actions > 0: s.test_combo(r.ingredients[0], r.ingredients[1])
	elif s.day in [3, 5, 7] and s.actions > 0:
		var best := ""
		for o in s.get_offers("gather"):
			for q in s.Night.RECIPES: if best == "" and o.id in q.ingredients and q.ingredients.any(func(k): return k in s.active_essences): best = o.id
		if best != "": s.choose_offer("gather", best)
	while s.actions > 0:
		var l: Array = s.POTIONS.keys().filter(func(k): return s.can_brew(k))
		l.sort_custom(func(a, b): return worth(s, a) > worth(s, b))
		s.brew(l[0])
	if s.day >= 3:
		s.buy("armor")
		s.buy("belt")
func worth(s, k: String) -> float:
	var p: Dictionary = s.POTIONS[k]
	return p.get("budget_score", 100) + (25 if Ready.stops(p) else 0) - s.stock.get(k, 0) * 9
func siege(s, who: String) -> void:
	s.start()
	var think := 0.0
	var bulb := 0.0
	while s.phase == "siege":
		s.tick(1.0 / 60)
		s.events.clear()
		think -= 1.0 / 60
		bulb -= 1.0 / 60
		if think > 0: continue
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 925)
		if foes.is_empty(): continue
		foes.sort_custom(func(a, b): return a.x < b.x)
		var off := Vector2(rng.randfn(0, 22 if who == "child" else 12), rng.randfn(0, 14 if who == "child" else 8))
		think = rng.randf_range(0.4, 0.75) if who == "child" else rng.randf_range(0.3, 0.45)
		if s.deployments_left > 0 and s.turret.life <= 0 and s.clock > (rng.randf() * 60 if who == "child" else 18.0): s.place_turret(rng.randi() % 3 if who == "child" else 1)
		if bulb <= 0 and foes.size() > 2 and rng.randf() < (0.16 if who == "child" else 0.5):
			var q: Dictionary = Setups.choose(s)
			if not q.is_empty() and q.kind != "Spell":
				s.cast(q.kind, q.point)
				bulb = 2.5
				continue
		if foes.size() >= 4 and rng.randf() < (0.12 if who == "child" else 0.45):
			var l: Array = s.stock.keys().filter(func(k): return s.stock[k] > 0)
			if l.size():
				var best: Dictionary = foes[0]
				var n := 0
				for a in foes:
					var c: int = foes.filter(func(b): return absf(b.x - a.x) < 80).size()
					if c > n:
						n = c
						best = a
				s.cast(l[rng.randi() % l.size()], clip(Vector2(best.x - 18, best.y - 14) + off))
				continue
		s.cast("Spell", clip(Vector2(foes[0].x, foes[0].y - 17) + off))
func clip(p: Vector2) -> Vector2: return Vector2(clampf(p.x, 222, 931), clampf(p.y, 308, 460))
