extends RefCounted
const Potions = preload("res://alchemy/engine/potions.gd")
const Night = preload("res://alchemy/engine/night_data.gd")
const COMPANIONS=["BulwarkSentinel","NeedlewingConstruct","LureBeacon","BombardDrone","SalvageAutomaton"]
const FIELDS=["Snare","MawOfNight","PrismSplitter"]
const AIM_RADII = {"Lance":32, "Nova":130, "Chain":32, "VoidNeedle":22, "HexRay":110, "PortalDrop":110}
const CHANNEL_BREAKERS = ["Lance","VoidNeedle"]

static func aim_preview(kind:String)->Dictionary:
 if AIM_RADII.has(kind):return {"radius":float(AIM_RADII[kind]),"label":""}
 if kind in ["ArcBattery","OverclockPrism","TargetingLattice"]:return {"radius":0.0,"label":"DEFENSE SUPPORT"}
 if kind in ["Snare","MawOfNight","PrismSplitter","HomunculusForge","BulwarkSentinel","NeedlewingConstruct","LureBeacon","BombardDrone","SalvageAutomaton"]:return {"radius":0.0,"label":"PLACE HERE"}
 return {"radius":0.0,"label":"GLOBAL EFFECT"}

static func apply_status(s, e: Dictionary, p: Dictionary, scale: float = 1.0):
 var feedback_before=s.Feedback.before(s,e)
 var armor_before: float = e.armor
 if p.get("clearBurn", false): e.burn = 0.0
 if p.get("burn", 0) > 0 and (not p.get("armoredBurnOnly", false) or armor_before > 0):
  e.burn = maxf(e.burn, p.burn * scale)
  e.burn_dps = p.get("burnDps", 6.0)
 if p.get("wet", 0) > 0: e.wet = maxf(e.wet, p.wet * scale)
 if p.get("slow", 0) > 0:
  Potions.slow(e,p.slow,p.get("slowTime",2)*scale)
 if p.get("mark",0)>0:e.mark=maxf(e.mark,p.mark*scale)
 var root_time = maxf(p.get("stun", 0), maxf(p.get("rootMain", 0), maxf(p.get("stickyRoot", 0), p.get("slipRoot", 0))))
 e.stun = maxf(e.stun, root_time * scale)
 var push = (p.get("airPush", 0) + p.get("rewind", 0)) * scale
 if push > 0:
  e.x = minf(932,e.x+push)
  s.Roles.disrupt(s,e)
 e.sleep = maxf(e.sleep, p.get("sleep", 0) * scale)
 e.confuse = maxf(e.confuse, p.get("confuse", 0) * scale)
 if p.get("fearPause", 0) > 0: e.stun = maxf(e.stun, p.fearPause * scale)
 var weakness: float = p.get("weaken", 0)
 if p.get("blind", 0) > 0: weakness = maxf(weakness, 0.3)
 if weakness > 0:
  e.weak = maxf(e.weak, weakness)
  e.weak_time = maxf(e.weak_time, maxf(p.get("weakenTimer", 3), p.get("blind", 0)) * scale)
 if p.get("armorShred", 0) > 0: e.armor = maxf(0, e.armor * (1.0 - p.armorShred * scale))
 if p.get("bountyGold", 0) > 0:
  e.bounty = maxi(e.bounty, int(p.bountyGold)); e.bounty_time = maxf(e.bounty_time, p.get("bountyTime", 5) * scale)
 for key in ["potionVulnerable", "turretVulnerable", "burnVulnerable"]:
  if p.get(key, 0) > 0:
   e.status[key] = p.get(key + "Time", 4.0) * scale
   e.status[key.trim_suffix("Vulnerable") + "_power"] = p[key]
 if p.get("buffRemove", 0) > 0 and e.status.get("buff", 0) > 0:
  e.status.erase("buff"); s.damage(e, p.get("buffRemoveBonus", 0), "Salt", true)
 if p.get("blockHealing", 0) > 0: e.status.blockHealing = p.blockHealing * scale

 s.Feedback.after(s,e,feedback_before)
 s.Roles.apply_channel_control(s,e)

