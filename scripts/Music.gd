extends Control
## The Music Room: a keyboard with twelve sounds, a xylophone, a guitar to strum, drums, a beat maker, songs to play, a copy game, and songs of one's own.
## Any number of fingers can play at the same time. Nothing here is timed, and a wrong key is only another note.
const Act := preload("res://scripts/Act.gd")
const TOOLS := [["keys", "Keyboard", "2f5d8a"], ["bells", "Xylophone", "e07a2f"], ["guitar", "Guitar", "8a5a3a"], ["drums", "Drums", "c4472d"], ["beat", "Beat", "7a3e5d"]]
## What the keyboard can sound like.
const SOUNDS := [["piano", "Piano"], ["organ", "Organ"], ["box", "Music box"], ["harp", "Harp"], ["violin", "Violin"], ["flute", "Flute"], ["clarinet", "Clarinet"], ["sax", "Saxophone"], ["trumpet", "Trumpet"], ["robot", "Robot"], ["cats", "Cats"], ["dogs", "Dogs"]]
const HUE := {0: "c4472d", 2: "e07a2f", 4: "e9b23b", 5: "4e7f4b", 7: "2a7f7a", 9: "2f5d8a", 11: "7a3e5d"}
const LETTER := {0: "C", 2: "D", 4: "E", 5: "F", 7: "G", 9: "A", 11: "B"}
const WHITE := [60, 62, 64, 65, 67, 69, 71, 72, 74, 76, 77, 79]
const CHORDS := [["C", [48, 52, 55, 60, 64]], ["G", [43, 47, 50, 55, 59, 67]], ["Am", [45, 52, 57, 60, 64]], ["F", [41, 48, 53, 57, 60, 65]], ["Dm", [50, 57, 62, 65]], ["Em", [40, 47, 52, 55, 59, 64]]]
const PADS := [["crash", 0.13, 0.26, 0.20, "e9b23b"], ["tom", 0.36, 0.27, 0.17, "2f5d8a"], ["low", 0.60, 0.24, 0.17, "2a7f7a"], ["cow", 0.84, 0.22, 0.14, "b98147"], ["hat", 0.11, 0.73, 0.18, "e9b23b"], ["snare", 0.33, 0.74, 0.19, "fbf3e0"], ["kick", 0.59, 0.73, 0.21, "c4472d"], ["clap", 0.86, 0.68, 0.19, "b0476a"]]
const PAD_NAME := {crash = "Cymbal", tom = "Tom", low = "Big tom", cow = "Bell", hat = "Hat", snare = "Snare", kick = "Bass", clap = "Clap"}
const ROWS := ["kick", "snare", "hat", "clap", "cow"]
const IDEAS := [["10001000", "00100010", "10101010", "00000000", "00000000"], ["10010010", "00001000", "11111111", "00000000", "00000101"], ["10000010", "00001000", "10101010", "00101000", "00000000"], ["10101010", "00000000", "00000000", "00100010", "01010101"]]
const SPEEDS := [84, 108, 132, 160]
const LONGEST := 90.0                  # seconds in a recording
const GOAL := 8                        # notes to remember in the copy game

var main
var app
var state := "play"                    # play, list, song, copy
var tool := "keys"
var sound := "piano"                   # of the keyboard
var reading := false                   # a song without the star: the keys come from the notes on the paper
var band := Band.new()
var board := Control.new()             # what the fingers touch
var fingers := {}                      # which finger: {key, id, at}
var t := 0.0
var bits: Array = []                   # paper notes that fly up
var bounce := 0.0                      # the stage jumps along
var lit := {}                          # key or pad: seconds left to shine
var wob := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var chord := 0
var greeted := false
var rng := RandomNumberGenerator.new()
# the beat
var beat: Array = []
var speed := 1
var beating := false
var beat_t := 0.0
var beat_i := -1
var idea := 0
# whatever plays by itself: {list: [[seconds, tool, value, index]], i, t, then}
var auto := {}
# playing a song
var song := {}
var tune: Array = []
var at := 0
var slips := 0
var stuck := 0                         # wrong keys in a row
var phase := ""                        # listen, follow, done, encore
var won := 0
# the copy game
var seq: Array = []
var step := 0
var tries := 0
var pause := 0.0
# recording
var rec := {}                          # {t, list}
var sure := -1                         # the song that is about to be thrown away

func _ready() -> void:
	rng.randomize()
	add_child(band)
	board.gui_input.connect(touch)
	board.draw.connect(paint_board)
	sound = Save.cfg.get_value("music", "sound", "piano")
	if not Band.TUNED.has(sound): sound = "piano"
	beat = Save.cfg.get_value("music", "beat", []).duplicate(true)
	if beat.size() != ROWS.size() or beat.any(func(r): return not r is Array or r.size() != 8): take_idea(0)
	band.ready_for(voice())
	resized.connect(build)
	build()
	Sound.say(["mu_hi"])

# ---------------------------------------------------------------- where things are
func keyed() -> bool: return tool in ["keys", "bells"]
func voice() -> String: return sound if tool == "keys" else tool
func side() -> float: return size.x - 262          # the column with Songs, Copy Me and Record
func stage() -> Rect2:
	var top := 210.0 if state == "play" and tool == "keys" else 122.0
	return Rect2(20, top, (side() - 34) if state == "play" else size.x - 40, size.y - top - keys_tall() - 28)
func keys_tall() -> float: return size.y * 0.44
func area() -> Rect2:
	if keyed(): return Rect2(20, size.y - keys_tall() - 14, size.x - 40, keys_tall())
	return Rect2(20, 124, side() - 34, size.y - 138 - (96 if tool == "beat" else 0))

func build() -> void:
	for c in get_children(): if c != band and c != board: c.queue_free()
	release_all()
	if board.get_parent() == null: add_child(board)
	board.visible = state != "list" and not (state == "song" and phase == "done")
	board.position = area().position
	board.size = area().size
	add_child(Btn.make(Rect2(24, 20, 88, 88), "back", "", Color("2a7f7a"), leave))
	add_child(Reader.button(Rect2(122, 20, 88, 88)))
	match state:
		"play": build_play()
		"list": build_list()
		"song": build_song()
		"copy": button(Rect2(size.x - 230, 20, 206, 88), "voice", "Listen", Color("7a3e5d"), show_seq)
	board.queue_redraw()
	queue_redraw()

func button(r: Rect2, icon: String, label: String, c: Color, act: Callable) -> Btn:
	var b := Btn.make(r, icon, label, c, act)
	var room := r.size.x - (r.size.y * 1.12 + 6 if icon != "" else 22.0)
	while b.size_px > 18 and Art.read.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > room: b.size_px -= 1
	add_child(b)
	return b

