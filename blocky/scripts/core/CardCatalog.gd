class_name CardCatalog
extends RefCounted

## Loads all 351 Boost Stickers from res://blocky/data/cards.json, maintains the 96 individually
## implemented & verified active reward stickers, deterministic FNV-1a RNG, 6 handmade Pilots,
## 10 homemade cardboard Boss Puppets, and 33 Special Block definitions (zero emojis).

const NUM_GEMS := 4
const COLORS := ["Ruby", "Topaz", "Emerald", "Sapphire"]
const RANKS := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const MODES := ["Kids Adventure", "Score Attack", "Cosmic Rush", "Boss Rush"]

const SPECIAL_NAMES := [
	"Bomb", "Moon", "Star", "Lightning", "Rainbow", "Gold", "Diamond", "Ice", "Fire", "Black Hole",
	"Multiplier", "Clone", "Laser", "Jelly", "Echo", "Rocket", "Meteor", "Treasure", "Vortex", "UFO",
	"Portal", "Prism", "Magnet", "Crown", "Supernova", "Lucky", "Time", "Paint", "Galaxy", "Comet",
	"Swap", "Shield", "Nova"
]

const SPECIAL_EFFECTS := [
	"Blasts all 8 surrounding blocks in a 3x3 ring.",
	"Charges lunar power so your next Star pays +450 bonus points!",
	"Adds +150 bonus points (+450 when charged by a Moon!).",
	"Zaps its entire column straight through the board.",
	"Wild color helper for line bonuses plus +70 bonus points.",
	"Adds a +125 bottle-cap bonus to this move.",
	"Multiplies this move's score by x1.5!",
	"Clears every connected matching-color block in a chain!",
	"Ignites all 8 neighboring blocks for extra clear points (+500 vs Freeze-Tag).",
	"Blasts a huge 5x5 crater around the torn hole!",
	"Multiplies this move's score by x2!",
	"Repeats the bonus points of your last special block!",
	"Fires a horizontal beam hitting the first matching-color block in every row.",
	"Pays a wobbly mystery bonus between +0 and +500 points!",
	"Warps a 3x3 echo blast to the mirrored square across the board.",
	"Launches a cardboard rocket blasting its whole row and adjacent blocks!",
	"Scores +3 bonus points for every open square on the board.",
	"Blasts a surprise 3x3 treasure ring on the board!",
	"Wild majority color helper for pure lines plus +90 bonus points.",
	"Scores +85 extra points for every special block triggered this move!",
	"Blasts an 8-way star cross across rows, columns, and diagonals!",
	"Cuts a diagonal beam from top-left to bottom-right.",
	"Cuts a diagonal beam from top-right to bottom-left.",
	"Targets and blasts the farthest occupied corner block!",
	"Echoes the full point value of your last cleared line!",
	"Lucky 1-in-5 jackpot paying +1,500 points (+50 otherwise)!",
	"Chains and clears every matching Time block on the board!",
	"Triggers every other special block currently on the board!",
	"Paints all 8 surrounding blocks to match its own color!",
	"Blasts every block sharing its color across the entire board!",
	"Adds +2 seconds in Cosmic Rush (+120 bonus points in other modes).",
	"Adds +4 seconds in Cosmic Rush (+180 bonus points in other modes).",
	"Beams up the fullest column on the board (+40 pts per block)!"
]

const BOSSES := [
	"Cardboard Moon", "Paint Chameleon", "Paper-Ball Tosser", "Papier-Mâché Planet",
	"Fridge-Box Monster", "Torn-Paper Hole", "Wind-Up Alarm Clock",
	"Tick-Tock Sprinter", "Freeze-Tag Clock", "Bell-Ringer Boss"
]

const BOSS_RULES := [
	"Dims one color to 40% points (clear a pure line to lift +800!)",
	"Splashes a random color onto nearby blocks after each drop.",
	"Throws a crumpled paper block onto the marked square each move.",
	"Drops a chunky 2x2 papier-mâché rock every 4 moves.",
	"Freezes blocks in fridge-box ice (clear twice to break).",
	"Hungry torn hole pulls surrounding blocks inward each turn.",
	"Angry wind-up clock: only 12 moves to beat this board!",
	"Kitchen timer ticks 25% faster after 30 seconds.",
	"Ice freezes last half as long against this clock.",
	"Line clears add +2s, missed drops cost -2s!"
]

