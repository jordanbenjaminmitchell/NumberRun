extends SceneTree
## Is one mixed bottle worth one and a half plain ones? Six mixed bottles against nine of what goes into them, thrown at crowds next to the same wand.
## The number is the damage kept away from the tower, compared with the wand alone. 1.00 means the mix is worth exactly one and a half.
## MORE=file with {recipe: factor} tries out stronger mixes without changing the data.
const Siege := preload("res://alchemy/engine/siege.gd")
const Setups := preload("res://alchemy/engine/potion_setups.gd")
const POWER := ["damage", "chain_damage", "repeat_damage", "burn_dps", "dot", "bleed", "field_dps", "brittle", "ignition_dps", "execute_damage"]
var none := {}
func _initialize() -> void:
	var worth := {}
	var more = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MORE"))) if OS.has_environment("MORE") else null
	if more: for k in more: for f in POWER: if Siege.POTIONS[k].has(f): Siege.POTIONS[k][f] *= more[k]
	for k in Siege.POTIONS: worth[k] = saved(k)
	var all := []
	for r in Siege.Night.RECIPES:
		var parts: float = (worth[r.ingredients[0]] + worth[r.ingredients[1]]) / 2
		all.append([worth[r.id] / maxf(1, parts), r.id, worth[r.id], parts])
	all.sort_custom(func(a, b): return a[0] < b[0])
	var logs := 0.0
	for q in all:
		logs += log(maxf(0.05, q[0]))
		print("%-16s %.2f   (%d, parts %d)" % [q[1], q[0], q[2], q[3]])
	if OS.has_environment("RAW"): FileAccess.open(OS.get_environment("RAW"), FileAccess.WRITE).store_string(JSON.stringify(all))
	print("MIXES: middle %.2f, mean %.2f" % [all[16][0], exp(logs / all.size())])
	var s := worth.keys()
	s.sort_custom(func(a, b): return worth[a] > worth[b])
	print("best: ", s.slice(0, 8).map(func(k): return "%s %d" % [k, worth[k]]), "\nworst: ", s.slice(-10).map(func(k): return "%s %d" % [k, worth[k]]))
	quit()
func saved(k: String) -> float:
	var sum := 0.0
	for d in [4, 6, 7]:
		for sd in [11, 12, 13]:
			var key := "%d.%d" % [d, sd]
			if not none.has(key): none[key] = hurt("", d, sd)
			sum += none[key] - hurt(k, d, sd)
	return sum / 9
func hurt(k: String, d: int, sd: int) -> float:
	var s := Siege.new(sd)
	s.day = d
	s._build_schedule()
	var mixed: bool = Siege.Night.RECIPES.any(func(r): return r.id == k)
	s.stock = {k: 6 if mixed else 9} if k != "" else {}
	s.start()
	var next := 6.0
	var got := 0.0
	while s.phase == "siege":
		s.hp = 100.0
		s.mana = 0.0
		s.tick(1.0 / 60)
		s.events.clear()
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 900 and e.kind != "rival")
		if foes.is_empty() or s.cast_cooldown > 0: continue
		if k != "" and s.stock[k] > 0 and s.clock > next:
			var at := Vector2.ZERO
			var n := 0
			for a in foes:
				var c: int = foes.filter(func(b): return absf(b.x - a.x) < 75).size()
				if c > n:
					n = c
					at = Vector2(a.x - 25, 430)
			if n >= 2:
				s.cast(k, at)
				next = s.clock + (3.6 if mixed else 2.4)
				continue
		foes.sort_custom(func(a, b): return a.x < b.x)
		if fmod(s.clock, 1.0) < 0.5: s.cast("Spell", Vector2(foes[0].x, foes[0].y - 17))
	for q in s.stats.tower_damage.values(): got += q
	return got