func build_play() -> void:
	var w := minf(150, (size.x - 250) / TOOLS.size() - 8)
	var x := 226 + maxf(0, (size.x - 250 - TOOLS.size() * (w + 8)) / 2)
	for i in TOOLS.size():
		var q: Array = TOOLS[i]
		var b := Btn.make(Rect2(x + i * (w + 8), 20, w, 88), "", "", Color(q[2]), pick_tool.bind(q[0]))
		b.picked = tool == q[0]
		b.set_meta("read", q[1])
		b.draw_more = func(on: Btn, c: Vector2):
			icon(on, q[0], c, 66)
			if q[0] == "beat" and beating: Art.star(on, Vector2(w - 18, 18), 13)
		add_child(b)
	var s := side()
	var h := (size.y - 122 - (keys_tall() + 28 if keyed() else 14.0)) / 3 - 8
	h = minf(h, 116)
	button(Rect2(s, 122, 238, h), "music", "Songs", Color("4e7f4b"), open_list)
	button(Rect2(s, 122 + h + 8, 238, h), "voice", "Copy Me", Color("2f5d8a"), start_copy)
	var r := button(Rect2(s, 122 + (h + 8) * 2, 238, h), "", "", Color("c4472d") if rec.is_empty() else Color("2a2622"), record)
	r.set_meta("read", "Record" if rec.is_empty() else "Stop")
	r.draw_more = func(on: Btn, c: Vector2):
		var p := Vector2(on.size.y * 0.5, c.y)
		if rec.is_empty(): on.draw_circle(p, on.size.y * 0.2, Art.CREAM, true, -1, true)
		else: on.draw_rect(Rect2(p - Vector2(1, 1) * on.size.y * 0.17, Vector2(1, 1) * on.size.y * 0.34), Color("c4472d") if int(t * 2) % 2 else Art.CREAM)
		Art.text(on, "Record" if rec.is_empty() else "Stop", c + Vector2(on.size.y * 0.3, 0), 34, Art.CREAM)
	if tool == "beat": build_beat()
	if tool == "keys":
		var cw := (side() - 34) / SOUNDS.size()
		for i in SOUNDS.size():
			var q: Array = SOUNDS[i]
			var b := Btn.make(Rect2(22 + i * cw, 122, cw - 7, 74), "", "", Color(["4a4e8a", "2a7f7a"][i % 2]), pick_sound.bind(q[0]))
			b.picked = sound == q[0]
			b.set_meta("read", q[1])
			b.draw_more = func(on: Btn, c: Vector2): icon(on, q[0], c, 54)
			add_child(b)

func build_beat() -> void:
	var wide := area().size.x
	var w := (wide - 32) / 5
	var list := [["wait" if beating else "next", "Stop" if beating else "Play", "4e7f4b", toggle_beat], ["slow", "Slower", "2a7f7a", faster.bind(-1)], ["fast", "Faster", "2a7f7a", faster.bind(1)], ["again", "New beat", "2f5d8a", new_idea], ["trash", "Clear", "8d867b", clear_beat]]
	for i in list.size(): button(Rect2(20 + i * (w + 8), size.y - 100, w, 84), list[i][0], list[i][1], Color(list[i][2]), list[i][3])

## Every instrument has its own little picture.
func icon(on: CanvasItem, what: String, c: Vector2, s: float) -> void:
	match what:
		"keys", "piano":
			Art.panel(on, Rect2(c - Vector2(s, s * 0.72) / 2, Vector2(s, s * 0.72)), Art.CREAM)
			for i in 3: on.draw_line(c + Vector2((i - 1) * s / 4, -s * 0.34), c + Vector2((i - 1) * s / 4, s * 0.34), Color("b9ab8c"), 2)
			for i in 3: on.draw_rect(Rect2(c + Vector2((i - 1) * s / 4 - s * 0.07, -s * 0.34), Vector2(s * 0.14, s * 0.38)), Art.INK)
		"bells":
			for i in 5: on.draw_colored_polygon(slat(Rect2(c + Vector2((i - 2.5) * s * 0.2, -s * (0.42 - i * 0.045)), Vector2(s * 0.17, s * (0.84 - i * 0.09)))), Color([HUE[0], HUE[4], HUE[5], HUE[9], HUE[11]][i]).lightened(0.12))
		"beat":
			for i in 9: Art.panel(on, Rect2(c + Vector2(i % 3 - 1.5, i / 3 - 1.5) * s * 0.3, Vector2(s, s) * 0.26), Color("e9b23b") if i in [0, 4, 5, 7] else Color("fbf3e0", 0.45))
		_: Act.pin(on, {organ = "e_organ", box = "e_musicbox", harp = "e_harp", violin = "e_violin", flute = "e_flute", clarinet = "e_clarinet", sax = "e_sax", trumpet = "e_horn", robot = "e_robot", cats = "e_cat", dogs = "e_dog", guitar = "e_guitar", drums = "e_drum"}[what], c, s)

static func slat(r: Rect2) -> PackedVector2Array:
	var e := minf(5, r.size.x * 0.2)
	return PackedVector2Array([r.position + Vector2(e, 0), r.position + Vector2(r.size.x - e, 0), r.position + Vector2(r.size.x, e), r.end - Vector2(0, e), r.end - Vector2(e, 0), Vector2(r.position.x + e, r.end.y), Vector2(r.position.x, r.end.y - e), r.position + Vector2(0, e)])

# ---------------------------------------------------------------- moving around
func pick_tool(id: String) -> void:
	tool = id
	band.ready_for(voice() if keyed() else id)
	if id == "guitar": Sound.say(["mu_guitar"])
	elif id == "drums": Sound.say(["mu_drums"])
	elif id == "beat": Sound.say(["mu_beat"])
	else: Sound.hush()
	build.call_deferred()

func pick_sound(id: String) -> void:
	sound = id
	band.ready_for(id)
	Save.cfg.set_value("music", "sound", id)
	Save.write()
	Sound.hush()
	# Three notes, to hear what it is
	stop_auto()
	play_auto([[0.05, id, 60, -1, 0.26], [0.3, id, 64, -1, 0.26], [0.55, id, 67, -1, 0.6]], Callable())
	build.call_deferred()

func open_list() -> void:
	stop_rec()
	stop_auto()
	stop_beat()
	state = "list"
	sure = -1
	Sound.say(["mu_songs"])
	build.call_deferred()

func start_copy() -> void:
	stop_rec()
	stop_auto()
	stop_beat()
	if not keyed(): tool = "keys"
	band.ready_for(voice())
	state = "copy"
	seq = []
	won = 0
	add_step()
	build.call_deferred()
	Sound.say(["mu_copy"])
	phase = "wait"
	pause = 2.6 if Save.on("voice") else 0.8

## One step back. False when there is nowhere to go but out.
func step_back() -> bool:
	if state == "play": return false
	stop_auto()
	var was := state
	state = "list" if was == "song" else "play"
	song = {}
	phase = ""
	sure = -1
	Sound.hush()
	build.call_deferred()
	return true

func leave() -> void: if not step_back(): main.open("menu")

func _exit_tree() -> void:
	release_all()
	stop_rec()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		release_all()
		stop_beat()
		stop_auto()
		stop_rec()
		band.silence()

