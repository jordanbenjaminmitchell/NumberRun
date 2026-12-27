extends Control
## For grown-ups: how each child is doing on their path, this week, which facts are known, and all the players.
var main
var tab := "path"
var about := 0             # whose path is shown
var note := ""
var sure := 0
var grade := 0
var party := 0              # whose birthday is being set
var when := [1, 1]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const LONG := [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
## Every math standard for K, 1 and 2, in a few plain words.
const STANDARDS := [
	{"K.CC.1": "Count to 100", "K.CC.2": "Count on from any number", "K.CC.3": "Write 0 to 20", "K.CC.4": "Counting tells how many", "K.CC.5": "How many, up to 20", "K.CC.6": "More, fewer, the same", "K.CC.7": "Compare two numbers", "K.OA.1": "Show adding and taking away", "K.OA.2": "Stories within 10", "K.OA.3": "Split numbers to 10", "K.OA.4": "What makes ten",
	"K.OA.5": "Facts within 5", "K.NBT.1": "11 to 19 is ten and more", "K.MD.1": "Long, heavy, tall", "K.MD.2": "Compare two things", "K.MD.3": "Sort and count", "K.G.1": "Above, below, behind", "K.G.2": "Name shapes", "K.G.3": "Flat or solid", "K.G.4": "Compare shapes", "K.G.5": "Build and draw shapes", "K.G.6": "Make bigger shapes"},
	{"1.OA.1": "Stories within 20", "1.OA.2": "Add three numbers", "1.OA.3": "Flip and group", "1.OA.4": "Take away as a missing part", "1.OA.5": "Count on to add", "1.OA.6": "Add within 20", "1.OA.7": "What = means", "1.OA.8": "Find the missing number", "1.NBT.1": "Count to 120", "1.NBT.2": "Tens and ones", "1.NBT.3": "Compare two-digit numbers",
	"1.NBT.4": "Add within 100", "1.NBT.5": "10 more, 10 less", "1.NBT.6": "Take away tens", "1.MD.1": "Order three lengths", "1.MD.2": "Measure with tiles", "1.MD.3": "Hours and half hours", "1.MD.4": "Three kinds of data", "1.G.1": "What makes a shape", "1.G.2": "Put shapes together", "1.G.3": "Halves and fourths"},
	{"2.OA.1": "Two-step stories", "2.OA.2": "Facts within 20 by heart", "2.OA.3": "Odd and even", "2.OA.4": "Equal rows", "2.NBT.1": "Hundreds, tens and ones", "2.NBT.2": "Count by 5s, 10s, 100s", "2.NBT.3": "Read numbers to 1,000", "2.NBT.4": "Compare three-digit numbers", "2.NBT.5": "Add and subtract to 100", "2.NBT.6": "Add four numbers", "2.NBT.7": "Add and subtract to 1,000",
	"2.NBT.8": "10 or 100 more or less", "2.NBT.9": "Say why it works", "2.MD.1": "Use a ruler", "2.MD.2": "Two units, same thing", "2.MD.3": "Estimate length", "2.MD.4": "How much longer", "2.MD.5": "Length stories", "2.MD.6": "Number line", "2.MD.7": "Time to five minutes", "2.MD.8": "Money", "2.MD.9": "Line plots", "2.MD.10": "Picture and bar graphs",
	"2.G.1": "Shapes from clues", "2.G.2": "Rows of squares", "2.G.3": "Halves, thirds, fourths"},
	{"RF.K.1a": "Words go left to right", "RF.K.1d": "Know every letter", "RF.K.2a": "Rhymes", "RF.K.2b": "Beats in a word", "RF.K.2c": "Word families", "RF.K.2d": "First and last sounds", "RF.K.2e": "Change one sound", "RF.K.3a": "A sound for each letter", "RF.K.3b": "Short vowels", "RF.K.3c": "First sight words", "RF.K.3d": "Look-alike words", "RF.K.4": "First sentences", "L.K.1a": "Write many letters", "L.K.1b": "Things and doings", "L.K.1e": "In, on, under", "L.K.1f": "Build a sentence", "L.K.2a": "Big letter at the start", "L.K.2b": "Period or question mark", "L.K.2d": "Spell simple words", "L.K.5a": "Sort into groups", "L.K.5b": "Opposites", "RL.K.1": "Questions about a story", "RL.K.3": "Who and where in a story", "RI.K.1": "Questions about true facts"},
	{"RF.1.1a": "What a sentence looks like", "RF.1.2a": "Short or long vowel", "RF.1.2b": "Blend sounds", "RF.1.2d": "Every sound in a word", "RF.1.3a": "Letter teams: sh, ch", "RF.1.3b": "Sound out a word", "RF.1.3c": "Quiet e, vowel teams", "RF.1.3d": "Count beats to read", "RF.1.3e": "Two-part words", "RF.1.3f": "Words with -ed, -ing", "RF.1.3g": "Grade 1 sight words", "RF.1.4a": "Read and understand", "L.1.1a": "Write every letter", "L.1.1c": "One or more than one", "L.1.1e": "Now, or before", "L.1.1g": "And, but, or, because", "L.1.1j": "Longer sentences", "L.1.2b": "Marks at the end", "L.1.2d": "Spell with letter teams", "L.1.5b": "Words from clues", "L.1.5d": "Words that mean the same", "RL.1.1": "Who and what", "RL.1.2": "Tell a story again", "RL.1.3": "What a story is about", "RI.1.1": "Learn from true facts", "RF.2.3a": "Short and long vowels", "RF.2.3b": "More vowel teams", "RF.2.3f": "Grade 2 sight words", "L.2.1b": "Feet, mice, children", "L.2.4b": "Word beginnings", "L.2.4d": "Two words in one", "RL.2.1": "Why it happened", "RL.2.2": "What a story teaches", "RL.2.3": "What people do about it", "RL.2.5": "First, next, last"}]

const About := preload("res://scripts/About.gd")
## The back swipe closes what is open on the About page first.
func dismiss() -> bool:
	for c in get_children(): if (c is About or c.has_method("dismiss")) and not c.is_queued_for_deletion(): return c.dismiss()
	return false

func _ready() -> void:
	main.bank_time()
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func(): main.open("settings")))
	var tabs := ["path", "week", "facts", "standards", "mastery"] + (["cheers"] if range(3).any(Sound.has_cheer) else []) + ["players", "about"]
	if not tab in tabs: tab = "path"
	for i in tabs.size():
		var id: String = tabs[i]
		var wide := minf(180, (size.x - 176) / tabs.size())
		var b := Btn.make(Rect2(152 + maxf(0, size.x / 2 - 152 - wide * tabs.size() / 2) + i * wide, 24, wide - 8, 84), "", {about = "About", path = "My Path", week = "This week", facts = "Facts", standards = "Standards", mastery = "Mastery", cheers = "Cheers", players = "Players"}[id], Color("2f5d8a") if tab == id else Color("8d867b"), func():
			tab = id
			party = 0
			note = ""
			sure = 0
			build.call_deferred())
		b.size_px = 27 if wide > 165 else 23
		b.picked = tab == id
		add_child(b)
	if tab == "cheers":
		for i in 3:
			var x := size.x / 2 - 440 + i * 310
			var y := size.y / 2 - 20
			if Sound.has_cheer(i):
				add_child(Btn.make(Rect2(x, y + 112, 120, 90), "next", "", Color("4e7f4b"), func(): Sound.play_cheer(i)))
				add_child(Btn.make(Rect2(x + 130, y + 112, 120, 90), "trash", "", Color("8d867b"), func():
					Sound.erase_cheer(i)
					build.call_deferred()))
	if tab == "players": build_players()
	if tab == "about":
		var a := About.new()
		a.set_anchors_preset(PRESET_FULL_RECT)
		a.offset_top = 124
		add_child(a)
	if tab == "mastery":
		var m: Control = load("res://scripts/MasteryPage.gd").new()
		m.main = main
		m.set_anchors_preset(PRESET_FULL_RECT)
		m.offset_top = 124
		add_child(m)
	if tab == "path": build_path()
	if tab == "standards":
		for i in 5:
			var b := Btn.make(Rect2(size.x / 2 - 570, 132 + i * 96, 150, 84), "", ["Grade K", "Grade 1", "Grade 2", "Reading K", "Reading 1, 2"][i], Color("7a3e5d") if grade == i else Color("8d867b"), func():
				grade = i
				build.call_deferred())
			b.size_px = 30 if i < 3 else 24
			b.picked = grade == i
			add_child(b)
	queue_redraw()

