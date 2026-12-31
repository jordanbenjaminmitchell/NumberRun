extends Node
## Stars, shop items, settings and practice notes. Everything stays on this device.
## Player 1 keeps the first save file, so nothing is lost for anyone who was already playing.
const LIST := "user://players.cfg"
const MOST := 4
const OTHERS := ["siren.json", "blocky.json"]
const PACES := ["wait", "slow", "fast"]
var cfg := ConfigFile.new()

var people := ConfigFile.new()
var who := 1

func _ready() -> void:
	read_file(people, LIST)
	find_lost()
	if not people.has_section("1"): enlist(1, 1, "")
	who = people.get_value("now", "id", 1)
	if not people.has_section(str(who)): who = 1
	open_save()
	lion_for_liam()
	eagle_for_ezra()

## Liam is a lion now, with Jack. This happens once, and after that he can be anybody.
func lion_for_liam() -> void:
	if people.get_value("now", "lion", false): return
	people.set_value("now", "lion", true)
	for i in players(): if call_of(i) == "liam": people.set_value(str(i), "face", -1)
	keep_list()
## And once, Ezra becomes the eagle, unless he picked somebody from the crew himself.
func eagle_for_ezra() -> void:
	if people.get_value("now", "eagle", false): return
	people.set_value("now", "eagle", true)
	for i in players(): if call_of(i) == "ezra" and face(i) >= 0: people.set_value(str(i), "face", -2)
	keep_list()

## Somebody whose things are here but who is missing from the list gets their place back.
func find_lost() -> void:
	for i in range(1, MOST + 1):
		if people.has_section(str(i)) or not FileAccess.file_exists(save_path(i)): continue
		var c := ConfigFile.new()
		read_file(c, save_path(i))
		enlist(i, int(c.get_value("me", "face", i)), str(c.get_value("me", "name", "")))
		if str(c.get_value("me", "call", "")) in CALLS:
			people.set_value(str(i), "call", c.get_value("me", "call"))
			keep_list()

## A truck friend who left the shop. Whoever had bought her gets the 35 stars back, once.
func gone_rider() -> void:
	var gone := "rider_nova"
	if cfg.get_value("fam", "friends", []).has("c_nova"): cfg.set_value("fam", "friends", cfg.get_value("fam", "friends").filter(func(f): return f != "c_nova"))
	if not cfg.has_section_key("shop", "own_" + gone): return
	cfg.erase_section_key("shop", "own_" + gone)
	if cfg.get_value("shop", "wear_rider", "") == gone or cfg.get_value("shop", "wear_rider", "") == "nova": cfg.set_value("shop", "wear_rider", "")
	cfg.set_value("shop", "stars", int(cfg.get_value("shop", "stars", 0)) + 35)

## The list of players, always written the safe way.
func keep_list() -> void: write_file(people, LIST)

func open_save() -> void:
	cfg = ConfigFile.new()
	read_file(cfg, save_path())
	gone_rider()
	if not cfg.has_section_key("shop", "stars"):
		var n := 0
		if cfg.has_section("stars"):
			for k in cfg.get_section_keys("stars"): n += int(cfg.get_value("stars", k))
		cfg.set_value("shop", "stars", n)

## Written beside the old file and then swapped in, so a dead battery in the middle can not wipe anything.
## The copy is only replaced by a file that is known to be good.
static func write_file(c: ConfigFile, path: String) -> void:
	if c.save(path + ".tmp") != OK: return
	if FileAccess.file_exists(path):
		if not fine.has(path):
			var old := ConfigFile.new()
			fine[path] = old.load(path) == OK and not old.get_sections().is_empty()
		if fine[path]: DirAccess.copy_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(path + ".tmp", path) == OK: fine[path] = not c.get_sections().is_empty()
static var fine := {}

## Falls back to the copy from just before when a file is damaged.
static func read_file(c: ConfigFile, path: String) -> void:
	fine.erase(path)
	if c.load(path) == OK and not c.get_sections().is_empty(): return
	c.clear()
	if c.load(path + ".bak") != OK: c.clear()

