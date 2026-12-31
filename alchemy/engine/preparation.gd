extends RefCounted

static func recipe_links(s, kind:String)->String:
 var available:Array[String] = []
 var missing:Array[String] = []
 for recipe in s.Night.RECIPES:
  if recipe.id == kind:
   return "Recipe · " + " + ".join(recipe.ingredients)
  if kind not in recipe.ingredients:
   continue
  var partner:String = recipe.ingredients[1] if recipe.ingredients[0] == kind else recipe.ingredients[0]
  var link:String = s.POTIONS[recipe.id].label + " with " + partner
  if partner in s.active_essences:
   var learned:bool = s.known_recipes.get(recipe.id,false)
   available.append(link + (" · learned" if learned else " · untested"))
  else:
   missing.append("Gather "+partner+" for "+s.POTIONS[recipe.id].label)
 available.append_array(missing)
 return "Recipes · " + " / ".join(available) if not available.is_empty() else ""

static func ready_experiment(s, gathered:String="")->Dictionary:
 for recipe in s.Night.RECIPES:
  if not gathered.is_empty() and gathered not in recipe.ingredients:
   continue
  if not recipe.ingredients.all(func(kind):return kind==gathered or kind in s.active_essences):
   continue
  var pair:Array = recipe.ingredients.duplicate()
  pair.sort()
  if not s.tried_combos.has("+".join(pair)):
   return recipe
 return {}

static func brew_preview(s,kind:String)->String:
 return "Carry %d → %d bottles · actions %d → %d"%[s.stock.get(kind,0),s.stock.get(kind,0)+s.brew_output(),s.actions,maxi(0,s.actions-1)]

static func turret_numbers(b:Dictionary)->Dictionary:
 var life=10.0+b.get("turret_duration",0)
 var interval=.78/(1.0+b.get("turret_haste",0))
 return {"life":life,"interval":interval,"shots":ceili(life/interval),"damage":11+b.get("turret_damage",0),"range":195+b.get("turret_range",0)}

static func preview(s,category:String,item:Dictionary)->String:
 if category=="gather":return "Carry %d → %d %s now · unlock brewing"%[s.stock.get(item.id,0),s.stock.get(item.id,0)+2,item.id]
 var effect:Dictionary=item.effect
 if effect.has("splitBrewBonus"):return "Split batch %d → %d bottles; full batch stays %d. Basic impact +%.0f."%[s.split_brew_output(),s.split_brew_output()+int(effect.splitBrewBonus),s.brew_output(),effect.get("spellDamage",0)]
 if effect.has("potion_field_time"):return "Thrown potion fields +%.1fs. Keeps a placed field useful longer; no loaded-field effect."%effect.potion_field_time
 if effect.has("potion_radius"):return "Thrown splash radius +%.0fpx. Exact arrival counts and timings revealed."%effect.potion_radius
 if category=="turret":
  var after=s.bonuses.duplicate()
  var mapping={"damage":"turret_damage","range":"turret_range","rate":"turret_haste","duration":"turret_duration"}
  for key in effect:
   var dest=mapping.get(key,"turret_"+key);after[dest]=after.get(dest,0)+effect[key]
  var a=turret_numbers(s.bonuses);var b=turret_numbers(after);var parts:Array=[]
  for pair in [["damage","shot damage"],["life","seconds"],["shots","possible shots"]]:
   if a[pair[0]]!=b[pair[0]]:parts.append("%.0f → %.0f %s"%[a[pair[0]],b[pair[0]],pair[1]])
  if a.range!=b.range:parts.append("Both coverage edges +%.0f → +%.0fpx"%[a.range-195,b.range-195])
  if parts.is_empty():parts.append("%ds · up to %d shots with continuous targets"%[b.life,b.shots])
  elif a.shots!=b.shots:parts.append("with continuous targets")
  return " · ".join(parts)
 if effect.has("unlockSpell"):return "Mana capacity %d → %d · refill now"%[s.max_mana(),s.max_mana()+20]
 if effect.has("unlockEssence"):
  var kind=effect.unlockEssence
  return "Carry %d → %d %s now · unlock brewing"%[s.stock.get(kind,0),s.stock.get(kind,0)+int(effect.get("grantEssence",0)),kind]
 if effect.has("brewOutput"):return "Every brew %d → %d bottles · %s"%[s.brew_output(),s.brew_output()+int(effect.brewOutput),"brew with your next action" if s.actions>1 else "pays off next night"]
 if effect.has("maxMana"):return "Mana capacity %d → %d · refill now"%[s.max_mana(),s.max_mana()+effect.maxMana]
 if effect.has("startTurretCore"):return "Deployments %d → %d · second placement after expiry"%[s.deployments_left,s.deployments_left+effect.startTurretCore]
 if effect.has("rerolls"):return "Fate %d → %d · rerolls cost no action"%[s.fate,mini(6,s.fate+int(effect.rerolls))]
 if effect.has("spellDamage"):
  var before=9+s.bonuses.get("spellDamage",0)+s.bonuses.get("spell_damage",0)
  var after=before+effect.spellDamage
  if effect.has("spellSplashRadius"):
   return "Hit %.0f → %.0f · splash %.1f → %.1f. Splash radius %.0f → %.0fpx."%[before,after,before*.5,after*.5,s.spell_splash_radius(),s.spell_splash_radius(effect.spellSplashRadius)]
  return "Basic impact %.1f → %.1f · splash %.1f → %.1f before armor"%[before,after,before*.5,after*.5]
 if effect.has("freeComboTest"):return "First experiment each night: 1 → 0 actions"
 return "Active this siege and every later night this run"

