extends RefCounted
## Inventory facts and options, not a build score or simulation of victory.
const Prep=preload("res://alchemy/engine/preparation.gd")
const THREATS=[["phase","Phase"],["fuse","Fuses"],["wards","Shields"],["armor","Armor"],["recovery","Recovery"],["channel","Support casts"],["charge","Charges / dives"],["burrow","Burrowers"],["air","Airborne"]]
const SPELL_ANSWERS={"armor":["VoidNeedle"],"wards":["VoidNeedle"],"fuse":["Nova"],"burrow":["Nova"],"charge":["Lance","VoidNeedle","Chain","PortalDrop"],"channel":["Lance","VoidNeedle","Chain","PortalDrop"]}
var receipts:Array=[]
var owner=0
var night=0

static func matches(p:Dictionary,threat:String)->bool:
 match threat:
  "phase":return p.get("reveal",0)>0
  "fuse","burrow":return p.get("wet",0)>0 or (threat=="burrow" and p.get("reveal",0)>0)
  "wards":return p.get("purge",false) or p.get("shield_break",0)>0 or p.get("shield_pierce",0)>0
  "armor":return p.get("shred",0)>0 or p.get("erode",0)>0 or p.get("armor_pierce",0)>0
  "recovery":return p.get("antiheal",0)>0
  "channel":return p.get("antiheal",0)>0 or stops(p)
  "charge":return stops(p) or p.get("slow",0)>0
  "air":return p.get("chain",0)>0
 return false
static func stops(p:Dictionary)->bool:
 return p.get("interrupt",false) or p.get("stun",0)>0 or p.get("sleep",0)>0 or p.get("confuse",0)>0 or p.get("push",0)>0
static func packed(s)->Array:
 var result:Array=[]
 for kind in s.POTIONS:
  if s.stock.get(kind,0)>0:result.append({"kind":kind,"count":int(s.stock[kind]),"label":s.POTIONS[kind].label})
 return result
static func total(s)->int:
 var result=0
 for item in packed(s):result+=item.count
 return result
static func names(items:Array,limit:int=3)->String:
 var parts:Array=[]
 for item in items.slice(0,limit):parts.append("%s ×%d"%[item.label,item.count])
 if items.size()>limit:parts.append("+%d kinds"%(items.size()-limit))
 return " · ".join(parts)
static func coverage(s)->Array:
 var result:Array=[];var threats=Prep.threats(s);var bottles=packed(s)
 for pair in THREATS:
  if not threats[pair[0]]:continue
  var answers=bottles.filter(func(b):return matches(s.POTIONS[b.kind],pair[0]))
  var learned:Array=[]
  for kind in SPELL_ANSWERS.get(pair[0],[]):
   if kind in s.unlocked_spells:
    var cost=s.Magic.spell_cost(s,kind)
    learned.append("%s · %.1f mana%s"%[s.Night.SPELLS[kind].label,cost," (need more mana)" if s.mana<cost else ""])
  var fallback="Aim splash at their current height." if pair[0]=="air" else "Specialized bottles are optional; other damage still helps."
  if pair[0]=="phase":fallback="Casting exposes the Moon rival; time a direct hit." if s.route=="Moon" and s.schedule.any(func(a):return a.kind=="rival") else "Watch for exposure windows or use reveal."
  if pair[0]=="fuse":fallback="Burst damage can defeat a bomber before its fuse completes."
  if pair[0]=="armor":fallback="Armor reduces each hit; burst damage still helps."
  if pair[0]=="wards":fallback="Ordinary damage can break shields too."
  result.append({"id":pair[0],"title":pair[1],"bottles":answers,"spells":learned,"fallback":fallback})
 return result
static func control_count(s)->int:
 var count=0
 for item in packed(s):
  var p:Dictionary=s.POTIONS[item.kind]
  if stops(p) or p.get("slow",0)>0 or p.get("pull",0)>0 or p.get("rewind",0)>0 or p.get("tether",0)>0:count+=item.count
 return count
static func hint(s)->String:
 if s.hp<=65:
  for item in s.Night.SHOP:
   if item.id=="repair" and s.can_buy(item):return "Shop option: tower %.0f → %.0f HP for %dg, without using a night action."%[s.hp,minf(100,s.hp+25),s.shop_cost(item)]
 for row in coverage(s):
  if row.bottles.is_empty() and row.spells.is_empty():return row.title+": no specialist bottle packed. Explore options or use timing and damage."
 return "Your packed tools match tonight's listed traits. Timing and aim still matter."