func draw_about() -> void: pass      # About.gd draws itself
func draw_mastery() -> void: pass    # and so does MasteryPage.gd

# ---------------------------------------------------------------- my path
static func name_px(s: String) -> int:
	var sz := 28
	while sz > 12 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 170: sz -= 1
	return sz

func path_card() -> Rect2: return Rect2(size.x / 2 - 408, 132, 978, size.y - 168)

func build_path() -> void:
	if not about in Save.players(): about = Save.who
	var list := Save.players()
	for i in list.size():
		var id: int = list[i]
		var b := Btn.make(Rect2(size.x / 2 - 570, 132 + i * 104, 150, 92), "", "", Color("7a3e5d") if about == id else Color("8d867b"), func():
			about = id
			note = ""
			build.call_deferred())
		b.picked = about == id
		b.set_meta("read", Save.name_of(id))
		b.draw_more = func(q: Btn, c: Vector2):
			Art.number(q, Save.face(id), Vector2(30, c.y + 20), 40)
			var s := Save.name_of(id)
			var sz := 27
			while sz > 12 and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 88: sz -= 1
			Art.text(q, s, Vector2(98, c.y), sz, Art.CREAM)
		add_child(b)
	var c := Save.file_of(about)
	if not Way.started(c): return
	var r := path_card()
	for i in Way.STRANDS.size():
		var s: String = Way.STRANDS[i]
		for k in 2:
			var b := Btn.make(Rect2(r.end.x - 156 + k * 70, r.position.y + 152 + i * 72, 62, 62), "", ["\u2212", "+"][k], Color(["8a5a3a", "4e7f4b"][k]), func():
				var f := Save.file_of(about)
				Way.set_skill(f, s, Way.skill(f, s) + [-0.8, 0.8][k])
				f.set_value("path", "now", {})
				Save.keep_file(about, f)
				note = "The next stops will be %s." % ["easier", "harder"][k]
				build.call_deferred())
			b.size_px = 40
			b.set_meta("read", ["Easier", "Harder"][k])
			add_child(b)
	var copy := Btn.make(Rect2(r.end.x - 226, r.end.y - 96, 206, 76), "", "Copy as text", Color("2f5d8a"), func():
		DisplayServer.clipboard_set(path_words(about))
		note = "Copied! Paste it into a message."
		queue_redraw())
	copy.size_px = 27
	add_child(copy)

