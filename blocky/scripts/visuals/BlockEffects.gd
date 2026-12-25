class_name BlockEffects
extends RefCounted

## Dynamic Per-Block Visual Effects Engine for Blocky Blaster.
## Strict Visual Consistency Guarantees:
##  1. Persistent states (Fire "burn", Frozen "armor", Special stickers) live ON the block/layer data
##     so they automatically follow blocks through Rotate 90°, Drop Gravity, Solar Wind, and Layer switches.
##  2. Each destroyed block executes AT MOST ONE definitive destruction animation (never double-broken).
##  3. Surviving armored/frozen blocks NEVER spawn wooden shatter fragments - only their ice shell shatters.
##  4. Chained reactions (e.g. Row -> Bomb -> Lightning -> Rocket -> UFO) sequence cleanly step-by-step
##     while intact wooden block proxies hold each chained block visibly in place until its exact wave hits.

var pop_cells: Dictionary = {}        # cell_idx -> remaining 3D bounce (0..1)
var pending_blocks: Array = []        # Intact visual proxies holding chained blocks until their wave hits
var pending_shakes: Array = []        # [{delay, mag, dur}] timed shakes matching chain steps

var chunks: Array = []                # Tumbling wood chunks / sliced halves / ice shards / embers / caps / smoke
var beams: Array = []                 # Lightning bolts, lasers, energy arcs, slide trails
var rockets: Array = []               # Flying die-cut cardboard rockets across rows
var ufos: Array = []                  # Swooping Toy UFO tractor beams abducting columns
var vortices: Array = []              # Swirling torn-paper black hole craters
var suction_blocks: Array = []        # Blocks spiraling into black holes or levitating up UFO beams
var flashes: Array = []               # Shockwave rings, explosion starbursts, cracks, splatters, welds, dials
var stamps: Array = []                # Floating hand-painted craft stamps ("BOOM!", "ZAP!", etc.)

var shake_timer: float = 0.0
var shake_mag: float = 0.0
var _rng_seed: int = 1337

func clear_all() -> void:
	clear_transient()

func clear_transient() -> void:
	pop_cells.clear()
	pending_blocks.clear()
	pending_shakes.clear()
	chunks.clear()
	beams.clear()
	rockets.clear()
	ufos.clear()
	vortices.clear()
	suction_blocks.clear()
	flashes.clear()
	stamps.clear()
	shake_timer = 0.0
	shake_mag = 0.0

func is_active() -> bool:
	return not chunks.is_empty() or not beams.is_empty() or not rockets.is_empty() \
		or not ufos.is_empty() or not vortices.is_empty() or not suction_blocks.is_empty() \
		or not flashes.is_empty() or not stamps.is_empty() or not pop_cells.is_empty() \
		or not pending_blocks.is_empty() or not pending_shakes.is_empty() or shake_timer > 0.0

## Smoothly fast-forwards outstanding chain animations when the player begins dragging their next piece.
## Keeps gameplay snappy and responsive while preserving readable causal order.
func accelerate_pending(factor: float = 4.5, max_delay: float = 0.14) -> void:
	var f := maxf(1.5, factor)
	for pb in pending_blocks:
		pb["life"] = minf(float(pb["life"]) / f, max_delay)
	for ps in pending_shakes:
		ps["delay"] = minf(float(ps["delay"]) / f, max_delay)
	for arr in [chunks, beams, flashes, stamps, ufos, vortices]:
		for item in (arr as Array):
			var dly := float(item.get("delay", 0.0))
			if dly > 0.0:
				item["delay"] = minf(dly / f, max_delay)
			elif float(item.get("life", 0.0)) > 0.24:
				item["life"] = maxf(0.18, float(item["life"]) / 1.8)
	for rk in rockets:
		var dly := float(rk.get("delay", 0.0))
		if dly > 0.0:
			rk["delay"] = minf(dly / f, max_delay)
		rk["dur"] = minf(float(rk["dur"]), 0.24)
	for sb in suction_blocks:
		var dly := float(sb.get("delay", 0.0))
		if dly > 0.0:
			sb["delay"] = minf(dly / f, max_delay)
		sb["dur"] = minf(float(sb["dur"]), 0.24)

## Immediately clears all prior pending block proxies and snaps any leftover delayed chain waves
## right before a new placement/manipulation executes so new blocks NEVER sit under old block visuals.
func finish_before_next_move() -> void:
	pending_blocks.clear()
	pending_shakes.clear()
	for arr in [chunks, beams, flashes, stamps, ufos, vortices]:
		for item in (arr as Array):
			if float(item.get("delay", 0.0)) > 0.0:
				item["delay"] = 0.0
			item["life"] = minf(float(item.get("life", 0.0)), 0.22)
	for rk in rockets:
		rk["delay"] = 0.0
		rk["dur"] = minf(float(rk["dur"]), 0.20)
	for sb in suction_blocks:
		sb["delay"] = 0.0
		sb["dur"] = minf(float(sb["dur"]), 0.20)

func _randf() -> float:
	_rng_seed = (_rng_seed * 1664525 + 1013904223) & 0xFFFFFFFF
	return float((_rng_seed >> 8) & 0xFFFF) / 65535.0

func _rand_range(lo: float, hi: float) -> float:
	return lo + (hi - lo) * _randf()

func schedule_shake(mag: float, dur: float, delay: float, reduced_motion: bool) -> void:
	if reduced_motion:
		return
	if delay <= 0.001:
		shake_mag = maxf(shake_mag, mag)
		shake_timer = maxf(shake_timer, dur)
	else:
		pending_shakes.append({"delay": delay, "mag": mag, "dur": dur})

func get_shake_offset(anim_time: float) -> Vector2:
	if shake_timer <= 0.0 or shake_mag <= 0.05:
		return Vector2.ZERO
	var damp := clampf(shake_timer / 0.28, 0.0, 1.0)
	return Vector2(
		sin(anim_time * 58.0) * shake_mag * damp,
		cos(anim_time * 47.0 + 1.1) * shake_mag * damp * 0.85
	)

func update(dt: float, _g: Dictionary) -> void:
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - dt)
		if shake_timer <= 0.0:
			shake_mag = 0.0

	if not pending_shakes.is_empty():
		var alive_sh: Array = []
		for ps in pending_shakes:
			ps["delay"] = float(ps["delay"]) - dt
			if float(ps["delay"]) <= 0.0:
				shake_mag = maxf(shake_mag, float(ps["mag"]))
				shake_timer = maxf(shake_timer, float(ps["dur"]))
			else:
				alive_sh.append(ps)
		pending_shakes = alive_sh

	if not pending_blocks.is_empty():
		var alive_pb: Array = []
		for pb in pending_blocks:
			pb["life"] = float(pb["life"]) - dt
			if float(pb["life"]) > 0.0:
				alive_pb.append(pb)
		pending_blocks = alive_pb

	if not pop_cells.is_empty():
		var dead_p: Array = []
		for k in pop_cells.keys():
			var rem := float(pop_cells[k]) - dt * 3.0
			if rem <= 0.0:
				dead_p.append(k)
			else:
				pop_cells[k] = rem
		for dk in dead_p:
			pop_cells.erase(dk)

	if not chunks.is_empty():
		var alive: Array = []
		for p in chunks:
			var dly := float(p.get("delay", 0.0))
			if dly > 0.0:
				p["delay"] = dly - dt
				alive.append(p)
				continue
			p["life"] = float(p["life"]) - dt
			if float(p["life"]) > 0.0:
				var vel: Vector2 = p["vel"]
				vel.y += float(p.get("grav", 420.0)) * dt
				vel *= pow(float(p.get("drag", 0.96)), dt * 60.0)
				p["vel"] = vel
				p["pos"] = (p["pos"] as Vector2) + vel * dt
				p["rot"] = float(p.get("rot", 0.0)) + float(p.get("vrot", 0.0)) * dt
				alive.append(p)
		chunks = alive

	if not beams.is_empty():
		var alive_b: Array = []
		for bm in beams:
			var dly := float(bm.get("delay", 0.0))
			if dly > 0.0:
				bm["delay"] = dly - dt
				alive_b.append(bm)
				continue
			bm["life"] = float(bm["life"]) - dt
			if float(bm["life"]) > 0.0:
				alive_b.append(bm)
		beams = alive_b

	if not rockets.is_empty():
		var alive_r: Array = []
		for rk in rockets:
			var dly := float(rk.get("delay", 0.0))
			if dly > 0.0:
				rk["delay"] = dly - dt
				alive_r.append(rk)
				continue
			rk["t"] = float(rk["t"]) + dt / maxf(0.05, float(rk["dur"]))
			var t := float(rk["t"])
			if t < 1.0:
				var cur_p: Vector2 = (rk["from"] as Vector2).lerp(rk["to"] as Vector2, t)
				rk["cur"] = cur_p
				var tail := cur_p - (rk["dir"] as Vector2) * 26.0
				chunks.append({
					"kind": "smoke", "pos": tail + Vector2(_rand_range(-4, 4), _rand_range(-5, 5)),
					"vel": -(rk["dir"] as Vector2) * _rand_range(28, 70) + Vector2(0, _rand_range(-24, 10)),
					"grav": -35.0, "drag": 0.94, "size": _rand_range(5.5, 10.5),
					"col": Color(0.96, 0.92, 0.84, 0.78), "life": 0.34, "max_life": 0.34
				})
				chunks.append({
					"kind": "ember", "pos": tail,
					"vel": -(rk["dir"] as Vector2) * _rand_range(70, 140) + Vector2(_rand_range(-20, 20), _rand_range(-25, 25)),
					"grav": -10.0, "drag": 0.94, "size": _rand_range(2.8, 5.2),
					"col": Color("#ffca4a") if _randf() > 0.4 else Color("#ef5b3a"), "life": 0.28, "max_life": 0.28
				})
				alive_r.append(rk)
		rockets = alive_r

	if not ufos.is_empty():
		var alive_u: Array = []
		for uf in ufos:
			var dly := float(uf.get("delay", 0.0))
			if dly > 0.0:
				uf["delay"] = dly - dt
				alive_u.append(uf)
				continue
			uf["life"] = float(uf["life"]) - dt
			if float(uf["life"]) > 0.0:
				alive_u.append(uf)
		ufos = alive_u

	if not vortices.is_empty():
		var alive_v: Array = []
		for vt in vortices:
			var dly := float(vt.get("delay", 0.0))
			if dly > 0.0:
				vt["delay"] = dly - dt
				alive_v.append(vt)
				continue
			vt["life"] = float(vt["life"]) - dt
			if float(vt["life"]) > 0.0:
				alive_v.append(vt)
		vortices = alive_v

	if not suction_blocks.is_empty():
		var alive_s: Array = []
		for sb in suction_blocks:
			var dly := float(sb.get("delay", 0.0))
			if dly > 0.0:
				sb["delay"] = dly - dt
				alive_s.append(sb)
				continue
			sb["t"] = float(sb["t"]) + dt / maxf(0.05, float(sb["dur"]))
			if float(sb["t"]) < 1.0:
				alive_s.append(sb)
		suction_blocks = alive_s

	if not flashes.is_empty():
		var alive_f: Array = []
		for fl in flashes:
			var dly := float(fl.get("delay", 0.0))
			if dly > 0.0:
				fl["delay"] = dly - dt
				alive_f.append(fl)
				continue
			fl["life"] = float(fl["life"]) - dt
			if float(fl["life"]) > 0.0:
				alive_f.append(fl)
		flashes = alive_f

	if not stamps.is_empty():
		var alive_st: Array = []
		for st in stamps:
			var dly := float(st.get("delay", 0.0))
			if dly > 0.0:
				st["delay"] = dly - dt
				alive_st.append(st)
				continue
			st["life"] = float(st["life"]) - dt
			if float(st["life"]) > 0.0:
				st["pos"] = (st["pos"] as Vector2) + Vector2(0.0, -34.0 * dt)
				alive_st.append(st)
		stamps = alive_st

