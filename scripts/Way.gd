class_name Way
## Picks the next stop on a player's own path, from what they have shown so far.
## Every level sits on one scale: 0 to 4 is kindergarten, 4 to 8 is grade 1 and 8 to 12 is grade 2.
## Each player has a place on that scale for each strand. It moves up with stars and down after a hard time.
const STRANDS := ["number", "add", "shape", "read"]
const STRAND_NAMES := {number = "Counting and place value", add = "Adding and taking away", shape = "Shapes, time and measuring", read = "Letters and reading"}
## Where the six levels of every place sit: from the first to the last, or all six.
const BANDS := {
	count = [["number", 0.0, 3.0], ["number", 0.4, 3.2], ["number", 0.8, 3.6], ["number", 1.5, 5.3], ["number", 3.0, 5.6], ["number", 4.6, 9.6]],
	big = [["number", 5.0, 6.8], ["number", 5.6, 7.6], ["number", 8.0, 9.4], ["shape", 8.0, 9.8]],
	thou = [["number", 8.3, 10.6], ["add", 8.8, 11.6], ["shape", 8.6, 10.8], ["number", 5.2, 8.6]],
	num = [["add", 1.5, 4.0], ["add", 4.2, 5.8], ["add", 5.4, 7.0], ["add", 6.2, 7.8]],
	lab = [["add", 1.8, 4.0], ["add", 2.6, 8.4], ["add", 4.8, 7.2], ["add", 8.0, 9.2], ["add", 4.6, 7.0], ["add", 4.4, 6.6]],
	story = [["add", 2.4, 9.0], ["shape", 8.0, 10.4]],
	puz = [["add", 5.0, 6.6], ["add", 5.4, 7.0], ["add", 6.0, 7.6], ["add", 6.8, 8.0]],
	times = [["add", 8.2, 9.2], ["add", 8.6, 9.8], ["add", 9.0, 10.4], ["add", 9.8, 11.8]],
	spot = [["shape", 0.0, 1.8], ["shape", 1.8, 3.2, 4.2, 4.5, 7.6, 8.6], ["shape", 2.6, 5.8], ["shape", 2.4, 9.0], ["shape", 8.0, 9.4]],
	meas = [["shape", 4.6, 8.0], ["shape", 1.2, 3.8], ["shape", 2.4, 4.4], ["shape", 6.0, 8.4], ["shape", 6.0, 10.0], ["shape", 0.6, 3.0], ["shape", 4.2, 5.8], ["shape", 8.2, 10.6]],
	clock = [["shape", 4.8, 6.6], ["shape", 6.8, 8.6], ["shape", 8.4, 10.0], ["shape", 8.0, 9.0], ["shape", 8.0, 9.6]],
	frac = [["shape", 5.0, 8.0], ["shape", 1.4, 4.4], ["shape", 4.4, 7.0], ["shape", 8.2, 10.4], ["shape", 9.6, 11.8]],
	abc = [["read", 0.0, 2.8], ["read", 0.3, 3.2]],
	ear = [["read", 0.6, 1.4, 2.0, 2.8, 3.4, 4.6], ["read", 1.2, 3.8], ["read", 1.0, 1.5, 2.2, 4.6, 5.0, 5.4]],
	word = [["read", 2.6, 3.4, 4.4, 5.2, 6.2, 7.6], ["read", 2.8, 3.5, 3.9, 5.4, 6.4, 7.0], ["read", 1.8, 3.2, 5.0, 6.0, 8.4, 9.6], ["read", 1.6, 2.4, 3.2, 5.6, 6.6, 7.8]],
	tale = [["read", 2.4, 3.2, 3.8, 5.2, 6.2, 6.8], ["read", 2.2, 2.8, 3.4, 4.6, 5.4, 6.6], ["read", 1.4, 3.0, 5.0, 6.4, 8.4, 9.4], ["read", 1.8, 2.6, 4.2, 5.6, 8.2, 9.8]]}
## A path comes in trips of five stops: new math, some practice, a break in another game, new reading, and a big one.
const KINDS := ["new", "again", "break", "new", "big"]
const LEG := 5
const TOP := 12.0
## The three places to begin.
const STARTS := {little = {number = 0.2, add = 1.2, shape = 0.2, read = 0.2}, middle = {number = 4.0, add = 4.0, shape = 3.6, read = 3.6}, big = {number = 8.0, add = 7.8, shape = 7.6, read = 7.4}}

