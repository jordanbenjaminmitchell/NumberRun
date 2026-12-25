extends "res://siren/scripts/Job.gd"
## My Words: all 250 of them. Tap any word to hear it. The ones that were read well turn green.
const ReadJob = preload("res://siren/scripts/ReadJob.gd")
const TABS := ["Pictures", "Step 1", "Step 2", "Step 3", "Step 4", "Step 5"]
static var tab := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	build()
	Sound.say(["rr_words"])

func list() -> Array:
	return ReadJob.data().nouns.keys() if tab == 0 else ReadJob.data().steps[tab - 1]

func build() -> void:
	for c in get_children(): c.queue_free()
	btns.clear()
	var cx := mid()
	add("home", Rect2(cx - 614, 20, 88, 88), "home", "", Color("2a7f7a"), func(): game.open_jobs())
	for i in TABS.size():
		var b := add("tab%d" % i, Rect2(cx - 500 + i * 186, 116, 176, 66), "", TABS[i], Color(["7a3e5d", "4e7f4b", "2a7f7a", "2f5d8a", "4a4e8a", "8a5a3a"][i]), func():
			tab = i
			build.call_deferred(), 32)
		b.picked = tab == i
	var all := list()
	var across := 6 if tab == 0 else 8
	var down := int(ceil(all.size() / float(across)))
	var w := 1220.0 / across
	var h := minf(100, 506.0 / down)
	for i in all.size():
		var x: String = all[i]
		var known := ReadJob.knows(x)
		var b := add("word%d" % i, Rect2(cx - 610 + (i % across) * w + 5, 200 + (i / across) * h, w - 10, h - 8), "", "", Color("cfe0b4") if known else Color("fbf3e0"), func(): Sound.say(["wd_" + ReadJob.key(x)]))
		b.set_meta("read", x)
		b.draw_more = func(q: Btn, c: Vector2):
			var side := 0.0
			if tab == 0:
				side = 64
				Fam.fit(q, ReadJob.picture(x), Vector2(46, c.y), Vector2(62, h - 24))
			if known: Art.star(q, Vector2(q.size.x - 18, 20), 11)
			var px := 40
			while px > 20 and Art.font.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > q.size.x - 22 - side * 1.15: px -= 1
			Art.text(q, x, Vector2(c.x + side / 2, c.y), px, INK)

func _process(d: float) -> void:
	t += d

func _draw() -> void:
	var cx := mid()
	Art.panel(self, Rect2(cx - 514, 18, 1028, 88), Color("fbf3e0"))
	ReadJob.badge(self, Vector2(cx - 440, 64), 0.8)
	Art.text(self, "My Words", Vector2(cx - 210, 62), 50, INK)
	var n := ReadJob.learned()
	Art.star(self, Vector2(cx + 180, 60), 24, n > 0)
	Art.text(self, "%d of 250" % n, Vector2(cx + 330, 62), 44, INK)
