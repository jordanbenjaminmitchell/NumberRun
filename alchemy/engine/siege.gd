extends RefCounted
## Deterministic combat model. No rendering, scene-tree, or global data mutation.
const Night = preload("res://alchemy/engine/night_data.gd")

static var POTIONS: Dictionary = Night.POTIONS
const Potions = preload("res://alchemy/engine/potions.gd")
const Magic = preload("res://alchemy/engine/magic.gd")
const Rivals = preload("res://alchemy/engine/rivals.gd")
const Roles = preload("res://alchemy/engine/enemy_roles.gd")
const Synergies = preload("res://alchemy/engine/synergies.gd")
const ReadOffers = preload("res://alchemy/engine/read_offers.gd")
const Feedback=preload("res://alchemy/engine/counter_feedback.gd")
const TurretTools=preload("res://alchemy/engine/turret_tools.gd")
const Moments=preload("res://alchemy/engine/night_moments.gd")
const Rhythm=preload("res://alchemy/engine/siege_rhythm.gd")
const Lanes=preload("res://alchemy/engine/battle_lanes.gd")
const Roster=preload("res://alchemy/engine/roster.gd")
static var ENEMIES = make_enemies()
static var ENEMY_NAMES = make_names()
static var ENEMY_NOTES = make_notes()
const BASE_ENEMIES = {
 "minion": {"hp": 50.0, "speed": 63.0, "armor": 0.0, "damage": 4.0, "windup": 1.3, "interval": 2.4},
 "runner": {"hp": 64.0, "speed": 108.0, "armor": 0.0, "damage": 6.0, "windup": 0.95, "interval": 2.0},
 "bruiser": {"hp": 190.0, "speed": 48.0, "armor": 8.0, "damage": 14.0, "windup": 2.0, "interval": 3.2, "mass": 2.0},
 "warden": {"hp": 82.0, "speed": 55.0, "armor": 2.0, "damage": 6.0, "windup": 1.4, "interval": 2.5, "shield": 36.0, "shield_regen": 7.0, "mass": 1.2},
 "regenerator": {"hp": 110.0, "speed": 55.0, "armor": 1.0, "damage": 7.0, "windup": 1.5, "interval": 2.6, "regen": 7.0},
 "healer": {"hp": 65.0, "speed": 48.0, "armor": 0.0, "damage": 3.0, "windup": 1.7, "interval": 3.0, "heal_aura": 5.0},
 "veil": {"hp": 56.0, "speed": 86.0, "armor": 0.0, "damage": 8.0, "windup": 1.1, "interval": 2.3, "veiled": true},
 "ram": {"hp":150.0,"speed":48.0,"armor":8.0,"damage":12.0,"windup":1.5,"interval":3.2,"mass":2.0,"role":"charge"},
 "scribe": {"hp":65.0,"speed":48.0,"armor":0.0,"damage":3.0,"windup":1.7,"interval":3.0,"role":"ward"},
 "rival": {"hp":145.0,"speed":0.0,"armor":0.0,"damage":0.0,"windup":1.25,"interval":4.75,"mass":1.5}
}
const BASE_NAMES = {"minion": "Crowd", "runner": "Sprinter", "bruiser": "Iron brute", "warden": "Ward bearer", "regenerator": "Regenerator", "healer": "Mender", "veil": "Veil stalker", "ram":"Iron Ram", "scribe":"Ward Scribe", "rival":"Fire Acolyte"}
const BASE_NOTES = {
 "minion": "Low health, light mass, travels in groups. Splash, fields and chains punish density.",
 "runner": "Sprints in short bursts. Tethers catch its speed, movement wounds punish running, and gusts push its light body back.",
 "bruiser": "8 armor and heavy mass. Resists pushes, but armor dissolves and long attack windups can be interrupted.",
 "warden": "36 shield regenerates after 3 seconds without damage. Shield solvents, phase damage and recovery denial dismantle that protection.",
 "regenerator": "Restores 7 HP/s. Poison pressure, sustained damage and recovery denial beat its healing.",
 "healer": "Restores nearby allies at 5 HP/s and grants brief haste. Anti-heal patches, purges and displacement break the escort.",
 "veil": "Invisible to turret targeting until near the tower or revealed. Radiance and dye expose it early; manual splashes can still hit it.",
 "ram":"Pauses for a 1-second charge tell, then runs at 2.4x speed for 1.25s. Control and displacement interrupt; removing half its 8 armor disables charging. Slows shorten its charge distance. It still winds up before striking the tower.",
 "scribe":"Stops for a 1-second cast to grant 16 temporary shield to up to 3 nearby mobile allies. Wards last 3s. Stop WARD with Mana Lance, a recovery seal, or hard control. Purge strips an active ward.",
 "rival":"Arrives at 8s on Days 3, 6 and 9 with one, two and three branch aspects. Aim at the raised perch. Direct hits interrupt; control delays casting. Purges remove protection; seals deny recipients. The forecast describes tonight's exact effects. Route it and survive Days 3/6 for an unowned anchor. Survive Day 9 to bind the active branch, even if it escapes. Every siege ends at 30s."
}
static func make_enemies()->Dictionary:
 var result=BASE_ENEMIES.duplicate(true);result.merge(Roster.DATA);return result
static func make_names()->Dictionary:
 var result=BASE_NAMES.duplicate();result.merge(Roster.NAMES);return result
static func make_notes()->Dictionary:
 var result=BASE_NOTES.duplicate();result.merge(Roster.NOTES);return result
