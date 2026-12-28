class_name GameEngine
extends RefCounted

## Pure deterministic Blocky Blaster v5.0 gameplay engine.
## Handles placement, 33 special blocks, 4-Gem line scoring, 3-Layer 3D decks (strictly max 3 layers),
## Stage 4 Rotate 90° & Stage 7 Gravity Shift, floor tiles, 10 bosses, dynamic events, and hover preview.

static func has_card(g: Dictionary, card_name: String) -> bool:
	for cid in g.get("build", []):
		if String(CardCatalog.get_card(int(cid))["name"]) == card_name:
			return true
	return false

static func occupied(g: Dictionary) -> PackedInt32Array:
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var out: Array[int] = []
	for idx in geo.active:
		if b[idx] != null:
			out.append(idx)
	return PackedInt32Array(out)

static func hit(g: Dictionary, cells: PackedInt32Array, depth: int = 0) -> void:
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var seen: Dictionary = g["seen"]
	var queue: Array = g["queue"]
	if not g.has("queue_depth"):
		g["queue_depth"] = {}
	var qd: Dictionary = g["queue_depth"]
	var total := geo.size * geo.size
	for i in cells:
		if i >= 0 and i < total and geo.mask[i] == 1 and b[i] != null and not seen.has(i):
			seen[i] = true
			qd[i] = depth
			queue.append(i)

static func record_fx(g: Dictionary, ev: Dictionary) -> void:
	if not g.has("fx_events"):
		g["fx_events"] = []
	(g["fx_events"] as Array).append(ev)

## Atomically claims every unarmored, unclaimed occupied cell in `cells` so:
##  1. Each destroyed block gets EXACTLY ONE definitive destruction animation (never double-broken!).
##  2. Surviving armored/frozen blocks are NEVER claimed for wooden shatter (they only crack ice!).
##  3. Returns exact color & special sticker IDs so delayed chain steps render intact proxies until hit.
static func claim_destroy_cells(g: Dictionary, cells: PackedInt32Array) -> Dictionary:
	var b: Array = g.get("b", [])
	var armor: Dictionary = g.get("armor", {})
	var seen: Dictionary = g.get("seen", {})
	if not g.has("fx_claimed"):
		g["fx_claimed"] = {}
	var claimed: Dictionary = g["fx_claimed"]
	var cols := {}
	var specs := {}
	for i in cells:
		var idx := int(i)
		if idx < 0 or idx >= b.size() or b[idx] == null:
			continue
		if armor.has(idx) or seen.has(idx):
			continue
		if claimed.has(idx):
			continue
		claimed[idx] = true
		var td: Dictionary = b[idx]
		cols[idx] = int(td.get("c", 0))
		specs[idx] = int(td.get("s", -1))
	return {"colors": cols, "specials": specs}

static func capture_cell_colors(b: Array, cells: PackedInt32Array) -> Dictionary:
	var out := {}
	for i in cells:
		if i >= 0 and i < b.size() and b[i] != null:
			out[int(i)] = int((b[i] as Dictionary).get("c", 0))
	return out

static func add_time(g: Dictionary, secs: float) -> void:
	if int(g["mode"]) != 2:
		return
	g["clock"] = float(g["clock"]) + secs
	g["gain"] = float(g.get("gain", 0.0)) + secs
	g["prev_time"] = secs

static func add_freeze(g: Dictionary, secs: float) -> void:
	if int(g["mode"]) != 2:
		return
	g["ice"] = float(g["ice"]) + secs
	g["freezes"] = int(g["freezes"]) + 1

static func tick_clock(g: Dictionary, dt: float) -> bool:
	g["elapsed"] = float(g["elapsed"]) + dt
	var ice := float(g["ice"])
	var f := minf(dt, ice)
	g["ice"] = ice - f
	var rem := dt - f
	var rate := 1.0
	var boss := String(g["boss"])
	var elapsed := float(g["elapsed"])
	if boss == "Tick-Tock Sprinter" and (int(floor(elapsed / 6.0)) % 2) == 1:
		rate = 1.45
	elif boss == "Bell-Ringer Boss":
		rate = 1.4 if (int(floor(elapsed / 5.0)) % 2) == 1 else 0.65
	if has_card(g, "Time Dilation"):
		rate *= 0.8
	g["clock"] = float(g["clock"]) - rem * rate
	if float(g["clock"]) <= 0.0 and not bool(g.get("saved", false)) and has_card(g, "Last Second"):
		g["clock"] = float(g["clock"]) + 5.0
		g["saved"] = true
	return float(g["clock"]) <= 0.0

static func make_tile(g: Dictionary, c: int, h: int = 0) -> Dictionary:
	var s := -1
	var next_q: Array = g["next"]
	if not next_q.is_empty():
		s = int(next_q.pop_front())
	elif CardCatalog.rnd(g, 100) < int(g["rate"]):
		if int(g["mode"]) == 2:
			s = CardCatalog.rnd(g, 33)
		else:
			var pool := []
			for k in range(30):
				pool.append(k)
			pool.append(32)
			s = int(CardCatalog.pick(g, pool))
	return {"c": c % CardCatalog.NUM_GEMS, "h": h, "s": s}

static func tile_fixed(c: int, s: int, h: int = 0) -> Dictionary:
	return {"c": c % CardCatalog.NUM_GEMS, "h": h, "s": s}

static func deal(g: Dictionary) -> void:
	var shapes := Pieces.get_shapes()
	var wedges := Pieces.get_wedges()
	var kids := int(g["mode"]) == 0
	var pool_limit := mini(shapes.size(), 12 + int(g["level"]) * 6) if not kids else 6 + int(g["level"]) * 3
	var pool: Array = shapes.slice(0, pool_limit)
	if bool(g.get("ban_big", false)):
		pool = pool.filter(func(p: Array) -> bool: return p.size() <= 4)
	if pool.is_empty():
		pool = shapes.slice(0, 12)

	var pref_c: Variant = g.get("prefer_color", null)
	var c := int(pref_c) if (pref_c != null and CardCatalog.rnd(g, 3) != 0) else CardCatalog.rnd(g, CardCatalog.NUM_GEMS)
	var h := CardCatalog.rnd(g, 4) + 1
	var split := (int(g["moves"]) == 0 and int(g["level"]) == (2 if kids else 1)) or bool(g.get("force_tri", false)) or (CardCatalog.rnd(g, 5) == 0 and not (kids and int(g["level"]) == 1))

	var tray: Array = []
	for k in range(3):
		var base_p: Array
		if split and k < 2:
			base_p = [{"x": 0, "y": 0, "h": ((h + 1) % 4) + 1 if k == 1 else h}]
		else:
			base_p = CardCatalog.pick(g, pool)
		if int(g["moves"]) == 0 and int(g["level"]) == 1 and k == 2:
			base_p = shapes[3]
		if int(g["level"]) >= 3 and k == 2 and CardCatalog.rnd(g, 5) == 0:
			base_p = CardCatalog.pick(g, wedges)
		var mono := bool(g.get("all_mono_tray", false)) or CardCatalog.rnd(g, 6) > 0
		var color := int(pref_c) if (pref_c != null and CardCatalog.rnd(g, 2) != 0) else (c if CardCatalog.rnd(g, 3) != 0 else CardCatalog.rnd(g, CardCatalog.NUM_GEMS))
		var piece_blocks: Array = []
		for a in base_p:
			var t := make_tile(g, color if mono else CardCatalog.rnd(g, CardCatalog.NUM_GEMS), int(a.get("h", 0)))
			t["x"] = int(a["x"])
			t["y"] = int(a["y"])
			piece_blocks.append(t)
		tray.append(piece_blocks)
	# A child always gets a piece that fits somewhere, as long as there is a place for one
	if kids and int(g.get("layers", 1)) <= 1:
		g["tray"] = tray
		if turn_fit(g) == null:
			for k in [3, 1, 0]:
				var small: Array = []
				for a in shapes[k]:
					var t := make_tile(g, c)
					t["x"] = int(a["x"])
					t["y"] = int(a["y"])
					small.append(t)
				tray[1] = small
				if turn_fit(g) != null: break
	g["tray"] = tray
	g["rotated"] = false
	g["mirror_used"] = false
	g["deals"] = int(g.get("deals", 0)) + 1
	CardEffects.emit(g, "deal")

