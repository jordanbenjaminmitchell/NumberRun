extends RefCounted
## Potion mechanics depend on enemy state and traits, never an enemy name.

static func state(e: Dictionary):
 if not e.has("effects"): e.effects = {}
 if not e.has("history"): e.history = []

static func slow(e:Dictionary,power:float,duration:float):
 if power<=0 or duration<=0:return
 # Weak reapplications cannot extend a stronger slow or borrow its strength.
 if e.slow_time<=0 or power>e.slow_power:
  e.slow_power=power;e.slow_time=duration
 elif is_equal_approx(power,e.slow_power):e.slow_time=maxf(e.slow_time,duration)

static func hit(s, e: Dictionary, amount: float, source: String, p: Dictionary):
 if e.hp <= 0: return
 state(e)
 var pierced: float = e.armor * p.get("armor_pierce", 0)
 var health_before: float = e.hp
 s.damage(e, amount + pierced, source, false, p.get("shield_pierce", 0))
 if p.get("execute_threshold", 0) > 0 and e.hp > 0 and e.hp / e.max_hp < p.execute_threshold:
  s.damage(e, p.get("execute_damage", 0), source, true, p.get("shield_pierce", 0))
 s.stats["potion_health_damage"] = s.stats.get("potion_health_damage", 0.0) + health_before - e.hp

static func status(s, e: Dictionary, p: Dictionary, source: String, scale: float = 1.0):
 state(e)
 if e.hp <= 0: return
 var feedback_before=s.Feedback.before(s,e)
 var duration: float = maxf(p.get("burn", 0), maxf(p.get("dot_time", 0), p.get("bleed_time", 0)))
 if duration > 0:
  # Refresh one source instead of stacking repeated copies without limit.
  var previous: Dictionary = e.effects.get(source, {})
  e.effects[source] = {"life": maxf(previous.get("life", 0), duration * scale), "burn": p.get("burn_dps", 0), "dot": p.get("dot", 0), "bleed": p.get("bleed", 0), "erode": p.get("erode", 0), "source": source}
 if p.get("extinguish", false):
  e.burn = 0
  for fx in e.effects.values(): fx.burn = 0
 if p.get("oil", 0) > 0: e.status.oil = maxf(e.status.get("oil", 0), p.oil * scale); e.status.oil_power = p.get("ignition_dps", 0)
 if p.get("wet", 0) > 0: e.wet = maxf(e.wet, p.wet * scale)
 if p.get("slow", 0) > 0:
  slow(e,p.slow,p.get("slow_time",2)*scale)
 e.stun = maxf(e.stun, p.get("stun", 0) * scale)
 e.sleep = maxf(e.sleep, p.get("sleep", 0) * scale)
 e.confuse = maxf(e.confuse, p.get("confuse", 0) * scale)
 if p.get("interrupt",false):
  s.Roles.disrupt(s,e)
  e.attack=maxf(e.attack,0.2)
 if p.get("push", 0) > 0:
  var direction=1.0 if not p.has("push_origin") or e.x>=p.push_origin else -1.0
  e.x = clampf(e.x + direction*p.push * scale / e.mass,s.TOWER_X,932)
  s.Roles.disrupt(s,e)
 if p.get("rewind", 0) > 0 and not e.history.is_empty():
  var when: float = s.clock - p.rewind * scale
  var destination: float = e.history[0].x
  for entry in e.history:
   if entry.time <= when: destination = entry.x
  e.x = clampf(maxf(e.x, destination), s.TOWER_X, 932)
  s.Roles.disrupt(s,e)
 if p.get("weak", 0) > 0:
  e.weak = maxf(e.weak, p.weak)
  e.weak_time = maxf(e.weak_time, p.get("weak_time", 3) * scale)
 if p.get("shred", 0) > 0:
  e.status.armor_shred = maxf(e.status.get("armor_shred", 0), p.shred * scale)
  e.status.armor_shred_time = maxf(e.status.get("armor_shred_time", 0), p.get("shred_time", 5) * scale)
  e.armor = maxf(0, (e.base_armor + (e.status.get("branchArmor_power",0) if e.status.get("branchArmor",0)>0 else 0)) * (1.0 - e.status.armor_shred) - e.status.get("erosion", 0))
 if p.get("brittle", 0) > 0:
  e.status.brittle = maxf(e.status.get("brittle", 0), p.brittle * scale)
  e.status.brittle_time = p.get("brittle_time", 4) * scale
 if p.get("shield_break", 0) > 0:
  var removed = minf(e.shield, p.shield_break * scale)
  s.Roles.remove_shield(e,removed)
  s.stats.shield_removed = s.stats.get("shield_removed", 0.0) + removed
 if p.get("purge", false):
  e.status.haste = 0
  e.status.rival_fury = 0
  e.status.rival_mending = 0
  e.status.moon_veil = 0
  e.status.branchArmor = 0
  s.stats.shield_removed = s.stats.get("shield_removed", 0.0) + e.shield
  s.Roles.remove_shield(e,e.shield)
 if p.get("antiheal", 0) > 0: e.status.blockHealing = maxf(e.status.get("blockHealing", 0), p.antiheal * scale)
 if p.get("reveal", 0) > 0: e.status.reveal = maxf(e.status.get("reveal", 0), p.reveal * scale)
 if p.get("bounty", 0) > 0:
  e.bounty = maxi(e.bounty, roundi(p.bounty * scale)); e.bounty_time = p.get("bounty_time", 5) * scale
 if p.get("turret_vulnerable", 0) > 0:
  e.status.turretVulnerable = p.get("vulnerable_time", 4) * scale
  e.status.turret_power = p.turret_vulnerable

 s.Feedback.after(s,e,feedback_before)
 s.Roles.apply_channel_control(s,e)

