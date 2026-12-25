class_name Pieces
extends RefCounted

## Polyomino and diagonal triangle wedge piece library with rotation & mirroring.
## Each block entry is a Dictionary: {"x": int, "y": int, "h": int, "c": int, "s": int}
## where h=0 is a full cube and h=1..4 are diagonal half-triangle orientations.

static var _shapes: Array = []
static var _wedges: Array = []

static func get_shapes() -> Array:
	if _shapes.is_empty():
		_init_library()
	return _shapes

static func get_wedges() -> Array:
	if _wedges.is_empty():
		_init_library()
	return _wedges

static func normalize_piece(p: Array) -> Array:
	if p.is_empty():
		return []
	var min_x := 999
	var min_y := 999
	for a in p:
		if int(a["x"]) < min_x:
			min_x = int(a["x"])
		if int(a["y"]) < min_y:
			min_y = int(a["y"])
	var out: Array = []
	for a in p:
		var d: Dictionary = a.duplicate(true)
		d["x"] = int(a["x"]) - min_x
		d["y"] = int(a["y"]) - min_y
		out.append(d)
	return out

static func rotate_piece(p: Array) -> Array:
	var out: Array = []
	for a in p:
		var d: Dictionary = a.duplicate(true)
		d["x"] = -int(a["y"])
		d["y"] = int(a["x"])
		var h := int(a.get("h", 0))
		d["h"] = (h % 4) + 1 if h > 0 else 0
		out.append(d)
	return normalize_piece(out)

static func mirror_piece(p: Array) -> Array:
	const FLIP_H := [0, 2, 1, 4, 3]
	var out: Array = []
	for a in p:
		var d: Dictionary = a.duplicate(true)
		d["x"] = -int(a["x"])
		d["h"] = FLIP_H[int(a.get("h", 0))]
		out.append(d)
	return normalize_piece(out)

static func piece_width(p: Array) -> int:
	var m := 0
	for a in p:
		m = maxi(m, int(a["x"]))
	return m + 1

static func piece_height(p: Array) -> int:
	var m := 0
	for a in p:
		m = maxi(m, int(a["y"]))
	return m + 1

static func _shape_key(p: Array) -> String:
	var vals: Array[int] = []
	for a in p:
		vals.append(int(a["x"]) + 10 * int(a["y"]))
	vals.sort()
	var parts: PackedStringArray = PackedStringArray()
	for v in vals:
		parts.append(str(v))
	return ",".join(parts)

static func _init_library() -> void:
	_shapes.clear()
	_wedges.clear()
	var seen := {}
	var codes := "1 11 111 11/1 11/11 1111 111/01 111/1 11/011 11111 111/101 111/11 111/001/001 010/111/010 111/111 111/010/111 111/101/111 111/111/111 11/011/001 011/11/01 1111/01 111/01/01 11/01/011 1111/0011 11/11/11/1 1111/1111 01/111/1 111/001/011 11/01/01/011".split(" ")
	for code in codes:
		var rows := code.split("/")
		var p: Array = []
		for y in range(rows.size()):
			var row_str: String = rows[y]
			for x in range(row_str.length()):
				if row_str[x] == "1":
					p.append({"x": x, "y": y, "h": 0})
		p = normalize_piece(p)
		for _rot in range(4):
			var key := _shape_key(p)
			if not seen.has(key):
				seen[key] = true
				_shapes.append(p)
			p = rotate_piece(p)

	var wedge_patterns := [
		[[0, 0, 0], [1, 0, 1]],
		[[0, 0, 0], [1, 0, 4], [0, 1, 2]],
		[[0, 0, 0], [1, 0, 0], [2, 0, 1]],
		[[0, 0, 2], [1, 0, 0], [1, 1, 1]]
	]
	for pat in wedge_patterns:
		var wp: Array = []
		for item in pat:
			wp.append({"x": item[0], "y": item[1], "h": item[2]})
		for _k in range(4):
			_wedges.append(wp)
			wp = rotate_piece(wp)
