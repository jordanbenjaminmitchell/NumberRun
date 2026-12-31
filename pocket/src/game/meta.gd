class_name Meta
extends RefCounted
## Lifetime progression: milestones unlock Perks and Cues across runs.
## Stored in user://settings.cfg, section "meta". A fresh profile starts with
## the Classic Maple cue and the core Perk pool.

static var PATH: String:
	get: return PocketPaper.home("settings.cfg")

## id -> {name, hint, perks, cue}
const MILESTONES := {
	"first_clear": {"name": "First Clear", "hint": "Clear your first table", "perks": [], "cue": "posts"},
	"bank": {"name": "Angles", "hint": "Sink a bank shot", "perks": ["precision", "boomerang", "stun", "afterburner"], "cue": ""},
	"boss": {"name": "Boss Breaker", "hint": "Clear a table with a special rule", "perks": ["ricochet", "cushion", "geometry", "tracer"], "cue": "hotrod"},
	"triple": {"name": "Hat Trick", "hint": "Sink 3 or more balls in one shot", "perks": ["supernova", "fusion", "domino"], "cue": ""},
	"streak5": {"name": "On Fire", "hint": "Get On fire (Heat 3)", "perks": ["rhythm", "hothand", "comeback"], "cue": "gravity"},
	"pots40": {"name": "Regular", "hint": "Sink 40 balls in total", "perks": ["lowball", "highball", "fibonacci", "rotation", "moneyball"], "cue": ""},
	"table6": {"name": "Deep Run", "hint": "Clear table 6", "perks": ["venture", "hunter", "coupon", "overflow", "thrift"], "cue": "gilded"},
	"big": {"name": "Big Number", "hint": "Score 1,000 or more in one shot", "perks": ["echo", "glasscannon", "minimalist"], "cue": ""},
	"lab": {"name": "Field Work", "hint": "Clear a table on special cloth", "perks": ["featherweight", "velvet", "migration"], "cue": ""},
	"win": {"name": "Pocket Scientist", "hint": "Win a run", "perks": ["collector", "oracle"], "cue": "glass"},
	"combos10": {"name": "Chain Gang", "hint": "Sink 10 combinations in total", "perks": [], "cue": "portals"},
	"banks10": {"name": "Rail Bird", "hint": "Sink 10 bank shots in total", "perks": [], "cue": "walls"},
	"hot15": {"name": "Heat Seeker", "hint": "Sink 15 balls into hot pockets in total", "perks": [], "cue": "trapdoors"},
	"eightlast": {"name": "Saved for Last", "hint": "Sink the 8 when it is the only ball left on the table", "perks": ["lastcall", "darkhorse", "trouble"], "cue": "black"},
	"suited": {"name": "Suited Up", "hint": "Sink 2 or more solids, or 2 or more stripes, in one shot", "perks": ["solidsonly", "stripesonly", "lastsolid", "laststripe"], "cue": ""},
	"pots100": {"name": "Old Hand", "hint": "Sink 100 balls in total", "perks": ["masse"], "cue": "numbers"},
	"items5": {"name": "Handy", "hint": "Use 5 Catalysts in total", "perks": [], "cue": "gearhead"},
	"table4": {"name": "Halfway There", "hint": "Clear table 4", "perks": [], "cue": "lean"},
	"collector3": {"name": "Odd Collection", "hint": "Clear a table with 3 Exotic balls in your rack", "perks": [], "cue": "alchemist"},
	"rich": {"name": "Well Funded", "hint": "Hold $30 at once", "perks": ["gold"], "cue": ""},
}

var earned: Array = []
var max_handicap := 0          # highest difficulty unlocked
var lifetime_pots := 0
var lifetime_combos := 0
var lifetime_banks := 0
var lifetime_hot := 0
var lifetime_items := 0
var lifetime_tables := 0        # tables cleared, all runs
var seen_tips: Array = []       # one-time introductions already shown
const INTRO_TABLES := 6         # until this many tables are cleared, systems arrive gradually
var unlock_all := false   # bots, tests and dev builds
var dev_mode := false     # the Developer mode setting: everything open


func load_file() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	earned = (c.get_value("meta", "earned", []) as Array).filter(func(x): return MILESTONES.has(x))
	max_handicap = int(c.get_value("meta", "handicap", 0))
	lifetime_pots = int(c.get_value("meta", "pots", 0))
	lifetime_combos = int(c.get_value("meta", "combos", 0))
	lifetime_banks = int(c.get_value("meta", "banks", 0))
	lifetime_hot = int(c.get_value("meta", "hot", 0))
	lifetime_items = int(c.get_value("meta", "items", 0))
	lifetime_tables = int(c.get_value("meta", "tables", 0))
	seen_tips = c.get_value("meta", "tips", [])


