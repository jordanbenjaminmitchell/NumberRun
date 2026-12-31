extends RefCounted
## Checkpoints use Variant bytes to preserve 64-bit RNG values and combat vectors.
const Siege = preload("res://alchemy/engine/siege.gd")
const SaveFiles = preload("res://alchemy/engine/save_files.gd")
const VERSION = 1
const MAX_BYTES = 8 * 1024 * 1024
const FIELDS = [
 "phase", "day", "route", "clock", "hp", "mana", "actions", "gold", "fate",
 "active_essences", "known_recipes", "tried_combos", "bonuses", "pages", "mods",
 "purchases", "offers", "deployments_left", "stock", "enemies", "projectiles",
 "zones", "events", "schedule", "next_spawn", "next_id", "cast_cooldown", "turret",
 "stats", "choices", "unlocked_spells", "discovered_essences", "spell_cooldowns",
 "buffs", "constructs", "delayed", "tests_this_night", "turret_fired", "pulse_clock",
 "prefer_marked_targets", "rival_outcome", "owned_anchors", "rival_claims",
 "run_anchor_claims", "applied_anchors", "pending_anchor_claim", "active_synergies",
 "known_synergies", "bench_restock", "bound_essences", "pending_binding",
 "applied_binding", "binding_supplies_applied", "spawn_queue", "tower_corrosion",
 "anchor_pulse", "supply_day", "furthest_night", "tower_cooldown", "night_contract", "field_technique", "branch_failures", "replay_mode", "gentle", "held", "held_all"
]

static func snapshot(sim, presentation:Dictionary)->Dictionary:
 var fields = {}
 for field in FIELDS:
  fields[field] = sim.get(field)
 return {
  "version": VERSION, "fields": fields.duplicate(true), "seed": sim.seed_value,
  "rng_state": sim.rng.state, "offer_seed": sim.offer_rng.seed,
  "offer_state": sim.offer_rng.state, "rival": sim.rival.duplicate(true),
  "presentation": presentation
 }

static func write(path:String, sim, presentation:Dictionary)->bool:
 var payload = var_to_bytes(snapshot(sim, presentation))
 if payload.size() > MAX_BYTES:
  return false
 return SaveFiles.replace(path, _digest(payload) + payload)

static func read(path:String)->Dictionary:
 var file = FileAccess.open(path, FileAccess.READ)
 if file == null or file.get_length() <= 32 or file.get_length() > MAX_BYTES + 32:
  return {}
 var digest = file.get_buffer(32)
 var payload = file.get_buffer(file.get_length() - 32)
 file.close()
 if digest != _digest(payload):
  return {}
 var record = bytes_to_var(payload)
 return restore(record) if record is Dictionary else {}

static func restore(record:Dictionary)->Dictionary:
 if record.get("version") != VERSION or not record.get("fields") is Dictionary:
  return {}
 for key in ["seed", "rng_state", "offer_seed", "offer_state"]:
  if not record.get(key) is int:
   return {}
 var fields:Dictionary = record.fields.duplicate(true)
 if fields.get("phase") not in ["planning", "siege", "victory"] or fields.get("route") not in Siege.Campaign.PLAYABLE:
  return {}
 if not fields.get("day") is int or not fields.day in range(1, 10):
  return {}
 if not _valid_runtime(fields):return {}
 var sim = Siege.new(record.seed)
 for field in FIELDS:
  if not fields.has(field):
   if field in ["branch_failures", "replay_mode", "gentle", "held", "held_all"]:continue
   return {}
  var expected = typeof(sim.get(field))
  var actual = typeof(fields[field])
  if actual != expected and not (actual in [TYPE_FLOAT, TYPE_INT] and expected in [TYPE_FLOAT, TYPE_INT]):
   return {}
  sim.set(field, fields[field])
 if not is_finite(sim.clock) or sim.clock < 0 or sim.clock > Siege.WAVE_END or not is_finite(sim.hp):
  return {}
 sim.rng.state = record.rng_state
 sim.offer_rng.seed = record.offer_seed
 sim.offer_rng.state = record.offer_state
 var saved_rival = record.get("rival")
 if not saved_rival is Dictionary:
  return {}
 sim.rival = saved_rival
 var found_rival = false
 for enemy in sim.enemies:
  if not enemy is Dictionary:
   return {}
  if enemy.get("id", -2) == saved_rival.get("id", -1):
   sim.rival = enemy
   found_rival = true
 if sim.rival_outcome == "active" and not found_rival:
  return {}
 var presentation = record.get("presentation", {})
 if not presentation is Dictionary:
  return {}
 return {"sim": sim, "presentation": presentation}