## Enforces strict single-destruction invariant AND surviving-armored-block invariant!
func _can_destroy_visually(idx: int, b: Array, destroyed_set: Dictionary) -> bool:
	if idx < 0 or idx >= b.size():
		return false
	if b[idx] != null:
		# Surviving block (e.g. armored/frozen block that only cracked its ice!) MUST NOT break wood!
		return false
	if destroyed_set.has(idx):
		# Already claimed by its ONE definitive destruction animation this move!
		return false
	destroyed_set[idx] = true
	return true

func _hold_pending_block(r: Rect2, col_idx: int, sp_id: int, delay: float) -> void:
	if delay <= 0.02:
		return
	pending_blocks.append({"rect": r, "col_idx": posmod(col_idx, 4), "special": sp_id, "life": delay})

## Consumes structured g["fx_events"] emitted by GameEngine & CardEffects.
## Sequences chain reactions deliberately via `step * step_sec` and enforces 1 destruction per block!
func consume_engine_events(g: Dictionary, geo: BoardGeo, cell_rect_fn: Callable, reduced_motion: bool) -> void:
	var evs: Array = g.get("fx_events", [])
	if evs.is_empty():
		return
	var b: Array = g.get("b", [])
	var max_chunk_mul := 0.5 if reduced_motion else 1.0
	var step_sec := 0.18 if reduced_motion else 0.38
	var destroyed_this_move := {}

	for ev in evs:
		var kind := String(ev.get("kind", ""))
		var step := int(ev.get("step", 0))
		var base_dly := float(step) * step_sec
		var specs_d: Dictionary = ev.get("specials", {})

		match kind:
			"bomb":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var is_gold := bool(ev.get("gold", false))
				var oc := _cell_center(origin, geo, cell_rect_fn)
				var cell_sz := _cell_size(origin, geo, cell_rect_fn)
				schedule_shake(7.5, 0.28, base_dly, reduced_motion)
				flashes.append({"kind": "boom_star", "pos": oc, "radius": cell_sz * 1.95, "col": Color("#ffd954") if is_gold else Color("#f26d48"), "life": 0.44, "max_life": 0.44, "delay": base_dly})
				flashes.append({"kind": "ring", "pos": oc, "r0": cell_sz * 0.3, "r1": cell_sz * 2.15, "col": Color("#ffe57a") if is_gold else Color("#ff8a52"), "w": 5.0, "life": 0.36, "max_life": 0.36, "delay": base_dly})
				_spawn_stamp(oc + Vector2(0, -10), "TREASURE!" if is_gold else "BOOM!", Color("#ffe56b") if is_gold else Color("#ff6f4c"), base_dly)
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly)
						_spawn_wood_shatter(r, col_i, oc, max_chunk_mul, base_dly, true)
						flashes.append({"kind": "scorch", "rect": r, "life": 0.55, "max_life": 0.55, "delay": base_dly})

			"echo_blast":
				var origin := int(ev.get("origin", -1))
				var target := int(ev.get("target", origin))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var is_gold := bool(ev.get("gold", false))
				var p0 := _cell_center(origin, geo, cell_rect_fn)
				var p1 := _cell_center(target, geo, cell_rect_fn)
				var csz := _cell_size(target, geo, cell_rect_fn)
				beams.append({"kind": "arc", "from": p0, "to": p1, "col": Color("#f5d252") if is_gold else Color("#b67ef2"), "w": 4.5, "life": 0.42, "max_life": 0.42, "delay": base_dly})
				var impact_dly := base_dly + 0.10
				schedule_shake(5.5, 0.22, impact_dly, reduced_motion)
				flashes.append({"kind": "boom_star", "pos": p1, "radius": csz * 1.65, "col": Color("#f5d252") if is_gold else Color("#b67ef2"), "life": 0.40, "max_life": 0.40, "delay": impact_dly})
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var col_i := int(cols[idx])
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), impact_dly)
						_spawn_wood_shatter(r, col_i, p1, max_chunk_mul, impact_dly, true)

			"fire":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var oc := _cell_center(origin, geo, cell_rect_fn)
				var csz := _cell_size(origin, geo, cell_rect_fn)
				schedule_shake(4.5, 0.20, base_dly, reduced_motion)
				flashes.append({"kind": "ring", "pos": oc, "r0": csz * 0.25, "r1": csz * 2.0, "col": Color("#ff6b2c"), "w": 5.5, "life": 0.42, "max_life": 0.42, "delay": base_dly})
				_spawn_stamp(oc + Vector2(0, -12), "ON FIRE!", Color("#ff943b"), base_dly)
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					if idx >= 0 and idx < b.size() and b[idx] != null:
						pop_cells[idx] = 1.0
					flashes.append({"kind": "fire_burst", "rect": r, "life": 0.60, "max_life": 0.60, "delay": base_dly})
					for _k in range(int(round(5.0 * max_chunk_mul))):
						chunks.append({
							"kind": "ember", "delay": base_dly,
							"pos": r.get_center() + Vector2(_rand_range(-r.size.x * 0.35, r.size.x * 0.35), _rand_range(-r.size.y * 0.25, r.size.y * 0.25)),
							"vel": Vector2(_rand_range(-48, 48), _rand_range(-135, -55)),
							"grav": -22.0, "drag": 0.96, "size": _rand_range(2.6, 5.2),
							"col": Color("#ffe066") if _randf() > 0.45 else Color("#f04e2a"),
							"life": _rand_range(0.45, 0.80), "max_life": 0.80
						})

			"fire_clear":
				var idx := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
				flashes.append({"kind": "fire_burst", "rect": r, "life": 0.45, "max_life": 0.45, "delay": base_dly})
				for _k in range(int(round(5.0 * max_chunk_mul))):
					chunks.append({
						"kind": "ember", "delay": base_dly,
						"pos": r.get_center(),
						"vel": Vector2(_rand_range(-55, 55), _rand_range(-140, -60)),
						"grav": -20.0, "drag": 0.96, "size": _rand_range(2.8, 5.0),
						"col": Color("#ffe066") if _randf() > 0.4 else Color("#f04e2a"),
						"life": 0.62, "max_life": 0.62
					})

			"extinguish":
				var idx := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
				for _k in range(int(round(4.0 * max_chunk_mul))):
					chunks.append({
						"kind": "smoke", "delay": base_dly,
						"pos": r.get_center() + Vector2(_rand_range(-8, 8), -6.0),
						"vel": Vector2(_rand_range(-20, 20), _rand_range(-55, -24)),
						"grav": -18.0, "drag": 0.94, "size": _rand_range(4.5, 8.0),
						"col": Color(0.84, 0.82, 0.78, 0.64), "life": 0.45, "max_life": 0.45
					})

			"ice_chain":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var oc := _cell_center(origin, geo, cell_rect_fn)
				schedule_shake(4.0, 0.18, base_dly, reduced_motion)
				_spawn_stamp(oc + Vector2(0, -10), "FROST CHAIN!", Color("#9fe8ff"), base_dly)
				var step_i := 0
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var dly := base_dly + minf(0.28, float(step_i) * 0.04)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), dly)
						flashes.append({"kind": "ice_flash", "rect": r, "life": 0.34, "max_life": 0.34, "delay": dly})
						_spawn_ice_shards(r, max_chunk_mul, dly)
						_spawn_wood_shatter(r, col_i, r.get_center(), 0.55 * max_chunk_mul, dly + 0.04, false)
						step_i += 1

			"ice_crack":
				# ONLY ice shards shatter off surviving armored block - NEVER wooden chunks!
				var cell_i := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(cell_i, geo, cell_rect_fn)
				pop_cells[cell_i] = 1.0
				flashes.append({"kind": "ice_flash", "rect": r, "life": 0.38, "max_life": 0.38, "delay": base_dly})
				_spawn_ice_shards(r, 1.25 * max_chunk_mul, base_dly)
				_spawn_stamp(r.get_center() + Vector2(0, -12), "CRACK!", Color("#b4f0ff"), base_dly)

			"lightning":
				var col_x := int(ev.get("col", 0))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var p_top := _cell_rect(col_x, geo, cell_rect_fn).get_center() + Vector2(0, -24)
				var p_bot := _cell_rect(col_x + geo.size * (geo.size - 1), geo, cell_rect_fn).get_center() + Vector2(0, 20)
				schedule_shake(6.5, 0.24, base_dly, reduced_motion)
				beams.append({"kind": "bolt", "from": p_top, "to": p_bot, "seed": _rng_seed, "life": 0.42, "max_life": 0.42, "delay": base_dly})
				_spawn_stamp((p_top + p_bot) * 0.5, "ZAP!", Color("#8aeaff"), base_dly)
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly + 0.04)
						flashes.append({"kind": "zap_cell", "rect": r, "life": 0.38, "max_life": 0.38, "delay": base_dly})
						_spawn_wood_shatter(r, col_i, r.get_center(), 0.7 * max_chunk_mul, base_dly + 0.05, false)
						for _k in range(int(round(4.0 * max_chunk_mul))):
							var ang := _rand_range(0.0, TAU)
							chunks.append({
								"kind": "spark", "pos": r.get_center(), "delay": base_dly + 0.04,
								"vel": Vector2(cos(ang), sin(ang)) * _rand_range(90, 210),
								"grav": 60.0, "drag": 0.90, "size": _rand_range(3.0, 5.5),
								"col": Color("#b4f6ff") if _randf() > 0.3 else Color("#fff49c"),
								"life": 0.34, "max_life": 0.34
							})

			"rocket":
				var ry := int(ev.get("row", 0))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var r_left: Rect2 = _cell_rect(ry * geo.size, geo, cell_rect_fn)
				var r_right: Rect2 = _cell_rect(ry * geo.size + (geo.size - 1), geo, cell_rect_fn)
				var from_p := Vector2(r_left.position.x - 36.0, r_left.get_center().y)
				var to_p := Vector2(r_right.end.x + 42.0, r_right.get_center().y)
				var dur := 0.42 if reduced_motion else 0.78
				schedule_shake(7.5, 0.36, base_dly, reduced_motion)
				rockets.append({"from": from_p, "to": to_p, "cur": from_p, "dir": (to_p - from_p).normalized(), "t": 0.0, "dur": dur, "delay": base_dly})
				beams.append({"kind": "rocket_trail", "from": from_p, "to": to_p, "life": dur + 0.24, "max_life": dur + 0.24, "delay": base_dly})
				_spawn_stamp((from_p + to_p) * 0.5 + Vector2(0, -18), "BLAST OFF!", Color("#ffcf56"), base_dly)
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var gx := geo.gx(idx)
						var dly := base_dly + clampf((float(gx) / maxf(1.0, float(geo.size - 1))) * dur * 0.80, 0.0, dur)
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), dly)
						flashes.append({"kind": "fire_burst", "rect": r, "life": 0.48, "max_life": 0.48, "delay": dly})
						_spawn_wood_shatter(r, col_i, r.get_center() + Vector2(-14, 0), max_chunk_mul, dly, true)

			"ufo_beam":
				var col_x := int(ev.get("col", 0))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var top_r: Rect2 = _cell_rect(col_x, geo, cell_rect_fn)
				var bot_r: Rect2 = _cell_rect(col_x + geo.size * (geo.size - 1), geo, cell_rect_fn)
				var ufo_pos := Vector2(top_r.get_center().x, top_r.position.y - 26.0)
				var dur := 0.62 if reduced_motion else 1.05
				schedule_shake(4.5, 0.28, base_dly, reduced_motion)
				ufos.append({"pos": ufo_pos, "bot_y": bot_r.end.y + 8.0, "w": top_r.size.x * 1.48, "life": dur, "max_life": dur, "delay": base_dly})
				_spawn_stamp(ufo_pos + Vector2(0, -22), "BEAMED UP!", Color("#8ff7e6"), base_dly)
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly)
						suction_blocks.append({
							"mode": "ufo", "from": r.get_center(), "to": ufo_pos + Vector2(0, 12),
							"size": r.size.x, "col_idx": col_i, "delay": base_dly,
							"t": 0.0, "dur": dur * 0.86, "phase": _rand_range(0.0, TAU)
						})

			"black_hole":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var oc := _cell_center(origin, geo, cell_rect_fn)
				var csz := _cell_size(origin, geo, cell_rect_fn)
				var dur := 0.50 if reduced_motion else 0.72
				schedule_shake(7.5, 0.34, base_dly, reduced_motion)
				vortices.append({"pos": oc, "radius": csz * 2.25, "life": dur, "max_life": dur, "delay": base_dly})
				_spawn_stamp(oc + Vector2(0, -14), "BLACK HOLE!", Color("#d4a4ff"), base_dly)
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly)
						suction_blocks.append({
							"mode": "vortex", "from": r.get_center(), "to": oc,
							"size": r.size.x, "col_idx": col_i, "delay": base_dly,
							"t": 0.0, "dur": dur * 0.88, "phase": _rand_range(0.0, TAU)
						})

			"laser":
				var origin := int(ev.get("origin", -1))
				var style := String(ev.get("style", "row"))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var oc := _cell_center(origin, geo, cell_rect_fn)
				schedule_shake(5.0, 0.20, base_dly, reduced_motion)
				var beam_col := Color("#ff5266") if style == "row" else (Color("#70e8ff") if style == "diag1" else (Color("#d780ff") if style == "diag2" else Color("#ffe26a")))
				var cut_angle := 0.0 if style == "row" else (PI * 0.25 if style == "diag1" else (-PI * 0.25 if style == "diag2" else PI * 0.25))
				if style == "row":
					for ci in cells:
						var tc := _cell_center(int(ci), geo, cell_rect_fn)
						beams.append({"kind": "laser", "from": Vector2(oc.x - 160.0, tc.y), "to": tc, "col": beam_col, "w": 6.0, "life": 0.36, "max_life": 0.36, "delay": base_dly})
				elif style == "diag1" or style == "diag2" or style == "star8":
					var dirs := [Vector2(1, 1).normalized()] if style == "diag1" else ([Vector2(1, -1).normalized()] if style == "diag2" else [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1).normalized(), Vector2(1, -1).normalized()])
					for d_v in dirs:
						beams.append({"kind": "laser", "from": oc - d_v * 205.0, "to": oc + d_v * 205.0, "col": beam_col, "w": 6.5, "life": 0.40, "max_life": 0.40, "delay": base_dly})
				_spawn_stamp(oc + Vector2(0, -12), "SLICE!" if style != "star8" else "STAR BLAST!", beam_col, base_dly)
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly)
						_spawn_laser_slice(r, col_i, cut_angle, beam_col, base_dly)

			"paint":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var new_c := posmod(int(ev.get("color", 0)), 4)
				var pcol: Color = CraftTextures.WOOD_BASE[new_c]
				var oc := _cell_center(origin, geo, cell_rect_fn) if origin >= 0 else Vector2.ZERO
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					pop_cells[idx] = 1.0
					flashes.append({"kind": "paint_splat", "pos": r.get_center(), "radius": r.size.x * 0.62, "col": pcol, "life": 0.48, "max_life": 0.48, "delay": base_dly})
					if origin >= 0 and origin != idx:
						beams.append({"kind": "arc", "from": oc, "to": r.get_center(), "col": pcol, "w": 3.5, "life": 0.34, "max_life": 0.34, "delay": base_dly})
					for _k in range(int(round(5.0 * max_chunk_mul))):
						var ang := _rand_range(0.0, TAU)
						chunks.append({
							"kind": "drop", "pos": r.get_center(), "delay": base_dly,
							"vel": Vector2(cos(ang), sin(ang)) * _rand_range(55, 130) + Vector2(0, -25),
							"grav": 260.0, "drag": 0.94, "size": _rand_range(3.0, 5.5),
							"col": pcol.lightened(0.18), "life": 0.38, "max_life": 0.38
						})

			"fuse":
				var idx := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
				pop_cells[idx] = 1.0
				flashes.append({"kind": "weld", "rect": r, "join_h": int(ev.get("join_h", 1)), "life": 0.46, "max_life": 0.46, "delay": base_dly})
				_spawn_stamp(r.get_center() + Vector2(0, -14), "FUSED!", Color("#ffe878"), base_dly)
				for _k in range(int(round(8.0 * max_chunk_mul))):
					var ang := _rand_range(0.0, TAU)
					chunks.append({
						"kind": "star", "pos": r.get_center(), "delay": base_dly,
						"vel": Vector2(cos(ang), sin(ang)) * _rand_range(55, 135) + Vector2(0, -30),
						"grav": 180.0, "drag": 0.94, "size": _rand_range(4.0, 7.0),
						"col": Color("#ffe56b"), "rot": _rand_range(0, TAU), "vrot": _rand_range(-8, 8),
						"life": 0.46, "max_life": 0.46
					})

			"line":
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var style := String(ev.get("style", "norm"))
				var cols: Dictionary = ev.get("colors", {})
				schedule_shake(5.5 if style != "norm" else 3.2, 0.22, base_dly, reduced_motion)
				var step_l := 0
				for ci in cells:
					var idx := int(ci)
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
						var dly := base_dly + minf(0.22, float(step_l) * 0.025)
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), dly)
						var flash_c: Color = Color("#ffe66b") if style == "pure" else (CraftTextures.WOOD_BASE[step_l % 4] if style == "quad" else Color("#fff7dc"))
						flashes.append({"kind": "cell_pop", "rect": r, "col": flash_c, "life": 0.30, "max_life": 0.30, "delay": dly})
						_spawn_wood_shatter(r, col_i, r.get_center(), (0.85 if style != "norm" else 0.65) * max_chunk_mul, dly, false)
						if style == "pure" or style == "quad":
							chunks.append({
								"kind": "star", "pos": r.get_center(), "delay": dly,
								"vel": Vector2(_rand_range(-65, 65), _rand_range(-145, -70)),
								"grav": 260.0, "drag": 0.96, "size": _rand_range(5.5, 8.5),
								"col": flash_c, "rot": _rand_range(0, TAU), "vrot": _rand_range(-9, 9),
								"life": 0.62, "max_life": 0.62
							})
					step_l += 1

			"chain_arcs":
				var origin := int(ev.get("origin", -1))
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var cols: Dictionary = ev.get("colors", {})
				var style := String(ev.get("style", "gold"))
				var oc := _cell_center(origin, geo, cell_rect_fn)
				var arc_col := Color("#74e5ff") if style == "time" else (Color("#ffcf5e") if style == "gold" else Color("#ff8a5c"))
				schedule_shake(4.5, 0.22, base_dly, reduced_motion)
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					if idx != origin:
						beams.append({"kind": "arc", "from": oc, "to": r.get_center(), "col": arc_col, "w": 4.0, "life": 0.42, "max_life": 0.42, "delay": base_dly})
					if cols.has(idx) and _can_destroy_visually(idx, b, destroyed_this_move):
						var col_i := int(cols[idx])
						_hold_pending_block(r, col_i, int(specs_d.get(idx, -1)), base_dly + 0.08)
						flashes.append({"kind": "ring", "pos": r.get_center(), "r0": 4.0, "r1": r.size.x * 0.85, "col": arc_col, "w": 3.5, "life": 0.36, "max_life": 0.36, "delay": base_dly + 0.06})
						_spawn_wood_shatter(r, col_i, oc, 0.7 * max_chunk_mul, base_dly + 0.08, false)

			"sparkle":
				var cell_i := int(ev.get("cell", -1))
				var sp := int(ev.get("special", 2))
				var boosted := bool(ev.get("boosted", false))
				var tag := String(ev.get("tag", ""))
				var r: Rect2 = _cell_rect(cell_i, geo, cell_rect_fn)
				var center := r.get_center()
				var scol := Color("#ffe566")
				match sp:
					1:
						scol = Color("#dce8ff")
						flashes.append({"kind": "ring", "pos": center, "r0": 6.0, "r1": r.size.x * 1.55, "col": scol, "w": 4.2, "life": 0.52, "max_life": 0.52, "delay": base_dly})
						var star_targets: PackedInt32Array = ev.get("targets", PackedInt32Array())
						for st_i in star_targets:
							var tc := _cell_center(int(st_i), geo, cell_rect_fn)
							beams.append({"kind": "arc", "from": center, "to": tc, "col": Color("#e8f0ff"), "w": 3.8, "life": 0.52, "max_life": 0.52, "delay": base_dly})
							flashes.append({"kind": "ring", "pos": tc, "r0": 4.0, "r1": r.size.x * 0.95, "col": Color("#ffe566"), "w": 3.4, "life": 0.45, "max_life": 0.45, "delay": base_dly + 0.08})
					5:
						scol = Color("#ffd854")
						flashes.append({"kind": "ring", "pos": center, "r0": 5.0, "r1": r.size.x * 1.35, "col": scol, "w": 4.0, "life": 0.48, "max_life": 0.48, "delay": base_dly})
						chunks.append({
							"kind": "cap", "pos": center, "delay": base_dly, "vel": Vector2(_rand_range(-28, 28), -155.0),
							"grav": 360.0, "drag": 0.98, "size": r.size.x * 0.42,
							"col": Color("#ffd854"), "rot": 0.0, "vrot": 11.0, "life": 0.72, "max_life": 0.72
						})
					11:
						scol = Color("#9ee5ff")
						for side in [-1.0, 1.0]:
							chunks.append({
								"kind": "ghost_cube", "pos": center, "delay": base_dly,
								"vel": Vector2(side * 125.0, -55.0),
								"grav": 120.0, "drag": 0.93, "size": r.size.x * 0.72,
								"col": CraftTextures.WOOD_LIGHT[posmod(int(ev.get("color", 0)), 4)],
								"rot": 0.0, "vrot": side * 2.5, "life": 0.58, "max_life": 0.58
							})
						if tag.is_empty():
							tag = "CLONE!"
					13:
						scol = Color("#8ef09c")
						for jr in range(3):
							flashes.append({"kind": "jelly_ring", "pos": center, "r0": r.size.x * 0.25, "r1": r.size.x * (0.95 + float(jr) * 0.35), "col": scol, "life": 0.52, "max_life": 0.52, "delay": base_dly + float(jr) * 0.07})
					16:
						scol = Color("#ffaa4c")
						for mk in range(3):
							var m_from := center + Vector2(-72.0 - float(mk) * 16.0, -86.0 - float(mk) * 14.0)
							beams.append({"kind": "arc", "from": m_from, "to": center + Vector2(_rand_range(-8, 8), _rand_range(-8, 8)), "col": Color("#ff983d"), "w": 4.2, "life": 0.42, "max_life": 0.42, "delay": base_dly})
						flashes.append({"kind": "boom_star", "pos": center, "radius": r.size.x * 1.15, "col": scol, "life": 0.42, "max_life": 0.42, "delay": base_dly})
					18:
						scol = Color("#d998ff")
						flashes.append({"kind": "spiral", "pos": center, "radius": r.size.x * 1.05, "col": scol, "life": 0.56, "max_life": 0.56, "delay": base_dly})
					24:
						scol = Color("#ff8a64")
						schedule_shake(5.0, 0.22, base_dly, reduced_motion)
						flashes.append({"kind": "boom_star", "pos": center, "radius": r.size.x * 1.75, "col": scol, "life": 0.52, "max_life": 0.52, "delay": base_dly})
						flashes.append({"kind": "ring", "pos": center, "r0": 8.0, "r1": r.size.x * 2.1, "col": Color("#ffe566"), "w": 5.0, "life": 0.48, "max_life": 0.48, "delay": base_dly})
					26, 30, 31:
						scol = Color("#74e5ff")
						flashes.append({"kind": "clock_dial", "pos": center, "radius": r.size.x * 0.68, "col": scol, "life": 0.64, "max_life": 0.64, "delay": base_dly})
					_:
						if sp == 6:
							scol = Color("#8eeeff")
						elif sp == 4:
							scol = Color("#e5a4ff")
						flashes.append({"kind": "ring", "pos": center, "r0": 6.0, "r1": r.size.x * (1.85 if boosted else 1.25), "col": scol, "w": 4.2, "life": 0.46, "max_life": 0.46, "delay": base_dly})
				var n_sp := int(round((14.0 if boosted else 6.0) * max_chunk_mul))
				for _k in range(n_sp):
					var ang := _rand_range(0.0, TAU)
					chunks.append({
						"kind": "star", "pos": center, "delay": base_dly,
						"vel": Vector2(cos(ang), sin(ang)) * _rand_range(65, 185 if boosted else 125) + Vector2(0, -45),
						"grav": 240.0, "drag": 0.95, "size": _rand_range(4.5, 8.0),
						"col": CraftTextures.WOOD_BASE[_k % 4] if (sp == 4 or sp == 18) else scol,
						"rot": _rand_range(0, TAU), "vrot": _rand_range(-10, 10),
						"life": 0.58, "max_life": 0.58
					})
				if not tag.is_empty():
					_spawn_stamp(center + Vector2(0, -14), tag, scol, base_dly)

			"eclipse_lift":
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				var origin := int(ev.get("origin", -1))
				var oc := _cell_center(origin, geo, cell_rect_fn)
				schedule_shake(5.0, 0.24, base_dly, reduced_motion)
				flashes.append({"kind": "ring", "pos": oc, "r0": 10.0, "r1": 240.0, "col": Color("#ffe566"), "w": 5.5, "life": 0.55, "max_life": 0.55, "delay": base_dly})
				_spawn_stamp(oc + Vector2(0, -14), "ECLIPSE LIFTED!", Color("#ffe566"), base_dly)
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					pop_cells[idx] = 1.0
					flashes.append({"kind": "cell_pop", "rect": r, "col": Color("#fff3a8"), "life": 0.44, "max_life": 0.44, "delay": base_dly})

			"deflect":
				var idx := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
				var center := r.get_center()
				schedule_shake(5.5, 0.24, base_dly, reduced_motion)
				flashes.append({"kind": "boom_star", "pos": center, "radius": r.size.x * 1.55, "col": Color("#ffe566"), "life": 0.48, "max_life": 0.48, "delay": base_dly})
				_spawn_stamp(center + Vector2(0, -14), "DEFLECTED!", Color("#ffe566"), base_dly)
				for _k in range(int(round(10.0 * max_chunk_mul))):
					var ang := _rand_range(0.0, TAU)
					chunks.append({
						"kind": "star", "pos": center, "delay": base_dly,
						"vel": Vector2(cos(ang), sin(ang)) * _rand_range(80, 180) + Vector2(0, -40),
						"grav": 240.0, "drag": 0.95, "size": _rand_range(5.0, 8.5),
						"col": Color("#ffe566"), "rot": _rand_range(0, TAU), "vrot": _rand_range(-10, 10),
						"life": 0.56, "max_life": 0.56
					})

			"slide":
				var moves: Array = ev.get("moves", [])
				for mv in moves:
					var f_i := int(mv[0])
					var t_i := int(mv[1])
					var mc := posmod(int(mv[2]), 4)
					var p0 := _cell_center(f_i, geo, cell_rect_fn)
					var p1 := _cell_center(t_i, geo, cell_rect_fn)
					pop_cells[t_i] = 0.85
					beams.append({"kind": "slide", "from": p0, "to": p1, "col": CraftTextures.WOOD_LIGHT[mc], "w": 6.0, "life": 0.34, "max_life": 0.34, "delay": base_dly})

			"meteor_drop":
				var idx := int(ev.get("cell", -1))
				var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
				pop_cells[idx] = 1.0
				schedule_shake(4.0, 0.16, base_dly, reduced_motion)
				flashes.append({"kind": "ring", "pos": r.get_center(), "r0": 6.0, "r1": r.size.x * 1.15, "col": Color("#e0cbb0"), "w": 4.0, "life": 0.36, "max_life": 0.36, "delay": base_dly})
				for _k in range(int(round(6.0 * max_chunk_mul))):
					var ang := _rand_range(0.0, TAU)
					chunks.append({
						"kind": "smoke", "pos": r.get_center(), "delay": base_dly,
						"vel": Vector2(cos(ang), sin(ang)) * _rand_range(35, 95),
						"grav": 40.0, "drag": 0.90, "size": _rand_range(5.0, 9.0),
						"col": Color(0.88, 0.82, 0.72, 0.82), "life": 0.36, "max_life": 0.36
					})

			"wild_spark":
				var cells: PackedInt32Array = ev.get("cells", PackedInt32Array())
				for ci in cells:
					var idx := int(ci)
					var r: Rect2 = _cell_rect(idx, geo, cell_rect_fn)
					pop_cells[idx] = 1.0
					flashes.append({"kind": "ring", "pos": r.get_center(), "r0": 4.0, "r1": r.size.x * 1.1, "col": Color("#ffe56b"), "w": 4.0, "life": 0.40, "max_life": 0.40, "delay": base_dly})
					for _k in range(int(round(6.0 * max_chunk_mul))):
						var ang := _rand_range(0.0, TAU)
						chunks.append({
							"kind": "star", "pos": r.get_center(), "delay": base_dly,
							"vel": Vector2(cos(ang), sin(ang)) * _rand_range(50, 120),
							"grav": 180.0, "drag": 0.94, "size": _rand_range(4.0, 6.5),
							"col": Color("#ffe56b"), "rot": _rand_range(0, TAU), "vrot": _rand_range(-8, 8),
							"life": 0.45, "max_life": 0.45
						})

	g["fx_events"] = []

