extends RefCounted
## Replace ordinary bodies in the middle rush. Authored specialist slots stay intact.
const OPTIONS = [
 {"id":"armored", "title":"Armor convoy", "units":["shield", "bruiser"], "gold":28, "trait":"armor",
  "hint":"Strip armor with Acid, or use your splash to clear the escort first."},
 {"id":"recovery", "title":"Recovery patrol", "units":["healer", "regenerator"], "gold":30, "trait":"recovery",
  "hint":"Focus the Mender or bring a recovery seal such as Salt."},
 {"id":"air", "title":"Air raid", "units":["flyer", "harrier"], "gold":28, "trait":"air",
  "hint":"Aim higher with your free spell or Mana Lance. Control the diving Harrier."},
 {"id":"powder", "title":"Powder escort", "units":["bomber", "runner"], "gold":26, "trait":"fuse",
  "hint":"Wet the bomber to slow its fuse, then clear the escort before it closes in."}
]
const COUNTER_OPTIONS = [
 {"id":"dampen_fuse", "title":"Dampen the fuse", "units":["bomber"], "gold":22, "trait":"fuse",
  "counter":"fuse_slow", "goal":"Slow the marked bomber's lit fuse with Wet.",
  "hint":"Keep Water for the FUSE tell. A bomber that lights its fuse while already Wet also counts."},
 {"id":"break_ward", "title":"Break the ward", "units":["scribe"], "gold":24, "trait":"channel",
  "counter":"interrupted", "goal":"Interrupt the marked Scribe during its WARD cast.",
  "hint":"Hit during WARD with Mana Lance, Salt or a control potion."},
 {"id":"open_armor", "title":"Open the armor", "units":["shield"], "gold":24, "trait":"armor",
  "counter":"armor_followup", "goal":"Strip the marked Shieldbearer's armor, then land a spell or turret hit.",
  "hint":"Acid opens a window for a follow-up. The second hit must benefit from the removed armor."}
]

static func offer(sim)->Dictionary:
 var choices = offers(sim)
 return {} if choices.is_empty() else choices[0]

static func offers(sim)->Array:
 if sim.day < 4:
  return []
 var index = posmod(sim.seed_value + sim.day, OPTIONS.size())
 return [OPTIONS[index], OPTIONS[(index + 1) % OPTIONS.size()], COUNTER_OPTIONS[(sim.day - 4) % COUNTER_OPTIONS.size()]]

static func active(sim)->Dictionary:
 for contract in offers(sim):
  if contract.id == sim.night_contract:
   return contract
 return {}

static func apply(sim):
 var contract = active(sim)
 if contract.is_empty():
  return
 var candidates = sim.schedule.filter(func(entry):return entry.kind == "minion" and entry.time >= 12.0 and entry.time < 20.0)
 for index in range(mini(candidates.size(), contract.units.size())):
  candidates[index].kind = contract.units[index]
  candidates[index].contract_target = true
  if contract.has("counter"):
   candidates[index].contract_counter = contract.counter
  if index == 0:
   candidates[index].contract_title = contract.title

static func goal(contract:Dictionary)->String:
 return contract.get("goal","Defeat both marked enemies.")

static func record_counter(sim, enemy:Dictionary, counter:String):
 if sim.phase!="siege" or sim.night_contract.is_empty() or not enemy.get("contract_target",false):
  return
 if enemy.get("contract_counter","") != counter or sim.stats.get("contract_counter_done",false):
  return
 sim.stats.contract_counter_done = true
 sim.events.append({"type":"contract_counter_done"})

static func completed(sim, contract:Dictionary)->bool:
 if contract.is_empty():
  return false
 if contract.has("counter"):
  return sim.stats.get("contract_counter_done",false)
 return sim.stats.get("contract_targets",0) == contract.units.size()

static func progress(sim, contract:Dictionary)->String:
 if not contract.has("counter"):
  return "Contract targets   %d / %d"%[sim.stats.get("contract_targets",0),contract.get("units",[]).size()]
 if completed(sim,contract):
  return "Counter done · hold to dawn"
 if sim.stats.get("contract_targets",0)>0:
  return "Target fell before its task"
 return contract.title+" · pending"
