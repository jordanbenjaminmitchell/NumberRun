extends Node2D

## Enhanced Cutout Stop-Motion Pilot Controller for Blocky Blaster.
## Preserves 100% compatibility with supplied PilotKit-01 scenes & Motion.tres libraries
## while adding:
##  - Crisp 18 FPS stop-motion animation quantization inside a 60 FPS game loop
##  - Natural periodic auto-blinking (0.11s blink restoring prior mood)
##  - Dynamic piece-tracking head & eye look-at while dragging
##  - Character-specific secondary motion (Liam's corgi hop & goggle adjust,
##    Ezra's scarf flutter, helmet beacon pulse & celebration liftoff,
##    Omi's 8-tentacle staggered waves, worry curl & pencil/goggle wiggle)
##  - Grounded tabletop contact shadow that responds to jumps & liftoffs

const MOODS = ["neutral","happy","excited","laughing","concentrating","surprised","worried","sad","determined","sleeping","blinking","celebrating"]
const CLIPS = ["idle","selected","place","dance","celebrate","worry","defeat","victory"]
const STOP_MOTION_FPS := 18.0

@onready var rig: Node2D = $Rig
@onready var body: Node2D = $Rig/Body
@onready var head: Sprite2D = $Rig/Body/Head
@onready var player: AnimationPlayer = $AnimationPlayer

var current_mood: String = "neutral"
var base_mood: String = "neutral"
var reduced_motion: bool = false
var paused: bool = false
var dragging_suspend: bool = false
var energy_scale: float = 1.0

var _sm_accum: float = 0.0
var _sm_time: float = 0.0
var _blink_cooldown: float = 3.2
var _blink_timer: float = 0.0
var _return_timer: float = 0.0
var _worried_state: bool = false

# Look-at tracking (global space)
var _look_active: bool = false
var _look_target: Vector2 = Vector2.ZERO

# Character-specific flourish timers
var _confused_timer: float = 0.0
var _corgi_hop_timer: float = 0.0
var _corgi_idle_hop_cd: float = 2.6
var _corgi_ear_twitch_cd: float = 1.9
var _corgi_ear_twitch_t: float = 0.0
var _corgi_ear_twitch_side: float = 1.0
var _corgi_mat: ShaderMaterial = null
var _liftoff_timer: float = 0.0
var _beacon_excited_timer: float = 0.0
var _idle_quirk_timer: float = 5.5
var _idle_quirk_active: float = 0.0

# Cached optional character nodes (zero hardcoding - covers all 7 cast rigs!)
var _corgi: Sprite2D = null
var _goggles: Sprite2D = null
var _specs: Sprite2D = null
var _tail: Sprite2D = null
var _arm_l: Sprite2D = null
var _arm_r: Sprite2D = null
var _scarf: Sprite2D = null
var _beacon: Sprite2D = null
var _wing_l: Sprite2D = null
var _wing_r: Sprite2D = null
var _pencil: Sprite2D = null
var _apple: Sprite2D = null
var _ufo: Sprite2D = null
var _boot_l: Sprite2D = null
var _boot_r: Sprite2D = null
var _beacon_flare: Node2D = null
var _beacon_flare_mat: Array[Polygon2D] = []
var _curls: Array[Sprite2D] = []
var _curl_base_rot: Array[float] = []
var _corgi_base_pos: Vector2 = Vector2(281, 15)
var _goggles_base_y: float = -364.5
var _specs_base_y: float = 0.0
var _pencil_base_rot: float = 0.0
var _eye_l_base: Vector2 = Vector2.ZERO
var _eye_r_base: Vector2 = Vector2.ZERO
var _is_mako: bool = false
var _is_opi: bool = false
var _is_lizzy: bool = false
var _is_nova: bool = false