const PADS = [Vector2(350, 493), Vector2(545, 493), Vector2(740, 493)]
const ORIGIN = Vector2(203, 333)
const TOWER_X = 235.0
const Contracts = preload("res://alchemy/engine/night_contracts.gd")
const Campaign = preload("res://alchemy/engine/campaign_progress.gd")
const TECHNIQUES = {
 "quick_fuse": {"title":"Quick fuse", "detail":"Your first two thrown bottles each siege fly in 0.32s instead of 0.58s. Useful against fast or diving targets."},
 "long_steam": {"title":"Long steam", "detail":"Wet-to-Fire reaction clouds last 3s instead of 1.5s, with an 80px radius instead of 65px. Steam Flasks keep their own effects."},
 "last_salvo": {"title":"Last salvo", "detail":"The first three loaded shots charge the turret. At expiry it bursts around its current target within reach, or the socket if none. Each charge adds 6 damage in an 84px radius."}
}
const WAVE_END = 30.0
const GROW = 0.07   # how much tougher foes get every night
const SPELL_SPLASH_RADIUS = 75.0
const SPELL_SPLASH_SCALE = 0.5
const TOWER_DAMAGE = 8.0
const TOWER_INTERVAL = 1.2
const TOWER_RANGE = 300.0
const TOWER_MUZZLE = Vector2(157, 248)
var tower_cooldown = 0.0
var phase = "planning"
var seed_value = 1731
var rng = RandomNumberGenerator.new()
var clock = 0.0
var hp = 100.0
var actions = 2
var gold = 75
var active_essences: Array = ["Fire", "Water"]
var known_recipes: Dictionary = {}
var tried_combos: Dictionary = {}
var bonuses: Dictionary = {}
var pages: Array = []
var mods: Array = []
var purchases: Array = []
var offers: Dictionary = {}
var offer_rng = RandomNumberGenerator.new()
var fate = 0
var deployments_left = 1
var stock = {"Fire": 3, "Water": 3, "Steam": 1}
var enemies: Array = []
var projectiles: Array = []
var zones: Array = []
var events: Array = []
var schedule: Array = []
var next_spawn = 0
var next_id = 1
var cast_cooldown = 0.0
var turret = {"pad": -1, "cooldown": 0.0, "load": "", "shots": 0, "target": -1, "life": 0.0, "duration": 10.0}
var stats = {"kills": 0, "reactions": 0, "throws": 0, "basic_casts": 0, "misses": 0, "damage": {"Spell": 0.0, "Fire": 0.0, "Water": 0.0, "Steam": 0.0, "Reaction": 0.0, "Turret": 0.0}, "tower_damage": {"minion": 0.0, "runner": 0.0, "bruiser": 0.0}}
var choices: Array = []
var day = 1
var mana = 60.0
var unlocked_spells: Array = ["Lance"]
var discovered_essences: Array = ["Fire", "Water"]
var spell_cooldowns: Dictionary = {}
var buffs: Dictionary = {}
var constructs: Array = []
var delayed: Array = []
var tests_this_night = 0
var turret_fired = 0
var pulse_clock = 0.0
var prefer_marked_targets = true
var rival:Dictionary={}
var rival_outcome=""
var owned_anchors:Array=[]
var rival_claims:Array=[]
var run_anchor_claims:Array=[]
var applied_anchors:Array=[]
var pending_anchor_claim=""
var active_synergies:Array=[]
var known_synergies:Array=[]
var bench_restock:Dictionary={}
var bound_essences:Array=[]
var pending_binding=""
var route="Fire"
var applied_binding=""
var binding_supplies_applied=false
var spawn_queue:Array=[]
var tower_corrosion=0.0
var anchor_pulse=0.0
var supply_day=0
var furthest_night=1
var night_contract = ""
var field_technique = ""
var branch_failures:Dictionary = {}
var replay_mode = false
# How fast the night goes by for one real second. The wand and the bottles always keep their own speed.
var pace = 1.0
# How long, in real seconds, the next wave waits for the last one to be cleared. 0: it never waits.
var breathe = 0.0
var early_soft = false
var held = 0.0
var held_all = 0.0
## Easy nights: foes have less health, walk slower and hit softly. The rules stay the same.
var gentle = false


func _init(run_seed: int = 1731):
 seed_value = run_seed
 rng.seed = seed_value
 offer_rng.seed = seed_value + 7001
 _build_schedule()

static func crowd(night:int, band:int)->int:
 var n = mini(night - 1, 8)
 return [4, 8, 11][band] + [(n + 1) / 2, n * 3 / 4, n][band]

## The speed a night is played at. Full nights get a little quicker, easy ones hardly.
func set_pace():
 pace = 0.5 + 0.0125 * (day - 1) if gentle else 0.7 + 0.019 * (day - 1)
 breathe = 14.0 if gentle else 7.0
 early_soft = true

## Which of the three waves is on now: 1, 2 or 3.
func wave()->int:return mini(3, int(clock / 10.0) + 1)

## Seconds that foes have lived through, also while the next wave waits.
func age()->float:return clock + held_all

func _build_schedule():
 schedule.clear()
 rival={};rival_outcome="waiting" if not Rivals.encounter(day,route).is_empty() else ""
 # Three waves, each bigger than the last. Late arrivals enter from the nearer mist.
 for band in range(3):
  var count = crowd(day, band)
  for i in range(count):
   var t = band * 10.0 + i * (8.0 / count)
   var kind = "minion"
   if band > 0 and i % 4 == 1: kind = "runner"
   if band > 0 and i % 9 == 3: kind = "bruiser"
   if band > 0 and i % 12 == 5 and day % 3 != 0: kind = "warden"
   if day % 2 == 0 and band > 0 and i % 13 == 7: kind = "regenerator"
   if day % 3 == 0 and band > 0 and i % 17 == 9: kind = "healer"
   if day >= 3 and day % 2 == 1 and band > 0 and i % 11 == 8: kind = "veil"
   if day>=4 and day%2==0 and band==2 and i==3:kind="ram"
   if day>=5 and day%2==1 and band==2 and i==5:kind="scribe"
   var entry_x=900.0 if band<2 else 640.0+(i%3)*70.0
   # The second rival takes attention away from the lane; preserve a short response margin.
   if day in [6,9] and band==2:entry_x+=35.0
   schedule.append({"time": t, "kind": kind, "x":entry_x})
 if not Rivals.encounter(day,route).is_empty():schedule.append({"time":8.0,"kind":"rival","x":810.0})
 schedule.sort_custom(func(a, b): return a.time < b.time)
 Roster.plan(self)
 Rhythm.apply(self)
 Rivals.Moon.plan(self)
 _apply_night_moment()
 Rivals.Branches.plan(self)
 Lanes.plan(self)
 TurretTools.add_trial_patrol(self)
 Contracts.apply(self)

func _apply_night_moment():
 Moments.apply(self)

func next_night() -> bool:
 if phase != "victory" or day>=9 or not pending_binding.is_empty() or not anchor_choices().is_empty(): return false
 day += 1
 night_contract = ""
 furthest_night=maxi(furthest_night,day)
 bench_restock.clear()
 for kind in ["Fire","Water"]:
  var added=maxi(0,2-int(stock.get(kind,0)))
  if added>0:bench_restock[kind]=added
  stock[kind]=maxi(2,int(stock.get(kind,0)))
 phase = "planning"
 clock = 0.0
 held = 0.0
 held_all = 0.0
 actions = 2 + int(bonuses.get("night_actions", 0))
 gold += 25
 if gentle:hp = minf(100, hp + 20)
 mana = max_mana()
 deployments_left = 1 + int(bonuses.get("startTurretCore", 0))
 tests_this_night = 0
 pulse_clock = 0.0
 turret_fired = 0
 tower_cooldown = 0.0
 anchor_pulse=0.0;tower_corrosion=0.0;spawn_queue.clear()
 grant_anchor_supplies()
 next_spawn = 0
 cast_cooldown = 0
 turret = {"pad": -1, "cooldown": 0.0, "load": "", "shots": 0, "target": -1, "life": 0.0, "duration": 10.0}
 enemies.clear(); projectiles.clear(); zones.clear(); events.clear()
 constructs.clear(); delayed.clear(); buffs.clear(); spell_cooldowns.clear(); offers.clear()
 choices.clear()
 purchases = purchases.filter(func(id): return id != "repair")
 stats = {"kills": 0, "reactions": 0, "throws": 0, "basic_casts": 0, "misses": 0, "damage": {}, "tower_damage": {"minion": 0.0, "runner": 0.0, "bruiser": 0.0}}
 _build_schedule()
 return true

func accept_contract(id:String="")->bool:
 var options = Contracts.offers(self)
 if phase != "planning" or not night_contract.is_empty() or options.is_empty():
  return false
 if id.is_empty(): id = options[0].id
 if not options.any(func(contract):return contract.id == id):
  return false
 night_contract = id
 _build_schedule()
 return true

