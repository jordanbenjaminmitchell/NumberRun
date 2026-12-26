class_name Know
## What a child really knows, and how sure the game is about it.
## One good afternoon is not enough. A skill counts as known after eight first tries with at most one miss, on two different days.
## Then it is asked again after 3 days, a week, three weeks and two months. Whoever still knows it keeps it.
const NEED := {know = 8, knowfact = 4}    # first tries that are looked at. One fact is a small thing, so it takes fewer.
const SLIP := {know = 1, knowfact = 0}    # misses allowed in them
const DAYS := 2               # different days they have to come from
const GAPS := [3, 7, 21, 60]  # days until the next check
const ASK := 3                # answers in one check, and two of them have to be right
const KEEP := 12
const SKILLS := "know"
const FACTS := "knowfact"

## A date as a number of days, so that dates can be compared and added up.
static func day_number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T12:00:00")) / 86400

static func now() -> int: return day_number(Save.today())

## a: first tries as [right, day]. step: checks passed plus one, or 0 when it is not known yet. due: the day of the next check.
static func card(c: ConfigFile, code: String, part := SKILLS) -> Dictionary:
	var r: Variant = c.get_value(part, code, 0)
	if r is Dictionary and r.get("a") is Array: return r.duplicate(true)
	# Answers from before there were days on them still count, all as one day long ago
	var old: Variant = c.get_value("std" if part == SKILLS else "facts", code, [])
	return {a = (old if old is Array else []).map(func(v): return [int(v), 0]), step = 0, due = 0, since = "", check = []}

static func proven(a: Array, part := SKILLS) -> bool:
	if a.size() < NEED[part]: return false
	var tail := a.slice(-NEED[part])
	var days := {}
	var bad := 0
	for q in tail:
		days[q[1]] = true
		bad += 1 - int(q[0])
	return bad <= SLIP[part] and days.size() >= DAYS and int(tail[-1][0]) == 1

static func note(c: ConfigFile, code: String, right: bool, part := SKILLS, day := -1) -> void:
	if day < 0: day = now()
	var r := card(c, code, part)
	r.a.append([int(right), day])
	if r.a.size() > KEEP: r.a = r.a.slice(-KEEP)
	if r.step == 0:
		if proven(r.a, part): r.merge({step = 1, due = day + GAPS[0], since = Save.today(), check = []}, true)
	elif day >= r.due:
		r.check.append(int(right))
		if r.check.count(0) >= 2: forget(r)
		elif r.check.size() >= ASK:
			r.step += 1
			r.due = day + GAPS[mini(r.step - 1, GAPS.size() - 1)]
			r.check = []
	elif r.a.slice(-4).filter(func(q): return int(q[0]) == 0).size() >= 2: forget(r)
	c.set_value(part, code, r)

## It slipped away. The last few answers stay, and the rest has to be shown again.
static func forget(r: Dictionary) -> void:
	r.merge({step = 0, due = 0, since = "", check = [], a = r.a.slice(-4)}, true)

## none: never asked. new: too early to say. shaky: missed lately. close: nearly there. solid: known. strong: still known weeks later.
static func state(c: ConfigFile, code: String, part := SKILLS) -> String:
	var r := card(c, code, part)
	if r.a.is_empty(): return "none"
	if r.step >= 3: return "strong"
	if r.step > 0: return "solid"
	var tail: Array = r.a.slice(-4)
	var bad := tail.filter(func(q): return int(q[0]) == 0).size()
	if bad >= 2 or tail.size() < 3 and bad >= 1: return "shaky"
	return "close" if r.a.size() >= 5 and bad <= 1 else "new"

static func known(s: String) -> bool: return s in ["solid", "strong"]

## Known a while ago, and it is time to ask again.
static func thirsty(c: ConfigFile, code: String, part := SKILLS, day := -1) -> bool:
	var r := card(c, code, part)
	return r.step > 0 and (now() if day < 0 else day) >= r.due

## Every skill that is waiting for a check, longest wait first.
static func waiting(c: ConfigFile, day := -1) -> Array:
	var out: Array = []
	if not c.has_section(SKILLS): return out
	for code in c.get_section_keys(SKILLS): if thirsty(c, code, SKILLS, day): out.append([card(c, code).due, code])
	out.sort()
	return out.map(func(q): return q[1])

static func since(c: ConfigFile, code: String, part := SKILLS) -> String: return str(card(c, code, part).since)