# ---------------------------------------------------------------- players
func folder(id := who) -> String:
	return "user://" if id == 1 else "user://player_%d/" % id

func save_path(id := who) -> String:
	return folder(id) + "save.cfg"

func paint_path(n: String) -> String:
	return folder() + "paint/%s.png" % n

func enlist(id: int, face: int, name: String) -> void:
	var fresh := name.strip_edges().left(16)
	# A new name also changes what the voice says
	if fresh != str(people.get_value(str(id), "name", "")):
		if people.has_section_key(str(id), "call"): people.erase_section_key(str(id), "call")
		if FileAccess.file_exists(own_name(id)): DirAccess.remove_absolute(ProjectSettings.globalize_path(own_name(id)))
	people.set_value(str(id), "face", real_face(face))
	people.set_value(str(id), "name", fresh)
	write_file(people, LIST)

func players() -> Array:
	var out: Array = []
	for i in range(1, MOST + 1): if people.has_section(str(i)): out.append(i)
	return out

func face(id := who) -> int: return real_face(int(people.get_value(str(id), "face", 1)))
## A number from 1 to 9, or somebody from the crew, who have numbers below zero.
static func real_face(f: int) -> int: return -6 if f == -7 else f if f < 0 and f >= -8 else clampi(f, 1, 9)

func name_of(id := who) -> String:
	var n: String = people.get_value(str(id), "name", "")
	return n if n != "" else "Player %d" % id

# ---------------------------------------------------------------- who the voice talks to
const CALLS := ["name", "liam", "ezra", "both", "none"]
const CALL_NAMES := {liam = "Liam", ezra = "Ezra", both = "Liam and Ezra", name = "My name", none = "No name"}

## Which name the voice says: liam, ezra, both or none. Someone called Liam is Liam until the setting says otherwise.
func call_of(id := who) -> String:
	var c := str(people.get_value(str(id), "call", ""))
	if c in CALLS and (c != "name" or can_say(id)): return c
	var n := str(people.get_value(str(id), "name", "")).strip_edges().to_lower()
	return n if n in ["liam", "ezra"] else "name" if can_say(id) else "none"

# ---- names that are not Liam or Ezra
var bank := {}
const PLAIN := {"a": "\u00e0\u00e1\u00e2\u00e3\u00e4\u00e5", "c": "\u00e7", "e": "\u00e8\u00e9\u00ea\u00eb", "i": "\u00ec\u00ed\u00ee\u00ef", "n": "\u00f1", "o": "\u00f2\u00f3\u00f4\u00f5\u00f6", "u": "\u00f9\u00fa\u00fb\u00fc", "y": "\u00fd\u00ff"}

## A name the way the recordings spell it: "Zo\u00eb " is zoe.
static func plain(n: String) -> String:
	var out := ""
	for c in n.strip_edges().to_lower():
		for k in PLAIN: if c in PLAIN[k]: c = k
		if c >= "a" and c <= "z": out += c
	return out

## The recorded name of a player, or nothing.
func said_name(id := who) -> String:
	if bank.is_empty(): bank = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
	var k := plain(str(people.get_value(str(id), "name", "")))
	return k if bank.has(k) and not k in ["liam", "ezra"] else ""

## A name that a grown-up recorded on this device.
func own_name(id := who) -> String: return "user://name_%d.wav" % id

func can_say(id := who) -> bool:
	return said_name(id) != "" or str(people.get_value(str(id), "name", "")) != "" and FileAccess.file_exists(own_name(id))

## The way the recordings spell a typed name, or nothing when nobody recorded it.
func known(n: String) -> String:
	if bank.is_empty(): said_name()
	return plain(n) if bank.has(plain(n)) else ""

## True for everybody except Liam and Ezra. Then the child in the story books is the player, with their own name.
func pals() -> bool: return call_of() in ["none", "name"]

func set_call(c: String) -> void:
	people.set_value(str(who), "call", c)
	write_file(people, LIST)

func next_call() -> String:
	var list := CALLS.filter(func(c): return c != "name" or can_say())
	set_call(list[(list.find(call_of()) + 1) % list.size()])
	return call_of()

