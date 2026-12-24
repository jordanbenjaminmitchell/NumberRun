extends Control
## Switches between the menu, level map, a run and paint mode.
var screen: Control
var where := "menu"
var mode := "num"

func _ready() -> void:
	open("menu")

func open(name: String, data := {}) -> void:
	if screen:
		screen.queue_free()
		remove_child(screen)
	Sound.hush()
	where = name
	Art.outfit = {}
	if name in ["menu", "shop", "paint", "settings", "grown", "duo"]: Sound.tune("meadow")
	mode = data.get("mode", mode)
	screen = load("res://scripts/%s.gd" % {menu = "Menu", map = "Map", run = "Run", paint = "Paint", shop = "Shop", settings = "Settings", grown = "Grown", duo = "Duo"}[name]).new()
	screen.set("main", self)
	for k in data: screen.set(k, data[k])
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)

func back() -> void:
	match where:
		"menu": get_tree().quit()
		"run": open("map", {page = (screen.level - 1) / 6})
		"grown": open("settings")
		_: open("menu")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: back()
