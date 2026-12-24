class_name Puzzles
## Physics puzzle recipes: six Balance, six Stack, six Launch, then six mixed.
## goal: range for the target, tray: blocks to choose from, top: biggest block, takes: fewest blocks needed,
## left: blocks already on the left pan, fixed: blocks already placed, minus: must use a take-away piece.
const LIST := [
	{kind = "balance", goal = [2, 5], tray = 3, top = 5, takes = 1},
	{kind = "balance", goal = [5, 8], tray = 4, top = 6, takes = 2},
	{kind = "balance", goal = [6, 10], tray = 4, top = 7, takes = 2, left = 2},
	{kind = "balance", goal = [6, 10], tray = 4, top = 7, takes = 1, fixed = 1, left = 1},
	{kind = "balance", goal = [11, 15], tray = 5, top = 8, takes = 2, fixed = 1, left = 2},
	{kind = "balance", goal = [14, 20], tray = 5, top = 9, takes = 3, left = 2},
	{kind = "stack", goal = [4, 6], tray = 3, top = 4, takes = 2},
	{kind = "stack", goal = [7, 10], tray = 4, top = 6, takes = 2},
	{kind = "stack", goal = [8, 10], tray = 4, top = 6, takes = 2, fixed = 1},
	{kind = "stack", goal = [11, 14], tray = 5, top = 8, takes = 2},
	{kind = "stack", goal = [12, 16], tray = 5, top = 8, takes = 2, fixed = 1},
	{kind = "stack", goal = [15, 20], tray = 5, top = 9, takes = 3},
	{kind = "launch", goal = [4, 7], tray = 3, top = 5, takes = 2},
	{kind = "launch", goal = [7, 10], tray = 4, top = 6, takes = 2, high = true},
	{kind = "launch", goal = [9, 12], tray = 4, top = 7, takes = 2, wall = true},
	{kind = "launch", goal = [5, 10], tray = 4, top = 9, takes = 2, minus = true},
	{kind = "launch", goal = [12, 16], tray = 5, top = 9, takes = 2, high = true, wall = true},
	{kind = "launch", goal = [9, 15], tray = 5, top = 9, takes = 3, minus = true, wall = true},
	{kind = "balance", goal = [4, 9], tray = 4, top = 9, takes = 2, minus = true, left = 1},
	{kind = "stack", goal = [40, 70], tray = 4, top = 30, takes = 2, tens = 10},
	{kind = "launch", goal = [10, 18], tray = 5, top = 9, takes = 3, high = true},
	{kind = "balance", goal = [10, 18], tray = 5, top = 9, takes = 3, minus = true, left = 2},
	{kind = "stack", goal = [35, 80], tray = 5, top = 30, takes = 3, tens = 5},
	{kind = "launch", goal = [10, 18], tray = 6, top = 9, takes = 3, minus = true, high = true, wall = true},
]

static func total(a: Array) -> int:
	var n := 0
	for v in a: n += v
	return n

static func sum_of(a: Array, mask: int) -> int:
	var n := 0
	for i in a.size(): if mask & (1 << i): n += a[i]
	return n

## Fewest pieces that make need and include everything in keep. 0 when there is no way.
static func solve(tray: Array, need: int, keep := 0) -> int:
	var best := 0
	for m in range(1, 1 << tray.size()):
		if m & keep == keep and sum_of(tray, m) == need and (best == 0 or Levels.count_bits(m) < Levels.count_bits(best)): best = m
	return best

static func split(rng: RandomNumberGenerator, n: int, parts: int) -> Array:
	if parts <= 1: return [n]
	var a := rng.randi_range(maxi(1, n - 9), mini(9, n - 1)) if n > 2 else 1
	return [a, n - a]

static func make(level: int, salt := 0) -> Dictionary:
	var r: Dictionary = LIST[level - 1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("puz-%d-%d" % [level, salt])
	var step: int = r.get("tens", 1)
	for attempt in 6000:
		var goal: int = rng.randi_range(r.goal[0] / step, r.goal[1] / step) * step
		var fixed: Array = []
		if r.has("fixed"): fixed = [rng.randi_range(1, mini(6, goal - r.takes))]
		var need := goal - total(fixed)
		var tray: Array = []
		for i in int(r.tray): tray.append(rng.randi_range(1, r.top / step) * step)
		if r.has("minus"):
			tray[0] = -rng.randi_range(1, 5)
			if r.tray > 5: tray[1] = -rng.randi_range(1, 5)
		var fewest := 99
		var ways := 0
		var ok := true
		for m in range(1, 1 << tray.size()):
			if sum_of(tray, m) != need: continue
			ways += 1
			fewest = mini(fewest, Levels.count_bits(m))
			if r.has("minus"):
				var used := false
				for i in tray.size(): if m & (1 << i) and tray[i] < 0: used = true
				if not used: ok = false
		if not ok or ways == 0 or ways > 4 or fewest != r.takes or total(tray) == need: continue
		# Mix the tray so take-away pieces are not always first
		for i in range(tray.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t: int = tray[i]
			tray[i] = tray[j]
			tray[j] = t
		return {kind = r.kind, goal = goal, need = need, fixed = fixed, tray = tray, left = split(rng, goal, r.get("left", 1)) if r.kind == "balance" else [], high = r.has("high"), wall = r.has("wall"), step = step}
	push_error("No puzzle %d" % level)
	return {}