static func threat_strip(s)->String:
 var t=threats(s);var labels:Array=[]
 for pair in [["armor","Armor"],["air","Air"],["channel","Channels"],["phase","Phase"],["fuse","Fuses"],["charge","Charges"]]:
  if t[pair[0]]:labels.append(pair[1])
 return "Tonight: "+(" · ".join(labels) if not labels.is_empty() else "Crowds and runners")
## Pure forecast-based explanations: never reroll offers or spend a resource.
static func threats(s)->Dictionary:
 var found={"armor":false,"wards":false,"recovery":false,"charge":false,"air":false,"channel":false,"phase":false,"fuse":false,"spit":false,"burrow":false,"rival_buffs":false}
 for arrival in s.schedule:
  var info:Dictionary=s.ENEMIES[arrival.kind]
  found.armor=found.armor or info.armor>0
  found.wards=found.wards or info.get("shield",0)>0 or info.get("role","")=="ward"
  found.recovery=found.recovery or info.get("regen",0)>0 or info.get("shield_regen",0)>0 or info.get("heal_aura",0)>0 or info.get("role","")=="ward"
  found.charge=found.charge or info.get("role","") in ["charge","dive"]
  found.air=found.air or info.get("air",false)
  found.channel=found.channel or info.get("role","") in s.Roles.SEALABLE_CHANNELS
  found.phase=found.phase or info.get("role","")=="phase"
  found.fuse=found.fuse or info.get("role","")=="bomb"
  found.spit=found.spit or info.get("role","")=="spit"
  found.burrow=found.burrow or info.get("role","")=="burrow"
 if s.schedule.any(func(arrival):return arrival.kind=="rival"):
  var encounter:Dictionary = s.Rivals.encounter(s.day,s.route)
  found.recovery = found.recovery or encounter.get("mending",false)
  if s.route=="Moon":
   found.phase=true
   found.wards=found.wards or s.day>=6
  found.rival_buffs = s.route in ["Fire","Moon"]
  for aspect in encounter.get("aspect_ids",[]):
   var effect:Dictionary = s.Rivals.Branches.DATA.get(aspect,{}).get("effect",{})
   found.armor = found.armor or effect.has("armor")
   found.wards = found.wards or effect.has("ward")
   found.recovery = found.recovery or effect.has("mend")
   found.phase = found.phase or effect.has("veil") or aspect=="Moon"
   found.rival_buffs = found.rival_buffs or aspect in ["Fire","Moon"] or effect.keys().any(func(key):return key in ["armor","ward","mend","veil","haste","fury"])
 return found
