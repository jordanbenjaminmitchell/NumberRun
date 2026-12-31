extends RefCounted
static func encounter(day:int)->Dictionary:
 if day not in [3,6,9]:return {}
 var i=[3,6,9].find(day)
 return {"claim":"moon_acolyte_day%d"%day if day<9 else "","hp":[130.0,180.0,240.0][i],"tell":[1.4,1.6,1.8][i],"cooldown":4.5,"aspects":["Moon","Moon + Silver","Moon + Silver + Time"][i],"mending":false,"moon":true}
static func plan(s):
 if s.route!="Moon" or s.day<3:return
 var candidates=s.schedule.filter(func(a):return a.kind=="minion" and a.time>=12 and a.time<18)
 if not candidates.is_empty():candidates[0].kind="phantom" if s.day>=6 else "veil"
static func update(e:Dictionary,clock:float,dt:float):
 e.moon_open=maxf(0,e.get("moon_open",0)-dt)
 # Casting and a short post-interrupt window are always fully exposed.
 e.status.phase=1.0 if e.windup<0 and e.moon_open<=0 and e.stun<=0 and e.sleep<=0 and e.confuse<=0 and fmod(clock,4.0)<2.0 else 0.0
static func cast(s,e:Dictionary):
 var allies=s.enemies.filter(func(a):return a!=e and a.hp>0 and a.base_speed>0 and a.status.get("blockHealing",0)<=0)
 allies.sort_custom(func(a,b):return a.x<b.x)
 if allies.size()>3:allies.resize(3)
 for ally in allies:
  ally.status.moon_veil=2.5
  if s.day>=6:
   ally.shield+=maxf(0,12-ally.ward_shield);ally.ward_shield=maxf(ally.ward_shield,12);ally.ward_life=maxf(ally.ward_life,2.5)
  if s.day==9 and ally.x>s.TOWER_X+110:ally.x=maxf(s.TOWER_X+110,ally.x-24)
 s.events.append({"type":"moon_cast","pos":Vector2(e.x,e.y-32),"count":allies.size()})
 s.stats.moon_casts=s.stats.get("moon_casts",0)+1