static func is_valid(g: Dictionary, p: Variant, x: int, y: int) -> bool:
	if p == null or typeof(p) != TYPE_ARRAY or (p as Array).is_empty() or x < 0 or y < 0:
		return false
	var geo := BoardGeo.get_board(int(g["board"]))
	var s := geo.size
	var b: Array = g["b"]
	var ghost := bool(g.get("ghost", false))
	for a in (p as Array):
		var nx := x + int(a["x"])
		var ny := y + int(a["y"])
		if nx < 0 or ny < 0 or nx >= s or ny >= s:
			return false
		var idx := nx + s * ny
		if geo.mask[idx] == 0:
			return false
		var cur: Variant = b[idx]
		if cur != null and not ghost:
			var bh := int(cur.get("h", 0))
			var ah := int(a.get("h", 0))
			if not (bh > 0 and ah > 0 and absi(bh - ah) == 2):
				return false
	return true

## Every friend helps in his own way when the box is full, or when the lights of the last lines are on: it takes blocks away.
const HELP_AT := 3
static func help_cells(g: Dictionary) -> PackedInt32Array:
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var full := func(cells: Variant) -> int:
		var n := 0
		for i in cells: n += 1 if b[i] != null else 0
		return n
	var best := PackedInt32Array()
	var top := 0
	match int(g["pilot"]):
		0:   # Jack digs a hole where the most blocks are
			for i in geo.active:
				var ring := geo.ring(i, 1)
				var n: int = full.call(ring)
				if n > top: top = n; best = ring
		1, 4:   # Ezra flies along a row and lifts it, Opi slides along it on his belly
			for y in geo.size:
				var n: int = full.call(geo.lines[y])
				if n > top: top = n; best = geo.lines[y]
			if int(g["pilot"]) == 4 and not best.is_empty() and geo.gy(best[0]) + 1 < geo.size:
				best = best.duplicate()
				for i in geo.lines[geo.gy(best[0]) + 1]: best.append(i)
		2:   # Mako beams up a column
			for x in geo.size:
				var n: int = full.call(geo.lines[geo.size + x])
				if n > top: top = n; best = geo.lines[geo.size + x]
		3:   # Omi has eight arms, so she takes eight blocks that are in the way
			var list := Array(occupied(g))
			var alone := {}
			for i in list: alone[i] = full.call(geo.near[i]) * 100 + i
			list.sort_custom(func(p, q): return alone[p] < alone[q])
			best = PackedInt32Array(list.slice(0, 8))
		_:   # Lizzy takes the color there is the most of
			var count := [0, 0, 0, 0]
			for i in occupied(g): count[int(b[i]["c"]) % 4] += 1
			var c := count.find(count.max())
			var some: Array[int] = []
			for i in occupied(g):
				if int(b[i]["c"]) % 4 == c and some.size() < 12: some.append(i)
			best = PackedInt32Array(some)
	var out: Array[int] = []
	for i in best:
		if b[i] != null: out.append(i)
	return PackedInt32Array(out)

## Takes the blocks away. When nothing fits even then, there are three small pieces.
static func crew_help(g: Dictionary, cells: PackedInt32Array) -> void:
	g["fx_events"] = []
	g["fx_claimed"] = {}
	g["seen"] = {}
	for i in cells:
		g["b"][i] = null
		(g["armor"] as Dictionary).erase(i)
	g["help"] = 0
	g["helped"] = int(g.get("helped", 0)) + 1
	sync_active_layer(g)
	if has_any_layer_fit(g) == null:
		var tray: Array = []
		for k in 3:
			var t := make_tile(g, k)
			t["x"] = 0
			t["y"] = 0
			tray.append([t])
		g["tray"] = tray

# 3-Layer 3D Deck (strictly capped at max 3 layers)
static func sync_active_layer(g: Dictionary) -> void:
	if int(g.get("layers", 1)) <= 1:
		return
	var lb: Array = g.get("layer_boards", [])
	var la: Array = g.get("layer_armors", [])
	var cur := int(g.get("layer", 0))
	if cur >= 0 and cur < lb.size():
		lb[cur] = g["b"]
	if cur >= 0 and cur < la.size():
		la[cur] = g["armor"]

static func switch_layer(g: Dictionary, idx: int) -> bool:
	var layers := int(g.get("layers", 1))
	if layers <= 1 or idx < 0 or idx >= layers or idx == int(g.get("layer", 0)):
		return false
	sync_active_layer(g)
	g["layer"] = idx
	g["b"] = g["layer_boards"][idx]
	g["armor"] = g["layer_armors"][idx]
	return true

static func apply_board_manip(g: Dictionary) -> bool:
	var manip := String(g.get("manip", ""))
	if manip.is_empty() or int(g.get("manip_uses", 0)) <= 0:
		return false
	var geo := BoardGeo.get_board(int(g["board"]))
	var s := geo.size
	if manip == "rotate":
		if occupied(g).is_empty():
			return false
		var next_b: Array = []
		next_b.resize(s * s)
		next_b.fill(null)
		var next_a := {}
		var overflow: Array = []
		var b: Array = g["b"]
		var armor: Dictionary = g["armor"]
		var moved_list: Array = []
		for i in geo.active:
			if b[i] == null:
				continue
			var nx := s - 1 - geo.gy(i)
			var ny := geo.gx(i)
			var ni := ny * s + nx
			var t: Dictionary = b[i].duplicate(true)
			if int(t.get("h", 0)) > 0:
				t["h"] = (int(t["h"]) % 4) + 1
			if geo.mask[ni] == 1 and next_b[ni] == null:
				next_b[ni] = t
				moved_list.append([i, ni, int(t["c"])])
				if armor.has(i):
					next_a[ni] = armor[i]
			else:
				overflow.append({"i": i, "t": t, "a": armor.get(i, 0)})
		for o in overflow:
			var dest := -1
			if next_b[int(o["i"])] == null:
				dest = int(o["i"])
			else:
				for k in geo.active:
					if next_b[k] == null:
						dest = k
						break
			if dest >= 0:
				next_b[dest] = o["t"]
				moved_list.append([int(o["i"]), dest, int(o["t"]["c"])])
				if int(o["a"]) > 0:
					next_a[dest] = o["a"]
		g["b"] = next_b
		g["armor"] = next_a
		sync_active_layer(g)
		g["manip_uses"] = int(g["manip_uses"]) - 1
		g["last_manip"] = manip
		g["fx_events"] = [{"kind": "slide", "style": "rotate", "moves": moved_list}]
		return true
	elif manip == "gravity":
		var b: Array = g["b"]
		var armor: Dictionary = g["armor"]
		var moved := 0
		var moved_list: Array = []
		for x in range(s):
			for y in range(s - 2, -1, -1):
				var i := y * s + x
				if geo.mask[i] == 0 or b[i] == null or armor.has(i):
					continue
				var ty := y
				while ty + 1 < s and geo.mask[(ty + 1) * s + x] == 1 and b[(ty + 1) * s + x] == null:
					ty += 1
				if ty != y:
					var dest_i := ty * s + x
					moved_list.append([i, dest_i, int((b[i] as Dictionary).get("c", 0))])
					b[dest_i] = b[i]
					b[i] = null
					moved += 1
		if moved == 0:
			return false
		sync_active_layer(g)
		g["manip_uses"] = int(g["manip_uses"]) - 1
		g["last_manip"] = manip
		g["fx_events"] = [{"kind": "slide", "style": "gravity", "moves": moved_list}]
		return true
	return false

