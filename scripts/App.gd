extends Control
## Mitchellaneous Games: one home screen, one set of players and one star wallet for three games.
## Only one game is in memory at a time. Each keeps its own folder: scripts, siren and blocky.
const GAMES := {numbers = "res://scenes/Main.tscn", blocky = "res://blocky/scenes/Main.tscn", siren = "res://siren/scenes/Main.tscn", pocket = "res://pocket/main.tscn"}
## A game that was made on its own and moved in with a tool. It tells its scene and its kind of screen in guest.json,
## and it is only there when its folder is (see docs/adding-a-game.md).
const GUESTS := {alchemy = "res://alchemy/guest.json"}
static func guest(game: String) -> Dictionary:
	if not GUESTS.has(game) or not FileAccess.file_exists(GUESTS[game]): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(GUESTS[game]))
	return d if d is Dictionary and ResourceLoader.exists(d.get("scene", "")) else {}
const Fam := preload("res://scripts/Fam.gd")
const WIDE := Vector2i(1280, 720)
const TALL := Vector2i(540, 1170)
const PAGE := Vector2i(780, 1170)   # the same on a computer, where there is more room at the sides
static var PC: bool = Fam.PC
var screen: Node          # what is showing now
var where := ""
var after := ""           # where to go once a player is picked
var ticks := 60
var veil := ColorRect.new()
var reader := Reader.new()
var stale := false        # the finger on the glass belongs to a screen that is gone
var flow := false         # the Play button started this, so one neighbor follows the other
var in_arcade := false    # the same for the arcade
var in_town := false      # whatever is open was opened from town, so going home goes back there
var shape := "numbers"    # the game the window is set up for

func _ready() -> void:
	add_to_group("app")
	Crumbs.open()
	tick.wait_time = 3
	tick.autostart = true
	tick.timeout.connect(crumb)
	add_child(tick)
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
	reader.app = self
	top.add_child(reader)
	# On a computer the window is still busy changing when it says so. A new layout in the middle of that was drawn over the full width
	get_window().size_changed.connect(fit_window, CONNECT_DEFERRED if PC else 0)
	if PC:
		# The space bar is the big button, and the siren gets a key of its own
		InputMap.action_erase_events("toggle_siren")
		for q in [["toggle_siren", KEY_Q], ["action_trigger", KEY_SPACE], ["action_trigger", KEY_ENTER]]:
			var k := InputEventKey.new()
			k.physical_keycode = q[1]
			InputMap.action_add_event(q[0], k)
	Save.stop_done.connect(func(n: int): tell("stop", str(n)))
	Save.path_break_done.connect(func(): tell("path", ""))
	Save.fam_sticker.connect(func(id: String): tell("sticker", id))
	# Tests with players of their own ask for an empty list
	if not Save.has_meta("bare"): Save.regulars()
	show_screen("intro", preload("res://scripts/Intro.gd").new())