# ---------------------------------------------------------------- fingers
func touch(e: InputEvent) -> void:
	# A phone also sends each first finger as a mouse
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventScreenTouch:
		if e.pressed: finger_down(e.index, e.position)
		else: finger_up(e.index)
	elif e is InputEventScreenDrag: finger_move(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: finger_down(-1, e.position)
		else: finger_up(-1)
	elif e is InputEventMouseMotion and fingers.has(-1): finger_move(-1, e.position)
	else: return
	board.accept_event()

func finger_down(i: int, p: Vector2) -> void:
	finger_up(i)
	fingers[i] = {key = -1, id = 0, at = p}
	if keyed(): press(i, key_at(p))
	elif tool == "guitar":
		for k in CHORDS.size(): if chord_box(k).has_point(p):
			chord = k
			strum(1)
			board.queue_redraw()
			return
		for s in strings().size(): if absf(p.y - string_y(s)) < string_gap() * 0.42 and p.x > neck().position.x: pluck(s)
	elif tool == "drums":
		var d := pad_at(p)
		if d != "": hit(d)
	elif tool == "beat": poke_beat(p)
	board.queue_redraw()

func finger_move(i: int, p: Vector2) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]
	if keyed():
		var k := key_at(p)
		if k != f.key: press(i, k)
	elif tool == "guitar" and p.x > neck().position.x:
		# Every string on the way sounds, whichever way the finger goes
		var list := range(strings().size())
		if p.y < f.at.y: list.reverse()
		for s in list: if (string_y(s) - f.at.y) * (string_y(s) - p.y) < 0: pluck(s)
	elif tool == "drums":
		var d := pad_at(p)
		if d != "" and d != pad_at(f.at): hit(d)
	f.at = p
	board.queue_redraw()

func finger_up(i: int) -> void:
	if not fingers.has(i): return
	band.let_go(fingers[i].id)
	fingers.erase(i)
	board.queue_redraw()

func release_all() -> void: for i in fingers.keys(): finger_up(i)

func press(i: int, k: int) -> void:
	band.let_go(fingers[i].id)
	fingers[i].key = k
	fingers[i].id = 0
	if k < 0: return
	if auto.size() and state in ["song", "copy"]: return           # listening comes first
	if not greeted or Sound.voice.playing: Sound.hush()
	greeted = true
	fingers[i].id = band.note(voice(), k)
	noted(voice(), k)
	fly(k)
	match state:
		"song": if phase == "follow": follow(k)
		"copy": if phase == "repeat": repeat(k)

## Something sounded because of a child, so it belongs in the recording.
func noted(with: String, what: Variant) -> void:
	bounce = 1.0
	if rec.is_empty(): return
	rec.list.append([int(rec.t * 1000), with, what])
	if rec.list.size() >= 900: stop_rec()

func hit(d: String) -> void:
	if Sound.voice.playing: Sound.hush()
	band.hit(d)
	lit[d] = 0.22
	noted("drums", d)

func fly(k: int) -> void:
	if Art.calm(): return
	if bits.size() > 60: bits = bits.slice(20)
	bits.append({p = board.position + key_box(k).get_center() * Vector2(1, 0) + Vector2(0, 8), v = Vector2(rng.randf_range(-40, 40), rng.randf_range(-330, -230)), t = 0.0, c = color_of(k), s = rng.randf_range(0.8, 1.2)})

# ---------------------------------------------------------------- the keys
func many() -> int: return clampi(int((size.x - 40) / 118), 10, WHITE.size())
static func color_of(k: int) -> Color: return Color(HUE[k % 12] if HUE.has(k % 12) else "2a2622")
static func letter_of(k: int) -> String: return LETTER.get(k % 12, "")

## Where a key is on the board. Black keys lie on top, between two white ones.
func key_box(k: int) -> Rect2:
	var w := board.size.x / many()
	var i := WHITE.find(k)
	if i >= 0:
		var drop := i * board.size.y * 0.022 if tool == "bells" else 0.0
		return Rect2(i * w, drop, w, board.size.y - drop * 2)
	i = WHITE.find(k - 1)
	if i < 0 or i + 1 >= many(): return Rect2()
	return Rect2((i + 1) * w - w * 0.31, 0, w * 0.62, board.size.y * (0.54 if tool != "bells" else 0.46))

func blacks() -> Array: return range(61, WHITE[many() - 1]).filter(func(k): return not k in WHITE)

func key_at(p: Vector2) -> int:
	if p.y < -30 or p.y > board.size.y + 20: return -1
	for k in blacks(): if key_box(k).has_point(Vector2(p.x, maxf(p.y, 0))): return k
	var i := int(p.x / (board.size.x / many()))
	return WHITE[i] if i >= 0 and i < many() and p.x >= 0 else -1

func held(k: int) -> bool: return lit.get(k, 0.0) > 0 or fingers.values().any(func(f): return f.key == k)

## The key that comes next in a song or in the copy game when a child is stuck.
func wanted() -> int:
	if state == "song" and phase == "follow" and at < tune.size() and (not reading or stuck >= 2): return tune[at].m
	if state == "copy" and phase == "repeat" and tries >= 2 and step < seq.size(): return seq[step]
	return -1

func paint_keys() -> void:
	var next := wanted()
	var pulse := 0.0 if Art.calm() else sin(t * 5) * 4
	if tool == "bells":
		# Two rails under the bars
		for y in [0.24, 0.76]: board.draw_line(Vector2(0, board.size.y * y), Vector2(board.size.x, board.size.y * (0.5 + (y - 0.5) * 0.6)), Color("7a4e2c"), 16, true)
	else: board.draw_rect(Rect2(Vector2(-6, -8), board.size + Vector2(12, 14)), Color("3a2c26"))
	for n in many():
		var k: int = WHITE[n]
		var r := key_box(k).grow_individual(-3, 0, -3, 0)
		var on := held(k)
		var c := color_of(k)
		if state == "copy" and not k in pool(): c = c.lerp(Color("b9ab8c"), 0.75)
		if tool == "bells":
			var y := 5.0 if on else 0.0
			board.draw_colored_polygon(slat(Rect2(r.position + Vector2(3, 8), r.size - Vector2(0, 8))), Color(Art.INK, 0.28))
			board.draw_colored_polygon(slat(Rect2(r.position + Vector2(0, y), r.size - Vector2(0, 8))), c.lightened(0.3 if on else 0.0))
			for e in [0.09, 0.91]: board.draw_circle(Vector2(r.get_center().x, r.position.y + r.size.y * e), 6, Color("d8d2c4"), true, -1, true)
		else:
			board.draw_rect(Rect2(r.position + Vector2(0, 8), r.size - Vector2(0, 8)), Color("b9ab8c"))
			var top := Rect2(r.position + Vector2(0, 7.0 if on else 0.0), r.size - Vector2(0, 12))
			board.draw_rect(top, Color("f7efdc") if not on else c.lightened(0.45))
			board.draw_rect(Rect2(top.position + Vector2(0, top.size.y - 20), Vector2(top.size.x, 20)), c)
		var foot := Vector2(r.get_center().x, r.end.y - 62 + (6 if on else 0))
		if k == next:
			Art.halo(board, foot, 40 + pulse)
			Art.star(board, foot, 27 + pulse * 0.5)
			Art.text(board, letter_of(k), foot + Vector2(0, 2), 25, Art.INK)
		else:
			board.draw_circle(foot, 25, c if tool != "bells" else Art.CREAM, true, -1, true)
			Art.text(board, letter_of(k), foot + Vector2(0, 1), 30, Art.CREAM if tool != "bells" else Art.INK)
	for k in blacks():
		var r := key_box(k)
		var on := held(k)
		if tool == "bells":
			board.draw_colored_polygon(slat(Rect2(r.position + Vector2(3, 7), r.size)), Color(Art.INK, 0.35))
			board.draw_colored_polygon(slat(Rect2(r.position + Vector2(0, 5 if on else 0), r.size)), Color("6b6257") if on else Color("4a433d"))
		else:
			board.draw_rect(Rect2(r.position + Vector2(4, 0), r.size + Vector2(2, 4)), Color(Art.INK, 0.35))
			board.draw_rect(r, Color("2a2622"))
			board.draw_rect(Rect2(r.position + Vector2(5, 0), r.size - Vector2(10, 6 if on else 16)), Color("6b6257") if on else Color("453d37"))
		if k == next:
			var p := Vector2(r.get_center().x, r.end.y - 40)
			Art.halo(board, p, 32 + pulse)
			Art.star(board, p, 24 + pulse * 0.5)