static func apply(s, p: Dictionary, source: String, point: Vector2, allow_field: bool = true):
 var radius: float = p.radius
 var hits: Array = []
 for e in s.enemies:
  if e.hp > 0 and Vector2(e.x, e.y - 12).distance_to(point) <= radius: hits.append(e)
 hits.sort_custom(func(a,b): return absf(a.x - point.x) < absf(b.x - point.x))
 if p.get("single", false) and hits.size() > 1: hits.resize(1)
 var initial: Array = hits.duplicate()
 var chain_x: float = hits[0].x if not hits.is_empty() else point.x
 if not hits.is_empty():
  for i in range(int(p.get("chain", 0))):
   var next = {}
   var reach: float = p.get("chain_range", 130)
   for e in s.enemies:
    if e.hp > 0 and e not in hits and absf(e.x - chain_x) < reach: next = e; reach = absf(e.x - chain_x)
   if next.is_empty(): break
   hits.append(next); chain_x = next.x
 var kills = 0
 var reacted = false
 for e in hits:
  var was_wet: bool = e.wet > 0
  var was_sealed: bool = e.status.get("blockHealing", 0.0) > 0
  var hp_before: float = e.hp
  # Protection, exposure and bounty apply before damage; brittle and sleep after it.
  var pre: Dictionary = {}
  var post: Dictionary = p.duplicate()
  if p.get("push",0)>0:post.push_origin=point.x
  for key in ["bounty", "bounty_time", "shield_break", "purge", "antiheal", "reveal", "wet"]:
   if p.has(key): pre[key] = p[key]; post.erase(key)
  status(s, e, pre, source)
  var impact_damage:float = p.damage if e in initial else p.get("chain_damage", 0)
  if was_sealed:
   impact_damage += p.get("sealed_damage", 0.0)
  hit(s, e, impact_damage, source, p)
  status(s, e, post, source)
  if p.get("pull", 0) > 0:
   var factor: float = p.pull
   if p.get("magnetic", false): factor *= 0.35 + minf(1.5, e.base_armor / 6.0)
   var before_pull:float = e.x
   e.x = lerpf(e.x,point.x,clampf(factor,0,0.9))
   s.Roles.disrupt(s,e)
   if p.has("followup_window") and e.hp > 0 and absf(before_pull-e.x) >= 12.0:
    e.pull_setup_until = s.clock + p.followup_window
    e.pull_setup_source = source
  if p.get("ignite", false) and e.status.get("oil", 0) > 0 and not s.zones.any(func(z): return z.get("oil", 0) > 0 and s.zone_contains(e,z)):
   e.effects["Combustion"] = {"life": e.status.oil, "burn": e.status.get("oil_power", 0), "dot": 0, "bleed": 0, "erode": 0, "source": source}
   e.status.oil = 0
   s.Feedback.report(s,e,"ignited")
  if was_wet and p.get("ignite", false):
   # One modest reaction per target, with one cloud per bottle. No free full-strength combo.
   e.wet = 0; reacted = true
   s.damage(e, 5, "Reaction", true)
   s.Feedback.report(s,e,"wet_combo")
  if hp_before > 0 and e.hp <= 0: kills += 1
 if not hits.is_empty():
  s.hp = minf(100, s.hp + minf(p.get("heal_cap", 12), p.get("heal", 0) + p.get("heal_kill", 0) * kills))
  s.mana = minf(s.max_mana(), s.mana + p.get("mana", 0))
  for key in s.spell_cooldowns: s.spell_cooldowns[key] = maxf(0, s.spell_cooldowns[key] - p.get("refund", 0))
 if p.get("ignite", false):
  for z in s.zones:
   if z.get("oil", 0) > 0 and Vector2(z.x,z.get("y",432.0)).distance_to(point) < radius + z.radius:
    z.dps = z.get("ignition_dps", 0); z.oil = 0; z.ignited = true
    s.events.append({"type": "reaction", "label":"OIL IGNITED", "pos": Vector2(z.x,z.get("y",432.0))})
    s.stats.reactions += 1
 if p.get("field_time", 0) > 0 and allow_field:
  var life: float = p.field_time + s.bonuses.get("zone_duration", 0) + s.bonuses.get("potion_field_time",0)
  s.zones.append({"kind": source, "x": point.x, "y":point.y,"radius": radius, "life": life, "max_life": life, "source": source, "dps": p.get("field_dps", 0), "slow": p.get("slow", 0), "profile": p.duplicate(), "oil": p.get("oil", 0), "ignition_dps": p.get("ignition_dps", 0), "hardened": false})
 if p.get("repeat_damage", 0) > 0:
  var repeat: Dictionary = p.duplicate()
  repeat.damage = p.repeat_damage
  repeat.radius *= p.get("repeat_growth", 1.0)
  if p.has("repeat_sealed_damage"):
   repeat.sealed_damage = p.repeat_sealed_damage
  for key in ["repeat_damage", "repeat_sealed_damage", "heal", "heal_kill", "mana", "refund", "field_time"]: repeat.erase(key)
  s.delayed.append({"life": p.get("repeat_delay", 0.5), "point": point, "profile": repeat, "source": source})
 if reacted:
  s.stats.reactions += 1
  var extended:bool = s.field_technique == "long_steam"
  if extended:
   s.stats["long_steam_clouds"] = s.stats.get("long_steam_clouds", 0) + 1
  var duration = 3.0 if extended else 1.5
  s.zones.append({"kind": "Steam", "x": point.x,"y":point.y, "radius": 80.0 if extended else 65.0, "life": duration, "max_life": duration, "source": "Reaction", "dps": 3.0, "slow": 0.15})
  s.events.append({"type": "reaction", "kind":source, "pos": point})
 s.events.append({"type": "impact", "kind": source, "pos": point, "radius": radius})

