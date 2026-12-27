extends Control
## The Mixed-Up Alphabet: a big open book with every letter in it, but Jack ran through and some of them are in the wrong place.
## Two taps or a drag trade two letters. There is no clock and no wrong move. Liam had the idea.
const ReadAct := preload("res://scripts/k2/ReadAct.gd")
const Act := preload("res://scripts/Act.gd")
const ABC := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Every page: how many letters are out of place, whether only next door letters traded, and little letters or big ones.
const PAGES := [[2, true, false], [4, true, false], [3, false, false], [4, false, true], [6, false, false], [8, false, true], [12, false, false], [26, false, true]]
var shut := Callable()
var level := 1
var row: Array = []          # what stands in each place, 0 for A
var start: Array = []
var state := "play"          # play, sing, won
var t := 0.0
var held := -1               # a letter that was tapped or is being dragged
var drag := Vector2.INF
var down := Vector2.ZERO
var went := {}               # place: where its letter comes flying from, and how far along
var glad := {}               # places that just became right
var lit := -1
var until := 26
var hints := 0
var moves := 0
var bits: Array = []

func _ready() -> void:
	level = clampi(Save.cfg.get_value("books", "alpha", 1), 1, PAGES.size())
	resized.connect(build)
	mix_up()

func mix_up(seed_ := -1) -> void:
	var r := RandomNumberGenerator.new()
	if seed_ >= 0: r.seed = seed_
	else: r.randomize()
	var p: Array = PAGES[level - 1]
	row = range(26)
	if p[1]:
		var free := range(25)
		for k in p[0] / 2:
			var i: int = free[r.randi() % free.size()]
			free = free.filter(func(x): return absi(x - i) > 2)
			swap(i, i + 1)
	else:
		var some: Array = Kit.mix(r, range(26)).slice(0, p[0])
		# Everybody moves one place around the ring, so nobody stays at home
		var first: int = row[some[0]]
		for k in some.size() - 1: row[some[k]] = row[some[k + 1]]
		row[some[-1]] = first
	start = row.duplicate()
	state = "play"
	held = -1
	drag = Vector2.INF
	went = {}
	glad = {}
	hints = 0
	moves = 0
	build()
	Sound.say(["al_idea", "al_hi", "al_how"] if level == 1 else ["al_all"] if level == PAGES.size() else ["al_more"])

func swap(a: int, b: int) -> void:
	var x: int = row[a]
	row[a] = row[b]
	row[b] = x
func wrong() -> Array: return range(26).filter(func(i): return row[i] != i)
func small() -> bool: return PAGES[level - 1][2]
func letter(i: int) -> String: return ABC[i].to_lower() if small() else ABC[i]

# ---------------------------------------------------------------- where things are
func book() -> Rect2: return Rect2(36, 122, size.x - 72, size.y - 122 - 136)
## Thirteen letters on each page: five, five and three.
func place(i: int) -> Rect2:
	var b := book()
	var page := i / 13
	var k := i % 13
	var w := (b.size.x / 2 - 74) / 5
	var h := (b.size.y - 44) / 3
	var s := minf(w, h) - 8
	var c := Vector2(b.position.x + 34 + page * (b.size.x / 2 + 6) + (k % 5 + 0.5) * w, b.position.y + 22 + (k / 5 + 0.5) * h)
	return Rect2(c - Vector2(s, s) / 2, Vector2(s, s))
func at(p: Vector2) -> int:
	for i in 26: if place(i).grow(4).has_point(p): return i
	return -1

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 20, 88, 88), "back", "", Color("2a7f7a"), func(): shut.call()))
	add_child(Btn.make(Rect2(152, 20, 88, 88), "voice", "", Color("7a3e5d"), func(): if state == "play": Sound.say(["al_more", "al_how"])))
	for k in 2:
		var to := level + k * 2 - 1
		if to < 1 or to > PAGES.size(): continue
		var b := Btn.make(Rect2(size.x - 236 + k * 100, 20, 88, 88), ["minus", "plus"][k], "", Color(["8a5a3a", "4e7f4b"][k]), func():
			level = to
			mix_up())
		b.set_meta("read", ["Easier", "Harder"][k])
		add_child(b)
	if state == "won":
		var b := Btn.make(Rect2(size.x / 2 - 200, size.y - 124, 400, 108), "next" if level < PAGES.size() else "again", "Next page" if level < PAGES.size() else "Again", Color("4e7f4b"), func():
			level = mini(PAGES.size(), level + 1)
			mix_up())
		b.size_px = 44
		add_child(b)
	else:
		var b := Btn.make(Rect2(size.x / 2 - 160, size.y - 118, 320, 96), "hint", "Help me", Color("7a3e5d"), sing)
		b.size_px = 40
		add_child(b)
	queue_redraw()