## Liam and Ezra are always on the list. Whoever is missing when the app starts comes back, and nobody who is there is touched.
const REGULARS := [["Liam", -1], ["Ezra", -2]]
var newcomers := false       # nobody ever played on this device
func regulars() -> void:
	newcomers = stranger()
	for q in REGULARS:
		if players().any(func(i): return str(people.get_value(str(i), "name", "")).strip_edges().to_lower() == q[0].to_lower()): continue
		var id := 1
		if stranger(): enlist(1, q[1], q[0])
		else: id = add_player(q[1], q[0])
		if id == 0: return
		# Somebody new sees every game once, and every card that explains one
		if id == who:
			for k in ["on", "tour"]: cfg.set_value("first", k, true)
			write()
			continue
		var c := ConfigFile.new()
		for k in ["on", "tour"]: c.set_value("first", k, true)
		write_file(c, save_path(id))

## True until somebody has said who is playing.
func stranger() -> bool:
	return players().size() == 1 and str(people.get_value(str(who), "name", "")) == "" and not people.has_section_key(str(who), "call")

## Put away one player's things and take out another's.
func switch_to(id: int) -> void:
	if id == who or not people.has_section(str(id)): return
	write()
	who = id
	people.set_value("now", "id", id)
	write_file(people, LIST)
	open_save()
	Art.load_paint()
	Sound.refresh()

## Makes room for one more and returns its number, or 0 when all four are taken.
func add_player(face_n: int, name: String) -> int:
	for i in range(1, MOST + 1):
		if people.has_section(str(i)): continue
		clear_folder(i)
		DirAccess.make_dir_recursive_absolute(folder(i) + "paint")
		enlist(i, face_n, name)
		return i
	return 0

## Player 1 can not be removed, and neither can the last one left.
func remove_player(id: int) -> void:
	Help.forget(id)
	if id == 1 or not people.has_section(str(id)): return
	if id == who: switch_to(1)
	Town.bank(Town.earned_by(id))
	people.erase_section(str(id))
	if FileAccess.file_exists(own_name(id)): DirAccess.remove_absolute(ProjectSettings.globalize_path(own_name(id)))
	write_file(people, LIST)
	clear_folder(id)

func clear_folder(id: int) -> void:
	if id == 1: return
	for sub in ["paint/", "photos/", "pocket/", "alchemy/", ""]:
		var d := DirAccess.open(folder(id) + sub)
		if d: for f in d.get_files(): d.remove(f)

## Everything one player has earned, as text that can be sent to another phone. Paint stays behind, because pictures are too big.
func to_code() -> String:
	var all := {}
	for s in cfg.get_sections():
		all[s] = {}
		for k in cfg.get_section_keys(s): all[s][k] = cfg.get_value(s, k)
	# The other two games keep one small file each
	var more := {}
	for f in OTHERS: if FileAccess.file_exists(folder() + f): more[f] = FileAccess.get_file_as_string(folder() + f)
	var raw := var_to_bytes({game = "number journey", face = face(), name = name_of(), call = call_of(), bday = Season.bday(who), all = all, more = more, town = Town.pack()})
	var small := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var letters := Marshalls.raw_to_base64(small)
	return "NJ1.%d.%s.%s" % [raw.size(), letters, ("%d" % raw.size() + letters).md5_text().left(6)]

