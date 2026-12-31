extends RefCounted
## Soft relevance, never a prescribed strategy. Evaluation is pure; only draw uses RNG.
const Prep=preload("res://alchemy/engine/preparation.gd")

static func eligible(s,page:Dictionary)->bool:
 var e:Dictionary=page.effect
 if page.id in s.pages:return false
 if e.get("unlockSpell","") in s.unlocked_spells or e.get("unlockEssence","") in s.active_essences:return false
 if e.size()==1:
  if e.has("scouting") and s.bonuses.get("scouting",0)>0:return false
  if e.has("freeComboTest") and s.bonuses.get("freeComboTest",0)>0:return false
  if e.has("rerolls") and s.fate>=6:return false
 return true

static func family(page:Dictionary)->String:
 var e:Dictionary=page.effect
 if e.has("unlockSpell"):return "formula"
 if e.has("unlockEssence"):return "essence"
 if e.has("brewOutput") or e.has("potionHaste") or e.has("freeComboTest") or e.has("splitBrewBonus") or e.has("potion_field_time") or e.has("potion_radius"):return "alchemy"
 if e.has("startTurretCore"):return "turret"
 return "spell"

static func evaluate(s,page:Dictionary)->Dictionary:
 var e:Dictionary=page.effect;var t=Prep.threats(s)
 var result={"score":0.0,"reasons":[],"warning":""}
 var wet:Array=[];var burning:Array=[];var bottles=0
 for kind in s.POTIONS:
  var packed=s.stock.get(kind,0)>0
  if packed:bottles+=s.stock[kind]
  if not packed and not (s.actions>1 and s.can_brew(kind)):continue
  var p:Dictionary=s.POTIONS[kind]
  var supply=kind+(" bottles" if packed else " (brewable)")
  if p.get("wet",0)>0 or p.get("slow",0)>0:wet.append(supply)
  if p.get("burn",0)>0 or p.get("ignite",false):burning.append(supply)
 var spell=e.get("unlockSpell","")
 if e.get("shatterDamage",0)>0 and (not wet.is_empty() or s.bonuses.get("spellSlow",0)>0):
  add(result,5,"Your slow/Wet effects enable this page's +8 basic-hit damage." if wet.is_empty() else wet[0]+" can set up its +8 basic-hit damage.")
 if e.get("spellBurn",0)>0 and s.bonuses.get("spellBurn",0)==0 and s.bonuses.get("spellSlow",0)>0:
  add(result,6,"Completes Steam Bolt with your current basic-spell slow.")
 elif e.get("spellSlow",0)>0 and s.bonuses.get("spellSlow",0)==0 and s.bonuses.get("spellBurn",0)>0:
  add(result,6,"Completes Steam Bolt with your current basic-spell burn.")
 var synergy=s.Synergies.offer_hint(s,page.id)
 if not synergy.is_empty():add(result,6,synergy)
 if e.get("bruiserSpell",0)>0 and t.armor:add(result,4,"Tonight's armor gives this basic-spell armor counter a target.")
 if (e.get("spellPush",0)>0 or e.get("spellSlow",0)>0) and t.charge:add(result,3,"Tonight's charging enemies can be disrupted by this control.")
 if e.get("brewOutput",0)>0:
  add(result,3,"Each later brew this run makes %d extra bottle(s)."%int(e.brewOutput))
  if s.actions<=1:result.warning="Last action: the extra brew output starts next night."
 if e.get("potionHaste",0)>0 and bottles>=4:add(result,3,"You have %d packed bottles to benefit from faster throwing."%bottles)
 if e.get("splitBrewBonus",0)>0:
  add(result,3,"A split brew gains %d bottle; full brews and experiments keep their usual yield."%int(e.splitBrewBonus))
  if s.actions<=1:result.warning="Last action: split-batch yield starts next night."
 if e.get("potion_field_time",0)>0:
  var fields=[]
  for kind in s.POTIONS:
   if s.POTIONS[kind].get("field_time",0)>0 and (s.stock.get(kind,0)>0 or (s.actions>1 and s.can_brew(kind))):fields.append(kind)
  if not fields.is_empty():add(result,4,"%s can leave its field active for an extra %.1fs."%[s.POTIONS[fields[0]].label,e.potion_field_time])
  else:result.warning="Needs a thrown field potion, such as Steam. Loading does not create fields."
 if e.get("potion_radius",0)>0 and bottles>0:add(result,3,"Wider throws help cover moving groups and different heights.")
 if e.get("freeComboTest",0)>0:
  var untested=false
  for recipe in s.Night.RECIPES:
   var pair:Array=recipe.ingredients.duplicate();pair.sort()
   if pair.all(func(k):return k in s.active_essences) and not s.tried_combos.has("+".join(pair)):untested=true
  if untested:add(result,4,"You have an untested recipe pair available; the first test each night can be free.")
 if e.get("lanceDamage",0)>0 or e.get("lanceDiscount",0)>0 or e.get("lanceBurn",0)>0:
  if s.bonuses.get("lanceDamage",0)+s.bonuses.get("lanceDiscount",0)+s.bonuses.get("lanceBurn",0)>0:add(result,3,"Improves the Mana Lance you have already invested in.")
 if e.get("maxMana",0)>0 or e.get("manaOnKill",0)>0:
  if s.unlocked_spells.size()>1:add(result,3,"Supports your %d learned mana spells."%s.unlocked_spells.size())
 if e.get("startTurretCore",0)>0 and not s.mods.is_empty():add(result,4,"Your %d turret modifications also apply to the extra deployment."%s.mods.size())
 if spell in ["ArcBattery","OverclockPrism","TargetingLattice"]:
  if not s.mods.is_empty():add(result,4,"Supports the turret you have already upgraded.")
  if spell=="TargetingLattice" and s.unlocked_spells.any(func(k):return k in ["PrismSplitter","MawOfNight","NeedlewingConstruct","BombardDrone","HomunculusForge"]):add(result,4,"Your learned constructs benefit from its damage and range.")
  result.warning="Deploy your turret before casting this spell." if spell!="TargetingLattice" else "Requires a deployed turret or a living construct."
 if spell=="VoidNeedle" and (t.armor or t.wards):add(result,4,"Tonight's armor and/or shields can be bypassed by this narrow shot.")
 if spell in ["AcidRain","MagnetStorm"] and t.armor:add(result,4,"Tonight includes armored targets for this weather effect.")
 if spell in ["Nova","Snare","PortalDrop","BorrowedTime","MawOfNight","BulwarkSentinel","LureBeacon"] and t.charge:add(result,3,"Its control can slow or interrupt tonight's charging enemies.")
 if spell=="Heatwave" and (not burning.is_empty() or s.bonuses.get("spellBurn",0)>0):add(result,4,"Strengthens burn damage from your available tools.")
 if spell=="EldritchMirror" and s.unlocked_spells.any(func(k):return k in ["Nova","Chain","VoidNeedle","HexRay"]):add(result,4,"Repeats one of your learned direct spells at full strength.")
 if spell in ["EchoOrb","PrismSplitter","SoulTithe"] and s.bonuses.get("spellCooldown",0)>0:add(result,3,"Your faster basic casts provide more follow-up opportunities.")
 if spell=="GildedPact":result.warning="Risk: enemies move 12% faster for 8s. Doubles base bounties, not other bonuses."
 if spell=="SoulTithe":result.warning="Spell hits claim enemies for 3s; any tool can finish them for +4 mana and +2 gold."
 if spell=="GoldenHaze":result.warning="Any kill of a marked enemy pays +2 gold. Marks linger for 2s."
 if spell=="SalvageAutomaton":result.warning="Place near your kill zone: deaths within 220px pay +2 gold and repair 1 HP."
 if spell=="BastionField":result.warning="Absorbing tower damage also spends mana; keep a reserve after casting."
 if e.has("unlockEssence"):
  var essence:String=e.unlockEssence
  var hint=Prep.potion_hint(s,s.POTIONS[essence])
  if not hint.is_empty():add(result,3,hint)
  result.warning="Packs %d trial bottles now, even on your last action. Full batches need a separate brew."%int(e.get("grantEssence",0))
  for recipe in s.Night.RECIPES:
   if essence in recipe.ingredients and s.known_recipes.get(recipe.id,false) and recipe.ingredients.all(func(k):return k==essence or k in s.active_essences):
    add(result,4,"Makes your known %s recipe brewable."%recipe.id);break
 return result

