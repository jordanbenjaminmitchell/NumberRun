extends "res://alchemy/tests/potion_revamp_tests.gd"

const Assist = preload("res://alchemy/engine/combat_assist.gd")

func target(sim, x:float)->Dictionary:
 var enemy = sim.spawn("bruiser", x)
 enemy.y = 444.0
 enemy.base_speed = 0.0
 enemy.hp = 500.0
 enemy.max_hp = 500.0
 return enemy

func _initialize():
 var sim = arena()
 var swept = target(sim, 655)
 swept.mass = 1.0
 var point = Vector2(550, 432)
 sim.stock.Flood = 1
 var preview = Assist.splash(sim, "Flood", point)
 check(preview.targets.has(swept) and is_equal_approx(preview.repeat_radius, 195.5), "preview gives wider follow-up coverage")
 check(is_equal_approx(preview.repeat_at, .88), "preview includes travel and repeat delay")
 check(sim.cast("Flood", point), "Flood consumes a real throw")
 advance(sim, .62)
 check(swept.x > point.x + 143.75, "first wave sweeps the target beyond the old second wave")
 # The new edge catches targets inside it, without making the delayed strike a guaranteed hit.
 swept.x = point.x + 185.0
 var before = swept.hp
 advance(sim, .35)
 check(is_equal_approx(before-swept.hp, 54.0-swept.armor), "new second wave hits at the wider edge")

 sim = arena()
 var sealed = target(sim, 550)
 var late = target(sim, 700)
 throw_at(sim,"SourSurge")
 check(is_equal_approx(500-sealed.hp, Siege.POTIONS.SourSurge.damage-sealed.armor), "first wave seals without claiming the second-wave bonus")
 check(sealed.status.blockHealing > 0 and late.hp == 500, "first wave seals only what it hits")
 late.x = 585
 var hp = sealed.hp
 advance(sim, .6)
 check(is_equal_approx(hp-sealed.hp, Siege.POTIONS.SourSurge.repeat_damage + 40 - sealed.armor), "second wave gets the bonus against a previously sealed target")
 check(is_equal_approx(500-late.hp, Siege.POTIONS.SourSurge.repeat_damage-late.armor), "fresh arrival takes base second-wave damage only")
 check(late.status.blockHealing > 0 and sim.delayed.is_empty(), "fresh target is sealed without another repeat")

 sim = arena()
 var plated = target(sim, 550)
 var armor = plated.base_armor
 throw_at(sim,"EnzymeGel")
 check(is_equal_approx(plated.armor, armor*.55), "gel immediately strips 45% of armor")
 var first_armor = plated.armor
 advance(sim, 1.1)
 check(plated.armor < first_armor-2.0, "gel erodes armor while target remains in the field")
 plated.x = 800
 advance(sim, .25)
 check(is_equal_approx(plated.armor, armor*.55-plated.status.erosion), "moving outside ends further erosion")
 var erosion = plated.status.erosion
 advance(sim, 4.1)
 check(is_equal_approx(plated.armor, armor-erosion), "temporary strip expires while earned erosion remains")

 sim = arena()
 var inside = target(sim, 550)
 var outside = target(sim, 690)
 throw_at(sim,"Steam")
 hp = inside.hp
 advance(sim,1)
 check(is_equal_approx(hp-inside.hp, 23.0) and outside.hp == 500, "fog rewards holding the fight in its field")
 print("RECIPE ROLES: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