## The name of a standard in plain words.
static func plain(code: String) -> String:
	for g in STANDARDS: if g.has(code): return g[code]
	return code

func path_sum(id: int) -> Dictionary:
	var c := Save.file_of(id)
	var days := Save.week(c)
	var out := Way.week(c, days[0].date)
	out.days = 0
	out.secs = 0
	out.tries = 0
	out.right = 0
	for d in days:
		if d.size() > 2: out.days += 1
		for k in ["secs", "tries", "right"]: out[k] += d.get(k, 0)
	return out

## The same page as a short message.
func path_words(id: int) -> String:
	var c := Save.file_of(id)
	var w := path_sum(id)
	var out := "%s this week: %d %s on My Path, %d %s of play, %d minutes.\n" % [Save.name_of(id), w.stops, "stop" if w.stops == 1 else "stops", w.days, "day" if w.days == 1 else "days", int(round(w.secs / 60.0))]
	if w.learned.size(): out += "Learned: %s.\n" % ", ".join(w.learned.map(plain))
	if w.working.size(): out += "Practicing: %s.\n" % ", ".join(w.working.slice(0, 8).map(plain))
	if w.waiting.size(): out += "Time to check again: %s.\n" % ", ".join(w.waiting.slice(0, 8).map(plain))
	out += "Known so far: %d of %d skills tried.\n" % [w.known, w.seen]
	for s in Way.STRANDS: out += "%s: %s.\n" % [Way.STRAND_NAMES[s], Way.grade(Way.skill(c, s))]
	out += "Sounds to read with: step %d of %d (%s).\n" % [Phonics.step(c), Phonics.LAST, Phonics.NAMES[Phonics.step(c) - 1]]
	return out