## Reads a code into a new player and returns its number. Bad codes give 0 and change nothing.
func from_code(text: String) -> int:
	# The code may sit in the middle of a message, and some apps break long lines
	var joined := ""
	for word in text.split("\n"): joined += word.strip_edges()
	var found := RegEx.create_from_string("NJ1\\.(\\d{1,7})\\.([A-Za-z0-9+/]+={0,2})\\.([0-9a-f]{6})").search(joined)
	if found == null: return 0
	var p := found.strings
	var size := int(p[1])
	if size < 8 or size > 4000000 or p[2].length() % 4 or (p[1] + p[2]).md5_text().left(6) != p[3]: return 0
	var small := Marshalls.base64_to_raw(p[2])
	if small.is_empty(): return 0
	var raw := small.decompress(size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != size: return 0
	# Plain values only. Objects are never read.
	var d: Variant = bytes_to_var(raw)
	if not d is Dictionary or d.get("game", "") != "number journey" or not d.get("all") is Dictionary: return 0
	var fresh := ConfigFile.new()
	for s in d.all:
		if not s is String or not d.all[s] is Dictionary: return 0
		for k in d.all[s]:
			if not k is String: return 0
			fresh.set_value(s, k, d.all[s][k])
	var id := add_player(int(d.get("face", 1)), str(d.get("name", "")))
	if id == 0: return 0
	# The stars came from another phone, so they are not new for this town
	var town_was := Town.stars()
	var before := Town.built().is_empty()
	var had: int = int(fresh.get_value("fam", "earned", fresh.get_value("shop", "stars", 0)))
	fresh.set_value("fam", "moved", had)
	fresh.save(save_path(id))
	if d.get("bday") is String and RegEx.create_from_string("^\\d\\d-\\d\\d$").search(d.bday): Season.set_bday(id, d.bday)
	if d.get("call") is String and d.call in CALLS and d.call != call_of(id):
		people.set_value(str(id), "call", d.call)
		write_file(people, LIST)
	var more: Variant = d.get("more", {})
	if more is Dictionary:
		for f in OTHERS:
			if not more.get(f) is String or not JSON.parse_string(more[f]) is Dictionary: continue
			var out := FileAccess.open(folder(id) + f, FileAccess.WRITE)
			if out: out.store_string(more[f])
	Town.unpack(d.get("town"))
	# A town that moves in brings the stars it had left, once
	var town: Dictionary = d.town if d.get("town") is Dictionary else {}
	if before and town.get("left") is int: Town.bank(maxi(0, maxi(clampi(town.left, 0, Town.GIFT + 999999), town_was) - Town.stars()))
	elif before: Town.bank(maxi(0, Town.GIFT + had - town_was))
	return id

func write() -> void:
	# A copy of who this is, in case the list of players is ever lost
	cfg.set_value("me", "name", str(people.get_value(str(who), "name", "")))
	cfg.set_value("me", "face", face())
	cfg.set_value("me", "call", str(people.get_value(str(who), "call", "")))
	write_file(cfg, save_path())

func stars(mode: String, level: int) -> int:
	return cfg.get_value("stars", Levels.star_key(mode, level), 0)

func add_stars(mode: String, level: int, n: int) -> void:
	var before := stars(mode, level)
	# A replay always earns one star, so playing again is never for nothing
	earn(maxi(1, n - before))
	if n > before: cfg.set_value("stars", Levels.star_key(mode, level), n)
	log_day("levels")
	Way.learn(cfg, mode, level, n)
	Way.saw(cfg, mode, level, n)
	# The activities count every question. The older worlds count a level at a time.
	# Two stars means a few misses, which says nothing for sure, so only a clean level or a hard one counts.
	if Levels.act(mode, level) == "" and n != 2: note_std(Levels.standards(mode, level), n > 2)
	write()

func wallet() -> int:
	return cfg.get_value("shop", "stars", 0)

func earn(n: int) -> void:
	cfg.set_value("fam", "earned", earned() + n)
	cfg.set_value("shop", "stars", wallet() + n)
	write()
	fam_check()

## Every star ever earned, also the ones already spent.
func earned() -> int:
	return cfg.get_value("fam", "earned", wallet())

func owns(item: String) -> bool:
	return cfg.get_value("shop", "own_" + item, false)

func buy(item: String, price: int) -> bool:
	if owns(item): return true
	if wallet() < price: return false
	cfg.set_value("shop", "stars", wallet() - price)
	cfg.set_value("shop", "own_" + item, true)
	write()
	fam_check()
	return true

func wearing(slot: String) -> String:
	return cfg.get_value("shop", "wear_" + slot, "")

func wear(slot: String, item: String) -> void:
	cfg.set_value("shop", "wear_" + slot, item)
	write()

func on(key: String, fallback := true) -> bool:
	return cfg.get_value("settings", key, fallback)

## How often a level was opened before. Asking also counts this time.
func played(mode: String, level: int) -> int:
	var k := Levels.star_key(mode, level)
	var n: int = cfg.get_value("plays", k, 0)
	cfg.set_value("plays", k, n + 1)
	return n

func toggle(key: String, fallback := true) -> bool:
	cfg.set_value("settings", key, not on(key, fallback))
	write()
	return on(key, fallback)

func pace() -> String:
	return cfg.get_value("settings", "pace", "wait")

func next_pace() -> String:
	cfg.set_value("settings", "pace", PACES[(PACES.find(pace()) + 1) % 3])
	write()
	return pace()

## Practice notes: the last 6 answers for each fact, such as "8+5" -> [1, 0, 1].
func note(fact: String, right: bool) -> void:
	Know.note(cfg, fact, right, Know.FACTS)
	var a: Array = cfg.get_value("facts", fact, []).duplicate()
	a.append(int(right))
	if a.size() > 6: a.pop_front()
	cfg.set_value("facts", fact, a)
	log_day("tries")
	if right: log_day("right")
	write()

func facts() -> Dictionary:
	var out := {}
	if cfg.has_section("facts"):
		for k in cfg.get_section_keys("facts"): out[k] = cfg.get_value("facts", k)
	return out

## How the last few answers went, which picks the next questions. What a child really knows is in Know.gd.
static func grade(a: Array) -> String:
	return Way.state(a)

## Every question also counts for the standards it practices, such as "2.NBT.4".
func note_std(codes: Array, right: bool) -> void:
	for c in codes:
		Know.note(cfg, c, right)
		var a: Array = cfg.get_value("std", c, []).duplicate()
		a.append(int(right))
		if a.size() > 6: a.pop_front()
		cfg.set_value("std", c, a)

func std(c: String) -> Array:
	return cfg.get_value("std", c, [])

func shaky() -> Dictionary:
	var out := {}
	var all := facts()
	for k in all: if grade(all[k]) == "shaky": out[k] = true
	return out

## A buddy is saved once any of its bosses is beaten.
func saved(world: String) -> bool:
	for mode in Levels.PLACES:
		for i in Levels.pages(mode):
			if Levels.PLACES[mode][i][0] == world and stars(mode, i * 6 + 6) > 0: return true
	return false

func buddy() -> String:
	var b: String = cfg.get_value("shop", "buddy", "")
	return b if b != "" and saved(b) else ""

func set_buddy(world: String) -> void:
	cfg.set_value("shop", "buddy", world)
	write()

# ---------------------------------------------------------------- days, for the weekly page
static func today() -> String:
	return Time.get_date_string_from_system()

func log_day(what: String, n := 1) -> void:
	var d: Dictionary = cfg.get_value("days", today(), {}).duplicate()
	d[what] = d.get(what, 0) + n
	cfg.set_value("days", today(), d)

## The last seven days, oldest first: [{date, weekday, tries, right, levels, secs}]
func week(c := cfg) -> Array:
	var out: Array = []
	var noon := int(Time.get_unix_time_from_datetime_string(today() + "T12:00:00"))
	for i in range(6, -1, -1):
		var at := Time.get_datetime_dict_from_unix_time(noon - i * 86400)
		var key := "%04d-%02d-%02d" % [at.year, at.month, at.day]
		var d: Dictionary = c.get_value("days", key, {}).duplicate()
		d.date = key
		d.weekday = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][at.weekday]
		out.append(d)
	return out