func _spawn_wood_shatter(r: Rect2, col_idx: int, blast_origin: Vector2, mul: float, delay: float, with_cracks: bool) -> void:
	var c := posmod(col_idx, 4)
	var base_c: Color = CraftTextures.WOOD_BASE[c]
	var dark_c: Color = CraftTextures.WOOD_DARK[c]
	var center := r.get_center()
	if with_cracks:
		flashes.append({"kind": "crack", "rect": r, "life": 0.16, "max_life": 0.16, "delay": delay})
	var qs := [Vector2(-0.26, -0.26), Vector2(0.26, -0.26), Vector2(-0.26, 0.26), Vector2(0.26, 0.26)]
	var out_dir := (center - blast_origin)
	if out_dir.length() < 4.0:
		out_dir = Vector2.ZERO
	else:
		out_dir = out_dir.normalized() * 75.0
	var count := maxi(2, int(round(4.0 * mul)))
	for qi in range(mini(4, count)):
		var qv: Vector2 = qs[qi]
		var qp := center + Vector2(qv.x * r.size.x, qv.y * r.size.y)
		var push := Vector2(qv.x * 260.0 + _rand_range(-38, 38), qv.y * 230.0 - _rand_range(55, 115)) + out_dir
		chunks.append({
			"kind": "wood_chunk", "pos": qp, "vel": push, "delay": delay,
			"grav": 520.0, "drag": 0.975, "size": r.size.x * _rand_range(0.30, 0.40),
			"col": base_c, "dark": dark_c,
			"rot": _rand_range(-0.3, 0.3), "vrot": _rand_range(-11.0, 11.0),
			"life": _rand_range(0.70, 0.92), "max_life": 0.92
		})
	if with_cracks:
		for _s in range(2):
			chunks.append({
				"kind": "smoke", "pos": center + Vector2(_rand_range(-8, 8), _rand_range(-8, 8)), "delay": delay,
				"vel": Vector2(_rand_range(-40, 40), _rand_range(-75, -20)),
				"grav": -25.0, "drag": 0.92, "size": r.size.x * _rand_range(0.22, 0.36),
				"col": Color(0.95, 0.90, 0.80, 0.72), "life": 0.42, "max_life": 0.42
			})