static func enemy_tick(s, e: Dictionary, dt: float):
 state(e)
 e.history.append({"time": s.clock, "x": e.x})
 while e.history.size() > 1 and e.history[1].time < s.clock - 5.0: e.history.pop_front()
 # Timers with magnitudes are owned here; Magic handles simple status timers.
 if e.status.get("armor_shred_time", 0) <= 0: e.status.armor_shred = 0.0
 e.armor = maxf(0, (e.base_armor + (e.status.get("branchArmor_power",0) if e.status.get("branchArmor",0)>0 else 0)) * (1.0 - e.status.get("armor_shred", 0)) - e.status.get("erosion", 0))
 if e.status.get("brittle_time", 0) <= 0: e.status.brittle = 0.0
 for fx in e.effects.values():
  var elapsed = minf(dt, maxf(0, fx.life)); fx.life -= dt
  if elapsed <= 0: continue
  var movement: float = e.actual_speed / 63.0
  var amount: float = (fx.burn + fx.dot + fx.bleed * clampf(movement, 0, 2)) * elapsed
  if fx.burn > 0 and s.buffs.get("Heatwave", 0) > 0: amount += fx.burn * elapsed * 0.25
  s.damage(e, amount, fx.source, true)
  if fx.erode > 0: e.status.erosion = minf(e.base_armor, e.status.get("erosion", 0) + fx.erode * elapsed)
 for key in e.effects.keys():
  if e.effects[key].life <= 0: e.effects.erase(key)
 for z in s.zones:
  if not z.has("profile") or not s.zone_contains(e,z): continue
  var p: Dictionary = z.profile
  if p.get("tether", 0) > 0:
   e.slow = minf(e.slow, 1.0 / (1.0 + p.tether * e.base_speed / 63.0))
  if p.get("field_pull", 0) > 0:
   e.x = move_toward(e.x, z.x, p.field_pull * dt)
  if p.get("antiheal", 0) > 0: e.status.blockHealing = maxf(e.status.get("blockHealing", 0), 0.15)
  if p.get("erode", 0) > 0: e.status.erosion = minf(e.base_armor, e.status.get("erosion", 0) + p.erode * dt)
  if p.get("weak", 0) > 0: e.weak = maxf(e.weak, p.weak); e.weak_time = maxf(e.weak_time, .15)
  if p.get("harden", 0) > 0 and not z.hardened and z.max_life - z.life >= p.get("harden_delay", .75):
   # All enemies in the patch are rooted together once, not once per frame.
   z.hardened = true
   for target in s.enemies:
    if target.hp > 0 and s.zone_contains(target,z): target.stun = maxf(target.stun, p.harden)
