extends RefCounted
const Night = preload("res://alchemy/engine/night_data.gd")
static var DATA:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://alchemy/data/branches.json"))

static func brief(route:String)->String:
 if route == "Fire":return "Interrupt army buffs. Purges remove fury; seals deny recovery."
 if route == "Moon":return "Reveal protection or hit the rival during exposed casts."
 return DATA.get(route,{}).get("hint", "")

static func effect_text(effect:Dictionary)->String:
 var parts = []
 if effect.has("ward"):parts.append("%d temporary shield" % effect.ward)
 if effect.has("armor"):parts.append("%d armor for 3s" % effect.armor)
 if effect.has("mend"):parts.append("%.0f HP/s recovery for 3s" % effect.mend)
 if effect.has("haste"):parts.append("25%% haste for %.1fs" % effect.haste)
 if effect.has("advance"):parts.append("advance up to %dpx" % effect.advance)
 if effect.has("fury"):parts.append("%.0f%% attack boost for 3s" % (effect.fury*100))
 if effect.has("veil"):parts.append("phase for %.1fs" % effect.veil)
 if effect.has("regroup"):parts.append("regroup the escort")
 if effect.has("cleanse"):parts.append("clear burn and movement control")
 if effect.has("drain"):parts.append("drain up to %.1f mana" % effect.drain)
 if effect.has("corrosion"):parts.append("tower corrosion for %.1fs" % effect.corrosion)
 return ", ".join(parts)

static func encounter(day:int,route:String)->Dictionary:
 if day not in [3,6,9] or not DATA.has(route):return {}
 var tier = [3,6,9].find(day)
 var aspects:Array = DATA[route].aspects.slice(0,tier+1)
 return {"claim":"branch_%s_day%d" % [route,day] if day<9 else "", "hp":[140.0,205.0,265.0][tier],"tell":[1.45,1.65,1.85][tier],"cooldown":4.75,"aspects":" + ".join(aspects),"aspect_ids":aspects,"mending":false,"branch_cast":true}

static func family(route:String)->String:
 if route=="Fire":return "powder"
 if route=="Moon":return "phase"
 return DATA.get(route,{}).get("family","guard")

static func pacing(sim)->String:
 var descriptions={
  "guard":"An escorted approach, a close middle group, then an armored rush. Strip protection or splash around it.",
  "recovery":"Scattered approach, recovery behind the middle escort, then paired groups. Seal the support or split it away.",
  "swift":"A measured opening, staggered runners, then separated fast arrivals. Save control for the second group.",
  "phase":"An open approach, split bridge and street pressure, then alternating groups. Reveal or time the exposed windows.",
  "powder":"A steady opening, spaced specialist escorts, then a split final wave. Dampen fuses and interrupt casts before clearing bodies.",
  "gather":"Small opening groups, a crossing in the middle, then paired rushes. Group bodies where both paths meet."}
 return descriptions[family(sim.route)]

static func plan(sim):
 if sim.day<2:return
 if DATA.has(sim.route):
  var patrol:Array=DATA[sim.route].patrol
  var windows=[[12.0,18.0]] if sim.day<4 else [[12.0,18.0],[22.0,27.0]]
  for index in range(windows.size()):
   var kind=patrol[index]
   if sim.schedule.any(func(entry):return entry.kind==kind):continue
   var candidates=sim.schedule.filter(func(entry):return entry.kind=="minion" and entry.time>=windows[index][0] and entry.time<windows[index][1])
   if not candidates.is_empty():
    candidates[0].kind=kind
    # A late specialist always has approach time; never pop a fuse at the wall.
    if index==1:candidates[0].x=maxf(candidates[0].x,680.0)
 var shape=family(sim.route)
 for band in range(3):
  var bodies=sim.schedule.filter(func(entry):return entry.kind in ["minion","runner"] and int(entry.time/10)==band)
  if bodies.size()<3:continue
  var count=mini(bodies.size(),3+mini(sim.day/3,3))
  var start=maxf(band*10.0,bodies[0].time)
  for index in range(count):
   var entry=bodies[index]
   if shape=="guard":
    entry.time=minf((band+1)*10-.5,start+index*.24)
    entry.x=minf(932,maxf(entry.x, (900.0 if band<2 else 600.0)+index*9))
   elif shape=="recovery":
    entry.time=minf((band+1)*10-.5,start+int(index/2)*.7+(index%2)*.15)
   elif shape=="swift":
    entry.time=minf((band+1)*10-.5,start+index*.52)
    if band==2:entry.x=maxf(entry.x,660.0)
   elif shape=="phase":
    entry.time=minf((band+1)*10-.5,start+index*.42)
   elif shape=="powder":
    entry.x=minf(932,maxf(entry.x,(900.0 if band<2 else 550.0)+(index%3)*42))
   elif shape=="gather":
    entry.time=minf((band+1)*10-.5,start+int(index/2)*.8+(index%2)*.12)
 sim.schedule.sort_custom(func(a,b):return a.time<b.time)

static func cast(sim, rival:Dictionary):
 var info = encounter(sim.day,sim.route)
 var targets = sim.enemies.filter(func(enemy):return enemy!=rival and enemy.hp>0 and enemy.status.get("blockHealing",0)<=0)
 targets.sort_custom(func(a,b):return a.x<b.x)
 if targets.size()>3:targets.resize(3)
 if targets.is_empty():return
 for aspect in info.aspect_ids:
  # Fire and Moon retain their own authored encounters; their aspects may also
  # appear as secondary effects on another branch.
  var effect:Dictionary = DATA.get(aspect,{}).get("effect",{})
  if aspect=="Fire":effect={"fury":.13}
  if aspect=="Moon":effect={"veil":1.5}
  for enemy in targets:
   if effect.has("ward"):
    var added = maxf(0,effect.ward-enemy.ward_shield)
    enemy.shield += added
    enemy.ward_shield += added
    enemy.ward_life = maxf(enemy.ward_life,3.0)
   if effect.has("armor"):
    enemy.status.branchArmor = 3.0
    enemy.status.branchArmor_power = maxf(enemy.status.get("branchArmor_power",0),effect.armor)
   if effect.has("mend"):
    enemy.status.rival_mending = 3.0
    enemy.status.rival_heal_power = maxf(enemy.status.get("rival_heal_power",0),effect.mend)
   if effect.has("haste"):enemy.status.haste=maxf(enemy.status.get("haste",0),effect.haste)
   if effect.has("advance") and enemy.x>sim.TOWER_X+35:enemy.x=maxf(sim.TOWER_X+35,enemy.x-effect.advance)
   if effect.has("fury"):
    enemy.status.rival_fury=3.0
    enemy.status.rival_power=maxf(enemy.status.get("rival_power",0),effect.fury)
   if effect.has("veil"):enemy.status.moon_veil=maxf(enemy.status.get("moon_veil",0),effect.veil)
   if effect.has("regroup"):enemy.x=move_toward(enemy.x,targets[0].x,effect.regroup)
   if effect.has("cleanse"):
    enemy.effects.clear()
    enemy.burn=0.0
    enemy.stun=0.0
    enemy.sleep=0.0
    enemy.confuse=0.0
    enemy.slow_time=0.0
  if effect.has("drain"):sim.mana=maxf(0,sim.mana-effect.drain)
  if effect.has("corrosion"):sim.tower_corrosion=maxf(sim.tower_corrosion,effect.corrosion)
 sim.stats["branch_casts"]=sim.stats.get("branch_casts",0)+1
 sim.events.append({"type":"enemy_cast","label":sim.route+" cast · "+" + ".join(info.aspect_ids)})