static func potion(s, p: Dictionary, source: String, point: Vector2):
 if p.get("revamp", false):
  Potions.apply(s, p, source, point)
  return
 var radius: float = p.get("radius", 65)
 var reaction = false
 if source == "Fire":
  for e in s.enemies:
   if e.hp > 0 and e.wet > 0 and absf(e.x - point.x) < radius: reaction = true
  for z in s.zones:
   if z.kind == "Water" and absf(z.x - point.x) < radius + z.radius * 0.4: reaction = true; z.life = 0
 var primary = {}
 if p.get("single", false):
  var best = radius
  for enemy in s.enemies:
   var d = Vector2(enemy.x, enemy.y - 12).distance_to(point)
   if enemy.hp > 0 and d < best: primary = enemy; best = d
 var hit: Array = []
 var kill_count = 0
 var confused = 0
 var slept = 0
 for e in s.enemies:
  if e.hp <= 0 or Vector2(e.x, e.y - 12).distance_to(point) > radius: continue
  if p.get("single", false) and e != primary: continue
  hit.append(e)
  var amount: float = p.get("damage", 0)
  amount += e.armor * p.get("armorPierce", 0)
  if e.role_state=="tell" and (p.get("interruptChannel",false) or p.get("stun",0)>0):
   s.Roles.interrupt(e,s)
  s.damage(e, amount, source, false, p.get("shieldPierce",0))
  if e.hp > 0 and e.hp / e.max_hp < p.get("executeThreshold", 0): s.damage(e, e.hp, source, true)
  var status: Dictionary = p.duplicate()
  if confused >= p.get("confuseMax", 999): status.erase("confuse")
  if slept >= p.get("sleepMax", 999): status.erase("sleep")
  apply_status(s, e, status)
  if e.confuse > 0: confused += 1
  if e.sleep > 0: slept += 1
  if p.get("pullCenter",0)>0:
   e.x=lerpf(e.x,point.x,0.7)
   s.Roles.disrupt(s,e)
  if reaction: e.wet = 0; s.damage(e, 20, "Reaction", true)
  if e.hp <= 0:
   kill_count += 1; s.gold += int(p.get("killGold", 0))
   if p.get("deathSplashDamage", 0) > 0:
    s.delayed.append({"life": 0.01, "point": Vector2(e.x, e.y - 12), "profile": {"damage": p.deathSplashDamage, "radius": p.get("deathSplashRadius", 60)}, "source": source})
 var chain = int(p.get("chain", 0))
 var chain_x: float = point.x
 for i in range(chain):
  var target = {}
  var distance: float = p.get("chainRange", 100)
  for e in s.enemies:
   if e.hp > 0 and e not in hit and absf(e.x - chain_x) < distance:
    target = e; distance = absf(e.x - chain_x)
  if target.is_empty(): break
  hit.append(target); chain_x = target.x
  var values: Array = p.get("chainDamages", [10, 7, 5, 3])
  if p.get("stun",0)>0:
   target.stun=maxf(target.stun,p.stun)
   s.Roles.interrupt(target,s)
  s.damage(target,values[mini(i,values.size()-1)],source)
 if p.get("towerHeal", 0) > 0 or p.get("towerHealOnKill", 0) > 0:
  s.hp = minf(100, s.hp + minf(p.get("towerHealCap", 12), p.get("towerHeal", 0) + kill_count * p.get("towerHealOnKill", 0)))
 var refund: float = p.get("cooldownReduce", 0) + kill_count * p.get("cooldownKillBonus", 0)
 if refund > 0:
  s.cast_cooldown = maxf(0, s.cast_cooldown - refund)
  for key in s.spell_cooldowns: s.spell_cooldowns[key] = maxf(0, s.spell_cooldowns[key] - refund)
 if p.get("zone", 0) > 0:
  var life: float = p.zone + s.bonuses.get("zone_duration", 0)
  s.zones.append({"kind": source, "x": point.x, "y": point.y, "radius": radius, "life": life, "max_life": life, "source": source, "dps": p.get("zoneDamage", 0), "slow": p.get("slow", 0)})
 if p.get("repeatDamage", 0) > 0:
  var second: Dictionary = p.duplicate()
  second.damage = p.repeatDamage
  second.erase("repeatDamage"); second.erase("zone"); second.erase("towerHeal"); second.erase("towerHealOnKill")
  s.delayed.append({"life": p.get("repeatDelay", 0.5), "point": point, "profile": second, "source": source})
 if reaction:
  s.stats.reactions += 1
  s.zones.append({"kind": "Steam", "x": point.x, "y": point.y, "radius": 88.0, "life": 5.5, "max_life": 5.5, "source": "Reaction", "dps": 11.0, "slow": 0.38})
  s.events.append({"type": "reaction", "pos": point})

