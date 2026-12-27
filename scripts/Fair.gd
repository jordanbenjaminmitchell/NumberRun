extends Control
## The fair at the edge of town: work, a story and parties for the time of year, and a way to visit the other seasons.
const Act := preload("res://scripts/Act.gd")
const TownJob := preload("res://scripts/TownJob.gd")
var main
var app
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	Sound.tune("farm")
	build()
	Sound.say(["sf_" + Season.now()])

func card(i: int, n: int) -> Rect2:
	var w := minf(300, (size.x - 70) / maxi(4, n) - 14)
	return Rect2(size.x / 2 + (i - n / 2.0) * (w + 14) + 7, 144, w, size.y - 330)

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func(): main.open("town")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var s := Season.now()
	var fun := Season.parties(s)
	var story: Dictionary = load("res://scripts/Books.gd").list()[Season.BOOK[s]]
	var list := [["Work", Season.WORK[s], Season.JOB[s], work], ["Story", story.name, "e_book", read]]
	for p in fun: list.append(["Party", Season.PARTIES[p][1], Season.PARTIES[p][6][0], party.bind(p)])
	for i in list.size():
		var q: Array = list[i]
		var r := card(i, list.size())
		var b := Btn.make(r, "", "", Color(["2f5d8a", "4e7f4b", "c4472d", "7a3e5d", "b0476a"][i]), q[3])
		b.set_meta("read", q[1])
		b.draw_more = func(on: Btn, c: Vector2):
			var box := Rect2(16, 18, on.size.x - 32, on.size.y - 156)
			Art.panel(on, box, Art.CREAM)
			Act.pin(on, q[2], box.get_center() + Vector2(0, 0.0 if Art.calm() else sin(t * 2 + i) * 5), minf(box.size.x, box.size.y) * 0.86)
			Art.text(on, q[0], Vector2(c.x, box.end.y + 32), 27, Color(Art.CREAM, 0.8))
			var two: Array = Act.halve(q[1]) if q[1].length() > 12 else [q[1]]
			for k in two.size(): Art.text(on, two[k], Vector2(c.x, box.end.y + (84 if two.size() == 1 else 68 + k * 36)), fit(two[k], on.size.x - 30, 36), Art.CREAM)
		add_child(b)
	# Any other time of year is one tap away
	var w := minf(210, (size.x - 60) / 4 - 12)
	for i in 4:
		var id: String = Season.ALL[i]
		var b := Btn.make(Rect2(size.x / 2 + (i - 2) * (w + 12) + 6, size.y - 126, w, 104), "", "", Color(Season.COLOR[id]) if id == s else Color("8d867b"), visit.bind(id))
		b.picked = id == s
		b.set_meta("read", Season.NAMES[id])
		b.draw_more = func(on: Btn, c: Vector2):
			Act.pin(on, Season.PIC[id], Vector2(48, c.y), 62)
			Art.text(on, Season.NAMES[id], Vector2(c.x + 34, c.y - (12 if id == Season.real() else 0)), fit(Season.NAMES[id], on.size.x - 100, 36), Art.CREAM)
			if id == Season.real(): Art.text(on, "Now", Vector2(c.x + 34, c.y + 24), 22, Color(Art.CREAM, 0.85))
		add_child(b)
	queue_redraw()

func visit(id: String) -> void:
	Season.picked = "" if id == Season.real() else id
	Season.party = ""
	Sound.say(["sf_" + id])
	build.call_deferred()

func work() -> void: main.work(Season.now())

func read() -> void:
	load("res://scripts/Books.gd").wanted = Season.BOOK[Season.now()]
	main.from_town("books")

func party(p: String) -> void:
	Season.party = p
	main.open("town")

static func fit(s: String, w: float, sz: int) -> int:
	while sz > 14 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func _process(d: float) -> void:
	t += d
	queue_redraw()
	if not Art.calm(): for c in get_children(): if c is Btn and c.position.y == 144: c.queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 500, Season.world(), size.y - 96)
	var name: String = Season.NAMES[Season.now()] + " Fair"
	Art.panel(self, Rect2(size.x / 2 - 230, 26, 460, 92), Color(Season.COLOR[Season.now()]))
	Art.text(self, name, Vector2(size.x / 2, 72), 56, Art.CREAM)
	Art.star(self, Vector2(size.x - 190, 70), 28)
	Art.text(self, "%d of 18" % range(6).map(func(i): return TownJob.stars_for(TownJob.PACK, Season.now(), i)).reduce(func(a, b): return a + b, 0), Vector2(size.x - 100, 71), 36, Art.INK, 14)
