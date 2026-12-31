extends RefCounted
## Original roster roles adapted to short sieges. No named-enemy damage bonuses.
const DATA={
 "shield":{"hp":105.0,"speed":42.0,"armor":9.0,"damage":9.0,"windup":1.6,"interval":3.0,"role":"climb","mass":1.6},
 "flyer":{"hp":52.0,"speed":65.0,"armor":0.0,"damage":4.0,"windup":1.2,"interval":3.5,"role":"shoot","air":true},
 "construct":{"hp":145.0,"speed":38.0,"armor":12.0,"damage":12.0,"windup":2.0,"interval":3.5,"role":"vent","mass":2.0},
 "burrower":{"hp":62.0,"speed":78.0,"armor":0.0,"damage":8.0,"windup":1.4,"interval":2.8,"role":"burrow"},
 "summoner":{"hp":72.0,"speed":42.0,"armor":0.0,"damage":4.0,"windup":1.3,"interval":4.5,"role":"summon"},
 "siphon":{"hp":62.0,"speed":50.0,"armor":0.0,"damage":4.0,"windup":1.4,"interval":3.8,"role":"siphon"},
 "bomber":{"hp":46.0,"speed":80.0,"armor":0.0,"damage":13.0,"windup":1.2,"interval":3.0,"role":"bomb"},
 "splitter":{"hp":76.0,"speed":48.0,"armor":3.0,"damage":6.0,"windup":1.3,"interval":3.0,"role":"split"},
 "phantom":{"hp":54.0,"speed":58.0,"armor":0.0,"damage":5.0,"windup":1.3,"interval":3.5,"role":"phase"},
 "harrier":{"hp":56.0,"speed":92.0,"armor":0.0,"damage":7.0,"windup":1.0,"interval":3.0,"role":"dive","air":true},
 "spitter":{"hp":78.0,"speed":42.0,"armor":0.0,"damage":3.0,"windup":1.5,"interval":4.0,"role":"spit"}
}
const NAMES={"shield":"Shieldbearer","flyer":"Flying Gear","construct":"Clockwork Bulwark","burrower":"Burrower","summoner":"Candle Caller","siphon":"Mana Leech","bomber":"Powder Imp","splitter":"Glass Husk","phantom":"Moon Wisp","harrier":"Sky Harrier","spitter":"Vitriol Spitter"}
const NOTES={
 "shield":"Armored climber. Strip armor or interrupt its long strike; it climbs the wall approach.",
 "flyer":"Shoots from the air. Aim high; bolts, chains and turret fire can reach it.",
 "construct":"Heavy armor opens during its attack tell. Strip it early or burst during OPEN.",
 "burrower":"Burrows between attacks. Wet, control or reveal forces it up; buried direct hits are halved.",
 "summoner":"Calls two weak minions, at most twice. Interrupt CALL or seal the caster. Summoned bodies pay no gold.",
 "siphon":"Channels near the tower to steal 4 mana. Interrupt DRAIN; sleep or seals stop it.",
 "bomber":"One explosion, then gone. Kill or interrupt FUSE; Wet doubles the fuse time and halves its blast.",
 "splitter":"Splits into two weak shards on death. Save splash or chain cleanup; shards pay no gold.",
 "phantom":"PHASE halves ordinary damage. Reveal it or strike during its visible window; piercing damage still works.",
 "harrier":"Pauses before a fast dive. Interrupt DIVE or slow its approach; aim at its current height.",
 "spitter":"Spits tower corrosion from range. Wet or seals stop SPIT; interrupt before it lands. Corrosion never stacks."
}
const INTRO={2:["shield","flyer"],3:["construct","burrower"],4:["bomber","splitter"],5:["summoner","siphon"],6:["phantom"],7:["harrier","spitter"]}
const TELLS={"shoot":"SHOT","summon":"CALL","siphon":"DRAIN","bomb":"FUSE","spit":"SPIT","dive":"DIVE","charge":"CHARGE","ward":"WARD"}

# Four reinforcement slots, two per later band. These describe encounters, not player builds.
const PAIRS={
 2:["shield","flyer","shield","flyer"],
 3:["construct","burrower","shield","construct"],
 4:["bomber","splitter","shield","bomber"],
 5:["summoner","shield","siphon","splitter"],
 6:["phantom","shield","burrower","phantom"],
 7:["harrier","spitter","shield","harrier"],
 8:["summoner","splitter","spitter","bomber"],
 9:["construct","phantom","harrier","spitter"]
}
const CAPS={"summoner":1,"siphon":1,"spitter":2,"flyer":2,"harrier":2,"bomber":2}
const BRIEFS={
 1:"Groups first, runners later. Keep a bottle for the rush.",
 2:"Armor below, a flyer above. Aim at its height.",
 3:"Heavy armor opens to strike. Wet exposes burrowers; interrupt the rival.",
 4:"Dampen fuses; save splash for the bodies left by splitters.",
 5:"A caller and a leech hide behind armor. Interrupt or seal their channels.",
 6:"Reveal phased enemies; deny the rival's healing.",
 7:"Interrupt dives. Wet stops corrosion casts.",
 8:"A caller feeds the pack. Save control for the late fuse.",
 9:"Armor, phase, then air. Keep a ranged answer for the rival."
}
static func brief(day:int)->String:return BRIEFS.get(day,BRIEFS[9])

