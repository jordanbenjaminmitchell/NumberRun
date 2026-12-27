extends RefCounted
## Questions for the reading rescues, with nothing drawn here. Every level teaches one named skill from the K to 2 reading and language standards.
## A round is a dictionary: toy (how it is played), ask (what the voice says), words (the line on top), std, and what that toy needs.
const TOP := 5
## name, standard, and the words under the tile
const LEVELS := {
	sound = [["Big and little letters", "RF.K.1d"], ["First sounds", "RF.K.2d"], ["Last sounds", "RF.K.2d"], ["Short vowels", "RF.K.3b"], ["Letter teams", "RF.1.3a"], ["Vowel teams", "RF.1.3c"]],
	house = [["First sight words", "RF.K.3c"], ["More sight words", "RF.K.3c"], ["Grade 1 words", "RF.1.3g"], ["Tricky words", "RF.1.3g"], ["Grade 2 words", "RF.2.3f"], ["Look-alike words", "RF.2.3f"]],
	load = [["Rhymes", "RF.K.2a"], ["Word families", "RF.K.2c"], ["Count the beats", "RF.K.2b"], ["Short or long vowel", "RF.1.2a"], ["Now or before", "RF.1.3f"], ["One or more", "L.2.1b"]],
	spell = [["Three sounds", "RF.K.3a"], ["Spell what you hear", "L.K.2d"], ["Change one letter", "RF.K.2e"], ["Blends and teams", "RF.1.2b"], ["The quiet e", "RF.1.3c"], ["Two-part words", "RF.1.3e"]],
	ride = [["Sort into groups", "L.K.5a"], ["Read it, find it", "RF.1.3b"], ["Opposites", "L.K.5b"], ["Riddles", "L.1.5b"], ["Two words in one", "L.2.4d"], ["Word beginnings", "L.2.4b"]],
	read = [["First sentences", "RF.K.4"], ["In, on, under", "L.K.1e"], ["Longer sentences", "RF.1.4a"], ["Who and what", "RL.1.1"], ["Why did it happen?", "RL.2.1"], ["What came first?", "RL.2.5"]]}
## Words that sound the same can not be told apart by ear, so they never stand side by side.
const SAME := [["to", "too", "two"], ["by", "buy"], ["read", "red"], ["their", "there"], ["for", "four"], ["know", "no"], ["right", "write"], ["ate", "eight"], ["be", "bee"], ["our", "are"], ["a", "I"], ["its", "it"]]
const ALIKE := ["CKQSGXZ", "GJ", "EIAY", "OU", "MN", "BDP", "FVTH", "IL"]     # letters that sound or look nearly the same
const TINTS := {red = "c4472d", blue = "2f6f9f", yellow = "e9b23b", black = "2a2622", white = "ffffff", brown = "7a4e2c", green = "4e7f4b"}
static var _words := {}
static var _data := {}

static func words() -> Dictionary:
	if _words.is_empty(): _words = JSON.parse_string(FileAccess.get_file_as_string("res://siren/data/words.json"))
	return _words

static func data() -> Dictionary:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://siren/data/reading.json"))
	return _data

static func key(w: String) -> String:
	return w.to_lower().replace("'", "").rstrip(".,?!")

static func say(w: String) -> String:
	return "wd_" + key(w)

static func mix(r: RandomNumberGenerator, a: Array) -> Array: return Kit.mix(r, a)
static func one(r: RandomNumberGenerator, a: Array) -> Variant: return a[r.randi() % a.size()]

static func same_sound(a: String, b: String) -> bool:
	return key(a) == key(b) or SAME.any(func(q): return a in q and b in q)

## Where two words are different, for a child who mixed them up: the first letter, the end, or in between.
static func where(want: String, got: String) -> String:
	var a := key(want)
	var b := key(got)
	if a[0] != b[0]: return "wr_first"
	if a[-1] != b[-1]: return "wr_last"
	return "wr_mid"

