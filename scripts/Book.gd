extends Control
## One sticker book for all three games, and a page of stickers that need the whole family of games.
const Fam := preload("res://scripts/Fam.gd")
const COLORS := {numbers = "4e7f4b", siren = "c4472d", blocky = "2f5d8a", family = "7a3e5d"}
const PICS := {numbers = "res://art/sticker_star.png", siren = "res://siren/art/fire_truck.png", blocky = "res://blocky/assets/art/block_1.png", family = "res://art/sticker_fam_trio.png"}
const HOW := {fam_trio = "Play all three games in one day", fam_trips = "Finish 5 big journeys", fam_math = "Finish 5 math rescues", fam_mathpro = "Finish 20 math rescues", fam_read = "Finish 5 reading rescues", fam_words = "Learn 50 words", fam_shop = "Buy something for all three games", fam_stars = "Earn 100 stars", fam_book = "Get 5 stickers from every game", fam_crew = "Say hello to 7 friends in Siren City", fam_town = "Put up 6 buildings in town", fam_jobs = "Do 9 days of work in town"}
var main
var tab := "family"
var first := 0
var data := {}
var picked := ""
var pop := 0.0
var t := 0.0

func _ready() -> void:
	data = Fam.book()
	# Open where there is most to see
	for k in data: if data[k].have.size() > data[tab].have.size(): tab = k
	resized.connect(build)
	build()
	Sound.say(["book"])

func grid() -> Dictionary:
	var left := maxf(300, size.x * 0.235)
	var r := Rect2(left + 24, 136, size.x - left - 64, size.y - 136 - 134)
	var big: bool = tab == "family"
	var nx := 5 if big else int(r.size.x / 134)
	var ny := 2 if big else int(r.size.y / 134)
	return {r = r, nx = nx, ny = ny, w = r.size.x / nx, h = r.size.y / ny, many = nx * ny}

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var left := maxf(300, size.x * 0.235)
	var th := (size.y - 150) / 4 - 12
	for i in 4:
		var k: String = Fam.TABS[i][0]
		var b := Btn.make(Rect2(40, 132 + i * (th + 12), left - 40, th), "", "", Color(COLORS[k]), func():
			tab = k
			first = 0
			picked = ""
			build.call_deferred())
		b.picked = tab == k
		b.draw_more = func(q: Btn, c: Vector2):
			Fam.fit(q, Fam.pic(PICS[k]), Vector2(62, c.y), Vector2(86, th - 34))
			var words: PackedStringArray = Fam.TABS[i][1].rsplit(" ", true, 1)   # two lines at most
			var x := 114 + (q.size.x - 128) / 2
			for n in words.size(): Art.text(q, words[n], Vector2(x, c.y - 34 + n * 31 + (16 if words.size() == 1 else 0)), 28, Art.CREAM)
			Art.text(q, "%d of %d" % [data[k].have.size(), data[k].all.size()], Vector2(x, c.y + 33), 25, Art.CREAM)
		add_child(b)
	var g := grid()
	var ids: Array = data[tab].all
	first = clampi(first, 0, maxi(0, (ids.size() - 1) / int(g.many)) * int(g.many))
	for i in mini(g.many, ids.size() - first):
		var id: String = ids[first + i]
		var got: bool = id in data[tab].have
		var b := Btn.make(Rect2(g.r.position + Vector2((i % g.nx) * g.w + 6, (i / g.nx) * g.h + 6), Vector2(g.w - 12, g.h - 12)), "", "", Art.CREAM if got else Color("cbbfa6"), func(): tap(id, got))
		b.draw_more = func(q: Btn, c: Vector2): face(q, c, id, got)
		add_child(b)
	if ids.size() > g.many:
		for s in 2: add_child(Btn.make(Rect2(size.x - 40 - 208 + s * 108, size.y - 116, 100, 92), ["back", "next"][s], "", Color("2f5d8a"), func():
			first = posmod(first / int(g.many) + s * 2 - 1, (ids.size() - 1) / int(g.many) + 1) * int(g.many)
			build.call_deferred()))
	var mine := 0
	for k in data: mine += data[k].have.size()
	add_child(Reader.button(Rect2(g.r.position.x + 422, size.y - 116, 92, 92)))
	if mine:
		var deco := Btn.make(Rect2(g.r.position.x + 6, size.y - 116, 400, 92), "brush", "Make a picture", Color("4e7f4b"), func():
			main.play("numbers", "stickers", {from = "book"}))
		deco.size_px = 34
		add_child(deco)

func face(q: Btn, c: Vector2, id: String, got: bool) -> void:
	# Asked of the sticker itself, because the page can turn just before this is drawn
	var fam: bool = id in HOW
	var s := minf(q.size.x, q.size.y) - (104 if fam else 22)
	var at := c - Vector2(0, 38 if fam else 0)
	var k := 1.0 + (sin(pop * PI) * 0.2 if picked == id and pop > 0 else 0.0)
	Fam.fit(q, Fam.sticker(id), at, Vector2(s, s) * k, Color.WHITE if got else Color(0.16, 0.13, 0.12, 0.34))
	if not fam: return
	# What to do for it, in words, and how far along in a bar
	var words: String = HOW[id]
	var two := split(words)
	var sz := 21
	while sz > 12 and maxf(Art.read.get_string_size(two[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x, Art.read.get_string_size(two[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x) > q.size.x - 20: sz -= 1
	for i in 2: Art.text(q, two[i], Vector2(c.x, q.size.y - 82 + i * (sz + 5)), sz, Art.INK)
	var p := Save.fam_progress(id)
	var bar := Rect2(18, q.size.y - 34, q.size.x - 36, 14)
	q.draw_rect(bar, Color("a99d86"))
	q.draw_rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 if got else float(p[0]) / p[1]), bar.size.y)), Color("4e7f4b"))

func split(s: String) -> Array:
	var best := [s, ""]
	for i in s.length():
		if s[i] == " " and absi(i - s.length() / 2) < absi(best[0].length() - s.length() / 2): best = [s.left(i), s.substr(i + 1)]
	return best

func tap(id: String, got: bool) -> void:
	picked = id
	pop = 1.0
	if id.begins_with("fam_"): Sound.say(["fs_" + id])
	elif not got: Sound.say(["bk_none"])
	elif id.begins_with("k:") and Save.on("voice"):
		Sound.say_file("res://blocky/voice/card_%s.mp3" % id.substr(2))

func _process(d: float) -> void:
	t += d
	if pop > 0:
		pop = maxf(0, pop - d * 2.4)
		for b in get_children(): if b is Btn: b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	var g := grid()
	Art.panel(self, Rect2(g.r.position - Vector2(12, 12), Vector2(g.r.size.x + 24, g.r.size.y + 24)), Color("e8d9b5"))
	Art.cut_title(self, "Sticker Book", Vector2(size.x / 2 + 40, 68), 64, t)