# ---------------------------------------------------------------- playing
func trade(a: int, b: int, from := Vector2.INF) -> void:
	held = -1
	drag = Vector2.INF
	if a == b or state == "won": return
	hush()
	swap(a, b)
	moves += 1
	went[b] = {from = from if from != Vector2.INF else place(a).get_center(), t = 0.0}
	went[a] = {from = place(b).get_center(), t = 0.0}
	Sound.play("whoosh", 1.2)
	var home: Array = [b, a].filter(func(i): return row[i] == i)
	for i in home:
		glad[i] = 1.0
		burst(place(i).get_center(), 8)
	if wrong().is_empty(): return win()
	if home.size():
		Sound.play("sparkle")
		Sound.say(["lt_" + ABC[home[0]].to_lower()])

func win() -> void:
	state = "won"
	var got := 3 if hints == 0 else 2
	Save.note_std(["RF.K.1d"], hints == 0)
	Save.earn(2 + level)
	Save.cfg.set_value("books", "alpha", maxi(Save.cfg.get_value("books", "alpha", 1), mini(PAGES.size(), level + 1)))
	Save.cfg.set_value("books", "alpha_stars", maxi(Save.cfg.get_value("books", "alpha_stars", 0), got if level >= 6 else 2 if level >= 3 else 1))
	Save.write()
	Save.path_break("book")
	Sound.play("win")
	# The whole alphabet, one letter after another
	Sound.say(["al_done"] + range(26).map(func(i): return "lt_" + ABC[i].to_lower()))
	until = 26
	for k in 5: burst(Vector2(size.x * (k + 0.5) / 5, 200), 18)
	build()

## Help: the letters are said in order, up to the first place that is not right.
func sing() -> void:
	if state != "play" or wrong().is_empty(): return
	hints += 1
	held = -1
	state = "sing"
	until = wrong()[0]
	var from := maxi(0, until - 4)
	Sound.say(range(from, until).map(func(i): return "lt_" + ABC[i].to_lower()) + ["al_next"])

func hush() -> void:
	if state == "sing":
		state = "play"
		lit = -1

func _gui_input(e: InputEvent) -> void:
	if state == "won": return
	if e is InputEventMouseMotion and held >= 0 and down != Vector2.INF and (drag != Vector2.INF or e.position.distance_to(down) > 16): drag = e.position
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	if e.pressed:
		var i := at(e.position)
		down = e.position
		if i < 0:
			held = -1
			return
		hush()
		if held >= 0 and held != i: return trade(held, i)
		if held == i:
			held = -1
			return
		held = i
		Sound.play("tap")
		Sound.say(["lt_" + ABC[row[i]].to_lower()])
	else:
		if held >= 0 and drag != Vector2.INF:
			var to := at(drag)
			if to >= 0: trade(held, to, drag)
			else: held = -1
		drag = Vector2.INF
		down = Vector2.INF

func burst(p: Vector2, n: int) -> void:
	if Art.calm(): return
	for k in n: bits.append({p = p, v = Vector2.from_angle(randf() * TAU) * randf_range(90, 300) - Vector2(0, 200), c = Color(Art.SCRAPS[k % Art.SCRAPS.size()]), r = randf_range(4, 9)})

