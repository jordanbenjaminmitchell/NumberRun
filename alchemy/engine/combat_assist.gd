extends RefCounted
## Read-only combat guidance; no resource, timer, enemy or RNG changes.
static func bottles(s)->Array:
 var result:Array=[]
 for kind in s.POTIONS:
  if s.stock.get(kind,0)>0:result.append(kind)
 return result

static func cycle(s,current:String,direction:int)->String:
 var available=bottles(s)
 if available.is_empty():return "Spell"
 var index=available.find(current)
 if index<0:return available[0] if direction>0 else available[-1]
 return available[posmod(index+direction,available.size())]

static func pins(s,value)->Array:
 var result:Array=["Air","Earth","Acid"]
 if value is Array and value.size()==3:
  for i in range(3):
   if value[i] is String and (value[i] in s.POTIONS or value[i] in s.Night.SPELLS):
    result[i]=value[i]
 return result

static func splash(s,kind:String,point:Vector2)->Dictionary:
 var profile:Dictionary=s.POTIONS.get(kind,{})
 var radius:float=profile.get("radius",0)+s.bonuses.get("potion_radius",0)
 var targets:Array=[]
 for enemy in s.enemies:
  if enemy.hp>0 and Vector2(enemy.x,enemy.y-12).distance_to(point)<=radius:targets.append(enemy)
 var flight:float=s.bottle_flight_time()+profile.get("delay",0)
 var repeat_radius = radius * float(profile.get("repeat_growth", 1.0)) if profile.get("repeat_damage", 0) > 0 else 0.0
 var repeat_at = flight + float(profile.get("repeat_delay", 0.5)) if repeat_radius > 0 else 0.0
 return {"targets":targets,"flight":flight,"radius":radius,"repeat_radius":repeat_radius,"repeat_at":repeat_at,"label":"%d in splash now · %.2fs to impact · aim ahead"%[targets.size(),flight] if s.stock.get(kind,0)>0 else "EMPTY · Q / E for a packed bottle"}

static func turret(s)->String:
 if s.turret.life<=0:
  return "%d deployments ready.\nPress 5, then click a socket.\nDefault: one use, 10 seconds."%s.deployments_left if s.deployments_left>0 else "Deployment spent.\n%d shots fired this siege.\n%.0f turret damage dealt."%[s.turret_fired,s.stats.damage.get("Turret",0)]
 var target=s._turret_target()
 var aim="Waiting for a target in range."
 if not target.is_empty():aim="Target: "+s.ENEMY_NAMES.get(target.kind,target.kind)
 var room=maxi(0,ceili(maxf(0,s.TurretTools.firing_window(s)-maxf(0,s.turret.cooldown))/s.TurretTools.interval(s)))
 var ammo="Unloaded · throw onto turret."
 if s.turret.shots>0:ammo="%s · %d ammo\nUp to %d shots before expiry or dawn."%[s.turret.load,s.turret.shots,mini(s.turret.shots,room)]
 var coverage = "%s coverage" % s.TurretTools.SOCKETS[s.turret.pad].name
 return "%.1fs left · %s\n%s\n%s\n%s"%[s.turret.life,coverage,aim,ammo,"Expiring! Loading adds no time." if s.turret.life<=2 else "Loading never extends its life."]

static func socket_recap(s)->String:
 if s.day != s.TurretTools.TRIAL_DAY or not s.stats.has("socket_deployments"):
  return ""
 var socket = s.TurretTools.SOCKETS[s.turret.pad]
 var scribe = s.stats.get("socket_scribe_shots",0)
 var rush = s.stats.get("socket_rush_shots",0)
 var shot_summary = "%d total shots" % s.turret_fired
 if scribe > 0 or rush > 0:
  shot_summary = "%d on Scribe · %d on final rush" % [scribe,rush]
 var title = "%s turret" % socket.name if s.stats.socket_deployments == 1 else "Turrets combined"
 return "%s · %s · %.0f damage" % [title,shot_summary,s.stats.damage.get("Turret",0.0)]

static func recap(s)->String:
 var cause="";var amount=0.0
 for kind in s.stats.tower_damage:
  if s.stats.tower_damage[kind]>amount:cause=kind;amount=s.stats.tower_damage[kind]
 var damage="No tower damage taken." if cause.is_empty() else "Most tower damage: %s (%.0f)."%[s.ENEMY_NAMES.get(cause,cause),amount]
 var packed=bottles(s)
 packed.sort_custom(func(a,b):return s.stock[a]>s.stock[b])
 var names:Array=[]
 for kind in packed.slice(0,2):names.append("%s ×%d"%[s.POTIONS[kind].label,s.stock[kind]])
 var unused="Unused: "+", ".join(names)+(" + more." if packed.size()>2 else ".") if not names.is_empty() else "You used every bottle."
 var next="Next: Brew a fresh batch at the Alchemy Table."
 if not names.is_empty():next="Next siege: use a packed bottle when enemies bunch up."
 if s.hp<65:next="Next preparation: check the Shop's repair price."
 if s.phase=="defeat":
  next=defeat_tip(s,cause)
 elif not s.stats.get("cast_stops",{}).is_empty():
  var stopped:Dictionary=s.stats.cast_stops
  var roles=stopped.keys()
  roles.sort_custom(func(a,b):return stopped[a]>stopped[b])
  var total=0
  for count in stopped.values():total+=count
  var cast_names:Array[String]=[]
  for role in roles.slice(0,2):
   var tell:String="rival" if role=="rival" else s.Roster.TELLS.get(role,role)
   cast_names.append("%s ×%d"%[tell,stopped[role]])
  next="Casts stopped · %d · %s"%[total," / ".join(cast_names)]
 elif s.stats.get("armor_setup_hp", 0.0) >= 1:
  next = "Setup highlight: armor loss added %.0f health damage." % s.stats.armor_setup_hp
 elif s.stats.get("pull_followups", 0) > 0:
  next = "Setup highlight: %d enemies hit after a pull." % s.stats.pull_followups
 elif s.stats.get("setup_shatters", 0) > 0:
  next = "Setup highlight: %d brittle marks shattered." % s.stats.setup_shatters
 return damage+"\n"+unused+"\n"+next

static func defeat_tip(s,cause:String)->String:
 var tip="Keep a splash bottle for the densest group."
 if s.ENEMIES.get(cause,{}).get("armor",0)>=8:
  tip="Strip heavy armor with Acid, then follow up with spells or the turret."
 var role:String = s.ENEMIES.get(cause,{}).get("role","")
 match role:
  "bomb":tip="Save Water for FUSE. Wet slows it and halves the blast."
  "ward":tip="Stop the WARD cast with control or a recovery seal."
  "charge":tip="Strip the ram's armor or interrupt its charge."
  "spit":tip="Wet the spitter during its tell to stop corrosion."
  "dive":tip="Control the Harrier as it starts its dive."
  "burrow":tip="Wet or reveal burrowers before they reach the tower."
 if cause=="rival":
  tip="Hit the rival directly during its cast. Save splash for the escort."
 elif cause=="runner":
  tip="Keep Water for the fast pack, then throw into the slowed group."
 var bands:Array = s.stats.get("tower_damage_bands",[])
 if bands.size()==3 and bands.max()>0:
  var name:String = ["opening","middle rush","final rush"][bands.find(bands.max())]
  return "Heaviest damage in the %s. %s"%[name,tip]
 return tip