static func potion_hint(s,p:Dictionary)->String:
 var t=threats(s);var notes:Array=[]
 # Immediate mechanical counters take precedence over generic damage hints.
 if t.fuse and p.get("wet",0)>0:notes.append("Wet slows fuses and halves their blast")
 if t.spit and p.get("wet",0)>0:notes.append("Wet stops corrosion casts")
 if t.phase and p.get("reveal",0)>0:notes.append("reveal removes phase protection before this hit")
 if t.burrow and (p.get("wet",0)>0 or p.get("reveal",0)>0):notes.append("exposes burrowers before this hit")
 if t.channel and p.get("antiheal",0)>0:notes.append("seals support channels")
 if t.armor and (p.get("erode",0)>0 or p.get("shred",0)>0):notes.append("erodes approaching armor")
 elif t.armor and p.get("armor_pierce",0)>0:notes.append("pierces approaching armor")
 if t.wards and (p.get("purge",false) or p.get("shield_break",0)>0):notes.append("strips approaching shields")
 elif t.wards and p.get("shield_pierce",0)>0:notes.append("bypasses approaching shields")
 if t.rival_buffs and p.get("purge",false):notes.append("purges rival buffs")
 if t.recovery and p.get("antiheal",0)>0:notes.append("seals enemy recovery and ward renewal")
 if t.charge:
  if p.get("interrupt",false) or p.get("push",0)>0 or p.get("stun",0)>0 or p.get("sleep",0)>0 or p.get("confuse",0)>0:notes.append("can interrupt a charge")
  elif p.get("slow",0)>0:notes.append("shortens charge travel")
 if t.channel and p.get("antiheal",0)<=0 and (p.get("interrupt",false) or p.get("stun",0)>0 or p.get("sleep",0)>0 or p.get("confuse",0)>0 or p.get("push",0)>0):notes.append("interrupts support channels")
 if t.air and p.get("chain",0)>0:notes.append("chains can bridge enemy heights")
 if notes.size()>2:notes.resize(2)
 return "Tonight: "+"; ".join(notes)+"." if not notes.is_empty() else ""
static func offer_hint(s,category:String,item:Dictionary)->String:
 if category=="gather":return potion_hint(s,s.POTIONS[item.id])
 var e:Dictionary=item.effect;var t=threats(s)
 if category=="read":
  if e.get("spellPush",0)>0 and t.charge:return "Tonight: basic-spell pushes can break a charge."
  if e.get("brewOutput",0)>0:return "Every later brew this run gains %d extra bottle(s). "%int(e.brewOutput)+("You can use your remaining action to brew tonight." if s.actions>1 else "With your last action, brew output starts paying off next night.")
  if e.get("spellSlow",0)>0 and t.charge:return "Tonight: basic-spell slows shorten charge travel."
 if category=="turret":
  if e.get("puncture",0)>0 and t.armor:return "Tonight: repeated turret hits erode armor. Keep armored threats in range."
  if e.get("duration",0)>0:return "After choosing: %.0fs per deployment. Place early enough to use it; dawn still ends combat."%(10+s.bonuses.get("turret_duration",0)+e.duration)
  if e.get("slow",0)>0:return "Slows a crossing group so your throws can catch it. Place where enemies stay in reach."
  if e.get("range",0)>0:return "Wider socket coverage; long shots gain damage. Compare the crossing windows before placing."
  if e.get("rate",0)>0:return "More shots within the same lifetime. Loaded ammunition is used faster too."
  if e.get("poison",0)>0:return "Repeated hits build acid vulnerability. Keep durable targets in the chosen span."
  if e.get("overcharge",0)>0:return "Load a useful status potion. Throw field, healing and resource potions for their full effect."
 return ""