## Facts that became known in the last seven days.
func newly_solid() -> Array:
	var first: String = week()[0].date
	return facts().keys().filter(func(k): return Know.known(Know.state(cfg, k, Know.FACTS)) and Know.since(cfg, k, Know.FACTS) >= first)

# ---------------------------------------------------------------- today's journey
## The first level without stars, or the last one.
func frontier(mode: String) -> int:
	var last := Levels.count(mode)
	for i in range(1, last + 1): if stars(mode, i) == 0: return i
	return last

func daily() -> Dictionary:
	var d: Dictionary = cfg.get_value("daily", "now", {})
	if d.get("date", "") == today(): return d
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("day-" + today())
	var pick := func(mode: String) -> int:
		var top := frontier(mode)
		return rng.randi_range(maxi(1, top - 2), top)
	# The last stop takes turns: shapes and fractions one day, more numbers the next
	var last: String = [("big" if frontier("num") > 12 else "num"), "frac", "meas", "story", "lab", "spot"][rng.randi() % 6]
	# Two stops take turns, so every world comes by. Hundreds wait until tens are well known.
	var third: String = ["clock", "count", "story" if last != "story" else "clock"][rng.randi() % 3]
	var fourth: String = ["times", "times", "thou" if frontier("big") > 6 else "count" if third != "count" else "times"][rng.randi() % 3]
	d = {date = today(), done = 0, sticker = false, plan = [
		{go = "run", mode = "num", level = pick.call("num")}, {go = "puzzle", mode = "puz", level = pick.call("puz")}, {mode = third, level = pick.call(third)},
		{mode = fourth, level = pick.call(fourth)}, {mode = last, level = pick.call(last)}]}
	# One of the five is always reading
	var read: String = Levels.READING[rng.randi() % 4]
	d.plan[1 + rng.randi() % 3] = {mode = read, level = pick.call(read)}
	for s in d.plan: s.go = Levels.screen(s.mode, s.level)
	for s in d.plan: s.salt = rng.randi_range(100, 90000)
	cfg.set_value("daily", "now", d)
	write()
	return d

