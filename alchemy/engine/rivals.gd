extends RefCounted
## Authored Fire branch: day 3, day 6 and the day-9 binding finale.
const Branches=preload("res://alchemy/engine/branch_encounters.gd")
const Moon=preload("res://alchemy/engine/moon_route.gd")
const CLAIM_ID="fire_acolyte_day3"
const SECOND_CLAIM_ID="fire_acolyte_day6"
const ANCHOR_IDS=["anchor_master_candle","anchor_deep_well","anchor_bigger_batches","anchor_random_potions","anchor_margin_reroll"]
const SECOND_ANCHOR_IDS=["anchor_extra_pages","anchor_starter_gold","anchor_extra_core","anchor_mana_regen","anchor_quick_corks"]
const CLAIM_POOLS={CLAIM_ID:ANCHOR_IDS,SECOND_CLAIM_ID:SECOND_ANCHOR_IDS,"moon_acolyte_day3":ANCHOR_IDS,"moon_acolyte_day6":SECOND_ANCHOR_IDS}
static func title(route:String)->String:return route+" Acolyte"
static func combat_hint(s)->String:
 var e:Dictionary=s.rival
 if e.is_empty() or e.hp<=0:return "Keep the tower standing until dawn."
 if e.windup>=0:
  if e.rival_hit_lock>0:return "CASTING · interrupt ready in %.1fs"%(ceilf(e.rival_hit_lock*10)/10)
  return "CASTING · hit now to interrupt"
 if s.route=="Moon":
  if s.Roster.phased(e):return "PHASE %.1fs · reveal to hit fully"%(ceilf(maxf(0,2-fmod(s.clock,4))*10)/10)
  return "EXPOSED · direct hits deal full damage"
 return "Route before dawn. The tower must survive."
static func encounter(day:int,route:String="Fire")->Dictionary:
 if route=="Moon":return Moon.encounter(day)
 if route!="Fire":return Branches.encounter(day,route)
 if day==3:return {"claim":CLAIM_ID,"hp":145.0,"tell":1.25,"cooldown":4.75,"aspects":"Fire","mending":false}
 if day==6:return {"claim":SECOND_CLAIM_ID,"hp":220.0,"tell":1.5,"cooldown":4.25,"aspects":"Fire + Poison","mending":true}
 if day==9:return {"claim":"","hp":280.0,"tell":1.75,"cooldown":4.25,"aspects":"Fire + Poison + Sun","mending":true,"sun":true}
 return {}
static func description(day:int,route:String="Fire")->String:
 var info=encounter(day,route)
 if info.get("branch_cast",false):
  var effects=[]
  for aspect in info.aspect_ids:effects.append(aspect+": "+Branches.effect_text(Branches.DATA.get(aspect,{}).get("effect",{})))
  return "Day %d: %s, %.0f HP. Arrives at 8s on the raised perch. %.2fs cast tell; hit to interrupt. Affects up to 3 unsealed allies. %s. %s %s" % [day,title(route),info.hp,info.tell,"; ".join(effects),Branches.brief(route),"Survive to bind this name." if day==9 else "Route it and survive for an unowned anchor."]
 if route=="Moon" and not info.is_empty():return "Day %d: Moon Acolyte, %d HP. Phase lasts 2s of each 4s cycle; casting exposes it. Reveal bypasses phase, direct hits interrupt. Cast: veil up to 3 unsealed allies for 2.5s%s. %s"%[day,info.hp,"; add 12 shield" if day==6 else ("; add 12 shield and advance them 24px" if day==9 else ""),"Survive to bind Moon; routing is optional." if day==9 else "Route it and survive for an anchor."]
 if info.is_empty():return "Rival encounters occur on days 3, 6 and 9. Survive day 9 to bind Fire and rewind."
 var effect="haste and +13% attack power"
 if info.mending:effect+=" plus 4 HP/s recovery for 4 seconds"
 var reward="Survive until 30s to bind Fire and rewind; routing the rival is optional for binding." if day==9 else "Route it and survive until 30s for a permanent anchor choice."
 if info.get("sun",false):effect+=" and drains up to 3 mana if any ally is buffed"
 return "Day %d: Fire Acolyte (%s), %.0f HP, arrives at 8s on a raised perch. Aim up. A %.2fs tell precedes army %s. Direct hits interrupt; control delays casting; purges remove buffs%s. %s"%[day,info.aspects,info.hp,info.tell,effect,"; recovery seals prevent healing" if info.mending else "",reward]