func _spawn_ice_shards(r: Rect2, mul: float, delay: float) -> void:
	var center := r.get_center()
	var n := maxi(4, int(round(8.0 * mul)))
	for _k in range(n):
		var ang := _rand_range(0.0, TAU)
		chunks.append({
			"kind": "ice_shard", "pos": center + Vector2(_rand_range(-r.size.x * 0.28, r.size.x * 0.28), _rand_range(-r.size.y * 0.28, r.size.y * 0.28)),
			"vel": Vector2(cos(ang), sin(ang)) * _rand_range(75, 185) + Vector2(0, -65),
			"delay": delay, "grav": 460.0, "drag": 0.97, "size": r.size.x * _rand_range(0.18, 0.30),
			"col": Color(0.80, 0.95, 1.0, 0.92), "dark": Color(0.42, 0.76, 0.94, 0.90),
			"rot": _rand_range(0, TAU), "vrot": _rand_range(-14.0, 14.0),
			"life": _rand_range(0.48, 0.68), "max_life": 0.68
		})

func _spawn_laser_slice(r: Rect2, col_idx: int, cut_angle: float, beam_col: Color, delay: float) -> void:
	var c := posmod(col_idx, 4)
	var base_c: Color = CraftTextures.WOOD_BASE[c]
	var dark_c: Color = CraftTextures.WOOD_DARK[c]
	var center := r.get_center()
	var perp := Vector2(-sin(cut_angle), cos(cut_angle))
	flashes.append({"kind": "slice_line", "pos": center, "angle": cut_angle, "len": r.size.x * 0.95, "col": beam_col, "life": 0.28, "max_life": 0.28, "delay": delay})
	for side in [-1.0, 1.0]:
		chunks.append({
			"kind": "sliced_half", "pos": center + perp * (side * r.size.x * 0.14), "delay": delay,
			"vel": perp * (side * _rand_range(85, 130)) + Vector2(0, -45),
			"grav": 390.0, "drag": 0.96, "size": r.size.x * 0.48,
			"col": base_c, "dark": dark_c, "side": side,
			"rot": cut_angle, "vrot": side * _rand_range(3.5, 6.5),
			"life": 0.56, "max_life": 0.56
		})