static func best_move(g: Dictionary, only_slot: int = -1) -> Variant:
	var geo := BoardGeo.get_board(int(g["board"]))
	var s := geo.size
	var b: Array = g["b"]
	var line_counts: Array[int] = []
	for l in geo.lines:
		var cnt := 0
		for i in l:
			if b[i] != null and int(b[i].get("h", 0)) == 0:
				cnt += 1
		line_counts.append(cnt)

	var best_score := -1e18
	var best_m: Variant = null
	var tray: Array = g["tray"]
	var stars: Array = g.get("star_tiles", [])
	for k in range(tray.size()):
		if only_slot >= 0 and only_slot != k:
			continue
		var p: Variant = tray[k]
		if p == null:
			continue
		for i in geo.active:
			var x := geo.gx(i)
			var y := geo.gy(i)
			if not is_valid(g, p, x, y):
				continue
			var v := 0.0
			var d := {}
			for a in (p as Array):
				var j := i + int(a["x"]) + int(a["y"]) * s
				if b[j] != null:
					if int(a.get("h", 0)) > 0:
						v += 5800.0 if int(b[j]["c"]) == int(a["c"]) else 5000.0
					else:
						v -= 10.0
				if stars.has(j):
					v += 35.0
				for ln in [geo.gy(j), s + geo.gx(j)]:
					var ln_len: int = geo.lines[ln].size()
					if ln_len < 4:
						continue
					var n := int(d.get(ln, line_counts[ln])) + 1
					d[ln] = n
					v += 1600.0 if n == ln_len else float(n * n) * (10.0 / float(ln_len))
				if geo.is_edge(j):
					v += 3.0
				for nb in geo.near[j]:
					if b[nb] != null:
						v += 12.0 if int(b[nb]["c"]) == int(a["c"]) else 1.0
			if v > best_score:
				best_score = v
				best_m = [k, x, y]
	return best_m

static func turn_fit(g: Dictionary) -> Variant:
	var m: Variant = best_move(g)
	if m != null:
		return {"m": m, "turns": 0}
	var tray: Array = g["tray"]
	for k in range(tray.size()):
		var p: Variant = tray[k]
		if p == null:
			continue
		var rp: Array = p
		for turns in range(1, 4):
			rp = Pieces.rotate_piece(rp)
			var probe := g.duplicate(false)
			var tcopy := tray.duplicate(false)
			tcopy[k] = rp
			probe["tray"] = tcopy
			m = best_move(probe, k)
			if m != null:
				return {"m": m, "p": rp, "turns": turns}
	return null

static func has_any_layer_fit(g: Dictionary) -> Variant:
	var cur_fit: Variant = turn_fit(g)
	if cur_fit != null:
		return {"layer": int(g.get("layer", 0)), "fit": cur_fit}
	var layers := int(g.get("layers", 1))
	if layers <= 1:
		return null
	var orig := int(g.get("layer", 0))
	for l in range(layers):
		if l == orig:
			continue
		var probe := g.duplicate(false)
		probe["b"] = g["layer_boards"][l]
		probe["armor"] = g["layer_armors"][l]
		var f: Variant = turn_fit(probe)
		if f != null:
			return {"layer": l, "fit": f}
	return null

static func pick_meteor_target(g: Dictionary) -> void:
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var empties: Array = []
	for i in geo.active:
		if b[i] == null:
			empties.append(i)
	g["meteor_target"] = int(CardCatalog.pick(g, empties)) if not empties.is_empty() else -1