func daily_step() -> void:
	var d := daily().duplicate(true)
	d.done = mini(5, d.done + 1)
	cfg.set_value("daily", "now", d)
	write()

# ---------------------------------------------------------------- my path
signal path_break_done
## A stop on the path was finished with this many stars.
func path_stop(got: int) -> void:
	Way.finish(cfg, got, today())
	write()

## A plant in My Garden got its water. On the path that was the stop.
func watered(code: String, got: int) -> void:
	log_day("watered")
	fam_tick("numbers")
	if Way.get_(cfg, "now", {}).get("focus", "") == code: path_stop(got)
	else: write()

## A story book or a reading rescue counts when the path is waiting for one, however the child got there.
func path_break(what: String) -> void:
	Help.tick(what)
	var n: Dictionary = Way.get_(cfg, "now", {})
	if n.get("kind", "") != "break" or n.what != what: return
	path_stop(3)
	path_break_done.emit()

## The end of a trip: five stars and a sticker.
func path_chest() -> String:
	if not Way.treat(cfg): return ""
	var id: String = sticker_offer("path-%d-" % Way.leg(cfg))[0]
	Way.next_leg(cfg)
	give_sticker(id)
	earn(5)
	return id

## The file of any player, for the grown-ups page.
func file_of(id: int) -> ConfigFile:
	if id == who: return cfg
	var c := ConfigFile.new()
	read_file(c, save_path(id))
	return c

func keep_file(id: int, c: ConfigFile) -> void: write_file(c, save_path(id))

# ---------------------------------------------------------------- stickers
const STICKERS := ["pizza", "donut", "rainbow", "crown", "butterfly", "trophy", "sun", "moon", "star", "rocket", "barn", "tree", "boat", "kite", "lolly", "snowman", "clock", "flower", "fish", "apple", "cactus", "frog",
	"b_meadow", "b_ocean", "b_candy", "b_space", "b_town", "b_snow", "b_farm", "m_meadow", "m_ocean", "m_candy", "m_space", "m_town", "m_snow", "m_farm"]

func stickers() -> Array:
	return cfg.get_value("stickers", "have", [])

## Three to choose from. New ones first.
func sticker_offer(kind := "sticker-") -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind + today())
	var fresh: Array = STICKERS.filter(func(s): return not stickers().has(s))
	var out: Array = []
	while out.size() < 3:
		var pool: Array = fresh.filter(func(s): return not out.has(s))
		if pool.is_empty(): pool = STICKERS.filter(func(s): return not out.has(s))
		out.append(pool[rng.randi() % pool.size()])
	return out

func take_sticker(id: String) -> void:
	var d := daily().duplicate(true)
	if d.done < 5 or d.sticker: return
	d.sticker = true
	var have := stickers().duplicate()
	have.append(id)
	cfg.set_value("daily", "now", d)
	cfg.set_value("stickers", "have", have)
	write()

