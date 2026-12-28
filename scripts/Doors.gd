extends Control
## Two rooms off the home screen, so that it only shows the big things: Make, and My Things.
const Fam := preload("res://scripts/Fam.gd")
const ROOMS := {
	make = ["Make", "meadow", [["Music", "2a7f7a", ["e_drum", "e_note", "e_guitar"]], ["Color", "b0476a", []], ["Paint", "d9692a", ["paint"]], ["Build", "5d6b3a", ["e_hammer", "e_brick"]]]],
	things = ["My Things", "candy", [["Shop", "b98147", ["hat_wizard"]], ["Stickers", "7a3e5d", ["sticker_star", "sticker_rocket"]], ["Garden", "4e7f4b", ["g_pot1", "e_tulip"]], ["Trucks", "c4472d", []]]]}
var main
var kind := "make"
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	build()
	Sound.say(["ui_" + Reader.slug(ROOMS[kind][0])])

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("c4472d"), func(): main.open("menu")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var list: Array = ROOMS[kind][2]
	var w := minf(300, (size.x - 96) / 4 - 24)
	for i in 4:
		var q: Array = list[i]
		var b := Btn.make(Rect2(size.x / 2 + (i - 2) * (w + 24) + 12, size.y / 2 - 130, w, 330), "", "", Color(q[1]), go.bind(q[0]))
		b.set_meta("read", q[0])
		b.draw_more = func(k: Btn, c: Vector2):
			Art.panel(k, Rect2(18, 20, w - 36, 220), Art.CREAM)
			var m := Vector2(c.x, 130)
			var hop := 0.0 if Art.calm() else absf(sin(t * 2 + i)) * 8
			match q[0]:
				"Color": for n in 3:
					var at := m + Vector2((n - 1) * 70, -10 if n == 1 else 14)
					k.draw_colored_polygon(Art.snipped(at, 38, 16), Color(["e9b23b", "6aa5c9", "5f8f4f"][n]))
					Art.text(k, str(n + 1), at, 44, Art.INK)
				"Paint": Art.number(k, Save.face(), m + Vector2(0, 80 - hop), 160)
				"Trucks": Fam.fit(k, Fam.pic("res://siren/art/fire_truck.png"), m - Vector2(0, hop), Vector2(w - 70, 170))
				_:
					var pics: Array = q[2]
					for n in pics.size(): Fam.fit(k, Art.pic(pics[n]), m + Vector2((n - (pics.size() - 1) / 2.0) * 78, (n % 2) * 16 - hop), Vector2(130, 150) if pics.size() < 3 else Vector2(84, 110))
			Art.text(k, q[0], Vector2(c.x, 284), 42, Art.CREAM)
		add_child(b)

func go(what: String) -> void:
	match what:
		"Music": main.open("music")
		"Color": main.open("color")
		"Shop": main.open("shop")
		"Stickers": main.open("book")
		"Paint": main.play("numbers", "paint")
		"Build": main.play("numbers", "make")
		"Garden": main.play("numbers", "patch")
		"Trucks": main.play("siren", "open_paint")

func _process(d: float) -> void:
	t += d
	for b in get_children(): if b is Btn: b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 300, ROOMS[kind][1], size.y - 60)
	Art.text(self, ROOMS[kind][0], Vector2(size.x / 2, 70), 66, Art.INK, 18)