func save_file() -> void:
	var c := ConfigFile.new()
	c.load(PATH)
	c.set_value("meta", "earned", earned)
	c.set_value("meta", "handicap", max_handicap)
	c.set_value("meta", "pots", lifetime_pots)
	c.set_value("meta", "combos", lifetime_combos)
	c.set_value("meta", "banks", lifetime_banks)
	c.set_value("meta", "hot", lifetime_hot)
	c.set_value("meta", "items", lifetime_items)
	c.set_value("meta", "tables", lifetime_tables)
	c.set_value("meta", "tips", seen_tips)
	c.save(PATH)


## Everything open: for bots and tests, or with Developer mode on.
func all_open() -> bool:
	return unlock_all or dev_mode


## The highest difficulty you may pick.
func handicap_cap() -> int:
	return Catalog.HANDICAPS.size() - 1 if all_open() else max_handicap


func locked_perks() -> Array:
	if all_open():
		return []
	var out: Array = []
	for m in MILESTONES:
		if not earned.has(m):
			out.append_array(MILESTONES[m].perks)
	return out


func cue_unlocked(id: String) -> bool:
	if all_open() or id == "maple":
		return true
	for m in MILESTONES:
		if MILESTONES[m].cue == id:
			return earned.has(m)
	return true


func cue_hint(id: String) -> String:
	for m in MILESTONES:
		if MILESTONES[m].cue == id:
			return MILESTONES[m].hint
	return ""


func perk_hint(id: String) -> String:
	for m in MILESTONES:
		if (MILESTONES[m].perks as Array).has(id):
			return MILESTONES[m].hint
	return ""


func progress() -> String:
	return "%d / %d milestones" % [earned.size(), MILESTONES.size()]


## --- event hooks. Each returns the milestones newly earned (usually none).
func on_shot(res: Dictionary, run: RunState) -> Array:
	if not res.get("scored", false):
		return []
	lifetime_pots += res.potted.size()
	var got: Array = []
	if int(res.get("banks", 0)) > 0:
		got.append("bank")
	if res.potted.size() >= 3:
		got.append("triple")
	if run.heat >= Scorer.HEAT_FIRE:
		got.append("streak5")
	if lifetime_pots >= 40:
		got.append("pots40")
	if lifetime_pots >= 100:
		got.append("pots100")
	if res.total >= 1000:
		got.append("big")
	lifetime_combos += int(res.get("combos", 0))
	lifetime_banks += int(res.get("banks", 0))
	lifetime_hot += int(res.get("hot_pots", 0))
	if lifetime_combos >= 10:
		got.append("combos10")
	if lifetime_banks >= 10:
		got.append("banks10")
	if lifetime_hot >= 15:
		got.append("hot15")
	if run.money >= 30:
		got.append("rich")
	if res.get("last_eight", false):
		got.append("eightlast")
	var potted: Array = res.potted
	if potted.filter(func(n): return n <= 7).size() >= 2 or potted.filter(func(n): return n >= 9).size() >= 2:
		got.append("suited")
	return _earn(got)


func on_table_cleared(run: RunState) -> Array:
	lifetime_tables += 1
	var got: Array = ["first_clear"]
	var t := run.current()
	if t.get("anomaly", "") != "":
		got.append("boss")
	if run.table_index >= 3:
		got.append("table4")
	if run.ball_kinds.size() >= 3:
		got.append("collector3")
	if run.table_index >= 5:
		got.append("table6")
	if t.lab != "standard":
		got.append("lab")
	return _earn(got)


## New players meet the game a piece at a time until they have cleared a few tables.
func is_intro() -> bool:
	return not all_open() and lifetime_tables < INTRO_TABLES


## True the first time a tip is asked for; it is then remembered as seen.
func first_time(tip: String) -> bool:
	if seen_tips.has(tip):
		return false
	seen_tips.append(tip)
	save_file()
	return true


func on_item_used() -> Array:
	lifetime_items += 1
	return _earn(["items5"]) if lifetime_items >= 5 else []


## Winning at the highest unlocked Handicap opens the next one. Returns newly earned milestones.
func on_win(handicap: int = 0) -> Array:
	if handicap >= max_handicap:
		max_handicap = mini(handicap + 1, Catalog.HANDICAPS.size() - 1)
	return _earn(["win"])


func _earn(ids: Array) -> Array:
	var fresh: Array = []
	for m in ids:
		if not earned.has(m):
			earned.append(m)
			fresh.append(m)
	save_file()
	return fresh


## Human-readable summary of what a milestone unlocks.
static func reward_text(id: String) -> String:
	var m: Dictionary = MILESTONES[id]
	var parts: Array = []
	if m.cue != "":
		parts.append(Catalog.CUES[m.cue].name)
	for f in m.perks:
		parts.append(Catalog.PERKS[f].name)
	return ", ".join(parts)