static func alike(a: String, b: String) -> float:
	var x := key(a)
	var y := key(b)
	var n := 3.0 if x[0] == y[0] else 0.0
	if x[-1] == y[-1]: n += 1.5
	n -= absi(x.length() - y.length()) * 0.7
	for c in x: if y.contains(c): n += 0.6
	return n

## Other words to choose from: easy to tell apart at first, look-alikes later.
static func others(r: RandomNumberGenerator, w: String, n: int, close: bool, from: Array, more := []) -> Array:
	var pool := mix(r, from.filter(func(x): return not same_sound(x, w)))
	if close:
		pool.sort_custom(func(a, b): return alike(w, a) > alike(w, b))
		pool = mix(r, pool.slice(0, n + 4))
	else: pool.sort_custom(func(a, b): return int(key(a)[0] == key(w)[0]) < int(key(b)[0] == key(w)[0]))
	var out: Array = []
	for x in pool:
		if out.size() == n: break
		if not out.any(func(o): return same_sound(o, x)): out.append(x)
	# At least two that start with the same letter, or the first letter would give the word away
	if out.size() and w.length() > 1:
		var twins := mix(r, (from + more).filter(func(x): return x.length() > 1 and key(x)[0] == key(w)[0] and not same_sound(x, w)))
		twins.sort_custom(func(a, b): return int(from.has(a)) > int(from.has(b)))
		var have := out.filter(func(x): return key(x)[0] == key(w)[0])
		for x in twins:
			if have.size() >= mini(2, n - 1): break
			if have.any(func(o): return same_sound(o, x)): continue
			have.append(x)
		out = (have + out.filter(func(x): return not have.has(x) and not have.any(func(o): return same_sound(o, x)))).slice(0, n)
	return out

