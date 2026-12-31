extends Control
## The very first minutes of a new family: who are you, what is your name. Three taps, and then a look at all the games.
## A grown-up can read on one page what is in here.
const STEPS := ["hello", "face", "name"]
const FACTS := [["e_school", "Math and reading for kindergarten to grade 2, hidden inside games."], ["e_star", "Play is one path that adjusts itself to your child."], ["e_book", "Everything is read out loud. No reading needed."],
	["e_lock", "No ads, no accounts, no internet, and nothing to buy."], ["e_clock", "No clock is running, unless you pick a race."], ["e_eye", "In the settings, hold Grown-ups to see every skill and what was missed."]]
var main
var app
var step := "hello"
var face := 0
var typed: LineEdit
var hear: Btn
var kept := ""
var note := ""
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	Way.guess(Save.cfg)
	go("hello")

func go(to: String) -> void:
	if typed and is_instance_valid(typed): kept = typed.text.strip_edges()
	step = to
	Sound.say({hello = ["we_hello"], face = ["we_face"], name = ["we_name"], grown = []}[to])
	build.call_deferred()

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

## The players are there already, so this leads to the question who is playing. On an empty list somebody makes the first one.
func start() -> void:
	Save.newcomers = false
	if main and Save.players().size() > 1: main.open("players")
	else: go("face")

func back() -> void: go("hello" if step == "grown" else STEPS[maxi(0, STEPS.find(step) - 1)])

# ---------------------------------------------------------------- buttons
func build() -> void:
	if typed and is_instance_valid(typed): kept = typed.text.strip_edges()
	for c in get_children(): c.queue_free()
	typed = null
	hear = null
	var c := size / 2
	if step != "hello":
		add_child(Btn.make(Rect2(40, 24, 88, 88), "back", "", Color("7a3e5d"), back))
		if step != "grown": add_child(Btn.make(Rect2(144, 24, 88, 88), "voice", "", Color("2f5d8a"), func(): Sound.say({face = ["we_face"], name = ["we_name"]}[step])))
	match step:
		"hello":
			big_one("Let's go!", start, size.y - 280)
			var g := Btn.make(Rect2(c.x - 170, size.y - 116, 340, 84), "", "For grown-ups", Color("8d867b"), func(): go("grown"))
			g.size_px = 34
			add_child(g)
		"face": build_faces()
		"name": build_name()
		"grown": big_one("OK", back, size.y - 128)
	queue_redraw()

func big_one(words: String, then: Callable, y: float) -> Btn:
	var b := Btn.make(Rect2(size.x / 2 - 210, y, 420, 112), "", words, Color("4e7f4b"), then)
	b.size_px = 54
	b.picked = true
	add_child(b)
	return b

func build_faces() -> void:
	# The crew on top, and the numbers below. One tap picks, and goes on
	var all: Array = Art.CREW_FACES + range(1, 10)
	var w := minf(170, (size.x - 60) / 9)
	var h := minf(250, (size.y - 190) / 2)
	for i in all.size():
		var n: int = all[i]
		var top := i < Art.CREW_FACES.size()
		var many := Art.CREW_FACES.size() if top else 9
		var k := i if top else i - Art.CREW_FACES.size()
		var r := Rect2(size.x / 2 + (k - many / 2.0) * w + 6, 150 + (0.0 if top else h), w - 12, h - 14)
		var b := Btn.make(r, "", "", Art.CREAM, func():
			face = n
			Sound.play("plus")
			go("name")
			Sound.add(["av_%d" % -n] if n < 0 else []))
		b.picked = face == n
		b.set_meta("read", Art.crew_of(n)[0] if n < 0 else str(n))
		b.draw_more = func(q: Btn, m: Vector2):
			var hop := 0.0 if Art.calm() else absf(sin(t * 2.4 + i * 0.7)) * 7
			Art.number(q, n, Vector2(m.x, m.y + r.size.y * 0.3 - hop), minf(r.size.y * 0.56, w * 0.8))
		add_child(b)

