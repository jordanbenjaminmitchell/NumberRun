extends Control
## Spend stars on things to wear. Tap to buy, tap again to take off.
const ITEMS := [
	["hat", "cap", 5], ["hat", "bow", 8], ["hat", "party", 12], ["hat", "wizard", 20], ["hat", "crown", 30],
	["shoes", "blue", 4], ["shoes", "green", 6], ["shoes", "gold", 15], ["shoes", "rainbow", 25],
	["trail", "bubbles", 10], ["trail", "stars", 18], ["trail", "rainbow", 28],
]
var main
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("18b8c4"), func(): main.open("menu")))
	var x0 := size.x / 2 - 130
	var y0 := size.y / 2 - 226
	for i in ITEMS.size():
		var it: Array = ITEMS[i]
		var id: String = it[0] + "_" + it[1]
		var b := Btn.make(Rect2(x0 + (i % 4) * 172, y0 + (i / 4) * 180, 156, 166), "", "", Color("8a45d6"), func(): choose(it))
		b.picked = Save.wearing(it[0]) == it[1]
		if Save.owns(id): b.color = Color("1f9e55")
		b.draw_more = func(q: Btn, c: Vector2):
			var p := c - Vector2(0, 24)
			if it[0] == "hat": Art.hat(q, it[1], p + Vector2(0, 26), 0.95)
			elif it[0] == "shoes":
				for s in [-1, 1]:
					q.draw_circle(p + Vector2(s * 26, 6), 27, Art.INK, true, -1, true)
					q.draw_circle(p + Vector2(s * 26, 6), 22, Color.from_hsv(0.3 + s * 0.25, 0.7, 1) if it[1] == "rainbow" else Color(Art.SHOES[it[1]]), true, -1, true)
			else:
				for k in 4:
					var o := p + Vector2(-45 + k * 30, 4)
					match it[1]:
						"rainbow": for l in 5: q.draw_line(o + Vector2(-15, l * 11 - 22), o + Vector2(15, l * 11 - 22), Color.from_hsv(l * 0.17, 0.75, 1), 11)
						"stars": q.draw_colored_polygon(Btn.star(o + Vector2(0, (k % 2) * 22 - 11), 17), Color("ffe14d"))
						"bubbles": q.draw_arc(o + Vector2(0, (k % 2) * 22 - 11), 14, 0, TAU, 20, Color.WHITE, 5, true)
			if Save.owns(id):
				q.draw_polyline(PackedVector2Array([c + Vector2(-16, 50), c + Vector2(-4, 62), c + Vector2(18, 36)]), Color.WHITE, 9, true)
			else:
				q.draw_colored_polygon(Btn.star(c + Vector2(-24, 50), 18), Color("ffe14d"))
				Art.text(q, str(it[2]), c + Vector2(16, 50), 34, Color.WHITE, 10)
		add_child(b)

func choose(it: Array) -> void:
	var id: String = it[0] + "_" + it[1]
	var had := Save.owns(id)
	if not Save.buy(id, it[2]):
		Sound.say(["poor"])
		return
	Save.wear(it[0], "" if had and Save.wearing(it[0]) == it[1] else it[1])
	if not had: Sound.play("win")
	build()

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	var g := size.y - 150
	Art.scenery(self, size, t * 90, "meadow", g)
	var foot := Vector2(size.x / 2 - 330, g)
	Art.shadow(self, foot + Vector2(0, 4), 240)
	Art.trail(self, foot, 230, t * 8)
	Art.runner(self, "num", 5, foot, 230, t * 8)
	Art.panel(self, Rect2(size.x / 2 - 90, 24, 210, 84), Color("fff6df"), 28, 6)
	draw_colored_polygon(Btn.star(Vector2(size.x / 2 - 40, 67), 28), Color("ffc21f"))
	Art.text(self, str(Save.wallet()), Vector2(size.x / 2 + 40, 66), 50, Art.INK)
