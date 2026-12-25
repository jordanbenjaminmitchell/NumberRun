class_name PilotStage
extends Node2D

## Complete 6-Slot Animated Character Stage & Event-Driven Reaction Controller (7 Rigs!).
## Mounts native Godot 4 cutout Pilot rigs on 2.5D corrugated cardboard podiums above the
## gameplay board (left = selected pilot, right = supporting crew buddy), on Pilot Select
## cards (all 6 slots live & animated!), and on the Victory Certificate.
##
## Slot mapping (preserves 100% existing save & perk indices):
##   0 = Liam, 1 = Ezra, 2 = Mako, 3 = Omi, 4 = Opi,
##   5 = Lizzy (default) or Nova (selectable alternate look!)

const PILOT_SCENES := {
	0: "res://blocky/crew/Liam/Liam.tscn",
	1: "res://blocky/crew/Ezra/Ezra.tscn",
	2: "res://blocky/crew/Mako/Mako.tscn",
	3: "res://blocky/crew/Omi/Omi.tscn",
	4: "res://blocky/crew/Opi/Opi.tscn",
	5: "res://blocky/crew/Lizzy/Lizzy.tscn"
}
const SLOT5_NOVA_SCENE := "res://blocky/crew/Nova/Nova.tscn"

const ANIMATED_IDS := [0, 1, 2, 3, 4, 5]

var _loaded_scenes: Dictionary = {}
var use_nova_alt: bool = false
var primary_id: int = -1
var buddy_id: int = -1
var buddy_cycle_offset: int = 0
var _primary_alt_state: bool = false
var _buddy_alt_state: bool = false
var _select5_alt_state: bool = false

var primary_actor: Node2D = null
var buddy_actor: Node2D = null
var victory_actor: Node2D = null
var select_actors: Dictionary = {} # pilot_id -> Node2D

var audio_ref: CraftAudio = null
var reduced_motion: bool = false
var paused: bool = false
var dragging_suspend: bool = false

func _scene_path_for(pilot_id: int) -> String:
	if pilot_id == 5 and use_nova_alt:
		return SLOT5_NOVA_SCENE
	return String(PILOT_SCENES.get(pilot_id, ""))

func _get_scene(pilot_id: int) -> PackedScene:
	var path := _scene_path_for(pilot_id)
	if path.is_empty():
		return null
	if not _loaded_scenes.has(path):
		if ResourceLoader.exists(path):
			_loaded_scenes[path] = ResourceLoader.load(path)
		else:
			_loaded_scenes[path] = null
	return _loaded_scenes[path] as PackedScene

func has_rig(pilot_id: int) -> bool:
	return _get_scene(pilot_id) != null

func set_slot5_alt(nova_alt: bool) -> void:
	if use_nova_alt == nova_alt:
		return
	use_nova_alt = nova_alt
	# Respawn any currently mounted slot 5 actor so it swaps live between Lizzy & Nova!
	if primary_id == 5:
		_spawn_primary(5)
	if buddy_id == 5:
		_spawn_buddy(5)
	if select_actors.has(5) and select_actors[5] != null:
		select_actors[5].queue_free()
		select_actors.erase(5)
	if victory_actor != null and victory_actor.get_meta("pid", -1) == 5:
		victory_actor.queue_free()
		victory_actor = null

func _choose_buddy_id(sel_id: int) -> int:
	var pool: Array[int] = []
	for pid in ANIMATED_IDS:
		if pid != sel_id:
			pool.append(pid)
	if pool.is_empty():
		return 0
	return pool[posmod(buddy_cycle_offset, pool.size())]

func cycle_buddy() -> void:
	buddy_cycle_offset += 1
	if primary_id >= 0:
		var next_b := _choose_buddy_id(primary_id)
		_spawn_buddy(next_b)
		if buddy_actor != null and buddy_actor.has_method("trigger_reaction"):
			buddy_actor.trigger_reaction("selected", "happy", 1.2, 1.0)

func _apply_flags(actor: Node2D) -> void:
	if actor == null:
		return
	actor.reduced_motion = reduced_motion
	actor.paused = paused
	actor.dragging_suspend = dragging_suspend

func _spawn_primary(pilot_id: int) -> void:
	if primary_actor != null:
		primary_actor.queue_free()
		primary_actor = null
	primary_id = pilot_id
	_primary_alt_state = use_nova_alt
	var ps := _get_scene(pilot_id)
	if ps != null:
		primary_actor = ps.instantiate() as Node2D
		_apply_flags(primary_actor)
		add_child(primary_actor)