static func trigger_special(g: Dictionary, i: int, a: Dictionary) -> void:
	var geo := BoardGeo.get_board(int(g["board"]))
	var s := int(a["s"])
	var b: Array = g["b"]
	var row: PackedInt32Array = geo.lines[geo.gy(i)]
	var col: PackedInt32Array = geo.lines[geo.size + geo.gx(i)]
	if s == 15:
		g["rocket_row"] = geo.gy(i)
	g["hits"] = int(g.get("hits", 0)) + 1
	if not g.has("tally"):
		g["tally"] = {}
	if not g.has("q"):
		g["q"] = {}
	var tally: Dictionary = g["tally"]
	tally[s] = int(tally.get(s, 0)) + 1
	var accounted_before := float(g.get("accounted",0))
	var start_base := float(g.get("base", 0.0))
	g["base"] = start_base + 45.0
	CardEffects.emit(g, "special", {"s": s, "i": i, "a": a})

	var same_color := func(j: int) -> bool:
		return b[j] != null and (int(b[j]["c"]) == int(a["c"]) or int(b[j].get("c2", -1)) == int(a["c"]))

	var diag := func(sign_v: int) -> PackedInt32Array:
		var out: Array[int] = []
		var cx := geo.gx(i)
		var cy := geo.gy(i)
		for j in geo.active:
			if geo.gx(j) - cx == sign_v * (geo.gy(j) - cy):
				out.append(j)
		return PackedInt32Array(out)

	var step := int(g.get("cur_depth", 0)) + 1
	match s:
		0:
			var ring0 := geo.ring(i, 1)
			var cl0 := claim_destroy_cells(g, ring0)
			record_fx(g, {"kind": "bomb", "origin": i, "cells": ring0, "colors": cl0["colors"], "specials": cl0["specials"], "step": step})
			hit(g, ring0, step)
		1:
			g["moon"] = true
			var stars_on_board: Array[int] = []
			for sj in geo.active:
				if b[sj] != null and int((b[sj] as Dictionary).get("s", -1)) == 2:
					stars_on_board.append(sj)
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 1, "color": int(a["c"]), "targets": PackedInt32Array(stars_on_board), "step": step})
		2:
			var moon_charged := bool(g.get("moon", false))
			g["base"] = float(g["base"]) + (450.0 if moon_charged else 150.0)
			g["moon"] = false
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 2, "color": int(a["c"]), "boosted": moon_charged, "step": step})
		3:
			var cl3 := claim_destroy_cells(g, col)
			record_fx(g, {"kind": "lightning", "origin": i, "col": geo.gx(i), "cells": col, "colors": cl3["colors"], "specials": cl3["specials"], "step": step})
			hit(g, col, step)
			g["bolt_cols"].append(geo.gx(i))
		4:
			g["base"] = float(g["base"]) + 70.0
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 4, "color": int(a["c"]), "step": step})
		5:
			g["base"] = float(g["base"]) + 125.0
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 5, "color": int(a["c"]), "step": step})
		6:
			g["mul"] = float(g["mul"]) * 1.5
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 6, "color": int(a["c"]), "tag": "x1.5", "step": step})
		7:
			var visited := {i: true}
			var q: Array[int] = [i]
			while not q.is_empty():
				var cur: int = q.pop_front()
				for nb in geo.near[cur]:
					if not visited.has(nb) and same_color.call(nb):
						visited[nb] = true
						q.append(nb)
			var arr: Array[int] = []
			for k in visited.keys():
				arr.append(int(k))
			var ice_cells := PackedInt32Array(arr)
			var cl7 := claim_destroy_cells(g, ice_cells)
			record_fx(g, {"kind": "ice_chain", "origin": i, "cells": ice_cells, "colors": cl7["colors"], "specials": cl7["specials"], "step": step})
			hit(g, ice_cells, step)
		8:
			var fire_ring := geo.ring(i, 1)
			for j in fire_ring:
				g["cold"][j] = true
			if String(g["boss"]) == "Freeze-Tag Clock":
				g["base"] = float(g["base"]) + 500.0
			record_fx(g, {"kind": "fire", "origin": i, "cells": fire_ring, "step": step})
		9:
			var bh_ring := geo.ring(i, 2)
			var cl9 := claim_destroy_cells(g, bh_ring)
			record_fx(g, {"kind": "black_hole", "origin": i, "cells": bh_ring, "colors": cl9["colors"], "specials": cl9["specials"], "step": step})
			hit(g, bh_ring, step)
		10:
			g["mul"] = float(g["mul"]) * 2.0
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 10, "color": int(a["c"]), "tag": "x2!", "step": step})
		11:
			g["base"] = float(g["base"]) + float(g.get("last_special", 75.0))
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 11, "color": int(a["c"]), "step": step})
		12:
			var pull: Array[int] = []
			for ry in range(geo.size):
				for j in geo.lines[ry]:
					if same_color.call(j):
						pull.append(j)
						break
			var pull_p := PackedInt32Array(pull)
			var cl12 := claim_destroy_cells(g, pull_p)
			record_fx(g, {"kind": "laser", "origin": i, "style": "row", "cells": pull_p, "colors": cl12["colors"], "specials": cl12["specials"], "step": step})
			hit(g, pull_p, step)
		13:
			var jpts := CardCatalog.rnd(g, 501)
			g["base"] = float(g["base"]) + float(jpts)
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 13, "color": int(a["c"]), "tag": "+%d" % jpts, "step": step})
		14:
			var refl_i := geo.reflect(i)
			var echo_r := geo.ring(refl_i, 1)
			var cl14 := claim_destroy_cells(g, echo_r)
			record_fx(g, {"kind": "echo_blast", "origin": i, "target": refl_i, "cells": echo_r, "colors": cl14["colors"], "specials": cl14["specials"], "step": step})
			hit(g, echo_r, step)
		15:
			var targets: Array[int] = []
			for j in row:
				targets.append(j)
			for j in geo.near[i]:
				targets.append(j)
			var t_arr := PackedInt32Array(targets)
			var cl15 := claim_destroy_cells(g, t_arr)
			record_fx(g, {"kind": "rocket", "origin": i, "row": geo.gy(i), "cells": t_arr, "colors": cl15["colors"], "specials": cl15["specials"], "step": step})
			hit(g, t_arr, step)
		16:
			g["base"] = float(g["base"]) + float((geo.active.size() - occupied(g).size()) * 3)
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 16, "color": int(a["c"]), "step": step})
		17:
			var tr_c := CardCatalog.pick_int(g, geo.active)
			var tr_r := geo.ring(tr_c, 1)
			var cl17 := claim_destroy_cells(g, tr_r)
			record_fx(g, {"kind": "bomb", "origin": tr_c, "cells": tr_r, "colors": cl17["colors"], "specials": cl17["specials"], "gold": true, "step": step})
			hit(g, tr_r, step)
		18:
			g["base"] = float(g["base"]) + 90.0
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 18, "color": int(a["c"]), "step": step})
		19:
			g["base"] = float(g["base"]) + float(int(g["hits"]) * 85)
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 19, "color": int(a["c"]), "step": step})
		20:
			var rays: Array[int] = []
			for j in row: rays.append(j)
			for j in col: rays.append(j)
			for j in diag.call(1): rays.append(j)
			for j in diag.call(-1): rays.append(j)
			var rays_p := PackedInt32Array(rays)
			var cl20 := claim_destroy_cells(g, rays_p)
			record_fx(g, {"kind": "laser", "origin": i, "style": "star8", "cells": rays_p, "colors": cl20["colors"], "specials": cl20["specials"], "step": step})
			hit(g, rays_p, step)
		21:
			var d1: PackedInt32Array = diag.call(1)
			var cl21 := claim_destroy_cells(g, d1)
			record_fx(g, {"kind": "laser", "origin": i, "style": "diag1", "cells": d1, "colors": cl21["colors"], "specials": cl21["specials"], "step": step})
			hit(g, d1, step)
			g["slashes"].append([i, 1])
		22:
			var d2: PackedInt32Array = diag.call(-1)
			var cl22 := claim_destroy_cells(g, d2)
			record_fx(g, {"kind": "laser", "origin": i, "style": "diag2", "cells": d2, "colors": cl22["colors"], "specials": cl22["specials"], "step": step})
			hit(g, d2, step)
			g["slashes"].append([i, -1])
		23:
			var best_c := -1
			var best_d := -1
			for cidx in geo.corners:
				if b[cidx] != null and geo.dist(cidx, i) > best_d:
					best_d = geo.dist(cidx, i)
					best_c = cidx
			if best_c >= 0:
				var c_p := PackedInt32Array([best_c])
				var cl23 := claim_destroy_cells(g, c_p)
				record_fx(g, {"kind": "echo_blast", "origin": i, "target": best_c, "cells": c_p, "colors": cl23["colors"], "specials": cl23["specials"], "gold": true, "step": step})
				hit(g, c_p, step)
			else:
				record_fx(g, {"kind": "sparkle", "cell": i, "special": 23, "color": int(a["c"]), "step": step})
		24:
			g["base"] = float(g["base"]) + float(g.get("last_line", 60.0))
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 24, "color": int(a["c"]), "step": step})
		25:
			var is_jp := CardCatalog.rnd(g, 5) == 0
			g["base"] = float(g["base"]) + (1500.0 if is_jp else 50.0)
			record_fx(g, {"kind": "sparkle", "cell": i, "special": 25, "color": int(a["c"]), "boosted": is_jp, "tag": "JACKPOT!" if is_jp else "+50", "step": step})
		26:
			var jellies: Array[int] = []
			for j in geo.active:
				if b[j] != null and int(b[j]["s"]) == 26:
					jellies.append(j)
			var j_p := PackedInt32Array(jellies)
			var cl26 := claim_destroy_cells(g, j_p)
			record_fx(g, {"kind": "chain_arcs", "origin": i, "cells": j_p, "colors": cl26["colors"], "specials": cl26["specials"], "style": "time", "step": step})
			hit(g, j_p, step)
		27:
			var painted_c: Array[int] = []
			for j in geo.ring(i, 1):
				if b[j] != null:
					b[j]["c"] = int(a["c"])
					painted_c.append(j)
			if not painted_c.is_empty():
				record_fx(g, {"kind": "paint", "origin": i, "cells": PackedInt32Array(painted_c), "color": int(a["c"]), "step": step})
		28:
			var specs: Array[int] = []
			for j in geo.active:
				if b[j] != null and int(b[j]["s"]) >= 0:
					specs.append(j)
			var s_p := PackedInt32Array(specs)
			var cl27 := claim_destroy_cells(g, s_p)
			record_fx(g, {"kind": "chain_arcs", "origin": i, "cells": s_p, "colors": cl27["colors"], "specials": cl27["specials"], "style": "gold", "step": step})
			hit(g, s_p, step)
		29:
			var matching: Array[int] = []
			for j in geo.active:
				if same_color.call(j):
					matching.append(j)
			var m_p := PackedInt32Array(matching)
			var cl29 := claim_destroy_cells(g, m_p)
			record_fx(g, {"kind": "chain_arcs", "origin": i, "cells": m_p, "colors": cl29["colors"], "specials": cl29["specials"], "style": "comet", "step": step})
			hit(g, m_p, step)
		30:
			if int(g["mode"]) == 2:
				add_time(g, 2.0)
				record_fx(g, {"kind": "sparkle", "cell": i, "special": 30, "color": int(a["c"]), "tag": "+2s", "step": step})
			else:
				g["base"] = float(g["base"]) + 120.0
				record_fx(g, {"kind": "sparkle", "cell": i, "special": 30, "color": int(a["c"]), "tag": "+120", "step": step})
		31:
			if int(g["mode"]) == 2:
				add_time(g, 4.0)
				record_fx(g, {"kind": "sparkle", "cell": i, "special": 31, "color": int(a["c"]), "tag": "+4s", "step": step})
			else:
				g["base"] = float(g["base"]) + 180.0
				record_fx(g, {"kind": "sparkle", "cell": i, "special": 31, "color": int(a["c"]), "tag": "+180", "step": step})
		32:
			var best_col: PackedInt32Array = PackedInt32Array()
			var best_cnt := -1
			for cx in range(geo.size):
				var cl: PackedInt32Array = geo.lines[geo.size + cx]
				if cl.is_empty():
					continue
				var cnt := 0
				for j in cl:
					if b[j] != null:
						cnt += 1
				if cnt > best_cnt:
					best_cnt = cnt
					best_col = cl
			if not best_col.is_empty():
				var cl32 := claim_destroy_cells(g, best_col)
				record_fx(g, {"kind": "ufo_beam", "col": geo.gx(best_col[0]), "cells": best_col, "colors": cl32["colors"], "specials": cl32["specials"], "step": step})
				hit(g, best_col, step)
				g["base"] = float(g["base"]) + float(40 * best_cnt)
				g["beam"] = geo.gx(best_col[0])
	var special_name: String = CardCatalog.SPECIAL_NAMES[s]
	credit(g,special_name,float(g.base)-start_base-(float(g.get("accounted",0))-accounted_before))
	if s in [6,10]:
		boost(g,special_name,1.5 if s==6 else 2.0)
	g["last_special"] = float(g["base"]) - start_base

