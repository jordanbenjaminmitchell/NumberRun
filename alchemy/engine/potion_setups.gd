extends RefCounted
## Select a useful follow-up, never auto-cast, add damage or consume a resource.
static func choose(s)->Dictionary:
 var living=s.enemies.filter(func(e):return e.hp>0)
 var interruption=channel_choice(s,living)
 if not interruption.is_empty():
  return interruption
 var best:Dictionary={};var score=0.0
 for condition in ["oil","wet","brittle","exposed","crowd"]:
  var prepared=living.filter(func(e):return matches(e,condition))
  if prepared.is_empty():continue
  prepared.sort_custom(func(a,b):return a.x<b.x)
  var tools:Array=["Spell"] if condition in ["brittle","exposed"] else []
  if tools.is_empty():
   for kind in s.POTIONS:
    if s.stock.get(kind,0)<=0:continue
    var p:Dictionary=s.POTIONS[kind]
    if (condition in ["oil","wet"] and p.get("ignite",false)) or (condition=="crowd" and p.damage>=s.POTIONS.Fire.damage):tools.append(kind)
  for kind in tools:
   var radius:float=s.spell_splash_radius() if kind=="Spell" else s.POTIONS[kind].radius+s.bonuses.get("potion_radius",0)
   for target in prepared.slice(0,8):
    var point=Vector2(target.x,clampf(target.y-12,306,462))
    if point.x<220 or point.x>933:continue
    var count=prepared.filter(func(e):return Vector2(e.x,e.y-12).distance_to(point)<=radius).size()
    if count==0:continue
    if condition=="crowd" and count<3:continue
    var value=count+{"oil":8,"wet":6,"brittle":5,"exposed":4,"crowd":0}[condition]
    if value<=score:continue
    score=value;best={"kind":kind,"point":point,"count":count,"condition":condition,"label":{"oil":"Oiled","wet":"Wet","brittle":"Brittle","exposed":"Revealed","crowd":"Grouped"}[condition]}
 return best

static func channel_choice(s,living:Array)->Dictionary:
 var channels=[]
 for enemy in living:
  if enemy.windup<=0 or (enemy.kind!="rival" and enemy.role_state!="tell"):
   continue
  var rate=1.0
  if enemy.kind=="rival":
   rate=maxf(.01,enemy.slow)
  elif enemy.role=="bomb" and enemy.wet>0:
   rate=.5
  var remaining=minf(enemy.windup/rate,s.WAVE_END-s.clock)
  var marked:bool=enemy.get("contract_target",false) and not s.stats.get("contract_counter_done",false)
  channels.append({"enemy":enemy,"remaining":remaining,"marked":marked})
 channels.sort_custom(func(a,b):
  if a.marked!=b.marked:
   return a.marked
  return a.remaining<b.remaining
 )
 for channel in channels:
  var enemy:Dictionary=channel.enemy
  var point=Vector2(enemy.x,clampf(enemy.y-12,306,462))
  if point.x<220 or point.x>933:
   continue
  var dampen:bool=channel.marked and enemy.get("contract_counter","")=="fuse_slow"
  var choice=_channel_tool(s,enemy,channel.remaining,dampen)
  if choice.is_empty() and not dampen and enemy.role=="bomb" and enemy.wet<=0:
   dampen=true
   choice=_channel_tool(s,enemy,channel.remaining,true)
  if choice.is_empty():
   continue
  choice.point=point
  # Potion clicks on the live socket load it. Keep the aim marker out of that zone.
  if choice.kind in s.POTIONS and s.turret.life>0 and point.distance_to(s.PADS[s.turret.pad])<35:
   choice.point.y=s.PADS[s.turret.pad].y-36
  choice.count=1
  choice.condition="channel"
  choice.label="Dampen fuse" if dampen else "Stop "+("CAST" if enemy.kind=="rival" else s.Roster.TELLS.get(enemy.role,"cast"))
  return choice
 return {}

static func _channel_tool(s,enemy:Dictionary,remaining:float,dampen:bool)->Dictionary:
 var bottle={}
 var recovery:float=maxf(0,s.cast_cooldown)
 for kind in s.stock:
  if s.stock[kind]<=0 or kind not in s.POTIONS:
   continue
  var profile:Dictionary=s.POTIONS[kind]
  var eta:float=recovery+s.bottle_flight_time()+profile.get("delay",0)
  if eta+.08>=remaining:
   continue
  var works:bool=s.Roles.can_disrupt_with_potion(enemy,profile)
  if enemy.kind=="rival":
   works=works or (profile.get("damage",0)>0 and eta>=enemy.rival_hit_lock)
  if dampen:
   works=enemy.wet<=0 and profile.get("wet",0)>0 and not works
  if works and (bottle.is_empty() or eta<bottle.eta):
   bottle={"kind":kind,"eta":eta}
 if not bottle.is_empty() and bottle.eta+.22<remaining:
  return bottle
 var spells=[] if dampen else ["Lance","VoidNeedle","Chain","PortalDrop"]
 if enemy.role=="spit" and not dampen:
  spells.append("Nova")
 for kind in spells:
  if not s.Magic.block_reason(s,kind).is_empty():
   continue
  var eta:float=recovery+(.6 if kind=="PortalDrop" else 0.0)
  if eta+.08>=remaining:
   continue
  if enemy.kind=="rival" and kind in s.Magic.CHANNEL_BREAKERS and eta<enemy.rival_hit_lock:
   continue
  return {"kind":kind,"eta":eta}
 if not dampen and recovery+.24<remaining:
  if s.bonuses.get("spellPush",0)>0 or (enemy.kind=="rival" and recovery+.16>=enemy.rival_hit_lock):
   return {"kind":"Spell","eta":recovery+.16}
 return bottle
static func matches(e:Dictionary,condition:String)->bool:
 match condition:
  "oil":return e.status.get("oil",0)>0
  "wet":return e.wet>0
  "brittle":return e.status.get("brittle",0)>0
  "exposed":return e.status.get("reveal",0)>0 and (e.kind in ["phantom","veil","burrower"] or e.get("rival_moon",false))
  "crowd":return true
 return false
