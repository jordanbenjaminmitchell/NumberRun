extends Control
## The story, on three cards. One tap for each.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
var g
var n := 0
var t := 0.0
func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(build)
	build()
	g.say(["u_story1"])
func back() -> bool: return false
func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Key.make(Rect2(size.x - 280, size.y - 126, 250, 106), "next", "Next" if n < 2 else "Start!", P.GREEN, func():
		g.sounds.play("tap")
		n += 1
		if n > 2:
			g.set_up.tale = true
			g.Keep.keep_settings(g.set_up)
			g.go("night")
			return
		g.say(["u_story%d" % (n + 1)])
		build()))
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var bg := P.pic("shop" if n == 0 else "night")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2(0, 0, bg.get_width() * z, bg.get_height() * z), false)
	var c := Vector2(size.x / 2, size.y * 0.36)
	match mini(n, 2):
		0:
			P.fit(self, "cauldron", c + Vector2(150, 90), Vector2(330, 280))
			P.fit(self, "brew", c + Vector2(150, 90), Vector2(330, 280), P.TEAL.lightened(0.3))
			P.fit(self, "g_book", c + Vector2(400, 60), Vector2(170, 170))
			P.hero(self, g.hero(), c + Vector2(-190, 220), 250, t * 2.2)
		1:
			var y := size.y * 0.68
			draw_rect(Rect2(0, y, size.x, size.y), Color("4f6b54"))
			P.fit(self, "tower", Vector2(size.x * 0.17, y - 200), Vector2(260, 440))
			for i in 7: P.fit(self, ["f_runner", "f_minion", "f_shield", "f_minion", "f_bomber", "f_spitter", "f_construct"][i], Vector2(size.x * (0.36 + i * 0.09), y - 38 - absf(sin(t * 5 + i * 1.3)) * (0 if P.calm else 16)), Vector2(130, 130))
			P.fit(self, "i_Sun", Vector2(size.x * 0.84, 130), Vector2(170, 170))
		2:
			for i in 32:
				var a := TAU * i / 32 + (0.0 if P.calm else t * 0.05)
				P.fit(self, "i_" + g.sim.Campaign.canonical()[i], c + Vector2.from_angle(a) * Vector2(420, 205), Vector2(66, 66), Color(1, 1, 1, 0.9))
			P.fit(self, "g_stone", c, Vector2(250, 250))
	P.panel(self, Rect2(60, size.y - 196, size.x - 370, 172), P.CREAM)
	P.para(self, g.ui("story%d" % (mini(n, 2) + 1)), Rect2(90, size.y - 176, size.x - 430, 134), 34, P.INK)
