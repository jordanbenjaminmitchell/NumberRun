class_name Reader
extends Control
## Reads the app out loud, for children who can not read yet.
## 1. A button that says nothing by itself says its own name when it is pressed.
## 2. Holding a finger on any button says what it is.
## 3. The book button reads the whole screen, one button at a time.
const ICONS := {"home": "Home", "gear": "Settings", "music": "Music", "voice": "Voice", "back": "Back", "next": "Next", "again": "Again", "hint": "Hint", "trash": "Trash",
	"🏡": "Home", "⚙": "Settings", "⬅": "Back", "➡": "Next", "🔁": "Swap", "📣": "Horn", "🚨": "Siren", "🔊": "Listen", "🎶": "Music", "🎯": "Rescues", "🚓": "Police Car", "✨": "Sparkle", "🗑": "Trash"}
const HOLD := 0.6
static var me: Reader
static var silent := {}      # words without a recording, for the tests
var app
var todo: Array = []         # [box on the screen, lines]
var box := Rect2()
var held := -1.0
var at := Vector2.ZERO
var gap := 0.0
var last := ""
var last_at := -99999

func _ready() -> void:
	me = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().node_added.connect(meet)

# ---------------------------------------------------------------- what a setting does
var tip := ""                # the words in the bubble
var tip_box := Rect2()       # the button it is about
var tip_t := 0.0
var resting: BaseButton      # held for its words, so letting go does not press it too

## A paper bubble next to the button, and the voice reads it. It goes away by itself, or with the next tap.
func hint(b: Control, id: String) -> void:
	if not Hints.SAY.has(id): return
	tip = Hints.SAY[id]
	tip_box = b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
	tip_box = get_global_transform_with_canvas().affine_inverse() * tip_box
	tip_t = 0
	last = id
	last_at = Time.get_ticks_msec()
	VoiceManager.stop()
	if Save.on("voice"): Sound.say_label(["ht_" + id])
	queue_redraw()

func hint_off() -> void:
	if tip == "": return
	tip = ""
	queue_redraw()

func tip_lines(px: int, wide: float) -> Array:
	var out: Array = [""]
	for w in tip.split(" "):
		var next: String = w if out[-1] == "" else out[-1] + " " + w
		if Art.read.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide and out[-1] != "": out.append(w)
		else: out[-1] = next
	return out

func draw_tip() -> void:
	var px := 30
	var room := get_viewport_rect().size
	var wide := minf(720, room.x - 80)
	var list := tip_lines(px, wide - 60)
	var h := list.size() * 40 + 44.0
	var x := clampf(tip_box.get_center().x - wide / 2, 24, room.x - wide - 24)
	var below := tip_box.end.y + 22 + h < room.y - 10
	var r := Rect2(x, tip_box.end.y + 22 if below else tip_box.position.y - 22 - h, wide, h)
	var tail := Vector2(clampf(tip_box.get_center().x, r.position.x + 50, r.end.x - 50), r.position.y if below else r.end.y)
	var up := -1.0 if below else 1.0
	draw_rect(Rect2(Vector2.ZERO, room), Color(0.13, 0.09, 0.12, 0.22))
	Art.panel(self, r.grow(6), Color("e9b23b"))
	draw_colored_polygon(PackedVector2Array([tail + Vector2(-24, -2 * up), tail + Vector2(24, -2 * up), tail + Vector2(0, 22 * up)]), Color("e9b23b"))
	Art.panel(self, r, Art.CREAM)
	for i in list.size(): Art.text(self, list[i], Vector2(r.get_center().x, r.position.y + 42 + i * 40), px, Art.INK)

func _exit_tree() -> void:
	if me == self: me = null

func meet(n: Node) -> void:
	if n is BaseButton and not n.has_meta("met"):
		n.set_meta("met", true)
		n.pressed.connect(func(): pressed(n))

## The button that reads the screen. Every menu puts it where there is room.
static func button(r: Rect2) -> Btn:
	var b := Btn.make(r, "", "", Color("2f6f8f"), func(): if me: me.start())
	b.set_meta("reads", true)
	b.set_meta("quiet", true)
	b.draw_more = func(q: Btn, c: Vector2): glyph(q, c, minf(r.size.x, r.size.y))
	return b