func draw_path() -> void:
	var r := path_card()
	Art.panel(self, r, Art.CREAM)
	var c := Save.file_of(about)
	var who := Save.name_of(about)
	if not Way.started(c):
		Art.text(self, "%s has not opened My Path yet." % who, r.get_center() - Vector2(0, 24), 34, Art.INK)
		Art.text(self, "It starts with one question, and then finds the right level by itself.", r.get_center() + Vector2(0, 28), 25, Color("6b6257"))
		return
	var w := path_sum(about)
	Art.text(self, who + " this week", r.position + Vector2(r.size.x / 2, 34), 34, Color("7a3e5d"))
	var facts := [[str(w.stops), "stop" if w.stops == 1 else "stops"], [str(w.days), "day" if w.days == 1 else "days"], [str(int(round(w.secs / 60.0))), "minutes"], ["%d%%" % int(round(100.0 * w.right / w.tries)) if w.tries else "0%", "right first time"]]
	for i in 4:
		var p := r.position + Vector2(130 + i * 240, 84)
		Art.text(self, facts[i][0], p, 42, Art.INK)
		Art.text(self, facts[i][1], p + Vector2(0, 34), 22, Color("6b6257"))
	draw_line(r.position + Vector2(24, 144), Vector2(r.end.x - 24, r.position.y + 144), Color("d8cbb0"), 3)
	# Where each strand is, on a road from kindergarten to grade 2
	for i in Way.STRANDS.size():
		var s: String = Way.STRANDS[i]
		var y := r.position.y + 160 + i * 72
		var v := Way.skill(c, s)
		words_at(Way.STRAND_NAMES[s], Vector2(r.position.x + 440, y), 23, Art.INK)
		var bar := Rect2(r.position.x + 440, y + 18, 350, 16)
		for g in 3: draw_rect(Rect2(bar.position.x + g * bar.size.x / 3, bar.position.y, bar.size.x / 3 - 4, 16), Color("e3d7bd"))
		for g in 3: draw_rect(Rect2(bar.position.x + g * bar.size.x / 3, bar.position.y, (bar.size.x / 3 - 4) * clampf(v / 4 - g, 0, 1), 16), Color("4e7f4b"))
		words_at(Way.grade(v) + (". Sounds: %d of %d, now %s" % [Phonics.step(c), Phonics.LAST, Phonics.NAMES[Phonics.step(c) - 1]] if s == "read" else ""), Vector2(r.position.x + 440, y + 45), 19, Color("6b6257"))
	# What is new and what needs work
	var lists := [["Learned this week", w.learned, Color("4e7f4b"), "It takes proof on two different days."], ["Practicing now", w.working, Color("b55a1c"), "Nothing needs practice right now."]]
	var top := r.position.y + 170
	var tall := (r.end.y - top - 34) / 2
	for i in 2:
		var y := top + i * tall
		words_at("%s: %d" % [lists[i][0], lists[i][1].size()], Vector2(r.position.x + 28, y), 25, lists[i][2])
		var fits := int((tall - 34) / 28)
		if lists[i][1].is_empty(): words_at(lists[i][3], Vector2(r.position.x + 28, y + 32), 19, Color("6b6257"))
		for k in mini(lists[i][1].size(), fits):
			var more: bool = k == fits - 1 and lists[i][1].size() > fits
			words_at("and %d more" % (lists[i][1].size() - k) if more else plain(lists[i][1][k]), Vector2(r.position.x + 28, y + 32 + k * 28), 21, Art.INK)
	var line := r.end.y - 68
	var n: Dictionary = Way.get_(c, "now", {})
	var next: String = note
	if next == "" and n.has("mode"): next = "Next: %s, level %d" % [Levels.PLACES[n.mode][(int(n.level) - 1) / 6][1], (int(n.level) - 1) % 6 + 1]
	elif next == "" and n.has("what"): next = "Next: " + ("a story book" if n.what == "book" else "a reading rescue")
	elif next == "": next = "%d stops so far" % Way.total(c)
	if note == "" and n.has("focus"): next = "Next: %s, in My Garden" % plain(n.focus)
	words_at(next, Vector2(r.position.x + 440, line), 21, Color("7a3e5d"), 300)
	if w.waiting.size(): words_at("Time to check again: %d, in My Garden" % w.waiting.size(), Vector2(r.position.x + 28, r.end.y - 24), 19, Color("2f5d8a"))
	words_at("Minus is easier, plus is harder.", Vector2(r.position.x + 440, line + 30), 19, Color("6b6257"))