func _spawn_buddy(pilot_id: int) -> void:
	if buddy_actor != null:
		buddy_actor.queue_free()
		buddy_actor = null
	buddy_id = pilot_id
	_buddy_alt_state = use_nova_alt
	var ps := _get_scene(pilot_id)
	if ps != null:
		buddy_actor = ps.instantiate() as Node2D
		_apply_flags(buddy_actor)
		add_child(buddy_actor)

func set_reduced_motion(rm: bool) -> void:
	reduced_motion = rm
	for a in [primary_actor, buddy_actor, victory_actor]:
		_apply_flags(a)
	for k in select_actors.keys():
		_apply_flags(select_actors[k])

func set_paused(p: bool) -> void:
	paused = p
	for a in [primary_actor, buddy_actor, victory_actor]:
		_apply_flags(a)
	for k in select_actors.keys():
		_apply_flags(select_actors[k])

func set_dragging(d: bool) -> void:
	dragging_suspend = d
	_apply_flags(primary_actor)
	_apply_flags(buddy_actor)

func cancel_all_timers() -> void:
	for a in [primary_actor, buddy_actor]:
		if a != null and a.has_method("cancel_timers"):
			a.cancel_timers()

func hide_all() -> void:
	if primary_actor != null:
		primary_actor.visible = false
	if buddy_actor != null:
		buddy_actor.visible = false
	if victory_actor != null:
		victory_actor.visible = false
	for k in select_actors.keys():
		if select_actors[k] != null:
			select_actors[k].visible = false

## Positions ONLY the player's selected pilot on the gameplay podium (no second confusing pilot!).
func sync_gameplay_pilot(pilot_id: int, anchor: Vector2, primary_scale: float) -> void:
	if DisplayServer.get_name() == "headless":
		hide_all()
		return
	if buddy_actor != null:
		buddy_actor.visible = false
	if victory_actor != null:
		victory_actor.visible = false
	for k in select_actors.keys():
		if select_actors[k] != null:
			select_actors[k].visible = false

	if primary_id != pilot_id or (pilot_id == 5 and _primary_alt_state != use_nova_alt):
		_spawn_primary(pilot_id)

	if primary_actor != null:
		primary_actor.visible = true
		primary_actor.position = anchor
		primary_actor.scale = Vector2.ONE * primary_scale

## Legacy dual-podium signature preserved for compatibility (hides buddy so only selected pilot shows).
func sync_gameplay_podiums(pilot_id: int, left_anchor: Vector2, _right_anchor: Vector2, primary_scale: float, _buddy_scale: float) -> void:
	sync_gameplay_pilot(pilot_id, left_anchor, primary_scale)

## Positions live animated rigs inside ALL 6 Pilot Select cards!
func sync_pilot_select(card_anchors: Dictionary, rig_scale: float) -> void:
	if DisplayServer.get_name() == "headless":
		hide_all()
		return
	if primary_actor != null:
		primary_actor.visible = false
	if buddy_actor != null:
		buddy_actor.visible = false
	if victory_actor != null:
		victory_actor.visible = false

	for pid in PILOT_SCENES.keys():
		var need_spawn := (not select_actors.has(pid)) or select_actors[pid] == null or (int(pid) == 5 and _select5_alt_state != use_nova_alt)
		if need_spawn:
			if select_actors.has(pid) and select_actors[pid] != null:
				select_actors[pid].queue_free()
			var ps := _get_scene(int(pid))
			if ps != null:
				var inst := ps.instantiate() as Node2D
				_apply_flags(inst)
				add_child(inst)
				inst.set_expression("happy")
				inst.play_animation("idle")
				select_actors[pid] = inst
				if int(pid) == 5:
					_select5_alt_state = use_nova_alt
		var actor: Node2D = select_actors.get(pid, null)
		if actor != null:
			if card_anchors.has(pid):
				actor.visible = true
				actor.position = card_anchors[pid] as Vector2
				actor.scale = Vector2.ONE * rig_scale
			else:
				actor.visible = false

## Positions the live animated winning pilot celebrating on the Victory Certificate!
func sync_victory_pilot(pilot_id: int, anchor: Vector2, rig_scale: float) -> void:
	if DisplayServer.get_name() == "headless":
		hide_all()
		return
	if primary_actor != null:
		primary_actor.visible = false
	if buddy_actor != null:
		buddy_actor.visible = false
	for k in select_actors.keys():
		if select_actors[k] != null:
			select_actors[k].visible = false

	if not has_rig(pilot_id):
		if victory_actor != null:
			victory_actor.visible = false
		return

	var want_key := "%d_%s" % [pilot_id, str(use_nova_alt)]
	if victory_actor == null or String(victory_actor.get_meta("pkey", "")) != want_key:
		if victory_actor != null:
			victory_actor.queue_free()
		var ps := _get_scene(pilot_id)
		victory_actor = ps.instantiate() as Node2D
		victory_actor.set_meta("pid", pilot_id)
		victory_actor.set_meta("pkey", want_key)
		_apply_flags(victory_actor)
		add_child(victory_actor)
		victory_actor.trigger_reaction("victory", "celebrating", 0.0, 1.15, pilot_id == 1, 8.0)

	victory_actor.visible = true
	victory_actor.position = anchor
	victory_actor.scale = Vector2.ONE * rig_scale