## An open book that talks.
static func glyph(q: CanvasItem, c: Vector2, s: float) -> void:
	var k := s / 88.0
	for side in [-1, 1]:
		q.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8) * k, c + Vector2(30 * side, -16) * k, c + Vector2(30 * side, 22) * k, c + Vector2(0, 30) * k]), Color("fbf3e0") if side < 0 else Color("e8d9b5"))
		for i in 3: q.draw_line(c + Vector2(6 * side, 1 + i * 8) * k, c + Vector2(24 * side, -4 + i * 8) * k, Color("8d867b"), 2.5 * k)
	for i in 2: q.draw_arc(c + Vector2(0, -12) * k, (10 + i * 9) * k, -PI * 0.8, -PI * 0.2, 12, Color("e9b23b"), 5 * k, true)

# ---------------------------------------------------------------- from words to recordings
static func slug(s: String) -> String:
	var out := ""
	for c in s.to_lower().replace("&", " and ").replace("'", ""):
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"): out += c
		elif out != "" and not out.ends_with("_"): out += "_"
	return out.trim_suffix("_")

static func have(line: String) -> bool:
	return ResourceLoader.exists("res://voice/%s.mp3" % line)

const UNITS := {"in": "inches", "ft": "feet", "lb": "pounds", "oz": "ounces"}
## Numbers, sums, times, fractions and measures are put together from their parts.
static func counted(words: String) -> Array:
	var t := words.strip_edges()
	var clock := t.split(":")
	if clock.size() == 2 and clock[0].is_valid_int() and clock[1].is_valid_int():
		var line := "tis_%d" % ((int(clock[0]) % 12) * 60 + int(clock[1]))
		return [line] if have(line) else []
	# Money: "25 cents", "25\u00a2", "$5"
	var cash := t.replace("\u00a2", " cents")
	if cash.begins_with("$"): cash = cash.substr(1) + " dollars"
	var coin := cash.split(" ", false)
	if coin.size() == 2 and coin[0].is_valid_int():
		var line: String = {cent = "ct_", cents = "ct_", dollar = "dl_", dollars = "dl_"}.get(coin[1], "") + coin[0]
		if have(line): return [line]
	var part := t.split("/")
	if part.size() == 2 and have("fn_%s_%s" % [part[0], part[1]]): return ["fn_%s_%s" % [part[0], part[1]]]
	var out: Array = []
	for w in t.replace("+", " + ").replace("-", " - ").split(" ", false):
		var bare := w.trim_suffix(".").to_lower()
		if w == "+": out.append("ui_plus")
		elif w == "-": out.append("ui_minus")
		elif w == "\u2212": out.append("ui_minus")
		elif w.is_valid_int() and int(w) > 100: out.append_array(Kit.say_num(int(w)))
		elif w.is_valid_int(): out.append("n_" + w)
		elif not out.is_empty():
			var u: String = UNITS.get(bare, bare)
			if out[-1] == "n_1" and u in UNITS.values(): u = {"inches": "inch", "feet": "foot", "pounds": "pound", "ounces": "ounce"}[u]
			out.append("ui_" + u)
		if out.is_empty() or not have(out[-1]): return []
	return out

## The recordings for some words, or nothing when there are none.
static func lines(words: String) -> Array:
	var s := slug(words)
	if s == "": return []
	if have("ui_" + s): return ["ui_" + s]
	if have("wd_" + s): return ["wd_" + s]
	if have("sn_" + s): return ["sn_" + s]
	if have("ba_" + s): return ["ba_" + s]
	# Letters say their name, letter teams their sound, and pieces of a word say themselves
	var twin: String = {ck = "c", ll = "l", ss = "s", ay = "ai", ea = "ee"}.get(s, "")
	if twin != "": return ["sd_" + twin]
	for k in ["lt_", "sd_", "pt_"]: if have(k + s): return [k + s]
	var sum := counted(words)
	if not sum.is_empty(): return sum
	# Counts and prices next to a name are left out
	var bare: PackedStringArray = []
	for w in s.split("_"): if not w.is_valid_int() and w != "of": bare.append(w)
	var short := "_".join(bare)
	if short == "big_journey_today": return ["ui_" + short] if have("ui_" + short) else []
	if short != s and have("ui_" + short): return ["ui_" + short]
	if short.length() > 1: silent[words] = true
	return []

## What it says on a button, also when the words were drawn by hand.
static func words_on(b: BaseButton) -> String:
	if b.has_meta("quiet"): return ""
	if b.has_meta("read"): return str(b.get_meta("read"))
	if b is Btn:
		if b.label != "": return b.label
		if b.has_meta("drawn"): return " ".join(b.get_meta("drawn"))
		return ICONS.get(b.icon_name, "")
	return ""