func _ready() -> void:
	# Step AnimationPlayer manually on our 18 FPS stop-motion cadence for authentic cutout snap!
	player.callback_mode_process = AnimationPlayer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.animation_finished.connect(_finished)

	_corgi = get_node_or_null("Corgi") as Sprite2D
	if _corgi != null:
		_corgi_base_pos = _corgi.position
		_setup_articulated_corgi()
	_goggles = head.get_node_or_null("Goggles") as Sprite2D
	if _goggles != null:
		_goggles_base_y = _goggles.position.y
	_specs = head.get_node_or_null("Specs") as Sprite2D
	if _specs != null:
		_specs_base_y = _specs.position.y
	_tail = body.get_node_or_null("Tail") as Sprite2D
	_arm_l = body.get_node_or_null("ArmL") as Sprite2D
	_arm_r = body.get_node_or_null("ArmR") as Sprite2D
	_scarf = body.get_node_or_null("Scarf") as Sprite2D
	_beacon = head.get_node_or_null("Beacon") as Sprite2D
	if _beacon != null:
		_setup_ezra_beacon_flare()
	_wing_l = body.get_node_or_null("WingL") as Sprite2D
	_wing_r = body.get_node_or_null("WingR") as Sprite2D
	_pencil = head.get_node_or_null("Pencil") as Sprite2D
	if _pencil != null:
		_pencil_base_rot = _pencil.rotation
	_apple = body.get_node_or_null("Curl1/Apple") as Sprite2D
	_ufo = rig.get_node_or_null("UfoSaucer") as Sprite2D
	_boot_l = rig.get_node_or_null("BootL") as Sprite2D
	_boot_r = rig.get_node_or_null("BootR") as Sprite2D

	_is_mako = (name == "Mako")
	_is_opi = head.has_node("Bill")
	_is_lizzy = (_specs != null)
	_is_nova = (name == "Nova")

	var el := head.get_node_or_null("EyeL") as Sprite2D
	var er := head.get_node_or_null("EyeR") as Sprite2D
	if el != null:
		_eye_l_base = el.position
	if er != null:
		_eye_r_base = er.position

	_curls.clear()
	_curl_base_rot.clear()
	for i in range(8):
		var c := body.get_node_or_null("Curl%d" % i) as Sprite2D
		if c != null:
			_curls.append(c)
			_curl_base_rot.append(c.rotation)

	_blink_cooldown = randf_range(2.4, 4.8)
	_idle_quirk_timer = randf_range(4.5, 8.5)
	set_expression("neutral")
	play_animation("idle")

func _finished(_clip: StringName) -> void:
	energy_scale = 1.0
	if _worried_state:
		play_animation("worry")
		set_expression("worried")
	else:
		play_animation("idle")
		set_expression("neutral")

func play_animation(clip: String) -> bool:
	if clip not in CLIPS:
		return false
	if player.current_animation == clip:
		player.seek(0.0, true)
	player.play(clip, 0.08)
	player.advance(0.0)
	queue_redraw()
	return true

func set_expression(mood: String, record_base: bool = true) -> bool:
	var i := MOODS.find(mood)
	if i < 0:
		return false
	current_mood = mood
	if record_base and mood != "blinking":
		base_mood = mood
	for m in MOODS:
		head.get_node("M_" + m).visible = (m == mood)
	for side in ["L", "R"]:
		var sign_x := 1.0 if side == "L" else -1.0
		var eye := head.get_node("Eye" + side) as Sprite2D
		var brow := head.get_node("Brow" + side) as Sprite2D
		eye.scale.y = [1.0, 0.86, 1.15, 0.13, 0.66, 1.23, 1.0, 0.8, 0.72, 0.09, 0.12, 0.18][i]
		eye.rotation = sign_x * [0.0, 0.0, 0.0, -0.24, 0.18, 0.0, -0.12, -0.22, 0.22, 0.1, 0.0, -0.15][i]
		brow.rotation = sign_x * [0.0, -0.1, -0.24, -0.15, 0.39, -0.12, -0.36, -0.52, 0.5, 0.08, 0.0, -0.32][i]
		brow.position.y = eye.position.y - [50.0, 52.0, 64.0, 46.0, 38.0, 70.0, 57.0, 44.0, 40.0, 33.0, 44.0, 59.0][i]
	if head.has_node("Bill"):
		head.get_node("Bill").scale.y = [0.72, 0.9, 1.1, 1.18, 0.54, 1.2, 0.63, 0.5, 0.58, 0.44, 0.68, 1.22][i]
	if head.has_node("Beak"):
		head.get_node("Beak").position.y = -121.0 - [0.0, 4.0, 15.0, 19.0, 0.0, 14.0, 0.0, 0.0, 0.0, 0.0, 0.0, 18.0][i]
	return true

