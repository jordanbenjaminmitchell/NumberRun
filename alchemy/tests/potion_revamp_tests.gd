extends SceneTree
const Siege = preload("res://alchemy/engine/siege.gd")
const P = preload("res://alchemy/engine/potions.gd")
var checks = 0
var failures = 0
func check(ok: bool, label: String):
 checks += 1
 if not ok: failures += 1; printerr("FAIL: " + label)
func arena() -> RefCounted:
 var s = Siege.new(); s.start(); s.schedule.clear(); s.hp = 10000
 return s
func advance(s, duration: float):
 for frame in range(ceili(duration * 60)): s.tick(1.0 / 60)
func throw_at(s, kind: String, x: float = 550):
 s.impact(kind, Vector2(x, 432))
func _initialize():
 var s = arena()
 var fingerprints: Dictionary = {}
 for kind in Siege.POTIONS:
  var p: Dictionary = Siege.POTIONS[kind]
  check(p.budget_score > p.budget, "easier profile exceeds original budget: " + kind)
  check(p.budget == (90 if kind in ["Fire", "Water"] else (100 if p.tier == "single" else 150)), "tier budget: " + kind)
  check(not p.has("bruiserBonus") and not p.has("bossBonus") and not p.has("antiAir"), "no named target damage: " + kind)
  var signature = p.duplicate()
  for key in ["label", "identity", "counters", "weakness", "note", "numbers", "color", "budget", "budget_score", "tier"]: signature.erase(key)
  var serialized = JSON.stringify(signature)
  check(not fingerprints.has(serialized), "distinct mechanical profile: " + kind); fingerprints[serialized] = true
  s = arena(); s.hp = 50; var e = s.spawn("bruiser", 550); e.base_speed = 0; e.regen = 0
  s.spawn("minion", 590).base_speed = 0
  throw_at(s, kind); advance(s, 5)
  check(e.hp < e.max_hp or s.stats.damage.get(kind, 0) > 0, "landed potion has an effect: " + kind)
 # State-based protection counters.
 s = arena(); var ward = s.spawn("warden", 550); var initial = ward.shield
 throw_at(s, "Sun")
 check(ward.shield < initial * .25, "Sun removes most shield")
 s = arena(); ward = s.spawn("warden", 550); initial = ward.shield; var hp_before = ward.hp
 throw_at(s, "Aether")
 check(ward.hp < hp_before and ward.shield == initial, "Aether hits health through intact shield")
 s = arena(); var heavy = s.spawn("bruiser", 550); var armor = heavy.armor
 throw_at(s, "Acid")
 check(heavy.armor < armor * .7, "Acid immediately strips armor")
 advance(s, 7)
 check(heavy.armor == heavy.base_armor, "temporary armor strip expires")
 s = arena(); heavy = s.spawn("bruiser", 550); heavy.base_speed = 0
 throw_at(s, "Digestion"); advance(s, 3)
 check(heavy.armor < heavy.base_armor - 1, "Digestion erodes armor over time")
 s = arena(); var runner = s.spawn("runner", 550); heavy = s.spawn("bruiser", 560)
 throw_at(s, "Air")
 check(runner.x - 550 > (heavy.x - 560) * 1.8, "mass affects gust displacement, independent of name")
 s = arena(); runner = s.spawn("runner", 550); heavy = s.spawn("bruiser", 570)
 throw_at(s, "Gum"); advance(s, .1)
 check(runner.slow < heavy.slow, "elastic tether slows fast movement more")
 s = arena(); runner = s.spawn("runner", 800); advance(s, 1.5); var x_before: float = runner.x
 throw_at(s, "Time", runner.x)
 check(runner.x > x_before + 70, "Time rewinds actual recent travel")
 s = arena(); runner = s.spawn("runner", 550); throw_at(s, "Time")
 check(runner.x == 550, "Time cannot invent travel history")
 s = arena(); heavy = s.spawn("bruiser", s.TOWER_X); heavy.windup = .05
 throw_at(s, "Moon", s.TOWER_X)
 check(heavy.sleep > 0 and heavy.windup < 0, "Moon cancels attack and sleeps")
 s.damage(heavy, 1, "Spell", true)
 check(heavy.sleep == 0, "damage wakes sleepers")
 s = arena(); var regen = s.spawn("regenerator", 550); regen.base_speed = 0; regen.hp = 60
 throw_at(s, "Vinegar"); hp_before = regen.hp; advance(s, 1)
 check(regen.hp == hp_before, "recovery denial blocks regeneration")
 s = arena(); var healer = s.spawn("healer", 600); healer.base_speed = 0; runner = s.spawn("runner", 550); runner.base_speed = 0; runner.hp = 20
 throw_at(s, "Vinegar"); hp_before = runner.hp; advance(s, 1)
 check(runner.hp == hp_before, "recovery denial also blocks external healing")
 s = arena(); ward = s.spawn("warden", 550); ward.status.haste = 5
 throw_at(s, "Salt")
 check(ward.shield == 0 and ward.status.haste == 0 and ward.status.blockHealing > 0, "Salt purges ward and haste, then seals recovery")
 s = arena(); var veil = s.spawn("veil", 550); s.place_turret(1); s._update_turret(.01)
 check(s.turret.target == -1, "veiled enemy evades turret targeting")
 throw_at(s, "Dye"); s.turret.cooldown = 0; s._update_turret(.01)
 check(s.turret.target == veil.id, "Dye reveals a valid turret target")
 s = arena(); heavy = s.spawn("bruiser", 550); throw_at(s, "Lime"); var brittle = heavy.status.brittle; hp_before = heavy.hp
 s.damage(heavy, 10, "Spell")
 check(heavy.status.brittle == 0 and hp_before - heavy.hp > brittle, "brittle is consumed by one direct follow-up")
 s = arena(); throw_at(s, "Oil"); check(s.zones.size() == 1 and s.zones[0].dps == 0, "oil does not burn without ignition")
 throw_at(s, "Fire"); check(s.zones[0].dps > 0 and s.zones[0].get("ignited", false), "Fire ignites the remaining oil fuel")
 var remaining: float = s.zones[0].life; throw_at(s, "Fire")
 check(s.zones[0].life == remaining, "re-igniting cannot refill field lifetime")
 s = arena(); heavy = s.spawn("bruiser", 550); heavy.base_speed = 0; throw_at(s, "Wax")
 check(heavy.stun == 0, "wax does not root before hardening")
 advance(s, .9); check(heavy.stun > 0, "wax hardens into root")
 s = arena(); runner = s.spawn("runner", 550); throw_at(s, "Saltpeter"); hp_before = runner.hp
 check(runner.hp == hp_before and not s.delayed.is_empty(), "fuse telegraphs before damage")
 s = arena(); s.hp = 40; throw_at(s, "Soul", 800)
 check(s.hp == 40, "healing requires a landed throw")
 s.spawn("minion", 550); throw_at(s, "Soul")
 check(s.hp > 40, "landed Soul repairs tower")
 s = arena(); s.mana = 10; s.spell_cooldowns.Lance = 5; s.spawn("bruiser", 550); throw_at(s, "Spirit")
 check(s.mana > 10 and s.spell_cooldowns.Lance < 5, "Spirit refunds magic resources on hit")
 # Same traits with another name: potion logic must produce the same result.
 for kind in ["Acid", "Air", "Magnet", "Death", "Sun"]:
  s = arena(); var a = s.spawn("bruiser", 550)
  var t = arena(); var b = t.spawn("bruiser", 550); b.kind = "minion"
  throw_at(s, kind); throw_at(t, kind)
  check(is_equal_approx(a.hp,b.hp) and is_equal_approx(a.x,b.x) and is_equal_approx(a.armor,b.armor), "trait counter independent of enemy name: " + kind)
 # Every ammo still obeys the brief player deployment.
 for kind in Siege.POTIONS:
  s = arena(); s.stock[kind] = 1; s.place_turret(1); s.spawn("bruiser", 550)
  check(s.cast(kind, Siege.PADS[1]), "load " + kind)
  s._update_turret(.1)
  check(s.turret.life <= 10 and s.turret.shots == 7, "loaded shot expends ammo without refreshing lifetime: " + kind)
 print("POTION REVAMP: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
