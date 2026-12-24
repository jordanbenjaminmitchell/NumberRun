extends Node
## Stars and settings, kept on the device.
const PATH := "user://save.cfg"
var cfg := ConfigFile.new()

func _ready() -> void:
	cfg.load(PATH)

func stars(mode: String, level: int) -> int:
	return cfg.get_value("stars", "%s_%d" % [mode, level], 0)

func add_stars(mode: String, level: int, n: int) -> void:
	if n > stars(mode, level):
		cfg.set_value("stars", "%s_%d" % [mode, level], n)
		cfg.save(PATH)

func on(key: String, fallback := true) -> bool:
	return cfg.get_value("settings", key, fallback)

func toggle(key: String, fallback := true) -> bool:
	cfg.set_value("settings", key, not on(key, fallback))
	cfg.save(PATH)
	return on(key, fallback)
