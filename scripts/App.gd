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
var stale := false        # the finger on the glass belongs to a screen that is gone
var shape := "numbers"    # the game the window is set up for

func _ready() -> void:
	add_to_group("app")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Siren City steers with touches that no button wanted. If this screen caught them, nothing could drive.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color("fbf3e0")
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 0
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	top.add_child(veil)
	get_window().size_changed.connect(fit_town)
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

## Call this when a screen changes. If a finger is still down, it must not also press what appears underneath it.
func let_go() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): stale = true

func _input(e: InputEvent) -> void:
	if not stale: return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and not e.pressed: set_deferred("stale", false)

func show_screen(name: String, s: Node) -> void:
	let_go()
	drop()
	where = name
	Sound.names = true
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
	if scene == null:
		# Never leave a child on the loading card
		open("menu")
		return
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
	shape = game
	win.content_scale_size = TALL if tall else WIDE
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	fit_town()
	win.msaa_2d = Viewport.MSAA_DISABLED if game == "siren" else Viewport.MSAA_2X
	win.msaa_3d = Viewport.MSAA_DISABLED
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_PORTRAIT if tall else DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	get_tree().physics_interpolation = game == "siren"
	Engine.max_fps = 0
	RenderingServer.set_default_clear_color(Color("2b4154") if tall else Color("fbf3e0"))

## Siren City fills a wide phone. On a squarer tablet the whole 1280 by 720 picture has to fit instead, or the side buttons are cut off.
func fit_town() -> void:
	if shape != "siren": return
	var win := get_window()
	var want := Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT if win.size.x * 720 >= win.size.y * 1280 else Window.CONTENT_SCALE_ASPECT_KEEP
	if win.content_scale_aspect != want: win.content_scale_aspect = want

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
		"players": open.call_deferred("menu")    # screens can not change while the phone is still sending the swipe