static func _digest(payload:PackedByteArray)->PackedByteArray:
 var context = HashingContext.new()
 context.start(HashingContext.HASH_SHA256)
 context.update(payload)
 return context.finish()

## Validate collections before assigning them to a live simulation. A valid checksum
## detects incomplete writes; it does not establish that nested state is playable.
static func _valid_runtime(f:Dictionary)->bool:
 if not SaveFiles.safe_value(f):return false
 for key in ["enemies","projectiles","zones","constructs","delayed","schedule","spawn_queue"]:
  if not f.get(key) is Array:return false
 for key in ["stats","stock","turret","known_recipes","bonuses","offers"]:
  if not f.get(key) is Dictionary:return false
 for key in ["hp","mana","gold","actions","deployments_left","next_spawn","next_id"]:
  if not (f.get(key) is int or f.get(key) is float):return false
 if f.hp<0 or f.hp>100 or f.mana<0 or f.mana>100000 or f.gold<0 or f.gold>10000000:return false
 if f.actions<0 or f.actions>100 or f.deployments_left<0 or f.deployments_left>20:return false
 for key in ["actions","deployments_left","next_spawn","next_id"]:
  if f[key]!=floorf(f[key]):return false
 if f.next_spawn<0 or f.next_spawn>f.schedule.size() or f.next_spawn!=floorf(f.next_spawn):return false
 if f.next_id<0 or f.next_id!=floorf(f.next_id):return false
 for kind in f.stock:
  if kind not in Siege.POTIONS or not _number(f.stock[kind],0,100000):return false
  if f.stock[kind]!=floorf(f.stock[kind]):return false
 var ids={}
 var prototype=Siege.new(1);prototype.route=f.route;prototype.day=f.day
 var samples={}
 for e in f.enemies:
  if not e is Dictionary or e.get("kind") not in Siege.ENEMIES:return false
  if not samples.has(e.kind):samples[e.kind]=prototype.spawn(e.kind)
  if not _shape(e,samples[e.kind]):return false
  if e.id<0 or e.id>=f.next_id or ids.has(e.id):return false
  ids[e.id]=true
  if e.x<0 or e.x>2000 or e.y<0 or e.y>800 or e.max_hp<=0 or e.max_hp>1000000:return false
  if not _number(e.base_speed,0,2000) or not _number(e.base_armor,0,100000):return false
  if e.get("lane","") not in ["","bridge"]:return false
  for value in e.status.values():
   if not _number(value,0,1000000):return false
  for effect in e.effects.values():
   if not effect is Dictionary or not _shape(effect,{"life":0.0,"burn":0.0,"dot":0.0,"bleed":0.0,"erode":0.0,"source":""}):return false
 var previous=-1.0
 for entry in f.schedule:
  if not entry is Dictionary or entry.get("kind") not in Siege.ENEMIES or not _number(entry.get("time"),0,30) or not _number(entry.get("x"),0,2000):return false
  if entry.time<previous:return false
  previous=entry.time
 for projectile in f.projectiles:
  if not projectile is Dictionary or not _shape(projectile,{"kind":"","from":Vector2.ZERO,"to":Vector2.ZERO,"duration":0.0,"elapsed":0.0}):return false
  if projectile.kind not in Siege.POTIONS and projectile.kind!="Spell":return false
  if projectile.duration<=0 or projectile.duration>10 or projectile.elapsed<0 or projectile.elapsed>projectile.duration+.1:return false
 for zone in f.zones:
  if not zone is Dictionary or not _shape(zone,{"kind":"","x":0.0,"radius":0.0,"life":0.0,"source":""}):return false
  if zone.radius<0 or zone.radius>2000:return false
 for construct in f.constructs:
  if not construct is Dictionary or not _shape(construct,{"kind":"","x":0.0,"life":0.0,"max_life":0.0,"pulse":0.0}):return false
  if construct.kind not in Siege.Night.SPELLS:return false
 for delayed in f.delayed:
  if not delayed is Dictionary or not _shape(delayed,{"life":0.0,"point":Vector2.ZERO,"profile":{},"source":""}):return false
 for queued in f.spawn_queue:
  if not queued is Dictionary or queued.get("kind") not in Siege.ENEMIES or not _number(queued.get("x"),0,2000):return false
 for event in f.get("events",[]):
  if not event is Dictionary or not (event.get("type") is String or event.get("type") is StringName):return false
  for key in ["pos","from","to"]:
   if event.has(key) and not event[key] is Vector2:return false
  for key in ["kind","label","phase"]:
   if event.has(key) and not (event[key] is String or event[key] is StringName):return false
 if not _shape(f.turret,prototype.turret):return false
 if f.turret.pad not in [-1,0,1,2] or not _number(f.turret.life,0,120) or not _number(f.turret.shots,0,10000):return false
 if not f.turret.load.is_empty() and f.turret.load not in Siege.POTIONS:return false
 if not _shape(f.stats,prototype.stats):return false
 if f.stats.has("tower_damage_bands"):
  var bands=f.stats.tower_damage_bands
  if not bands is Array or bands.size()!=3 or not bands.all(func(value):return _number(value,0,100000)):
   return false
 if f.stats.has("contract_counter_done") and not f.stats.contract_counter_done is bool:
  return false
 if f.stats.has("cast_stops"):
  if not f.stats.cast_stops is Dictionary:
   return false
  for count in f.stats.cast_stops.values():
   if not count is int or count<0:
    return false
 for key in ["active_essences","discovered_essences","bound_essences"]:
  if not _ids(f.get(key),Siege.Campaign.canonical()):return false
 if f.bound_essences.size()!=Siege.Campaign.valid_bindings(f.bound_essences).size():return false
 if not _ids(f.get("unlocked_spells"),Siege.Night.SPELLS.keys()):return false
 if not _ids(f.get("pages"),Siege.Night.PAGES.map(func(item):return item.id)):return false
 if not _ids(f.get("mods"),Siege.Night.TURRET_MODS.map(func(item):return item.id)):return false
 if not _ids(f.get("purchases"),Siege.Night.SHOP.map(func(item):return item.id)):return false
 if not _ids(f.get("owned_anchors"),Siege.Night.DATA.anchors.map(func(item):return item.id)):return false
 if f.get("pending_binding","")!="" and f.pending_binding not in Siege.Campaign.PLAYABLE:return false
 for key in f.known_recipes:
  if key not in Siege.POTIONS or not f.known_recipes[key] is bool:return false
 for value in f.bonuses.values():
  if not _number(value,-100000,100000):return false
 for key in ["buffs","spell_cooldowns"]:
  if not f.get(key) is Dictionary:return false
  for id in f[key]:
   if id not in Siege.Night.SPELLS or not _number(f[key][id],0,10000):return false
 for category in f.offers:
  if category not in ["gather","read","turret"] or not f.offers[category] is Array:return false
  for offer in f.offers[category]:
   if not offer is Dictionary or not _shape(offer,{"id":"","title":"","text":"","effect":{}}):return false
   for key in offer.effect:
    if key in ["unlockSpell","unlockEssence"]:
     if not offer.effect[key] is String:return false
    elif not _number(offer.effect[key],-100000,100000):return false
 return true

static func _ids(value,allowed:Array)->bool:
 if not value is Array:return false
 for item in value:
  if not (item is String or item is StringName) or item not in allowed:return false
 return true

static func _number(value,low:float,high:float)->bool:
 return (value is int or value is float) and is_finite(value) and value>=low and value<=high

static func _shape(record:Dictionary,sample:Dictionary)->bool:
 for key in sample:
  if not record.has(key):return false
  var expected=typeof(sample[key]);var actual=typeof(record[key])
  if actual!=expected and not (actual in [TYPE_INT,TYPE_FLOAT] and expected in [TYPE_INT,TYPE_FLOAT]):return false
 return true