static func reward_day(claim:String)->int:
 return 6 if claim.ends_with("day6") else 3
static func claim_pool(claim:String)->Array:
 if claim in CLAIM_POOLS:return CLAIM_POOLS[claim]
 for route in Branches.DATA:
  if claim=="branch_%s_day3" % route:return ANCHOR_IDS
  if claim=="branch_%s_day6" % route:return SECOND_ANCHOR_IDS
 return []
static func anchor_day(id:String)->int:
 return 3 if id in ANCHOR_IDS else (6 if id in SECOND_ANCHOR_IDS else 0)
static func tick(s,e:Dictionary,dt:float):
 e.rival_hit_lock=maxf(0,e.rival_hit_lock-dt)
 if e.get("rival_moon",false):Moon.update(e,s.clock,dt)
 if e.stun>0 or e.sleep>0 or e.confuse>0:
  stop_cast(s,e)
  e.rival_cooldown=maxf(.75,e.rival_cooldown)
  return
 if e.windup>=0:
  e.windup-=dt*e.slow
  if e.windup<=0:
   if e.get("rival_moon",false):
    Moon.cast(s,e);e.windup=-1.0;e.rival_cooldown=e.rival_interval;e.moon_open=1.0;return
   if Branches.DATA.has(s.route):
    Branches.cast(s,e);e.windup=-1.0;e.rival_cooldown=e.rival_interval;return
   var count=0
   for ally in s.enemies:
    if ally==e or ally.hp<=0:continue
    ally.status.rival_fury=4.0;ally.status.rival_power=.13
    ally.status.haste=maxf(ally.status.get("haste",0),1.5)
    if e.rival_mending:ally.status.rival_mending=4.0
    count+=1
   var drained=0.0
   if e.get("rival_sun",false) and count>0:
    drained=minf(s.mana,3.0);s.mana-=drained
    s.stats.rival_mana_drained=s.stats.get("rival_mana_drained",0.0)+drained
   s.stats.rival_casts=s.stats.get("rival_casts",0)+1
   s.events.append({"type":"rival_cast","pos":Vector2(e.x,e.y-32),"count":count,"mending":e.rival_mending,"sun":e.get("rival_sun",false),"drained":drained})
   e.windup=-1.0;e.rival_cooldown=e.rival_interval
 else:
  e.rival_cooldown-=dt
  if e.rival_cooldown<=0:
   e.windup=e.rival_tell
   if e.get("rival_moon",false):e.status.phase=0
   s.events.append({"type":"rival_warning"})
static func hit(s,e:Dictionary,amount:float,direct:bool):
 s.stats.rival_damage=s.stats.get("rival_damage",0.0)+amount
 if e.hp<=0:
  s.rival_outcome="routed"
  s.events.append({"type":"rival_routed"})
 elif direct and e.windup>=0 and e.rival_hit_lock<=0:
  stop_cast(s,e)
  e.rival_cooldown=.75;e.rival_hit_lock=2.0
  if e.get("rival_moon",false):e.moon_open=1.5;e.status.phase=0
  s.events.append({"type":"rival_interrupted"})

static func stop_cast(s,e:Dictionary):
 if e.hp<=0 or e.windup<0:
  return
 e.windup=-1.0
 e.rival_cooldown=maxf(.75,e.rival_cooldown)
 s.stats.rival_interrupts=s.stats.get("rival_interrupts",0)+1
 s.Feedback.interrupt(s,e)
static func finish(s):
 if s.rival_outcome=="active" or s.rival_outcome=="waiting":s.rival_outcome="escaped"
 if s.day==9 and s.phase=="victory":
  s.pending_binding=s.route
  return
 var info=encounter(s.day,s.route)
 if not info.is_empty() and s.phase=="victory" and s.rival_outcome=="routed" and info.claim not in s.run_anchor_claims and claim_pool(info.claim).any(func(id):return id not in s.owned_anchors):
  s.pending_anchor_claim=info.claim
static func choices(s)->Array:
 if claim_pool(s.pending_anchor_claim).is_empty() or s.pending_anchor_claim in s.run_anchor_claims:return []
 return s.Night.DATA.anchors.filter(func(a):return a.id in claim_pool(s.pending_anchor_claim) and a.id not in s.owned_anchors)
