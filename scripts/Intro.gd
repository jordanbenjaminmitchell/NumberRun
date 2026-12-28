extends Control
## A short hello: A Mitchell Fam Game. A tap skips it.
const WORDS := ["A", "Mitchell", "Fam", "Game"]
const COLORS := ["4a4e8a", "c4472d", "4e7f4b", "2f5d8a"]
var main
var t := 0.0
var gone := false

func _ready() -> void:
	Sound.say(["fam_intro"])

func _process(d: float) -> void:
	t += d
	if t > 3.0: go()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and t > 0.3: go()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and t > 0.3: go()

func go() -> void:
	if gone or main == null: return
	gone = true
	# With more than one player, the first question is who is here
	if Save.stranger(): main.open("welcome")
	elif Save.players().size() > 1: main.open("players")
	else: main.open("menu")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("9fc9c0"))
	var c := size / 2
	for i in 18:
		var a := TAU * i / 18 + (0.0 if Art.calm() else t * 0.05)
		var d := Vector2.from_angle(a)
		var n := Vector2(-d.y, d.x) * size.x * 0.06
		draw_colored_polygon(PackedVector2Array([c, c + d * size.x - n * 1.5, c + d * size.x + n * 1.5]), Color("b4d6cc"))
	var x := 0.0
	var wide: Array = []
	for w in WORDS: wide.append(Art.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x + 56)
	var rows := [[0, 1], [2, 3]]
	for r in 2:
		x = c.x - (wide[rows[r][0]] + wide[rows[r][1]] + 14) / 2
		for i in rows[r]:
			# Each word drops in and settles at a slight tilt
			var k := clampf((t - 0.12 * i) / 0.4, 0, 1)
			var drop := 0.0 if Art.calm() else (1 - k) * (1 - k) * -500
			var at := Vector2(x + wide[i] / 2, c.y - 86 + r * 172 + drop)
			draw_set_transform(at, [-0.05, 0.02, 0.03, -0.03][i] * k)
			Art.panel(self, Rect2(-wide[i] / 2, -72, wide[i], 144), Color(COLORS[i]))
			Art.text(self, WORDS[i], Vector2.ZERO, 100, Art.CREAM)
			draw_set_transform(Vector2.ZERO)
			x += wide[i] + 14
	for i in 3: Art.star(self, c + Vector2((i - 1) * 90, 232 - absf(i - 1) * 14), 30 * clampf((t - 0.6 - i * 0.1) * 5, 0.01, 1))