func paint_board() -> void:
	if keyed(): paint_keys()
	else: call("paint_" + tool)

# ---------------------------------------------------------------- the guitar
func chord_box(i: int) -> Rect2:
	var w := board.size.x * 0.36 / 2
	var h := board.size.y / 3
	return Rect2((i % 2) * w + 4, (i / 2) * h + 4, w - 10, h - 10)
func neck() -> Rect2: return Rect2(board.size.x * 0.36 + 12, 4, board.size.x * 0.64 - 16, board.size.y - 10)
func strings() -> Array: return CHORDS[chord][1]
func string_gap() -> float: return neck().size.y / strings().size()
func string_y(s: int) -> float: return neck().position.y + (s + 0.5) * string_gap()

func pluck(s: int) -> void:
	if Sound.voice.playing: Sound.hush()
	band.note("guitar", strings()[s])
	wob[s] = 1.0
	noted("guitar", strings()[s])

## All strings of a chord, one shortly after the other, as a hand would play them.
func strum(_dir: int) -> void:
	if Sound.voice.playing: Sound.hush()
	stop_auto()
	var list: Array = []
	for s in strings().size(): list.append([s * 0.028, "strum", s, s])
	play_auto(list, Callable())

func paint_guitar() -> void:
	for i in CHORDS.size():
		var r := chord_box(i)
		if i == chord: Art.panel(board, r.grow(6), Color("e9b23b"))
		Art.panel(board, r, Color(["c4472d", "2a7f7a", "2f5d8a", "4e7f4b", "e07a2f", "7a3e5d"][i]))
		Art.text(board, CHORDS[i][0], r.get_center(), int(minf(76, r.size.y * 0.5)), Art.CREAM)
	var n := neck()
	Art.panel(board, n, Color("b9773c"))
	Art.panel(board, n.grow(-12), Color("d39a58"))
	var hole := n.get_center() + Vector2(n.size.x * 0.08, 0)
	board.draw_circle(hole, minf(n.size.y, n.size.x) * 0.36, Color("8f5d33"), true, -1, true)
	board.draw_circle(hole, minf(n.size.y, n.size.x) * 0.31, Color("4a2f22"), true, -1, true)
	Art.panel(board, Rect2(n.end.x - 70, n.position.y + n.size.y * 0.1, 26, n.size.y * 0.8), Color("4a2f22"))
	for s in strings().size():
		var y := string_y(s)
		var pts := PackedVector2Array()
		var amp: float = 0.0 if Art.calm() else wob[s] * 11
		for q in 25: pts.append(Vector2(lerpf(n.position.x + 6, n.end.x - 56, q / 24.0), y + sin(q / 24.0 * PI) * sin(t * 90 + s) * amp))
		board.draw_polyline(Transform2D(0, Vector2(2, 5)) * pts, Color(Art.INK, 0.25), 7 - s * 0.7, true)
		board.draw_polyline(pts, Color("f4ead2") if wob[s] < 0.3 else Color("fff6c8"), 7 - s * 0.7, true)

# ---------------------------------------------------------------- the drums
func pad_spot(q: Array) -> Array:
	var r := board.size
	return [Vector2(q[1] * r.x, q[2] * r.y), minf(q[3] * r.x * 0.62, q[3] * r.y * 1.18)]

func pad_at(p: Vector2) -> String:
	var best := ""
	var near := 1.12
	for q in PADS:
		var s := pad_spot(q)
		var d: float = p.distance_to(s[0]) / s[1]
		if d < near:
			near = d
			best = q[0]
	return best

func drum(on: CanvasItem, id: String, c: Vector2, r: float, shine := 0.0) -> void:
	var col := Color("e9b23b")
	for q in PADS: if q[0] == id: col = Color(q[4])
	on.draw_circle(c + Vector2(r * 0.05, r * 0.1), r, Color(Art.INK, 0.25), true, -1, true)
	match id:
		"hat", "crash":
			on.draw_colored_polygon(Art.snipped(c, r, 26), Color("c08a24"))
			for k in 4: on.draw_circle(c, r * (0.94 - k * 0.2), Color("e9b23b").lightened(k * 0.07 + shine * 0.3), true, -1, true)
			on.draw_circle(c, r * 0.14, Color("8a5a3a"), true, -1, true)
		"cow":
			on.draw_circle(c, r, Color("5f4a3a"), true, -1, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, -0.5) * r, c + Vector2(0.34, -0.5) * r, c + Vector2(0.56, 0.5) * r, c + Vector2(-0.56, 0.5) * r]), col.lightened(0.15 + shine * 0.4))
			on.draw_rect(Rect2(c + Vector2(-0.56, 0.4) * r, Vector2(1.12, 0.14) * r), col.darkened(0.25))
		"clap":
			on.draw_circle(c, r, col.lightened(shine * 0.3), true, -1, true)
			# Two hands that lean towards each other, and little lines where they meet
			for side_ in [-1, 1]:
				on.draw_set_transform(c + Vector2(side_ * r * (0.3 - shine * 0.14), r * 0.12), side_ * -0.32, Vector2(side_, 1))
				var skin := Color("f2c79a") if side_ < 0 else Color("c98a5a")
				on.draw_colored_polygon(Art.snipped(Vector2.ZERO, r * 0.27, 14), skin)
				for k in 4: on.draw_line(Vector2((k - 1.5) * r * 0.125, -r * 0.1), Vector2((k - 1.5) * r * 0.14, -r * (0.5 - absf(k - 1.6) * 0.05)), skin, r * 0.115, true)
				on.draw_line(Vector2(-r * 0.16, r * 0.1), Vector2(-r * 0.36, -r * 0.12), skin, r * 0.12, true)
				on.draw_set_transform(Vector2.ZERO)
			for k in 3: on.draw_line(c + Vector2.from_angle(-PI / 2 + (k - 1) * 0.5) * r * 0.6, c + Vector2.from_angle(-PI / 2 + (k - 1) * 0.5) * r * 0.8, Color("e9b23b"), r * 0.07, true)
		_:
			on.draw_colored_polygon(Art.snipped(c, r, 28), col if id != "snare" else Color("8d99a8"))
			for k in 8: on.draw_circle(c + Vector2.from_angle(k * TAU / 8 + 0.2) * r * 0.9, r * 0.06, Color("f4ead2"), true, -1, true)
			on.draw_circle(c, r * 0.8, Color("f7efdc").lerp(Color("fff2b0"), shine), true, -1, true)
			on.draw_arc(c, r * 0.5, 0, TAU, 40, Color(col if id != "snare" else Color("8d99a8"), 0.45), r * 0.05, true)