static func fits_filter(s,kind:String,filter:String)->bool:
 if filter=="Packed":return s.stock.get(kind,0)>0
 if filter=="Tonight":return not Prep.potion_hint(s,s.POTIONS[kind]).is_empty()
 if filter=="Control":return stops(s.POTIONS[kind]) or s.POTIONS[kind].get("slow",0)>0 or s.POTIONS[kind].get("rewind",0)>0 or s.POTIONS[kind].get("tether",0)>0 or s.POTIONS[kind].get("pull",0)>0
 return true
static func snapshot(s)->Dictionary:
 return {"stock":s.stock.duplicate(),"actions":s.actions,"gold":s.gold,"hp":s.hp,"mana":s.mana,"capacity":s.max_mana(),"fate":s.fate,"deployments":s.deployments_left,"bonuses":s.bonuses.duplicate(),"spells":s.unlocked_spells.duplicate()}
func sync(s):
 if owner!=s.get_instance_id() or night!=s.day:
  receipts.clear();owner=s.get_instance_id();night=s.day
func record(s,before:Dictionary,title:String):
 sync(s)
 var parts:Array=[]
 for kind in s.POTIONS:
  var added=int(s.stock.get(kind,0)-before.stock.get(kind,0))
  if added>0:parts.append("+%d %s"%[added,s.POTIONS[kind].label])
 for pair in [["hp",s.hp,"HP"],["capacity",s.max_mana(),"max mana"],["mana",s.mana,"mana"],["fate",s.fate,"Fate"],["deployments",s.deployments_left,"deployments"]]:
  if pair[1]!=before[pair[0]]:parts.append("%.1f → %.1f %s"%[before[pair[0]],pair[1],pair[2]])
 for kind in s.unlocked_spells:
  if kind not in before.spells:parts.append("Learned "+s.Night.SPELLS[kind].label)
 var old=Prep.turret_numbers(before.bonuses);var now=Prep.turret_numbers(s.bonuses)
 for pair in [["damage","turret hit"],["range","turret range"],["life","turret seconds"],["shots","possible shots"]]:
  if old[pair[0]]!=now[pair[0]]:parts.append("%.1f → %.1f %s"%[old[pair[0]],now[pair[0]],pair[1]])
 if parts.is_empty():parts.append("Experiment recorded" if title.begins_with("Test:") else "Applied to your current run")
 var cost="Actions %d → %d · Gold %d → %d"%[before.actions,s.actions,before.gold,s.gold]
 receipts.push_front({"title":title,"detail":" · ".join(parts),"cost":cost})
 if receipts.size()>5:receipts.resize(5)

static func shop_preview(s,item:Dictionary)->String:
 var b:Dictionary=s.bonuses
 var change=""
 match item.id:
  "repair":change="HP %.1f → %.1f"%[s.hp,minf(100,s.hp+25)]
  "armor":change="Tower damage reduction %.0f%% → %.0f%%"%[100*b.get("tower_armor",0),100*minf(.6,b.get("tower_armor",0)+.12)]
  "mana":change="Mana capacity %.1f → %.1f · refill now"%[s.max_mana(),s.max_mana()+10]
  "core":change="Deployments %d → %d · this siege only"%[s.deployments_left,s.deployments_left+1]
  "range":change="Turret range %.1f → %.1fpx"%[195+b.get("turret_range",0),215+b.get("turret_range",0)]
  "rate":change="Turret interval %.2f → %.2fs"%[.78/(1+b.get("turret_haste",0)),.78/(1.1+b.get("turret_haste",0))]
  "belt":change="Bottles %d → %d · random brewable supplies"%[total(s),total(s)+2]
  "haste":change="Throw recovery %.2f → %.2fs"%[maxf(.2,.52/(1+b.get("potionHaste",0)*.1)),maxf(.2,.52/(1+(b.get("potionHaste",0)+1)*.1))]
  "planning":change="Actions tonight %d → %d"%[s.actions,s.actions+1]
  "laser":change="Every potion radius +12px · Fire %.1f → %.1fpx"%[s.POTIONS.Fire.radius+b.get("potion_radius",0),s.POTIONS.Fire.radius+b.get("potion_radius",0)+12]
  "grimoireOption":change="Read choices %d → %d"%[mini(6,3+int(b.get("offer_count",0))),mini(6,4+int(b.get("offer_count",0)))]
  "dice":change="Fate %d → %d"%[s.fate,mini(6,s.fate+1)]
 return change+" · costs %dg"%s.shop_cost(item)
