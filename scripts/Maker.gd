extends Control
## Build your own: make a run or a puzzle, then dare someone to beat it.
## Only targets that can really be reached are offered, so every level can be won.
const KINDS := [["run", "Run", "plus"], ["balance", "Balance", "pan"], ["stack", "Stack", "box"], ["launch", "Cannon", "barrel"]]
const WORLDS := ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]
const MOST := 6
const SLOTS := 12
var main
var edit := -1            # which saved level is open, or -1 for the shelf
var it := {}
var page := "shelf"
var held := -1.0
var bin: Btn

func _ready() -> void:
	resized.connect(build)
	if edit >= 0 and edit < Save.made().size():
		it = Save.made()[edit]
		page = "edit"
	else: Sound.say(["build"])
	build()

func leave() -> void:
	if page == "edit": shelf()
	else: main.open("menu")

func shelf() -> void:
	page = "shelf"
	edit = -1
	build.call_deferred()

static func fresh() -> Dictionary:
	return {kind = "run", world = "meadow", start = 1, pieces = [2, 3, 4], target = 6, boss = false}

## Every total this level can end on.
static func reach(m: Dictionary) -> Array:
	var out: Array = []
	var from: int = m.start if m.kind == "run" else 0
	for mask in range(1, 1 << m.pieces.size()):
		var v := 0
		if m.kind == "run": v = Levels.walk(from, m.pieces, mask, 0, 20)
		else: v = Puzzles.sum_of(m.pieces, mask)
		if v < 1 or v > 20 or m.kind == "run" and v == from or out.has(v): continue
		out.append(v)
	out.sort()
	return out

## Keep the level sensible after any change.
static func tidy(m: Dictionary) -> void:
	if m.kind == "stack": m.pieces = m.pieces.filter(func(v): return v > 0)
	var r := reach(m)
	if r.is_empty():
		m.target = 0
		return
	if not r.has(m.target):
		var best: int = r[0]
		for v in r: if absi(v - m.target) < absi(best - m.target): best = v
		m.target = best

static func ready_to_play(m: Dictionary) -> bool:
	return m.pieces.size() >= 2 and m.target > 0

func store() -> void:
	tidy(it)
	var list := Save.made()
	list[edit] = it
	Save.keep_made(list)
	build.call_deferred()

func build() -> void:
	for c in get_children(): c.queue_free()
	held = -1
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home" if page == "shelf" else "back", "", Color("2a7f7a"), leave))
	if page == "shelf": build_shelf()
	else: build_edit()
	queue_redraw()

func build_shelf() -> void:
	var list := Save.made()
	var w := 270.0
	var h := minf(166, (size.y - 170) / 3 - 14)
	for i in mini(SLOTS, list.size() + 1):
		var r := Rect2(size.x / 2 - 2 * (w + 16) + 8 + (i % 4) * (w + 16), 146 + (i / 4) * (h + 16), w, h)
		if i == list.size():
			add_child(Btn.make(r, "plus", "New", Color("4e7f4b"), func():
				var all := Save.made()
				all.append(fresh())
				Save.keep_made(all)
				open_level(all.size() - 1)))
			continue
		var m: Dictionary = list[i]
		var b := Btn.make(r, "", "", Art.CREAM, open_level.bind(i))
		b.draw_more = func(q: Btn, c: Vector2):
			var view := Rect2(12, c.y - (h - 7) / 2 + 12, w - 24, h - 34)
			q.draw_texture_rect_region(Art.pic(m.world + "_sky"), view, Rect2(700, 60, 800, 800 * view.size.y / view.size.x))
			if m.boss: q.draw_texture_rect(Art.pic("monster_" + m.world), Rect2(view.end - Vector2(108, 108), Vector2(104, 104)), false)
			picture(q, m.kind, view.position + Vector2(52, view.size.y / 2), 62)
			Art.text(q, "Get to %d" % m.target if ready_to_play(m) else "Not done", view.position + Vector2(view.size.x * (0.5 if m.boss else 0.62), view.size.y - 26), 26, Art.INK, 16)
		add_child(b)