## The shared screens call this, the same way they do inside ABC 123 Journey.
func open(name: String, data := {}) -> void:
	match name:
		"menu":
			if after != "":
				var to := after
				after = ""
				play(to)
			elif in_arcade and where != "arcade":
				open("arcade")
			elif in_town and not where in ["town", "room", "work", "fair"]:
				in_town = false
				open("town")
			else:
				in_town = false
				in_arcade = false
				leave_game()
				show_screen("hub", preload("res://scripts/Hub.gd").new())
		"shop", "book", "prize", "books":
			leave_game()
			show_screen(name, load("res://scripts/%s.gd" % {shop = "Shop", book = "Book", books = "Books", prize = "Prize"}[name]).new())
		"make", "things":
			leave_game()
			var doors: Node = load("res://scripts/Doors.gd").new()
			doors.kind = name
			show_screen(name, doors)
		"welcome": show_screen("welcome", load("res://scripts/Welcome.gd").new())
		"tour":
			leave_game()
			show_screen("tour", load("res://scripts/Tour.gd").new())
		"bounce":
			# This one stands upright, like Blocky Blaster
			leave_game()
			set_up("bounce")
			show_screen("bounce", load("res://scripts/Bounce.gd").new())
		"arcade", "maze":
			leave_game()
			show_screen(name, load("res://scripts/%s.gd" % {arcade = "Arcade", maze = "Maze"}[name]).new())
		"snow":
			leave_game()
			var fight: Node = load("res://scripts/Snowball.gd").new()
			show_screen("snow", fight)
			fight.open(self)
		"town":
			leave_game()
			var town: Node = load("res://scripts/TownView.gd").new()
			town.flow = data.get("flow", false) or flow and not Help.now.is_empty()
			flow = town.flow
			show_screen("town", town)
		"music":
			leave_game()
			# The instruments need it quiet
			Sound.send_away()
			show_screen("music", load("res://scripts/Music.gd").new())
		"color":
			leave_game()
			show_screen("color", load("res://scripts/Coloring.gd").new())
		"fair":
			leave_game()
			in_town = true
			show_screen("fair", load("res://scripts/Fair.gd").new())
		"players":
			after = data.get("back", "")
			leave_game()
			show_screen("players", preload("res://scripts/Players.gd").new())

## Out of town and into one of the games, a book or the shop.
func from_town(to: String, first := "", data := {}) -> void:
	in_town = true
	if to in GAMES: play(to, first, data)
	else:
		open(to)

## A cabinet in the arcade. Going home from there leads back to the arcade.
func arcade_game(what: String) -> void:
	in_arcade = true
	match what:
		"blocky": play("blocky")
		"big": play("numbers", "mega")
		"pocket", "alchemy": play(what)
		_: open(what)
func snow_over() -> void: open.call_deferred("menu")

## Inside somebody's house.
func visit(id: int) -> void:
	leave_game()
	var room: Node = load("res://scripts/Room.gd").new()
	room.house = id
	show_screen("room", room)

## A day of work in one of the buildings.
func work(kind: String) -> void:
	leave_game()
	in_town = true
	var w: Node = load("res://scripts/Work.gd").new()
	w.kind = kind
	show_screen("work", w)

## Call this when a screen changes. If a finger is still down, it must not also press what appears underneath it.
func let_go() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): stale = true

func _input(e: InputEvent) -> void:
	# A new press means that the old finger is gone, whatever was heard about it. Only the mouse press counts:
	# on a phone the touch itself is told a moment after it, and would open the way for the same finger
	if stale and e is InputEventMouseButton and e.pressed: stale = false
	if not stale:
		reader.touch(e)
		return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and not e.pressed: set_deferred("stale", false)

var opened := 0
var tick := Timer.new()
## Leaves a note of what is open, for after a crash.
func crumb() -> void:
	var what := where
	if where == "blocky" and screen: what += " " + str(screen.view)
	elif where == "numbers" and screen: what += " " + str(screen.where)
	tick.wait_time = 1.0 if where == "blocky" else 3.0
	Crumbs.at(what, (Time.get_ticks_msec() - opened) / 1000, screen.trail() if where == "blocky" and screen else "")

func show_screen(name: String, s: Node) -> void:
	let_go()
	drop()
	reader.stop()
	where = name
	Sound.names = true
	# News that slid in over the last screen does not belong on this one
	if note: close_note()
	screen = s
	s.set("main", self)
	s.set("app", self)
	if s is Control: s.set_anchors_preset(Control.PRESET_FULL_RECT)
	opened = Time.get_ticks_msec()
	add_child(s)
	crumb.call_deferred()
	fade()
	if name in ["blocky", "siren", "town"]: preload("res://scripts/First.gd").show_over(self, name, s)

func drop() -> void:
	if screen:
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		remove_child(screen)
		screen.queue_free()
	screen = null

func fade() -> void:
	veil.modulate.a = 1
	create_tween().tween_property(veil, "modulate:a", 0.0, 0.3)