func build_name() -> void:
	typed = LineEdit.new()
	typed.position = Vector2(size.x / 2 - 260, size.y / 2 - 90)
	typed.size = Vector2(520, 96)
	typed.max_length = 16
	typed.placeholder_text = "Name"
	typed.text = kept
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	typed.add_theme_font_override("font", Art.font)
	typed.add_theme_font_size_override("font_size", 52)
	for q in [["font_color", Art.INK], ["caret_color", Art.INK], ["font_placeholder_color", Color("a99d86")]]: typed.add_theme_color_override(q[0], q[1])
	var box := StyleBoxFlat.new()
	box.bg_color = Art.CREAM
	box.set_border_width_all(5)
	box.border_color = Color("e9b23b")
	for k in ["normal", "focus"]: typed.add_theme_stylebox_override(k, box)
	typed.text_submitted.connect(func(_s): named())
	typed.text_changed.connect(func(_s): known.call_deferred())
	add_child(typed)
	big_one("OK", named, size.y / 2 + 100)
	known()
	if preload("res://scripts/Fam.gd").PC: typed.grab_focus()

## Can the voice say it?
func known() -> void:
	if hear and is_instance_valid(hear): hear.queue_free()
	hear = null
	if typed == null or not is_instance_valid(typed): return
	var n := typed.text.strip_edges()
	var slug := Save.known(n)
	note = "" if n == "" else "The voice can say %s!" % n if slug != "" else "What a nice name!"
	if slug != "":
		hear = Btn.make(Rect2(size.x / 2 + 280, size.y / 2 - 86, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(["names/%s_hi" % slug]))
		add_child(hear)
	queue_redraw()

## No name is fine too.
func named() -> void:
	if step != "name": return
	Sound.play("plus")
	finish()

func finish() -> void:
	if typed and is_instance_valid(typed): kept = typed.text.strip_edges()
	Save.enlist(Save.who, face if face != 0 else 1, kept)
	if kept == "": Save.set_call("none")
	preload("res://scripts/First.gd").begin()
	if main: main.open("tour")

func _process(d: float) -> void:
	t += d
	for b in get_children(): if b is Btn and b.draw_more.is_valid(): b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 300 + t * 6, "meadow", size.y - 60)
	var c := size / 2
	match step:
		"hello":
			Art.cut_title(self, "Mitchellaneous Games", Vector2(c.x, 96), 92, t)
			var who := [-1, 1, -2, 2, -6, 3, -4]
			var w := minf(170, (size.x - 120) / who.size())
			for i in who.size():
				var hop := 0.0 if Art.calm() else maxf(0, sin(t * 3 - i * 0.7)) * 34
				var foot := Vector2(c.x + (i - (who.size() - 1) / 2.0) * w, size.y - 310)
				Art.shadow(self, foot, 100 - hop * 0.6)
				Art.runner(self, "num", who[i], foot - Vector2(0, hop), 132, t * 4 + i, hop > 6)
		"face": Art.text(self, "Who do you want to be?", Vector2(c.x + 60, 74), fit("Who do you want to be?", size.x - 420, 56), Art.INK, 20)
		"name":
			Art.text(self, "What is your name?", Vector2(c.x + 60, 74), fit("What is your name?", size.x - 420, 56), Art.INK, 20)
			Art.runner(self, "num", face if face != 0 else 1, Vector2(maxf(120, c.x - 400), c.y + 90), 170, t * 4, false, note != "")
			if note != "": Art.text(self, note, Vector2(c.x, c.y + 50), 32, Art.INK, 14)
		"grown":
			var r := Rect2(c.x - minf(560, size.x / 2 - 40), 130, minf(1120, size.x - 80), size.y - 274)
			Art.panel(self, r, Art.CREAM)
			Art.text(self, "For grown-ups", Vector2(c.x, 74), 56, Art.INK, 20)
			var h := (r.size.y - 30) / FACTS.size()
			for i in FACTS.size():
				var y := r.position.y + 15 + h * (i + 0.5)
				preload("res://scripts/Fam.gd").fit(self, Art.pic(FACTS[i][0]), Vector2(r.position.x + 58, y), Vector2.ONE * minf(56, h - 8))
				draw_string(Art.font, Vector2(r.position.x + 108, y + 10), FACTS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, fit(FACTS[i][1], r.size.x - 140, 32), Art.INK)
