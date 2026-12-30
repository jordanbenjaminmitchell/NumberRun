extends Control
## Switches between screens, and keeps track of today's journey.
const SCREENS := {check = "Check", menu = "Menu", map = "Map", run = "Run", paint = "Paint", shop = "Shop", settings = "Settings", grown = "Grown", duo = "Duo", puzzle = "Puzzle",
	mega = "Mega", collect = "Collect", frac = "Frac", meas = "Meas", players = "Players", battle = "Battle", arena = "Arena", shapes = "Shapes", times = "Times", make = "Maker", daily = "Daily", stickers = "Stickers", act = "Act", path = "Path", patch = "Patch", water = "k2/Water"}
const PLAYING := ["check", "run", "duo", "puzzle", "mega", "collect", "times", "frac", "meas", "battle", "shapes", "act", "water"]
var app: Node = null     # the home screen for all three games, when opened from there
var screen: Control
var where := "menu"
var mode := "num"
var tour := false        # true while playing a stop on today's journey, or on the path
var trail := false       # true while playing a stop on the path
var errand := false      # true while helping a neighbor in town
var secs := 0.0

func _ready() -> void:
	# With more than one player, the first question is who is here
	open("players" if Save.players().size() > 1 and app == null else "menu")

func open(name: String, data := {}) -> void:
	# Add It Up can be a cabinet in the arcade
	if name == "menu" and where == "collect" and app and app.in_arcade: return app.open("menu")
	if app: app.let_go()
	if screen:
		screen.queue_free()
		remove_child(screen)
	Sound.hush()
	bank_time()
	Art.tidy_pics()
	where = name
	tour = data.get("tour", false)
	trail = tour and data.get("trail", false)
	errand = tour and app != null and data.get("errand", false)
	Art.outfit = {}
	Sound.names = name != "duo"
	if name in ["menu", "shop", "paint", "settings", "grown", "duo", "daily", "path", "patch", "make", "stickers", "arena", "players", "check"]: Sound.tune("meadow")
	mode = data.get("mode", mode)
	screen = load("res://scripts/k2/%s.gd" % Levels.act(mode, data.get("level", 1)) if name == "act" else "res://scripts/%s.gd" % SCREENS[name]).new()
	screen.set("main", self)
	if name == "act": screen.mode = mode
	for k in data: if not k in ["tour", "trail", "errand"]: screen.set(k, data[k])
	# Coming back to a level brings other questions
	if name in ["run", "puzzle", "times", "frac", "meas", "act"] and data.has("level") and not data.has("custom"):
		var n := Save.played(mode, data.level)
		if not data.has("salt"): screen.set("salt", n)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	if name == "run" and app: preload("res://scripts/First.gd").show_over(app, "run", screen)

## Where a stop goes when it is over.
func tour_home() -> void:
	if errand: app.open("town")
	else: open("path" if trail else "daily")

func _process(d: float) -> void:
	if where in PLAYING:
		secs += minf(d, 0.5)
		if secs > 20: bank_time()

func bank_time() -> void:
	if secs < 1: return
	Save.log_day("secs", int(secs))
	secs = 0
	Save.write()

func leave() -> void:
	bank_time()
	Sound.hush()
	if app: app.open("menu")
	else: get_tree().quit()

func back() -> void:
	match where:
		"menu":
			leave()
		"run", "puzzle", "times", "frac", "meas", "act", "water": screen.to_map()
		"battle", "check": screen.home()
		"grown": if not screen.dismiss(): open("settings")
		"stickers", "patch": screen.go_back()
		"make": screen.leave()
		_: open("menu")

func swipe_back() -> void:
	if is_inside_tree(): back()

func _notification(what: int) -> void:
	# Screens can not change while the phone is still sending the swipe, so wait a moment
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: swipe_back.call_deferred()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST: bank_time()