func cancel_timers() -> void:
	_return_timer = 0.0
	_confused_timer = 0.0
	_liftoff_timer = 0.0
	_beacon_excited_timer = 0.0
	_corgi_hop_timer = 0.0
	energy_scale = 1.0

func trigger_reaction(clip: String, mood: String, duration: float = 0.0, energy: float = 1.0, liftoff: bool = false, beacon_sec: float = 0.0) -> void:
	energy_scale = clampf(energy, 0.85, 1.75)
	_return_timer = duration
	_confused_timer = 0.0
	if liftoff:
		_liftoff_timer = maxf(_liftoff_timer, 1.25)
	if beacon_sec > 0.0:
		_beacon_excited_timer = maxf(_beacon_excited_timer, beacon_sec)
	if _corgi != null and (clip == "place" or clip == "celebrate" or clip == "dance" or clip == "victory"):
		_corgi_hop_timer = maxf(_corgi_hop_timer, 0.65 if clip == "place" else 1.8)
	set_expression(mood)
	play_animation(clip)

func trigger_confused() -> void:
	_confused_timer = 0.60
	set_expression("surprised")
	if _corgi != null:
		_corgi_hop_timer = 0.45

func set_worried_state(is_worried: bool) -> void:
	if _worried_state == is_worried:
		return
	_worried_state = is_worried
	if _return_timer <= 0.0 and (player.current_animation == "idle" or player.current_animation == "worry"):
		if _worried_state:
			play_animation("worry")
			set_expression("worried")
		else:
			play_animation("idle")
			set_expression("neutral")

func set_look_target(global_pos: Vector2) -> void:
	_look_active = true
	_look_target = global_pos
	if _return_timer <= 0.0 and _confused_timer <= 0.0:
		set_expression("concentrating")

func clear_look_target() -> void:
	if not _look_active:
		return
	_look_active = false
	if _return_timer <= 0.0 and _confused_timer <= 0.0:
		set_expression("worried" if _worried_state else "neutral")

func _process(delta: float) -> void:
	if not visible or reduced_motion or paused:
		return

	# Suspend distracting dance motion while player is actively dragging a piece
	var cur_anim := String(player.current_animation)
	var pause_party_for_drag := dragging_suspend and (cur_anim == "dance" or cur_anim == "celebrate")

	# Timed reaction return (for looping dance/victory bursts)
	if _return_timer > 0.0:
		_return_timer = maxf(0.0, _return_timer - delta)
		if _return_timer <= 0.0:
			energy_scale = 1.0
			if _worried_state:
				play_animation("worry")
				set_expression("worried")
			else:
				play_animation("idle")
				set_expression("neutral")

	if _confused_timer > 0.0:
		_confused_timer = maxf(0.0, _confused_timer - delta)
		if _confused_timer <= 0.0 and _return_timer <= 0.0:
			set_expression("worried" if _worried_state else "neutral")

	if _corgi_hop_timer > 0.0:
		_corgi_hop_timer = maxf(0.0, _corgi_hop_timer - delta)
	if _corgi != null:
		if _corgi_ear_twitch_t > 0.0:
			_corgi_ear_twitch_t = maxf(0.0, _corgi_ear_twitch_t - delta)
		else:
			_corgi_ear_twitch_cd -= delta
			if _corgi_ear_twitch_cd <= 0.0:
				_corgi_ear_twitch_cd = randf_range(1.6, 3.4)
				_corgi_ear_twitch_t = 0.42
				_corgi_ear_twitch_side = -1.0 if randf() < 0.5 else 1.0
		if _corgi_hop_timer <= 0.0 and cur_anim == "idle":
			_corgi_idle_hop_cd -= delta
			if _corgi_idle_hop_cd <= 0.0:
				_corgi_idle_hop_cd = randf_range(3.0, 5.4)
				_corgi_hop_timer = 0.58
	if _liftoff_timer > 0.0:
		_liftoff_timer = maxf(0.0, _liftoff_timer - delta)
	if _beacon_excited_timer > 0.0:
		_beacon_excited_timer = maxf(0.0, _beacon_excited_timer - delta)

	# Natural periodic blinking during calm moods
	if _blink_timer > 0.0:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			set_expression(base_mood, false)
	else:
		_blink_cooldown -= delta
		if _blink_cooldown <= 0.0:
			_blink_cooldown = randf_range(2.6, 5.2)
			if base_mood in ["neutral", "happy", "concentrating", "worried", "determined"]:
				_blink_timer = 0.11
				set_expression("blinking", false)

	# Occasional idle quirk (Liam adjusts goggles, Omi wiggles pencil/goggles)
	if player.current_animation == "idle":
		if _idle_quirk_active > 0.0:
			_idle_quirk_active = maxf(0.0, _idle_quirk_active - delta)
		else:
			_idle_quirk_timer -= delta
			if _idle_quirk_timer <= 0.0:
				_idle_quirk_timer = randf_range(5.5, 10.0)
				_idle_quirk_active = 0.75

	# Quantize animation & secondary motion cleanly to 18 FPS stop-motion ticks!
	var step := 1.0 / STOP_MOTION_FPS
	_sm_accum += delta
	if _sm_accum >= step:
		var advance_dt := floorf(_sm_accum / step) * step
		_sm_accum -= advance_dt
		_sm_time += advance_dt
		if not pause_party_for_drag:
			player.advance(advance_dt * energy_scale)
		_apply_secondary_motion()
		queue_redraw()

