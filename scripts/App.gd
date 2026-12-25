extends Control
## Mitchell Fam Games: one home screen, one set of players and one star wallet for three games.
## Only one game is in memory at a time. Each keeps its own folder: scripts, siren and blocky.
const GAMES := {numbers = "res://scenes/Main.tscn", blocky = "res://blocky/scenes/Main.tscn", siren = "res://siren/scenes/Main.tscn"}
const WIDE := Vector2i(1280, 720)
const TALL := Vector2i(540, 1170)
var screen: Node          # what is showing now
var where := ""
var after := ""           # where to go once a player is picked
var ticks := 60
var veil := ColorRect.new()

func _ready() -> void:
	add_to_group("app")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("fbf3e0")
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 0
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	top.add_child(veil)
	show_screen("intro", preload("res://scripts/Intro.gd").new())

## The shared screens call this, the same way they do inside Number Journey.
func open(name: String, data := {}) -> void:
	match name:
		"menu":
			if after != "":
				var to := after
				after = ""
				play(to)
			else:
				leave_game()
				show_screen("hub", preload("res://scripts/Hub.gd").new())
		"players":
			after = data.get("back", "")
			leave_game()
			show_screen("players", preload("res://scripts/Players.gd").new())

func show_screen(name: String, s: Node) -> void:
	drop()
	where = name
	screen = s
	s.set("main", self)
	s.set("app", self)
	if s is Control: s.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(s)
	fade()

func drop() -> void:
	if screen:
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		remove_child(screen)
		screen.queue_free()
	screen = null

func fade() -> void:
	veil.modulate.a = 1
	create_tween().tween_property(veil, "modulate:a", 0.0, 0.3)

## Opens one of the three games. first is the screen to start on, for Number Journey only.
func play(game: String, first := "") -> void:
	if where == "loading": return
	leave_game()
	Sound.hush()
	drop()
	where = "loading"
	if game != "numbers": Sound.send_away()
	var card := preload("res://scripts/Loading.gd").new()
	card.game = game
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen = card
	add_child(card)
	set_up(game)
	# Let the card show before the heavy work starts, and let the phone finish turning
	for i in 3: await get_tree().process_frame
	ResourceLoader.load_threaded_request(GAMES[game])
	while ResourceLoader.load_threaded_get_status(GAMES[game]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get(GAMES[game])
	if where != "loading": return
	if game == "siren":
		GameManager.read_save()
		VoiceManager.muted = not Save.on("voice")
		MusicManager.arrive()
	show_screen(game, scene.instantiate())
	if first != "": screen.open(first)

## Every game was drawn for its own kind of screen.
func set_up(game: String) -> void:
	var win := get_window()
	var tall := game == "blocky"
	win.content_scale_size = TALL if tall else WIDE
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT if game == "siren" else Window.CONTENT_SCALE_ASPECT_EXPAND
	win.msaa_2d = Viewport.MSAA_DISABLED if game == "siren" else Viewport.MSAA_2X
	win.msaa_3d = Viewport.MSAA_DISABLED
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_PORTRAIT if tall else DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	get_tree().physics_interpolation = game == "siren"
	Engine.max_fps = 0
	RenderingServer.set_default_clear_color(Color("2b4154") if tall else Color("fbf3e0"))

func leave_game() -> void:
	if where == "siren":
		VoiceManager.stop()
		MusicManager.leave()
	if where in GAMES: set_up("numbers")
	Sound.come_back()

func _notification(what: int) -> void:
	# The games listen for the back swipe themselves
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_inside_tree(): return
	match where:
		"hub": get_tree().quit()
		"players": open("menu")
