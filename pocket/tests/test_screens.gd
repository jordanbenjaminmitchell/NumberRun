extends SceneTree
## Every overlay screen must lay out on-screen: panels inside 1600x900 and the
## first label visible. Guards against panels ballooning or drifting off-screen.

var failures := 0


func check(c: bool, m: String) -> void:
	print("  ", "ok  " if c else "FAIL ", m)
	if not c:
		failures += 1


func _initialize() -> void:
	call_deferred("_go")


func _panels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is PanelContainer:
			out.append(c)
		else:
			_panels(c, out)


func _go() -> void:
	create_timer(90.0).timeout.connect(func(): quit(2))
	root.size = Vector2i(1600, 900)
	var g: Node = load("res://pocket/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var screens := {
		"title": func(): g._show_title(),
		"cue select": func(): g._show_cue_select(),
		"help": func(): g._show_help(),
		"settings": func(): g._show_settings(g._show_title),
		"credits": func(): g._show_credits(),
		"collection": func(): g.screens.show_collection(),
		"records": func(): g.screens.show_records(),
		"licence": func(): g._show_license("Godot Engine (MIT)", "res://pocket/licenses/GODOT_LICENSE.txt"),
		"pause": func():
			g._new_run()
			g._show_pause(),
		"shop": func():
			g.paused = false
			g._clear_overlay()
			g._show_shop([["Table cleared", 3]]),
		"run info": func():
			g._clear_overlay()
			g.paused = false
			g.state = g.S.AIM
			g.run.perks.assign(["golden", "bank", "catalyst", "heat", "streak"])
			g.run.imbues = {3: "vein", 11: "glass"}
			for t in g.run.plan:
				if t.get("boss", false):
					t.anomaly = "tilt"   # longest description
			g._show_run_info(),
		"game over": func():
			g._close_run_info()
			g._show_game_over(),
		"victory": func(): g._show_victory([["Table cleared", 5]]),
	}
	for name in screens:
		screens[name].call()
		for i in 4:
			await process_frame
		var panels: Array = []
		_panels(g.overlay, panels)
		var top: Array = panels.filter(func(p): return p.get_parent() == g.overlay)
		check(top.size() >= 1, "%s shows a panel" % name)
		for p in top:
			var r: Rect2 = p.get_global_rect()
			var inside := r.position.x >= 0 and r.position.y >= 0 and r.end.x <= 1600.5 and r.end.y <= 900.5
			check(inside and r.size.y > 80, "%s panel on-screen %s" % [name, r])
	g.meta.max_handicap = 1
	g._show_victory([["Table cleared", 5]], 1)
	await process_frame
	var victory_labels: Array = g.overlay.find_children("*", "Label", true, false)
	check(victory_labels.any(func(l): return l.text.contains("UNLOCKED: Handicap 1")), "victory announces the new handicap")
	var choose_buttons: Array = g.overlay.find_children("*", "Button", true, false).filter(func(b): return b.text == "Choose Cue & Handicap")
	check(choose_buttons.size() == 1, "victory links to cue and handicap selection")
	choose_buttons[0].pressed.emit()
	await process_frame
	var handicap_info: Label = g.overlay.find_child("handicap_info", true, false)
	check(handicap_info != null and handicap_info.text.contains("Level 0"), "cue screen shows the current handicap")
	g.seed_input.text = "test seed"
	var handicap_up: Button = g.overlay.find_child("handicap_up", true, false)
	handicap_up.pressed.emit()
	await process_frame
	handicap_info = g.overlay.find_child("handicap_info", true, false)
	check(handicap_info.text.contains("Level 1") and g.seed_input.text == "test seed", "the unlocked handicap can be selected without losing the seed")
	check(g.overlay.find_child("cue_scroll", true, false) != null, "cue cards have a scroll area")
	g._new_run()
	check(g.run.handicap == 1, "the selected handicap applies to the next run")
	check(FileAccess.get_file_as_string("res://fonts/OFL-Andika.txt").contains("Open Font License"), "font licence text present")
	# The HUD side panel must fit on screen with a full build (5 perks, streak, flags).
	g._clear_overlay()
	g.paused = false
	g.run.heat = 4
	g._refresh_hud()
	for i in 3:
		await process_frame
	var lp: Rect2 = g.left_panel.get_global_rect()
	check(lp.end.y <= 890.0, "side panel fits on screen (bottom %.0f)" % lp.end.y)
	var hint_bottom: float = g.lbl_hint.get_global_rect().end.y
	check(hint_bottom <= 890.0, "hint text visible (bottom %.0f)" % hint_bottom)
	# Worst case: a boss table with every anomaly description.
	for id in Catalog.BOSSES:
		g.run.plan[g.run.table_index].id = id
		g._refresh_hud()
		for i in 2:
			await process_frame
		var b: float = g.lbl_hint.get_global_rect().end.y
		if b > 890.0:
			check(false, "side panel fits on a %s boss table (hint bottom %.0f)" % [id, b])
	check(true, "side panel checked on all boss tables")
	# Every bounty text, on the tallest boss rule, must keep the panel in its column.
	var wide := 0.0
	var tall := 0.0
	g.run.plan[g.run.table_index].anomaly = "onepocket"
	g.run.plan[g.run.table_index].boss = true
	for bn in Catalog.BOUNTIES:
		g.run.bounty = bn
		g._refresh_hud()
		g.left_panel.size = Vector2.ZERO
		for i in 2:
			await process_frame
		wide = maxf(wide, g.left_panel.get_global_rect().end.x)
		tall = maxf(tall, g.lbl_hint.get_global_rect().end.y)
	check(wide <= 352.0, "side panel never overlaps the table (right edge %.0f)" % wide)
	check(tall <= 890.0, "hint stays visible with any bounty (bottom %.0f)" % tall)
	# Tab toggles run info from aim and returns to aim.
	g._clear_overlay()
	g.paused = false
	g.info_open = false
	g.state = g.S.AIM
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	root.push_input(tab)
	await process_frame
	check(g.info_open and g.paused, "Tab opens run info and pauses")
	root.push_input(tab)
	await process_frame
	check(not g.info_open and not g.paused and g.state == g.S.AIM, "Tab closes run info back to aim")
	RunState.clear_save()
	print("screens tests: %d failures" % failures)
	quit(1 if failures > 0 else 0)