func _apply_secondary_motion() -> void:
	var cur := String(player.current_animation)
	var is_party := (cur == "dance" or cur == "celebrate" or cur == "victory")
	var is_worry := (cur == "worry" or cur == "defeat")

	# 1. Look-at piece tracking (gentle head turn + eye shift toward dragged piece)
	var el := head.get_node_or_null("EyeL") as Sprite2D
	var er := head.get_node_or_null("EyeR") as Sprite2D
	if _look_active:
		var local_dir := (to_local(_look_target) - Vector2(0, -400)).normalized()
		head.rotation += clampf(local_dir.x * 0.16, -0.18, 0.18)
		if el != null and er != null:
			var eye_off := Vector2(clampf(local_dir.x * 16.0, -16.0, 16.0), clampf(local_dir.y * 12.0, -10.0, 14.0))
			el.position = _eye_l_base + eye_off
			er.position = _eye_r_base + eye_off
	else:
		if el != null and er != null:
			el.position = _eye_l_base
			er.position = _eye_r_base

	# 2. Brief confused head shake on invalid placement
	if _confused_timer > 0.0:
		var u := _confused_timer / 0.60
		head.rotation += sin(u * TAU * 2.5) * 0.22 * u

	# 3. Liam-specific: Goggles bounce & occasional adjust + independent Corgi hop & head tilt!
	if _goggles != null:
		var g_off := 0.0
		if is_party:
			g_off = -absf(sin(_sm_time * 9.5 * energy_scale)) * 24.0
			_goggles.rotation += sin(_sm_time * 9.5 * energy_scale) * 0.07
		if _idle_quirk_active > 0.0:
			var q := sin((_idle_quirk_active / 0.75) * PI)
			g_off -= q * 16.0
			_goggles.rotation += q * 0.12
			if _arm_r != null:
				_arm_r.rotation -= q * 1.15
		_goggles.position.y = _goggles_base_y + g_off

	if _tail != null and is_party:
		_tail.rotation += sin(_sm_time * 11.0 * energy_scale) * 0.22

	if _corgi != null:
		# Lively independent Corgi motion: breathing, ear twitches, head tilts, eager look-tracking, & joyful hops!
		var breath_wave := sin(_sm_time * 4.4)
		var hop_y := 0.0
		var scoot_x := 0.0
		var tilt := sin(_sm_time * 3.0) * 0.055
		var sx := 1.0 - breath_wave * 0.032
		var sy := 1.0 + breath_wave * 0.042
		var head_tilt := sin(_sm_time * 2.3 + 0.7) * 0.13
		var head_bob := breath_wave * 0.018
		var ear_l := sin(_sm_time * 3.8) * 0.08
		var ear_r := sin(_sm_time * 3.8 + 0.65) * 0.08

		# Cute independent ear twitch quirk
		if _corgi_ear_twitch_t > 0.0:
			var tw := sin((_corgi_ear_twitch_t / 0.42) * PI) * sin(_sm_time * 28.0) * 0.24
			if _corgi_ear_twitch_side < 0.0:
				ear_l += tw
			else:
				ear_r -= tw

		if _confused_timer > 0.0:
			# Classic curious puppy head-tilt with asymmetric perked ears!
			var cu := sin((_confused_timer / 0.60) * PI)
			head_tilt = 0.28 * cu
			ear_l = 0.22 * cu
			ear_r = -0.18 * cu
			tilt = 0.10 * cu
		elif is_party or _corgi_hop_timer > 0.0:
			var f := (11.2 * energy_scale) if is_party else 9.6
			var s_raw := sin(_sm_time * f)
			var wave := absf(s_raw)
			# Anticipation crouch at bottom + snappy peak stretch in air!
			var arc := pow(wave, 0.78)
			hop_y = -arc * (102.0 if is_party else 58.0)
			scoot_x = sin(_sm_time * f * 0.5) * (24.0 if is_party else 10.0)
			tilt = s_raw * (0.20 if is_party else 0.13)
			sy = 0.87 + arc * 0.22
			sx = 1.13 - arc * 0.17
			head_tilt = -s_raw * (0.18 if is_party else 0.12)
			var ear_bounce := cos(_sm_time * f) * (0.30 if is_party else 0.20)
			ear_l = ear_bounce + 0.10
			ear_r = -ear_bounce - 0.10
		elif is_worry:
			# Ears droop slightly + tiny nervous shiver
			ear_l = -0.22 + sin(_sm_time * 16.0) * 0.04
			ear_r = 0.22 - sin(_sm_time * 16.0) * 0.04
			head_tilt = -0.14 + sin(_sm_time * 5.0) * 0.05
			scoot_x = -12.0 + sin(_sm_time * 18.0) * 3.0
			sy = 0.94 + breath_wave * 0.03
			sx = 1.06 - breath_wave * 0.03
		elif _look_active:
			# Eagerly watching the dragged piece - ears perk straight up & head tilts toward it!
			var ldir := (to_local(_look_target) - (_corgi_base_pos + Vector2(0, -160))).normalized()
			head_tilt = clampf(ldir.x * 0.26, -0.26, 0.26)
			ear_l = 0.18 + sin(_sm_time * 9.0) * 0.05
			ear_r = -0.18 - sin(_sm_time * 9.0) * 0.05
			sy = 1.05 + absf(sin(_sm_time * 7.0)) * 0.04
			sx = 0.96 - absf(sin(_sm_time * 7.0)) * 0.03

		_corgi.position = _corgi_base_pos + Vector2(scoot_x, hop_y)
		_corgi.rotation = tilt
		_corgi.scale = Vector2(sx, sy)
		if _corgi_mat != null:
			_corgi_mat.set_shader_parameter("head_tilt", head_tilt)
			_corgi_mat.set_shader_parameter("head_bob", head_bob)
			_corgi_mat.set_shader_parameter("ear_l", ear_l)
			_corgi_mat.set_shader_parameter("ear_r", ear_r)
			_corgi_mat.set_shader_parameter("breath", breath_wave * 0.035)

	# 4. Ezra-specific: Scarf follow-through flutter, helmet rescue beacon pulse, & celebration liftoff!
	if _scarf != null:
		var flutter := (0.28 if is_party or _liftoff_timer > 0.0 else 0.08)
		_scarf.rotation += sin(_sm_time * (12.0 if is_party else 4.2) - 0.6) * flutter

	if _beacon != null:
		var siren_active := (_beacon_excited_timer > 0.0 or is_party or _liftoff_timer > 0.0)
		var pulse := 0.5 + 0.5 * sin(_sm_time * (18.0 if siren_active else 3.2))
		if siren_active:
			_beacon.self_modulate = Color(1.0 + pulse * 0.85, 0.52 + pulse * 0.48, 0.42 + pulse * 0.25, 1.0)
			_beacon.scale = Vector2.ONE * (1.0 + pulse * 0.24)
		else:
			_beacon.self_modulate = Color(1.0 + pulse * 0.22, 0.92 + pulse * 0.08, 0.90 + pulse * 0.06, 1.0)
			_beacon.scale = Vector2.ONE * (1.0 + pulse * 0.05)
		if _beacon_flare != null:
			_beacon_flare.visible = siren_active or pulse > 0.65
			_beacon_flare.rotation = _sm_time * (9.5 if siren_active else 1.8)
			var f_sc := (0.95 + pulse * 0.55) if siren_active else (0.38 + pulse * 0.18)
			_beacon_flare.scale = Vector2.ONE * f_sc
			var f_alpha := (0.45 + pulse * 0.50) if siren_active else ((pulse - 0.65) * 0.70)
			_beacon_flare.modulate = Color(1.0, 0.28 + pulse * 0.45, 0.18, clampf(f_alpha, 0.0, 0.95))

	if _liftoff_timer > 0.0:
		var u := sin((_liftoff_timer / 1.25) * PI)
		rig.position.y -= u * 115.0
		if _wing_l != null and _wing_r != null:
			var flap := sin(_sm_time * 22.0) * 0.42
			_wing_l.rotation -= 0.45 + flap
			_wing_r.rotation += 0.45 + flap

	# 5. Omi-specific: 8 independent staggered tentacles + worry curl + celebration spin-dance + pencil wiggle!
	if not _curls.is_empty():
		for ci in range(_curls.size()):
			var side := -1.0 if (ci % 2 == 0) else 1.0
			var phase := float(ci) * 0.74
			if is_worry:
				# Curl tentacles inward protectively when board is nearly full!
				_curls[ci].rotation += side * (-0.30 + sin(_sm_time * 4.5 + phase) * 0.08)
			elif is_party:
				# Extend outward & wave in a lively staggered celebration dance!
				_curls[ci].rotation += side * (0.22 + sin(_sm_time * 10.5 * energy_scale + phase) * 0.34)
			else:
				_curls[ci].rotation += sin(_sm_time * 3.4 + phase) * 0.10

		if is_party:
			# Bouncy playful spin-sway during tentacle dance!
			body.rotation += sin(_sm_time * 6.5 * energy_scale) * 0.10

	if _pencil != null and _idle_quirk_active > 0.0:
		var pq := sin((_idle_quirk_active / 0.75) * PI)
		_pencil.rotation = _pencil_base_rot + sin(_sm_time * 18.0) * 0.20 * pq
	if _apple != null and _curls.size() > 1:
		var sway := sin(_sm_time * (8.5 if is_party else 3.2)) * (0.18 if is_party else 0.06)
		_apple.rotation = -(_curls[1].rotation + body.rotation) + sway

	# 6. Lizzy-specific: Gentle starry manta-ray hover glide, wing-fin wave, tail sway, & specs bounce!
	if _is_lizzy:
		var glide_y := sin(_sm_time * (5.2 if is_party else 2.2)) * (26.0 if is_party else 14.0)
		rig.position.y -= (10.0 + glide_y)
		if _wing_l != null and _wing_r != null:
			var wf := sin(_sm_time * (7.5 if is_party else 2.8)) * (0.22 if is_party else 0.09)
			_wing_l.rotation -= wf
			_wing_r.rotation += wf
		if _tail != null:
			_tail.rotation += sin(_sm_time * (6.0 if is_party else 2.4) - 0.8) * (0.16 if is_party else 0.07)
		if _specs != null:
			var sp_b := -absf(sin(_sm_time * 8.5 * energy_scale)) * 14.0 if is_party else 0.0
			_specs.position.y = _specs_base_y + sp_b

	# 7. Mako-specific: Hovering cross-legged on his handmade craft UFO saucer + eager tail wag!
	if _is_mako:
		if _tail != null:
			var wag_f := 13.0 * energy_scale if is_party else 5.2
			_tail.rotation += sin(_sm_time * wag_f) * (0.28 if is_party else 0.11)
		if _ufo != null:
			var hov_f := 5.8 * energy_scale if is_party else 2.4
			var hov_y := sin(_sm_time * hov_f) * (24.0 if is_party else 13.0)
			rig.position.y -= (24.0 + hov_y)
			rig.rotation = sin(_sm_time * (4.2 if is_party else 1.7)) * (0.085 if is_party else 0.042)
			_ufo.scale = Vector2(1.04 + sin(_sm_time * 4.8) * 0.018, 1.04 - sin(_sm_time * 4.8) * 0.012)
			# Keep Mako's sneakers cleanly tucked cross-legged on the UFO deck (with playful heel kick!)
			if _boot_l != null:
				_boot_l.position = Vector2(-56.0, -238.0)
				_boot_l.scale = Vector2(0.86, 0.86)
				_boot_l.rotation = -0.98 + _boot_l.rotation * 0.20
			if _boot_r != null:
				_boot_r.position = Vector2(56.0, -238.0)
				_boot_r.scale = Vector2(0.86, 0.86)
				_boot_r.rotation = 0.98 + _boot_r.rotation * 0.20
		elif is_party:
			rig.position.y -= absf(sin(_sm_time * 9.0 * energy_scale)) * 22.0

	# 8. Opi-specific: Cozy flipper waddle sway!
	if _is_opi and _arm_l != null and _arm_r != null:
		var wad := sin(_sm_time * (8.5 if is_party else 3.0)) * (0.18 if is_party else 0.06)
		_arm_l.rotation += wad
		_arm_r.rotation += wad

	# 9. Nova-specific: Mischievous cat tail flick & playful head tilt!
	if _is_nova:
		if _tail != null:
			_tail.rotation += sin(_sm_time * (10.0 if is_party else 3.6)) * (0.24 if is_party else 0.10)
		if _idle_quirk_active > 0.0:
			var nq := sin((_idle_quirk_active / 0.75) * PI)
			head.rotation += nq * 0.12