func paint_drums() -> void:
	for q in PADS:
		var s := pad_spot(q)
		var shine: float = clampf(lit.get(q[0], 0.0) / 0.22, 0, 1)
		drum(board, q[0], s[0], s[1] * (1 - shine * 0.05), shine)
		if shine > 0 and not Art.calm(): board.draw_arc(s[0], s[1] * (1.25 - shine * 0.2), 0, TAU, 40, Color("e9b23b", shine), 7, true)
		Art.text(board, PAD_NAME[q[0]], s[0] + Vector2(0, s[1] * (0.0 if q[0] in ["tom", "low", "snare", "kick"] else 0.74)), int(clampf(s[1] * 0.3, 18, 34)), Art.INK if q[0] in ["tom", "low", "snare", "kick", "hat", "crash"] else Art.CREAM)

# ---------------------------------------------------------------- the beat maker
func cell(row: int, col: int) -> Rect2:
	var head := 92.0
	var w := (board.size.x - head) / 8
	var h := (board.size.y - 46) / ROWS.size()
	return Rect2(head + col * w + 4, 42 + row * h + 4, w - 8, h - 8)

func take_idea(i: int) -> void:
	idea = i % IDEAS.size()
	beat = IDEAS[idea].map(func(row): return Array(row.split("")).map(func(c): return c == "1"))

func keep_beat() -> void:
	Save.cfg.set_value("music", "beat", beat)
	Save.write()

func poke_beat(p: Vector2) -> void:
	for r in ROWS.size():
		if p.x < 88 and absf(p.y - cell(r, 0).get_center().y) < cell(r, 0).size.y / 2:
			hit(ROWS[r])
			return
		for c in 8: if cell(r, c).grow(4).has_point(p):
			beat[r][c] = not beat[r][c]
			if beat[r][c] and not beating: hit(ROWS[r])
			elif not beat[r][c]: Sound.play("tap")
			keep_beat()
			return

func toggle_beat() -> void:
	if beating: stop_beat()
	else:
		Sound.hush()
		beating = true
		beat_i = -1
		beat_t = 0.0
	build.call_deferred()

func stop_beat() -> void:
	beating = false
	beat_i = -1

func faster(d: int) -> void:
	speed = clampi(speed + d, 0, SPEEDS.size() - 1)
	Sound.play("ding", 0.8 + speed * 0.2)
	if not beating: toggle_beat()

func new_idea() -> void:
	take_idea(idea + 1)
	keep_beat()
	if not beating: toggle_beat()

func clear_beat() -> void:
	for r in beat: r.fill(false)
	keep_beat()
	board.queue_redraw()

func run_beat(d: float) -> void:
	if not beating: return
	beat_t -= d
	if beat_t > 0: return
	beat_t += 30.0 / SPEEDS[speed]
	if beat_t < 0: beat_t = 0.0             # after a hiccup it goes on from here, it does not hurry
	beat_i = (beat_i + 1) % 8
	for r in ROWS.size(): if beat[r][beat_i]:
		band.hit(ROWS[r], -3.0)
		if rec.size(): rec.list.append([int(rec.t * 1000), "drums", ROWS[r]])
	if beat_i % 2 == 0: bounce = maxf(bounce, 0.8)
	if tool == "beat": board.queue_redraw()

func paint_beat() -> void:
	Art.panel(board, Rect2(Vector2.ZERO, board.size), Color("3a4a5e"))
	for c in 8: Art.text(board, str(c + 1), Vector2(cell(0, c).get_center().x, 24), 32, Color("e9b23b") if c == beat_i else Color("fbf3e0", 0.85 if c % 2 == 0 else 0.55))
	for r in ROWS.size():
		var k := cell(r, 0)
		drum(board, ROWS[r], Vector2(46, k.get_center().y), minf(36, k.size.y * 0.46), clampf(lit.get(ROWS[r], 0.0) / 0.22, 0, 1))
		for c in 8:
			var q := cell(r, c)
			var on: bool = beat[r][c]
			var col := Color(["c4472d", "8d99a8", "e9b23b", "b0476a", "b98147"][r])
			var now := c == beat_i
			if now: Art.panel(board, q.grow(3), Color("fbf3e0", 0.9 if on else 0.35))
			Art.panel(board, q.grow(-3.0 if now and on else 0.0), (col.lightened(0.25) if now else col) if on else Color("53657c") if c % 4 < 2 else Color("4a5a70"))
			if on: board.draw_colored_polygon(Btn.star(q.get_center(), minf(q.size.x, q.size.y) * 0.28), Art.CREAM)

# ---------------------------------------------------------------- things that play by themselves
func play_auto(list: Array, then: Callable) -> void:
	auto = {list = list, i = 0, t = 0.0, then = then}

func stop_auto() -> void:
	auto = {}
	lit.clear()
	board.queue_redraw()

func run_auto(d: float) -> void:
	if auto.is_empty(): return
	auto.t += d
	while auto.size() and auto.i < auto.list.size() and auto.list[auto.i][0] <= auto.t:
		var e: Array = auto.list[auto.i]
		auto.i += 1
		match e[1]:
			"strum": pluck(e[2])
			"drums":
				band.hit(e[2], -4.0)
				lit[e[2]] = 0.2
			"end": pass
			_:
				var id := band.note(e[1], e[2])
				lit[e[2]] = e[4] if e.size() > 4 else 0.3
				var hold: float = lit[e[2]]
				get_tree().create_timer(hold).timeout.connect(func(): if is_instance_valid(band): band.let_go(id))
				if e[3] >= 0: at = e[3]
				if state != "copy" and keyed() and e[2] in WHITE + blacks(): fly(e[2])
				if e[1] == "guitar": for s in strings().size(): if strings()[s] == e[2]: wob[s] = 1.0
		if e[1] != "strum": bounce = 1.0
		board.queue_redraw()
	if auto.size() and auto.i >= auto.list.size():
		var then: Callable = auto.then
		auto = {}
		if then.is_valid(): then.call()