static var table := {}
static func standards(mode: String, level: int) -> Array:
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/path.json"))
	var list: Array = table.get(mode, [])
	return list[level - 1] if level >= 1 and level <= list.size() else []

## How hard a level is.
static func hard(mode: String, level: int) -> float:
	var b: Array = BANDS[mode][(level - 1) / 6]
	if b.size() > 3: return b[(level - 1) % 6 + 1]
	return lerpf(b[1], b[2], ((level - 1) % 6) / 5.0)

static func strand(mode: String, level: int) -> String: return BANDS[mode][(level - 1) / 6][0]

static func stars(c: ConfigFile, mode: String, level: int) -> int: return c.get_value("stars", Levels.star_key(mode, level), 0)

static func get_(c: ConfigFile, k: String, fallback: Variant) -> Variant: return c.get_value("path", k, fallback)

## How the last few answers went. This only helps to pick the next questions: what a child knows is in Know.gd.
static func state(a: Array) -> String:
	var tail := a.slice(-3)
	if tail.has(0): return "shaky"
	return "solid" if a.size() >= 3 else "new"

# ---------------------------------------------------------------- how far along a player is
static func started(c: ConfigFile) -> bool: return c.has_section_key("path", "skill")

static func skill(c: ConfigFile, s: String) -> float:
	var all: Dictionary = get_(c, "skill", {})
	return all.get(s, begin_at(all) if s == "read" else 0.0)

## Somebody whose path began before there was reading on it starts a little below their math.
static func begin_at(all: Dictionary) -> float:
	if all.is_empty(): return 0.0
	return clampf(all.values().reduce(func(a, b): return a + b, 0.0) / all.size() - 1.0, 0.0, TOP)

static func set_skill(c: ConfigFile, s: String, v: float) -> void:
	var all: Dictionary = get_(c, "skill", {}).duplicate()
	if s != "read" and not all.is_empty() and not all.has("read"): all.read = begin_at(all)
	all[s] = clampf(v, 0.0, TOP)
	c.set_value("path", "skill", all)

static func start(c: ConfigFile, who: String) -> void:
	for s in STRANDS: set_skill(c, s, STARTS[who][s])

## Somebody who has already played a while does not need to be asked. Their stars say where to begin.
static func guess(c: ConfigFile) -> bool:
	if started(c): return true
	var got: Array = []
	for mode in BANDS: for l in range(1, Levels.count(mode) + 1):
		if stars(c, mode, l) > 0: got.append([hard(mode, l), mode, l])
	if got.size() < 8: return false
	got.sort()
	for s in STRANDS: set_skill(c, s, 0.0)
	for g in got: learn(c, g[1], g[2], stars(c, g[1], g[2]))
	return true

## A finished level moves its strand. Three stars jump ahead, one star steps back a little.
static func learn(c: ConfigFile, mode: String, level: int, got: int) -> void:
	if not started(c) or not BANDS.has(mode): return
	var s := strand(mode, level)
	var now := skill(c, s)
	var d := hard(mode, level)
	if got >= 3: now = maxf(now, minf(d + 0.45, now + 1.2))
	elif got == 2: now = maxf(now, minf(d + 0.12, now + 0.8))
	# A miss on something far below or far above says little about where they are
	elif absf(d - now) < 1.6: now = minf(now, d - 0.45 * (1 + downs(c, s)))
	var slides: Dictionary = get_(c, "downs", {}).duplicate()
	slides[s] = 0 if got > 1 else mini(3, downs(c, s) + 1)
	c.set_value("path", "downs", slides)
	set_skill(c, s, now)

## Hard levels in a row. The more there are, the bigger the step back.
static func downs(c: ConfigFile, s: String) -> int: return get_(c, "downs", {}).get(s, 0)

## A place on the scale, in words.
static func grade(v: float) -> String:
	if v >= TOP - 0.4: return "Past grade 2"
	return ["Kindergarten", "Grade 1", "Grade 2"][clampi(int(v / 4), 0, 2)] + [", just starting", ", in the middle", ", almost done"][clampi(int(fmod(v, 4.0) / 4 * 3), 0, 2)]

# ---------------------------------------------------------------- the stop to play now
static func leg(c: ConfigFile) -> int: return get_(c, "leg", 0)
static func at(c: ConfigFile) -> int: return get_(c, "i", 0)
static func marks(c: ConfigFile) -> Array: return get_(c, "marks", [])
static func total(c: ConfigFile) -> int: return get_(c, "total", 0)
## The five stops are done and the chest is waiting.
static func treat(c: ConfigFile) -> bool: return at(c) >= LEG