func open_level(i: int) -> void:
	edit = i
	it = Save.made()[i]
	page = "edit"
	build.call_deferred()

static func picture(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	for k in KINDS:
		if k[0] == kind:
			var tx := Art.pic(k[2])
			var h := s * minf(1.0, float(tx.get_height()) / tx.get_width() * 1.0)
			var w := h * tx.get_width() / tx.get_height()
			ci.draw_texture_rect(tx, Rect2(c - Vector2(w, h) / 2, Vector2(w, h)), false)
			if kind == "run": Art.text(ci, "+3", c, int(s * 0.42), Art.CREAM)

func build_edit() -> void:
	# What kind of level
	var kw := 180.0
	var x0 := size.x / 2 - 2 * (kw + 12) + 6
	for i in 4:
		var k: Array = KINDS[i]
		var b := Btn.make(Rect2(x0 + i * (kw + 12), 24, kw, 88), "", "", Color("2f5d8a") if it.kind == k[0] else Color("8d867b"), func():
			it.kind = k[0]
			store())
		b.picked = it.kind == k[0]
		b.draw_more = func(q: Btn, c: Vector2):
			picture(q, k[0], c - Vector2(kw * 0.31, 0), 56)
			Art.text(q, k[1], c + Vector2(24, 0), 28, Art.CREAM)
		add_child(b)
	bin = Btn.make(Rect2(size.x - 136, 24, 88, 88), "trash", "", Color("c4472d"), func(): pass)
	bin.button_down.connect(func(): held = 0)
	bin.button_up.connect(func(): held = -1)
	bin.draw_more = func(q: Btn, _c: Vector2): if held > 0: q.draw_rect(Rect2(10, 72, 68 * minf(1, held / 1.2), 7), Color("e9b23b"))
	add_child(bin)
	# Which world, and whether a monster guards it
	var ww := minf(132, (size.x - 110) / 8 - 10)
	var wx := size.x / 2 - 4 * (ww + 10) + 5
	for i in 7:
		var w: String = WORLDS[i]
		var b := Btn.make(Rect2(wx + i * (ww + 10), 134, ww, 92), "", "", Art.CREAM, func():
			it.world = w
			store())
		b.picked = it.world == w
		b.draw_more = func(q: Btn, c: Vector2):
			var view := Rect2(9, 9, ww - 18, 66)
			q.draw_texture_rect_region(Art.pic(w + "_sky"), view, Rect2(500, 100, 900, 900 * 66 / (ww - 18)))
			q.draw_texture_rect_region(Art.pic(w + "_near"), Rect2(view.position + Vector2(0, 26), Vector2(view.size.x, 40)), Rect2(200, 330, 130 * view.size.x / 40, 130))
		add_child(b)
	var mb := Btn.make(Rect2(wx + 7 * (ww + 10), 134, ww, 92), "", "", Color("7a3e5d") if it.boss else Color("8d867b"), func():
		it.boss = not it.boss
		store())
	mb.picked = it.boss
	mb.draw_more = func(q: Btn, c: Vector2): q.draw_texture_rect(Art.pic("monster_" + it.world), Rect2(c - Vector2(40, 40), Vector2(80, 80)), false, Color.WHITE if it.boss else Color(1, 1, 1, 0.5))
	add_child(mb)
	# The pieces, in order
	var y := track_y()
	if it.kind == "run":
		for s in 2: add_child(Btn.make(Rect2(62 + s * 62, y + 84, 56, 56), ["minus", "plus"][s], "", Color("d9692a") if s == 0 else Color("2f5d8a"), func():
			it.start = clampi(it.start + s * 2 - 1, 0, 20)
			store()))
	var gap := minf(120, (size.x - 480) / MOST)
	for i in it.pieces.size():
		var v: int = it.pieces[i]
		var b := Btn.make(Rect2(size.x / 2 - MOST * gap / 2 + i * gap + 6, y + 24, gap - 12, 100), "", sign_of(v), Color("2f5d8a") if v > 0 else Color("d9692a"), func():
			it.pieces.remove_at(i)
			store())
		b.size_px = 44
		add_child(b)
	var r := reach(it)
	if r.size() > 1:
		for s in 2: add_child(Btn.make(Rect2(size.x - 200 + s * 66, y + 84, 60, 56), ["back", "next"][s], "", Color("4e7f4b"), func():
			it.target = r[posmod(r.find(it.target) + s * 2 - 1, r.size())]
			store()))
	# Numbers to add
	var full: bool = it.pieces.size() >= MOST
	var pw := minf(100, (size.x - 90) / 10 - 8)
	for s in (1 if it.kind == "stack" else 2):
		for i in 10:
			var v: int = (i + 1) * (1 if s == 0 else -1)
			if it.kind != "run" and v < -5: continue
			var b := Btn.make(Rect2(size.x / 2 - 5 * (pw + 8) + 4 + i * (pw + 8), palette_y() + s * 80, pw, 72), "", sign_of(v), Color("2f5d8a") if v > 0 else Color("d9692a"), func():
				if it.pieces.size() < MOST:
					it.pieces.append(v)
					store())
			b.size_px = 36
			b.modulate.a = 0.4 if full else 1.0
			add_child(b)
	var go := Btn.make(Rect2(size.x / 2 - 150, size.y - 112, 300, 92), "next", "Play", Color("4e7f4b") if ready_to_play(it) else Color("8d867b"), play)
	go.size_px = 46
	add_child(go)

func track_y() -> float:
	return 246.0

func palette_y() -> float:
	return minf(size.y - 278, 470)

func sign_of(v: int) -> String:
	return ("+" if v > 0 else "\u2212") + str(absi(v)) if it.kind == "run" or v < 0 else str(v)

func play() -> void:
	if not ready_to_play(it):
		Sound.say(["needmore"])
		return
	main.open("run" if it.kind == "run" else "puzzle", {custom = it.duplicate(true), custom_i = edit, salt = randi() % 1000})

func _process(d: float) -> void:
	if held >= 0:
		held += d
		bin.queue_redraw()
		if held > 1.2:
			var list := Save.made()
			list.remove_at(edit)
			Save.keep_made(list)
			Sound.play("bump")
			held = -1
			shelf()

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	if page == "shelf":
		Art.text(self, "Build your own", Vector2(size.x / 2, 70), 60, Art.INK, 16)
		return
	var y := track_y()
	Art.panel(self, Rect2(48, y, size.x - 96, 150), Color(it_ground()))
	if it.kind == "run":
		Art.panel(self, Rect2(62, y + 12, 118, 68), Art.CREAM)
		Art.text(self, str(it.start), Vector2(121, y + 46), 50, Color("7a3e5d"))
	else: picture(self, it.kind, Vector2(121, y + 74), 96)
	var gap := minf(120, (size.x - 480) / MOST)
	for i in range(it.pieces.size(), MOST): Art.panel(self, Rect2(size.x / 2 - MOST * gap / 2 + i * gap + 6, y + 24, gap - 12, 100), Color(1, 1, 1, 0.3))
	Art.panel(self, Rect2(size.x - 200, y + 12, 126, 68), Color("cfe0b4") if ready_to_play(it) else Art.CREAM)
	Art.text(self, str(it.target) if it.target else "?", Vector2(size.x - 137, y + 46), 50, Color("c4472d"))
	Art.text(self, "Tap numbers to add them. Tap one up here to take it out." if it.pieces.size() < MOST else "That's full! Tap one up here to take it out.", Vector2(size.x / 2, (y + 150 + palette_y()) / 2 + 4), 23, Art.INK)

func it_ground() -> String:
	return {meadow = "8a5a3a", ocean = "d9b678", candy = "6b3e2e", space = "a59d8c", town = "5a4d4a", snow = "9db9bd", farm = "7c4f31"}[it.world]