func learn_technique(id:String)->bool:
 if phase != "planning" or day < 4 or actions <= 0 or not field_technique.is_empty() or not TECHNIQUES.has(id):
  return false
 field_technique = id
 actions -= 1
 choices.append("Technique: " + TECHNIQUES[id].title)
 return true

func bottle_flight_time()->float:
 return 0.32 if field_technique == "quick_fuse" and stats.throws < 2 else 0.58

func max_mana() -> float:
 return 60.0 + bonuses.get("maxMana", 0)

func spell_splash_radius(additional_change:float=0.0)->float:
 return maxf(45.0,SPELL_SPLASH_RADIUS+bonuses.get("spellSplashRadius",0)+additional_change)

func apply_effect(effect: Dictionary, turret_mod: bool = false):
 var mapping = {"damage": "turret_damage", "range": "turret_range", "rate": "turret_haste", "duration": "turret_duration"}
 for key in effect:
  var value = effect[key]
  if key == "grantEssence": continue
  if key == "unlockSpell":
   if value in Night.SPELLS and value not in unlocked_spells:
    unlocked_spells.append(value)
    bonuses.maxMana=bonuses.get("maxMana",0)+20
    mana=max_mana()
  elif key == "unlockEssence":
   if value in Night.DATA.essences and value not in active_essences:
    active_essences.append(value)
    stock[value]=stock.get(value,0)+maxi(0,int(effect.get("grantEssence",0)))
    if value not in discovered_essences: discovered_essences.append(value)
  elif key == "rerolls": fate = mini(6, fate + int(value))
  else:
   var dest = mapping.get(key, "turret_" + key) if turret_mod else key
   bonuses[dest] = bonuses.get(dest, 0.0) + value
   if key == "maxMana": mana = max_mana()
   if key == "startTurretCore": deployments_left += int(value)
   if key == "night_actions": actions += int(value)

func brew(kind: String) -> bool:
 if phase != "planning" or actions <= 0 or not can_brew(kind):
  return false
 stock[kind] = stock.get(kind, 0) + brew_output()
 actions -= 1
 choices.append(kind)
 events.append({"type": "brew", "kind": kind})
 return true

func brew_output() -> int:
 return (4 if day >= 2 else 3) + int(bonuses.get("brewOutput", 0)) + int(bonuses.get("brew_output", 0))

func split_brew_output()->int:
 return brew_output()+int(bonuses.get("splitBrewBonus",0))

func can_brew(kind: String) -> bool:
 if kind in active_essences: return true
 for recipe in Night.RECIPES:
  if recipe.id == kind and known_recipes.get(kind, false):
   return recipe.ingredients.all(func(ingredient): return ingredient in active_essences)
 return false

func get_offers(category: String) -> Array:
 if category == "gather":
  var options: Array = []
  for kind in Night.DATA.essences:
   if kind not in active_essences:
    options.append({"id": kind, "title": kind, "text": POTIONS[kind].note + " Unlocks brewing and packs 2 trial bottles now."})
  return options
 if category not in ["read", "turret"]:
  return []
 if not offers.has(category):
  var pool: Array = (Night.PAGES if category == "read" else Night.TURRET_MODS).duplicate(true)
  pool = pool.filter(func(item): return item.id not in (pages if category == "read" else mods))
  pool = pool.filter(func(item): return item.effect.get("unlockSpell", "") not in unlocked_spells and item.effect.get("unlockEssence", "") not in active_essences)
  if category=="read":pool=pool.filter(func(item):return ReadOffers.eligible(self,item))
  var picked: Array = []
  while not pool.is_empty() and picked.size() < (mini(6, 3 + int(bonuses.get("offer_count", 0))) if category == "read" else 3):
   if category=="read":picked.append(ReadOffers.draw(self,pool,picked))
   else:picked.append(ReadOffers.draw_turret(self,pool,picked))
  offers[category] = picked
 return offers[category]

func choose_offer(category: String, id: String) -> bool:
 if phase != "planning" or actions <= 0:
  return false
 for item in get_offers(category):
  if item.id != id:
   continue
  if category=="read" and not ReadOffers.eligible(self,item):return false
  if category == "gather":
   active_essences.append(id)
   if id not in discovered_essences:discovered_essences.append(id)
   stock[id] = stock.get(id,0)+2
  elif category in ["read", "turret"]:
   apply_effect(item.effect, category == "turret")
   (pages if category == "read" else mods).append(id)
   Synergies.check(self)
   offers.erase(category)
  actions -= 1
  choices.append("%s: %s" % [category, item.title])
  events.append({"type": "brew", "kind": item.title})
  return true
 return false

func reroll(category: String) -> bool:
 if phase != "planning" or actions <= 0 or fate <= 0 or category not in ["read", "turret"]:
  return false
 var old: Array = get_offers(category).duplicate(true)
 var old_ids = old.map(func(item): return item.id)
 if category=="read":
  var pool:Array=Night.PAGES.filter(func(p):return ReadOffers.eligible(self,p)).duplicate(true)
  var fresh:Array=pool.filter(func(p):return p.id not in old_ids)
  if fresh.is_empty():return false
  var picked:Array=[ReadOffers.draw(self,fresh,[])]
  pool=pool.filter(func(p):return p.id!=picked[0].id)
  while not pool.is_empty() and picked.size()<mini(6,3+int(bonuses.get("offer_count",0))):picked.append(ReadOffers.draw(self,pool,picked))
  offers.read=picked;fate-=1;return true
 for attempt in range(12):
  offers.erase(category)
  var new_ids = get_offers(category).map(func(item): return item.id)
  if new_ids.any(func(id): return id not in old_ids):
   fate -= 1
   return true
 offers[category] = old
 return false

func test_combo(first: String, second: String) -> String:
 if phase != "planning" or first == second or first not in active_essences or second not in active_essences:return "Unavailable"
 var pair:Array=[first,second];pair.sort()
 var key="+".join(pair)
 if tried_combos.has(key):return "Already recorded"
 if actions<=0 and test_cost()>0:return "Unavailable"
 actions-=test_cost();tests_this_night+=1
 var result="No stable recipe"
 for recipe in Night.RECIPES:
  var recipe_pair:Array=recipe.ingredients.duplicate();recipe_pair.sort()
  if pair==recipe_pair:result=recipe.id;break
 tried_combos[key]=result
 if result!="No stable recipe":
  known_recipes[result]=true
  stock[result]=stock.get(result,0)+brew_output()
 else:
  # A risky attempt still leaves something playable, rather than a dead night.
  stock[first]=stock.get(first,0)+1;stock[second]=stock.get(second,0)+1
 choices.append("Test: %s → %s"%[key,result])
 return result

func brew_split(first:String,second:String)->bool:
 if phase!="planning" or actions<=0 or first==second or not can_brew(first) or not can_brew(second):return false
 var total=split_brew_output();var first_count=ceili(total/2.0)
 stock[first]=stock.get(first,0)+first_count
 stock[second]=stock.get(second,0)+total-first_count
 actions-=1;choices.append("Split batch: %s + %s"%[first,second])
 events.append({"type":"brew","kind":first})
 return true

func test_cost() -> int:
 return 0 if bonuses.get("freeComboTest", 0) > 0 and tests_this_night == 0 else 1

func shop_cost(item: Dictionary) -> int:
 var count = purchases.count(item.id)
 if item.id in ["belt", "dice"]: return ceili(item.cost * pow(1.25, count))
 if item.id == "grimoireOption": return item.cost + 42 * count
 return item.cost

