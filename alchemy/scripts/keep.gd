extends RefCounted
## What is remembered: the grimoire (for ever), the run (until it ends) and the settings.
const Siege := preload("res://alchemy/engine/siege.gd")
const Files := preload("res://alchemy/engine/save_files.gd")
const Checkpoint := preload("res://alchemy/engine/run_checkpoint.gd")
static var BOOK: String: get = book_at
static var RUN: String: get = run_at
static var SETTINGS: String: get = settings_at
static var DUSK: String: get = dusk_at
## Asked for every time, because in the family app each player has a folder of their own.
static func book_at() -> String: return (str(Engine.get_meta("alchemy_home", "user://")) + "") + "grimoire.json"
static func run_at() -> String: return (str(Engine.get_meta("alchemy_home", "user://")) + "") + "run.dat"
static func dusk_at() -> String: return (str(Engine.get_meta("alchemy_home", "user://")) + "") + "dusk.dat"
static func settings_at() -> String: return (str(Engine.get_meta("alchemy_home", "user://")) + "") + "settings.json"

static func settings() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	return d if d is Dictionary else {}

static func keep_settings(d: Dictionary) -> bool: return Files.replace(SETTINGS, JSON.stringify(d).to_utf8_buffer())

## A new run that knows everything in the book.
static func fresh(gentle: bool) -> RefCounted:
	var s := Siege.new(randi_range(1, 999999999))
	s.gentle = gentle
	s.offer_rng.seed = randi()
	learn(s, Files.read_knowledge(BOOK).record)
	# A name that already holds is not played again by accident
	if s.route in s.bound_essences and not s.replay_mode: s.choose_route(Siege.Campaign.next_playable(s.bound_essences), Siege.Campaign.complete(s.bound_essences))
	return s

static func learn(s, r: Dictionary) -> void:
	if r.is_empty(): return
	if r.get("route", "Fire") in Siege.Campaign.PLAYABLE: s.route = r.get("route", "Fire")
	for k in r.get("recipes", {}): if k in Siege.POTIONS and r.recipes[k] == true: s.known_recipes[k] = true
	for k in r.get("trials", {}):
		var pair: PackedStringArray = str(k).split("+")
		if pair.size() != 2 or pair[0] == pair[1] or not pair[0] in Siege.Night.DATA.essences or not pair[1] in Siege.Night.DATA.essences: continue
		var made := "No stable recipe"
		for q in Siege.Night.RECIPES: if pair[0] in q.ingredients and pair[1] in q.ingredients: made = q.id
		if r.trials[k] == made: s.tried_combos[k] = made
	for k in r.get("essences", []): if k in Siege.Night.DATA.essences and not k in s.discovered_essences: s.discovered_essences.append(k)
	s.replay_mode = r.get("replay_mode", false) == true
	for k in r.get("branch_failures", {}): if k in Siege.Campaign.PLAYABLE: s.branch_failures[k] = clampi(int(r.branch_failures[k]), 0, 999999)
	s.restore_progress(r.get("anchors", []), r.get("rival_claims", []), r.get("pending_anchor", ""))
	s.restore_binding(r.get("bound_essences", []), r.get("pending_binding", ""))
	s._build_schedule()
	s.furthest_night = clampi(int(r.get("furthest_night", 1)), 1, 9)
	for k in r.get("spell_synergies", []): if k in Siege.Synergies.DATA and not k in s.known_synergies: s.known_synergies.append(k)

static func write_book(s) -> bool:
	for k in s.active_essences: if not k in s.discovered_essences: s.discovered_essences.append(k)
	# A book from a newer version of the game is never written over
	if Files.read_knowledge(BOOK).get("incompatible", false): return false
	return Files.write_knowledge(BOOK, {version = 7, route = s.route, replay_mode = s.replay_mode, branch_failures = s.branch_failures, furthest_night = s.furthest_night,
		bound_essences = s.bound_essences, pending_binding = s.pending_binding, recipes = s.known_recipes, trials = s.tried_combos, essences = s.discovered_essences,
		anchors = s.owned_anchors, rival_claims = s.rival_claims, pending_anchor = s.pending_anchor_claim, spell_synergies = s.known_synergies})

static func write_run(s) -> bool: return Checkpoint.write(RUN, s, {})
static func drop_run() -> void: if FileAccess.file_exists(RUN): DirAccess.remove_absolute(RUN)
static func read_run() -> RefCounted:
	if not FileAccess.file_exists(RUN): return null
	return Checkpoint.read(RUN).get("sim")

## How things stood when the big door was opened. A night that is lost starts again from here.
static func write_dusk(s) -> bool: return Checkpoint.write(DUSK, s, {})
static func read_dusk() -> RefCounted: return Checkpoint.read(DUSK).get("sim") if FileAccess.file_exists(DUSK) else null
## The same night, with the tower patched up and two more bottles. Whatever was learned stays learned.
static func again(lost) -> RefCounted:
	var s := read_dusk()
	if s == null or s.day != lost.day or s.route != lost.route: return null
	s.hp = maxf(s.hp, 70)
	for b in ["Fire", "Water"]: s.stock[b] = s.stock.get(b, 0) + 1
	for k in lost.known_synergies: if not k in s.known_synergies: s.known_synergies.append(k)
	return s
