class_name Levels
## Level recipes. Every puzzle is solved by code before a child sees it.
## s starts, d pieces on the track, c how many pieces, hi biggest number,
## takes smallest number of pieces needed, minus: must take away, ten: must cross 10.
const NUM := [
	{s = [1], d = [1, 2], c = 3, hi = 5, takes = 1},
	{s = [1], d = [1, 2, 3], c = 3, hi = 10, takes = 1},
	{s = [1], d = [1, 2, 3, 4], c = 4, hi = 10, takes = 2},
	{s = [2, 3, 4], d = [1, 2, 3, -1, -2], c = 4, hi = 10, takes = 1, minus = true},
	{s = [5, 6, 7], d = [1, 2, 3, -1, -2, -3], c = 4, hi = 10, takes = 2, minus = true},
	{s = [8, 9, 10], d = [1, 2, -2, -3, -4], c = 5, hi = 10, takes = 2, minus = true},
	{s = [1], d = [2, 3, 4, 5, 10], c = 4, hi = 20, takes = 2, ten = true},
	{s = [6, 7, 8], d = [2, 3, 4, 5], c = 4, hi = 20, takes = 1, ten = true},
	{s = [7, 8, 9], d = [2, 3, 4, 5, 6], c = 4, hi = 20, takes = 2, ten = true},
	{s = [4, 5, 6], d = [5, 6, 7, 8, 3], c = 5, hi = 20, takes = 2, ten = true},
	{s = [1, 2], d = [6, 7, 8, 9, 3], c = 5, hi = 20, takes = 2, ten = true},
	{s = [1, 3, 5], d = [2, 4, 6, 8, 9, 3], c = 5, hi = 20, takes = 3, ten = true},
	{s = [20], d = [-1, -2, -3, -4, -5], c = 4, hi = 20, takes = 2, minus = true},
	{s = [13, 14, 15], d = [-2, -3, -4, -5, -6], c = 4, hi = 20, takes = 1, minus = true, ten = true},
	{s = [11, 12, 13], d = [3, 4, 5, -2, -3], c = 4, hi = 20, takes = 2, minus = true},
	{s = [6, 7, 8], d = [6, 7, 8, -2, -3, -4], c = 5, hi = 20, takes = 2, minus = true, ten = true},
	{s = [14, 15, 16], d = [4, 5, -6, -7, -8, -9], c = 5, hi = 20, takes = 2, minus = true, ten = true},
	{s = [1], d = [9, 8, 7, 6, -3, -4, -5], c = 6, hi = 20, takes = 3, minus = true, ten = true},
]
## Clocks: s are starting minutes. inside: stay in the hour. over: the answer is in a different hour.
const CLOCK := [
	{s = [0], d = [5, 10], c = 3, takes = 1, inside = true},
	{s = [0], d = [15, 30], c = 3, takes = 1, inside = true},
	{s = [0, 5, 10], d = [5, 10, 20], c = 4, takes = 2, inside = true},
	{s = [0, 15], d = [5, 10, 15, 30], c = 4, takes = 2, inside = true},
	{s = [30, 40], d = [5, 10, -5, -10], c = 4, takes = 1, minus = true, inside = true},
	{s = [45, 50, 55], d = [-5, -10, -15, -20, 5], c = 4, takes = 2, minus = true, inside = true},
	{s = [50, 55], d = [5, 10], c = 3, takes = 1, over = true},
	{s = [45, 30], d = [15, 30], c = 3, takes = 1, over = true},
	{s = [40, 50], d = [10, 20, 30], c = 4, takes = 2, over = true},
	{s = [0, 30], d = [60, 30], c = 4, takes = 2, over = true},
	{s = [35, 45, 55], d = [5, 10, 15, 20, 30], c = 4, takes = 2, over = true},
	{s = [15, 30, 45], d = [60, 15, 30, 10], c = 5, takes = 3, over = true},
	{s = [5, 10], d = [-10, -20, -5], c = 3, takes = 1, minus = true, over = true},
	{s = [0, 15], d = [-15, -30], c = 4, takes = 2, minus = true, over = true},
	{s = [0, 30], d = [-60, -30, 30], c = 4, takes = 2, minus = true, over = true},
	{s = [50, 10], d = [20, 30, -5, -10], c = 4, takes = 2, minus = true, over = true},
	{s = [20, 40], d = [60, -15, -20, 30], c = 5, takes = 2, minus = true, over = true},
	{s = [25, 35, 55], d = [60, -60, 20, 15, -10, -5], c = 6, takes = 3, minus = true, over = true},
]

