extends RefCounted
const Prep=preload("res://alchemy/engine/preparation.gd")
const TRIAL_DAY = 4
const SOCKETS = [
 {"name":"Rear", "left":-195.0, "right":65.0, "job":"Cover the tower and the last rush."},
 {"name":"Middle", "left":-135.0, "right":140.0, "job":"Cover the crossing between both groups."},
 {"name":"Forward", "left":-20.0, "right":195.0, "job":"Favor support enemies behind the escort."}
]

static func bounds(s, pad:int)->Vector2:
 var x:float = s.PADS[pad].x
 var extra = reach(s) - 195.0
 return Vector2(x + SOCKETS[pad].left - extra, x + SOCKETS[pad].right + extra)

static func target_priority(s, pad:int, enemy:Dictionary)->int:
 if s.prefer_marked_targets and enemy.status.get("turretVulnerable",0) > 0:
  return 2
 if pad == 2 and enemy.role in ["ward","summon","siphon"]:
  return 1
 return 0

static func add_trial_patrol(s):
 if s.day != TRIAL_DAY:
  return
 var candidates = s.schedule.filter(func(entry):return entry.kind == "minion" and entry.time >= 10.0 and entry.time < 20.0)
 candidates.sort_custom(func(a,b):return absf(a.time-13.0) < absf(b.time-13.0))
 if candidates.size() < 3:
  return
 candidates[0].kind = "scribe"
 candidates[0].time = 12.8
 candidates[0].x = 910.0
 candidates[0].socket_trial = "scribe"
 for index in range(1, 3):
  candidates[index].time = 12.45
  candidates[index].x = 789.0 + 18.0 * (index-1)
 s.schedule.sort_custom(func(a,b):return a.time < b.time)

## Estimate an unimpeded approach. Live targeting still checks concealment and control.
static func entry_window(s, pad:int, entry:Dictionary)->Vector2:
 var span = bounds(s, pad)
 var x:float = entry.x
 var speed:float = s.ENEMIES[entry.kind].speed
 if x < span.x or span.y < s.TOWER_X:
  return Vector2(-1, -1)
 if speed <= 0.0:
  return Vector2(entry.time, s.WAVE_END) if x <= span.y else Vector2(-1,-1)
 var arrival = float(entry.time) + maxf(0.0, x-span.y) / speed
 var departure = s.WAVE_END if span.x <= s.TOWER_X else minf(s.WAVE_END, float(entry.time) + (x-span.x)/speed)
 return Vector2(arrival, departure) if arrival < departure else Vector2(-1,-1)

static func trial_forecast(s, pad:int, start:float=-1.0)->String:
 var scribe_at = -1.0
 var rush_at = -1.0
 var end = s.WAVE_END if start < 0.0 else minf(s.WAVE_END, start+10.0+s.bonuses.get("turret_duration",0))
 for index in range(s.next_spawn, s.schedule.size()):
  var entry = s.schedule[index]
  var scribe = entry.get("socket_trial", "") == "scribe"
  if not scribe and entry.time < 20.0:
   continue
  var window = entry_window(s, pad, entry)
  if window.x < 0 or window.x >= end or window.y <= start:
   continue
  var arrival = maxf(window.x,start)
  if scribe:
   scribe_at = arrival
  elif rush_at < 0 or arrival < rush_at:
   rush_at = arrival
 var parts = []
 if scribe_at >= 0.0: parts.append("Scribe ~%.1fs" % scribe_at)
 if rush_at >= 0.0: parts.append("Final rush ~%.1fs" % rush_at)
 return " · ".join(parts) if not parts.is_empty() else "No forecast Scribe or final rush in reach during this window"
static func interval(s)->float:
 return .78/(1+s.bonuses.get("turret_haste",0)+(.25 if s.buffs.get("ArcBattery",0)>0 else 0)+(.6 if s.buffs.get("OverclockPrism",0)>0 else 0))
static func reach(s)->float:return 195+s.bonuses.get("turret_range",0)+(60 if s.buffs.get("TargetingLattice",0)>0 else 0)
static func firing_window(s)->float:
 return minf(maxf(0,s.turret.life),maxf(0,s.WAVE_END-s.clock))

static func crossings(s,pad:int,start:float,duration:float)->Dictionary:
 var count=0;var next_at=INF;var next_kind=""
 var end=minf(s.WAVE_END,start+duration)
 if start>=end:return {"count":0,"at":-1.0,"kind":""}
 for i in range(s.next_spawn,s.schedule.size()):
  var entry=s.schedule[i];var window=entry_window(s,pad,entry)
  if window.x<0 or window.x>=end or window.y<=start:continue
  count+=1
  var arrival=maxf(start,window.x)
  if arrival<next_at:next_at=arrival;next_kind=entry.kind
 return {"count":count,"at":next_at if count>0 else -1.0,"kind":next_kind}