static func plan(s):
 if s.day<2:return
 var used:Array=[];var counts:Dictionary={}
 var teaching:Array=INTRO.get(s.day,[])
 for i in range(teaching.size()):
  replace_slot(s,teaching[i],2.0+i*3.0,used,counts)
 var pair:Array=PAIRS.get(s.day,PAIRS[9])
 for i in range(pair.size()):
  var kind:String=pair[i]
  # One caller and one leech per siege. Other burst threats have small fixed caps.
  if counts.get(kind,0)>=CAPS.get(kind,99):kind="shield"
  replace_slot(s,kind,[12.0,16.5,22.0,25.5][i],used,counts)
 s.schedule.sort_custom(func(a,b):return a.time<b.time)

static func replace_slot(s,kind:String,when:float,used:Array,counts:Dictionary):
 var best=-1;var distance=INF
 for i in range(s.schedule.size()):
  var entry:Dictionary=s.schedule[i]
  if i in used or entry.kind!="minion" or int(entry.time/10)!=int(when/10):continue
  if absf(entry.time-when)<distance:distance=absf(entry.time-when);best=i
 if best<0:return
 var entry:Dictionary=s.schedule[best]
 entry.kind=kind;entry.time=when
 if when>=20 and kind in ["bomber","siphon","spitter","summoner","harrier"]:entry.x=maxf(entry.x,620)
 used.append(best);counts[kind]=counts.get(kind,0)+1

static func phased(e:Dictionary)->bool:
 return maxf(e.status.get("phase",0),e.status.get("moon_veil",0))>0 and e.status.get("reveal",0)<=0

static func hidden(e:Dictionary)->bool:
 return e.role=="burrow" and e.get("buried",false) and e.wet<=0 and e.stun<=0 and e.sleep<=0 and e.confuse<=0 and e.slow_time<=0 and e.status.get("reveal",0)<=0

static func tick(s,e:Dictionary,dt:float)->bool:
 var disabled:bool=e.stun>0 or e.sleep>0 or e.confuse>0
 if e.role=="climb":
  if e.x<355:e.y=move_toward(e.y,392,dt*45)
  return false
 if e.role=="vent":
  if e.windup>=0:e.armor*=.25
  return false
 if e.role=="split":return false
 if e.role=="phase":
  e.status.phase=1.0 if fmod(s.clock+e.id*.3,4.0)<2.0 and e.status.get("reveal",0)<=0 else 0.0
  return false
 if e.role=="burrow":
  e.buried=fmod(s.clock+e.id*.4,4.5)<2.2 and e.x>s.TOWER_X+85 and not disabled and e.wet<=0 and e.slow_time<=0 and e.status.get("reveal",0)<=0
  return false
 e.role_cooldown=maxf(0,e.role_cooldown-dt)
 var sealed:bool=e.status.get("blockHealing",0)>0 and e.role in ["summon","siphon","spit"]
 if disabled or sealed or (e.role=="spit" and e.wet>0) or (e.role_state=="tell" and e.windup<0):
  s.Roles.interrupt(e,s)
  if e.role=="dive":e.y=move_toward(e.y,365,dt*80)
  return false
 if e.role_recovery>0:e.role_recovery=maxf(0,e.role_recovery-dt);return true
 if e.role_state=="charge":
  e.charge_left=maxf(0,e.charge_left-dt);e.y=move_toward(e.y,438,dt*85)
  if e.charge_left<=0 or e.x<=s.TOWER_X:e.role_state="walk";e.role_cooldown=4.0
  return false
 if e.role=="dive" and e.x<=s.TOWER_X:
  # Once landed, hand the normal attack tell back to the siege model.
  if e.role_state in ["tell","charge"]:e.windup=-1.0
  e.role_state="walk";e.y=move_toward(e.y,438,dt*85)
  return false
 if e.role=="dive":e.y=move_toward(e.y,365,dt*50)
 if e.role_state=="tell":
  e.windup-=dt*(.5 if e.role=="bomb" and e.wet>0 else 1.0)
  if e.windup>0:return true
  e.windup=-1.0;e.role_state="walk";e.role_cooldown=s.ENEMIES[e.kind].interval
  match e.role:
   "shoot":s.hurt_tower(e,s.ENEMIES[e.kind].damage)
   "summon":
    e.calls=e.get("calls",0)+1
    for offset in [-16,16]:s.spawn_queue.append({"x":e.x+offset,"y":443.0,"child":true})
   "siphon":s.mana=maxf(0,s.mana-4);s.events.append({"type":"enemy_cast","label":"-4 MANA"})
   "spit":
    s.hurt_tower(e,3);s.tower_corrosion=maxf(s.tower_corrosion,3.0)
   "bomb":
    if e.wet>0:s.Feedback.report(s,e,"blast_half")
    s.hurt_tower(e,s.ENEMIES[e.kind].damage*(.5 if e.wet>0 else 1.0));e.hp=0
   "dive":e.role_state="charge";e.charge_left=1.0
  return true
 var limit=500.0 if e.role in ["shoot","summon","siphon","spit"] else (650.0 if e.role=="dive" else s.TOWER_X+30)
 if e.role=="summon" and e.get("calls",0)>=2:return false
 if e.x<=limit:
  if e.role_cooldown<=0:
   e.role_state="tell";e.windup=s.ENEMIES[e.kind].windup
   if e.role=="bomb" and e.wet>0:
    s.Feedback.report(s,e,"fuse_slow")
  return true
 return false

static func died(s,e:Dictionary):
 if e.role=="bomb" and e.role_state=="tell":s.Feedback.report(s,e,"fuse_stop")
 if e.role=="split":
  for offset in [-15,15]:s.spawn_queue.append({"x":e.x+offset,"y":e.y,"child":true})