static func clear_line(g: Dictionary, l: PackedInt32Array, ln_idx: int) -> void:
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var line_len := l.size()
	var cs: Array[int] = []
	var freq := [0, 0, 0, 0]
	for idx in l:
		var c := int(b[idx]["c"]) % CardCatalog.NUM_GEMS
		cs.append(c)
		freq[c] += 1
	for k in range(line_len):
		var a: Dictionary = b[l[k]]
		var c2 := int(a.get("c2", -1))
		if c2 >= 0 and c2 != int(a["c"]):
			var cc := c2 % CardCatalog.NUM_GEMS
			if freq[cc] > freq[cs[k]]:
				freq[cs[k]] -= 1
				cs[k] = cc
				freq[cc] += 1
	for k in range(line_len):
		var sp := int(b[l[k]]["s"])
		if sp == 4 or sp == 18:
			freq[cs[k]] -= 1
			var pick_c := 0
			for ci in range(CardCatalog.NUM_GEMS):
				if (sp == 4 and freq[ci] < freq[pick_c]) or (sp == 18 and freq[ci] > freq[pick_c]):
					pick_c = ci
			cs[k] = pick_c
			freq[pick_c] += 1

	var max_f := 0
	var dom_c := 0
	var unique := 0
	for ci in range(CardCatalog.NUM_GEMS):
		if freq[ci] > 0:
			unique += 1
		if freq[ci] > max_f:
			max_f = freq[ci]
			dom_c = ci

	var pure := max_f == line_len
	var near_pure := max_f == line_len - 1
	var quad := unique == CardCatalog.NUM_GEMS
	var per_block := 40.0 if pure else (30.0 if quad else 20.0)
	var factor := 1.0

	if int(g.get("spot_gem", -1)) == dom_c:
		g["spot_hits"] = int(g["spot_hits"]) + 1
		factor *= 1.4 if int(g["pilot"]) == 5 else 1.3
	var boss := String(g["boss"])
	if boss == "Paint Chameleon":
		factor *= 0.25 if unique == 1 else 1.6
	if boss == "Cardboard Moon" and not bool(g["eclipse_lifted"]) and dom_c == int(g["dim"]):
		factor *= 0.4
	if boss == "Cardboard Moon" and not bool(g["eclipse_lifted"]) and pure:
		g["eclipse_lifted"] = true
		g["boss_counter"] = "ECLIPSE LIFTED! +800"
		g["base"] = float(g["base"]) + 800.0
		var lifted_c: Array[int] = []
		var dim_c := int(g.get("dim", -1))
		for li_c in geo.active:
			if b[li_c] != null and int((b[li_c] as Dictionary).get("c", -1)) == dim_c:
				lifted_c.append(li_c)
		record_fx(g, {"kind": "eclipse_lift", "cells": PackedInt32Array(lifted_c), "origin": int(l[l.size() / 2])})
	if boss == "Paint Chameleon" and quad:
		g["boss_counter"] = "PRISM BREAK! +900"
		g["base"] = float(g["base"]) + 900.0
	if (boss == "Tick-Tock Sprinter" or boss == "Freeze-Tag Clock" or boss == "Bell-Ringer Boss") and (pure or quad):
		g["boss_counter"] = "TIME SURGE! +5s"
		add_time(g, 5.0)
	if boss == "Torn-Paper Hole" and (int(g["lines"]) % 3) == 2:
		factor = 0.0
	if ln_idx < geo.size and pure:
		var royals: Array = g["royals"]
		if royals.has(dom_c):
			boost(g,"Repeated pure color",3.0)
			g["mul"] = float(g["mul"]) * 3.0
		royals.append(dom_c)

	var has_dual := false
	var has_moon := false
	for idx in l:
		if b[idx] != null:
			if int(b[idx].get("c2", -1)) >= 0 and int(b[idx].get("c2", -1)) != int(b[idx]["c"]):
				has_dual = true
			if int(b[idx].get("s", -1)) == 1:
				has_moon = true
	var e := {
		"l": l, "ln_idx": ln_idx, "n": line_len, "is_row": ln_idx < geo.size, "row": ln_idx < geo.size,
		"cs": cs, "freq": freq, "max": max_f, "top_count": max_f, "c": dom_c, "top_color": dom_c,
		"unique": unique, "distinct": unique, "factor": factor, "cm": factor,
		"raw": float(line_len) * per_block, "len": line_len, "pure": pure,
		"near_pure": near_pure, "quad": quad, "has_dual": has_dual, "has_moon": has_moon
	}
	g["lines"] = int(g["lines"]) + 1
	CardEffects.emit(g, "line", e)
	var final_cm := maxf(float(e["factor"]), float(e["cm"]))
	var line_pts := roundf(float(e["raw"]) * final_cm)
	g["prev_line_color"] = dom_c
	g["prev_line_idx"] = ln_idx
	g["prev_line_bonus"] = final_cm
	g["last_line"] = line_pts
	g["base"] = float(g["base"]) + line_pts
	var pat_lbl := ("ALL %s" % CardCatalog.COLORS[dom_c].to_upper()) if pure else ("ALL 4 COLORS" if quad else "LINE")
	var line_name := ("Row %d" % (ln_idx+1)) if ln_idx < geo.size else ("Column %d" % (ln_idx+1-geo.size))
	if pure or quad:
		line_name += " • " + pat_lbl.capitalize()
	if final_cm != 1.0:
		line_name += " ×" + str(snappedf(final_cm,0.001))
	credit(g,line_name,line_pts)
	g["patterns"].append([pat_lbl, (per_block / 20.0) * float(e["factor"])])
	for idx in l:
		g["line_cells"][idx] = true
	g["clear_lines"].append({"cells": l, "kind": "pure" if pure else ("quad" if quad else "norm")})
	var cl_line := claim_destroy_cells(g, l)
	record_fx(g, {"kind": "line", "cells": l, "style": "pure" if pure else ("quad" if quad else "norm"), "colors": cl_line["colors"], "specials": cl_line["specials"], "dom_c": dom_c, "step": 0})
	g["prev"] = e
	hit(g, l, 0)