const PILOTS := [
	{
		"name": "Liam",
		"role": "Enthusiastic inventor",
		"card": "Wild Spark",
		"perk": "Find special blocks more often. (+6%)",
		"quips": ["I meant to do that!", "Watch this.", "Can we make a bigger one?"]
	},
	{
		"name": "Ezra",
		"role": "Excitable rescue pilot",
		"card": "Star Split",
		"perk": "Clear two or more lines together for 20% extra points.",
		"quips": ["Again!", "Rescue squad ready!", "I saw that coming."]
	},
	{
		"name": "Mako",
		"role": "Eager ace",
		"card": "Rocket Fuel",
		"perk": "Starts every board with Rocket and UFO ready to fire.",
		"quips": ["Full fins ahead!", "Ready for blast-off!", "Chomp-chomp, clear!"]
	},
	{
		"name": "Omi",
		"role": "Cheerful teacher",
		"card": "Shape Shifter",
		"perk": "Fusing two triangle halves pays +100 extra points.",
		"quips": ["Gold star move!", "Snug fit!", "Let me jot that down!"]
	},
	{
		"name": "Opi",
		"role": "Calm and thoughtful",
		"card": "Frostbite",
		"perk": "Breaking ice blocks pays +150 points (+1.5s freeze in Rush).",
		"quips": ["Nice and chill.", "Steady now.", "Cool move."]
	},
	{
		"name": "Lizzy",
		"role": "Starry lab scientist",
		"card": "Alien Tax",
		"perk": "Start with +1 extra Bottle Cap & +40% Spotlight color bonus.",
		"quips": ["Smooth cosmic glide!", "Starlight precision!", "Ooh, shiny cap!"]
	}
]

const SLOT5_NOVA_ALT := {
	"name": "Nova",
	"role": "Mischievous space cat",
	"card": "Alien Tax",
	"perk": "Start with +1 extra Bottle Cap & +40% Spotlight color bonus.",
	"quips": ["Ooh, shiny cap!", "Mine now!", "Adding that to my pack!"]
}

static func get_pilot_info(idx: int, use_nova_alt: bool = false) -> Dictionary:
	var ci := clampi(idx, 0, PILOTS.size() - 1)
	if ci == 5 and use_nova_alt:
		return SLOT5_NOVA_ALT
	var p: Dictionary = PILOTS[ci]
	# Liam and Ezra play as themselves. For anybody else they are Lemur and Eagle.
	# The rules can also run without the rest of the app, and then there are no players.
	var save: Node = Engine.get_main_loop().root.get_node_or_null("Save")
	if ci < 2 and save and save.pals():
		p = p.duplicate()
		p["name"] = save.cast(p["name"])
	return p

## 96 individually implemented and unit-tested Boost Stickers eligible for the active reward pool.
## All 351 catalog entries remain preserved in data/cards.json for the catalog archive.
const VERIFIED_CARD_IDS := [
	# Pilot starters & key mechanics
	318, 279, 82, 190, 56, 317, 120, 240, 300, 348,
	# Rank 0 (Common)
	0, 2, 6, 10, 12, 16, 20, 22, 26, 30, 32, 36, 40, 42, 46, 50, 52,
	# Rank 1 (Uncommon)
	1, 4, 8, 11, 14, 18, 21, 24, 28, 31, 34, 38, 41, 44, 48, 51, 54, 58,
	# Rank 2 (Rare)
	3, 7, 13, 17, 23, 27, 33, 37, 43, 47, 53, 57, 63, 67, 73, 77, 83, 87,
	# Rank 3 (Epic)
	5, 15, 25, 35, 45, 55, 65, 75, 85, 95, 105, 115, 125, 135, 145, 155, 165,
	# Rank 4 (Legendary)
	9, 19, 29, 39, 49, 59, 69, 79, 89, 99, 109, 119, 129, 139, 149, 159
]

static var _cards: Array = []
static var _by_name: Dictionary = {}
static var _verified_set: Dictionary = {}

static func get_cards() -> Array:
	if _cards.is_empty():
		_load_cards()
	return _cards

static func get_card(card_id: int) -> Dictionary:
	var all := get_cards()
	if card_id >= 0 and card_id < all.size():
		return all[card_id]
	return all[0]

static func find_card_id(card_name: String) -> int:
	get_cards()
	return int(_by_name.get(card_name, 0))

static func is_verified(card_id: int) -> bool:
	if _verified_set.is_empty():
		for cid in VERIFIED_CARD_IDS:
			_verified_set[int(cid)] = true
	return _verified_set.has(card_id)

static func get_verified_ids() -> Array:
	return VERIFIED_CARD_IDS.duplicate()

static func is_active_power(c: Dictionary) -> bool:
	return String(c.get("desc", "")).begins_with("ACTIVE TOOL:")

static func count_active_powers(build: Array) -> int:
	var n := 0
	for cid in build:
		if is_active_power(get_card(int(cid))):
			n += 1
	return n