## "June 5", or an invitation to fill it in.
static func bday_words(id: int) -> String:
	var d := Season.bday(id)
	return "%s %d" % [MONTHS[int(d.left(2)) - 1].left(3), int(d.right(2))] if d != "" else "Birthday"

func build_bday() -> void:
	var c := Vector2(size.x / 2, 330)
	for i in 2:
		for d in [-1, 1]:
			var b := Btn.make(Rect2(c.x + (i * 2 - 1) * 200 + d * 122 - 44, c.y - 44, 88, 88), "minus" if d < 0 else "plus", "", Color("8a5a3a") if d < 0 else Color("4e7f4b"), func():
				var most: int = 12 if i == 0 else LONG[when[0] - 1]
				when[i] = posmod(when[i] - 1 + d, most) + 1
				when[1] = mini(when[1], LONG[when[0] - 1])
				queue_redraw())
			b.set_meta("read", ["Month", "Day"][i])
			add_child(b)
	var done := func(d: String):
		Season.set_bday(party, d)
		note = "The town will have a party on that day!" if d != "" else "No birthday is set now."
		party = 0
		build.call_deferred()
	var ok := Btn.make(Rect2(c.x - 300, c.y + 90, 290, 88), "check", "Save", Color("4e7f4b"), func(): done.call("%02d-%02d" % when))
	var no := Btn.make(Rect2(c.x + 10, c.y + 90, 290, 88), "", "Do not use one", Color("8d867b"), func(): done.call(""))
	for b in [ok, no]:
		b.size_px = 32
		add_child(b)

func draw_bday() -> void:
	var c := Vector2(size.x / 2, 330)
	Art.panel(self, Rect2(c.x - 420, 150, 840, 400), Art.CREAM)
	Art.text(self, "When is the birthday of %s?" % Save.name_of(party), Vector2(c.x, 200), 36, Color("7a3e5d"))
	Art.text(self, "Only the month and the day, kept on this phone.", Vector2(c.x, 244), 23, Art.INK)
	Art.text(self, MONTHS[when[0] - 1].left(3), Vector2(c.x - 200, c.y), 48, Art.INK)
	Art.text(self, str(when[1]), Vector2(c.x + 200, c.y), 56, Art.INK)

