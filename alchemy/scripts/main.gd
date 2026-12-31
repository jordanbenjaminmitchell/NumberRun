extends Control
## Alchemist Apprentice. Brew potions by night, guard the tower till dawn. By Mitchellaneous Games.
## The rules live in engine/ and know nothing about the screen. This script opens the pages and keeps the save.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
const Keep := preload("res://alchemy/scripts/keep.gd")
const Siege := preload("res://alchemy/engine/siege.gd")
const PAGES := {title = "res://alchemy/scripts/title.gd", night = "res://alchemy/scripts/night.gd", field = "res://alchemy/scripts/field.gd", dawn = "res://alchemy/scripts/dawn.gd", stone = "res://alchemy/scripts/stone.gd", tale = "res://alchemy/scripts/tale.gd"}
var app                      # filled in by Mitchellaneous Games. Empty when the game runs by itself
var sim
var where := ""
var page: Control
var sounds := preload("res://alchemy/scripts/sounds.gd").new()
var veil := ColorRect.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://alchemy/data/words.json"))
var set_up := {}
var stale := false           # the finger on the glass belongs to a page that is gone

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	set_up = Keep.settings()
	P.calm = on("calm", false)
	sounds.host = self
	add_child(sounds)
	veil.color = Color("2a2550")
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.z_index = 50
	add_child(veil)
	sim = Keep.read_run()
	if sim == null: sim = Keep.fresh(on("easy", false))
	go("title")

func _exit_tree() -> void:
	keep()
	P.let_go()

## Settings of the family app come first: a parent who turned the voice off there means it.
func on(what: String, fallback := true) -> bool:
	var save := family()
	if save and what in ["voice", "music"] and not save.on(what): return false
	if save and what == "calm" and save.on("calm", false): return true
	return set_up.get(what, fallback) == true

func flip(what: String, fallback := true) -> void:
	set_up[what] = not (set_up.get(what, fallback) == true)
	Keep.keep_settings(set_up)
	P.calm = on("calm", false)
	sounds.refresh()

func family() -> Node:
	var n := get_node_or_null("/root/Save") if app and is_inside_tree() else null
	return n if n and n.has_method("on") and n.has_method("face") else null

## Who is playing: the face from the family app when it is one of the crew.
func hero() -> int:
	var save := family()
	if save and P.CREW.has(-int(save.face())): return -int(save.face())
	return int(set_up.get("hero", 1))

func reward(stars: int) -> void:
	var save := family()
	if save and save.has_method("earn"): save.earn(stars)

func say(lines: Array) -> void: sounds.say(lines)
func ui(k: String) -> String: return words.ui[k]

# ---------------------------------------------------------------- pages
func go(name: String, data := {}) -> void:
	if get_viewport() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): stale = true
	if page:
		page.process_mode = Node.PROCESS_MODE_DISABLED
		page.queue_free()
	where = name
	page = (load(PAGES[name]) as GDScript).new()
	page.g = self
	for k in data: page.set(k, data[k])
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(page)
	move_child(veil, -1)
	veil.modulate.a = 1.0
	create_tween().tween_property(veil, "modulate:a", 0.0, 0.3)

## One finger must not press two pages.
func _input(e: InputEvent) -> void:
	if not stale: return
	if e is InputEventMouseButton and e.pressed:
		stale = false
		return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and not e.pressed: set_deferred("stale", false)

## Called at every step, so the game can close at any moment.
func keep() -> bool:
	if sim == null: return false
	var ok := Keep.write_book(sim)
	if sim.phase == "defeat":
		# Closing the game now must not cost more than this one night
		# On full nights a lost tower is the end of the run
		var s = Keep.again(sim) if sim.gentle else null
		if s: ok = Keep.write_run(s) and ok
		else: Keep.drop_run()
	else: ok = Keep.write_run(sim) and ok
	return ok

## Easy or full: a night that has begun stays as it is, the next one follows the title page.
func suit() -> void: if sim.phase != "siege": sim.gentle = on("easy", false)

func try_again() -> void:
	var s := Keep.again(sim)
	if s == null: return new_run()
	sim = s
	Keep.write_dusk(sim)
	keep()

func has_run() -> bool: return sim.phase != "planning" or sim.day > 1 or not sim.choices.is_empty() or not sim.purchases.is_empty()

## Where the run is now.
func carry_on() -> void:
	suit()
	if not sim.pending_binding.is_empty(): go("stone", {binding = true})
	elif not sim.anchor_choices().is_empty(): go("night", {mode = "anchor"})
	elif sim.phase == "siege": go("field")
	elif sim.phase in ["victory", "defeat"]: go("dawn")
	elif set_up.get("tale", false) != true: go("tale")
	else: go("night")

func new_run() -> void:
	if sim.phase == "defeat": sim.branch_failures[sim.route] = sim.branch_failures.get(sim.route, 0) + 1
	Keep.write_book(sim)
	Keep.drop_run()
	sim = Keep.fresh(on("easy", false))
	keep()

func start_name(route: String) -> void:
	# The name for the next run. The run that was open is over.
	Keep.write_book(sim)
	Keep.drop_run()
	sim = Keep.fresh(on("easy", false))
	sim.choose_route(route, route in sim.bound_essences)
	keep()

func leave() -> void:
	keep()
	sounds.hush()
	sounds.tune("")
	if app: app.open("menu")
	else: get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "app", "open", "menu")

## The back swipe and Esc. False means there is nothing left to close.
func step_back() -> bool:
	if page and page.has_method("back") and page.back(): return true
	if where != "title":
		keep()
		go("title")
		return true
	keep()
	return false

func _notification(what: int) -> void:
	if not is_node_ready(): return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST: if app == null and not step_back(): get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "app", "open", "menu")
		NOTIFICATION_WM_CLOSE_REQUEST: keep()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if where == "field" and page and page.has_method("rest"): page.rest()
			keep()

func _unhandled_key_input(e: InputEvent) -> void:
	if app == null and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not step_back(): get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "app", "open", "menu")
