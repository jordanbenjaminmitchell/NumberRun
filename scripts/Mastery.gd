class_name Mastery
## The Skill Check: how well a child knows each standard, shown without any help.
## Play has hints and second tries, so it can not say this. A check asks up to five questions about one skill, with no hints and no sign of
## right or wrong, and "I don't know yet" is always an answer. It stops as soon as the result is clear:
##   Proficient: four right, with at most one miss.   Developing: two misses, after two or three right.   Beginning: two misses before that.
##   Mastered: proficient again at least a week later, with new questions.
## With three answers to pick from, pure guessing gets to Proficient about 1 time in 22, and to Mastered about 1 time in 490.
const NAMES := ["Not checked", "Beginning", "Developing", "Proficient", "Mastered"]
const HUES := ["b9b0a0", "c4472d", "e07a2f", "4e7f4b", "b98a1e"]
const PART := "check"
const MOST := 5
const NEED := 4
const WAIT := 7              # days before a check can show that it stayed
const AGAIN := 60            # days until a mastered skill is looked at again
const RETRY := 5             # days of play before a skill that did not go well is asked again
static var book := {}

static func data() -> Dictionary:
	if book.is_empty(): book = JSON.parse_string(FileAccess.get_file_as_string("res://data/check.json"))
	return book
static func bank(code: String) -> Array: return data().bank.get(code, [])
## Skills that a grown-up has to see or hear.
static func ask(code: String) -> String: return data().ask.get(code, "")
static func codes() -> Array:
	var out: Array = []
	for g in load("res://scripts/Grown.gd").STANDARDS: out.append_array(g.keys())
	return out

## h: every check, oldest first: {day, date, lv, by, items: [[id, what was picked, right, seconds]]}. seen: the questions already used.
static func card(c: ConfigFile, code: String) -> Dictionary:
	var r: Variant = c.get_value(PART, code, {})
	return r.duplicate(true) if r is Dictionary and r.has("h") else {h = [], seen = []}

## -1 while it is not clear yet, and otherwise the level.
static func verdict(ok: Array) -> int:
	var good := ok.count(1)
	var bad := ok.count(0)
	if good >= NEED and bad <= 1: return 3
	if bad >= 2: return 2 if good >= 2 else 1
	return -1

static func level(c: ConfigFile, code: String) -> int:
	var h: Array = card(c, code).h
	if h.is_empty(): return 0
	if int(h[-1].lv) < 3: return int(h[-1].lv)
	# Back to the first check of this unbroken run of good ones
	var first := int(h[-1].day)
	for i in range(h.size() - 1, -1, -1):
		if int(h[i].lv) < 3: break
		first = int(h[i].day)
	return 4 if int(h[-1].day) - first >= WAIT else 3

static func due(c: ConfigFile, code: String, day := -1) -> bool:
	var h: Array = card(c, code).h
	if h.is_empty(): return false
	var gone := (Know.now() if day < 0 else day) - int(h[-1].day)
	return gone >= {3: WAIT, 4: AGAIN}.get(level(c, code), 9999)

static func keep(c: ConfigFile, code: String, lv: int, items: Array, by := "check", day := -1) -> void:
	var r := card(c, code)
	r.h.append({day = Know.now() if day < 0 else day, date = Save.today(), lv = lv, by = by, items = items})
	if r.h.size() > 12: r.h = r.h.slice(-12)
	for q in items: r.seen.append(q[0])
	if r.seen.size() > 40: r.seen = r.seen.slice(-40)
	c.set_value(PART, code, r)

## New questions first, then the ones that were asked the longest ago.
static func questions(c: ConfigFile, code: String, r: RandomNumberGenerator) -> Array:
	var seen: Array = card(c, code).seen
	var fresh: Array = FracKit.mix(r, bank(code).filter(func(q): return not q.id in seen))
	var old := bank(code).filter(func(q): return q.id in seen)
	old.sort_custom(func(a, b): return seen.rfind(a.id) < seen.rfind(b.id))
	return (fresh + old).slice(0, MOST)

