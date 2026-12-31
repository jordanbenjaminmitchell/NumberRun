extends Control
## A first look at every game: three real pictures of each, one short line, and a button that starts it. It goes on by itself, and at the end the player picks a favorite.
const Fam := preload("res://scripts/Fam.gd")
const GAMES := {
	numbers = ["ABC 123 Journey", "4e7f4b", "Run, jump, and learn numbers, letters and reading."],
	arcade = ["Arcade", "6a4a8c", "Quick games for the whole family. Try to beat the best score!"],
	blocky = ["Blocky Blaster", "2f5d8a", "Fill a row with blocks, and it pops!"],
	bounce = ["Moon Bounce", "4a4e8a", "Bounce from the Earth all the way to the Moon."],
	town = ["Our Town", "b0476a", "Build houses with your stars, and help your neighbors."],
	siren = ["Siren City", "c4472d", "Drive fire trucks, boats and a moon rover to the rescue!"]}
const ORDER := ["numbers", "arcade", "blocky", "bounce", "town", "siren"]
const EACH := 6.2             # seconds for one game, when nobody touches anything
var main
var app
var t := 0.0
var now := 0
var since := 0.0              # how long this game has been showing
var alone := true             # nobody has picked a game yet, so it goes on by itself
var done := false             # all of them were shown: time to pick
var seen := {}
var pics := {}
var frame := Rect2()

func _ready() -> void:
	for g in ORDER: pics[g] = range(1, 4).map(func(i): return Fam.pic("res://art/tour_%s_%d.jpg" % [g, i]))
	resized.connect(build)
	show_game(0)

func show_game(i: int) -> void:
	now = i
	since = 0
	seen[i] = true
	Sound.say(["to_" + ORDER[i]])
	build.call_deferred()

func go(g: String) -> void:
	Sound.hush()
	# These two are in the arcade, so that is where home leads from them
	if g in ["blocky", "bounce"]: main.arcade_game(g)
	elif g in ["town", "arcade"]: main.open(g)
	else: main.play(g)

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func lines_in(s: String, w: float, sz: int) -> Array:
	var out: Array = [""]
	for q in s.split(" "):
		var more: String = (out[-1] + " " + q).strip_edges()
		if Art.font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: out.append(q)
		else: out[-1] = more
	return out

func build() -> void:
	for c in get_children(): c.queue_free()
	var full := minf(size.x - 80, 1320)
	var left := (size.x - full) / 2
	var row := minf(150, size.y * 0.21)
	add_child(Btn.make(Rect2(left, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	add_child(Btn.make(Rect2(left + 104, 24, 88, 88), "voice", "", Color("2f5d8a"), func(): Sound.say(["to_" + ORDER[now]])))
	# The picture is as big as the screen lets it be
	var high := size.y - 136 - row - 48
	var w := minf(full * 0.56, high * 16.0 / 9.0)
	frame = Rect2(left, 132 + (high - w * 9 / 16) / 2, w, w * 9 / 16)
	var g: Array = GAMES[ORDER[now]]
	var side := left + w + 32
	var b := Btn.make(Rect2(side, frame.end.y - 112, left + full - side, 112), "", "Play this one!", Color(g[1]), go.bind(ORDER[now]))
	b.size_px = fit("Play this one!", b.size.x - 60, 50)
	b.picked = true
	add_child(b)
	var gap := 16.0
	var each := (full - gap * (ORDER.size() - 1)) / ORDER.size()
	for i in ORDER.size():
		var q: Array = GAMES[ORDER[i]]
		var c := Btn.make(Rect2(left + i * (each + gap), size.y - row - 22, each, row), "", "", Color(q[1]), func():
			alone = false
			if i == now: go(ORDER[i])
			else: show_game(i))
		c.set_meta("read", q[0])
		c.picked = i == now
		c.draw_more = func(on: Btn, m: Vector2):
			var hop := absf(sin(t * 4 + i * 0.8)) * 5 if done and not Art.calm() else 0.0
			var tx: Texture2D = pics[ORDER[i]][0]
			var room := Vector2(each - 28, row - 58)
			var part := Vector2(tx.get_width(), tx.get_width() * room.y / room.x)
			on.draw_texture_rect_region(tx, Rect2(Vector2(14, 12 - hop + m.y - (row - 7) / 2), room), Rect2(Vector2(0, (tx.get_height() - part.y) / 2), part))
			Art.text(on, q[0], Vector2(m.x, m.y + row / 2 - 28), fit(q[0], each - 24, 28), Art.CREAM)
		add_child(c)

func _process(d: float) -> void:
	t += d
	since += d
	if alone and since > EACH:
		if now < ORDER.size() - 1: show_game(now + 1)
		else:
			alone = false
			done = true
			Sound.say(["to_pick"])
	for b in get_children(): if b is Btn and b.draw_more.is_valid(): b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 300 + t * 6, "meadow", size.y - 60)
	var words := "Pick your favorite!" if done or not alone else "Look what you can play!"
	Art.text(self, words, Vector2(size.x / 2 + 60, 74), fit(words, size.x - 480, 60), Art.INK, 20)
	var g: Array = GAMES[ORDER[now]]
	Art.panel(self, frame.grow(12), Color(g[1]))
	# Three pictures, one melting into the next
	var f := since / (EACH / 3)
	var k := int(f)
	var here: Array = pics[ORDER[now]]
	draw_texture_rect(here[k % 3], frame, false)
	var mix := smoothstep(0.82, 1.0, f - k)
	if mix > 0: draw_texture_rect(here[(k + 1) % 3], frame, false, Color(1, 1, 1, mix))
	var x := frame.end.x + 32
	var w := minf(size.x - 80, 1320) + (size.x - minf(size.x - 80, 1320)) / 2 - x
	var box := Rect2(x, frame.position.y - 12, w, frame.size.y - 112)
	Art.panel(self, box, Art.CREAM)
	Art.text(self, g[0], Vector2(x + w / 2, box.position.y + 50), fit(g[0], w - 50, 50), Color(g[1]))
	var lines: Array = lines_in(g[2], w - 60, 32)
	var y := box.position.y + 90 + (box.size.y - 90) / 2 - (lines.size() - 1) * 21
	for i in lines.size(): Art.text(self, lines[i], Vector2(x + w / 2, y + i * 42), 32, Art.INK)