## Opens one of the three games. first is the screen to start on, for ABC 123 Journey only.
func play(game: String, first := "", data := {}) -> void:
	if where == "loading": return
	leave_game()
	Sound.hush()
	reader.stop()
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
	var path: String = GAMES[game] if GAMES.has(game) else guest(game).get("scene", "")
	ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get(path)
	if where != "loading": return
	if scene == null:
		# Never leave a child on the loading card
		open("menu")
		return
	if game == "siren":
		GameManager.read_save()
		VoiceManager.muted = not Save.on("voice")
		MusicManager.arrive()
	# Pocket Science keeps a run, records and settings for every player
	if game == "pocket": get_tree().set_meta("pocket_app", true)
	if GUESTS.has(game):
		var home: String = Save.folder() + game + "/"
		DirAccess.make_dir_recursive_absolute(home)
		Engine.set_meta(game + "_home", home)
	show_screen(game, scene.instantiate())
	if first != "":
		if game == "siren": screen.call(first)
		elif game == "blocky": screen.begin(first)
		else: screen.open(first, data)

# ---------------------------------------------------------------- good news, shown over whichever game is open
var news: Array = []
var note: Control

func tell(kind: String, what: String) -> void:
	news.append([kind, what])
	if note == null: next_note()

## A strip of paper slides in from the top. Tapping it goes where it says, and it leaves by itself.
func next_note() -> void:
	# An old strip that is still sliding away must not wipe out a new one
	if note != null or news.is_empty(): return
	var n: Array = news.pop_front()
	var stop: bool = n[0] == "stop"
	var all := stop and int(n[1]) >= 3
	var wide := get_viewport().get_visible_rect().size.x
	var w := minf(500, wide - 150)
	# Among shop shelves and menus it only tells the news, down where nothing is in the way
	var path: bool = n[0] == "path"
	var low := not where in GAMES and not where in GUESTS and not path
	var tall := get_viewport().get_visible_rect().size.y
	# Over the three stickers of Blocky Blaster it goes to the free place below them
	var under: bool = low or where == "blocky" and screen.get("view") == "reward"
	var b := Btn.make(Rect2((wide - w) / 2, tall + 20 if under else -130.0, w, 92), "", "", Color("4e7f4b") if stop else Color("c4472d") if path else Color("7a3e5d"), func():
		if where == "loading": return
		news.clear()
		close_note()
		if path: play("numbers", "path")
		else: open("prize" if all else "menu"))
	b.draw_more = func(q: Btn, c: Vector2):
		if stop:
			for i in 3: Art.star(q, Vector2(50 + i * 46, c.y), 21, i < int(n[1]))
		elif path: preload("res://scripts/Act.gd").pin(q, "e_gift", Vector2(60, c.y), 70)
		else: Fam.fit(q, Fam.sticker(n[1]), Vector2(60, c.y), Vector2(76, 76))
		var x := 178.0 if stop else 124.0
		var words := "Open your prize!" if all else "Next stop" if stop else "Back to my path" if path else "Family sticker!"
		var sz := 40
		while sz > 20 and Art.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w - x - 84: sz -= 1
		Art.text(q, words, Vector2((x + w - 72) / 2, c.y), sz, Art.CREAM)
		if stop or path: q.glyph_named("next", Vector2(w - 46, c.y), 20)
	note = b
	# A finger that is already on its way to something else must not land on this
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var id := b.get_instance_id()
	# A sticker can come in the middle of a level, and a tap must never throw the child out of it
	if (stop or path) and not low: get_tree().create_timer(0.9).timeout.connect(func(): if note and note.get_instance_id() == id: note.mouse_filter = Control.MOUSE_FILTER_STOP)
	veil.get_parent().add_child(b)
	var tw := b.create_tween()
	tw.tween_property(b, "position:y", tall - (100 if low else 150) if under else 8.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.5)
	tw.tween_callback(close_note)
	# Let the game finish its own cheer first
	await get_tree().create_timer(2.2).timeout
	if is_instance_valid(b) and note == b: Sound.add([("fam_stop" + n[1]) if stop else "path_step" if path else "fs_new"])

