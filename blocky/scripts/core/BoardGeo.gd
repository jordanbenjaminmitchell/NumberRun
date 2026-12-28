class_name BoardGeo
extends RefCounted

## All 20 shaped board geometries (10x10 to 14x14) for Blocky Blaster v5.0.
## Each board provides precomputed active cells, row/column lines, orthogonal neighbors,
## edge masks, corners, and center coordinates for fast deterministic simulation.

var id: int = 0
var name: String = "Classic Orbit"
var size: int = 10
var mask: PackedByteArray = PackedByteArray()
var active: PackedInt32Array = PackedInt32Array()
var lines: Array = []          # Array[PackedInt32Array] (first `size` rows, then `size` cols)
var near: Array = []           # Array[PackedInt32Array] per cell
var edge_mask: PackedByteArray = PackedByteArray()
var corners: PackedInt32Array = PackedInt32Array()
var center: int = 0
var center4: PackedInt32Array = PackedInt32Array()

static var _cache: Array = []

static func get_all() -> Array:
	if _cache.is_empty():
		_build_all()
	return _cache

static func get_board(board_id: int) -> BoardGeo:
	var all_boards := get_all()
	if board_id < 0 or board_id >= all_boards.size():
		return all_boards[0]
	return all_boards[board_id]

static func count() -> int:
	return get_all().size()

static func _build_all() -> void:
	var specs: Array = [
		["Classic Orbit", 10, func(_x: int, _y: int) -> bool: return true],
		["Cosmic X", 14, func(x: int, y: int) -> bool: return absi(x - y) <= 2 or absi(x + y - 13) <= 2],
		["Star Pyramid", 14, func(x: int, y: int) -> bool: return y >= 2 and y <= 13 and absf(float(x) - 6.5) <= (float(y - 1) * 0.46 + 1.15)],
		["Diamond Core", 14, func(x: int, y: int) -> bool: return absf(float(x) - 6.5) + absf(float(y) - 6.5) <= 7.0 and x >= 1 and x <= 12 and y >= 1 and y <= 12],
		["Nebula Cross", 12, func(x: int, y: int) -> bool: return (x >= 3 and x <= 8) or (y >= 3 and y <= 8)],
		["Time Hourglass", 12, func(x: int, y: int) -> bool: return absf(float(x) - 5.5) <= absf(float(y) - 5.5) + 1.6],
		["Saturn Ring", 11, func(x: int, y: int) -> bool: return not (x >= 4 and x <= 6 and y >= 4 and y <= 6)],
		["Octagon Deck", 11, func(x: int, y: int) -> bool: return absi(x - 5) + absi(y - 5) <= 8],
		["Twin Bridges", 12, func(x: int, y: int) -> bool: return x <= 2 or x >= 9 or (y >= 2 and y <= 4) or (y >= 7 and y <= 9)],
		["Crescent Moon", 14, func(x: int, y: int) -> bool: return Vector2(x - 6.5, y - 6.5).length() <= 6.8 and Vector2(x - 10.2, y - 6.5).length() >= 4.3],
		["Starship Bow", 14, func(x: int, y: int) -> bool: return y >= 1 and y <= 12 and absf(float(x) - 6.5) <= float(y) * 0.58 + 1.3 and (y <= 9 or absf(float(x) - 6.5) >= 2.2)],
		["Orbit Donut", 13, func(x: int, y: int) -> bool: return Vector2(x - 6.0, y - 6.0).length() <= 6.25 and Vector2(x - 6.0, y - 6.0).length() >= 2.15],
		["Butterfly Wings", 13, func(x: int, y: int) -> bool: return absf(float(y) - 6.0) <= absf(float(x) - 6.0) * 0.78 + 1.85],
		["Asteroid Belt", 14, func(x: int, y: int) -> bool: return absf(float(x - y)) <= 4.2 and x + y >= 2 and x + y <= 24],
		["Crown Nebula", 12, func(x: int, y: int) -> bool: return y >= 5 or (x <= 2 and y >= 1) or (x >= 9 and y >= 1) or (x >= 4 and x <= 7 and y >= 2)],
		["Twin Moons", 14, func(x: int, y: int) -> bool: return Vector2(x - 4.0, y - 6.5).length() <= 4.15 or Vector2(x - 9.0, y - 6.5).length() <= 4.15],
		["Rocket Pad", 13, func(x: int, y: int) -> bool: return (x >= 3 and x <= 9 and y >= 2 and y <= 11) or (x >= 4 and x <= 8 and y == 1) or (x >= 5 and x <= 7 and y == 0) or (y >= 9 and y <= 12 and (x <= 2 or x >= 10))],
		["Clover Cluster", 12, func(x: int, y: int) -> bool: return Vector2(x - 3.5, y - 3.5).length() <= 3.4 or Vector2(x - 7.5, y - 3.5).length() <= 3.4 or Vector2(x - 3.5, y - 7.5).length() <= 3.4 or Vector2(x - 7.5, y - 7.5).length() <= 3.4],
		["Solar Shield", 12, func(x: int, y: int) -> bool: return y >= 1 and y <= 11 and (y <= 6 or absf(float(x) - 5.5) <= 11.2 - float(y) + 0.8) and not (y == 1 and (x == 0 or x == 11))],
		["Galaxy Spiral", 12, func(x: int, y: int) -> bool: return (y <= 2 and x <= 8) or (y >= 9 and x >= 3) or (x >= 3 and x <= 8 and y >= 3 and y <= 8) or (x <= 2 and y >= 3 and y <= 7) or (x >= 9 and y >= 4 and y <= 8)],
		# Small ones with big squares, for Kids Adventure. Their floors come from tools/floors.py.
		["Little Box", 8, func(_x: int, _y: int) -> bool: return true],
		["Little House", 9, func(x: int, y: int) -> bool: return y >= 4 or absi(x - 4) <= y + 1],
		["Little Heart", 9, func(x: int, y: int) -> bool: return (y > 0 or not x in [0, 4, 8]) and absi(x - 4) <= 9 - y and (y < 8 or absi(x - 4) <= 1)],
		["Little Cross", 9, func(x: int, y: int) -> bool: return (x >= 2 and x <= 6) or (y >= 2 and y <= 6)],
		["Middle Box", 9, func(_x: int, _y: int) -> bool: return true]
	]
	_cache.clear()
	for i in range(specs.size()):
		var spec: Array = specs[i]
		_cache.append(_build_geo(i, spec[0], spec[1], spec[2]))

