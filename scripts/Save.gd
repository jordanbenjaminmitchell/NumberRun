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
