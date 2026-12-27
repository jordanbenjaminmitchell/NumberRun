class_name Tunes
## The songs in the Music Room. All of them are old enough to belong to everybody, and one was written for Liam.
## A line is what fits on one strip of music. Each note is a letter (c d e is the high part), # or b, and how many beats it lasts when that is not one.
const LIST := [
	{id = "buns", name = "Hot Cross Buns", pic = "e_bread", bpm = 104, lines = ["E D C2 E D C2", "C.5 C.5 C.5 C.5 D.5 D.5 D.5 D.5 E D C2"]},
	{id = "mary", name = "Mary Had a Little Lamb", pic = "e_sheep", bpm = 116, lines = ["E D C D E E E2", "D D D2 E G G2", "E D C D E E E E", "D D E D C4"]},
	{id = "twinkle", name = "Twinkle Twinkle Little Star", pic = "e_star", bpm = 104, lines = ["C C G G A A G2", "F F E E D D C2", "G G F F E E D2", "G G F F E E D2", "C C G G A A G2", "F F E E D D C2"]},
	{id = "abc", name = "The Alphabet Song", pic = "e_book", bpm = 104, lines = ["C C G G A A G2", "F F E E D.5 D.5 D.5 D.5 C2", "G G F2 E E D2", "G.5 G.5 G F2 E E D2", "C C G G A A G2", "F F E E D D C2"],
		words = ["A B C D E F G", "H I J K L M N O P", "Q R S T U V", "W . . X Y & Z", "", ""]},
	{id = "jump", name = "Liam's Jump and Run", pic = "e_frog", bpm = 152, lines = ["C.5 D.5 E G C.5 D.5 E G A G", "F.5 G.5 A c B.5 A.5 G E3", "C.5 D.5 E G C.5 D.5 E G c d", "e.5 d.5 c B.5 A.5 G c4", "A A.5 B.5 c A G G.5 A.5 G E", "e.5 d.5 c B.5 A.5 G c4"]},
	{id = "joy", name = "Ode to Joy", pic = "e_happy", bpm = 116, lines = ["E E F G G F E D", "C C D E E1.5 D.5 D2", "E E F G G F E D", "C C D E D1.5 C.5 C2"]},
	{id = "london", name = "London Bridge", pic = "e_brick", bpm = 116, lines = ["G1.5 A.5 G F E F G2", "D E F2 E F G2", "G1.5 A.5 G F E F G2", "D2 G2 E C3"]},
	{id = "row", name = "Row, Row, Row Your Boat", pic = "e_sailboat", bpm = 132, lines = ["C1.5 C1.5 C D.5 E1.5", "E D.5 E F.5 G3", "c.5 c.5 c.5 G.5 G.5 G.5 E.5 E.5 E.5 C.5 C.5 C.5", "G F.5 E D.5 C3"]},
	{id = "sheep", name = "Baa, Baa, Black Sheep", pic = "e_mitten", bpm = 112, lines = ["C C G G A.5 B.5 c.5 A.5 G2", "F F E E D D C2", "G G.5 G.5 F F E E.5 E.5 D2", "G G.5 G.5 F.5 G.5 A.5 F.5 E D.5 D.5 C2"]},
	{id = "man", name = "This Old Man", pic = "e_drum", bpm = 120, lines = ["G E G2 G E G2", "A G F E D E F", "E.5 F.5 G C C.5 C.5 C C.5 D.5 E.5 F.5 G2", "G D D F E D C2"]},
	{id = "farm", name = "Old MacDonald", pic = "e_cow", bpm = 126, lines = ["c c c G A A G2", "e e d d c3 G", "c c c G A A G2", "e e d d c3 G.5 G.5", "c c c G.5 G.5 c c c2", "c.5 c.5 c c.5 c.5 c c.5 c.5 c.5 c.5 c c", "c c c G A A G2", "e e d d c4"]},
	{id = "lou", name = "Skip to My Lou", pic = "e_dance", bpm = 120, lines = ["A2 F2 A A.5 A.5 c2", "G2 E2 G G.5 G.5 Bb2", "A2 F2 A A.5 A.5 c2", "G A.5 Bb.5 A G F2 F2"]},
	{id = "bells", name = "Jingle Bells", pic = "e_bell", bpm = 138, lines = ["E E E2 E E E2", "E G C1.5 D.5 E4", "F F F1.5 F.5 F E E E.5 E.5", "E D D E D2 G2", "E E E2 E E E2", "E G C1.5 D.5 E4", "F F F1.5 F.5 F E E E.5 E.5", "G G F D C4"]},
	{id = "merry", name = "We Wish You a Merry Christmas", pic = "e_litpine", bpm = 144, lines = ["C F F.5 G.5 F.5 E.5 D D D", "G G.5 A.5 G.5 F.5 E C C", "A A.5 Bb.5 A.5 G.5 F D C.5 C.5", "D G E F2"]},
	{id = "auld", name = "Auld Lang Syne", pic = "e_clock", bpm = 112, lines = ["C F1.5 F.5 F A G1.5 F.5 G", "A F1.5 F.5 A c d3", "d c1.5 A.5 A F G1.5 F.5 G", "A F1.5 D.5 D C F3"]},
	{id = "weasel", name = "Pop! Goes the Weasel", pic = "e_monkey", bpm = 138, lines = ["F F.5 G G.5 A.5 c.5 A.5 F C.5", "F F.5 G G.5 A1.5 F C.5", "F F.5 G G.5 A.5 c.5 A.5 F1.5", "d1.5 G Bb.5 A1.5 F1.5"]},
	{id = "sleeping", name = "Are You Sleeping", pic = "e_asleep", bpm = 116, lines = ["F G A F F G A F", "A Bb c2 A Bb c2", "c.5 d.5 c.5 Bb.5 A F c.5 d.5 c.5 Bb.5 A F", "F C F2 F C F2"]},
	{id = "spider", name = "The Itsy Bitsy Spider", pic = "e_spider", bpm = 138, lines = ["C.5 F F.5 F G.5 A1.5 A", "A.5 G F.5 G A.5 F3", "A1.5 A Bb.5 c3", "Bb A.5 Bb c.5 A3", "F1.5 F G.5 A1.5 A1.5", "G F.5 G A.5 F1.5 C C.5", "F F.5 F G.5 A1.5 A", "A.5 G F.5 G A.5 F3"]},
	{id = "birthday", name = "Happy Birthday", pic = "e_cake", bpm = 112, lines = ["C.75 C.25 D C F E2", "C.75 C.25 D C G F2", "C.75 C.25 c A F E D2", "Bb.75 Bb.25 A F G F3"]}]