## A song as things to play: the notes, and a small drum part when there is a band.
func arranged(with_band: bool) -> Array:
	var out: Array = []
	var beat_s: float = 60.0 / song.bpm
	var b := 0.0
	for i in tune.size():
		out.append([0.35 + b * beat_s, voice(), tune[i].m, i, maxf(0.12, tune[i].beats * beat_s - 0.05)])
		b += tune[i].beats
	if with_band:
		var third: bool = song.id in ["row", "spider", "birthday", "merry", "weasel"]
		var from: float = {spider = 0.5, birthday = 1.0, merry = 1.0, auld = 1.0}.get(song.id, 0.0)
		var k := 0
		while from + k <= b - 0.5:
			var one := k % 3 if third else k % 4
			out.append([0.35 + (from + k) * beat_s, "drums", "kick" if one == 0 else "hat" if third or one == 2 else "snare", -1])
			if not third: out.append([0.35 + (from + k + 0.5) * beat_s, "drums", "hat", -1])
			k += 1
		out.append([0.35 + b * beat_s, "drums", "crash", -1])
		out.sort_custom(func(x, y): return x[0] < y[0])
	out.append([0.7 + b * beat_s, "end", 0, -1])
	return out

# ---------------------------------------------------------------- the list of songs
func build_list() -> void:
	var list := Tunes.LIST
	var cols := 7
	var w := (size.x - 40) / cols - 12
	var h := (size.y - 124 - 134) / 3 - 10
	for i in list.size():
		var s: Dictionary = list[i]
		var b := Btn.make(Rect2(26 + (i % cols) * (w + 12), 122 + (i / cols) * (h + 10), w, h), "", "", Color(["2f5d8a", "4e7f4b", "c4472d", "7a3e5d", "2a7f7a"][(i + i / cols * 2) % 5]), open_song.bind(s.id))
		b.set_meta("read", s.name)
		b.draw_more = func(on: Btn, c: Vector2):
			# The picture and the stars on top, and the name below
			var lift := c.y - (on.size.y - 7) / 2
			var top := on.size.y - 80
			Art.panel(on, Rect2(9, 8 + lift, on.size.x - 18, top), Art.CREAM)
			Act.pin(on, s.pic, Vector2(on.size.x * 0.27, 8 + lift + top / 2), minf(top * 0.94, on.size.x * 0.4))
			for k in 3: Art.star(on, Vector2(on.size.x * 0.56 + k * on.size.x * 0.145, 8 + lift + top / 2), on.size.x * 0.066, k < Tunes.stars(s.id))
			var two: Array = Act.halve(s.name) if s.name.length() > 14 else [s.name]
			for k in two.size(): Art.text(on, two[k], Vector2(c.x, on.size.y - 41 + lift + (k - (two.size() - 1) / 2.0) * 29), fit(two[k], on.size.x - 16, 27), Art.CREAM)
		add_child(b)
	# The ones that were made here
	var mine := Tunes.mine()
	var from := 236.0
	var mw := (size.x - from - 20) / Tunes.KEEP - 10
	for i in mine.size():
		var x := from + i * (mw + 10)
		var on_now: bool = auto.size() and auto.get("mine", -1) == i
		if sure == i:
			var yes := button(Rect2(x, size.y - 112, mw / 2 - 3, 96), "trash", "", Color("c4472d"), throw_away.bind(i))
			yes.set_meta("read", "Erase")
			var no := button(Rect2(x + mw / 2 + 3, size.y - 112, mw / 2 - 3, 96), "undo", "", Color("8d867b"), func():
				sure = -1
				build.call_deferred())
			no.set_meta("read", "Keep it")
			continue
		var b := button(Rect2(x, size.y - 112, mw - 58, 96), "", "", Color("b0476a"), play_mine.bind(i))
		b.picked = on_now
		b.set_meta("read", "My song %d" % (i + 1))
		b.draw_more = func(on: Btn, c: Vector2):
			on.glyph_named("wait" if auto.get("mine", -1) == i else "next", Vector2(on.size.x * 0.3, c.y), 18)
			Art.text(on, str(i + 1), Vector2(on.size.x * 0.68, c.y), 42, Art.CREAM)
		var bin := button(Rect2(x + mw - 54, size.y - 112, 54, 96), "trash", "", Color("8d867b"), func():
			sure = i
			Sound.say(["mu_sure"])
			build.call_deferred())
		bin.set_meta("read", "Erase")

func throw_away(i: int) -> void:
	stop_auto()
	Tunes.drop_mine(i)
	sure = -1
	Sound.play("whoosh")
	build.call_deferred()

func play_mine(i: int) -> void:
	var again: bool = auto.get("mine", -1) == i
	stop_auto()
	band.silence()
	Sound.hush()
	if not again:
		var list: Array = Tunes.mine()[i].map(func(e): return [e[0] / 1000.0, e[1], e[2], -1])
		for e in list: if e[1] != "drums": band.ready_for(e[1])
		list.append([(list[-1][0] if list.size() else 0.0) + 0.8, "end", 0, -1])
		play_auto(list, func(): build.call_deferred())
		auto.mine = i
	build.call_deferred()

static func fit(s: String, w: float, sz: int) -> int:
	while sz > 13 and (Art.font if sz >= 36 or Art.has_digit(s) else Art.read).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

# ---------------------------------------------------------------- playing a song, one key at a time
func open_song(id: String) -> void:
	stop_auto()
	song = Tunes.find(id)
	tune = Tunes.all_notes(song)
	if not keyed(): tool = "keys"
	band.ready_for(voice())
	state = "song"
	again()

func again(by_reading := false) -> void:
	stop_auto()
	reading = by_reading
	stuck = 0
	phase = "follow"
	at = 0
	slips = 0
	Sound.say(["mu_read" if reading else "mu_follow"])
	build.call_deferred()

func build_song() -> void:
	if phase == "done":
		var w := minf(320, (size.x - 60) / 4 - 12)
		var y := size.y - 170
		var c := size.x / 2 - (w + 12) * 2 + 6
		button(Rect2(c, y, w, 116), "music", "With the band", Color("c4472d"), encore)
		button(Rect2(c + w + 12, y, w, 116), "again", "Play again", Color("2f5d8a"), again)
		button(Rect2(c + (w + 12) * 2, y, w, 116), "star", "By myself", Color("7a3e5d"), again.bind(true))
		button(Rect2(c + (w + 12) * 3, y, w, 116), "grid", "More songs", Color("4e7f4b"), func(): step_back())
		return
	if phase == "encore": button(Rect2(size.x - 230, 20, 206, 88), "wait", "Stop", Color("7a3e5d"), finish_encore)
	else: button(Rect2(size.x - 230, 20, 206, 88), "voice" if phase == "follow" else "wait", "Listen" if phase == "follow" else "Stop", Color("7a3e5d"), listen if phase == "follow" else stop_listening)

func listen() -> void:
	if song.is_empty(): return      # two fingers: the song was closed with the other one
	Sound.hush()
	phase = "listen"
	won = at                     # where the child was
	play_auto(arranged(false), stop_listening)
	build.call_deferred()

func stop_listening() -> void:
	stop_auto()
	band.silence()
	phase = "follow"
	at = won
	won = 0
	build.call_deferred()

func encore() -> void:
	if song.is_empty(): return
	Sound.hush()
	phase = "encore"
	play_auto(arranged(true), finish_encore)
	build.call_deferred()

