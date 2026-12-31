extends RefCounted
## Role traits own their tells. Damage type and enemy names never grant a counter bonus.
const WARD = 16.0
const WARD_RADIUS = 120.0
const WARD_LIFE = 3.0
const SEALABLE_CHANNELS = ["ward","summon","siphon","spit"]

static func initialize(e:Dictionary, info:Dictionary):
 e.ward_shield=0.0;e.ward_life=0.0
 e.role=info.get("role","");e.role_state="walk";e.role_cooldown=1.5
 e.charge_left=0.0;e.role_recovery=0.0

static func remove_shield(e:Dictionary, amount:float)->float:
 var removed=minf(e.shield,maxf(0,amount))
 # Temporary protection absorbs first; expiry must not erase the intrinsic ward.
 e.ward_shield=maxf(0,e.get("ward_shield",0)-removed)
 e.shield-=removed
 return removed

static func expire_ward(e:Dictionary,dt:float):
 e.ward_life=maxf(0,e.ward_life-dt)
 if e.ward_life<=0 and e.ward_shield>0:
  e.shield=maxf(0,e.shield-e.ward_shield);e.ward_shield=0.0

static func interrupt(e:Dictionary,s=null):
 if e.get("role_state","") not in ["tell","charge"]:return
 if s!=null and e.hp>0:s.Feedback.interrupt(s,e)
 e.role_state="walk";e.windup=-1.0;e.charge_left=0.0
 e.role_cooldown=2.4;e.role_recovery=.5

static func disrupt(s,e:Dictionary):
 if e.kind=="rival":
  s.Rivals.stop_cast(s,e)
  return
 interrupt(e,s)
 e.windup=-1.0

static func apply_channel_control(s,e:Dictionary):
 if e.hp<=0:
  return
 var hard_control:bool=e.stun>0 or e.sleep>0 or e.confuse>0
 if e.kind=="rival":
  if hard_control:
   s.Rivals.stop_cast(s,e)
  return
 if e.role_state not in ["tell","charge"]:
  return
 var sealed:bool=e.role in SEALABLE_CHANNELS and e.status.get("blockHealing",0)>0
 var corrosion_stopped:bool=e.role=="spit" and e.wet>0
 var ram_broken:bool=e.role=="charge" and e.armor<=e.base_armor*.5
 if hard_control or sealed or corrosion_stopped or ram_broken:
  interrupt(e,s)

static func can_disrupt_with_potion(e:Dictionary,profile:Dictionary)->bool:
 if profile.get("interrupt",false) or profile.get("push",0)>0 or profile.get("pull",0)>0:
  return true
 if profile.get("stun",0)>0 or profile.get("sleep",0)>0 or profile.get("confuse",0)>0:
  return true
 if profile.get("rewind",0)>0 and not e.history.is_empty():
  return true
 if profile.get("antiheal",0)>0 and e.role in SEALABLE_CHANNELS:
  return true
 if profile.get("wet",0)>0 and e.role=="spit":
  return true
 if profile.get("shred",0)>0 and e.role=="charge":
  var armor:float=e.base_armor
  if e.status.get("branchArmor",0)>0:
   armor+=e.status.get("branchArmor_power",0)
  var shred:float=maxf(profile.shred,e.status.get("armor_shred",0))
  return armor*(1.0-shred)-e.status.get("erosion",0)<=e.base_armor*.5
 return false

static func targets(s,e:Dictionary)->Array:
 var allies=s.enemies.filter(func(a):return a!=e and a.hp>0 and a.base_speed>0 and a.status.get("blockHealing",0)<=0 and Vector2(a.x,a.y).distance_to(Vector2(e.x,e.y))<=WARD_RADIUS)
 allies.sort_custom(func(a,b):return absf(a.x-e.x)<absf(b.x-e.x))
 if allies.size()>3:allies.resize(3)
 return allies

static func grant_ward(e:Dictionary):
 e.shield+=WARD-e.ward_shield
 e.ward_shield=WARD;e.ward_life=WARD_LIFE

static func tick(s,e:Dictionary,dt:float)->bool:
 # Return true while a role deliberately holds movement / ordinary attacks.
 if e.role.is_empty() or e.hp<=0:return false
 if e.role not in ["charge","ward"]:return s.Roster.tick(s,e,dt)
 e.role_cooldown=maxf(0,e.role_cooldown-dt)
 var disabled:bool=e.stun>0 or e.sleep>0 or e.confuse>0
 var broken:bool=e.role=="charge" and e.armor<=e.base_armor*.5
 var sealed:bool=e.role=="ward" and e.status.get("blockHealing",0)>0
 if disabled or broken or sealed or (e.role_state=="tell" and e.windup<0):interrupt(e,s)
 if e.role_recovery>0:
  e.role_recovery=maxf(0,e.role_recovery-dt);return true
 if disabled:return false
 if e.role_state=="tell":
  e.windup-=dt
  if e.windup<=0:
   e.windup=-1.0;e.role_cooldown=4.5
   if e.role=="charge":
    e.role_state="charge";e.charge_left=1.25
    s.stats.ram_charges=s.stats.get("ram_charges",0)+1
   else:
    var allies=targets(s,e)
    for ally in allies:grant_ward(ally)
    s.stats.ward_casts=s.stats.get("ward_casts",0)+1
    s.stats.wards_granted=s.stats.get("wards_granted",0)+allies.size()
    e.role_state="walk"
  return true
 if e.role_state=="charge":
  e.charge_left=maxf(0,e.charge_left-dt)
  if e.charge_left<=0 or e.x<=s.TOWER_X:
   e.role_state="walk";e.role_recovery=.5;return true
  return false
 if e.role_cooldown<=0 and e.x>s.TOWER_X+25:
  if (e.role=="charge" and e.x<690 and not broken) or (e.role=="ward" and not sealed and not targets(s,e).is_empty()):
   e.role_state="tell";e.windup=1.0;return true
 return false
