extends Control
## For grown-ups: this week, which facts are solid, and family cheers.
var main
var tab := "week"
var recording := -1
var left := 0.0
var note := ""
var sure := 0
var grade := 0
## Every math standard for K, 1 and 2, in a few plain words.
const STANDARDS := [
	{"K.CC.1": "Count to 100", "K.CC.2": "Count on from any number", "K.CC.3": "Write 0 to 20", "K.CC.4": "Counting tells how many", "K.CC.5": "How many, up to 20", "K.CC.6": "More, fewer, the same", "K.CC.7": "Compare two numbers", "K.OA.1": "Show adding and taking away", "K.OA.2": "Stories within 10", "K.OA.3": "Split numbers to 10", "K.OA.4": "What makes ten",
	"K.OA.5": "Facts within 5", "K.NBT.1": "11 to 19 is ten and more", "K.MD.1": "Long, heavy, tall", "K.MD.2": "Compare two things", "K.MD.3": "Sort and count", "K.G.1": "Above, below, behind", "K.G.2": "Name shapes", "K.G.3": "Flat or solid", "K.G.4": "Compare shapes", "K.G.5": "Build and draw shapes", "K.G.6": "Make bigger shapes"},
	{"1.OA.1": "Stories within 20", "1.OA.2": "Add three numbers", "1.OA.3": "Flip and group", "1.OA.4": "Take away as a missing part", "1.OA.5": "Count on to add", "1.OA.6": "Add within 20", "1.OA.7": "What = means", "1.OA.8": "Find the missing number", "1.NBT.1": "Count to 120", "1.NBT.2": "Tens and ones", "1.NBT.3": "Compare two-digit numbers",
	"1.NBT.4": "Add within 100", "1.NBT.5": "10 more, 10 less", "1.NBT.6": "Take away tens", "1.MD.1": "Order three lengths", "1.MD.2": "Measure with tiles", "1.MD.3": "Hours and half hours", "1.MD.4": "Three kinds of data", "1.G.1": "What makes a shape", "1.G.2": "Put shapes together", "1.G.3": "Halves and fourths"},
	{"2.OA.1": "Two-step stories", "2.OA.2": "Facts within 20 by heart", "2.OA.3": "Odd and even", "2.OA.4": "Equal rows", "2.NBT.1": "Hundreds, tens and ones", "2.NBT.2": "Count by 5s, 10s, 100s", "2.NBT.3": "Read numbers to 1,000", "2.NBT.4": "Compare three-digit numbers", "2.NBT.5": "Add and subtract to 100", "2.NBT.6": "Add four numbers", "2.NBT.7": "Add and subtract to 1,000",
	"2.NBT.8": "10 or 100 more or less", "2.NBT.9": "Say why it works", "2.MD.1": "Use a ruler", "2.MD.2": "Two units, same thing", "2.MD.3": "Estimate length", "2.MD.4": "How much longer", "2.MD.5": "Length stories", "2.MD.6": "Number line", "2.MD.7": "Time to five minutes", "2.MD.8": "Money", "2.MD.9": "Line plots", "2.MD.10": "Picture and bar graphs",
	"2.G.1": "Shapes from clues", "2.G.2": "Rows of squares", "2.G.3": "Halves, thirds, fourths"},
	{"RF.K.1d": "Know every letter", "RF.K.2a": "Rhymes", "RF.K.2b": "Beats in a word", "RF.K.2c": "Word families", "RF.K.2d": "First and last sounds", "RF.K.2e": "Change one sound", "RF.K.3a": "A sound for each letter", "RF.K.3b": "Short vowels", "RF.K.3c": "First sight words", "RF.K.4": "First sentences", "L.K.1e": "In, on, under", "L.K.2d": "Spell simple words", "L.K.5a": "Sort into groups", "L.K.5b": "Opposites",
	"RF.1.2a": "Short or long vowel", "RF.1.2b": "Blend sounds", "RF.1.3a": "Letter teams: sh, ch", "RF.1.3b": "Sound out a word", "RF.1.3c": "Quiet e, vowel teams", "RF.1.3e": "Two-part words", "RF.1.3f": "Words with -ed, -ing", "RF.1.3g": "Grade 1 sight words", "RF.1.4a": "Read and understand", "RL.K.1": "Questions about a story", "RL.K.3": "Who and where in a story", "RL.1.1": "Who and what", "RL.1.3": "What a story is about", "L.1.5b": "Words from clues",
	"RF.2.3f": "Grade 2 sight words", "RL.2.1": "Why it happened", "RL.2.3": "What people do about it", "RL.2.5": "First, next, last", "L.2.1b": "Feet, mice, children", "L.2.4b": "Word beginnings", "L.2.4d": "Two words in one"}]