static func followup(s, kind: String, point: Vector2):
 if s.buffs.get("EchoOrb", 0) > 0 and (kind == "Spell" or kind in Night.SPELLS):
  var living: Array = s.enemies.filter(func(e): return e.hp > 0)
  if not living.is_empty(): s.damage(living[s.rng.randi_range(0, living.size() - 1)], 10, "EchoOrb", true)
 for c in s.constructs:
  var reach_bonus=60 if s.buffs.get("TargetingLattice",0)>0 else 0
  if c.kind == "PrismSplitter" and absf(c.x - point.x) < 85+reach_bonus:
   for e in s.enemies:
    if e.hp > 0 and absf(e.x - c.x) < 150+reach_bonus: s.damage(e,8*(1.25 if s.buffs.get("TargetingLattice",0)>0 else 1.0),"PrismSplitter",true)

static func spell_cost(s,kind:String)->float:
 return maxf(2,Night.SPELLS[kind].cost-(s.bonuses.get("lanceDiscount",0) if kind=="Lance" else 0))

static func block_reason(s,kind:String)->String:
 if kind not in Night.SPELLS or kind not in s.unlocked_spells:return "Learn this formula first."
 if s.spell_cooldowns.get(kind,0)>0:return "Recovering: %.1fs."%s.spell_cooldowns[kind]
 if kind in ["ArcBattery","OverclockPrism"] and s.turret.life<=0:return "Deploy your turret first."
 if kind=="TargetingLattice" and s.turret.life<=0 and not s.constructs.any(func(c):return c.life>0):return "Deploy a turret or summon a construct first."
 if (kind in COMPANIONS or kind=="HomunculusForge") and s.constructs.filter(func(c):return c.life>0 and c.kind in COMPANIONS).size()>=3:return "3 companions active. Wait for one to expire."
 if kind in FIELDS and s.constructs.filter(func(c):return c.life>0 and c.kind in FIELDS).size()>=3:return "3 placed fields active. Wait for one to expire."
 if s.mana<spell_cost(s,kind):return "Needs %.0f mana; %.0f available."%[spell_cost(s,kind),s.mana]
 return ""