# The receipt is built from the same deltas used by the scoring code.
static func credit(g: Dictionary, label: String, amount: float) -> void:
	if amount == 0 or not g.has("ledger"):
		return
	var ledger: Dictionary = g.ledger
	ledger[label] = float(ledger.get(label,0)) + amount
	g.accounted += amount

static func subtotal(g: Dictionary, label: String) -> void:
	if g.has("ledger"):
		credit(g,label,float(g.base)-float(g.accounted))

static func boost(g: Dictionary, label: String, factor: float) -> void:
	if factor == 1.0 or not g.has("boosts"):
		return
	var boosts: Dictionary = g.boosts
	boosts[label] = float(boosts.get(label,1.0))*factor

static func receipt(g: Dictionary) -> void:
	subtotal(g,"Board bonus")
	var history: Array = g.get("history",[])
	var stickers := []
	for effect in g.card_popups:
		var detail := "%s  %s" % [effect.name,effect.label]
		if not stickers.has(detail):
			stickers.append(detail)
	history.append({"turn":g.moves,"lines":g.multi,"combo":g.combo,"base":g.base,"mult":float(g.mul)+float(g.extra),
		"scale":g.scale,"points":g.points,"total":g.score,"items":g.ledger,"boosts":g.boosts,"stickers":stickers})
	if history.size() > 40:
		history.pop_front()
	g.history = history