func _ready() -> void:
	main.bank_time()
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func(): main.open("settings")))
	for i in 5:
		var id: String = ["week", "facts", "standards", "cheers", "players"][i]
		var b := Btn.make(Rect2(size.x / 2 - 488 + i * 214, 24, 204, 84), "", ["This week", "Facts", "Standards", "Cheers", "Players"][i], Color("2f5d8a") if tab == id else Color("8d867b"), func():
			tab = id
			note = ""
			sure = 0
			build.call_deferred())
		b.size_px = 30
		b.picked = tab == id
		add_child(b)
	if tab == "cheers":
		for i in 3:
			var x := size.x / 2 - 440 + i * 310
			var y := size.y / 2 - 20
			add_child(Btn.make(Rect2(x, y, 250, 100), "mic", "Stop" if recording == i else "Record", Color("c4472d") if recording == i else Color("7a3e5d"), func(): record(i)))
			if Sound.has_cheer(i) and recording < 0:
				add_child(Btn.make(Rect2(x, y + 112, 120, 90), "next", "", Color("4e7f4b"), func(): Sound.play_cheer(i)))
				add_child(Btn.make(Rect2(x + 130, y + 112, 120, 90), "trash", "", Color("8d867b"), func():
					Sound.erase_cheer(i)
					build.call_deferred()))
	if tab == "players": build_players()
	if tab == "standards":
		for i in 4:
			var b := Btn.make(Rect2(size.x / 2 - 570, 132 + i * 96, 150, 84), "", ["Grade K", "Grade 1", "Grade 2", "Reading"][i], Color("7a3e5d") if grade == i else Color("8d867b"), func():
				grade = i
				build.call_deferred())
			b.size_px = 30
			b.picked = grade == i
			add_child(b)
	queue_redraw()

func build_players() -> void:
	var list := Save.players()
	for i in list.size():
		var id: int = list[i]
		var y := 150 + i * 84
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

func draw_players() -> void:
	var list := Save.players()
	Art.panel(self, Rect2(size.x / 2 - 560, 132, 600, 352), Art.CREAM)
	for i in list.size():
		var y := 186.0 + i * 84
		Art.number(self, Save.face(list[i]), Vector2(size.x / 2 - 506, y + 28), 56)
		Art.text(self, Save.name_of(list[i]) + ("  (now)" if list[i] == Save.who else ""), Vector2(size.x / 2 - 310, y), 28, Art.INK)
	Art.panel(self, Rect2(size.x / 2 + 50, 132, 510, 352), Art.CREAM)
	Art.text(self, "Move to a new phone", Vector2(size.x / 2 + 305, 172), 34, Color("7a3e5d"))
	for i in 3: Art.text(self, ["Copy %s's code and text or email it." % Save.name_of(), "On the new phone, copy that message", "and tap Paste code. Paint is not included."][i], Vector2(size.x / 2 + 305, 218 + i * 34), 23, Art.INK)
	if note != "":
		Art.panel(self, Rect2(size.x / 2 - 560, 504, 1120, 78), Color("f6d68a"))
		Art.text(self, note, Vector2(size.x / 2, 543), 28, Art.INK)

func record(i: int) -> void:
	if recording >= 0:
		finish()
	elif Sound.start_recording():
		recording = i
		left = 4.0
		build.call_deferred()

func finish() -> void:
	var i := recording
	recording = -1
	Sound.stop_recording(i)
	build.call_deferred()

func _process(d: float) -> void:
	if recording >= 0:
		left -= d
		queue_redraw()
		if left <= 0: finish()

func _exit_tree() -> void:
	if recording >= 0: Sound.stop_recording(recording)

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
	fact_box(Rect2(low.position, Vector2(460, half)), "New this week: solid", Save.newly_solid(), Color("4e7f4b"), "Three right in a row makes a fact solid.")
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
	var tally := {solid = 0, shaky = 0, new = 0}
	for code in list:
		var a: Array = Save.std(code)
		var g := Save.grade(a) if a.size() else ""
		var p := r.position + Vector2(20 + (i / rows) * 484, 60 + (i % rows + 0.5) * h)
		var c: Color = {solid = Color("4e7f4b"), shaky = Color("b55a1c"), new = Color("2f5d8a")}.get(g, Color("cbbfa9"))
		if g != "": tally[g] += 1
		draw_colored_polygon(Art.snipped(p + Vector2(12, 0), 11, 12), c)
		if g == "solid": draw_polyline(PackedVector2Array([p + Vector2(6, 0), p + Vector2(11, 5), p + Vector2(18, -6)]), Art.CREAM, 3, true)
		words_at(code, p + Vector2(32, 0), 21, Color("7a3e5d"))
		words_at(list[code], p + Vector2(124, 0), 21, Art.INK if g != "" else Color("6b6257"))
		if g != "": words_at({solid = "solid", shaky = "practice", new = "started"}[g], p + Vector2(390, 0), 19, c)
		i += 1
	Art.text(self, "%d solid,  %d to practice,  %d started" % [tally.solid, tally.shaky, tally.new], r.position + Vector2(r.size.x / 2, 32), 28, Art.INK)

func words_at(s: String, p: Vector2, sz: int, c: Color) -> void:
	draw_string(Art.read, p + Vector2(0, sz * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func draw_facts() -> void:
	var all: Dictionary = Save.facts()
	var got := {solid = [], shaky = [], new = []}
	for k in all: got[Save.grade(all[k])].append(k)
	var titles := [["solid", "Solid", "Last 3 right", Color("4e7f4b")], ["shaky", "Needs practice", "Comes back more often", Color("b55a1c")], ["new", "Just started", "Fewer than 3 tries", Color("2f5d8a")]]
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
	Art.text(self, "Record your voice for when a level is won.", Vector2(size.x / 2, 190), 32, Art.INK)
	Art.text(self, "Up to 4 seconds each. They stay on this device." if recording < 0 else "Recording... %d" % int(ceil(left)), Vector2(size.x / 2, 240), 27, Art.INK if recording < 0 else Color("c4472d"))