func build_players() -> void:
	if party and not party in Save.players(): party = 0
	if party: return build_bday()
	var list := Save.players()
	for i in list.size():
		var id: int = list[i]
		var y := 150 + i * 84
		var cake := Btn.make(Rect2(size.x / 2 - 290, y, 150, 72), "", bday_words(id), Color("b0476a") if Season.bday(id) != "" else Color("8d867b"), func():
			party = id
			var d := Season.bday(id)
			when = [int(d.left(2)), int(d.right(2))] if d != "" else [1, 1]
			note = ""
			build.call_deferred())
		cake.size_px = 27
		cake.set_meta("read", "Birthday")
		add_child(cake)
		if id != 1:
			var b := Btn.make(Rect2(size.x / 2 - 130, y, 150, 72), "", "Sure?" if sure == id else "Remove", Color("c4472d") if sure == id else Color("8d867b"), func():
				if sure == id:
					Save.remove_player(id)
					sure = 0
					note = "Removed."
				else:
					sure = id
					note = "This erases everything %s has earned. Tap again to do it." % Save.name_of(id)
				build.call_deferred())
			b.size_px = 26
			add_child(b)
	var copy := Btn.make(Rect2(size.x / 2 + 60, 330, 220, 90), "", "Copy code", Color("2f5d8a"), func():
		DisplayServer.clipboard_set(Save.to_code())
		note = "Copied! Send it to the other phone, then tap Paste code there."
		queue_redraw())
	var paste := Btn.make(Rect2(size.x / 2 + 300, 330, 220, 90), "", "Paste code", Color("4e7f4b"), func():
		var full := Save.players().size() >= Save.MOST
		var id := Save.from_code(DisplayServer.clipboard_get())
		note = "%s is here now!" % Save.name_of(id) if id else ("All four places are taken. Remove a player first." if full else "That does not look like a whole code. Copy it again.")
		build.call_deferred())
	for b in [copy, paste]:
		b.size_px = 30
		add_child(b)
	# Only there when something went wrong
	if Crumbs.stops().size():
		var tell := Btn.make(Rect2(size.x / 2 - 170, size.y - 112, 340, 84), "", "Copy problem report", Color("8d867b"), func():
			DisplayServer.clipboard_set("%s" % "\n".join(Crumbs.stops()))
			DisplayServer.clipboard_set(Crumbs.report())
			note = "Copied! The game stopped by itself, and this says where. Paste it to whoever looks after the game."
			queue_redraw())
		tell.size_px = 28
		add_child(tell)

func draw_players() -> void:
	if party: return draw_bday()
	var list := Save.players()
	Art.panel(self, Rect2(size.x / 2 - 560, 132, 600, 352), Art.CREAM)
	for i in list.size():
		var y := 186.0 + i * 84
		Art.number(self, Save.face(list[i]), Vector2(size.x / 2 - 506, y + 28), 56)
		Art.text(self, Save.name_of(list[i]), Vector2(size.x / 2 - 384, y - (10 if list[i] == Save.who else 0)), name_px(Save.name_of(list[i])), Art.INK)
		if list[i] == Save.who: Art.text(self, "now", Vector2(size.x / 2 - 384, y + 22), 20, Color("6b6257"))
	Art.panel(self, Rect2(size.x / 2 + 50, 132, 510, 352), Art.CREAM)
	Art.text(self, "Move to a new phone", Vector2(size.x / 2 + 305, 172), 34, Color("7a3e5d"))
	for i in 3: Art.text(self, ["Copy %s's code and text or email it." % Save.name_of(), "On the new phone, copy that message", "and tap Paste code. Paint is not included."][i], Vector2(size.x / 2 + 305, 218 + i * 34), 23, Art.INK)
	if note != "":
		Art.panel(self, Rect2(size.x / 2 - 560, 504, 1120, 78), Color("f6d68a"))
		Art.text(self, note, Vector2(size.x / 2, 543), 28, Art.INK)

static func words(k: String) -> String:
	var s := k.replace("-", "\u2212")
	if not k.begins_with("clock"): return s
	s = s.trim_prefix("clock").replace(" over", "")
	s = s[0] + ("1 hour" if s.substr(1) == "60" else s.substr(1) + " min")
	return s + (" into a new hour" if k.ends_with("over") else "")

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	call("draw_" + tab)

