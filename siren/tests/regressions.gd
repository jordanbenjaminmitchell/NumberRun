extends SceneTree

## Regressions fixed in 4.1.1
## Run via: godot --headless --script tests/regressions.gd

func _initialize():
	go.call_deferred()

func press(g, at: Vector2) -> void:
	for b in g.ui.get_children():
		if b is Button and b.position == at and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	assert(false, "No button at %s on %s" % [at, g.stage])

func go():
	var gm = root.get_node("GameManager")

	var save = root.get_node("Save")
	save.enlist(1, 1, "Ezra")
	save.add_player(2, "Liam")

	# 1. Stars and finished missions survive a restart, and stay with their own player
	gm.total_stars = 37
	gm.completed_ids = [1.0, 2.0]
	gm.save_profile()
	gm.total_stars = 0
	gm.completed_ids = []
	gm.load_profile()
	assert(gm.total_stars == 37 and gm.completed_ids.size() == 2, "Progress lost on restart: %d" % [gm.total_stars])
	gm.choose(2)
	assert(gm.total_stars == 0 and gm.completed_ids.is_empty(), "Ezra's stars leaked into Liam's save")
	gm.choose(1)
	assert(gm.total_stars == 37, "Ezra's stars lost after switching players")

	# 2. A damaged save falls back to the backup copy
	gm.save_profile()
	var f = FileAccess.open(gm.save_file(), FileAccess.WRITE)
	f.store_string("{\"stars\":3")
	f.close()
	gm.read_save()
	assert(gm.total_stars == 37, "Damaged save did not recover from backup")

	change_scene_to_file("res://siren/scenes/Main.tscn")
	await scene_changed
	var g = current_scene
	var c = g.car
	await physics_frame

	# 4. The four newest vehicles work in Free Drive
	for t in ["custom_truck", "safari_jeep", "moon_rover", "space_shuttle"]:
		g.garage(2)
		g.pick(t)
		assert(g.EVENTS.has(t), "%s has no Free Drive job" % [t])
		g.toybox.trigger_equipment()
		assert(g.toybox.mail_anim_t > 0.5, "%s action button does nothing" % [t])
		g.drive_tick(1.6)
		c.position = g.target
		g.update_unified_action_button(true)
		assert(g.is_job_ready() and not g.event_button.is_queued_for_deletion(), "%s job button missing" % [t])
		g.do_event()
		await process_frame

	# 5. Builder "Drive!" leaves the garage behind, even straight after a Moon trip
	g.garage(7)
	g.pick("moon_rover")
	g.open_truck_builder(0)
	press(g, Vector2(26, 574))
	assert(g.stage == "drive" and c.vehicle_type == "custom_truck", "Builder Drive! did not start")
	assert(not is_instance_valid(g.shop_bay) or g.shop_bay.is_queued_for_deletion(), "Garage left standing in town")
	assert(c.terrain_provider == g.zones, "Town drive is using Moon terrain")

	# 6. Passing the phone keeps the same world and loads the next kid's found stars
	gm.turn_taking = true
	for m in [[7, "moon_rover", g.moon_world], [8, "safari_jeep", g.dino_world], [4, "fire_boat", g.harbor_world]]:
		g.garage(m[0])
		g.pick(m[1])
		g.open_turn_handoff(true)
		assert(gm.profile.has("secret_zones"), "New player has no secret star list")
		press(g, Vector2(330, 545))
		assert(g.stage == "drive" and m[2].visible and not g.town.visible, "Handoff dropped mode %d into the wrong world" % [m[0]])
	gm.turn_taking = false

	# 7. Effects show, and boats animate, outside the town
	g.garage(4)
	g.pick("fire_boat")
	assert(g.toybox.confetti_particles.is_visible_in_tree() and g.toybox.puff_pool[0].get_parent().is_visible_in_tree(), "Effects hidden in Siren Bay")
	g.harbor_world.spray_hold_t = 0.5
	g.drive_tick(0.02)
	assert(c.anim_state.get("spray", false), "Fireboat cannon animation overwritten")

	# 8. The Moon keeps its black sky
	g.garage(7)
	g.pick("moon_rover")
	g.set_weather(1)
	assert(g.cam.environment.background_color == Color("262d4c"), "Weather changed the Moon sky")

	# 9. No stars for sitting in a menu
	g.garage(2)
	g.pick("fire_truck")
	c.position = g.zones.get_active_event().pos
	g.garage(2)
	var before: int = gm.total_stars
	g._process(0.02)
	assert(gm.total_stars == before, "Star awarded in the garage menu")

	# 10. The rescue close-up shows the scene, with the truck out in the open
	var hidden: int = 0
	for sc in gm.all_scenarios:
		g.garage(int(sc.mode == "construction"))
		g.start_chosen_mission(int(sc.id))
		c.position = g.target
		g._process(0.01)
		# These have a worksite of their own, with nothing in the way
		if g.work: continue
		for spot in [g.target, c.position]:
			var ray := PhysicsRayQueryParameters3D.create(g.cam.position, Vector3(spot.x, 1.0, spot.z), 1)
			if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				hidden += 1
		assert(g.district.valid(c.position, 0.8), "Mission %d parks inside a building" % [int(sc.id)])
		await process_frame
	assert(hidden == 0, "%d rescue scenes hidden behind buildings" % [hidden])
	g.garage(0)
	assert(g.cam.rotation.y == 0.0, "Camera still turned after a rescue")

	# 11. Button words fit their buttons
	for words in ["Rescue Chopper", "Balloon on the Clocktower"]:
		var px: int = g.fit_size(words, 108, 22, 8)
		assert(g.wide(words, px) <= 108, "Text overflows: " + words)

	print("All regression groups PASSED")
	g.clear()
	await create_timer(0.3).timeout
	quit()
