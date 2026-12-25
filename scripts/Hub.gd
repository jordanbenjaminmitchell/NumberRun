extends Control
## The home screen: three paper windows, one for each game.
const GAMES := [["numbers", "Number Journey", "4e7f4b"], ["blocky", "Blocky Blaster", "2f5d8a"], ["siren", "Siren City", "c4472d"]]
var main
var t := 0.0
var cards: Array = []
var held := {}

func _ready() -> void:
	Sound.tune("meadow")
	Sound.say(["fam_pick"])
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	cards.clear()
	var gap := 26.0
	var w := minf(440, (size.x - 96 - gap * 2) / 3)
	var h := size.y - 316
	var left := size.x / 2 - (w * 3 + gap * 2) / 2
	for i in 3:
		var g: Array = GAMES[i]
		var b := Btn.make(Rect2(left + i * (w + gap), 176, w, h), "", "", Color(g[2]), func(): choose(g[0]))
		b.draw_more = func(q: Btn, c: Vector2): Art.text(q, g[1], Vector2(c.x, q.size.y - 44 + (c.y - (q.size.y - 7) / 2)), fit(g[1], w - 30, 44), Art.CREAM)
		add_child(b)
		# The picture sits in a cut-out window, so nothing spills over the frame
		var win := Control.new()
		win.position = Vector2(20, 20)
		win.size = Vector2(w - 40, h - 104)
		win.clip_contents = true
		win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.draw.connect(scene.bind(g[0], win))
		b.add_child(win)
		cards.append(win)
	var me := Btn.make(Rect2(left, size.y - 116, 300, 88), "", "", Color("2a7f7a"), func(): main.open("players"))
	me.draw_more = func(q: Btn, c: Vector2):
		Art.number(q, Save.face(), Vector2(46, c.y + 28), 56)
		Art.text(q, Save.name_of(), Vector2(182, c.y), fit(Save.name_of(), 190, 34), Art.CREAM)
	add_child(me)
	var right := left + w * 3 + gap * 2
	# Whose name the voice says, in all three games
	var from := left + 316
	var room := right - 304 - from
	var tw := minf(room, 400)
	var talk := Btn.make(Rect2(from + (room - tw) / 2, size.y - 116, tw, 88), "", "", Color("7a3e5d"), func(): pass)
	talk.draw_more = func(q: Btn, c: Vector2): face_row(q, c)
	talk.pressed.connect(func():
		Save.next_call()
		Sound.greet()
		talk.queue_redraw())
	add_child(talk)
	add_child(Btn.make(Rect2(right - 88, size.y - 116, 88, 88), "gear", "", Color("4a4e8a"), func(): main.play("numbers", "settings")))
	var n := 0
	for k in ["music", "voice"]:
		var b := Btn.make(Rect2(right - 188 - n * 100, size.y - 116, 88, 88), k, "", Color("2a7f7a"), func(): pass)
		b.off = not Save.on(k)
		b.pressed.connect(func():
			b.off = not Save.toggle(k)
			Sound.refresh()
			b.queue_redraw())
		add_child(b)
		n += 1

const KID_PICS := {liam = "res://blocky/assets/art/pilot_0.png", ezra = "res://blocky/assets/art/pilot_1.png"}
func face_row(q: Btn, c: Vector2) -> void:
	var who := Save.call_of()
	var kids: Array = {both = ["liam", "ezra"], none = []}.get(who, [who])
	for i in kids.size():
		var tx := keep(KID_PICS[kids[i]])
		var s := tx.get_size() * minf(70.0 / tx.get_height(), 70.0 / tx.get_width())
		q.draw_texture_rect(tx, Rect2(Vector2(48 + i * 56, c.y) - s / 2, s), false)
	var words: String = preload("res://scripts/Settings.gd").talk_words()
	var x := 16.0 + kids.size() * 56 + (14 if kids.size() else 0)
	Art.text(q, words, Vector2((x + q.size.x - 12) / 2, c.y), fit(words, q.size.x - x - 24, 34), Art.CREAM)