func draw_week() -> void:
	var w := Save.week()
	var sum := {tries = 0, right = 0, levels = 0, secs = 0, days = 0}
	var top := 10
	for d in w:
		for k in ["tries", "right", "levels", "secs"]: sum[k] += d.get(k, 0)
		if d.size() > 2: sum.days += 1
		top = maxi(top, d.get("tries", 0))
	var card := Rect2(size.x / 2 - 560, 132, 640, size.y - 168)
	Art.panel(self, card, Art.CREAM)
	Art.text(self, "Questions answered each day", card.position + Vector2(320, 38), 28, Art.INK)
	var floor_y := card.end.y - 62
	var tall := card.size.y - 170
	for i in 7:
		var d: Dictionary = w[i]
		var x := card.position.x + 62 + i * 86
		var n: int = d.get("tries", 0)
		var h := tall * n / top
		var hr: float = tall * d.get("right", 0) / top
		draw_rect(Rect2(x - 26, floor_y - h, 52, h), Color("d9b48a"))
		draw_rect(Rect2(x - 26, floor_y - hr, 52, hr), Color("4e7f4b"))
		draw_line(Vector2(x - 34, floor_y), Vector2(x + 34, floor_y), Art.INK, 3)
		if n: Art.text(self, str(n), Vector2(x, floor_y - h - 22), 26, Art.INK)
		Art.text(self, "Today" if i == 6 else d.weekday, Vector2(x, floor_y + 28), 24, Art.INK)
	draw_rect(Rect2(card.position + Vector2(130, 66), Vector2(22, 22)), Color("4e7f4b"))
	Art.text(self, "Right first time", card.position + Vector2(246, 77), 22, Art.INK)
	draw_rect(Rect2(card.position + Vector2(362, 66), Vector2(22, 22)), Color("d9b48a"))
	Art.text(self, "Needed help", card.position + Vector2(456, 77), 22, Art.INK)
	var side := Rect2(size.x / 2 + 100, 132, 460, 196)
	Art.panel(self, side, Art.CREAM)
	var facts := [[str(sum.days), "days played"], [str(int(round(sum.secs / 60.0))), "minutes"], [str(sum.levels), "levels finished"], ["%d%%" % int(round(100.0 * sum.right / sum.tries)) if sum.tries else "0%", "right first time"]]
	for i in 4:
		var p := side.position + Vector2(120 + (i % 2) * 220, 44 + (i / 2) * 92)
		Art.text(self, facts[i][0], p, 46, Color("7a3e5d"))
		Art.text(self, facts[i][1], p + Vector2(0, 38), 22, Art.INK)
	var low := Rect2(side.position.x, side.end.y + 18, 460, size.y - side.end.y - 54)
	var half := (low.size.y - 16) / 2
	fact_box(Rect2(low.position, Vector2(460, half)), "Learned this week", Save.newly_solid(), Color("4e7f4b"), "Four right in a row, on two days.")
	fact_box(Rect2(low.position + Vector2(0, half + 16), Vector2(460, half)), "Practice next", Save.shaky().keys(), Color("b55a1c"), "Nothing shaky right now.")

func fact_box(r: Rect2, title: String, list: Array, c: Color, empty: String) -> void:
	Art.panel(self, r, Art.CREAM)
	Art.text(self, title, r.position + Vector2(r.size.x / 2, 30), 27, c)
	if list.is_empty():
		Art.text(self, empty, r.position + Vector2(r.size.x / 2, r.size.y / 2 + 14), 21, Art.INK)
		return
	var x := r.position.x + 24
	var y := r.position.y + 72
	for i in list.size():
		var s := words(list[i])
		var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		if x + w > r.end.x - 20:
			x = r.position.x + 24
			y += 38
		if y > r.end.y - 18: break
		Art.text(self, s, Vector2(x + w / 2, y), 24, Art.INK)
		x += w + 26

