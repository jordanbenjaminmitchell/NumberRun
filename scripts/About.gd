extends Control
## About the app, on the grown-ups page, and one quiet way to support it.
## The link out of the app needs a PIN that a grown-up chose. Choosing one takes a sum that is too hard for a young child.
## It locks again when this page closes, when the app goes to the back, and after the browser opens. Nothing is sent and nothing is unlocked by a tip.
const URL := "https://ko-fi.com/jordanbmitchell"
## Turn this on when the page can take tips. It stays off in a build for a store until its rules for children's apps have been looked at.
static var on := false
const TRIES := 3
const REST := 60.0
static var opener := func(u: String) -> int: return OS.shell_open(u)
static var misses := 0
static var rest_until := 0
var state := "locked"        # locked, pin, sum, new, open, ask, failed
var typed := ""
var note := ""
var quiet_until := 0
var x := 0
var y := 0

func _ready() -> void:
	resized.connect(build)
	build()

static func pin() -> String: return Save.people.get_value("grown", "pin", "")
static func scramble(p: String) -> String: return ("fam " + p).sha256_text()

func lock() -> void:
	if state == "locked": return
	go("locked")
func go(to: String, say := "") -> void:
	state = to
	typed = ""
	note = say
	if to == "sum":
		x = randi_range(13, 19)
		y = randi_range(13, 29)
	build.call_deferred()

func resting() -> bool: return Time.get_ticks_msec() < rest_until

func unlock() -> void:
	# A finger that is still tapping after the browser opened does not start again
	if state != "locked" or Time.get_ticks_msec() < quiet_until: return
	if resting(): return go("locked", "Too many tries. Wait a minute.")
	go("pin" if pin() != "" else "sum")

func dismiss() -> bool:
	match state:
		"ask", "failed": go("open")
		"pin", "sum", "new": go("locked")
		_: return false
	return true

func want() -> int: return 4 if state in ["pin", "new"] else 3
func press(k: String) -> void:
	if not state in ["pin", "sum", "new"]: return
	note = ""
	if k == "back": typed = typed.left(-1)
	elif typed.length() < want(): typed += k
	queue_redraw()
	if typed.length() < want(): return
	match state:
		"new":
			Save.people.set_value("grown", "pin", scramble(typed))
			Save.keep_list()
			go("open")
		"pin": right_or_not(scramble(typed) == pin(), "open", "That is not the PIN.")
		"sum": right_or_not(int(typed) == x * y, "new", "That is not it.")

func right_or_not(ok: bool, to: String, no: String) -> void:
	if ok:
		misses = 0
		return go(to)
	misses += 1
	if misses >= TRIES:
		misses = 0
		rest_until = Time.get_ticks_msec() + int(REST * 1000)
		return go("locked", "Too many tries. Wait a minute.")
	go(state, no)

func open_link() -> void:
	if state != "ask": return
	state = "gone"
	if opener.call(URL) == OK:
		quiet_until = Time.get_ticks_msec() + 900
		go("locked")
	else: go("failed")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready(): lock()

func card() -> Rect2: return Rect2(size.x / 2 - 480, 4, 960, size.y - 24)

func button(r: Rect2, label: String, c: Color, act: Callable, icon := "") -> void:
	var b := Btn.make(r, icon, label, c, act)
	b.size_px = 30
	add_child(b)

func build() -> void:
	for c in get_children(): c.queue_free()
	var r := card()
	var m := r.get_center()
	match state:
		"locked": if on: button(Rect2(m.x - 190, r.end.y - 116, 380, 92), "Grown-ups: unlock", Color("7a3e5d"), unlock)
		"open": button(Rect2(m.x - 190, r.end.y - 116, 380, 92), "Support on Ko-fi", Color("2f5d8a"), func(): go("ask"))
		"ask":
			button(Rect2(m.x - 330, r.end.y - 126, 320, 100), "Cancel", Color("8d867b"), func(): go("open"))
			button(Rect2(m.x + 10, r.end.y - 126, 320, 100), "Open browser", Color("2f5d8a"), open_link)
		"failed": button(Rect2(m.x - 160, r.end.y - 126, 320, 100), "OK", Color("2f5d8a"), func(): go("open"))
		"pin", "sum", "new":
			var w := 96.0
			var h := minf(88, (r.size.y - 40) / 4 - 8)
			for i in 12:
				var k: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "close", "0", "back"][i]
				var at := Rect2(r.end.x - 360 + (i % 3) * (w + 10), r.position.y + 24 + (i / 3) * (h + 8), w, h)
				if k.length() == 1: button(at, k, Color("2f5d8a"), press.bind(k))
				elif k == "back": button(at, "", Color("d9692a"), press.bind("back"), "undo")
				else: button(at, "", Color("8d867b"), func(): go("locked"), "back")
			if state == "pin": button(Rect2(r.position.x + 60, r.end.y - 104, 300, 80), "Forgot the PIN", Color("8d867b"), func(): go("sum"))
	queue_redraw()

func line(s: String, at: Vector2, px: int, c := Art.INK) -> void: Art.text(self, s, at, px, c)

func _draw() -> void:
	var r := card()
	var m := r.get_center()
	Art.panel(self, r, Art.CREAM)
	var top := r.position.y
	match state:
		"pin", "sum", "new":
			var c := Vector2(r.position.x + 290, top + 70)
			line({pin = "Enter the PIN", sum = "First, a sum for grown-ups", new = "Choose a PIN"}[state], c, 36, Color("7a3e5d"))
			line({pin = "Four numbers", sum = "%d \u00d7 %d = ?" % [x, y], new = "Four numbers to remember"}[state], c + Vector2(0, 60), 44 if state == "sum" else 26)
			for i in want():
				var p := c + Vector2((i - (want() - 1) / 2.0) * 74, 150)
				Art.panel(self, Rect2(p - Vector2(32, 38), Vector2(64, 76)), Color("efe3c6"))
				if i < typed.length(): line(typed[i] if state == "sum" else "\u2022", p, 46)
			if note != "": line(note, c + Vector2(0, 224), 25, Color("c4472d"))
		"ask":
			line("Open Ko-fi?", Vector2(m.x, top + 90), 50, Color("7a3e5d"))
			line("This opens Ko-fi in your browser.", Vector2(m.x, top + 180), 30)
			line("Tips are optional. The game is free either way.", Vector2(m.x, top + 226), 30)
		"failed":
			line("The browser did not open", Vector2(m.x, top + 90), 44, Color("7a3e5d"))
			line("Try again later, or visit ko-fi.com/jordanbmitchell", Vector2(m.x, top + 190), 30)
		_:
			line("Mitchellaneous Games", Vector2(m.x, top + 60), 50, Color("7a3e5d"))
			line("Version " + str(ProjectSettings.get_setting("application/config/version")), Vector2(m.x, top + 108), 24, Color("6b6257"))
			line("Made at home by a dad, with two very honest testers.", Vector2(m.x, top + 172), 29)
			line("No ads, no accounts, nothing to buy. It all works offline.", Vector2(m.x, top + 216), 29)
			line("Real instruments: tonejs-instruments, CC BY 3.0, cut and tuned. All credits: CREDITS.md on GitHub.", Vector2(m.x, r.end.y - 34 if not on else top + 312), 19, Color("6b6257"))
			if on: line("It is free, and it stays free. If you want to help it grow, you can leave a tip.", Vector2(m.x, top + 274), 24, Color("6b6257"))
			if note != "": line(note, Vector2(m.x, r.end.y - 140), 25, Color("c4472d"))