func belt_pouch_pool()->Array:
 var pool:Array=[]
 for kind in Night.POTIONS:
  if can_brew(kind):pool.append(kind)
 return pool

func can_buy(item: Dictionary) -> bool:
 if phase != "planning" or gold < shop_cost(item): return false
 match item.id:
  "belt": return not belt_pouch_pool().is_empty()
  "repair": return hp < 100 and purchases.count("repair") < 2
  "armor": return bonuses.get("tower_armor", 0) < 0.59
  "planning": return bonuses.get("night_actions", 0) < 2
  "laser": return item.id not in purchases
  "grimoireOption": return bonuses.get("offer_count", 0) < 3
  "dice": return fate < 6
 return true

func buy(id: String) -> bool:
 for item in Night.SHOP:
  if item.id != id or not can_buy(item): continue
  gold -= shop_cost(item)
  purchases.append(id)
  apply_effect(item.effect)
  match id:
   "repair": hp = minf(100, hp + 25)
   "core": deployments_left += 1
   "belt":
    var pool=belt_pouch_pool()
    for i in range(2):
     var kind = pool[offer_rng.randi_range(0, pool.size() - 1)]
     stock[kind] = stock.get(kind, 0) + 1
   "dice": fate += 1
   "grimoireOption":
    # Add an offer without rerolling the already visible pages.
    var shown: Array = offers.get("read", [])
    if not shown.is_empty():
     var pool: Array = Night.PAGES.filter(func(page): return ReadOffers.eligible(self,page) and not shown.any(func(p):return p.id==page.id)).duplicate(true)
     if not pool.is_empty(): shown.append(ReadOffers.draw(self,pool,shown))
  choices.append("Shop: " + item.title)
  return true
 return false

func place_turret(pad: int) -> bool:
 if phase != "siege" or deployments_left <= 0 or turret.life > 0 or pad < 0 or pad >= PADS.size():
  return false
 deployments_left -= 1
 turret.pad = pad
 if day == TurretTools.TRIAL_DAY:
  stats["socket_deployments"] = stats.get("socket_deployments",0) + 1
 turret.salvo_charge = 0
 turret.duration = 10.0 + bonuses.get("turret_duration", 0.0)
 turret.life = turret.duration
 events.append({"type": "deploy"})
 return true

func start() -> bool:
 if phase != "planning" or not pending_binding.is_empty() or not anchor_choices().is_empty():
  return false
 phase = "siege"
 events.append({"type": "start"})
 return true

func spawn(kind: String, x: float = 929.0) -> Dictionary:
 var info: Dictionary = ENEMIES[kind]
 var e = {"id": next_id, "kind": kind, "x": x, "y": 443.0 + rng.randf_range(-8, 5), "hp": info.hp * (1 + (day - 1) * GROW), "max_hp": info.hp * (1 + (day - 1) * GROW), "armor": info.armor, "corrosion": 0.0, "burn_dps": 6.0, "status": {}, "slow_time": 0.0, "slow_power": 0.0, "bounty": 0, "bounty_time": 0.0, "sleep": 0.0, "confuse": 0.0, "weak_time": 0.0, "weak": 0.0, "mark": 0.0, "acid_hits": 0, "stun": 0.0, "wet": 0.0, "burn": 0.0, "slow": 1.0, "attack": 0.0, "windup": -1.0, "hit": 0.0}
 next_id += 1
 # The first nights wear thinner armor, so the wand still counts
 e.armor = info.armor * clampf(0.4 + 0.08 * day, 0.5, 1.0) if early_soft else info.armor
 e.base_armor = e.armor
 e.base_speed = info.speed * (0.82 if gentle else 1.0)
 if gentle:
  e.hp *= 0.62;e.max_hp = e.hp
 e.mass = info.get("mass", 0.8 if kind == "runner" else 1.0)
 e.shield = info.get("shield", 0.0); e.max_shield = e.shield
 e.regen = info.get("regen", 0.0); e.shield_regen = info.get("shield_regen", 0.0)
 e.heal_aura = info.get("heal_aura", 0.0)
 Roles.initialize(e,info)
 e.rewarded=true;e.buried=false;e.air=info.get("air",false)
 if e.air:e.y=365.0
 e.veiled = info.get("veiled", false)
 e.last_damage = -10.0
 e.effects = {}; e.history = []; e.actual_speed = 0.0; e.support_clock = 0.0
 if kind=="rival":
  var encounter=Rivals.encounter(day,route)
  if encounter.is_empty():encounter=Rivals.encounter(3,route)
  e.hp=encounter.hp*(0.62 if gentle else 1.0);e.max_hp=e.hp;e.y=340.0;e.rival_cooldown=2.0;e.rival_hit_lock=0.0
  e.rival_moon=encounter.get("moon",false);e.moon_open=0.0
  e.rival_sun=encounter.get("sun",false);e.rival_mending=encounter.mending;e.rival_tell=encounter.tell;e.rival_interval=encounter.cooldown
  rival=e;rival_outcome="active"
  events.append({"type":"rival_arrived"})
 stats.tower_damage[kind] = stats.tower_damage.get(kind, 0.0)
 enemies.append(e)
 return e

func cast(kind: String, point: Vector2) -> bool:
 if phase != "siege" or cast_cooldown > 0:
  return false
 if kind == "Turret":
  for i in range(PADS.size()):
   if point.distance_to(PADS[i]) < 36:
    return place_turret(i)
  return false
 if point.x < 220 or point.x > 933 or point.y < 306 or point.y > 533:
  return false
 if kind in unlocked_spells:
  return Magic.cast_spell(self, kind, point)
 if kind != "Spell" and not POTIONS.has(kind):
  return false
 if kind != "Spell" and stock.get(kind, 0) <= 0:
  events.append({"type": "empty", "kind": kind})
  return false
 if kind != "Spell" and turret.life > 0 and point.distance_to(PADS[turret.pad]) < 35:
  stock[kind] -= 1
  var loaded=TurretTools.load_preview(self,kind)
  turret.load=loaded.kind;turret.shots=loaded.shots
  cast_cooldown = 0.3
  events.append({"type": "load", "kind": turret.load, "pos": PADS[turret.pad]})
  return true
 var flight = 0.16 if kind == "Spell" else bottle_flight_time()
 if kind == "Spell":
  cast_cooldown = maxf(0.12, 0.36 * (1.0 - bonuses.get("spell_haste", 0.0)) / (1 + bonuses.get("spellCooldown", 0) * 0.12))
  stats.basic_casts += 1
 else:
  stock[kind] -= 1
  cast_cooldown = maxf(0.2, 0.52 / (1 + bonuses.get("potionHaste", 0) * 0.1))
  stats.throws += 1
  if flight < 0.58:
   stats["quick_fuse_throws"] = stats.get("quick_fuse_throws", 0) + 1
 var destination = Vector2(point.x, clampf(point.y, 306, 462))
 projectiles.append({"kind": kind, "from": ORIGIN, "to": destination, "elapsed": 0.0, "duration": flight})
 events.append({"type": "cast", "kind": kind, "pos": destination})
 return true