func _spawn_stamp(pos: Vector2, text: String, col: Color, delay: float = 0.0) -> void:
	stamps.append({"pos": pos, "text": text, "col": col, "life": 0.85, "max_life": 0.85, "delay": delay})

func _cell_rect(idx: int, geo: BoardGeo, cell_rect_fn: Callable) -> Rect2:
	if idx < 0 or idx >= geo.size * geo.size:
		return Rect2(Vector2.ZERO, Vector2(36, 36))
	return cell_rect_fn.call(geo.gx(idx), geo.gy(idx))

func _cell_center(idx: int, geo: BoardGeo, cell_rect_fn: Callable) -> Vector2:
	return _cell_rect(idx, geo, cell_rect_fn).get_center()

func _cell_size(idx: int, geo: BoardGeo, cell_rect_fn: Callable) -> float:
	return _cell_rect(idx, geo, cell_rect_fn).size.x

# ==============================================================================
# 1. PERSISTENT PER-BLOCK & FLOOR STATE RENDERER (READS DIRECTLY FROM BLOCK DATA)
# ==============================================================================

func draw_floor_markers(ci: CanvasItem, g: Dictionary, geo: BoardGeo, floor_rect_fn: Callable, anim_time: float) -> void:
	var b: Array = g.get("b", [])
	var warp_pads: Array = g.get("warp_pads", [])
	if warp_pads.size() == 2:
		var wp0: Rect2 = floor_rect_fn.call(geo.gx(int(warp_pads[0])), geo.gy(int(warp_pads[0])))
		var wp1: Rect2 = floor_rect_fn.call(geo.gx(int(warp_pads[1])), geo.gy(int(warp_pads[1])))
		var wp_list: Array[Rect2] = [wp0, wp1]
		for wr in wp_list:
			var wc: Vector2 = wr.get_center()
			var rad: float = wr.size.x * 0.36
			ci.draw_circle(wc, rad, Color(0.58, 0.36, 0.86, 0.28))
			ci.draw_arc(wc, rad, anim_time * 2.2, anim_time * 2.2 + PI * 1.45, 16, Color(0.78, 0.56, 1.0, 0.85), 2.2)
			ci.draw_arc(wc, rad * 0.58, -anim_time * 3.0, -anim_time * 3.0 + PI * 1.35, 14, Color(0.54, 0.90, 1.0, 0.85), 1.8)
			var orb: Vector2 = wc + Vector2(cos(anim_time * 3.4), sin(anim_time * 3.4)) * rad
			ci.draw_circle(orb, 2.5, Color("#fff7dc"))

	for ci_idx in g.get("conduit_tiles", []):
		var idx := int(ci_idx)
		if idx >= 0 and idx < b.size() and b[idx] == null:
			var cr: Rect2 = floor_rect_fn.call(geo.gx(idx), geo.gy(idx))
			var c := cr.get_center()
			var s := cr.size.x * 0.24
			var pulse := 0.65 + 0.35 * sin(anim_time * 6.5 + float(idx))
			var bolt := PackedVector2Array([
				c + Vector2(s * 0.15, -s), c + Vector2(-s * 0.45, s * 0.08),
				c + Vector2(s * 0.02, s * 0.08), c + Vector2(-s * 0.18, s),
				c + Vector2(s * 0.48, -s * 0.08), c + Vector2(0.0, -s * 0.08)
			])
			ci.draw_colored_polygon(bolt, Color(0.52, 0.92, 1.0, pulse))

	var mt := int(g.get("meteor_target", -1))
	if mt >= 0 and mt < geo.size * geo.size and String(g.get("boss", "")) == "Paper-Ball Tosser":
		var mr: Rect2 = floor_rect_fn.call(geo.gx(mt), geo.gy(mt))
		var mc := mr.get_center()
		var p := 0.55 + 0.45 * sin(anim_time * 6.0)
		var rad := mr.size.x * (0.34 + 0.05 * p)
		ci.draw_circle(mc, rad, Color(0.88, 0.26, 0.22, 0.20 + 0.12 * p))
		ci.draw_arc(mc, rad, 0.0, TAU, 18, Color(0.95, 0.30, 0.24, 0.85), 2.2)
		ci.draw_line(mc + Vector2(-rad - 4, 0), mc + Vector2(rad + 4, 0), Color(0.95, 0.30, 0.24, 0.82), 1.8)
		ci.draw_line(mc + Vector2(0, -rad - 4), mc + Vector2(0, rad + 4), Color(0.95, 0.30, 0.24, 0.82), 1.8)