func _setup_ezra_beacon_flare() -> void:
	if _beacon == null or DisplayServer.get_name() == "headless":
		return
	var holder := Node2D.new()
	holder.name = "BeaconFlare"
	holder.position = Vector2(0.0, -14.0)
	holder.z_index = -1
	holder.visible = false
	_beacon.add_child(holder)
	_beacon_flare = holder
	# Layered soft glowing crimson & warm-amber radial halos (tactile warm lantern glow behind red beacon glass!)
	var radii := [112.0, 82.0, 56.0]
	var cols := [
		Color(1.0, 0.26, 0.16, 0.20),
		Color(1.0, 0.42, 0.20, 0.34),
		Color(1.0, 0.78, 0.34, 0.52)
	]
	for hi in range(radii.size()):
		var halo := Polygon2D.new()
		var hpts := PackedVector2Array()
		for k in range(24):
			var a := float(k) * TAU / 24.0
			hpts.append(Vector2(cos(a) * radii[hi], sin(a) * radii[hi]))
		halo.polygon = hpts
		halo.color = cols[hi]
		holder.add_child(halo)
	# Soft tapered rotating rescue light cones (2 opposite warm searchlight beams)
	for r_i in range(2):
		var ray := Polygon2D.new()
		var ang := float(r_i) * PI
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		ray.polygon = PackedVector2Array([
			perp * 10.0,
			dir * 126.0 + perp * 44.0,
			dir * 138.0,
			dir * 126.0 - perp * 44.0,
			-perp * 10.0
		])
		ray.color = Color(1.0, 0.62, 0.24, 0.38)
		holder.add_child(ray)