# ---------------------------------------------------------------- the big journey: one stop in every game, every day
signal stop_done(done: int)
signal fam_sticker(id: String)
const STOPS := ["numbers", "siren", "blocky"]

func fam_day() -> Dictionary:
	var d: Dictionary = cfg.get_value("fam", "day", {})
	return d.duplicate(true) if d.get("date", "") == today() else {date = today(), done = [], prize = false}

## Finishing something in a game ticks off its stop, however the child got there.
func fam_tick(game: String) -> void:
	Help.tick(game)
	var d := fam_day()
	if game in d.done: return
	d.done.append(game)
	cfg.set_value("fam", "day", d)
	if d.done.size() == STOPS.size(): cfg.set_value("fam", "trips", fam_count("trips") + 1)
	write()
	stop_done.emit(d.done.size())
	fam_check()

func fam_count(what: String) -> int:
	return cfg.get_value("fam", what, 0)

func fam_add(what: String) -> void:
	cfg.set_value("fam", what, fam_count(what) + 1)
	write()
	fam_check()
	path_break(what)

func take_prize(id: String) -> void:
	var d := fam_day()
	if d.done.size() < STOPS.size() or d.prize: return
	d.prize = true
	cfg.set_value("fam", "day", d)
	give_sticker(id)
	earn(5)

func give_sticker(id: String) -> void:
	cfg.set_value("stickers", "have", stickers() + [id])
	write()

## Friends in town who have been greeted.
func friends() -> Array:
	return cfg.get_value("fam", "friends", [])

func greet_friend(id: String) -> void:
	if id in friends(): return
	cfg.set_value("fam", "friends", friends() + [id])
	write()
	fam_check()

## Stickers that need the whole family of games. Any that are due are handed out here.
const FAM := ["fam_trio", "fam_trips", "fam_math", "fam_mathpro", "fam_read", "fam_words", "fam_shop", "fam_stars", "fam_book", "fam_crew", "fam_town", "fam_jobs"]
var town_have := 0         # stickers in the other two books, filled in by the sticker book
var blocky_have := 0

## How far along: [now, needed].
func fam_progress(id: String) -> Array:
	match id:
		"fam_trio": return [mini(1, fam_count("trips")), 1]
		"fam_trips": return [mini(5, fam_count("trips")), 5]
		"fam_math": return [mini(5, fam_count("math")), 5]
		"fam_mathpro": return [mini(20, fam_count("math")), 20]
		"fam_read": return [mini(5, fam_count("read")), 5]
		"fam_words":
			var n := 0
			if cfg.has_section("words"):
				for k in cfg.get_section_keys("words"): n += int(cfg.get_value("words", k, 0) >= 2)
			return [mini(50, n), 50]
		"fam_shop":
			var got := {}
			if cfg.has_section("shop"):
				for k in cfg.get_section_keys("shop"):
					if not k.begins_with("own_"): continue
					var slot: String = k.split("_")[1]
					got["siren" if slot in ["rider", "puff"] else "blocky" if slot in ["block", "sky"] else "numbers"] = true
			return [got.size(), 3]
		"fam_stars": return [mini(100, earned()), 100]
		"fam_book":
			var mine := STICKERS.filter(func(s): return s in stickers()).size()
			return [mini(5, mine) + mini(5, town_have) + mini(5, blocky_have), 15]
		"fam_crew": return [mini(7, friends().size()), 7]
		"fam_jobs": return [mini(9, fam_count("town")), 9]
		"fam_town": return [mini(6, Town.built().size() - Town.work().size()), 6]
	return [0, 1]

func fam_check() -> void:
	for id in FAM:
		var p := fam_progress(id)
		if p[0] < p[1] or id in stickers(): continue
		give_sticker(id)
		fam_sticker.emit(id)

# ---------------------------------------------------------------- levels made by the player
func made() -> Array:
	return cfg.get_value("made", "list", []).duplicate(true)

func keep_made(list: Array) -> void:
	cfg.set_value("made", "list", list)
	write()