static func only_icon(b: BaseButton) -> bool:
	return b.has_meta("icon") or (b is Btn and b.label == "" and not b.has_meta("drawn") and not b.has_meta("read"))

# ---------------------------------------------------------------- saying it
static func busy() -> bool:
	return not Sound.quiet() or VoiceManager.busy()

## Says a name, but never talks over anything else.
static func tell(words: String) -> void:
	if me == null or words == "" or busy(): return
	var l := lines(words)
	if l.is_empty(): return
	# The same word over and over is no help to anybody
	if words == me.last and Time.get_ticks_msec() - me.last_at < 4000: return
	me.last = words
	me.last_at = Time.get_ticks_msec()
	Sound.say_label(l)

func pressed(b: BaseButton) -> void:
	if not is_instance_valid(b) or app == null or only_icon(b): return
	# The grown-up page can be recording
	if app.where == "numbers" and app.screen and app.screen.where == "grown": return
	var words := words_on(b)
	# A bare number is an answer, and the game replies to that itself
	if RegEx.create_from_string("[A-Za-z]{2}").search(words): later(words)

## A moment later, when it is clear that nothing else is going to speak.
static func later(words: String) -> void:
	if me == null: return
	for i in 4: await me.get_tree().process_frame
	if me: tell(words)

## Every button that can be seen: [box, words, button], from top to bottom.
func seen() -> Array:
	var out: Array = []
	if app == null or app.screen == null: return out
	if app.screen.has_method("read_list"): return app.screen.read_list()
	var view := get_viewport_rect()
	for b in app.screen.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion(): continue
		var r: Rect2 = b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
		if not view.has_point(r.get_center()): continue
		out.append([r, words_on(b), b])
	return out

func start() -> void:
	stop()
	Sound.hush()
	VoiceManager.stop()
	var all := seen().filter(func(q): return q[1] != "" and not lines(q[1]).is_empty() and not q[1] in ["Home", "Voice", "Music", "Settings", "Listen", "Back", "Next"])
	all.sort_custom(func(a, b):
		var ya: float = a[0].position.y
		var yb: float = b[0].position.y
		return a[0].position.x < b[0].position.x if absf(ya - yb) < 40 else ya < yb)
	for q in all: todo.append([q[0], lines(q[1])])
	gap = 0.1

func stop() -> void:
	todo.clear()
	box = Rect2()
	queue_redraw()

func reading() -> bool:
	return not todo.is_empty() or box.size != Vector2.ZERO

## Called for every touch, before the buttons get it.
func touch(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if tip != "":
				hint_off()
				Sound.hush()
			if reading():
				stop()
				Sound.hush()
			held = 0
			at = e.position
		else:
			held = -1
			if resting:
				if is_instance_valid(resting): resting.set_deferred("disabled", false)
				resting = null
	elif e is InputEventMouseMotion:
		if held >= 0 and e.position.distance_to(at) > 30: held = -1

func _process(d: float) -> void:
	if tip != "":
		tip_t += d
		if tip_t > 5.0 and Sound.quiet() and not resting or tip_t > 14: hint_off()
	if held >= 0:
		held += d
		if held > HOLD:
			held = -1
			explain(at)
	if not reading(): return
	if busy(): return
	gap -= d
	if gap > 0: return
	if todo.is_empty():
		stop()
		return
	var q: Array = todo.pop_front()
	box = q[0]
	gap = 0.18
	if Save.on("voice"): Sound.say_label(q[1])
	else: gap = 0.6
	queue_redraw()

## A finger rests on something: say what it is. Lifting it still presses, sliding off does not.
func explain(p: Vector2) -> void:
	var list := seen()
	for i in range(list.size() - 1, -1, -1):
		if not list[i][0].has_point(p): continue
		var b = list[i][2]
		# Buttons that work by being held keep doing just that
		if b is BaseButton and b.has_meta("held"): return
		if b is BaseButton and b.has_meta("tip"):
			resting = b
			b.disabled = true
			return hint(b, b.get_meta("tip"))
		var l := lines(list[i][1])
		if l.is_empty(): return
		VoiceManager.stop()
		last = list[i][1]
		last_at = Time.get_ticks_msec()
		Sound.say_label(l)
		return

func _draw() -> void:
	if tip != "": draw_tip()
	if box.size == Vector2.ZERO: return
	draw_rect(box.grow(5), Color("fbf3e0"), false, 16)
	draw_rect(box.grow(5), Color("c4472d"), false, 9)