static func planning_brief(s,pad:int)->String:
 var life=10.0+s.bonuses.get("turret_duration",0)
 var opening=crossings(s,pad,0,life);var rush=crossings(s,pad,20,life)
 return "%s · %s\nOpening ~%d planned crossings · final rush ~%d. %.0fs per deployment."%[SOCKETS[pad].name,SOCKETS[pad].job,opening.count,rush.count,life]

static func placement_hint(s,pad:int)->Dictionary:
 var life=10.0+s.bonuses.get("turret_duration",0)
 var end=minf(s.WAVE_END,s.clock+life);var target=s._turret_target(pad)
 var now="no target now" if target.is_empty() else "now: "+s.ENEMY_NAMES.get(target.kind,target.kind)
 var next=crossings(s,pad,s.clock,life)
 var forecast="No further planned crossings in this window."
 if next.count>0:forecast="Next: %s ~%.1fs."%[s.ENEMY_NAMES.get(next.kind,next.kind),next.at]
 return {"title":"%s · %.1f-%.1fs · %s"%[SOCKETS[pad].name,s.clock,end,now],"detail":SOCKETS[pad].job+" "+forecast}

static func load_preview(s,kind:String)->Dictionary:
 var next_kind=kind
 if s.turret.shots>0 and s.turret.load!=kind:
  for recipe in s.Night.RECIPES:
   if s.turret.load in recipe.ingredients and kind in recipe.ingredients:next_kind=recipe.id;break
 var mixed=next_kind!=kind
 var shots=mini(18+int(s.bonuses.get("loaded_shots",0)),s.turret.shots+(10 if mixed else 8)+int(s.bonuses.get("loaded_shots",0)))
 var window=firing_window(s)
 var capacity=maxi(0,ceili(maxf(0,window-maxf(0,s.turret.cooldown))/interval(s)))
 return {"kind":next_kind,"shots":shots,"usable":mini(shots,capacity),"life":s.turret.life,"window":window}

static func loading_hint(s,kind:String)->Dictionary:
 if s.stock.get(kind,0)<=0:return {"title":"EMPTY · "+s.POTIONS[kind].label,"detail":"Choose a stocked bottle before loading or throwing."}
 var info=load_preview(s,kind)
 var p=s.POTIONS[kind];var thrown="full splash"
 if p.get("field_time",0)>0:thrown+=" + field"
 elif p.get("heal",0)>0 or p.get("heal_kill",0)>0:thrown+=" + healing"
 elif p.get("mana",0)>0 or p.get("refund",0)>0:thrown+=" + spell resources"
 var detail="Throw: %s. Load: focused shorter effects; timer unchanged."%thrown
 if info.usable==0:detail="No loaded shot fits before expiry or dawn. Throw this bottle instead."
 return {"title":"Load %s · %d ammo · up to %d shots in %.1fs"%[s.POTIONS[info.kind].label,info.shots,info.usable,info.window],"detail":detail}
static func behaviors(s)->String:
 var parts:Array=[]
 for pair in [["puncture","pierces a line"],["fork","fork every 4th"],["chillPulse","chill every 3rd"],["poison","acid focus"],["longshot","long shots"],["loadedSplash","loaded splash"]]:
  if s.bonuses.get("turret_"+pair[0],0)>0:parts.append(pair[1])
 return " · ".join(parts) if not parts.is_empty() else "Marks first · leaves unmarked sleepers"
static func pierce(s,target:Dictionary,amount:float,pos:Vector2):
 if s.bonuses.get("turret_puncture",0)<=0:return
 var muzzle=pos+Vector2(0,-20);var hit=Vector2(target.x,target.y-20)
 var direction=(hit-muzzle).normalized();var nearest:Dictionary={};var distance=INF
 for e in s.enemies:
  if e==target or e.hp<=0:continue
  var offset=Vector2(e.x,e.y-20)-hit;var along=offset.dot(direction)
  if along>0 and along<=100 and absf(offset.cross(direction))<18 and along<distance:nearest=e;distance=along
 if not nearest.is_empty():
  s.damage(nearest,amount*.35,"Turret")
  s.events.append({"type":"turret_link","kind":"pierce","from":hit,"pos":Vector2(nearest.x,nearest.y-20)})