func close_note() -> void:
	if note == null: return
	var b := note
	note = null
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := b.create_tween()
	tw.tween_property(b, "position:y", -150.0 if b.position.y < 200 else b.position.y + 160, 0.25)
	tw.tween_callback(b.queue_free)
	tw.finished.connect(next_note)

## Every game was drawn for its own kind of screen.
func set_up(game: String) -> void:
	var win := get_window()
	var tall := game in ["blocky", "bounce"]
	shape = game
	win.content_scale_size = TALL if tall else WIDE
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	fit_window()
	var g := guest(game)
	if not g.is_empty():
		tall = g.get("upright", false)
		win.content_scale_size = Vector2i(int(g.width), int(g.height))
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if g.get("aspect", "keep") == "expand" else Window.CONTENT_SCALE_ASPECT_KEEP
	win.msaa_2d = Viewport.MSAA_DISABLED if game == "siren" or tall and Crumbs.simple else Viewport.MSAA_2X
	win.msaa_3d = Viewport.MSAA_DISABLED
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_PORTRAIT if tall else DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	get_tree().physics_interpolation = game == "siren"
	Engine.max_fps = 60 if tall else 0      # a board game does not need more, and the phone stays cool
	RenderingServer.set_default_clear_color(Color("2b4154") if tall else Color("fbf3e0"))

func fit_window() -> void:
	fit_town()
	# On a computer the screen lies flat, so the two upright games are a tall page in the middle of it
	if not PC or not shape in ["blocky", "bounce"]: return
	var win := get_window()
	var flat := win.size.x * 4 > win.size.y * 3
	var page := PAGE if flat else TALL
	var how := Window.CONTENT_SCALE_ASPECT_KEEP if flat else Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.content_scale_size != page: win.content_scale_size = page
	if win.content_scale_aspect != how: win.content_scale_aspect = how

## Windows: Esc goes back like the swipe on a phone, F11 or Alt and Enter change between full screen and a window.
func _unhandled_key_input(e: InputEvent) -> void:
	if not PC or not e.pressed or e.echo: return
	if e.keycode == KEY_F11 or e.keycode == KEY_ENTER and e.alt_pressed:
		get_viewport().set_input_as_handled()
		var win := get_window()
		win.mode = Window.MODE_MAXIMIZED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)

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
	if where in GAMES or where in GUESTS or shape == "bounce": set_up("numbers")
	Sound.come_back()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE: Crumbs.clear()
		NOTIFICATION_APPLICATION_RESUMED: if is_inside_tree(): crumb()
	# The games listen for the back swipe themselves
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_inside_tree(): return
	if where in GUESTS:
		# A guest closes what is open, or pauses. When there is nothing left to go back to, it leaves
		var stay := false
		if screen.has_method("step_back"): stay = screen.step_back()
		elif screen.get("paused") == false and screen.has_method("_toggle_pause"):
			screen._toggle_pause()
			stay = screen.get("paused") == true
		if not stay: open.call_deferred("menu")
		return
	match where:
		"hub":
			Crumbs.clear()
			get_tree().quit()
		"work": open.call_deferred("fair" if screen.kind in Season.ALL else "town")
		"room", "fair": open.call_deferred("town")
		"music", "color": if not screen.step_back(): open.call_deferred("menu")
		"welcome": if PC: screen.back.call_deferred()
		"town" when PC and screen.state != "walk" and screen.state != "gift":
			# Esc closes what is open in town first
			screen.state = "walk"
			screen.build.call_deferred()
		"shop", "book", "books", "prize", "players", "town", "make", "things", "bounce", "tour", "arcade", "maze", "snow": open.call_deferred("menu")    # screens can not change while the phone is still sending the swipe