static func _load_cards() -> void:
	var f := FileAccess.open("res://blocky/data/cards.json", FileAccess.READ)
	if f == null:
		push_error("CardCatalog: failed to open res://blocky/data/cards.json")
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_ARRAY:
		push_error("CardCatalog: invalid JSON in res://blocky/data/cards.json")
		return
	_cards = parsed
	_by_name.clear()
	for c in _cards:
		_by_name[String(c["name"])] = int(c["id"])

## Deterministic 32-bit FNV-1a string hash.
static func hash_str(s: String) -> int:
	var h: int = 2166136261
	for i in range(s.length()):
		h = (h ^ s.unicode_at(i)) & 0xFFFFFFFF
		h = (h * 16777619) & 0xFFFFFFFF
	return h if h != 0 else 1

## Deterministic LCG random integer in [0, n - 1], advancing state["r"].
static func rnd(state: Dictionary, n: int) -> int:
	if n <= 1:
		return 0
	var r: int = (int(state.get("r", 1)) * 1664525 + 1013904223) & 0xFFFFFFFF
	state["r"] = r
	return int((r >> 8) % n)

static func pick(state: Dictionary, arr: Array) -> Variant:
	if arr.is_empty():
		return null
	return arr[rnd(state, arr.size())]

static func pick_int(state: Dictionary, arr: PackedInt32Array) -> int:
	if arr.is_empty():
		return -1
	return arr[rnd(state, arr.size())]

static func generate_offers(run: Dictionary, g: Dictionary) -> Array:
	var all := get_cards()
	var build: Array = run.get("build", [])
	var lvl: int = int(run.get("level", 1))
	var mode: int = int(run.get("mode", 0))
	var seed_str: String = String(run.get("seed", "ORBIT"))
	var roll: int = int(g.get("roll", 0))
	var rng := {"r": hash_str("%s|offer|%d|%d" % [seed_str, lvl, roll])}

	var owned := {}
	for cid in build:
		owned[int(cid)] = true
	var active_capped := count_active_powers(build) >= 4

	var pool: Array = []
	for cid in VERIFIED_CARD_IDS:
		if owned.has(cid):
			continue
		if cid < 0 or cid >= all.size():
			continue
		var c: Dictionary = all[cid]
		if active_capped and is_active_power(c):
			continue
		if String(c["event"]) == "clock" and mode != 2:
			continue
		pool.append(cid)

	if pool.is_empty():
		return []

	var out: Array = []
	for _slot in range(3):
		if pool.is_empty():
			break
		var want_rank := 0
		var roll_r := rnd(rng, 100)
		if lvl >= 7:
			want_rank = 4 if roll_r < 22 else (3 if roll_r < 52 else (2 if roll_r < 80 else 1))
		elif lvl >= 4:
			want_rank = 4 if roll_r < 10 else (3 if roll_r < 32 else (2 if roll_r < 64 else 1))
		else:
			want_rank = 3 if roll_r < 12 else (2 if roll_r < 36 else (1 if roll_r < 72 else 0))

		var ranked: Array = []
		for cid in pool:
			if int(all[cid]["rank"]) == want_rank:
				ranked.append(cid)
		var chosen: int = int(pick(rng, ranked if not ranked.is_empty() else pool))
		out.append(chosen)
		pool.erase(chosen)
	return out

static func build_cosmic_fork(run: Dictionary, g: Dictionary) -> Variant:
	var lvl: int = int(run.get("level", 1))
	var mode: int = int(run.get("mode", 0))
	if mode == 0 or lvl < 2 or lvl >= 10 or (lvl % 2) != 0:
		return null
	var rng := {"r": hash_str("%s|fork|%d" % [String(run.get("seed", "ORBIT")), lvl])}
	var all := get_cards()
	var owned := {}
	for cid in run.get("build", []):
		owned[int(cid)] = true
	var rare_pool: Array = []
	for cid in VERIFIED_CARD_IDS:
		if not owned.has(cid) and not (g.get("options", []) as Array).has(cid) and cid < all.size() and int(all[cid]["rank"]) >= 2:
			if String(all[cid]["event"]) == "clock" and mode != 2:
				continue
			rare_pool.append(cid)
	var risk_card: int = int(pick(rng, rare_pool)) if not rare_pool.is_empty() else 14
	return {
		"safe": {"title": "Safe Route", "desc": "+2 Bottle Caps & normal next board", "cash": 2},
		"risk": {"title": "Meteor Shortcut", "desc": "Free Rare+ Sticker, but +4 frozen blocks next board", "card": risk_card, "frost": 4}
	}