func damage(e: Dictionary, amount: float, source: String, pierce: bool = false, shield_pierce: float = 0.0):
 if e.hp <= 0:
  return
 if amount <= 0: return
 var multiplier = 0.5 if not pierce and (Roster.hidden(e) or Roster.phased(e)) else 1.0
 if source in ["Spell","SteamBolt","EchoFlame"] or source in Night.SPELLS:
  if e.mark > 0: multiplier *= 1.2
 if source in POTIONS and e.status.get("potionVulnerable", 0) > 0: multiplier *= 1.0 + e.status.get("potion_power", 0)
 if source == "Turret" and e.status.get("turretVulnerable", 0) > 0: multiplier *= 1.0 + e.status.get("turret_power", 0)
 var actual = (amount if pierce else maxf(1, amount - e.armor)) * multiplier
 var brittle = 0.0
 if not pierce and e.status.get("brittle", 0) > 0:
  brittle = e.status.brittle
  actual += brittle; e.status.brittle = 0.0
  stats["setup_shatters"] = stats.get("setup_shatters", 0) + 1
  Feedback.report(self,e,"shattered")
 var shield_fraction = 1.0 - clampf(shield_pierce, 0, 1)
 var shield_before:float = e.shield
 var absorbable: float = actual * shield_fraction
 var absorbed = Roles.remove_shield(e,absorbable)
 actual -= absorbed
 stats.shield_damage = stats.get("shield_damage", 0.0) + absorbed
 e.last_damage = clock
 if e.sleep > 0: e.sleep = 0
 actual = minf(actual, e.hp)
 if not pierce and e.armor < e.base_armor and (source == "Turret" or source == "Spell" or source in Night.SPELLS):
  var intact_hit = maxf(1, amount - e.base_armor) * multiplier + brittle
  var intact_health = minf(e.hp, intact_hit - minf(shield_before, intact_hit * shield_fraction))
  var extra = actual - intact_health
  if extra >= 0.01:
   stats["armor_setup_hp"] = stats.get("armor_setup_hp", 0.0) + extra
   if extra >= 1.0:
    if brittle == 0.0:
     Feedback.report(self,e,"armor_followup")
    else:
     Contracts.record_counter(self,e,"armor_followup")
 if not pierce and actual+absorbed > 0 and e.get("pull_setup_until", 0.0) > age() and source != e.get("pull_setup_source", ""):
  e.erase("pull_setup_until")
  stats["pull_followups"] = stats.get("pull_followups", 0) + 1
  if brittle == 0.0:
   Feedback.report(self,e,"pull_followup")
 e.hp -= actual
 # A real spell hit earns a short claim; any tool may finish the target.
 if (actual+absorbed)>0 and buffs.get("SoulTithe",0)>0 and (source in ["Spell","SteamBolt","EchoFlame"] or source in Night.SPELLS):
  e.status.SoulTithe=3.0
 if e.kind=="rival":Rivals.hit(self,e,actual,not pierce)
 if not pierce and actual+absorbed>0:
  events.append({"type":"hit","enemy":e.id,"pos":Vector2(e.x,e.y-22),"source":source,"shield":absorbed>0})
 e.hit = 0.1
 stats.damage[source] = stats.damage.get(source, 0.0) + actual
 if e.hp <= 0:
  stats.kills += 1
  if e.get("contract_target", false):
   stats["contract_targets"] = stats.get("contract_targets", 0) + 1
  Roster.died(self,e)
  if not e.get("rewarded",true):
   events.append({"type":"death","pos":Vector2(e.x,e.y),"kind":e.kind});return
  var base_reward = 12 if e.kind=="rival" else (8 if e.kind in ["bruiser","ram"] else 3)
  gold += base_reward + (e.bounty if e.bounty_time > 0 else 0)
  if buffs.get("GildedPact",0)>0:economic_reward("GildedPact",base_reward)
  if e.status.get("GoldenHaze",0)>0:economic_reward("GoldenHaze",2)
  mana = minf(max_mana(), mana + bonuses.get("manaOnKill", 0))
  cast_cooldown = maxf(0, cast_cooldown - bonuses.get("killHaste", 0) * 0.08)
  if e.status.get("SoulTithe",0)>0:economic_reward("SoulTithe",2,4)
  for c in constructs:
   if c.kind == "SalvageAutomaton" and c.life > 0 and absf(c.x - e.x) < 220:
    economic_reward("SalvageAutomaton",2,0,1)
    break # Overlapping salvagers collect each death only once.
  events.append({"type": "death", "pos": Vector2(e.x, e.y), "kind": e.kind})

func economic_reward(source:String,extra_gold:int,extra_mana:float=0,repair:float=0):
 var restored=minf(extra_mana,maxf(0,max_mana()-mana))
 var healed=minf(repair,maxf(0,100-hp))
 gold+=extra_gold;mana+=restored;hp+=healed
 if not stats.has("economy"):stats.economy={}
 if not stats.economy.has(source):stats.economy[source]={"gold":0,"mana":0.0,"healing":0.0}
 var entry:Dictionary=stats.economy[source]
 entry.gold+=extra_gold;entry.mana+=restored;entry.healing+=healed

func impact(kind: String, point: Vector2):
 if kind == "Spell":
  var target = {}
  var amount = 9 + bonuses.get("spell_damage", 0) + bonuses.get("spellDamage", 0)
  var best = maxf(15, 39.0 + bonuses.get("spellRadius", 0))
  for e in enemies:
   var d = Vector2(e.x, e.y - 17).distance_to(point)
   if e.hp > 0 and d < best: best = d; target = e
  if not target.is_empty():
   if target.armor > 0: amount += minf(target.armor, bonuses.get("bruiserSpell", 0) * 3)
   if target.wet > 0 or target.slow_time > 0: amount += bonuses.get("shatterDamage", 0) * 8
   if "Shatterfreeze" in active_synergies and (target.slow<1 or (target.slow_time>0 and target.slow_power>0)):
    amount+=16
    stats["shatterfreeze_hits"]=stats.get("shatterfreeze_hits",0)+1
    Feedback.report(self,target,"shatter_combo")
   if rng.randf() < minf(0.6, bonuses.get("spellCrit", 0) * 0.15): amount *= 1.75
   damage(target, amount, "Spell")
   if bonuses.get("spellBurn", 0) > 0: target.burn = maxf(target.burn, bonuses.spellBurn * 1.5)
   if bonuses.get("spellSlow", 0) > 0:
    var power=minf(0.7,bonuses.spellSlow*.15)
    if target.slow_time<=0 or target.slow_power<=power:
     target.slow_time=maxf(target.slow_time,2.0);target.slow_power=power
   if bonuses.get("spellPush",0)>0:
    target.x=minf(932,target.x+bonuses.spellPush*18)
    Roles.disrupt(self,target)
   if rng.randf() < minf(0.5, bonuses.get("spellGold", 0) * 0.15): gold += 1
   var count = int(bonuses.get("spellChain", 0))
   for other in enemies:
    if count > 0 and other != target and other.hp > 0 and absf(other.x - target.x) < 110:
     damage(other, amount * 0.5, "Spell"); count -= 1
   if rng.randf() < minf(0.75, bonuses.get("spellEcho", 0) * 0.2):
    var echo={"damage":amount*.5,"radius":65}
    var flaming="EchoFlame" in active_synergies
    if flaming:
     echo.damage+=5;echo.burn=1.4;echo.burnDps=6.0
     stats["echo_flame_casts"]=stats.get("echo_flame_casts",0)+1
     Feedback.report(self,target,"echo_combo")
    delayed.append({"life": 0.2, "point": point, "profile": echo, "source": "EchoFlame" if flaming else "Spell"})
   if "SteamBolt" in active_synergies:
    Synergies.steam(self,Vector2(target.x,target.y-12));Feedback.report(self,target,"steam_combo")
  var splashed = false
  var splash_radius = spell_splash_radius()
  # Snapshot the list: killing a splitter can append new enemies during damage.
  for other in enemies.duplicate():
   if other != target and other.hp > 0 and Vector2(other.x,other.y-17).distance_to(point) <= splash_radius:
    damage(other, amount * SPELL_SPLASH_SCALE, "Spell")
    splashed = true
  if target.is_empty() and not splashed: stats.misses += 1
  Magic.followup(self, kind, point)
  events.append({"type": "impact", "kind": kind, "pos": point, "radius": splash_radius})
  return
 var profile: Dictionary = POTIONS[kind].duplicate()
 profile.radius += bonuses.get("potion_radius", 0)
 profile.damage += bonuses.get("potion_damage", 0)
 if profile.get("delay", 0) > 0:
  var delay: float = profile.delay
  profile.erase("delay")
  delayed.append({"life": delay, "point": point, "profile": profile, "source": kind})
 else: Magic.potion(self, profile, kind, point)
 Magic.followup(self, kind, point)
 if not profile.get("revamp",false):events.append({"type": "impact", "kind": kind, "pos": point, "radius": profile.radius})