func draw_block_states(ci: CanvasItem, g: Dictionary, geo: BoardGeo, top_rect_fn: Callable, anim_time: float, reduced_motion: bool) -> void:
	var b: Array = g.get("b", [])
	var armor: Dictionary = g.get("armor", {})
	var lunar_dim_c := -1
	if String(g.get("boss", "")) == "Cardboard Moon" and not bool(g.get("eclipse_lifted", false)):
		lunar_dim_c = int(g.get("dim", -1))
	var spot_c := int(g.get("spot_gem", -1))
	var moon_ready := bool(g.get("moon", false))

	for i in geo.active:
		if b[i] == null:
			continue
		var tile: Dictionary = b[i]
		var gx := geo.gx(i)
		var gy := geo.gy(i)
		var r: Rect2 = top_rect_fn.call(gx, gy)
		var center := r.get_center()
		var sz := r.size.x
		var sp := int(tile.get("s", -1))
		var ci_c := posmod(int(tile.get("c", 0)), 4)
		var hm := int(tile.get("h", 0))
		var c2 := int(tile.get("c2", -1))

		if hm == 0 and c2 >= 0 and c2 != int(tile["c"]):
			ci.draw_line(r.position + Vector2(3, r.size.y - 3), r.position + Vector2(r.size.x - 3, 3), Color(0.98, 0.94, 0.82, 0.45), 1.5)

		if lunar_dim_c >= 0 and ci_c == lunar_dim_c:
			ci.draw_rect(r.grow(-1.0), Color(0.10, 0.12, 0.24, 0.34), true)
			ci.draw_arc(r.position + Vector2(sz * 0.80, sz * 0.20), sz * 0.11, 0.4, PI * 1.4, 10, Color(0.76, 0.82, 0.98, 0.72), 1.6)

		if spot_c >= 0 and ci_c == spot_c and sp < 0:
			var gl := 0.35 + 0.65 * maxf(0.0, sin(anim_time * 3.2 + float(i) * 0.65))
			if gl > 0.72:
				var gc := r.position + Vector2(sz * 0.82, sz * 0.18)
				var gs := sz * 0.10 * gl
				ci.draw_line(gc + Vector2(-gs, 0), gc + Vector2(gs, 0), Color(1.0, 0.95, 0.65, gl), 1.5)
				ci.draw_line(gc + Vector2(0, -gs), gc + Vector2(0, gs), Color(1.0, 0.95, 0.65, gl), 1.5)

		# Frozen / Ice-encased block overlay (glossy frost bevel, crystal cracks & dangling icicles)
		if armor.has(i):
			var ir := r.grow(-0.5)
			ci.draw_rect(ir, Color(0.72, 0.92, 1.0, 0.26), true)
			ci.draw_rect(ir, Color(0.94, 0.99, 1.0, 0.92), false, 2.2)
			ci.draw_line(ir.position + Vector2(3, sz * 0.36), ir.position + Vector2(sz * 0.36, 3), Color(1.0, 1.0, 1.0, 0.72), 2.4)
			ci.draw_line(ir.position + Vector2(4, sz * 0.56), ir.position + Vector2(sz * 0.56, 4), Color(1.0, 1.0, 1.0, 0.42), 1.6)
			ci.draw_line(ir.end - Vector2(3, 3), ir.end - Vector2(sz * 0.28, sz * 0.22), Color(0.88, 0.97, 1.0, 0.75), 1.4)
			ci.draw_line(ir.end - Vector2(sz * 0.28, sz * 0.22), ir.end - Vector2(sz * 0.16, sz * 0.40), Color(0.88, 0.97, 1.0, 0.65), 1.2)
			for ic_k in range(3):
				var ix := ir.position.x + sz * (0.20 + float(ic_k) * 0.30)
				var ilen := sz * (0.20 if ic_k == 1 else 0.14)
				ci.draw_colored_polygon(PackedVector2Array([
					Vector2(ix - 3.2, ir.end.y - 1.0),
					Vector2(ix + 3.2, ir.end.y - 1.0),
					Vector2(ix + 0.4, ir.end.y + ilen)
				]), Color(0.84, 0.96, 1.0, 0.88))

		# Tile-bound Burning / Fire state (strictly follows the block dict through Rotate/Gravity/Layers and expires with its bonus!)
		if sp == 8 or bool(tile.get("burn", false)):
			ci.draw_rect(r.grow(-1.0), Color(1.0, 0.45, 0.14, 0.26), true)
			ci.draw_rect(r.grow(-1.0), Color(1.0, 0.68, 0.24, 0.80), false, 1.8)
			var spd := 0.0 if reduced_motion else 11.5
			for fl_k in range(3):
				var fx := r.position.x + sz * (0.24 + float(fl_k) * 0.26)
				var base_y := r.position.y + sz * (0.22 if fl_k == 1 else 0.30)
				var sway := sin(anim_time * spd + float(i * 3 + fl_k * 2)) * sz * 0.10
				var fh := sz * ((0.52 if fl_k == 1 else 0.36) + 0.12 * sin(anim_time * (spd * 1.3) + float(fl_k)))
				var fw := sz * (0.20 if fl_k == 1 else 0.15)
				ci.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw, base_y), Vector2(fx + sway, base_y - fh),
					Vector2(fx + fw, base_y), Vector2(fx, base_y + fw * 0.45)
				]), Color(0.95, 0.32, 0.14, 0.88))
				ci.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.56, base_y - 1.0),
					Vector2(fx + sway * 0.7, base_y - fh * 0.64),
					Vector2(fx + fw * 0.56, base_y - 1.0)
				]), Color(1.0, 0.86, 0.28, 0.94))
			if not reduced_motion:
				for em_k in range(2):
					var et := fmod(anim_time * 1.6 + float(i) * 0.37 + float(em_k) * 0.5, 1.0)
					var ep := Vector2(center.x + sin(et * 6.0 + float(em_k) * 3.0) * sz * 0.26, r.position.y - et * sz * 0.65)
					ci.draw_circle(ep, 2.2 * (1.0 - et * 0.5), Color(1.0, 0.78, 0.28, 1.0 - et))

		match sp:
			0:
				var fuse_p := r.position + Vector2(sz * 0.74, sz * 0.22)
				var sp_r := sz * (0.10 + 0.06 * sin(anim_time * 18.0 + float(i)))
				ci.draw_circle(fuse_p, sp_r, Color(1.0, 0.52, 0.18, 0.82))
				ci.draw_circle(fuse_p, sp_r * 0.55, Color(1.0, 0.95, 0.58, 0.95))
			1:
				var m_a := 0.32 + 0.22 * sin(anim_time * 3.5 + float(i))
				ci.draw_arc(center, sz * 0.42, 0.0, TAU, 18, Color(0.86, 0.92, 1.0, m_a), 1.8)
			2:
				if moon_ready:
					var st_p := 0.55 + 0.45 * sin(anim_time * 7.0)
					ci.draw_rect(r.grow(1.0), Color(1.0, 0.88, 0.34, st_p), false, 2.4)
			3:
				var z_ph := int(floor(anim_time * 10.0)) + i
				if z_ph % 3 != 0:
					var z0 := r.position + Vector2(3, sz * 0.25)
					var z1 := r.position + Vector2(sz * 0.5, sz * 0.10 + sin(float(z_ph) * 2.1) * 4.0)
					var z2 := r.position + Vector2(sz - 3, sz * 0.28)
					ci.draw_polyline(PackedVector2Array([z0, z1, z2]), Color(0.68, 0.96, 1.0, 0.86), 1.8)
			4, 18:
				var hue := fmod(anim_time * 0.45 + float(i) * 0.12, 1.0)
				ci.draw_rect(r.grow(-1.0), Color.from_hsv(hue, 0.55, 1.0, 0.65), false, 2.0)
			7:
				ci.draw_rect(r.grow(-1.0), Color(0.72, 0.94, 1.0, 0.72), false, 2.0)
			9:
				var a0 := anim_time * 2.8 + float(i)
				ci.draw_arc(center, sz * 0.40, a0, a0 + PI * 1.25, 16, Color(0.18, 0.10, 0.28, 0.78), 2.5)
				ci.draw_arc(center, sz * 0.28, -a0 * 1.4, -a0 * 1.4 + PI * 1.15, 14, Color(0.66, 0.44, 0.96, 0.68), 1.8)
			5, 6, 10, 25:
				var gl_t := fmod(anim_time * 0.9 + float(i) * 0.29, 2.2)
				if gl_t < 0.35:
					var u := sin((gl_t / 0.35) * PI)
					var gc := r.position + Vector2(sz * 0.24, sz * 0.24)
					ci.draw_line(gc + Vector2(-5 * u, 0), gc + Vector2(5 * u, 0), Color(1.0, 0.98, 0.82, u), 1.8)
					ci.draw_line(gc + Vector2(0, -5 * u), gc + Vector2(0, 5 * u), Color(1.0, 0.98, 0.82, u), 1.8)
			15, 32:
				var lp := 0.45 + 0.40 * sin(anim_time * 6.0 + float(i))
				ci.draw_rect(r.grow(-1.0), Color(1.0, 0.56, 0.32, lp) if sp == 15 else Color(0.45, 0.94, 0.88, lp), false, 2.0)

# ==============================================================================
# 2. ACTIVE DYNAMIC EFFECTS RENDERER (WITH PENDING CHAIN BLOCK PROXIES!)
# ==============================================================================

