extends Control
## Spend stars on things to wear. Tap to buy, tap again to take off. Nothing here costs real money.
const TABS := [["hat", "Hats", "hat_wizard"], ["face", "Faces", "face_stars"], ["back", "Backs", "back_pack"], ["shoes", "Shoes", "shoe_boots"], ["trail", "Trails", "sticker_star"]]
const ITEMS := [
	["hat", "cap", 5], ["hat", "bow", 8], ["hat", "beanie", 8], ["hat", "straw", 10], ["hat", "party", 12], ["hat", "ears", 14], ["hat", "chef", 15], ["hat", "flowers", 16], ["hat", "cowboy", 18],
	["hat", "wizard", 20], ["hat", "grad", 22], ["hat", "fire", 24], ["hat", "tophat", 26], ["hat", "pirate", 28], ["hat", "crown", 30], ["hat", "propeller", 34], ["hat", "viking", 38], ["hat", "astro", 45],
	["face", "nose", 5], ["face", "glasses", 8], ["face", "mustache", 10], ["face", "patch", 12], ["face", "monocle", 14], ["face", "goggles", 16], ["face", "hearts", 20], ["face", "shades", 24], ["face", "mask", 28], ["face", "stars", 32],
	["back", "pack", 10], ["back", "flag", 12], ["back", "cape", 16], ["back", "umbrella", 18], ["back", "balloons", 20], ["back", "guitar", 24], ["back", "shell", 28], ["back", "wings", 34], ["back", "jet", 42], ["back", "dragon", 50],
	["shoes", "blue", 4], ["shoes", "green", 6], ["shoes", "boots", 10], ["shoes", "slippers", 12], ["shoes", "gold", 15], ["shoes", "cowboy", 18], ["shoes", "flippers", 20], ["shoes", "rainbow", 25], ["shoes", "skates", 28], ["shoes", "rocket", 40],
	["trail", "bubbles", 10], ["trail", "leaves", 12], ["trail", "hearts", 15], ["trail", "stars", 18], ["trail", "snow", 20], ["trail", "notes", 22], ["trail", "confetti", 25], ["trail", "rainbow", 28], ["trail", "paint", 32], ["trail", "fire", 40],
]
var main
var tab := "hat"
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var left := maxf(330, size.x * 0.3)
	var room := size.x - left - 40
	var tw := room / 5 - 10
	for i in 5:
		var q: Array = TABS[i]
		var b := Btn.make(Rect2(left + i * (tw + 10), 24, tw, 88), "", q[1], Color("2f5d8a") if tab == q[0] else Color("8d867b"), func():
			tab = q[0]
			build.call_deferred())
		b.picture = q[2]
		b.size_px = 25
		b.picked = tab == q[0]
		add_child(b)
	var list: Array = ITEMS.filter(func(it): return it[0] == tab)
	var across := 5 if list.size() <= 10 else 6
	var down := int(ceil(list.size() / float(across)))
	var cw := room / across - 12
	var ch := minf(212, (size.y - 150) / maxi(3, down) - 12)
	for i in list.size():
		var it: Array = list[i]
		var id: String = it[0] + "_" + it[1]
		var own: bool = Save.owns(id)
		var on: bool = own and Save.wearing(it[0]) == it[1]
		var b := Btn.make(Rect2(left + (i % across) * (cw + 12), 134 + (i / across) * (ch + 12), cw, ch), "", "", Color("cfe0b4") if own else Art.CREAM, choose.bind(it))
		b.picked = on
		b.draw_more = func(q: Btn, c: Vector2):
			var s := minf(cw - 20, ch - 62)
			show_item(q, it, c - Vector2(0, 20), s)
			var foot := Vector2(c.x, q.size.y - 32)
			if own: q.draw_polyline(PackedVector2Array([foot + Vector2(-14, -2), foot + Vector2(-3, 9), foot + Vector2(16, -13)]), Color("4e7f4b") if on else Color("8d867b"), 8, true)
			else:
				Art.star(q, foot - Vector2(24, 0), 15, Save.wallet() >= it[2])
				Art.text(q, str(it[2]), foot + Vector2(12, 0), 28, Art.INK)
		add_child(b)

static func show_item(q: CanvasItem, it: Array, c: Vector2, s: float) -> void:
	match it[0]:
		"trail":
			Art.panel(q, Rect2(c - Vector2(s * 0.62, s * 0.4), Vector2(s * 1.24, s * 0.8)), Color("35506b"), 0, 0, false)
			for k in 3: Art.bit(q, it[1], c + Vector2((k - 1) * s * 0.36, (k % 2) * 14 - 7), 2 + k, 1.0, 1.0)
		"shoes":
			var plain: bool = Art.SHOES.has(it[1])
			for k in 2:
				var w := s * 0.62
				var tint := Color.WHITE
				if plain: tint = Color(Art.SHOES[it[1]]) if it[1] != "rainbow" else Color(["e9b23b", "2a7f7a"][k])
				q.draw_texture_rect(Art.pic("shoe" if plain else "shoe_" + it[1]), Rect2(c + Vector2((k - 0.5) * s * 0.5 - w / 2, -w * 0.34), Vector2(w, w * 0.667)), false, tint)
		_:
			var tx := Art.pic(it[0] + "_" + it[1])
			var k := s / maxf(tx.get_width(), tx.get_height()) * (1.12 if it[0] != "face" else 1.2)
			var z := Vector2(tx.get_width(), tx.get_height()) * k
			q.draw_texture_rect(tx, Rect2(c - z / 2 - (Vector2(0, z.y * 0.1) if it[0] == "hat" else Vector2.ZERO), z), false)

func choose(it: Array) -> void:
	var id: String = it[0] + "_" + it[1]
	var had := Save.owns(id)
	if not Save.buy(id, it[2]):
		Sound.say(["poor"])
		return
	Save.wear(it[0], "" if had and Save.wearing(it[0]) == it[1] else it[1])
	if not had: Sound.play("win")
	build.call_deferred()

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	var g := size.y - 130
	Art.scenery(self, size, t * 90, "meadow", g)
	var left := maxf(330, size.x * 0.3)
	var foot := Vector2(left * 0.52, g)
	var h := minf(230, left * 0.6)
	Art.shadow(self, foot + Vector2(0, 4), h * 1.05)
	Art.trail(self, foot, h, t * 8)
	Art.runner(self, "num", 5, foot, h, t * 8)
	Art.panel(self, Rect2(152, 34, minf(150, left - 170), 72), Art.CREAM)
	Art.star(self, Vector2(182, 70), 20)
	Art.text(self, str(Save.wallet()), Vector2(152 + minf(150, left - 170) * 0.62, 70), 34, Art.INK)
	var mine := ITEMS.filter(func(it): return Save.owns(it[0] + "_" + it[1])).size()
	Art.text(self, "%d of %d" % [mine, ITEMS.size()], Vector2(left * 0.5, size.y - 44), 30, Art.INK, 16)