static func _build_geo(board_id: int, board_name: String, s: int, pred: Callable) -> BoardGeo:
	var geo := BoardGeo.new()
	geo.id = board_id
	geo.name = board_name
	geo.size = s
	var total := s * s
	geo.mask.resize(total)
	geo.edge_mask.resize(total)
	var act: Array[int] = []
	for i in range(total):
		var ok: bool = pred.call(i % s, i / s)
		geo.mask[i] = 1 if ok else 0
		if ok:
			act.append(i)
	geo.active = PackedInt32Array(act)

	# Row lines (0..s-1), then Column lines (s..2*s-1)
	for y in range(s):
		var row: Array[int] = []
		for x in range(s):
			var idx := y * s + x
			if geo.mask[idx] == 1:
				row.append(idx)
		geo.lines.append(PackedInt32Array(row))
	for x in range(s):
		var col: Array[int] = []
		for y in range(s):
			var idx := y * s + x
			if geo.mask[idx] == 1:
				col.append(idx)
		geo.lines.append(PackedInt32Array(col))

	# Orthogonal neighbors & edge mask
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for i in range(total):
		if geo.mask[i] == 0:
			geo.near.append(PackedInt32Array())
			geo.edge_mask[i] = 0
			continue
		var x := i % s
		var y := i / s
		var nb: Array[int] = []
		for d in dirs:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx >= 0 and nx < s and ny >= 0 and ny < s and geo.mask[ny * s + nx] == 1:
				nb.append(ny * s + nx)
		geo.near.append(PackedInt32Array(nb))
		geo.edge_mask[i] = 1 if nb.size() < 4 else 0

	# Nearest active cell to each board corner
	var corner_targets := [Vector2(0, 0), Vector2(s - 1, 0), Vector2(0, s - 1), Vector2(s - 1, s - 1)]
	var corner_set: Array[int] = []
	for t in corner_targets:
		var best_c := act[0]
		var best_d := 1e9
		for idx in act:
			var d := Vector2(idx % s, idx / s).distance_to(t)
			if d < best_d:
				best_d = d
				best_c = idx
		if not corner_set.has(best_c):
			corner_set.append(best_c)
	geo.corners = PackedInt32Array(corner_set)

	# Center & center4
	var mid := Vector2(float(s - 1) * 0.5, float(s - 1) * 0.5)
	var sorted_act := act.duplicate()
	sorted_act.sort_custom(func(a: int, b: int) -> bool:
		return Vector2(a % s, a / s).distance_to(mid) < Vector2(b % s, b / s).distance_to(mid)
	)
	geo.center = sorted_act[0]
	geo.center4 = PackedInt32Array(sorted_act.slice(0, mini(4, sorted_act.size())))
	return geo

func gx(i: int) -> int:
	return i % size

func gy(i: int) -> int:
	return i / size

func dist(i: int, j: int) -> int:
	return absi(gx(i) - gx(j)) + absi(gy(i) - gy(j))

func is_edge(i: int) -> bool:
	return i >= 0 and i < edge_mask.size() and edge_mask[i] == 1

func reflect(i: int) -> int:
	var r := size * size - 1 - i
	if r >= 0 and r < mask.size() and mask[r] == 1:
		return r
	return i

func ring(i: int, radius: int = 1) -> PackedInt32Array:
	var cx := gx(i)
	var cy := gy(i)
	var out: Array[int] = []
	for j in active:
		if maxi(absi(gx(j) - cx), absi(gy(j) - cy)) <= radius:
			out.append(j)
	return PackedInt32Array(out)