func choose(game: String) -> void:
	Sound.say(["fam_" + game])
	# Long enough to hear the name
	set_process_input(false)
	for b in get_children(): if b is Btn: b.disabled = true
	await get_tree().create_timer(1.0 if Save.on("voice") else 0.1).timeout
	if is_inside_tree() and main: main.play(game)

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func _process(d: float) -> void:
	t += d * (0.4 if Art.calm() else 1.0)
	queue_redraw()
	for c in cards: c.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("9fc9c0"))
	# Paper hills behind everything
	for q in [[0.62, "b4d6cc", 70.0, 0.0], [0.76, "8fbf9a", 46.0, 2.0], [0.9, "6fa77c", 30.0, 4.0]]:
		var p := PackedVector2Array([Vector2(0, size.y)])
		for i in 13: p.append(Vector2(size.x * i / 12.0, size.y * q[0] - sin(i * 1.1 + q[3]) * q[2]))
		p.append(size)
		draw_colored_polygon(p, Color(q[1]))
	var total := Art.cut_title(self, "Mitchell Fam Games", Vector2(size.x / 2 - 70, 92), 78, t)
	var star_at := Vector2(minf(size.x - 220, size.x / 2 + total / 2 - 40), 54)
	Art.panel(self, Rect2(star_at, Vector2(170, 80)), Art.CREAM)
	Art.star(self, star_at + Vector2(40, 40), 24)
	Art.text(self, str(Save.wallet()), star_at + Vector2(110, 40), fit(str(Save.wallet()), 100, 38), Art.INK)

func scene(game: String, win: Control) -> void:
	var s := win.size
	match game:
		"numbers":
			var g := s.y - 62
			Art.scenery(win, s, t * 70, "meadow", g)
			Art.shadow(win, Vector2(s.x * 0.5, g + 4), 150)
			Art.runner(win, "num", int(t / 1.8) % 9 + 1, Vector2(s.x * 0.5, g), s.y * 0.42, t * 8)
		"blocky":
			win.draw_texture_rect(keep("res://blocky/assets/art/bg_navy_paper.png"), Rect2(Vector2.ZERO, Vector2(s.y, s.y) * 1.25), true)
			win.draw_texture_rect(keep("res://blocky/assets/art/prop_saturn.png"), Rect2(s.x * 0.62, 6, s.x * 0.34, s.x * 0.34), false)
			var k := minf(s.x / 6.4, s.y / 5.4)
			var o := Vector2(s.x / 2 - k * 3, s.y - k * 3.2 - 6)
			for q in [[0, 2, 1], [1, 2, 1], [1, 1, 1], [2, 2, 3], [3, 2, 3], [4, 2, 2], [5, 2, 2], [5, 1, 2], [4, 1, 0], [0, 1, 0]]: cube(win, o + Vector2(q[0], q[1]) * k, k, q[2])
			# One piece keeps falling into the gap
			var f := fmod(t, 2.6)
			var y := lerpf(-3.4, 0.0, minf(1, f / 1.5) ** 2) * k
			for q in [[2, 1, 0], [3, 1, 0], [3, 0, 0]]: cube(win, o + Vector2(q[0], q[1]) * k + Vector2(0, y), k, q[2])
		"siren":
			var g := s.y - 58
			Art.scenery(win, s, t * 120, "town", g)
			win.draw_rect(Rect2(0, g - 4, s.x, s.y), Color("59606e"))
			var x := -fposmod(t * 120, 90)
			while x < s.x:
				win.draw_rect(Rect2(x, g + 24, 48, 8), Art.CREAM)
				x += 90
			var h := s.y * 0.6
			var tx: Texture2D = keep("res://siren/art/fire_truck.png")
			var w := h * tx.get_width() / tx.get_height()
			win.draw_texture_rect(tx, Rect2(s.x / 2 - w / 2, g + 46 - h - absf(sin(t * 9)) * 3, w, h), false)

## Pictures vanish from the screen if nobody holds on to them.
func keep(path: String) -> Texture2D:
	if not held.has(path): held[path] = load(path)
	return held[path]

func cube(ci: Control, at: Vector2, k: float, c: int) -> void:
	ci.draw_rect(Rect2(at + Vector2(3, 6), Vector2(k - 3, k)), Color(0.05, 0.05, 0.1, 0.3))
	ci.draw_texture_rect(keep("res://blocky/assets/art/block_%d.png" % c), Rect2(at, Vector2(k - 3, k + 4)), false)