func finish_encore() -> void:
	stop_auto()
	phase = "done"
	build.call_deferred()

func follow(k: int) -> void:
	if k != tune[at].m:
		slips += 1
		stuck += 1
		return
	stuck = 0
	at += 1
	if at < tune.size(): return
	phase = "done"
	won = 3 if slips <= 3 else 2 if slips <= 10 else 1
	var first := Tunes.stars(song.id) == 0
	Tunes.set_stars(song.id, won)
	Save.earn(won + (2 if first else 0) + (2 if reading else 0))
	Help.tick("music")
	party()
	get_tree().create_timer(0.7).timeout.connect(func():
		if not is_inside_tree(): return
		Sound.play("win")
		Sound.say(["mu_done"])
		build())

func party() -> void:
	if Art.calm(): return
	for i in 26: bits.append({p = Vector2(rng.randf_range(0.1, 0.9) * size.x, size.y + rng.randf_range(0, 160)), v = Vector2(rng.randf_range(-60, 60), rng.randf_range(-760, -480)), t = -rng.randf() * 0.4, c = Color(Art.SCRAPS[rng.randi() % Art.SCRAPS.size()]), s = rng.randf_range(1.0, 1.7)})

# ---------------------------------------------------------------- copy me
## Only a few keys to begin with, and more of them later.
func pool() -> Array: return [60, 64, 67] if seq.size() <= 3 else [60, 62, 64, 65, 67] if seq.size() <= 5 else [60, 62, 64, 65, 67, 69, 71, 72]

func add_step() -> void:
	if seq.is_empty(): seq = [[60, 64, 67].pick_random()]
	seq.append(0)
	var list := pool().filter(func(k): return k != seq[-2])
	seq[-1] = list[rng.randi() % list.size()]
	tries = 0

func show_seq() -> void:
	if phase == "won": return
	stop_auto()
	Sound.hush()
	phase = "watch"
	step = 0
	var list: Array = []
	for i in seq.size(): list.append([0.25 + i * 0.62, voice(), seq[i], i, 0.46])
	list.append([0.3 + seq.size() * 0.62, "end", 0, -1])
	play_auto(list, func():
		phase = "repeat"
		step = 0
		if seq.size() == 2 and tries == 0: Sound.say(["mu_your"]))
	board.queue_redraw()

func repeat(k: int) -> void:
	if k != seq[step]:
		tries += 1
		phase = "wait"
		pause = 1.6
		Sound.say(["mu_again"])
		return
	step += 1
	if step < seq.size(): return
	var best: int = Save.cfg.get_value("music", "copy", 0)
	if seq.size() > best:
		Save.cfg.set_value("music", "copy", seq.size())
		Save.write()
	if seq.size() >= GOAL:
		phase = "won"
		Save.earn(5)
		Help.tick("music")
		party()
		Sound.play("win")
		Sound.say(["mu_master"])
		button(Rect2(size.x / 2 - 170, stage().get_center().y + 14, 340, 96), "again", "Play again", Color("4e7f4b"), start_copy)
		return
	Save.earn(1)
	add_step()
	phase = "wait"
	pause = 1.5
	if seq.size() % 2: Sound.add(["mu_more"])
	else: Sound.play("sparkle")

# ---------------------------------------------------------------- recording
func record() -> void:
	if rec.size():
		stop_rec()
		return
	stop_auto()
	Sound.say(["mu_rec"])
	rec = {t = 0.0, list = []}
	build.call_deferred()

func stop_rec() -> void:
	if rec.is_empty(): return
	var list: Array = rec.list
	rec = {}
	# It starts with the first note, however long that took
	if list.size():
		var from: int = list[0][0]
		for e in list: e[0] -= from
		Tunes.add_mine(list)
		if is_inside_tree(): Sound.say(["mu_saved"])
	if is_inside_tree() and not is_queued_for_deletion(): build.call_deferred()

# ---------------------------------------------------------------- time and drawing
func _process(d: float) -> void:
	t += d
	bounce = move_toward(bounce, 0, d * 3.4)
	for k in lit.keys():
		lit[k] -= d
		if lit[k] <= 0:
			lit.erase(k)
			board.queue_redraw()
	for s in wob.size(): wob[s] = move_toward(wob[s], 0, d * 1.5)
	if rec.size() and rec.list.size():
		rec.t += d
		if rec.t - rec.list[0][0] / 1000.0 > LONGEST: stop_rec()
	elif rec.size(): rec.t += d
	run_auto(d)
	run_beat(d)
	if state == "copy" and phase == "wait":
		pause -= d
		if pause <= 0 and (Sound.quiet() or pause < -3): show_seq()
	for b in bits:
		b.t += d
		if b.t < 0: continue
		b.p += b.v * d
		b.v.y += 260 * d
	bits = bits.filter(func(b): return b.t < 1.9)
	if tool == "guitar" and wob.any(func(w): return w > 0) or wanted() >= 0: board.queue_redraw()
	if rec.size(): for c in get_children(): if c is Btn and c.get_meta("read", "") == "Stop": c.queue_redraw()
	queue_redraw()

func _draw() -> void:
	# A paper stage with curtains
	draw_rect(Rect2(Vector2.ZERO, size), Color("e8c98f"))
	for i in int(size.x / 80) + 1: draw_rect(Rect2(i * 80, 0, 40, size.y), Color("dfba79"))
	match state:
		"list": paint_list()
		"song":
			if phase == "done": paint_done()
			else: paint_strip()
		"copy": paint_copy()
		_: if keyed(): paint_stage()
	for b in bits:
		if b.t < 0: continue
		var a: float = clampf((1.9 - b.t) * 2, 0, 1)
		scrap_note(b.p, 17 * b.s, Color(b.c, a), sin(b.t * 5) * 0.3)

func title(s: String) -> void:
	var room := size.x - 480
	var sz := fit(s, room - 60, 52)
	var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 64
	var c := Vector2(clampf(size.x / 2, 226 + w / 2, size.x - 244 - w / 2) if state != "list" else size.x / 2, 64)
	Art.panel(self, Rect2(c.x - w / 2, 24, w, 80), Art.CREAM)
	Art.text(self, s, c, sz, Art.INK)

func scrap_note(p: Vector2, r: float, c: Color, tilt := 0.0) -> void:
	draw_set_transform(p, tilt)
	draw_line(Vector2(r * 0.85, 0), Vector2(r * 0.85, -r * 3), c, r * 0.3, true)
	draw_line(Vector2(r * 0.8, -r * 2.8), Vector2(r * 1.9, -r * 2.1), c, r * 0.5, true)
	draw_circle(Vector2.ZERO, r, c, true, -1, true)
	draw_set_transform(Vector2.ZERO)