static func now(c: ConfigFile, breaks := true) -> Dictionary:
	if treat(c): return {}
	var n: Dictionary = get_(c, "now", {})
	if n.is_empty() or (n.kind == "break" and not breaks): n = choose(c, KINDS[at(c)] if breaks or KINDS[at(c)] != "break" else "again")
	return n

static func keep(c: ConfigFile, n: Dictionary) -> Dictionary:
	n.salt = randi_range(100, 90000)
	c.set_value("path", "now", n)
	return n

static func choose(c: ConfigFile, kind: String, shun := "", garden := true) -> Dictionary:
	var l := leg(c)
	match kind:
		"break":
			# Books and reading rescues take turns
			if l % 2 == 0:
				# A little book that this child can read alone comes first
				var own := Phonics.book(c)
				if own >= 0 and l % 4 == 0: return keep(c, {kind = "break", what = "book", book = own})
				var best := 0
				for b in 6: if c.get_value("books", str(b), 0) < c.get_value("books", str(best), 0): best = b
				return keep(c, {kind = "break", what = "book", book = best})
			return keep(c, {kind = "break", what = "read"})
		"again":
			# A thirsty plant comes first. When nothing is thirsty, the garden and whole levels take turns.
			var code := Focus.next(c) if garden else ""
			if code != "" and (Know.thirsty(c, code) or l % 2 == 1):
				var w := Focus.pick(c, code)
				w.merge({kind = "again", why = code})
				Focus.remember(c, w)
				return keep(c, w)
			var a := practice(c, shun)
			if not a.is_empty(): return keep(c, a)
			# Nothing needs practice, so the strand that is furthest behind gets a turn
			var low: String = STRANDS[0]
			for s in STRANDS: if skill(c, s) < skill(c, low): low = s
			return keep(c, pick(c, low, 0.15, "new", shun))
		"big": return keep(c, pick(c, STRANDS[(l + 1) % 4], 0.55, "big", shun))
	return keep(c, pick(c, STRANDS[l % 3] if at(c) == 0 else "read", 0.2, "new", shun))

static func key(mode: String, level: int) -> String: return "%s %d" % [mode, level]
static func place(k: String) -> String:
	var p := k.split(" ")
	return "%s %d" % [p[0], (int(p[1]) - 1) / 6]

## The best level in a strand: close to where the player is, not tried yet, and not from a place they just visited.
static func pick(c: ConfigFile, s: String, above: float, kind: String, shun := "") -> Dictionary:
	var goal := minf(skill(c, s) + above, TOP)
	var recent: Array = get_(c, "recent", [])
	var best := {}
	var low := 1e9
	for mode in BANDS:
		for page in Levels.pages(mode):
			if BANDS[mode][page][0] != s: continue
			var open := 1        # the first level of this place without a star
			while open <= 6 and stars(c, mode, page * 6 + open) > 0: open += 1
			for i in range(1, 7):
				var level := page * 6 + i
				var k := key(mode, level)
				if k == shun or k in recent.slice(-3): continue
				var d := hard(mode, level)
				# Too hard is worse than too easy, and much too hard is out of the question
				var over := maxf(0, d - goal)
				var cost := absf(d - goal) + over * 0.6 + over * over
				# Sounding out goes by the sounds a child was taught, not by the rest of their reading
				var ph := Phonics.gap(c, mode, page, i)
				if ph > 0: cost += 5.0
				if ph < 0 and d < goal + 0.4: cost = minf(cost, 0.5)
				# Levels in a place build on each other, so big skips cost something
				if i > open: cost += (i - open) * 0.12
				match stars(c, mode, level) if ph >= 0 else 0:
					3: cost += 3.0
					2: cost += 1.6
					1: cost += 0.8
				for r in recent.size(): if place(recent[r]) == place(k): cost += 0.2 + 0.12 * (r + 9 - recent.size())
				if kind == "big": cost += -0.35 if i == 6 else 0.1
				if place(shun if shun != "" else "x 1") == place(k): cost += 2.0
				cost += randf() * 0.12
				if cost < low:
					low = cost
					best = {kind = kind, mode = mode, level = level, why = ""}
	return best