static func cast_spell(s, kind: String, point: Vector2) -> bool:
 if not block_reason(s,kind).is_empty():return false
 var info: Dictionary = Night.SPELLS[kind]
 var cost:float=spell_cost(s,kind)
 if s.mana < cost: return false
 s.mana -= cost
 if not s.stats.has("spell_casts"):s.stats.spell_casts={}
 s.stats.spell_casts[kind]=s.stats.spell_casts.get(kind,0)+1
 s.spell_cooldowns[kind] = info.cooldown
 s.cast_cooldown = 0.2
 var profile: Dictionary = {}
 match kind:
  "Lance": profile = {"damage": 45 + s.bonuses.get("lanceDamage", 0), "radius": AIM_RADII.Lance, "burn": s.bonuses.get("lanceBurn", 0) * 2, "burnDps": 6}
  "Nova": profile = {"damage": 24, "radius": AIM_RADII.Nova, "slow": 0.58, "slowTime": 3.2, "wet": 3.2}
  "Chain": profile = {"damage": 28, "radius": AIM_RADII.Chain, "chain": 4, "chainDamages": [24, 20, 16, 12], "chainRange": 150, "stun": 0.15}
  "VoidNeedle": profile = {"damage": 42, "radius": AIM_RADII.VoidNeedle, "armorPierce": 1.0, "shieldPierce": 1.0}
  "HexRay": profile = {"damage":12,"radius":AIM_RADII.HexRay,"mark":4.0}
  "PortalDrop": s.delayed.append({"life": 0.6, "point": point, "profile": {"damage": 18, "radius": AIM_RADII.PortalDrop, "airPush": 160, "stun": 0.6}, "source": kind})
  "Snare", "MawOfNight", "PrismSplitter": s.constructs.append({"kind": kind, "x": point.x, "life": info.duration, "max_life": info.duration, "pulse": 0.0})
  "HomunculusForge":
   var types = ["BulwarkSentinel", "NeedlewingConstruct", "LureBeacon", "BombardDrone", "SalvageAutomaton"]
   var summon = types[s.rng.randi_range(0, 4)]
   s.constructs.append({"kind": summon, "x": point.x, "life": Night.SPELLS[summon].duration, "max_life": Night.SPELLS[summon].duration, "pulse": 0.0})
  "BulwarkSentinel", "NeedlewingConstruct", "LureBeacon", "BombardDrone", "SalvageAutomaton": s.constructs.append({"kind": kind, "x": point.x, "life": info.duration, "max_life": info.duration, "pulse": 0.0})
  "GoldenHaze":
   for e in s.enemies:
    if e.hp>0:e.status.GoldenHaze=2.0
   s.buffs[kind]=info.duration
  _:
   s.buffs[kind] = info.duration
   if kind == "ArcBattery" and s.turret.life > 0 and not s.turret.load.is_empty(): s.turret.shots += 4
 if kind in ["Lance", "VoidNeedle", "Chain"]: profile.single = true
 if kind in CHANNEL_BREAKERS:profile.interruptChannel=true
 if not profile.is_empty():
  potion(s, profile, kind, point)
  if s.buffs.get("EldritchMirror", 0) > 0 and kind not in Night.DATA.weather:
   var copy: Dictionary = profile.duplicate(true)
   s.delayed.append({"life": 0.2, "point": point, "profile": copy, "source": kind})
   s.buffs.EldritchMirror = 0
 followup(s, kind, point)
 s.events.append({"type": "impact", "kind": kind, "pos": point, "radius": profile.get("radius", 100)})
 return true