func _setup_articulated_corgi() -> void:
	if _corgi == null or _corgi.texture == null or DisplayServer.get_name() == "headless":
		return
	var tex: Texture2D = _corgi.texture
	var sz := tex.get_size()
	if sz.x < 4.0 or sz.y < 4.0:
		return

	# Subdivided 12x12 quad ArrayMesh so ear wiggles, head tilts, & breathing deform smoothly with ZERO edge clipping!
	var nx := 12
	var ny := 12
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for iy in range(ny + 1):
		var v := float(iy) / float(ny)
		for ix in range(nx + 1):
			var u := float(ix) / float(nx)
			verts.append(Vector2((u - 0.5) * sz.x, (v - 0.5) * sz.y))
			uvs.append(Vector2(u, v))
	for iy in range(ny):
		for ix in range(nx):
			var i0 := iy * (nx + 1) + ix
			var i1 := i0 + 1
			var i2 := i0 + (nx + 1)
			var i3 := i2 + 1
			indices.append_array([i0, i1, i3, i0, i3, i2])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var amesh := ArrayMesh.new()
	amesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec2 sprite_size = vec2(238.0, 309.0);
uniform float head_tilt = 0.0;
uniform float head_bob = 0.0;
uniform float ear_l = 0.0;
uniform float ear_r = 0.0;
uniform float breath = 0.0;

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

