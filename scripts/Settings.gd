extends Control
const PACE := {wait = "Wait for me", slow = "Turtle", fast = "Rabbit"}
const ROWS := [["guess", "Guess first", true], ["bigtext", "Big words", false], ["contrast", "Easy to see", false], ["calm", "Calm mode", false],
	["slowvoice", "Slow talking", false], ["voice", "Voice", true], ["fullnum", "Say full number", true], ["music", "Music", true]]
const SAY := {guess = "s_guess", bigtext = "s_big", contrast = "s_contrast", calm = "s_calm", slowvoice = "s_slowvoice", fullnum = "s_full"}
var main
var held := -1.0
var hold: Btn

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	held = -1
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var talk := Btn.make(Rect2(size.x - 48 - 330, 24, 330, 88), "voice", talk_words(), Color("2f5d8a"), func():
		Save.next_call()
		Sound.greet()
		build.call_deferred())
	add_child(talk)
	if main.app: add_child(Reader.button(Rect2(156, 24, 88, 88)))
	var w := 520.0
	var x0 := size.x / 2 - w - 14
	var y0 := size.y / 2 - 226
	var at := func(i: int): return Rect2(x0 + (i % 2) * (w + 28), y0 + (i / 2) * 114, w, 100)
	add_child(Btn.make(at.call(0), Save.pace(), PACE[Save.pace()], Color("b55a1c"), func():
		Sound.say(["pace_" + Save.next_pace()])
		build.call_deferred()))
	for i in ROWS.size():
		var r: Array = ROWS[i]
		var on: bool = Save.on(r[0], r[2])
		var b := Btn.make(at.call(i + 1), "", r[1], Color("4e7f4b") if on else Color("8d867b"), func():
			Save.toggle(r[0], r[2])
			Sound.refresh()
			if SAY.has(r[0]): Sound.say([SAY[r[0]]])
			queue_redraw()
			build.call_deferred())
		b.draw_more = func(q: Btn, c: Vector2):
			var box := Rect2(24, c.y - 26, 52, 52)
			Art.panel(q, box, Color.WHITE, 14, 5)
			if on: q.draw_polyline(PackedVector2Array([Vector2(35, c.y), Vector2(46, c.y + 13), Vector2(66, c.y - 14)]), Color("4e7f4b"), 9, true)
		add_child(b)
	hold = Btn.make(at.call(9), "people", "Grown-ups: hold", Color("7a3e5d"), func(): pass)
	hold.set_meta("held", true)
	hold.button_down.connect(func(): held = 0)
	hold.button_up.connect(func(): held = -1)
	hold.draw_more = func(q: Btn, c: Vector2):
		if held > 0: q.draw_rect(Rect2(14, c.y + 32, (q.size.x - 28) * minf(1, held / 2.0), 8), Color("e9b23b"))
	add_child(hold)
	for c in get_children(): if c is Btn: c.size_px = int(38 * minf(Art.big(), 1.15))
	talk.size_px = 34

static func talk_words() -> String:
	return {name = "Talk to " + Save.name_of(), liam = "Talk to Liam", ezra = "Talk to Ezra", both = "Talk to both", none = "Say no name"}[Save.call_of()]

func _process(d: float) -> void:
	if held >= 0:
		held += d
		hold.queue_redraw()
		if held > 2: main.open("grown")

func _draw() -> void:
	Art.scenery(self, size, 700, "meadow", size.y - 40)
	Art.text(self, "Settings", Vector2(size.x / 2, 66), 66, Color.WHITE, 22)