func tick(delta: float):
 if phase != "siege":
  return
 var real = maxf(0, delta)
 delta = minf(real * pace, WAVE_END - clock)
 var mark = 10.0 * wave()
 if breathe > 0 and mark < WAVE_END and clock + delta >= mark and held < breathe and enemies.any(func(e):return e.hp > 0 and e.kind != "rival"):
  # The next wave waits a little for this one
  held += real
  held_all += delta
 else:
  if clock + delta >= mark and mark < WAVE_END:
   held = 0.0
   events.append({"type":"wave", "n":wave() + 1})
  clock = minf(WAVE_END, clock + delta)
 for enemy in enemies:Roles.expire_ward(enemy,delta)
 Magic.tick(self, delta)
 anchor_pulse+=delta
 while anchor_pulse>=10:
  anchor_pulse-=10
  mana=minf(max_mana(),mana+bonuses.get("manaRegen",0))
 if tower_corrosion>0:
  var elapsed=minf(delta,tower_corrosion);tower_corrosion=maxf(0,tower_corrosion-delta)
  hurt_tower({"kind":"spitter","weak_time":0,"status":{}},elapsed,false)
 cast_cooldown = maxf(0, cast_cooldown - real)
 while next_spawn < schedule.size() and clock >= schedule[next_spawn].time:
  var entry = schedule[next_spawn]
  var enemy = spawn(entry.kind, entry.get("x", 929.0))
  Lanes.assign(enemy,entry)
  if day == TurretTools.TRIAL_DAY:
   if entry.get("socket_trial", "") == "scribe":
    enemy.socket_trial = "scribe"
   if entry.time >= 20.0:
    enemy.final_rush = true
  if entry.get("contract_target", false):
   enemy.contract_target = true
   if entry.has("contract_counter"):
    enemy.contract_counter = entry.contract_counter
  if entry.has("contract_title"):
   events.append({"type":"contract_arrived", "title":entry.contract_title})
  next_spawn += 1
 for p in projectiles:
  p.elapsed += real
  if p.elapsed >= p.duration:
   impact(p.kind, p.to)
 projectiles = projectiles.filter(func(p): return p.elapsed < p.duration)
 for z in zones:
  z.life -= delta
 zones = zones.filter(func(z): return z.life > 0)
 for e in enemies:
  if e.hp <= 0:
   continue
  e.wet = maxf(0, e.wet - delta)
  e.burn = maxf(0, e.burn - delta)
  e.hit = maxf(0, e.hit - delta)
  e.corrosion = maxf(0, e.corrosion - delta)
  e.stun = maxf(0, e.stun - delta)
  if e.corrosion > 0:
   damage(e, 7 * delta, "Acid", true)
  e.slow = 1.0
  if e.burn > 0:
   damage(e, e.burn_dps * delta * (1.25 if buffs.get("Heatwave", 0) > 0 else 1.0) * (1.0 + e.status.get("burn_power", 0) if e.status.get("burnVulnerable", 0) > 0 else 1.0), "Fire", true)
  var before_displacement:float=e.x
  Magic.enemy_tick(self, e, delta)
  Potions.enemy_tick(self, e, delta)
  if not is_equal_approx(before_displacement,e.x):Roles.interrupt(e,self)
  Lanes.update(e)
  _enemy_recovery(e, delta)
  for z in zones:
   if zone_contains(e,z):
    e.slow = minf(e.slow, 1.0 - z.get("slow", 0.0))
    if z.kind == "Water": e.wet = maxf(e.wet, 0.5)
    damage(e, z.get("dps", 0) * delta, z.source, true)

  e.actual_speed = 0.0
  if e.kind=="rival":
   if e.hp>0:Rivals.tick(self,e,delta)
   continue
  if Roles.tick(self,e,delta):continue
  if e.hp <= 0 or e.stun > 0 or e.sleep > 0:
   continue
  if e.x > TOWER_X:
   var old_x: float = e.x
   var sprint = 1.5 if e.kind == "runner" and fmod(age() + e.id * 0.2, 4.0) < 0.8 else 1.0
   if e.role_state=="charge":sprint*=2.4
   var haste = 1.25 if e.status.get("haste", 0) > 0 else 1.0
   e.x = clampf(e.x - e.base_speed * e.slow * delta * sprint * haste * (-0.5 if e.confuse > 0 else 1.0) * (1.12 if buffs.get("GildedPact", 0) > 0 else 1.0), TOWER_X, 932)
   e.actual_speed = absf(e.x - old_x) / maxf(delta, 0.0001)
   Lanes.update(e)
  else:
   e.attack = maxf(0, e.attack - delta)
   if e.attack <= 0 and e.windup < 0:
    e.windup = ENEMIES[e.kind].windup
   if e.windup >= 0:
    e.windup -= delta
    if e.windup <= 0:
     hurt_tower(e,ENEMIES[e.kind].damage*(.5 if not e.get("rewarded",true) else 1.0))
     e.windup = -1.0
     e.attack = ENEMIES[e.kind].interval
 if hp>0:_update_tower(delta)
 _update_turret(delta)
 enemies = enemies.filter(func(e): return e.hp > 0)
 for entry in spawn_queue:
  if enemies.size()>=110:break
  var child=spawn("minion",clampf(entry.x,TOWER_X+35,932));child.y=entry.y
  child.hp=24;child.max_hp=24;child.rewarded=false;child.base_speed=72
 spawn_queue.clear()
 if hp <= 0:
  phase = "defeat"
 elif clock >= WAVE_END:
  phase = "victory"
  var contract = Contracts.active(self)
  if Contracts.completed(self,contract):
   gold += contract.gold
   stats["contract_gold"] = contract.gold
 if phase in ["victory", "defeat"]:
  Rivals.finish(self)
  enemies.clear(); projectiles.clear(); zones.clear(); delayed.clear(); constructs.clear()
  events.append({"type": "finish", "phase": phase})