## Three rounds, never two of the same.
static func rounds(kind: String, l: int, salt: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d-%d" % [kind, l, salt])
	var deck := {}
	var out: Array = []
	for i in 3:
		var q := {}
		for attempt in 40:
			q = _make(kind, l, r, i, deck)
			if out.all(func(o): return o.key != q.key): break
		q.std = LEVELS[kind][l][1]
		q.slips = 0
		out.append(q)
	return out

static func _make(kind: String, l: int, r: RandomNumberGenerator, i: int, deck: Dictionary) -> Dictionary:
	match kind:
		"sound": return _sound(l, r)
		"house": return _house(l, r)
		"load": return _load(l, r)
		"spell": return _spell(l, r, i, deck)
		"ride": return _ride(l, r)
	return _read(l, r)

static func choices(r: RandomNumberGenerator, right: Variant, rest: Array) -> Array:
	return mix(r, [right] + rest)

# ---------------------------------------------------------------- balloons
static func far(c: String, d: String) -> bool:
	return c != d and not ALIKE.any(func(q): return q.contains(c) and q.contains(d))

static func _sound(l: int, r: RandomNumberGenerator) -> Dictionary:
	var abc := Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ".split(""))
	var d := data()
	match l:
		0:
			var c: String = one(r, abc)
			var rest := mix(r, abc.filter(func(x): return far(x, c))).slice(0, 2)
			return {toy = "pop", key = c, big = c, answer = c.to_lower(), choices = choices(r, c.to_lower(), rest.map(func(x): return x.to_lower())), ask = ["rs2_little", "lt_" + c.to_lower()], words = "Pop the little letter", won = ["lt_" + c.to_lower()]}
		1, 2:
			var pool: Array = d.short.values().reduce(func(a, b): return a + b, []) if l == 2 else (d.beats["1"] + d.beats["2"] + ["house", "moon", "nose", "king", "jar", "van", "web", "yo-yo"]).filter(func(w): return not w in ["yo-yo", "cheese", "sheep", "giraffe", "tree", "truck", "guitar", "star"])
			if l == 2: pool = pool.filter(func(w): return not w in ["fox", "box", "log"]) + ["bird", "star", "drum", "crab", "goat", "rain"]
			# To start with, only the first letter has to be known, the rest is said by the voice
			pool = Phonics.fit(pool, func(x): return x if l == 2 else x.left(1), 10)
			var w: String = one(r, pool)
			var c := (w.right(1) if l == 2 else w.left(1)).to_upper()
			var rest := mix(r, abc.filter(func(x): return far(x, c) and not x in ["Q", "X"])).slice(0, 2 if l == 1 else 3)
			var at := w.length() - 1 if l == 2 else 0
			return {toy = "pop", key = w, word = w, step = Phonics.step_of(c.to_lower()), before = w.left(at), gap = w[at], after = w.substr(at + 1), answer = c.to_lower(), choices = choices(r, c.to_lower(), rest.map(func(x): return x.to_lower())), ask = [say(w), "rr_last" if l == 2 else "rr_first"], words = "What does it end with?" if l == 2 else "What does it start with?", won = ["lt_" + c.to_lower(), say(w)]}
		3:
			var v: String = one(r, ["a", "e", "i", "o", "u"])
			var pool: Array = (d.short[v] as Array) if v != "i" else ["pig", "fish", "ship", "chick", "lips"]
			# Hearing the vowel comes before reading the word, so only words that are far ahead stay away
			pool = Phonics.fit(pool, func(x): return x, 3)
			var w: String = one(r, pool)
			var at := w.find(v)
			return {toy = "pop", key = w, word = w, step = Phonics.step_of(v), before = w.left(at), gap = v, after = w.substr(at + 1), answer = v, choices = ["a", "e", "i", "o", "u"], ask = [say(w), "rs2_middle"], words = "What is in the middle?", won = ["lt_" + v, say(w)]}
	var all: Array = Phonics.fit(d.digraphs if l == 4 else d.teams, func(x): return x.word, 14)
	# Each team gets its turn, however many words it has
	var gaps := {}
	for q in all: gaps[q.gap] = true
	var g: String = one(r, gaps.keys())
	var q: Dictionary = one(r, all.filter(func(x): return x.gap == g))
	var near := {"ee": ["ea"], "ea": ["ee"], "ir": ["or", "ar"], "wh": ["ph"], "ph": ["wh"], "ch": ["sh"], "oa": ["or", "oo"], "oo": ["oa"], "ar": ["or", "ir"], "or": ["ar", "ir", "oa"], "ck": [], "sh": ["ch"], "ai": [], "igh": [], "th": [], "ng": []}
	var rest := mix(r, gaps.keys().filter(func(x): return x != g and not x in near.get(g, [])))
	return {toy = "pop", key = q.word, word = q.word, step = maxi(1, Phonics.step_of(g)), before = q.before, gap = g, after = q.after, answer = g, choices = choices(r, g, rest.slice(0, 2 if l == 4 else 3)), ask = [say(q.word), "rs2_team"], words = "Which letters are missing?", won = [say(q.word)]}

# ---------------------------------------------------------------- word mail
static func pool_for(l: int) -> Array:
	var d := words()
	match l:
		0: return d.steps[0].slice(0, 20) + ["cat", "dog", "sun", "bus"]
		1: return d.steps[0]
		2: return d.steps[1]
		3: return d.steps[2]
		4: return d.steps[3]
	return d.steps[3] + d.steps[4]

static func _house(l: int, r: RandomNumberGenerator) -> Dictionary:
	var pool := pool_for(l)
	# Words that are not known yet come up more often
	var w: String = one(r, pool)
	if load("res://siren/scripts/ReadJob.gd").knows(w): w = one(r, pool)
	return {toy = "drive", key = w, word = w, answer = w, choices = choices(r, w, others(r, w, 2, l in [3, 5] or l == 4 and r.randf() < 0.5, pool)), ask = ["rr_house", say(w)], words = w, won = [say(w)]}

# ---------------------------------------------------------------- trucks to fill
static func _load(l: int, r: RandomNumberGenerator) -> Dictionary:
	var d := data()
	match l:
		0:
			var set_of: Array = mix(r, one(r, d.rhymes.filter(func(x): return x.size() >= 3)))
			var want: String = set_of[0]
			var good: Array = set_of.slice(1, 3)
			var bad: Array = []
			for f in mix(r, d.rhymes):
				if f.has(want): continue
				var w: String = one(r, f)
				if w[0] != want[0] and bad.size() < 3: bad.append(w)
			return {toy = "belong", key = want, sign = want, sign_pic = true, items = mix(r, good + bad), good = good, pics = true, ask = ["rs2_rhyme", say(want)], words = "What rhymes with %s?" % want, won = [say(want)] + good.map(say), no = ["rs2_norhyme", say(want)]}
		1:
			var two := mix(r, d.families.keys())
			var a: String = two[0]
			var b: String = two.filter(func(x): return x != a and x[0] != a[0] and x[1] != a[1])[0]
			var items := mix(r, mix(r, d.families[a]).slice(0, 3) + mix(r, d.families[b]).slice(0, 3))
			return {toy = "sort", key = a + b, signs = ["-" + a, "-" + b], items = items.map(func(w): return {w = w, to = 0 if d.families[a].has(w) else 1}), pics = false, ask = ["rs2_family"], words = "Look at the end of each word", won = ["yes1"], no = ["rs2_nofamily"]}
		2:
			var items: Array = []
			for n in 3: for w in mix(r, d.beats[str(n + 1)]).slice(0, 2): items.append({w = w, to = n})
			items = mix(r, items).slice(0, 5)
			return {toy = "sort", key = str(items), signs = ["1", "2", "3"], beats = true, items = items, pics = true, ask = ["rs2_beats"], words = "How many beats?", won = ["yes1"], no = ["rs2_nobeats"]}
		3:
			var v: String = one(r, d.vowels.keys())
			var tags: Array = {a = ["cat", "cake"], e = ["bed", "bee"], i = ["pig", "kite"], o = ["dog", "boat"], u = ["cup", "moon"]}[v]
			var s := mix(r, d.vowels[v][0].filter(func(w): return not w in tags)).slice(0, 3)
			var g := mix(r, d.vowels[v][1].filter(func(w): return not w in tags)).slice(0, 2 + r.randi() % 2)
			var items := mix(r, s.map(func(w): return {w = w, to = 0}) + g.map(func(w): return {w = w, to = 1}))
			return {toy = "sort", key = v, signs = tags, sign_pics = true, items = items, pics = true, words_too = true, ask = ["rs2_vowel", say(tags[0]), "rs2_or", say(tags[1])], words = "Which one does it sound like?", won = ["yes1"], no = ["rs2_novowel"]}
		4:
			var v := mix(r, d.verbs).slice(0, 5)
			var items: Array = []
			for i in v.size(): items.append({w = v[i] + ("ing" if i % 2 else "ed"), to = i % 2})
			return {toy = "sort", key = str(v), signs = ["yesterday", "right now"], items = mix(r, items), pics = false, ask = ["rs2_when"], words = "Yesterday, or right now?", won = ["yes1"], no = ["rs2_nowhen"]}
	var p := mix(r, d.plurals).slice(0, 5)
	var items: Array = []
	for i in p.size(): items.append({w = p[i][1 if i % 2 == 0 else 0], to = 1 if i % 2 == 0 else 0})
	return {toy = "sort", key = str(p), signs = ["just one", "more than one"], items = mix(r, items), pics = false, ask = ["rs2_many"], words = "Just one, or more than one?", won = ["yes1"], no = ["rs2_nomany"]}

# ---------------------------------------------------------------- the crane builds words
static func _tray(r: RandomNumberGenerator, parts: Array, extra: Array, n: int) -> Array:
	return mix(r, parts + mix(r, extra.filter(func(c): return not c in parts)).slice(0, n))

static func _spell(l: int, r: RandomNumberGenerator, i: int, deck: Dictionary) -> Dictionary:
	var d := data()
	var letters := Array("abcdefghilmnoprstuw".split(""))
	var q := {toy = "spell", ghost = l == 0, pic = true}
	match l:
		0, 1:
			q.word = one(r, Phonics.fit(d.cvc.filter(func(w): return w.length() == 3), func(x): return x, 6))
			q.parts = Array(q.word.split(""))
			q.tray = _tray(r, q.parts, letters, [1, 3][l])
		2:
			if not deck.has("chain"): deck.chain = one(r, Phonics.fit(d.chains, func(x): return x.reduce(func(a, b): return a if Phonics.hard(a) >= Phonics.hard(b) else b), 4))
			var a: String = deck.chain[i]
			q.word = deck.chain[i + 1]
			q.from = a
			q.parts = Array(q.word.split(""))
			var at := 0
			for k in 3: if a[k] != q.word[k]: at = k
			q.at = at
			q.tray = _tray(r, [q.word[at]], letters.filter(func(c): return c != a[at] and (c in "aeiou") == (q.word[at] in "aeiou")), 3)
			q.pic = ResourceLoader.exists("res://art/e_%s.png" % q.word)
		3:
			q.parts = one(r, Phonics.fit(d.chunks, func(x): return "".join(x), 6))
			q.word = "".join(q.parts)
			q.tray = _tray(r, q.parts, ["sh", "ch", "ck", "th", "a", "o", "t", "m", "e"], 2)
			q.pic = ResourceLoader.exists("res://art/e_%s.png" % q.word)
		4:
			q.word = one(r, Phonics.fit(d.silent, func(x): return x, 6))
			q.parts = Array(q.word.split(""))
			q.tray = _tray(r, q.parts, letters.filter(func(c): return c != "e"), 1)
		5:
			q.parts = one(r, d.parts)
			q.word = "".join(q.parts)
			q.tray = _tray(r, q.parts, d.parts.filter(func(p): return p[0] != q.parts[0]).map(func(p): return p[0]) + ["ing", "er", "ly"], 2)
	if l < 5: q.step = Phonics.hard(q.word)
	q.key = q.word
	q.ask = ["rs2_change", say(q.from), "rs2_into", say(q.word)] if l == 2 else ["rr_build", say(q.word)]
	q.words = "Change  %s  into  %s" % [q.from, q.word] if l == 2 and i == 0 else "Change  %s  to a new word" % q.from if l == 2 else "Build the word  " + q.word if l == 0 else "Build the word you hear"
	q.won = (["rs2_quiet_e"] if l == 4 else ["rr_spells"]) + [say(q.word)]
	return q

# ---------------------------------------------------------------- the word bus
static func _ride(l: int, r: RandomNumberGenerator) -> Dictionary:
	var d := data()
	match l:
		0:
			var g: Dictionary = one(r, d.groups)
			var good := mix(r, g.words).slice(0, 3)
			var bad: Array = []
			var clash := {"things that go": ["things with wheels", "things in the sky"], "things with wheels": ["things that go"], "things in the sky": ["things that go", "animals"], "animals": ["things in the sky"]}
			for o in mix(r, d.groups):
				if o.name == g.name or o.name in clash.get(g.name, []): continue
				var w: String = one(r, o.words)
				if not g.words.has(w) and not bad.has(w) and bad.size() < 2: bad.append(w)
			return {toy = "belong", key = g.name + str(good), sign = g.name, items = mix(r, good + bad), good = good, pics = true, bus = true, ask = ["rd_%d" % int(g.line)], words = "Who rides this bus?", won = ["yes1"], no = ["rs2_nogroup"]}
		1:
			var can: Array = Phonics.fit(d.cvc + d.digraphs.map(func(q): return q.word), func(x): return x, 8)
			var w: String = one(r, can)
			return {toy = "pick", key = w, step = Phonics.hard(w), prompt = {text = w}, choices = choices(r, w, others(r, w, 2, true, can)), answer = w, pics = true, ask = ["rs2_readit"], hidden = true, words = "Read the word. Find its picture.", won = [say(w)]}
		2:
			var p: Array = mix(r, one(r, d.opposites))
			var rest: Array = []
			for o in mix(r, d.opposites): if not o.has(p[0]) and rest.size() < 2: rest.append(one(r, o))
			return {toy = "pick", key = p[0], prompt = {text = p[0]}, choices = choices(r, p[1], rest), answer = p[1], ask = ["rs2_opposite", say(p[0])], words = "What is the opposite?", won = [say(p[0]), say(p[1])]}
		3:
			var q: Dictionary = one(r, d.riddles)
			return {toy = "pick", key = q.text, prompt = {text = q.text}, choices = choices(r, q.right, q.wrong), answer = q.right, pics = true, ask = ["rd_%d" % int(q.say), "rs2_whatami"], words = "What am I?", won = [say(q.right)]}
		4:
			var c: Array = one(r, d.compounds)
			var w: String = c[0] + c[1]
			var rest := mix(r, d.compounds.filter(func(x): return x != c)).slice(0, 2).map(func(x): return x[0] + x[1])
			return {toy = "pick", key = w, prompt = {two = c}, choices = choices(r, w, rest), answer = w, ask = [say(c[0]), "ui_plus", say(c[1]), "rs2_makes"], words = "Put them together", won = [say(w)]}
	var f: Array = one(r, d.fixes)
	var o: Array = one(r, d.fixes.filter(func(x): return x[2] != f[2] and x[1][0] != f[1][0]))
	return {toy = "pick", key = f[1], prompt = {text = f[0]}, choices = choices(r, f[1], [f[2], o[1]]), answer = f[1], ask = ["rd_%d" % int(f[3])], words = "One word that means...", won = [say(f[1])]}

# ---------------------------------------------------------------- sentences and stories
static func _read(l: int, r: RandomNumberGenerator) -> Dictionary:
	if l < 3:
		var all: Array = words().sentences
		var ok := range(all.size()).filter(func(i): return (all[i].kind == "place" if l == 1 else all[i].kind != "place" and (all[i].step == 0 if l == 0 else all[i].step > 0)))
		var i: int = one(r, ok)
		var s: Dictionary = all[i]
		var cards := scenes_for(r, s)
		return {toy = "read", key = s.text, lines = [s.text], says = ["rs_%d" % i], scenes = mix(r, cards), answer = cards[0], ask = ["rs_%d" % i, "rr_goes"], words = "Which picture goes with it?", won = ["rs_%d" % i], word = s.get("what", "ball")}
	var set_of: Array = data()[["who", "why", "order"][l - 3]]
	var q: Dictionary = one(r, set_of).duplicate()
	var pics: bool = l == 3
	var says: Array = q.say.map(func(i): return "rd_%d" % int(i))
	return {toy = "read", key = q.ask, lines = q.lines, says = says, question = q.ask, choices = choices(r, q.right, q.wrong), answer = q.right, pics = pics, ask = says + ["rd_%d" % int(q.ask_say)], words = q.ask, won = [say(q.right)] if pics or int(q.right_say) < 0 else ["rd_%d" % int(q.right_say)],
		voices = {} if pics else _voices(q)}

static func _voices(q: Dictionary) -> Dictionary:
	var out := {q.right: "rd_%d" % int(q.right_say)}
	for i in q.wrong.size(): out[q.wrong[i]] = "rd_%d" % int(q.wrong_say[i])
	return out

## Three pictures for a sentence. The first is the right one, the others miss just the word that matters.
static func scenes_for(r: RandomNumberGenerator, s: Dictionary) -> Array:
	var names: Array = words().nouns.keys()
	match s.kind:
		"count":
			var n := mix(r, [1, 2, 3, 4, 5].filter(func(x): return x != int(s.n)))
			return [{what = s.what, n = int(s.n)}, {what = s.what, n = n[0]}, {what = s.what, n = n[1]}]
		"color":
			var c := mix(r, TINTS.keys().filter(func(x): return x != s.color))
			return [{ball = s.color}, {ball = c[0]}, {ball = c[1]}]
		"place": return [{what = s.what, where = s.where}] + ["in", "on", "under"].filter(func(w): return w != s.where).map(func(w): return {what = s.what, where = w})
		"size":
			var o: String = others(r, s.what, 1, false, names)[0]
			return [{what = s.what, size = s.size}, {what = s.what, size = "big" if s.size == "little" else "little"}, {what = o, size = s.size}]
	var free := names.filter(func(w): return not s.text.to_lower().contains(w))
	return [{what = s.what}] + others(r, s.what, 2, false, free).map(func(w): return {what = w})