static func enemy_tick(s, e: Dictionary, dt: float):
 for key in ["slow_time", "bounty_time", "sleep", "confuse", "weak_time", "mark"]: e[key] = maxf(0, e[key] - dt)
 for key in e.status:
  if not key.ends_with("_power") and key not in ["armor_shred", "erosion", "brittle"]: e.status[key] = maxf(0, e.status[key] - dt)
 if e.slow_time > 0: e.slow = minf(e.slow, 1.0 - e.slow_power)
 else: e.slow_power = 0.0
 if s.buffs.get("BorrowedTime", 0) > 0: e.slow = minf(e.slow, 0.55)
 if s.buffs.get("Snowfall", 0) > 0: e.slow = minf(e.slow, 0.75); s.damage(e, dt, "Snowfall", true)
 if s.buffs.get("Heatwave", 0) > 0: s.damage(e, 2 * dt, "Heatwave", true)
 if s.buffs.get("AcidRain", 0) > 0: s.damage(e, 2 * dt, "AcidRain", true); e.status.erosion = minf(e.base_armor, e.status.get("erosion", 0) + dt * 0.5)
 if s.buffs.get("Tailwind", 0) > 0: e.x = minf(932, e.x + dt * 20)
 if s.buffs.get("EclipseGloom", 0) > 0: e.slow = minf(e.slow, 0.8)
 if s.buffs.get("MagnetStorm", 0) > 0 and e.armor > 0: e.slow = minf(e.slow, 0.6); e.x = move_toward(e.x, 580, dt * 25)
 if s.buffs.get("GoldenHaze",0)>0:e.status.GoldenHaze=2.0
 for c in s.constructs:
  var reach = 180 + (60 if s.buffs.get("TargetingLattice", 0) > 0 else 0)
  if absf(e.x - c.x) > reach: continue
  match c.kind:
   "Snare", "LureBeacon", "MawOfNight":
    e.x = move_toward(e.x, c.x, dt * 48)
    e.slow = minf(e.slow, 0.65)
    if c.kind == "MawOfNight": s.damage(e,(5+c.max_life-c.life)*dt*(1.25 if s.buffs.get("TargetingLattice",0)>0 else 1.0),c.kind,true)
   "BulwarkSentinel": e.slow = minf(e.slow, 0.45); e.x = minf(932, e.x + dt * 15)

static func tick(s, dt: float):
 var pending: Array = s.delayed.duplicate()
 s.delayed.clear()
 for d in pending:
  d.life -= dt
  if d.life <= 0:
   potion(s, d.profile, d.source, d.point)
   if d.source in Night.SPELLS:s.events.append({"type":"impact","kind":d.source,"pos":d.point,"radius":d.profile.get("radius",65)})
   if d.source=="EchoFlame":s.events.append({"type":"impact","kind":"Fire","pos":d.point,"radius":65})
  else: s.delayed.append(d)
 for key in s.buffs: s.buffs[key] = maxf(0, s.buffs[key] - dt)
 var recovery = 1.35 if s.buffs.get("BorrowedTime", 0) > 0 else 1.0
 for key in s.spell_cooldowns: s.spell_cooldowns[key] = maxf(0, s.spell_cooldowns[key] - dt * recovery)
 s.mana = minf(s.max_mana(), s.mana + dt * 1.5)
 if recovery > 1: s.cast_cooldown = maxf(0, s.cast_cooldown - dt * 0.35)
 s.pulse_clock += dt
 if s.pulse_clock >= 1.0:
  s.pulse_clock -= 1.0
  var n = 0
  for e in s.enemies:
   if e.hp <= 0: continue
   if s.buffs.get("Thundercloud", 0) > 0 and n < 3: s.damage(e, 6, "Thundercloud", true)
   if s.buffs.get("EclipseGloom", 0) > 0 and n == 0: e.sleep = 0.5
   n += 1
 for c in s.constructs:
  c.life -= dt; c.pulse -= dt
  if c.life <= 0 or c.pulse > 0: continue
  c.pulse = 2.0 if c.kind == "BombardDrone" else 1.0
  var target = {}
  var best = 180.0 + (60 if s.buffs.get("TargetingLattice", 0) > 0 else 0)
  for e in s.enemies:
   if e.hp > 0 and absf(e.x - c.x) < best: target = e; best = absf(e.x - c.x)
  if target.is_empty(): continue
  var power = 1.25 if s.buffs.get("TargetingLattice", 0) > 0 else 1.0
  if c.kind == "NeedlewingConstruct": s.damage(target, 12 * power, c.kind)
  if c.kind == "BombardDrone": s.delayed.append({"life": 0.6, "point": Vector2(target.x, target.y - 12), "profile": {"damage": 28 * power, "radius": 95}, "source": c.kind})
 s.constructs = s.constructs.filter(func(c): return c.life > 0)