func hurt_tower(e:Dictionary,amount:float,feedback:bool=true):
 var raw=amount*(0.4 if gentle else 0.8)*(1.0-minf(.6,bonuses.get("tower_armor",0)))*(1.0-e.get("weak",0) if e.get("weak_time",0)>0 else 1.0)
 if e.status.get("rival_fury",0)>0:raw*=1.0+e.status.get("rival_power",0)
 if buffs.get("BastionField",0)>0:
  var absorbed=minf(mana,raw*.5);mana-=absorbed;raw-=absorbed
 var dealt=minf(hp,raw);hp=maxf(0,hp-dealt)
 stats.tower_damage[e.kind]=stats.tower_damage.get(e.kind,0)+dealt
 if dealt>0:
  if not stats.has("tower_damage_bands"):
   stats.tower_damage_bands=[0.0,0.0,0.0]
  var band=clampi(floori(clock/10.0),0,2)
  stats.tower_damage_bands[band]+=dealt
 if feedback and dealt>0:events.append({"type":"tower_hit","amount":dealt})

func grant_anchor_supplies():
 if supply_day==day or bonuses.get("dailyRandomPotions",0)<=0:return
 supply_day=day
 # Own stream: claiming/reloading supplies never changes combat or offer randomness.
 var supply_rng=RandomNumberGenerator.new();supply_rng.seed=seed_value+day*991
 var pool:Array=Night.DATA.essences.keys()
 for i in range(int(bonuses.dailyRandomPotions)):
  var kind=pool[supply_rng.randi_range(0,pool.size()-1)]
  stock[kind]=stock.get(kind,0)+1

func _update_tower(delta:float):
 if phase!="siege" or hp<=0:return
 tower_cooldown=maxf(0,tower_cooldown-delta)
 if tower_cooldown>0:return
 var target:Dictionary={}
 for e in enemies:
  if e.hp<=0 or absf(e.x-TOWER_X)>TOWER_RANGE:continue
  if Roster.hidden(e):continue
  if e.veiled and e.status.get("reveal",0)<=0 and e.x>=TOWER_X+80:continue
  # Preserve intentional sleep control when another visible threat is available.
  if target.is_empty() or (target.sleep>0 and e.sleep<=0) or ((target.sleep>0)==(e.sleep>0) and e.x<target.x):target=e
 if target.is_empty():return
 tower_cooldown=TOWER_INTERVAL
 damage(target,TOWER_DAMAGE,"Tower")
 stats.tower_shots=stats.get("tower_shots",0)+1
 events.append({"type":"tower_shot","from":TOWER_MUZZLE,"pos":Vector2(target.x,target.y-20)})

func _enemy_recovery(e: Dictionary, dt: float):
 if e.hp <= 0: return
 var blocked = e.status.get("blockHealing", 0) > 0
 if not blocked:
  var mending=e.status.get("rival_heal_power",4.0) if e.status.get("rival_mending",0)>0 else 0.0
  e.hp = minf(e.max_hp, e.hp + (e.regen+mending) * dt)
  if clock - e.last_damage >= 3: e.shield = minf(e.max_shield, e.shield - e.ward_shield + e.shield_regen * dt) + e.ward_shield
 if e.heal_aura > 0 and e.stun <= 0 and e.sleep <= 0 and e.confuse <= 0:
  e.support_clock += dt
  for ally in enemies:
   if ally == e or ally.hp <= 0 or absf(ally.x - e.x) > 130: continue
   if ally.status.get("blockHealing", 0) <= 0:
    ally.hp = minf(ally.max_hp, ally.hp + e.heal_aura * dt)
   if e.support_clock >= 3: ally.status.haste = 1.5
  if e.support_clock >= 3: e.support_clock = 0.0

func _update_turret(delta: float):
 if turret.life <= 0:
  return
 turret.life = maxf(0, turret.life - delta)
 if turret.life <= 0:
  var charge = int(turret.get("salvo_charge", 0))
  if field_technique == "last_salvo" and charge > 0:
   var last_target = _turret_target()
   var origin:Vector2 = PADS[turret.pad] if last_target.is_empty() else Vector2(last_target.x,last_target.y-12)
   var power = charge * 6.0
   stats["salvo_pulses"] = stats.get("salvo_pulses", 0) + 1
   var before_damage = stats.damage.get("Turret", 0.0)
   for enemy in enemies.duplicate():
    if Vector2(enemy.x, enemy.y-12).distance_to(origin) <= 84.0:
     damage(enemy, power, "Turret")
   stats["salvo_damage"] = stats.get("salvo_damage", 0.0) + stats.damage.get("Turret", 0.0) - before_damage
   events.append({"type":"turret_pulse", "pos":origin, "kind":"Turret", "radius":84.0})
  turret.shots = 0
  turret.load = ""
  turret.salvo_charge = 0
  events.append({"type": "turret_expired"})
  return
 turret.cooldown -= delta
 if turret.cooldown > 0:
  return
 var target = _turret_target()
 var pos: Vector2 = PADS[turret.pad]
 if target.is_empty():
  return
 turret.cooldown = TurretTools.interval(self)
 turret_fired += 1
 turret.target = target.id
 var kind: String = turret.load if turret.shots > 0 else "Spell"
 if day == TurretTools.TRIAL_DAY:
  if target.get("socket_trial", "") == "scribe":
   stats["socket_scribe_shots"] = stats.get("socket_scribe_shots",0) + 1
  elif target.get("final_rush", false):
   stats["socket_rush_shots"] = stats.get("socket_rush_shots",0) + 1
 var amount = (11.0 if kind == "Spell" else 20.0 * POTIONS[kind].budget / 100.0) + bonuses.get("turret_damage", 0)
 if bonuses.get("turret_puncture", 0) > 0: target.status.erosion = minf(target.base_armor, target.status.get("erosion", 0) + 1); target.armor = maxf(0, target.armor - 1)
 if bonuses.get("turret_longshot",0)>0 and absf(target.x-pos.x)>130:amount+=6*bonuses.turret_longshot+target.armor*.5
 amount += target.acid_hits * bonuses.get("turret_acidStack", 0)
 if buffs.get("TargetingLattice", 0) > 0: amount *= 1.25
 damage(target, amount, "Turret")
 TurretTools.pierce(self,target,amount,pos)
 if kind != "Spell":
  var profile: Dictionary = POTIONS[kind]
  var load_scale = 0.22 * (1.5 if bonuses.get("turret_overcharge", 0) > 0 else 1.0)
  # Loaded ammo uses a share of the actual recipe instead of giving every potion the same effect.
  Potions.status(self, target, profile, kind, load_scale)
  var extra: float = profile.damage * 0.15
  damage(target, extra + target.armor * profile.get("armor_pierce", 0), "Turret", false, profile.get("shield_pierce", 0))
  if profile.get("chain", 0) > 0:
   var jumps = 0
   for enemy in enemies:
    if enemy != target and enemy.hp > 0 and absf(enemy.x - target.x) < profile.get("chain_range", 130) and jumps < profile.chain:
     damage(enemy, profile.get("chain_damage", 0) * 0.2, "Turret"); jumps += 1
 if bonuses.get("turret_slow", 0) > 0: Potions.slow(target,.2,1.5)
 if bonuses.get("turret_poison", 0) > 0: target.corrosion = 2.0; target.acid_hits = mini(8, target.acid_hits + 1)
 for e in enemies:
  if e.hp <= 0 or e == target: continue
  if turret_fired % 4 == 0 and bonuses.get("turret_fork", 0) > 0 and absf(e.x - target.x) < 100:
   damage(e, amount * 0.5, "Turret")
   events.append({"type":"turret_link","kind":"fork","from":Vector2(target.x,target.y-20),"pos":Vector2(e.x,e.y-20)});break
 for e in enemies:
  if e.hp <= 0 or absf(e.x - target.x) > 65: continue
  if turret_fired % 3 == 0 and bonuses.get("turret_chillPulse", 0) > 0: Potions.slow(e,.4,2.0)
  if kind != "Spell" and bonuses.get("turret_loadedSplash", 0) > 0: damage(e, 5, "Turret", true)
  if buffs.get("OverclockPrism", 0) > 0: damage(e, 6, "Turret", true)

 if turret_fired%3==0 and bonuses.get("turret_chillPulse",0)>0:events.append({"type":"turret_pulse","pos":Vector2(target.x,target.y-20),"kind":"Water","radius":65.0})
 if turret.shots > 0:
  turret.shots -= 1
  if field_technique == "last_salvo":
   turret.salvo_charge = mini(3, int(turret.get("salvo_charge", 0)) + 1)
 events.append({"type": "turret_shot", "kind": kind, "from": pos + Vector2(0, -20), "pos": Vector2(target.x, target.y - 20)})

