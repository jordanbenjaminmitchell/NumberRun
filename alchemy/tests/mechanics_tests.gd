extends SceneTree
const Siege = preload("res://alchemy/engine/siege.gd")
const Night = preload("res://alchemy/engine/night_data.gd")
var checks = 0
var failures = 0
func check(ok: bool, name: String):
 checks += 1
 if not ok: failures += 1; printerr("FAIL: " + name)
func _initialize():
 var s = Siege.new()
 # Every recipe also works when its two ingredients are loaded into the turret.
 for recipe in Night.RECIPES:
  s = Siege.new(); s.start(); s.place_turret(1)
  for ingredient in recipe.ingredients: s.stock[ingredient] = 1
  check(s.cast(recipe.ingredients[0], Siege.PADS[1]), "first ingredient loads: " + recipe.id)
  s.cast_cooldown = 0
  check(s.cast(recipe.ingredients[1], Siege.PADS[1]) and s.turret.load == recipe.id and s.turret.life == 10, "turret recipe without lifetime refresh: " + recipe.id)
 s = Siege.new(); s.actions = 4; s.gold = 10000
 var old_ids = s.get_offers("read").map(func(p): return p.id)
 s.buy("grimoireOption")
 check(s.get_offers("read").size() == 4 and old_ids.all(func(id): return s.get_offers("read").any(func(p): return p.id == id)), "page marker adds without rerolling existing choices")
 s = Siege.new(); s.fate = 2; s.mods = Night.TURRET_MODS.map(func(m): return m.id); s.mods.pop_back()
 var old = s.get_offers("turret").duplicate(true)
 check(not s.reroll("turret") and s.fate == 2 and s.get_offers("turret") == old, "exhausted pool cannot waste Fate")
 s = Siege.new(); s.gold = 10000
 for i in range(3): s.buy("grimoireOption")
 check(not s.buy("grimoireOption") and s.get_offers("read").size() == 6, "page count caps at six")
 for i in range(2): s.buy("planning")
 check(not s.buy("planning") and s.actions == 4, "extra night action cap")
 for i in range(5): s.buy("armor")
 check(not s.buy("armor"), "plating caps at sixty percent")
 s = Siege.new(); s.hp = 99; s.gold = 500
 check(s.buy("repair") and s.hp == 100 and not s.buy("repair"), "repair never lowers health or overspends at full")
 s = Siege.new(); s.start(); var e = s.spawn("bruiser", 550)
 s.bonuses.spellBurn = 1; s.bonuses.spellSlow = 1; s.bonuses.spellPush = 1
 s.impact("Spell", Vector2(e.x, e.y - 17))
 check(e.burn > 0 and e.slow_time > 0 and e.x > 550, "basic spell pages apply burn, slow and push")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 550)
 s.bonuses.spellChain = 1; var other = s.spawn("bruiser", 590)
 s.impact("Spell", Vector2(e.x, e.y - 17))
 check(other.hp < other.max_hp, "spell chain hits another enemy")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 550)
 s.bonuses.manaOnKill = 2; s.mana = 0; s.damage(e, 10000, "Spell", true)
 check(s.mana == 2, "mana siphon pays on kill")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 550)
 s.impact("Water", Vector2(550, 431)); s.impact("Fire", Vector2(550, 431))
 check(s.stats.reactions == 1 and s.zones.any(func(z): return z.kind == "Steam"), "Wet then Fire creates Steam")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 580)
 s.impact("Singularity", Vector2(550, 431))
 check(e.x < 580 and not s.zones.is_empty() and e.status.get("brittle", 0) > 0, "singularity pulls, leaves a vortex and primes brittle")
 s = Siege.new(); s.start(); s.hp = 70; e = s.spawn("minion", 550); e.hp = 1
 s.impact("Soul", Vector2(550, 431))
 check(is_equal_approx(s.hp, 70 + minf(Night.POTIONS.Soul.heal_cap, Night.POTIONS.Soul.heal + Night.POTIONS.Soul.heal_kill)), "soul healing respects per-potion cap")
 s = Siege.new(); s.start(); e = s.spawn("minion", 550)
 var gold = s.gold; s.impact("Platinum", Vector2(550, 431)); s.damage(e, 1000, "Spell", true)
 check(s.gold == gold + 3 + roundi(Night.POTIONS.Platinum.bounty), "bounty pays on kill")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 550)
 s.impact("VolatileSpirits", Vector2(550, 431)); check(not s.delayed.is_empty(), "volatile mixture telegraphs delayed blast")
 s = Siege.new(); s.start(); e = s.spawn("bruiser", 550); other = s.spawn("minion", 555)
 s.unlocked_spells.append("VoidNeedle"); s.cast("VoidNeedle", Vector2(e.x, e.y - 12))
 check(e.hp < e.max_hp and other.hp == other.max_hp, "precise mana spells only hit primary target")
 s = Siege.new(); s.start(); s.place_turret(1); s.turret.load = "Water"; s.turret.shots = 1; s.unlocked_spells.append("ArcBattery")
 s.cast("ArcBattery", Vector2(550, 431))
 check(s.turret.life == 10 and s.turret.shots == 5 and s.buffs.ArcBattery > 0, "Arc Battery supplies shots and haste without lifetime refresh")
 for mod in ["turret_rate", "turret_slow", "turret_poison", "turret_damage"]:
  s = Siege.new(); s.apply_effect(Night.TURRET_MODS.filter(func(m): return m.id == mod)[0].effect, true)
  s.start(); s.place_turret(1); e = s.spawn("bruiser", 550); other = s.spawn("bruiser", 580)
  for i in range(4): s.turret.cooldown = 0; s._update_turret(0.01)
  match mod:
   "turret_rate": check(other.hp < other.max_hp, "clockwork fourth shot forks")
   "turret_slow": check(other.slow_time > 0, "third shot chill pulse")
   "turret_poison": check(e.corrosion > 0 and e.acid_hits == 4, "acid needles accumulate vulnerability")
   "turret_damage": check(e.armor < 5, "sharpened lens punctures armor")
 s = Siege.new(); s.start(); s.clock = 29.99; s.schedule.clear(); s.next_spawn = 0; s.hp = 1
 e = s.spawn("minion", Siege.TOWER_X); e.windup = 0.001
 s.tick(0.1)
 check(s.clock == 30 and s.phase == "defeat", "lethal final-frame hit takes precedence over dawn")
 print("MECHANICS: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
