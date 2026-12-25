extends Control
## The end of the big journey: pick one of three stickers, and five stars come with it.
const Fam := preload("res://scripts/Fam.gd")
var main
var t := 0.0
var won := ""

func _ready() -> void:
	resized.connect(build)
	build()
	Sound.play("win")
	Sound.say(["fam_done" if Save.fam_day().prize else "fam_prize"])

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var d := Save.fam_day()
	if d.done.size() < 3 or d.prize:
		var b := Btn.make(Rect2(size.x / 2 - 190, size.y - 128, 380, 104), "", "My stickers", Color("7a3e5d"), func(): main.open("book"))
		b.size_px = 42
		add_child(b)
		return
	var offer := Save.sticker_offer("prize-")
	for i in 3:
		var id: String = offer[i]
		var b := Btn.make(Rect2(size.x / 2 - 420 + i * 290, size.y / 2 - 120, 260, 270), "", "", Art.CREAM, func():
			Save.take_prize(id)
			won = id
			Sound.play("win")
			Sound.say(["fam_done"])
			build.call_deferred())
		b.draw_more = func(q: Btn, c: Vector2): Fam.fit(q, Fam.sticker(id), c, Vector2(210, 210))
		add_child(b)

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 900 + t * 40, "meadow", size.y - 150)
	Art.text(self, "Big Journey", Vector2(size.x / 2, 66), 60, Art.INK, 16)
	var d := Save.fam_day()
	if d.done.size() >= 3 and not d.prize:
		Art.text(self, "Pick a sticker to keep!", Vector2(size.x / 2, 170), 44, Art.INK, 16)
		return
	var c := Vector2(size.x / 2, size.y / 2 - 20)
	if won != "":
		Art.halo(self, c, 190)
		Fam.fit(self, Fam.sticker(won), c, Vector2(230, 230) * (1.0 if Art.calm() else 1.0 + sin(t * 3) * 0.03))
		Art.star(self, c + Vector2(250, 0), 34)
		Art.text(self, "+5", c + Vector2(320, 0), 56, Art.INK, 16)
	else: Art.text(self, "See you tomorrow!" if d.prize else "Visit all three games today.", c, 48, Art.INK, 16)