func draw_active_effects(ci: CanvasItem, anim_time: float) -> void:
	# 0. Draw intact pending wooden block proxies for chained blocks waiting for their wave!
	for pb in pending_blocks:
		var r: Rect2 = pb["rect"]
		var ci_c := posmod(int(pb["col_idx"]), 4)
		var sp_id := int(pb.get("special", -1))
		CraftDraw.draw_wood_cube(ci, r, ci_c, 0, sp_id, "none", int(r.position.x + r.position.y), -1, 1.0, false)
		# Subtle anticipation glow right before this chained block gets hit!
		if float(pb["life"]) < 0.14:
			var warn := 1.0 - clampf(float(pb["life"]) / 0.14, 0.0, 1.0)
			ci.draw_rect(r.grow(1.5), Color(1.0, 0.95, 0.65, warn * 0.55), false, 2.2)

	# A. Swirling Black Hole Vortices
	for vt in vortices:
		if float(vt.get("delay", 0.0)) > 0.0:
			continue
		var t := 1.0 - clampf(float(vt["life"]) / maxf(0.01, float(vt["max_life"])), 0.0, 1.0)
		var env := sin(t * PI)
		var pos: Vector2 = vt["pos"]
		var rad := float(vt["radius"]) * (0.55 + 0.55 * env)
		ci.draw_circle(pos, rad * 0.48, Color(0.08, 0.05, 0.14, 0.88 * env))
		for ring_i in range(3):
			var rr := rad * (0.34 + float(ring_i) * 0.24)
			var a0 := anim_time * (7.5 - float(ring_i) * 1.8) + float(ring_i) * 2.1
			ci.draw_arc(pos, rr, a0, a0 + PI * 1.4, 24, Color(0.68, 0.42, 0.96, 0.72 * env), 4.0 - float(ring_i) * 0.8)

	# B. UFO Abduction Tractor Beam Cones + Hovering Toy UFO
	for uf in ufos:
		if float(uf.get("delay", 0.0)) > 0.0:
			continue
		var t := clampf(float(uf["life"]) / maxf(0.01, float(uf["max_life"])), 0.0, 1.0)
		var env := sin((1.0 - t) * PI)
		var pos: Vector2 = uf["pos"]
		var bot_y := float(uf["bot_y"])
		var hw := float(uf["w"]) * 0.5
		ci.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-hw * 0.34, 8.0), pos + Vector2(hw * 0.34, 8.0),
			Vector2(pos.x + hw * 0.82, bot_y), Vector2(pos.x - hw * 0.82, bot_y)
		]), Color(0.45, 0.96, 0.88, 0.34 * env))
		for rk in range(4):
			var rt := fmod((1.0 - t) * 2.6 + float(rk) * 0.25, 1.0)
			var ry := lerpf(bot_y, pos.y + 12.0, rt)
			var rw := lerpf(hw * 0.72, hw * 0.28, rt)
			ci.draw_line(Vector2(pos.x - rw, ry), Vector2(pos.x + rw, ry), Color(0.84, 1.0, 0.96, 0.76 * env), 2.4)
		var wob := Vector2(sin(anim_time * 16.0) * 3.5, cos(anim_time * 12.0) * 2.5)
		if CraftTextures.art_stickers.size() > 35 and CraftTextures.art_stickers[35] != null:
			var usz := Vector2(72.0, 72.0)
			ci.draw_texture_rect(CraftTextures.art_stickers[35], Rect2(pos + wob - usz * 0.5, usz), false, Color(1, 1, 1, clampf(env * 1.8, 0.0, 1.0)))

	# C. Blocks Being Sucked into Black Hole or Levitated up UFO Tractor Beam
	for sb in suction_blocks:
		if float(sb.get("delay", 0.0)) > 0.0:
			continue
		var t := clampf(float(sb["t"]), 0.0, 1.0)
		var from_p: Vector2 = sb["from"]
		var to_p: Vector2 = sb["to"]
		var sz := float(sb["size"]) * (1.0 - t * 0.78)
		var c_idx := posmod(int(sb["col_idx"]), 4)
		var pos := from_p.lerp(to_p, t * t)
		var rot := 0.0
		if String(sb["mode"]) == "vortex":
			var offset := from_p - to_p
			var ang := t * 4.8
			pos = to_p + offset.rotated(ang) * (1.0 - t)
			rot = ang * 1.4
		else:
			pos.x += sin(t * 18.0 + float(sb["phase"])) * 7.0 * (1.0 - t)
			rot = sin(t * 14.0 + float(sb["phase"])) * 0.35
		_draw_rotated_wood_chunk(ci, pos, sz, rot, CraftTextures.WOOD_BASE[c_idx], CraftTextures.WOOD_DARK[c_idx], 1.0 - t * 0.45)

	# D. Lightning Bolts, Lasers, Energy Arcs & Slide Trails
	for bm in beams:
		if float(bm.get("delay", 0.0)) > 0.0:
			continue
		var alpha := clampf(float(bm["life"]) / maxf(0.01, float(bm["max_life"])), 0.0, 1.0)
		var p0: Vector2 = bm["from"]
		var p1: Vector2 = bm["to"]
		match String(bm["kind"]):
			"bolt":
				var segs := 10
				var pts := PackedVector2Array()
				var seed_v := int(bm.get("seed", 1)) + int(floor(anim_time * 24.0)) * 31
				for si in range(segs + 1):
					var u := float(si) / float(segs)
					var bp := p0.lerp(p1, u)
					if si > 0 and si < segs:
						bp.x += sin(float(si * 7 + seed_v)) * 14.0
					pts.append(bp)
				ci.draw_polyline(pts, Color(0.45, 0.88, 1.0, alpha * 0.55), 14.0)
				ci.draw_polyline(pts, Color(0.75, 0.96, 1.0, alpha * 0.92), 6.0)
				ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, alpha), 2.5)
			"laser":
				var col: Color = bm["col"]
				var w := float(bm.get("w", 6.0)) * (0.4 + 0.6 * alpha)
				ci.draw_line(p0, p1, Color(col, alpha * 0.38), w * 2.8)
				ci.draw_line(p0, p1, Color(col, alpha * 0.92), w)
				ci.draw_line(p0, p1, Color(1.0, 1.0, 1.0, alpha), w * 0.38)
			"rocket_trail":
				ci.draw_line(p0, p1, Color(1.0, 0.72, 0.32, alpha * 0.32), 18.0 * alpha)
				ci.draw_line(p0, p1, Color(1.0, 0.95, 0.75, alpha * 0.52), 6.0 * alpha)
			"arc":
				var col: Color = bm["col"]
				var mid := (p0 + p1) * 0.5 + Vector2(0, -28.0)
				var pts := PackedVector2Array()
				for k in range(13):
					var u := float(k) / 12.0
					pts.append(p0.lerp(mid, u).lerp(mid.lerp(p1, u), u))
				ci.draw_polyline(pts, Color(col, alpha * 0.45), float(bm["w"]) * 2.2)
				ci.draw_polyline(pts, Color(col, alpha), float(bm["w"]))
			"slide":
				var col: Color = bm["col"]
				ci.draw_line(p0, p1, Color(col, alpha * 0.65), float(bm["w"]) * alpha)

	# E. Impact Flashes, Shockwaves, Cracks, Paint Splatters, Fire Bursts, Welds, Dials & Spirals
	for fl in flashes:
		if float(fl.get("delay", 0.0)) > 0.0:
			continue
		var a := clampf(float(fl["life"]) / maxf(0.01, float(fl["max_life"])), 0.0, 1.0)
		var inv := 1.0 - a
		match String(fl["kind"]):
			"ring":
				var rad := lerpf(float(fl["r0"]), float(fl["r1"]), 1.0 - a * a)
				ci.draw_arc(fl["pos"] as Vector2, rad, 0.0, TAU, 28, Color(fl["col"] as Color, a), float(fl["w"]) * a)
			"boom_star":
				var pos: Vector2 = fl["pos"]
				var rad := float(fl["radius"]) * (0.45 + 0.70 * sin(inv * PI * 0.85))
				var col: Color = fl["col"]
				var pts := PackedVector2Array()
				for k in range(16):
					var ang := float(k) * TAU / 16.0
					pts.append(pos + Vector2(cos(ang), sin(ang)) * (rad if (k % 2 == 0) else rad * 0.52))
				ci.draw_colored_polygon(pts, Color(col, a * 0.72))
				var inner := PackedVector2Array()
				for k in range(16):
					var ang := float(k) * TAU / 16.0 + 0.18
					inner.append(pos + Vector2(cos(ang), sin(ang)) * (rad * (0.58 if (k % 2 == 0) else 0.30)))
				ci.draw_colored_polygon(inner, Color(1.0, 0.96, 0.78, a * 0.92))
			"crack":
				var r: Rect2 = fl["rect"]
				var c := r.get_center()
				ci.draw_rect(r, Color(1.0, 0.95, 0.82, a * 0.75), true)
				ci.draw_line(r.position, c, Color("#3a2314"), 2.4)
				ci.draw_line(c, r.end, Color("#3a2314"), 2.4)
				ci.draw_line(Vector2(r.end.x, r.position.y), c, Color("#3a2314"), 2.0)
				ci.draw_line(c, Vector2(r.position.x, r.end.y), Color("#3a2314"), 2.0)
			"scorch":
				var r: Rect2 = fl["rect"]
				ci.draw_circle(r.get_center(), r.size.x * 0.42, Color(0.14, 0.10, 0.08, a * 0.42))
			"fire_burst":
				var r: Rect2 = fl["rect"]
				var c := r.get_center()
				ci.draw_circle(c, r.size.x * (0.35 + 0.25 * inv), Color(1.0, 0.44, 0.14, a * 0.72))
				ci.draw_circle(c + Vector2(0, -4 * inv), r.size.x * 0.26 * a, Color(1.0, 0.90, 0.36, a * 0.92))
			"ice_flash":
				var r: Rect2 = fl["rect"]
				ci.draw_rect(r.grow(2.0 * inv), Color(0.75, 0.96, 1.0, a * 0.72), true)
				ci.draw_rect(r.grow(2.0 * inv), Color(1.0, 1.0, 1.0, a), false, 2.5)
			"zap_cell":
				var r: Rect2 = fl["rect"]
				ci.draw_rect(r, Color(0.76, 0.96, 1.0, a * 0.65), true)
				ci.draw_rect(r.grow(2.0), Color(1.0, 1.0, 1.0, a), false, 2.2)
			"paint_splat":
				var pos: Vector2 = fl["pos"]
				var rad := float(fl["radius"]) * (0.65 + 0.45 * inv)
				var col: Color = fl["col"]
				ci.draw_circle(pos, rad * 0.68, Color(col, a * 0.55))
				ci.draw_arc(pos, rad, 0.0, TAU, 20, Color(col.lightened(0.25), a * 0.90), 3.2)
			"weld":
				var r: Rect2 = fl["rect"]
				var h := int(fl.get("join_h", 1))
				var p_a := r.position if (h == 2 or h == 4) else Vector2(r.end.x, r.position.y)
				var p_b := r.end if (h == 2 or h == 4) else Vector2(r.position.x, r.end.y)
				ci.draw_line(p_a, p_b, Color(1.0, 0.92, 0.45, a * 0.95), 6.0 * a)
				ci.draw_line(p_a, p_b, Color(1.0, 1.0, 1.0, a), 2.5 * a)
			"cell_pop":
				var r: Rect2 = fl["rect"]
				ci.draw_rect(r.grow(3.5 * inv), Color(fl["col"] as Color, a * 0.72), true)
			"slice_line":
				var pos: Vector2 = fl["pos"]
				var d := Vector2(cos(float(fl["angle"])), sin(float(fl["angle"]))) * float(fl["len"]) * 0.5
				ci.draw_line(pos - d, pos + d, Color(fl["col"] as Color, a), 4.5)
				ci.draw_line(pos - d, pos + d, Color(1.0, 1.0, 1.0, a), 2.0)
			"jelly_ring":
				var pos: Vector2 = fl["pos"]
				var rad := lerpf(float(fl["r0"]), float(fl["r1"]), 1.0 - a * a)
				var wob_x := 1.0 + sin(anim_time * 24.0) * 0.14
				var wob_y := 1.0 - sin(anim_time * 24.0) * 0.14
				var pts := PackedVector2Array()
				for k in range(21):
					var ang := float(k) * TAU / 20.0
					pts.append(pos + Vector2(cos(ang) * rad * wob_x, sin(ang) * rad * wob_y))
				ci.draw_polyline(pts, Color(fl["col"] as Color, a * 0.90), 3.6)
			"spiral":
				var pos: Vector2 = fl["pos"]
				var rad := float(fl["radius"]) * (0.55 + 0.50 * inv)
				var pts := PackedVector2Array()
				for k in range(28):
					var u := float(k) / 27.0
					var ang := u * TAU * 2.1 + anim_time * 10.0
					pts.append(pos + Vector2(cos(ang), sin(ang)) * (rad * u))
				ci.draw_polyline(pts, Color(fl["col"] as Color, a * 0.90), 3.4)
			"clock_dial":
				var pos: Vector2 = fl["pos"]
				var rad := float(fl["radius"]) * (0.85 + 0.25 * sin(inv * PI))
				ci.draw_circle(pos, rad, Color(0.96, 0.98, 1.0, a * 0.72))
				ci.draw_arc(pos, rad, 0.0, TAU, 22, Color(fl["col"] as Color, a), 3.2)
				var h_ang := anim_time * 6.0 - PI * 0.5
				var m_ang := anim_time * 20.0 - PI * 0.5
				ci.draw_line(pos, pos + Vector2(cos(h_ang), sin(h_ang)) * (rad * 0.52), Color(0.16, 0.22, 0.34, a), 2.8)
				ci.draw_line(pos, pos + Vector2(cos(m_ang), sin(m_ang)) * (rad * 0.78), Color(0.16, 0.22, 0.34, a), 2.0)

	# F. Flying Die-Cut Cardboard Rockets Streaking Across Rows
	for rk in rockets:
		if float(rk.get("delay", 0.0)) > 0.0:
			continue
		var cur_p: Vector2 = rk["cur"]
		var rdir: Vector2 = rk["dir"]
		var fl_len := 26.0 + sin(anim_time * 40.0) * 7.0
		var tail_p := cur_p - rdir * 26.0
		var perp := Vector2(-rdir.y, rdir.x)
		ci.draw_colored_polygon(PackedVector2Array([
			tail_p + perp * 11.0, tail_p - rdir * fl_len, tail_p - perp * 11.0
		]), Color(0.96, 0.36, 0.16, 0.90))
		ci.draw_colored_polygon(PackedVector2Array([
			tail_p + perp * 6.0, tail_p - rdir * (fl_len * 0.65), tail_p - perp * 6.0
		]), Color(1.0, 0.90, 0.36, 0.96))
		if CraftTextures.art_rocket != null:
			var r_sz := Vector2(74.0, 74.0)
			ci.draw_set_transform(cur_p, PI * 0.72, Vector2.ONE)
			ci.draw_texture_rect(CraftTextures.art_rocket, Rect2(-r_sz * 0.5, r_sz), false)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# G. Tumbling Wood Chunks, Sliced Halves, Ice Shards, Stars, Caps, Ghost Cubes, Embers & Smoke
	for p in chunks:
		if float(p.get("delay", 0.0)) > 0.0:
			continue
		var a := clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		var pos: Vector2 = p["pos"]
		var sz := float(p["size"])
		var col: Color = p["col"]
		match String(p["kind"]):
			"wood_chunk":
				_draw_rotated_wood_chunk(ci, pos, sz, float(p["rot"]), col, p["dark"] as Color, a)
			"sliced_half":
				_draw_sliced_wood_half(ci, pos, sz, float(p["rot"]), float(p.get("side", 1.0)), col, p["dark"] as Color, a)
			"ice_shard":
				var rot := float(p["rot"])
				var d := Vector2(cos(rot), sin(rot))
				var pr := Vector2(-d.y, d.x)
				var poly := PackedVector2Array([pos + d * sz, pos + pr * (sz * 0.45), pos - d * (sz * 0.75), pos - pr * (sz * 0.35)])
				ci.draw_colored_polygon(poly, Color(col, a * 0.88))
				ci.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(1.0, 1.0, 1.0, a * 0.95), 1.3)
			"star":
				_draw_mini_star(ci, pos, sz * (0.65 + 0.35 * a), float(p["rot"]), Color(col, a))
			"cap":
				CraftDraw.draw_bottle_cap(ci, pos, sz * (0.75 + 0.25 * a))
			"ghost_cube":
				var half_g := sz * 0.5
				var gr := Rect2(pos - Vector2(half_g, half_g), Vector2(sz, sz))
				ci.draw_rect(gr, Color(col, a * 0.36), true)
				ci.draw_rect(gr, Color(1.0, 1.0, 1.0, a * 0.90), false, 2.2)
			"smoke":
				ci.draw_circle(pos, sz * (1.25 - 0.35 * a), Color(col.r, col.g, col.b, col.a * a))
			_:
				ci.draw_circle(pos, sz * (0.55 + 0.45 * a), Color(col, a))

	# H. Floating Hand-Brushed Craft Stamps
	for st in stamps:
		if float(st.get("delay", 0.0)) > 0.0:
			continue
		var a := clampf(float(st["life"]) / maxf(0.01, float(st["max_life"])), 0.0, 1.0)
		var pos: Vector2 = st["pos"]
		var txt := String(st["text"])
		var col: Color = st["col"]
		var fs := 19
		var tw := CraftFonts.heading.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p_draw := Vector2(pos.x - tw * 0.5, pos.y)
		for ox in [-2.0, 2.0, 0.0]:
			for oy in [-2.0, 2.0, 0.0]:
				if ox != 0.0 or oy != 0.0:
					ci.draw_string(CraftFonts.heading, p_draw + Vector2(ox, oy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.16, 0.10, 0.05, a))
		ci.draw_string(CraftFonts.heading, p_draw, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))