func paint_stage() -> void:
	var r := stage()
	Art.panel(self, r, Color("7a2f3a"))
	Art.panel(self, r.grow(-10), Color("35506b"))
	var foot := r.end.y - 30
	draw_rect(Rect2(r.position.x + 12, foot, r.size.x - 24, 18), Color("b9773c"))
	for s in [0, 1]:
		var x: float = r.position.x + 12 if s == 0 else r.end.x - 12
		for k in 3: draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y + 10), Vector2(x + (1 if s == 0 else -1) * (96 - k * 30), r.position.y + 10), Vector2(x + (1 if s == 0 else -1) * (56 - k * 18), foot), Vector2(x, foot)]), Color(["c4472d", "a83a26", "c4472d"][k]))
	var n := int(r.size.x / 74)
	for k in n: draw_circle(Vector2(r.position.x + 37 + k * 74, foot + 9), 6, Color("f6d68a") if (int(t * 3) + k) % 2 or Art.calm() else Color("e9b23b"), true, -1, true)
	# The player in the middle, and friends who dance along
	var tall := r.size.y - 74
	var hop := 0.0 if Art.calm() else sin(clampf(bounce, 0, 1) * PI) * 26
	var c := r.get_center().x
	for k in 4:
		var x: float = c + [-0.34, -0.17, 0.17, 0.34][k] * r.size.x
		var h := tall * 0.72
		var up: float = hop * [0.7, 1.0, 1.0, 0.7][k]
		Art.shadow(self, Vector2(x, foot + 4), h * 0.8)
		Act.stand(self, ["e_cat", "e_bear", "e_jack", "e_penguin"][k], Vector2(x, foot + 4 - up), h, 0.0 if Art.calm() else sin(t * 3 + k) * 0.05 * (0.3 + bounce))
	Art.shadow(self, Vector2(c, foot + 6), tall * 0.8)
	Art.runner(self, "num", Save.face(), Vector2(c, foot + 6 - hop), tall, t * (3 + bounce * 6), hop > 8, bounce > 0)

## The music on a strip of paper: five lines, and a round note for every key, as high as it sounds.
func paint_strip() -> void:
	title(song.name)
	var r := stage()
	Art.panel(self, r, Art.CREAM)
	var line := 0
	var from := 0
	var here := mini(at, tune.size() - 1)
	while line < song.lines.size() - 1 and here >= from + Tunes.notes(song, line).size():
		from += Tunes.notes(song, line).size()
		line += 1
	var list := Tunes.notes(song, line)
	var words: bool = song.has("words") and song.words[line] != ""
	var half := minf(13.5, (r.size.y - (78 if words else 46)) / 13.0)
	var low := r.end.y - (74 if words else 40)             # the height of middle C
	var y_of := func(m: int) -> float:
		var i := WHITE.find(m)
		if i < 0: i = WHITE.find(m + 1)
		return low - i * half
	for k in 5: draw_line(Vector2(r.position.x + 26, low - (2 + k * 2) * half), Vector2(r.end.x - 26, low - (2 + k * 2) * half), Color("cbbd9b"), 3)
	var total := 0.0
	for q in list: total += maxf(0.75, q.beats)
	var x := r.position.x + 60
	var wide := r.size.x - 120
	var fat := half * 1.62
	for i in list.size():
		var q: Dictionary = list[i]
		var share := maxf(0.75, q.beats) / total * wide
		var p := Vector2(x + minf(share / 2, 44), y_of.call(q.m))
		x += share
		var gone: bool = from + i < at
		var now: bool = from + i == at and phase != "done"
		var c := color_of(q.m) if WHITE.has(q.m) else color_of(q.m + 1)
		if now: draw_circle(p, fat + 9 + (0.0 if Art.calm() else sin(t * 5) * 3), Color("e9b23b"), true, -1, true)
		if q.m == 60: draw_line(p - Vector2(fat * 1.5, 0), p + Vector2(fat * 1.5, 0), Color("cbbd9b"), 3)
		draw_line(p + Vector2(fat * 0.86, 0), p + Vector2(fat * 0.86, -half * 5), Color(c, 0.4 if gone else 1.0), 5, true)
		draw_circle(p, fat, Color(c, 0.4 if gone else 1.0), true, -1, true)
		# Long notes have a hole, as in real music
		if q.beats >= 2: draw_circle(p, fat * 0.72, Art.CREAM, true, -1, true)
		var name := letter_of(q.m) if WHITE.has(q.m) else letter_of(q.m + 1) + "\u266d"
		Art.text(self, name if WHITE.has(q.m) else letter_of(q.m + 1) + "b", p + Vector2(0, 1), int(fat * 1.15), c if q.beats >= 2 else Art.CREAM)
		if words and q.word != "": Art.text(self, q.word, Vector2(p.x, r.end.y - 28), 46, Color(Color("c4472d") if now else Art.INK, 0.45 if gone else 1.0))
	# How far along
	var bar := Rect2(r.position.x + 26, r.position.y + 10, r.size.x - 52, 8)
	draw_rect(bar, Color("e4d7b8"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * at / tune.size(), 8)), Color("4e7f4b"))

func paint_done() -> void:
	title(song.name)
	var c := Vector2(size.x / 2, size.y * 0.5)
	Art.panel(self, Rect2(c.x - 380, 130, 760, size.y - 320), Art.CREAM)
	var hop := 0.0 if Art.calm() else absf(sin(t * 5)) * 26
	var foot := size.y - 212
	Art.shadow(self, Vector2(c.x - 210, foot + 4), 170 - hop)
	Art.runner(self, "num", Save.face(), Vector2(c.x - 210, foot - hop), minf(230, size.y - 390), t * 5, hop > 6, true)
	Art.text(self, "You did it!", Vector2(c.x + 130, 196), 58, Color("c4472d"))
	for i in 3: Art.star(self, Vector2(c.x + 130 + (i - 1) * 118, c.y + 6), 52, i < won)

func paint_copy() -> void:
	title("Copy Me")
	var r := stage()
	Art.panel(self, r, Color("35506b"))
	var mid := r.get_center()
	Art.text(self, {watch = "Listen", repeat = "Your turn!", wait = "Get ready", won = "8 notes!"}.get(phase, ""), Vector2(mid.x, r.position.y + 44), 48, Art.CREAM)
	if phase == "won": return
	var gap := minf(92, (r.size.x - 260) / seq.size())
	for i in seq.size():
		var p := Vector2(mid.x + (i - (seq.size() - 1) / 2.0) * gap, mid.y + 26)
		var on: bool = phase == "repeat" and i < step or phase == "watch" and auto.size() and i <= at and auto.t > 0.25
		if on: draw_circle(p, gap * 0.38, color_of(seq[i]), true, -1, true)
		draw_arc(p, gap * 0.38, 0, TAU, 32, Art.CREAM, 5, true)
	var best: int = Save.cfg.get_value("music", "copy", 0)
	if best >= 2:
		Art.star(self, Vector2(r.position.x + 48, r.end.y - 40), 20)
		Art.text(self, "Best: %d" % best, Vector2(r.position.x + 134, r.end.y - 39), 30, Art.CREAM)

func paint_list() -> void:
	title("Songs")
	Art.text(self, "My songs", Vector2(124, size.y - 64), 36, Art.INK)
	if Tunes.mine().is_empty(): Art.text(self, "Tap Record, and make your own.", Vector2(size.x / 2 + 100, size.y - 64), 34, Art.INK)