func draw_standards() -> void:
	var r := Rect2(size.x / 2 - 408, 132, 978, size.y - 168)
	Art.panel(self, r, Art.CREAM)
	var list: Dictionary = STANDARDS[grade]
	var rows := int(ceil(list.size() / 2.0))
	var h := (r.size.y - 74) / rows
	var i := 0
	var tally := {strong = 0, solid = 0, close = 0, shaky = 0, new = 0, none = 0}
	for code in list:
		var g := Know.state(Save.cfg, code)
		var dry := Know.thirsty(Save.cfg, code)
		var p := r.position + Vector2(20 + (i / rows) * 484, 60 + (i % rows + 0.5) * h)
		var c: Color = {strong = Color("b98a1e"), solid = Color("4e7f4b"), close = Color("6f9f55"), shaky = Color("b55a1c"), new = Color("2f5d8a")}.get(g, Color("cbbfa9"))
		tally[g] += 1
		draw_colored_polygon(Art.snipped(p + Vector2(12, 0), 11, 12), c)
		if Know.known(g): draw_polyline(PackedVector2Array([p + Vector2(6, 0), p + Vector2(11, 5), p + Vector2(18, -6)]), Art.CREAM, 3, true)
		words_at(code, p + Vector2(32, 0), 21, Color("7a3e5d"))
		words_at(list[code], p + Vector2(124, 0), 21, Art.INK if g != "none" else Color("6b6257"), 256 if g != "none" else 350)
		if g != "none": words_at("ask again" if dry else {strong = "for good", solid = "known", close = "nearly", shaky = "practice", new = "not sure"}[g], p + Vector2(388, 0), 18, c)
		i += 1
	Art.text(self, "%d known,  %d nearly,  %d to practice,  %d not sure yet" % [tally.solid + tally.strong, tally.close, tally.shaky, tally.new], r.position + Vector2(r.size.x / 2, 32), 28, Art.INK)

func words_at(s: String, p: Vector2, sz: int, c: Color, wide := 0.0) -> void:
	while wide > 0 and sz > 13 and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > wide: sz -= 1
	draw_string(Art.read, p + Vector2(0, sz * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func draw_facts() -> void:
	var all: Dictionary = Save.facts()
	var got := {solid = [], shaky = [], new = []}
	for k in all:
		var g := Know.state(Save.cfg, k, Know.FACTS)
		got["solid" if Know.known(g) else "shaky" if g == "shaky" or Save.grade(all[k]) == "shaky" else "new"].append(k)
	var titles := [["solid", "Known", "4 right in a row, on 2 days", Color("4e7f4b")], ["shaky", "Needs practice", "Comes back more often", Color("b55a1c")], ["new", "Not sure yet", "Too few tries to tell", Color("2f5d8a")]]
	var h := size.y - 168
	var rows := int((h - 112) / 38)
	for i in 3:
		var q: Array = titles[i]
		var r := Rect2(size.x / 2 - 570 + i * 385, 132, 370, h)
		Art.panel(self, r, Art.CREAM)
		Art.text(self, "%s: %d" % [q[1], got[q[0]].size()], r.position + Vector2(185, 36), 32, q[3])
		Art.text(self, q[2], r.position + Vector2(185, 70), 22, Color("6b6257"))
		var list: Array = got[q[0]]
		list.sort()
		for j in mini(list.size(), rows * 2):
			var one := list.size() <= rows
			var wide: bool = list[j].begins_with("clock") or list[j].length() > 7
			Art.text(self, words(list[j]), r.position + Vector2(185 if one else 98 + (j / rows) * 174, 116 + (j % rows) * 38), (24 if one else 16) if wide else 27, Art.INK)
		if list.size() > rows * 2: Art.text(self, "and %d more" % (list.size() - rows * 2), r.position + Vector2(185, h - 16), 20, Color("6b6257"))
	if all.is_empty(): Art.text(self, "Play with Guess first turned on and facts show up here.", Vector2(size.x / 2, 132 + h / 2), 30, Art.INK, 16)

func draw_cheers() -> void:
	Art.panel(self, Rect2(size.x / 2 - 500, 150, 1000, 130), Art.CREAM)
	Art.text(self, "These play when a level is won.", Vector2(size.x / 2, 190), 32, Art.INK)
	Art.text(self, "Hear one, or throw it away.", Vector2(size.x / 2, 240), 27, Art.INK)