static func apply_move(g: Dictionary, k: int, x: int, y: int) -> bool:
	var geo := BoardGeo.get_board(int(g["board"]))
	var tray: Array = g["tray"]
	if k < 0 or k >= tray.size():
		return false
	var p: Variant = tray[k]
	if not is_valid(g, p, x, y):
		return false

	var p_arr: Array = p
	var pos: Array[int] = []
	for a in p_arr:
		pos.append(x + int(a["x"]) + geo.size * (y + int(a["y"])))
	var e := {
		"p": p_arr, "pos": pos, "k": k, "x": x, "y": y,
		"n": p_arr.size(), "w": Pieces.piece_width(p_arr), "h": Pieces.piece_height(p_arr)
	}
	# Reset per-move accumulators
	g["ledger"] = {}
	g["accounted"] = 0.0
	g["boosts"] = {}
	g["base"] = 0.0
	g["mul"] = 1.0
	g["extra"] = 0.0
	g["hits"] = 0
	g["joins"] = 0
	g["pure_joins"] = 0
	g["dual_joins"] = 0
	g["queue"] = []
	g["seen"] = {}
	g["line_cells"] = {}
	g["tally"] = {}
	g["cold"] = {}
	g["lit"] = []
	g["steps"] = []
	g["gone"] = []
	g["patterns"] = []
	g["clear_lines"] = []
	g["royals"] = []
	g["gain"] = 0.0
	g["rocket_row"] = -1
	g["beam"] = -1
	g["bolt_cols"] = []
	g["slashes"] = []
	g["matches"] = 0
	g["moon"] = false
	g["star_hit"] = false
	g["deflected"] = false
	g["boss_counter"] = ""
	g["vault_cracked"] = false
	g["conduit_fired"] = false
	g["frost_broken"] = 0
	g["phase2_now"] = false
	g["event_fired"] = ""
	g["all_clear"] = false
	g["card_popups"] = []
	g["fx_events"] = []
	g["fx_claimed"] = {}
	g["queue_depth"] = {}
	g["cur_depth"] = 0

	g["moves"] = int(g["moves"]) + 1
	if int(g["mode"]) == 1 or int(g["mode"]) == 3:
		g["left"] = int(g["left"]) - 1
	tray[k] = null
	CardEffects.emit(g, "before", e)

	var b: Array = g["b"]
	var warp_pads: Array = g["warp_pads"]
	for j in range(pos.size()):
		var idx := pos[j]
		var a: Dictionary = p_arr[j].duplicate(true)
		var existing: Variant = b[idx]
		if existing != null and int(a.get("h", 0)) > 0 and absi(int(a["h"]) - int(existing.get("h", 0))) == 2:
			a["h"] = 0
			g["joins"] = int(g["joins"]) + 1
			a["other"] = existing
			a["join_h"] = int(p_arr[j]["h"])
			if int(a["c"]) == int(existing["c"]):
				g["pure_joins"] = int(g["pure_joins"]) + 1
				g["base"] = float(g["base"]) + 140.0
				g["mul"] = float(g["mul"]) * 1.35
			else:
				g["dual_joins"] = int(g["dual_joins"]) + 1
				a["c2"] = int(existing["c"])
				g["base"] = float(g["base"]) + 95.0
			if int(g["pilot"]) == 3:
				g["base"] = float(g["base"]) + 100.0
			if int(a["s"]) < 0:
				a["s"] = int(existing["s"])
				a["other"]["s"] = -1
			record_fx(g, {"kind": "fuse", "cell": idx, "c1": int(a["c"]), "c2": int(existing["c"]), "join_h": int(a["join_h"])})
		b[idx] = a
		g["base"] = float(g["base"]) + (5.0 if int(a.get("h", 0)) > 0 else 10.0)
		if warp_pads.size() == 2:
			var wi := warp_pads.find(idx)
			if wi >= 0:
				var partner := int(warp_pads[1 - wi])
				if b[partner] != null:
					b[partner]["c"] = int(a["c"])
					record_fx(g, {"kind": "paint", "origin": idx, "cells": PackedInt32Array([partner]), "color": int(a["c"]), "warp": true})
		for nb in geo.near[idx]:
			if b[nb] != null and (int(b[nb]["c"]) == int(a["c"]) or int(b[nb].get("c2", -1)) == int(a["c"])):
				g["base"] = float(g["base"]) + 5.0
				g["matches"] = int(g["matches"]) + 1

	if int(g.pure_joins) > 0:
		boost(g,"Matching halves",pow(1.35,int(g.pure_joins)))
	credit(g,"Triangle fusion",140.0*g.pure_joins + 95.0*g.dual_joins)
	if int(g.pilot) == 3:
		credit(g,"Omi",100.0*g.joins)
	credit(g,"Matching neighbors",5.0*g.matches)
	subtotal(g,"Placement")
	g["ghost"] = false
	if String(g["boss"]) == "Papier-Mâché Planet":
		g["base"] = float(g["base"]) * (0.5 if p_arr.size() < 4 else 2.0)
	subtotal(g,"Planet size adjustment")
	CardEffects.emit(g, "place", e)

	# Check completed rows & columns
	var full: Array[int] = []
	for ln in range(geo.lines.size()):
		var l: PackedInt32Array = geo.lines[ln]
		if l.size() < 4:
			continue
		var ok := true
		for idx in l:
			if b[idx] == null or int(b[idx].get("h", 0)) != 0:
				ok = false
				break
		if ok:
			full.append(ln)
	g["multi"] = full.size()

	if full.size() > 0:
		g["combo"] = int(g["combo"]) + 1
		if int(g["combo"]) > int(g.get("best_combo", 0)):
			g["best_combo"] = int(g["combo"])
		g["dry"] = 0
		for ln in full:
			clear_line(g, geo.lines[ln], ln)
		var multi_boost := 1.0 + 0.5 * float(full.size() - 1)
		var combo_boost := 1.0 + 0.25 * float(int(g["combo"]) - 1)
		var pilot_boost := 1.2 if (int(g["pilot"]) == 1 and full.size() >= 2) else 1.0
		boost(g,"%d lines together" % full.size(),multi_boost)
		boost(g,"Streak of %d" % int(g.combo),combo_boost)
		boost(g,"Ezra",pilot_boost)
		g["mul"] = float(g["mul"]) * multi_boost * combo_boost * pilot_boost
		if String(g["boss"]) == "Papier-Mâché Planet" and full.size() >= 2:
			g["boss_counter"] = "GRAVITY SLINGSHOT! +800"
			g["base"] = float(g["base"]) + 800.0
		if String(g["boss"]) == "Wind-Up Alarm Clock" and int(g["combo"]) >= 3 and (int(g["combo"]) % 3) == 0:
			g["left"] = int(g["left"]) + 2
			g["boss_counter"] = "TIME LOOP! +2 MOVES"
		CardEffects.emit(g, "clear", e)
		g["charge"] = mini(3, int(g["charge"]) + full.size())
		if int(g["mode"]) == 0: g["help"] = mini(HELP_AT, int(g.get("help", 0)) + full.size())
	else:
		g["dry"] = int(g["dry"]) + 1
		if not bool(g.get("shield_combo", false)) and not bool(g.get("shield", false)):
			g["combo"] = 0
		g["shield_combo"] = false
		g["shield"] = false
		CardEffects.emit(g, "miss", e)

	subtotal(g,"Boss bonus")
	if int(g.get("armed", 0)) > 0:
		var armed_kind := int(g["armed"])
		g["armed"] = 0
		g["charge"] = 0
		# Map armed token (1 = Cardboard Rocket row blast s=15, 2 = Toy UFO column beam s=32)
		var armed_s := 15 if armed_kind == 1 else (32 if armed_kind == 2 else armed_kind)
		var origin := pos[0]
		if b[origin] != null:
			g["cur_depth"] = -1
			trigger_special(g, origin, {"c": int(b[origin]["c"]), "s": armed_s})
			g["cur_depth"] = 0

	# Process blast queue (index-based loop so chain hits append safely with causal depth!)
	var qi := 0
	var queue: Array = g["queue"]
	var armor: Dictionary = g["armor"]
	var q_depth: Dictionary = g["queue_depth"]
	while qi < queue.size():
		var idx := int(queue[qi])
		qi += 1
		var cur_d := int(q_depth.get(idx, 0))
		g["cur_depth"] = cur_d
		var a: Variant = b[idx]
		if a == null:
			continue
		if String(g["boss"]) == "Paper-Ball Tosser" and idx == int(g["meteor_target"]):
			g["deflected"] = true
			g["boss_counter"] = "METEOR DEFLECTED! +1,000"
			g["base"] = float(g["base"]) + 1000.0
			g["meteor_target"] = -1
			record_fx(g, {"kind": "deflect", "cell": idx, "step": cur_d})
		if armor.has(idx):
			armor.erase(idx)
			b[idx]["h"] = 1
			record_fx(g, {"kind": "ice_crack", "cell": idx, "color": int(a["c"]), "step": cur_d})
			g["frost_broken"] = int(g["frost_broken"]) + 1
			if int(g["pilot"]) == 4:
				g["base"] = float(g["base"]) + 150.0
				if int(g["mode"]) == 2:
					add_freeze(g, 1.5)
			if String(g["boss"]) == "Fridge-Box Monster" and int(g["frost_broken"]) == 2:
				var extra_keys := armor.keys().slice(0, 3)
				for fi in extra_keys:
					armor.erase(fi)
					if b[int(fi)] != null:
						b[int(fi)]["h"] = 1
						record_fx(g, {"kind": "ice_crack", "cell": int(fi), "color": int((b[int(fi)] as Dictionary).get("c", 0)), "step": cur_d})
				g["boss_counter"] = "ICEBREAK! +750"
				g["base"] = float(g["base"]) + 750.0
			continue
		if g["star_tiles"].has(idx):
			boost(g,"Star tiles",1.5)
			credit(g,"Star tiles",120)
			g["star_hit"] = true
			g["base"] = float(g["base"]) + 120.0
			g["mul"] = float(g["mul"]) * 1.5
			record_fx(g, {"kind": "sparkle", "cell": idx, "special": 2, "color": int(a["c"]), "boosted": true, "tag": "x1.5", "step": cur_d})
		if g["conduit_tiles"].has(idx):
			g["conduit_fired"] = true
			g["bolt_cols"].append(geo.gx(idx))
			var c_col: PackedInt32Array = geo.lines[geo.size + geo.gx(idx)]
			var cl_cd := claim_destroy_cells(g, c_col)
			record_fx(g, {"kind": "lightning", "origin": idx, "col": geo.gx(idx), "cells": c_col, "colors": cl_cd["colors"], "specials": cl_cd["specials"], "step": cur_d + 1})
			hit(g, c_col, cur_d + 1)
		if g["vault_tiles"].has(idx):
			g["vault_tiles"].erase(idx)
			g["cash"] = int(g["cash"]) + 1
			credit(g,"Vault",200)
			g["vault_cracked"] = true
			g["base"] = float(g["base"]) + 200.0
			record_fx(g, {"kind": "sparkle", "cell": idx, "special": 5, "color": int(a["c"]), "boosted": true, "tag": "+1 CAP!", "step": cur_d})
		var was_burning: bool = (g["cold"] as Dictionary).has(idx) or bool((a as Dictionary).get("burn", false))
		b[idx] = null
		g["gone"].append([idx, int(a["c"]), int(a["s"])])
		g["total_blocks_cleared"] = int(g.get("total_blocks_cleared", 0)) + 1
		if not g["line_cells"].has(idx):
			g["base"] = float(g["base"]) + (40.0 if was_burning else 20.0)
		elif was_burning:
			g["base"] = float(g["base"]) + 20.0
		if was_burning:
			record_fx(g, {"kind": "fire_clear", "cell": idx, "step": cur_d})
		if int(a["s"]) >= 0:
			trigger_special(g, idx, a)
		if a.has("other") and int(a["other"]["s"]) >= 0:
			trigger_special(g, idx, a["other"])

	# Synchronize tile-bound Fire status ("burn") with exact 1-move gameplay bonus duration!
	# 1. Extinguish any surviving block whose prior-move burn bonus has now expired (active layer emits smoke puff; inactive layers expire silently).
	var cur_mv := int(g["moves"])
	for bi in geo.active:
		if b[bi] != null and bool((b[bi] as Dictionary).get("burn", false)):
			if int((b[bi] as Dictionary).get("burn_move", -1)) < cur_mv:
				(b[bi] as Dictionary).erase("burn")
				(b[bi] as Dictionary).erase("burn_move")
				record_fx(g, {"kind": "extinguish", "cell": bi, "step": 0})
	if int(g.get("layers", 1)) > 1:
		var cur_l := int(g.get("layer", 0))
		var lbs: Array = g.get("layer_boards", [])
		for li in range(lbs.size()):
			if li == cur_l:
				continue
			var lb: Array = lbs[li]
			for bi in geo.active:
				if bi < lb.size() and lb[bi] != null and bool((lb[bi] as Dictionary).get("burn", false)):
					if int((lb[bi] as Dictionary).get("burn_move", -1)) < cur_mv:
						(lb[bi] as Dictionary).erase("burn")
						(lb[bi] as Dictionary).erase("burn_move")
	# 2. Ignite surviving blocks in this move's Fire 3x3 ring (lives ON the block dict so it moves with Rotate/Gravity/Layers!).
	for fk in g["cold"].keys():
		var fi := int(fk)
		if fi >= 0 and fi < b.size() and b[fi] != null:
			(b[fi] as Dictionary)["burn"] = true
			(b[fi] as Dictionary)["burn_move"] = cur_mv

	if int(g.pilot) == 4:
		credit(g,"Opi",150.0*g.frost_broken)
	if g.deflected:
		credit(g,"Meteor deflected",1000)
	if String(g.boss) == "Fridge-Box Monster" and int(g.frost_broken)>=2:
		credit(g,"Icebreak",750)
	subtotal(g,"Blast & ice blocks")
	if not g["gone"].is_empty() and occupied(g).is_empty():
		credit(g,"Empty board",1500)
		g["all_clear"] = true
		g["base"] = float(g["base"]) + 1500.0
	if int(g["hits"]) > 1:
		boost(g,"%d specials" % int(g.hits),1.0 + 0.15 * float(int(g.hits)-1))
		g["mul"] = float(g["mul"]) * (1.0 + 0.15 * float(int(g["hits"]) - 1))
		if String(g["boss"]) == "Torn-Paper Hole":
			g["boss_counter"] = "HAWKING BURST! +900"
			g["base"] = float(g["base"]) + 900.0

	CardEffects.emit(g, "end", e)

	# Refill tray when all 3 coasters are empty
	var any_tray := false
	for slot in tray:
		if slot != null:
			any_tray = true
			break
	if not any_tray:
		if String(g["boss"]) == "Paper-Ball Tosser":
			var mt := int(g["meteor_target"])
			if mt < 0 or b[mt] != null:
				mt = CardCatalog.pick_int(g, geo.active)
			if mt >= 0 and b[mt] == null:
				var mc := CardCatalog.rnd(g, CardCatalog.NUM_GEMS)
				b[mt] = make_tile(g, mc)
				record_fx(g, {"kind": "meteor_drop", "cell": mt, "color": mc})
			pick_meteor_target(g)
		deal(g)

	if not String(g["boss_counter"]).is_empty():
		g["boss_counters_hit"] = int(g["boss_counters_hit"]) + 1
		if bool(g["phase2"]):
			g["base"] = float(g["base"]) + 450.0

	# Dynamic Board Events every 4 moves
	var ev := String(g["event"])
	if not ev.is_empty() and int(g["moves"]) > 0 and (int(g["moves"]) % 4) == 0:
		_trigger_board_event(g, geo, ev)

	# Compute final move points (64-bit int safe across all 10+ stages)
	var scale_v := int(g["scale"])
	var pts := maxi(1, int(round(float(g["base"]) * (float(g["mul"]) + float(g["extra"]))))) * scale_v
	g["points"] = pts
	g["score"] = int(g["score"]) + pts
	receipt(g)
	if pts > int(g["best_move"]):
		g["best_move"] = pts
	g["last_move"] = float(g["elapsed"])
	if int(g["multi"]) > 0:
		g["last_clear"] = float(g["elapsed"])

	# Boss Finale Phase 2 Overdrive at 50% target
	if not String(g["boss"]).is_empty() and not bool(g["phase2"]) and ((int(g["level"]) % 10) == 0 or (int(g["mode"]) == 3 and int(g["level"]) == 5)):
		var tgt := int(g.get("target", 0))
		if tgt > 0 and int(g["score"]) * 2 >= tgt:
			g["phase2"] = true
			g["phase2_now"] = true
			var pr := {"r": CardCatalog.hash_str("%d|p2" % int(g["r"]))}
			var open_cells: Array = []
			for i in geo.active:
				if b[i] == null:
					open_cells.append(i)
			if not open_cells.is_empty():
				var i1: int = CardCatalog.pick(pr, open_cells)
				g["star_tiles"].append(i1)
				open_cells.erase(i1)
			if not open_cells.is_empty():
				var i2: int = CardCatalog.pick(pr, open_cells)
				g["conduit_tiles"].append(i2)

	sync_active_layer(g)
	return true