void vertex() {
	vec2 uv = UV;
	vec2 p = VERTEX;

	// 1. Independent left ear wiggle around ear base (uv 0.30, 0.34)
	float w_el = smoothstep(0.42, 0.24, uv.x) * smoothstep(0.44, 0.22, uv.y);
	if (w_el > 0.001) {
		vec2 piv = (vec2(0.30, 0.34) - vec2(0.5)) * sprite_size;
		p = mix(p, piv + rot2(p - piv, ear_l), w_el);
	}

	// 2. Independent right ear wiggle around ear base (uv 0.70, 0.34)
	float w_er = smoothstep(0.58, 0.76, uv.x) * smoothstep(0.44, 0.22, uv.y);
	if (w_er > 0.001) {
		vec2 piv = (vec2(0.70, 0.34) - vec2(0.5)) * sprite_size;
		p = mix(p, piv + rot2(p - piv, ear_r), w_er);
	}

	// 3. Independent puppy head tilt & bob above the blue denim collar (uv.y < 0.58)
	float w_head = smoothstep(0.60, 0.45, uv.y);
	if (w_head > 0.001) {
		vec2 neck = (vec2(0.50, 0.56) - vec2(0.5)) * sprite_size;
		vec2 hp = neck + rot2(p - neck, head_tilt) + vec2(0.0, head_bob * sprite_size.y);
		p = mix(p, hp, w_head);
	}

	// 4. Soft rhythmic puppy chest breathing while seated paws stay planted!
	float w_chest = smoothstep(0.92, 0.72, uv.y) * smoothstep(0.46, 0.62, uv.y);
	p.x *= (1.0 + breath * w_chest);
	p.y -= breath * 0.45 * sprite_size.y * w_chest;

	VERTEX = p;
}
"""
	_corgi_mat = ShaderMaterial.new()
	_corgi_mat.shader = sh
	_corgi_mat.set_shader_parameter("sprite_size", sz)

	var mi := MeshInstance2D.new()
	mi.name = "ArticulatedCorgiMesh"
	mi.mesh = amesh
	mi.texture = tex
	mi.material = _corgi_mat
	mi.position = _corgi.offset
	mi.z_as_relative = false
	mi.z_index = _corgi.z_index
	_corgi.add_child(mi)
	# Hide flat Sprite2D quad cleanly while keeping _corgi transform for hops & shadow!
	_corgi.texture = null

func _draw() -> void:
	# Soft grounded tabletop contact shadow beneath boots/tentacles (shrinks gently during jumps/liftoff!)
	var lift := maxf(0.0, -rig.position.y) if rig != null else 0.0
	var s_fac := clampf(1.0 - lift / 280.0, 0.55, 1.0)
	var a_fac := clampf(0.36 - lift / 650.0, 0.14, 0.36)
	_draw_ellipse(Vector2(0.0, 8.0), 210.0 * s_fac, 36.0 * s_fac, Color(0.04, 0.05, 0.08, a_fac))
	if _corgi != null and _corgi.visible:
		var c_lift := maxf(0.0, _corgi_base_pos.y - _corgi.position.y)
		var cs := clampf(1.0 - c_lift / 180.0, 0.55, 1.0)
		_draw_ellipse(Vector2(_corgi.position.x, 12.0), 92.0 * cs, 22.0 * cs, Color(0.04, 0.05, 0.08, 0.34 * cs))

func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := float(i) * TAU / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