## What to check next: what is waiting to be confirmed, what play says is known, what did not go well a while ago, and then new skills
## from about where the child is. Math and reading both get a turn.
static func plan(c: ConfigFile, many := 3, day := -1) -> Array:
	var today := Know.now() if day < 0 else day
	var all := codes().filter(func(s): return not bank(s).is_empty())
	var rank := {}
	for i in all.size():
		var s: String = all[i]
		var lv := level(c, s)
		var h: Array = card(c, s).h
		var reads := s.begins_with("R") or s.begins_with("L")
		var at: float = Way.skill(c, "read" if reads else {"C": "number", "N": "number", "O": "add"}.get(s.get_slice(".", 1)[0], "shape")) if Way.started(c) else 0.5
		var far := absf(grade(s) * 4 + 2.0 - at)
		if due(c, s, today): rank[s] = 0.0 + i * 0.001
		elif lv == 0 and Know.state(c, s) in ["solid", "strong", "close"]: rank[s] = 1.0 + far * 0.05 + i * 0.001
		elif lv in [1, 2] and today - int(h[-1].day) >= RETRY: rank[s] = 2.0 + far * 0.05 + i * 0.001
		elif lv == 0: rank[s] = 3.0 + far * 0.2 + i * 0.001
	var order := rank.keys()
	order.sort_custom(func(a, b): return rank[a] < rank[b])
	var out: Array = []
	for s in order:
		if out.size() >= many: break
		# The last place goes to the other subject, if there was only one so far
		if out.size() == many - 1 and out.all(func(o): return is_read(o) == is_read(s)):
			var other := order.filter(func(o): return is_read(o) != is_read(s))
			out.append(other[0] if not other.is_empty() else s)
		else: out.append(s)
	return out
static func is_read(s: String) -> bool: return s.begins_with("R") or s.begins_with("L")
static func grade(s: String) -> int:
	var g := s.get_slice(".", 1) if is_read(s) else s.get_slice(".", 0)
	return 0 if g == "K" else int(g)

static func tally(c: ConfigFile, list: Array) -> Array:
	var out := [0, 0, 0, 0, 0]
	for s in list: out[level(c, s)] += 1
	return out

static func question(id: String) -> Dictionary:
	for q in bank(id.get_slice("/", 0)): if q.id == id: return q
	return {}
## An answer in words, for the report.
static func words(v: Variant) -> String:
	if v is Dictionary:
		if v.has("k"): return ShapeKit.title(v.k)
		return "%d %s parts" % [v.b, "equal" if v.even else "unequal"]
	if v is float: return str(int(v))
	return str(v)
## The mix-ups behind the wrong answers, the most common first.
static func slips(items: Array) -> Array:
	var n := {}
	for q in items:
		if int(q[2]) == 1 or int(q[1]) < 1: continue
		var why: String = question(q[0]).get("why", ["", ""])[int(q[1]) - 1]
		if why != "": n[why] = n.get(why, 0) + 1
	var out := n.keys()
	out.sort_custom(func(a, b): return n[a] > n[b])
	return out
## Answers that came faster than anybody can read the question.
static func rushed(items: Array) -> bool:
	return items.size() >= 3 and items.filter(func(q): return float(q[3]) < 1.6).size() * 2 > items.size()

static func report(c: ConfigFile, who: String) -> String:
	var G: Array = load("res://scripts/Grown.gd").STANDARDS
	var out: Array = ["%s, Skill Check, %s" % [who, Save.today()], ""]
	var heads := ["Kindergarten math", "Grade 1 math", "Grade 2 math", "Kindergarten reading", "Grade 1 and 2 reading"]
	for g in G.size():
		var t := tally(c, G[g].keys())
		if t[0] == G[g].size(): continue
		out.append("%s: %d mastered, %d proficient, %d developing, %d beginning, %d not checked" % [heads[g], t[4], t[3], t[2], t[1], t[0]])
		for s in G[g]:
			var lv := level(c, s)
			if lv == 0: continue
			var last: Dictionary = card(c, s).h[-1]
			var note := slips(last.items)
			out.append("  %s  %s: %s (%s%s)%s" % [s, G[g][s], NAMES[lv], last.date, ", seen by a grown-up" if last.by == "grown" else ", %d of %d" % [last.items.filter(func(q): return int(q[2]) == 1).size(), last.items.size()], "" if note.is_empty() else ". Mix-up: " + note[0]])
		out.append("")
	return "\n".join(out).strip_edges()
## One line for each skill, with tabs, so that it lands in the columns of a spreadsheet.
static func table(c: ConfigFile, who: String) -> String:
	var out: Array = ["\t".join(["Child", "Standard", "Skill", "Level", "Level name", "Last check", "Right", "Asked", "How", "In play", "Mix-ups"])]
	for g in load("res://scripts/Grown.gd").STANDARDS:
		for s in g:
			var h: Array = card(c, s).h
			var last: Dictionary = h[-1] if not h.is_empty() else {date = "", items = [], by = ""}
			out.append("\t".join([who, s, g[s], str(level(c, s)), NAMES[level(c, s)], last.date, str(last.items.filter(func(q): return int(q[2]) == 1).size()) if last.by == "check" else "", str(last.items.size()) if last.by == "check" else "", {"check": "Skill Check", "grown": "Grown-up"}.get(last.by, ""), play(c, s), "; ".join(slips(last.items))]))
	return "\n".join(out)
static func play(c: ConfigFile, s: String) -> String: return {none = "not played", new = "a little", shaky = "needs practice", close = "nearly", solid = "known", strong = "known for weeks"}[Know.state(c, s)]