static func add(result:Dictionary,score:float,reason:String):
 result.score+=score
 if reason not in result.reasons:result.reasons.append(reason)

static func hint(s,page:Dictionary)->String:
 var info=evaluate(s,page);var reasons:Array=info.reasons.duplicate()
 if reasons.size()>2:reasons.resize(2)
 if not info.warning.is_empty():reasons.append(info.warning)
 return "\n".join(reasons)

static func draw(s,pool:Array,picked:Array)->Dictionary:
 if pool.is_empty():return {}
 # One unweighted exploration slot per three offers; every eligible page can appear.
 if picked.size()%3==1:return pool.pop_at(s.offer_rng.randi_range(0,pool.size()-1))
 # The third slot adds a different type of decision whenever one remains.
 var fresh=pool.any(func(page):return not picked.any(func(p):return family(p)==family(page)))
 var candidates:Array=[];var weights:Array=[];var total=0.0
 for i in range(pool.size()):
  if picked.size()%3==2 and fresh and picked.any(func(p):return family(p)==family(pool[i])):continue
  var score:float=evaluate(s,pool[i]).score
  if picked.is_empty() and score<=0:continue
  var weight=1+minf(8,score)
  if picked.any(func(p):return family(p)==family(pool[i])):weight*=.5
  candidates.append(i);weights.append(weight);total+=weight
 if candidates.is_empty():return pool.pop_at(s.offer_rng.randi_range(0,pool.size()-1))
 var roll=s.offer_rng.randf()*total
 for i in range(candidates.size()):
  roll-=weights[i]
  if roll<=0:return pool.pop_at(candidates[i])
 return pool.pop_at(candidates[-1])

static func turret_family(item:Dictionary)->String:
 var effect:Dictionary=item.effect
 if effect.has("slow") or effect.has("poison"):return "control"
 if effect.has("duration") or effect.has("range"):return "coverage"
 return "impact"

static func draw_turret(s,pool:Array,picked:Array)->Dictionary:
 # Prefer a different function, while keeping all remaining mods eligible.
 var candidates:Array=[]
 for i in range(pool.size()):
  if not picked.any(func(p):return turret_family(p)==turret_family(pool[i])):candidates.append(i)
 if candidates.is_empty():
  for i in range(pool.size()):candidates.append(i)
 return pool.pop_at(candidates[s.offer_rng.randi_range(0,candidates.size()-1)])