static func _draw_rotated_wood_chunk(ci: CanvasItem, pos: Vector2, sz: float, rot: float, base_c: Color, dark_c: Color, alpha: float) -> void:
	var h := sz * 0.5
	var c := cos(rot)
	var s := sin(rot)
	var xf := func(v: Vector2) -> Vector2:
		return pos + Vector2(v.x * c - v.y * s, v.x * s + v.y * c)
	var lip := PackedVector2Array([
		xf.call(Vector2(-h, h * 0.55)), xf.call(Vector2(h, h * 0.55)),
		xf.call(Vector2(h, h * 1.15)), xf.call(Vector2(-h, h * 1.15))
	])
	ci.draw_colored_polygon(lip, Color(dark_c, alpha))
	var face := PackedVector2Array([
		xf.call(Vector2(-h, -h)), xf.call(Vector2(h, -h)),
		xf.call(Vector2(h, h * 0.65)), xf.call(Vector2(-h, h * 0.65))
	])
	ci.draw_colored_polygon(face, Color(base_c, alpha))
	ci.draw_polyline(PackedVector2Array([face[0], face[1], face[2], face[3], face[0]]), Color(dark_c, alpha * 0.85), 1.3)

static func _draw_sliced_wood_half(ci: CanvasItem, pos: Vector2, sz: float, rot: float, side: float, base_c: Color, dark_c: Color, alpha: float) -> void:
	var c := cos(rot)
	var s := sin(rot)
	var xf := func(v: Vector2) -> Vector2:
		return pos + Vector2(v.x * c - v.y * s, v.x * s + v.y * c)
	var poly := PackedVector2Array([
		xf.call(Vector2(-sz, 0.0)), xf.call(Vector2(sz, 0.0)),
		xf.call(Vector2(sz * 0.75, side * sz * 0.85)), xf.call(Vector2(-sz * 0.75, side * sz * 0.85))
	])
	ci.draw_colored_polygon(poly, Color(base_c, alpha))
	ci.draw_line(poly[0], poly[1], Color(1.0, 0.96, 0.84, alpha), 2.2)
	ci.draw_polyline(PackedVector2Array([poly[1], poly[2], poly[3], poly[0]]), Color(dark_c, alpha * 0.85), 1.4)

static func _draw_mini_star(ci: CanvasItem, pos: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in range(10):
		var a := rot + float(k) * TAU / 10.0
		var rr := r if (k % 2 == 0) else r * 0.46
		pts.append(pos + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)