static func recipe(mode: String, level: int) -> Dictionary:
	return (NUM if mode == "num" else CLOCK)[level - 1]

## Walk the track taking the pieces in mask. Returns the final value, or -1 if one would not fit.
static func walk(value: int, items: Array, mask: int, lo: int, hi: int) -> int:
	for i in items.size():
		if mask & (1 << i):
			value += items[i]
			if value < lo or value > hi: return -1
	return value

static func count_bits(m: int) -> int:
	var n := 0
	while m:
		n += m & 1
		m >>= 1
	return n

## Fewest pieces that land exactly on the target, as a mask. 0 when it cannot be done.
static func solve(value: int, items: Array, target: int, lo: int, hi: int) -> int:
	var best := 0
	for m in range(1, 1 << items.size()):
		if walk(value, items, m, lo, hi) == target and (best == 0 or count_bits(m) < count_bits(best)):
			best = m
	return best

## What happens if a child never jumps: pieces that do not fit bounce off.
static func grab_all(value: int, items: Array, lo: int, hi: int) -> int:
	for d in items:
		if value + d >= lo and value + d <= hi: value += d
	return value

static func pick(rng: RandomNumberGenerator, a: Array) -> int:
	return a[rng.randi() % a.size()]

static func make(mode: String, level: int, salt := 0) -> Dictionary:
	var r := recipe(mode, level)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s-%d-%d" % [mode, level, salt])
	for attempt in 3000:
		var lo := 0
		var hi: int = r.get("hi", 0)
		var start := pick(rng, r.s)
		if mode == "clock":
			var hour := rng.randi_range(3, 9)
			start += hour * 60
			lo = hour * 60 if r.has("inside") else 60
			hi = hour * 60 + 59 if r.has("inside") else 779
		var items: Array = []
		for i in int(r.c): items.append(pick(rng, r.d))
		var goals := {}
		for m in range(1, 1 << items.size()):
			var v := walk(start, items, m, lo, hi)
			if v >= 0:
				if not goals.has(v): goals[v] = []
				goals[v].append(m)
		var all := grab_all(start, items, lo, hi)
		var good: Array = []
		for v in goals:
			if v == start or v == all or v == 0: continue
			if r.has("over") and v / 60 == start / 60: continue
			if r.has("ten") and (v > 10) == (start > 10): continue
			var ok := true
			for m in goals[v]:
				if count_bits(m) < r.takes: ok = false
				if r.has("minus"):
					var has_minus := false
					for i in items.size():
						if m & (1 << i) and items[i] < 0: has_minus = true
					if not has_minus: ok = false
			if ok: good.append(v)
		if not good.is_empty():
			good.sort()
			return {start = start, items = items, target = pick(rng, good), lo = lo, hi = hi}
	push_error("No puzzle for %s %d" % [mode, level])
	return {}

## A short extra stretch after a miss. It always has a way to land on the target.
static func fix(mode: String, level: int, value: int, target: int, lo: int, hi: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	for d in recipe(mode, level).d:
		for s in [d, -d]:
			if not pool.has(s): pool.append(s)
	for size in [3, 4]:
		for attempt in 800:
			var items: Array = []
			for i in size: items.append(pick(rng, pool))
			if solve(value, items, target, lo, hi) and grab_all(value, items, lo, hi) != target:
				return items
	# Far away: walk toward the target in the biggest steps that fit
	var out: Array = []
	var steps := [60, 30, 20, 15, 10, 5] if mode == "clock" else [10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
	var left := absi(target - value)
	for s in steps:
		while left >= s:
			out.append(s * signi(target - value))
			left -= s
	return out

static func show(mode: String, v: int) -> String:
	if mode == "num": return str(v)
	var h := (v / 60) % 12
	return "%d:%02d" % [h if h else 12, v % 60]
