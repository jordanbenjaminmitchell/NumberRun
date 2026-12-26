extends "res://scripts/Act.gd"
## What the reading activities share: words in a letter-learner's font, pictures, and things on the stage that hear a finger.
var tried: Array = []
var finger := Vector2.ZERO

func begin(i: int) -> void:
	setup(i)
	tried = []
	fresh_round()
	build()

## Each activity clears its own things here.
func fresh_round() -> void: pass
## Things on the stage that hear a finger: [middle, half size, what].
func spots() -> Array: return []
func touch(_what: Variant) -> void: pass
func moved(_p: Vector2) -> void: pass
func let_go(_p: Vector2) -> void: pass

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: finger = e.position
	if e is InputEventMouseMotion: moved(e.position)
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	if not e.pressed: return let_go(e.position)
	if beast and beast.touches(e.position, 0, beast_at, 200): return beast.tickle()
	for s in spots():
		if absf(e.position.x - s[0].x) <= s[1].x and absf(e.position.y - s[0].y) <= s[1].y: return touch(s[2])

## Where the stage begins, so nothing covers the beast.
func left() -> float: return size.x * 0.17 if beast else 44.0
func center() -> float: return (left() + size.x - 44) / 2

static func say(w: String) -> String: return Abc.say(w)

## Letters as children learn to write them.
static func ink(ci: CanvasItem, s: String, at: Vector2, px: int, color := Art.INK) -> void:
	if ci is Btn: ci.drawn(s)
	var w := wide(s, px)
	ci.draw_string(Art.read, at + Vector2(-w / 2, px * 0.34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
static func wide(s: String, px: int) -> float: return Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
static func fit_px(s: String, room: float, px: int) -> int:
	while px > 16 and wide(s, px) > room: px -= 2
	return px

static func pic(ci: CanvasItem, w: String, p: Vector2, s: float, tilt := 0.0, tint := Color.WHITE) -> void: pin(ci, "e_" + w, p, s, tilt, tint)

## A card with a word, a picture or both.
func card(c: Vector2, s: Vector2, word := "", picture := "", back := Art.CREAM, color := Art.INK) -> void:
	Art.panel(self, Rect2(c - s / 2, s), back)
	var both := word != "" and picture != ""
	if picture != "": pic(self, picture, c - Vector2(0, s.y * 0.13 if both else 0.0), minf(s.x * 0.8, s.y * (0.6 if both else 0.8)))
	if word != "": ink(self, word, c + Vector2(0, s.y * 0.35 if both else 0.0), fit_px(word, s.x - 24, int(s.y * (0.24 if both else 0.5))), color)

## Answer buttons with a picture, a word, or both.
func picture_answers(list: Array, act: Callable, words_too := false) -> void:
	answers(list, act, 230, func(b: Btn, c: Vector2, w: String):
		# It bounces while its name is said
		var now := 14.0 if Sound.now == say(w) and Sound.voice.playing and stage == "play" else 0.0
		pic(b, w, c - Vector2(0, (14 if words_too else 0) + now * 0.5), (78 if words_too else 100) + now)
		if words_too: ink(b, w, c + Vector2(0, 42), 30, Art.CREAM), 62, tried)
	name_buttons(list)
func word_answers(list: Array, act: Callable, room := 260.0, px := 60) -> void:
	answers(list, act, room, func(b: Btn, c: Vector2, w: String): ink(b, w, c, fit_px(w, b.size.x - 26, px), Art.CREAM), 62, tried)
	name_buttons(list)
## Holding a finger on an answer says it.
func name_buttons(list: Array) -> void:
	var all := box.get_children().filter(func(b): return b is Btn)
	for i in mini(list.size(), all.size()): all[i].set_meta("read", str(list[i]))

func again(lines: Array, text: String, tip := "") -> void:
	miss(lines, text, tip)
	controls()

## A speaker, on things that talk when they are touched.
static func ear(on: CanvasItem, at: Vector2, s := 1.0) -> void:
	on.draw_circle(at, 24 * s, Color("7a3e5d"), true, -1, true)
	for z in [[-11, -5, 6, 10], [-5, -10, 6, 20]]: on.draw_rect(Rect2(at + Vector2(z[0], z[1]) * s, Vector2(z[2], z[3]) * s), Art.CREAM)
	on.draw_arc(at + Vector2(3, 0) * s, 11 * s, -0.8, 0.8, 10, Art.CREAM, 3 * s, true)

func sway(i: float, much := 1.0) -> float: return 0.0 if Art.calm() else sin(t * 1.6 + i * 1.7) * much
func hop(i := 0.0, much := 16.0) -> float: return 0.0 if Art.calm() else absf(sin(t * 5 + i)) * much
func cheer(more: Array, secs := 3.0) -> void:
	right("yes%d" % (round_i % 3), "", secs)
	Sound.say(["yes%d" % (round_i % 3)] + more)
