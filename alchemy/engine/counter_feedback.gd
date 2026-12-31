extends RefCounted
## Cosmetic events only: observe state changes, never alter combat or random streams.
const DATA={
 "shattered":{"text":"BRITTLE SHATTERED","color":"c2e9ff"},
 "pull_followup":{"text":"PULL FOLLOW-UP","color":"c2e9ff"},
 "armor_followup":{"text":"ARMOR FOLLOW-UP","color":"b7ce68"},
 "steam_combo":{"text":"STEAM BOLT","color":"c2e9ff"},
 "shatter_combo":{"text":"SHATTERFREEZE","color":"c2e9ff"},
 "echo_combo":{"text":"ECHO FLAME","color":"ffad70"},
 "wet_combo":{"text":"WET → STEAM","color":"c2e9ff"},
 "ignited":{"text":"IGNITED","color":"ffad70"},
 "exposed":{"text":"EXPOSED","color":"f2d77c"},
 "interrupted":{"text":"INTERRUPTED","color":"aee3d5"},
 "call":{"text":"CALL STOPPED","color":"aee3d5"},
 "drain":{"text":"DRAIN STOPPED","color":"aee3d5"},
 "spit":{"text":"SPIT STOPPED","color":"aee3d5"},
 "dive":{"text":"DIVE BROKEN","color":"aee3d5"},
 "fuse_pause":{"text":"FUSE PAUSED","color":"aee3d5"},
 "fuse_slow":{"text":"FUSE SLOWED","color":"a5d9f5"},
 "fuse_stop":{"text":"FUSE STOPPED","color":"f2d77c"},
 "blast_half":{"text":"BLAST HALVED","color":"a5d9f5"}
}
const LIFE=1.1
const LIMIT=4
var badges:Array=[]

static func report(s,e:Dictionary,kind:String,label:String=""):
 if kind not in DATA:return
 s.Contracts.record_counter(s,e,kind)
 var last:Dictionary=e.get("feedback_times",{})
 if s.clock-float(last.get(kind,-10.0))<.8:return
 last[kind]=s.clock;e.feedback_times=last
 s.events.append({"type":"counter","kind":kind,"label":label,"enemy":e.id,"pos":Vector2(e.x,e.y+18),"target":Vector2(e.x,e.y-22)})
 if not s.stats.has("counters"):s.stats.counters={}
 s.stats.counters[kind]=s.stats.counters.get(kind,0)+1

static func before(s,e:Dictionary)->Dictionary:
 return {"protected":s.Roster.hidden(e) or s.Roster.phased(e) or (e.veiled and e.status.get("reveal",0)<=0 and e.x>=s.TOWER_X+80),"wet":e.wet>0}

static func after(s,e:Dictionary,previous:Dictionary):
 if e.hp<=0:return
 if previous.protected and not before(s,e).protected:report(s,e,"exposed")
 if not previous.wet and e.wet>0 and e.role=="bomb" and e.role_state=="tell":report(s,e,"fuse_slow")

static func interrupt(s,e:Dictionary):
 var role:String="rival" if e.kind=="rival" else e.role
 if not s.stats.has("cast_stops"):
  s.stats.cast_stops={}
 s.stats.cast_stops[role]=s.stats.cast_stops.get(role,0)+1
 var labels={"ward":"WARD STOPPED","shoot":"SHOT STOPPED","charge":"CHARGE BROKEN","rival":"RIVAL CAST STOPPED"}
 report(s,e,{"summon":"call","siphon":"drain","spit":"spit","dive":"dive","bomb":"fuse_pause"}.get(role,"interrupted"),labels.get(role,""))

func push(event:Dictionary):
 if event.get("kind","") not in DATA:return
 # Nearby simultaneous successes become one label. Repeat refreshes never inflate the count.
 for badge in badges:
  if badge.kind==event.kind and badge.get("label","")==event.get("label","") and badge.pos.distance_to(event.pos)<100 and badge.life>LIFE-.2:
   if event.enemy not in badge.ids:badge.ids.append(event.enemy)
   return
 var item=event.duplicate(true);item.life=LIFE;item.ids=[event.enemy]
 badges.append(item)
 if badges.size()>LIMIT:badges.pop_front()

func tick(dt:float):
 for badge in badges:badge.life-=maxf(0,dt)
 badges=badges.filter(func(b):return b.life>0)

func layout(reduced:bool)->Array:
 var result:Array=[]
 for badge in badges:
  var info:Dictionary=DATA[badge.kind]
  var label:String=badge.get("label","")
  if label.is_empty():
   label=info.text
  if badge.ids.size()>1:
   label+=" x%d"%badge.ids.size()
  var y=clampf(badge.pos.y-(0.0 if reduced else (1-badge.life/LIFE)*7),330,505)
  var rect=Rect2(clampf(badge.pos.x-78,240,775),y,158,22)
  # Four bounded lanes avoid piling text on one crowded position.
  for attempt in range(LIMIT):
   if not result.any(func(row):return row.rect.intersects(rect)):break
   rect.position.y-=24
  result.append({"rect":rect,"text":label,"kind":badge.kind,"target":badge.target,"color":Color(info.color),"fade":minf(1,badge.life/.25),"pulse":1-badge.life/LIFE})
 return result