static func _trigger_board_event(g: Dictionary, geo: BoardGeo, ev: String) -> void:
	var b: Array = g["b"]
	var armor: Dictionary = g["armor"]
	if ev == "Solar Wind":
		var rows: Array = []
		for ry in range(geo.size):
			var row: PackedInt32Array = geo.lines[ry]
			var has_blk := false
			var has_emp := false
			for i in row:
				if b[i] != null and not armor.has(i): has_blk = true
				elif b[i] == null: has_emp = true
			if has_blk and has_emp:
				rows.append(row)
		if not rows.is_empty():
			var row: PackedInt32Array = CardCatalog.pick(g, rows)
			var mlist: Array = []
			for k in range(row.size() - 2, -1, -1):
				var a := row[k]
				var bn := row[k + 1]
				if b[a] != null and not armor.has(a) and b[bn] == null:
					mlist.append([a, bn, int((b[a] as Dictionary).get("c", 0))])
					b[bn] = b[a]
					b[a] = null
			if not mlist.is_empty():
				record_fx(g, {"kind": "slide", "style": "wind", "moves": mlist})
			g["event_fired"] = "SOLAR WIND SHIFT!"
	elif ev == "Crystal Bloom":
		var open_cells: Array = []
		for i in geo.active:
			if b[i] == null and not g["star_tiles"].has(i) and not g["conduit_tiles"].has(i) and not g["vault_tiles"].has(i):
				open_cells.append(i)
		if not open_cells.is_empty():
			var idx: int = CardCatalog.pick(g, open_cells)
			if CardCatalog.rnd(g, 2) == 0:
				g["star_tiles"].append(idx)
			else:
				g["conduit_tiles"].append(idx)
			g["event_fired"] = "CRYSTAL BLOOM!"
	elif ev == "Gravity Pull":
		var moved := 0
		var mlist: Array = []
		for y0 in range(geo.size - 2, -1, -1):
			for x0 in range(geo.size):
				if moved >= 5:
					break
				var a := y0 * geo.size + x0
				var bn := (y0 + 1) * geo.size + x0
				if geo.mask[a] == 1 and geo.mask[bn] == 1 and b[a] != null and not armor.has(a) and b[bn] == null:
					mlist.append([a, bn, int((b[a] as Dictionary).get("c", 0))])
					b[bn] = b[a]
					b[a] = null
					moved += 1
		if moved > 0:
			record_fx(g, {"kind": "slide", "style": "gravity", "moves": mlist})
			g["event_fired"] = "GRAVITY PULL!"

static func use_wild_spark(g: Dictionary) -> int:
	if int(g.get("wild_sparks", 0)) <= 0:
		return 0
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var plain: Array[int] = []
	for i in geo.active:
		if b[i] != null and int(b[i].get("s", -1)) < 0:
			plain.append(i)
	if plain.is_empty():
		return 0
	var count := maxi(1, int(ceil(float(plain.size()) * 0.20)))
	var changed := 0
	var sparked: Array[int] = []
	for _k in range(count):
		if plain.is_empty():
			break
		var pick_i := CardCatalog.rnd(g, plain.size())
		var idx := plain[pick_i]
		plain.remove_at(pick_i)
		b[idx]["s"] = CardCatalog.rnd(g, CardCatalog.SPECIAL_NAMES.size())
		sparked.append(idx)
		changed += 1
	g["wild_sparks"] = int(g["wild_sparks"]) - 1
	g["fx_events"] = [{"kind": "wild_spark", "cells": PackedInt32Array(sparked)}]
	sync_active_layer(g)
	return changed

static func use_mirror_tray(g: Dictionary, slot: int) -> bool:
	if not bool(g.get("can_mirror", false)) or bool(g.get("mirror_used", false)):
		return false
	var tray: Array = g.get("tray", [])
	if slot < 0 or slot >= tray.size() or tray[slot] == null:
		return false
	tray[slot] = Pieces.mirror_piece(tray[slot])
	g["mirror_used"] = true
	return true
