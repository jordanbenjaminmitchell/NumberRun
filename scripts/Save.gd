extends Node
## Stars, shop items, settings and practice notes. Everything stays on this device.
const PATH := "user://save.cfg"
const PACES := ["wait", "slow", "fast"]
var cfg := ConfigFile.new()

func _ready() -> void:
	cfg.load(PATH)
	if not cfg.has_section_key("shop", "stars"):
		var n := 0
		if cfg.has_section("stars"):
			for k in cfg.get_section_keys("stars"): n += int(cfg.get_value("stars", k))
		cfg.set_value("shop", "stars", n)

func write() -> void:
	cfg.save(PATH)

func stars(mode: String, level: int) -> int:
	return cfg.get_value("stars", "%s_%d" % [mode, level], 0)

func add_stars(mode: String, level: int, n: int) -> void:
	var before := stars(mode, level)
	# A replay always earns one star, so playing again is never for nothing
	earn(maxi(1, n - before))
	if n > before: cfg.set_value("stars", "%s_%d" % [mode, level], n)
	log_day("levels")
	write()

func wallet() -> int:
	return cfg.get_value("shop", "stars", 0)

func earn(n: int) -> void:
	cfg.set_value("shop", "stars", wallet() + n)
	write()

func owns(item: String) -> bool:
	return cfg.get_value("shop", "own_" + item, false)

func buy(item: String, price: int) -> bool:
	if owns(item): return true
	if wallet() < price: return false
	cfg.set_value("shop", "stars", wallet() - price)
	cfg.set_value("shop", "own_" + item, true)
	write()
	return true

func wearing(slot: String) -> String:
	return cfg.get_value("shop", "wear_" + slot, "")

func wear(slot: String, item: String) -> void:
	cfg.set_value("shop", "wear_" + slot, item)
	write()

func on(key: String, fallback := true) -> bool:
	return cfg.get_value("settings", key, fallback)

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
	var a: Array = cfg.get_value("facts", fact, []).duplicate()
	a.append(int(right))
	if a.size() > 6: a.pop_front()
	cfg.set_value("facts", fact, a)
	log_day("tries")
	if right: log_day("right")
	if grade(a) == "solid":
		if not cfg.has_section_key("solid", fact): cfg.set_value("solid", fact, today())
	elif cfg.has_section_key("solid", fact): cfg.erase_section_key("solid", fact)
	write()

func facts() -> Dictionary:
	var out := {}
	if cfg.has_section("facts"):
		for k in cfg.get_section_keys("facts"): out[k] = cfg.get_value("facts", k)
	return out

## solid: at least 3 answers with the last 3 right. shaky: a miss in the last 3. Otherwise new.
static func grade(a: Array) -> String:
	var tail := a.slice(-3)
	if tail.has(0): return "shaky"
	return "solid" if a.size() >= 3 else "new"

func shaky() -> Dictionary:
	var out := {}
	var all := facts()
	for k in all: if grade(all[k]) == "shaky": out[k] = true
	return out

## A buddy is saved once any of its bosses is beaten.
func saved(world: String) -> bool:
	for mode in Levels.PLACES:
		for i in 4:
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
func week() -> Array:
	var out: Array = []
	var noon := int(Time.get_unix_time_from_datetime_string(today() + "T12:00:00"))
	for i in range(6, -1, -1):
		var at := Time.get_datetime_dict_from_unix_time(noon - i * 86400)
		var key := "%04d-%02d-%02d" % [at.year, at.month, at.day]
		var d: Dictionary = cfg.get_value("days", key, {}).duplicate()
		d.date = key
		d.weekday = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][at.weekday]
		out.append(d)
	return out

## Facts that became solid in the last seven days.
func newly_solid() -> Array:
	var out: Array = []
	if not cfg.has_section("solid"): return out
	var first: String = week()[0].date
	for k in cfg.get_section_keys("solid"): if cfg.get_value("solid", k) >= first: out.append(k)
	return out

# ---------------------------------------------------------------- today's journey
## The first level without stars, or the last one.
func frontier(mode: String) -> int:
	for i in range(1, 25): if stars(mode, i) == 0: return i
	return 24

func daily() -> Dictionary:
	var d: Dictionary = cfg.get_value("daily", "now", {})
	if d.get("date", "") == today(): return d
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("day-" + today())
	var pick := func(mode: String) -> int:
		var top := frontier(mode)
		return rng.randi_range(maxi(1, top - 2), top)
	# The last stop takes turns: shapes and fractions one day, more numbers the next
	var last: String = "frac" if rng.randf() < 0.5 else ("big" if frontier("num") > 12 else "num")
	d = {date = today(), done = 0, sticker = false, plan = [
		{go = "run", mode = "num", level = pick.call("num")}, {go = "puzzle", mode = "puz", level = pick.call("puz")}, {go = "run", mode = "clock", level = pick.call("clock")},
		{go = "times", mode = "times", level = pick.call("times")}, {go = "frac" if last == "frac" else "run", mode = last, level = pick.call(last)}]}
	for s in d.plan: s.salt = rng.randi_range(100, 90000)
	cfg.set_value("daily", "now", d)
	write()
	return d

func daily_step() -> void:
	var d := daily().duplicate(true)
	d.done = mini(5, d.done + 1)
	cfg.set_value("daily", "now", d)
	write()

# ---------------------------------------------------------------- stickers
const STICKERS := ["pizza", "donut", "rainbow", "crown", "butterfly", "trophy", "sun", "moon", "star", "rocket", "barn", "tree", "boat", "kite", "lolly", "snowman", "clock", "flower", "fish", "apple", "cactus", "frog",
	"b_meadow", "b_ocean", "b_candy", "b_space", "b_town", "b_snow", "b_farm", "m_meadow", "m_ocean", "m_candy", "m_space", "m_town", "m_snow", "m_farm"]

func stickers() -> Array:
	return cfg.get_value("stickers", "have", [])

## Three to choose from. New ones first.
func sticker_offer() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sticker-" + today())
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

# ---------------------------------------------------------------- levels made by the player
func made() -> Array:
	return cfg.get_value("made", "list", []).duplicate(true)

func keep_made(list: Array) -> void:
	cfg.set_value("made", "list", list)
	write()