## What comes after a level on a map. Most of the time that is the next one. Some places reach from kindergarten to grade 2 in six levels,
## and there a child who is not that far yet gets something in between first, from another place.
const STEP := 1.3
static func after(c: ConfigFile, mode: String, level: int) -> Array:
	if level % 6 == 0: return []
	var here := hard(mode, level)
	var there := hard(mode, level + 1)
	if there - here < STEP or not started(c) or skill(c, strand(mode, level)) > there - 0.7 or stars(c, mode, level + 1) > 0: return [mode, level + 1]
	var n := pick(c, strand(mode, level), 0.3, "new", key(mode, level))
	return [n.mode, n.level] if not n.is_empty() and hard(n.mode, n.level) < there - 0.2 else [mode, level + 1]

## A level for something that was missed: first a standard that is shaky, then a level that went badly.
static func practice(c: ConfigFile, shun := "") -> Dictionary:
	var recent: Array = get_(c, "recent", [])
	var best := {}
	var low := 1e9
	var weak := {}
	if c.has_section("std"):
		for code in c.get_section_keys("std"): if Know.state(c, code) == "shaky" or state(c.get_value("std", code)) == "shaky": weak[code] = true
	for mode in BANDS:
		for level in range(1, Levels.count(mode) + 1):
			var k := key(mode, level)
			if k == shun or k in recent.slice(-2): continue
			var why := ""
			for code in standards(mode, level): if weak.has(code): why = code
			var got := stars(c, mode, level)
			if why == "" and not got in [1, 2]: continue
			var d := hard(mode, level)
			var goal := skill(c, strand(mode, level)) - 0.3
			if d > goal + 0.8 or Phonics.gap(c, mode, (level - 1) / 6, (level - 1) % 6 + 1) > 0: continue
			# Practice should feel easy enough to win
			var cost := absf(d - goal) + (0.0 if why != "" else 1.4 if got == 1 else 2.2) + randf() * 0.2
			for r in recent: if place(r) == place(k): cost += 0.3
			if cost < low:
				low = cost
				best = {kind = "again", mode = mode, level = level, why = why}
	return best

## The child wants something else. A break turns into practice.
static func swap(c: ConfigFile) -> Dictionary:
	var n: Dictionary = get_(c, "now", {})
	if n.is_empty() or treat(c): return n
	if n.kind == "break": return choose(c, "again")
	if n.has("focus"): return choose(c, "again", "", false)
	return choose(c, KINDS[at(c)] if KINDS[at(c)] != "break" else "again", key(n.mode, n.level))

## The level that the path is waiting for was won, even if the child leaves before the star card.
static func saw(c: ConfigFile, mode: String, level: int, got: int) -> void:
	var n: Dictionary = get_(c, "now", {})
	if n.get("mode", "") != mode or n.level != level: return
	n = n.duplicate()
	n.won = got
	c.set_value("path", "now", n)

## One stop is done.
static func finish(c: ConfigFile, got: int, day: String) -> void:
	var n: Dictionary = get_(c, "now", {})
	if n.is_empty() or treat(c): return
	var recent: Array = get_(c, "recent", []).duplicate()
	if n.kind != "break" and not n.has("focus"):
		recent.append(key(n.mode, n.level))
		if recent.size() > 8: recent.pop_front()
	c.set_value("path", "recent", recent)
	c.set_value("path", "marks", marks(c) + [got])
	c.set_value("path", "i", at(c) + 1)
	c.set_value("path", "total", total(c) + 1)
	c.set_value("path", "now", {})
	var days: Dictionary = get_(c, "log", {}).duplicate()
	days[day] = days.get(day, 0) + 1
	while days.size() > 21: days.erase(days.keys().min())
	c.set_value("path", "log", days)

static func next_leg(c: ConfigFile) -> void:
	c.set_value("path", "leg", leg(c) + 1)
	c.set_value("path", "i", 0)
	c.set_value("path", "marks", [])
	c.set_value("path", "now", {})

## The last seven days for grown-ups: stops, what became known, what is being practiced, and what is waiting to be checked again.
static func week(c: ConfigFile, first: String) -> Dictionary:
	var out := {stops = 0, learned = [], working = [], waiting = Know.waiting(c), known = 0, seen = 0}
	var days: Dictionary = get_(c, "log", {})
	for d in days: if d >= first: out.stops += days[d]
	if c.has_section("std"):
		for code in c.get_section_keys("std"):
			var g := Know.state(c, code)
			out.seen += 1
			if Know.known(g):
				out.known += 1
				if Know.since(c, code) >= first: out.learned.append(code)
			elif g == "shaky": out.working.push_front(code)
			elif g == "close": out.working.append(code)
	return out