const STEP := {C = 60, D = 62, E = 64, F = 65, G = 67, A = 69, B = 71}

## One line as notes: {m: which key, beats, word}.
static func notes(song: Dictionary, line: int) -> Array:
	var out: Array = []
	var said: PackedStringArray = song.words[line].split(" ", false) if song.has("words") else PackedStringArray()
	for s: String in song.lines[line].split(" "):
		var m: int = STEP[s[0].to_upper()] + (0 if s[0] == s[0].to_upper() else 12)
		var i := 1
		if s.length() > 1 and s[1] in "#b":
			m += 1 if s[1] == "#" else -1
			i = 2
		out.append({m = m, beats = float(s.substr(i)) if s.length() > i else 1.0, word = said[out.size()] if out.size() < said.size() and said[out.size()] != "." else ""})
	return out

static func all_notes(song: Dictionary) -> Array:
	var out: Array = []
	for l in song.lines.size(): out.append_array(notes(song, l))
	return out

static func find(id: String) -> Dictionary:
	for s in LIST: if s.id == id: return s
	return {}

static func stars(id: String) -> int: return int(Save.cfg.get_value("music", "stars", {}).get(id, 0))
static func set_stars(id: String, n: int) -> void:
	var d: Dictionary = Save.cfg.get_value("music", "stars", {}).duplicate()
	d[id] = maxi(n, d.get(id, 0))
	Save.cfg.set_value("music", "stars", d)
	Save.write()

# ---------------------------------------------------------------- songs a child made: [[milliseconds, instrument, note or drum], ...]
const KEEP := 6
static func mine() -> Array: return Save.cfg.get_value("music", "mine", [])
static func add_mine(list: Array) -> void:
	Save.cfg.set_value("music", "mine", ([list] + mine()).slice(0, KEEP))
	Save.write()
static func drop_mine(i: int) -> void:
	var m := mine().duplicate()
	if i < 0 or i >= m.size(): return
	m.remove_at(i)
	Save.cfg.set_value("music", "mine", m)
	Save.write()