func _process(d: float) -> void:
	t += d
	for i in went.keys():
		went[i].t += d * 4.5
		if went[i].t >= 1: went.erase(i)
	for i in glad.keys():
		glad[i] -= d * 0.7
		if glad[i] <= 0: glad.erase(i)
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.p.y < size.y + 40)
	lit = -1
	if state in ["sing", "won"]:
		if Sound.now.begins_with("lt_") and Sound.voice.playing: lit = ABC.find(Sound.now.substr(3).to_upper())
		if state == "sing" and Sound.quiet() and not Sound.voice.playing: state = "play"
	queue_redraw()

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	Art.scenery(self, size, 900, "town", size.y - 60)
	var say := "The Mixed-Up Alphabet" if state != "won" else "A to Z!"
	Art.text(self, say, Vector2(size.x / 2, 48), fit(say, size.x - 520, 50), Art.INK, 18)
	Art.text(self, "Page %d of %d" % [level, PAGES.size()] + (", an idea by Liam" if level == 1 else ""), Vector2(size.x / 2, 94), 26, Art.INK, 12)
	# An open book: a cover, two stacks of pages, and a fold in the middle
	var b := book()
	Art.panel(self, b.grow(12), Color("8f3a2a"))
	for k in 3: Art.panel(self, Rect2(b.position + Vector2(k * 3, 6 - k * 3), b.size - Vector2(k * 6, 0)), Color(["d8cbb0", "e7dcc2", "fbf3e0"][k]))
	var mid := b.get_center().x
	for k in 14: draw_rect(Rect2(mid - 28 + k * 2, b.position.y + 4, 2, b.size.y - 8), Color(0.35, 0.22, 0.14, 0.018 * k))
	for k in 14: draw_rect(Rect2(mid + 28 - k * 2, b.position.y + 4, 2, b.size.y - 8), Color(0.35, 0.22, 0.14, 0.012 * k))
	draw_line(Vector2(mid, b.position.y + 4), Vector2(mid, b.end.y - 4), Color(0.35, 0.22, 0.14, 0.4), 2)
	# Jack sits at the end of both pages, a little sorry
	for page in 2:
		if page == 1 and state != "won" and level < 3: continue
		var spot := (place(page * 13 + 12).get_center() + Vector2((place(1).get_center().x - place(0).get_center().x) * 1.5, 0))
		if page == 0: Act.pin(self, "e_jack", spot - Vector2(0, 0.0 if Art.calm() else absf(sin(t * (6 if state == "won" else 2))) * (18 if state == "won" else 4)), place(0).size.x * 1.15)
		else: for k in 3: Art.star(self, spot + Vector2((k - 1) * 46, 0), 20, state == "won" and k < (3 if hints == 0 else 2))
	for i in 26: if i != held or drag == Vector2.INF: tile(i, spot_of(i))
	if held >= 0 and drag != Vector2.INF: tile(held, drag)
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

func spot_of(i: int) -> Vector2:
	var p := place(i).get_center()
	if went.has(i):
		var u := ease(minf(1, went[i].t), -1.8)
		p = went[i].from.lerp(p, u) - Vector2(0, sin(u * PI) * 40)
	if state == "won" and not Art.calm(): p.y -= maxf(0, sin(t * 5 - i * 0.45)) * 9
	if state == "sing" and i == until and not Art.calm(): p.x += sin(t * 16) * 4
	return p

func tile(i: int, c: Vector2) -> void:
	var s := place(i).size
	var up: float = 1.0 if i == held else 0.0
	c.y -= up * 6
	var back := Color("fffaf0")
	if i == held: back = Color("f3c64f")
	elif i == lit: back = Color("f3c64f")
	elif glad.has(i): back = Color("fffaf0").lerp(Color("a9cf9b"), minf(1, glad[i] * 1.6))
	elif state == "sing" and i == until: back = Color("f3c9a8")
	Art.panel(self, Rect2(c - s / 2, s), back)
	ReadAct.ink(self, letter(row[i]), c - Vector2(0, s.y * 0.02), int(s.y * 0.7), Color(["c4472d", "2f5d8a", "4e7f4b", "7a3e5d", "b55a1c"][i % 5]))      # the color goes with the place, so it does not tell which letter is wrong

func fit(s: String, w: float, sz: int) -> int:
	while sz > 14 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz
