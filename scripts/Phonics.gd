class_name Phonics
## The order in which sounds are learned, and how far each child is.
## There are nineteen steps, from c a t h n to ar or er. A word is only given for sounding out when all of its sounds were taught.
## The steps, their words and the little books that go with them are made by tools/readers.py.
const LAST := 19
## The first and the last step in every level of the word slide.
const BANDS := [[1, 4], [5, 8], [9, 11], [12, 13], [14, 15], [16, 19]]
const TRIES := 6             # answers that are looked at
const ENOUGH := 5            # of them have to be right the first time
const NAMES := ["c a t h n", "m p", "o d g", "i s", "b f", "e r", "u l", "j k qu v w x y z", "ck ll ss", "sh ch", "th ng", "two at the end", "two at the front", "a_e i_e", "o_e", "ee ea", "ai ay oa", "igh oo", "ar or er"]
## Where a child has to be for a level, by step.
const GATE := {slide = [1, 5, 9, 12, 14, 16], bake = [1, 5, 5, 9, 14, 16]}

static func steps() -> Array: return Abc.data().steps

## The step a child is on now.
static func step(c: ConfigFile = Save.cfg) -> int:
	if c.has_section_key("phonics", "step"): return clampi(c.get_value("phonics", "step"), 1, LAST)
	return begin_at(c)

## Somebody who played before there were steps begins after the last level that went well.
static func begin_at(c: ConfigFile) -> int:
	var at := 1
	for i in 6:
		if maxi(Way.stars(c, "word", i + 1), Way.stars(c, "word", 6 + i + 1) if i != 2 and i != 5 else 0) >= 2 or Way.skill(c, "read") > Way.hard("word", i + 1) + 0.9: at = mini(LAST, BANDS[i][1] + 1)
	return at

static func answers(n: int, c: ConfigFile = Save.cfg) -> Array: return c.get_value("phonics", "s%d" % n, [])
## Nothing on this step was ever tried, so its letters are new.
static func fresh(n: int) -> bool: return answers(n).is_empty()

## A first try on a word or a letter of one step. Returns true when that opens the next step.
static func note(n: int, right: bool, c: ConfigFile = Save.cfg) -> bool:
	if n < 1 or n > LAST: return false
	var a := answers(n, c).duplicate()
	a.append(int(right))
	a = a.slice(-TRIES)
	var now := step(c)
	c.set_value("phonics", "s%d" % n, a)
	c.set_value("phonics", "step", now)
	if n >= now and a.size() >= ENOUGH and a.count(1) >= ENOUGH - (1 if a.size() == ENOUGH else 0):
		c.set_value("phonics", "step", mini(LAST, n + 1))
		return n < LAST
	# Lots of misses on the newest step: back to the one before, for a little while
	if n == now and n > 1 and a.size() == TRIES and a.count(0) >= 4:
		c.set_value("phonics", "step", n - 1)
		c.set_value("phonics", "s%d" % (n - 1), [])
		c.set_value("phonics", "s%d" % n, [])
	return false

## How far into a level this child can go. Levels that are still ahead begin with their first step.
static func top(level: int, now := step()) -> int: return clampi(now, BANDS[level - 1][0], BANDS[level - 1][1])

## The words for one level: everything up to the step this child is on.
static func pool(level: int, spell := false) -> Array:
	var d := Abc.data()
	var list: Array = d.slide[level - 1] + (d.more[level - 1] if spell else [])
	var to := top(level)
	return list.filter(func(w): return w.step <= to)

## Picks one: mostly from the newest step, and now and then an older one, so nothing is forgotten.
static func pick(r: RandomNumberGenerator, level: int, list: Array) -> Dictionary:
	var to := top(level)
	var new_ones := list.filter(func(w): return w.step == to)
	if step() <= BANDS[level - 1][1] and new_ones.size() and r.randf() < 0.65: return new_ones[r.randi() % new_ones.size()]
	return list[r.randi() % list.size()]

## Every letter and team that was taught before the end of a step.
static func letters(to: int) -> Array:
	var out: Array = []
	for i in mini(to, LAST): for x in steps()[i]: if x.length() == 1 or x in ["qu", "ck", "ll", "ss", "sh", "ch", "th", "ng", "ee", "ea", "ai", "ay", "oa", "igh", "oo", "ar", "or", "er"]: if not x in out: out.append(x)
	return out

## The step where one letter or team is taught.
static func step_of(x: String) -> int:
	for i in LAST: if x in steps()[i]: return i + 1
	return LAST

## For a word where every letter says its own sound.
static func short_step(w: String) -> int:
	var n := 1
	for c in w: n = maxi(n, step_of(c))
	return n

## The step at which a word can be sounded out. Words from the steps are looked up, all others are cut into their letters and teams.
static var _hard := {}
const TEAMS := ["igh", "ck", "ll", "ss", "sh", "ch", "th", "ng", "qu", "ee", "ea", "ai", "ay", "oa", "oo", "ar", "or", "er"]
static func hard(w: String) -> int:
	if _hard.is_empty():
		var d := Abc.data()
		for part in [d.slide, d.more]: for l in part: for x in l: _hard[x.word] = int(x.step)
	if _hard.has(w): return _hard[w]
	var quiet := RegEx.create_from_string("^[a-z]*[aiou][^aeiouwxy]es?$").search(w) != null
	var n := (15 if "o" in w.right(3) else 14) if quiet else 1
	var i := 0
	var run := 0             # letters in a row that are not vowels
	var most := 0
	var first := 0
	while i < w.length():
		var team := ""
		for x in TEAMS: if w.substr(i, x.length()) == x:
			team = x
			break
		if team == "": team = w[i]
		n = maxi(n, step_of(team))
		if team[0] in "aeiou" and team != "": run = 0
		else: run += 1
		if i == 0 or first == i and run > 0: first = i + team.length()
		most = maxi(most, run)
		i += team.length()
	# Two together at the front are the hardest, then two at the end
	if most > 1: n = maxi(n, 13 if w.length() > 1 and not w[0] in "aeiou" and not w[1] in "aeiouy" and not w.left(2) in TEAMS else 12)
	n = mini(n, LAST)
	_hard[w] = n
	return n

## From a list, only what this child has the sounds for. When that is not enough for a game, the next easiest come along.
static func fit(list: Array, word_of: Callable, least := 6) -> Array:
	var now := step()
	var ok := list.filter(func(x): return hard(word_of.call(x)) <= now)
	if ok.size() >= mini(least, list.size()): return ok
	var all := list.duplicate()
	all.sort_custom(func(a, b): return hard(word_of.call(a)) < hard(word_of.call(b)) or hard(word_of.call(a)) == hard(word_of.call(b)) and str(a) < str(b))
	return all.slice(0, least)

## The new letters in a word, to show them off the first time. Quiet e takes its vowel along.
static func news(w: Dictionary) -> Array:
	var mine: Array = steps()[w.step - 1]
	var out: Array = []
	for i in w.parts.size(): if w.parts[i][0] in mine or (w.step in [14, 15] and (w.parts[i][1] in ["ai", "igh", "oa"] or w.parts[i][1] == "")): out.append(i)
	return out

## Whether a level is open yet, and whether it is the one to do now. My Path and the neighbors ask this.
static func gap(c: ConfigFile, mode: String, page: int, i: int) -> int:
	if mode != "word" or page > 1: return 0
	var gate: Array = GATE.slide if page == 0 else GATE.bake
	var now := step(c)
	if gate[i - 1] > now: return 1
	if now == LAST and answers(LAST, c).count(1) >= ENOUGH: return 0
	return -1 if i == 6 or gate[i] > now else 0

## The best little book for a child: the first one that fits and was not read yet, or else none.
static func book(c: ConfigFile = Save.cfg) -> int:
	var all := shelf()
	var now := step(c)
	for n in all.size(): if all[n].has("own") and int(all[n].step) < now + 1 and int(c.get_value("books", str(n), 0)) == 0: return n
	return -1
static func shelf() -> Array: return load("res://scripts/Books.gd").list()
