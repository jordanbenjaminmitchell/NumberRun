extends Control
## The door of a work place in town: six days of work to pick from, and then the day itself.
const TownJob := preload("res://scripts/TownJob.gd")
const NAMES := {bakery = "Bakery", post = "Post Office", fire = "Fire Station", winter = "Snow Day", spring = "Garden Day", summer = "Lemonade Stand", fall = "Pumpkin Patch"}
const WALL := {bakery = "c4472d", post = "2f5d8a", fire = "7a3e5d", winter = "2f5d8a", spring = "b0476a", summer = "e07a2f", fall = "8a5a3a"}
var main
var app
var kind := "bakery"
var task                     # the day that is being played
var t := 0.0
var proud := -1              # the day that was just finished

func _ready() -> void:
	resized.connect(func(): if task == null: build())
	build()
	Sound.say(["tj_hi_" + kind])

func build() -> void:
	for c in get_children(): c.queue_free()
	task = null
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func(): main.open("fair" if kind in Season.ALL else "town")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var now := TownJob.up_next(kind)
	var w := minf(360, (size.x - 260) / 3)
	var h := (size.y - 190) / 2
	for i in 6:
		var day: Dictionary = TownJob.days(kind)[i]
		var r := Rect2(size.x / 2 + 80 + (i % 3 - 1.5) * (w + 14), 150 + (i / 3) * (h + 12), w, h)
		var won := TownJob.stars_for(TownJob.PACK, kind, i)
		var b := Btn.make(r, "", "", Color("4e7f4b") if i == now else Color("f3e2bd"), start.bind(i))
		b.set_meta("read", day.name)
		var ink := Art.CREAM if i == now else Art.INK
		b.draw_more = func(on: Btn, c: Vector2):
			on.draw_colored_polygon(Art.snipped(Vector2(56, 58), 38, 16), Color(WALL[kind]))
			Art.text(on, str(i + 1), Vector2(56, 58), 46, Art.CREAM)
			for s in 3: Art.star(on, Vector2(138 + s * 58, 58), 25 + (5 * absf(sin(t * 5)) if i == proud and not Art.calm() else 0.0), s < won)
			Art.text(on, day.name, Vector2(c.x, c.y + 26), 38 if day.name.length() < 14 else 32, ink)
			Art.text(on, "  ".join(day.std), Vector2(c.x, on.size.y - 34), 19, Color(ink, 0.75))
		add_child(b)

func start(l: int, from := -1) -> void:
	for c in get_children(): c.queue_free()
	task = TownJob.new()
	task.game = self
	task.job = TownJob.make(kind, l, from)
	add_child(task)
	task.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## The task calls these two: its home button, and the end of the day.
func open_levels(_kind: String) -> void:
	Sound.hush()
	proud = -1
	build.call_deferred()

func math_solved() -> void:
	Help.tick("work")
	proud = task.job.level
	build.call_deferred()
	Sound.say(["tj_done"])

func _process(d: float) -> void:
	t += d
	if task == null:
		queue_redraw()
		if proud >= 0: for c in get_children(): if c is Btn: c.queue_redraw()

func _draw() -> void:
	if task: return
	Art.scenery(self, size, 300, Season.WORLD.get(kind, "town"), size.y - 120)
	Art.panel(self, Rect2(size.x / 2 - 250, 26, 500, 92), Color(WALL[kind]))
	Art.text(self, NAMES[kind], Vector2(size.x / 2, 72), 54, Art.CREAM)
	Art.star(self, Vector2(size.x - 190, 70), 28)
	Art.text(self, "%d of 18" % range(6).map(func(i): return TownJob.stars_for(TownJob.PACK, kind, i)).reduce(func(a, b): return a + b, 0), Vector2(size.x - 100, 71), 36, Art.INK, 14)
	var foot := Vector2(104, size.y - 74)
	Art.shadow(self, foot, 170)
	Art.outfit = {hat = TownJob.HAT[kind], face = Save.wearing("face"), back = "", shoes = Save.wearing("shoes"), trail = ""}
	Art.runner(self, "num", Save.face(Save.who), foot, 180, t * 2, false, proud >= 0)
	Art.outfit = {}