## Event-driven gameplay reaction dispatcher covering every gameplay milestone!
func on_event(ev: String, data: Dictionary = {}) -> void:
	var combo := int(data.get("combo", 0))
	var combo_energy := 1.0 + minf(float(combo), 6.0) * 0.10
	var ezra_visible := (primary_id == 1)

	match ev:
		"selected":
			cancel_all_timers()
			if primary_actor != null:
				primary_actor.trigger_reaction("selected", "happy", 0.0, 1.0, false, 1.6 if primary_id == 1 else 0.0)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("place", "happy", 0.0, 1.0)
			if primary_id == 1 and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"piece_picked":
			set_dragging(true)
			var pos: Vector2 = data.get("pos", Vector2.ZERO)
			if primary_actor != null:
				primary_actor.set_look_target(pos)
			if buddy_actor != null:
				buddy_actor.set_look_target(pos)

		"piece_drag":
			var pos: Vector2 = data.get("pos", Vector2.ZERO)
			if primary_actor != null:
				primary_actor.set_look_target(pos)
			if buddy_actor != null:
				buddy_actor.set_look_target(pos)

		"piece_released":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.clear_look_target()
			if buddy_actor != null:
				buddy_actor.clear_look_target()

		"piece_placed":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.clear_look_target()
				primary_actor.trigger_reaction("place", "happy", 0.0, 1.0)
			if buddy_actor != null:
				buddy_actor.clear_look_target()

		"invalid_placement":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.clear_look_target()
				primary_actor.trigger_confused()
			if buddy_actor != null:
				buddy_actor.clear_look_target()

		"single_line":
			set_dragging(false)
			var mood := "happy" if combo < 2 else ("excited" if combo < 4 else "celebrating")
			if primary_actor != null:
				primary_actor.trigger_reaction("celebrate", mood, 0.0, combo_energy, false, 2.4)
			if buddy_actor != null and combo >= 2:
				buddy_actor.trigger_reaction("place", "happy", 0.0, combo_energy)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"double_line":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.trigger_reaction("dance", "excited", 2.0, maxf(1.12, combo_energy), false, 2.2)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("celebrate", "happy", 0.0, 1.05, false, 1.6)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"triple_line":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.trigger_reaction("dance", "celebrating", 2.4, maxf(1.22, combo_energy), primary_id == 1, 2.8)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("dance", "celebrating", 2.2, 1.18, buddy_id == 1, 2.4)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"quad_line":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.trigger_reaction("victory", "laughing", 3.2, maxf(1.32, combo_energy), primary_id == 1, 3.6)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("victory", "laughing", 3.0, 1.28, buddy_id == 1, 3.2)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"special_activated":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.trigger_reaction("celebrate", "excited", 0.0, maxf(1.15, combo_energy), false, 2.2)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("place", "excited", 0.0, 1.10, false, 1.6)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"legendary_upgrade":
			set_dragging(false)
			if primary_actor != null:
				primary_actor.trigger_reaction("victory", "celebrating", 3.0, 1.25, primary_id == 1, 3.2)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("victory", "celebrating", 2.8, 1.20, buddy_id == 1, 3.0)
			if ezra_visible and audio_ref != null:
				audio_ref.play_ezra_beacon()

		"board_pressure":
			var worried := bool(data.get("nearly_full", false))
			if primary_actor != null:
				primary_actor.set_worried_state(worried)
			if buddy_actor != null:
				buddy_actor.set_worried_state(worried)

		"stage_clear":
			set_dragging(false)
			cancel_all_timers()
			if primary_actor != null:
				primary_actor.trigger_reaction("victory", "celebrating", 3.0, 1.20, primary_id == 1, 3.0)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("victory", "celebrating", 3.0, 1.15, buddy_id == 1, 3.0)

		"defeat":
			set_dragging(false)
			cancel_all_timers()
			if primary_actor != null:
				primary_actor.trigger_reaction("defeat", "sad", 0.0, 1.0)
			if buddy_actor != null:
				buddy_actor.trigger_reaction("defeat", "worried", 0.0, 1.0)