func _turret_target(pad:int=-1) -> Dictionary:
 if pad<0:pad=turret.pad
 if pad<0 or pad>=PADS.size():return {}
 var target:Dictionary={}
 var span = TurretTools.bounds(self, pad)
 var best_priority = -1
 for e in enemies:
  if e.hp<=0 or e.x < span.x or e.x > span.y:continue
  if Roster.hidden(e):continue
  if e.veiled and e.status.get("reveal",0)<=0 and e.x>=TOWER_X+80:continue
  var priority = TurretTools.target_priority(self,pad,e)
  if e.sleep>0 and priority < 2:continue
  if priority > best_priority or (priority == best_priority and e.x < target.x):
   target = e
   best_priority = priority
 return target

func next_threat() -> String:
 for i in range(next_spawn, schedule.size()):
  if schedule[i].kind != "minion":
   return "%s in %ds" % [ENEMY_NAMES[schedule[i].kind], ceili(schedule[i].time - clock)]
 return "Hold until dawn · %ds" % ceili(WAVE_END - clock)

func night_forecast() -> Array:
 var forecast:Array=[]
 for kind in ENEMIES:
  var arrivals:Array=schedule.filter(func(item):return item.kind==kind)
  if arrivals.is_empty():continue
  forecast.append({"kind":kind,"title":Rivals.title(route) if kind=="rival" else ENEMY_NAMES[kind],"count":arrivals.size(),"first":arrivals[0].time,"text":Rivals.description(day,route) if kind=="rival" else ENEMY_NOTES[kind]})
 return forecast

func anchor_choices()->Array:
 return Rivals.choices(self)

func zone_contains(e:Dictionary,z:Dictionary)->bool:
 return Vector2(e.x,e.y-12).distance_to(Vector2(z.x,z.get("y",432.0)))<=z.radius

func claim_anchor(id:String)->bool:
 if not anchor_choices().any(func(a):return a.id==id):return false
 owned_anchors.append(id)
 if pending_anchor_claim not in rival_claims:rival_claims.append(pending_anchor_claim)
 run_anchor_claims.append(pending_anchor_claim);pending_anchor_claim=""
 return true

func restore_progress(anchors,claims,pending=""):
 if anchors is Array:
  for id in anchors:
   if id is String and Rivals.anchor_day(id)>0 and id not in owned_anchors:owned_anchors.append(id)
 if claims is Array:
  for claim in claims:
   if claim is String and not Rivals.claim_pool(claim).is_empty() and claim not in rival_claims:rival_claims.append(claim)
 if pending is String and not Rivals.claim_pool(pending).is_empty():pending_anchor_claim=pending
 for id in owned_anchors:
  if id in applied_anchors:continue
  var reward=Night.DATA.anchors.filter(func(a):return a.id==id)[0]
  for key in reward.effect:
   if key=="starterGold":gold+=int(reward.effect[key])
   elif key=="grimoirePages":apply_effect({"offer_count":reward.effect[key]})
   elif key=="starterCores":apply_effect({"startTurretCore":reward.effect[key]})
   else:apply_effect({key:reward.effect[key]})
  applied_anchors.append(id)
 grant_anchor_supplies()

func choose_route(value:String, replay:bool=false)->bool:
 if value not in Campaign.PLAYABLE or phase!="planning" or day!=1 or not choices.is_empty() or not purchases.is_empty() or not pending_binding.is_empty() or not pending_anchor_claim.is_empty():return false
 if value in bound_essences and not replay:return false
 route=value;replay_mode=replay;_binding_supplies();_build_schedule();return true

func _binding_supplies():
 if not applied_binding.is_empty() and applied_binding!=route:
  stock[applied_binding]=maxi(0,stock.get(applied_binding,0)-2);applied_binding="";binding_supplies_applied=false
 if route in bound_essences and applied_binding.is_empty():
  stock[route]=stock.get(route,0)+2;applied_binding=route;binding_supplies_applied=true

func restore_binding(bound,pending=""):
 if bound is Array:
  for essence in Campaign.canonical():
   if essence in bound and essence not in bound_essences:bound_essences.append(essence)
 if pending is String and pending in Campaign.PLAYABLE:pending_binding=pending;route=pending
 _binding_supplies()

func bind_pending()->bool:
 if pending_binding not in Campaign.PLAYABLE:return false
 if pending_binding not in bound_essences:bound_essences.append(pending_binding)
 pending_binding="";return true

func bind_fire()->bool:
 if pending_binding!="Fire":return false
 return bind_pending()

func report() -> Dictionary:
 return {"version": "2.0.0", "technique":field_technique, "contract":night_contract, "route":route, "replay":replay_mode, "branch_failures":branch_failures.duplicate(), "bound_essences":bound_essences.duplicate(),"pending_binding":pending_binding, "day": day, "bench_restock":bench_restock.duplicate(), "mana": mana, "seed": seed_value, "offer_seed": offer_rng.seed, "phase": phase, "seconds": snappedf(clock, 0.1), "tower_hp": hp, "night_choices": choices.duplicate(), "gold": gold, "bonuses": bonuses.duplicate(), "turret_pad": turret.pad, "deployments_left": deployments_left, "remaining_bottles": stock.duplicate(), "stats": stats.duplicate(true), "rival_outcome":rival_outcome, "rival_claims":rival_claims.duplicate(), "owned_anchors":owned_anchors.duplicate(), "pending_anchor":pending_anchor_claim,"active_synergies":active_synergies.duplicate(),"known_synergies":known_synergies.duplicate()}
