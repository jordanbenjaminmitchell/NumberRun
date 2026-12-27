extends Control
## My Path: five stops picked for this player, one after another, and a present at the end of every trip.
const Fam := preload("res://scripts/Fam.gd")
const Act := preload("res://scripts/Act.gd")
const LOOK := preload("res://scripts/Daily.gd").LOOK
const WORLDS := ["meadow", "farm", "ocean", "town", "candy", "snow", "space"]
const KIND_WORDS := {new = "New", again = "Practice", big = "Big one", book = "Story", read = "Rescue"}
static var stood := {}       # where each player was standing the last time, so they can walk on from there
var main
var t := 0.0
var state := "walk"          # start, walk, chest, won
var stop := {}
var spots: Array = []
var going := 0.0             # how far along the walk is, in stops
var won := ""
var hop := 0.0
var bits: Array = []

func _ready() -> void:
	resized.connect(build)
	arrive()

## Looks up where this player is, and says what comes next.
func arrive() -> void:
	won = ""
	if not Way.guess(Save.cfg):
		state = "start"
		build()
		Sound.say(["path_start"])
		return
	var before: Dictionary = Way.get_(Save.cfg, "now", {})
	if before.has("won"): Save.path_stop(before.won)
	stop = Way.now(Save.cfg, main.app != null)
	Save.write()
	var at := Way.at(Save.cfg)
	going = minf(at, stood.get(Save.who, at))
	stood[Save.who] = at
	state = "chest" if Way.treat(Save.cfg) else "walk"
	Sound.tune(world())
	build()
	if state == "chest": Sound.say(["path_chest"])
	else: Sound.say((["path_hi"] if at == 0 else []) + lines())

func world() -> String: return WORLDS[Way.leg(Save.cfg) % WORLDS.size()]

func lines() -> Array:
	if stop.kind == "break": return ["path_" + stop.what]
	if stop.has("focus"): return ["path_garden"]
	var name := "ui_" + Reader.slug(place()[1])
	return ["path_" + stop.kind] + ([name] if Reader.have(name) else [])

func place() -> Array: return ["", "My Garden", load("res://scripts/Grown.gd").plain(stop.focus)] if stop.has("focus") else Levels.PLACES[stop.mode][(stop.level - 1) / 6]

func title() -> String:
	var n := str(Save.people.get_value(str(Save.who), "name", "")).strip_edges()
	if n == "": return "My Path"
	return n + ("' Path" if n.to_lower().ends_with("s") else "'s Path")

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

# ---------------------------------------------------------------- buttons
func build() -> void:
	for c in get_children(): c.queue_free()
	spots.clear()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	if main.app: add_child(Reader.button(Rect2(152, 24, 88, 88)))
	faces()
	if state == "start":
		build_start()
		return
	var wide := minf(size.x - 230, 1240)
	for i in 6: spots.append(Vector2(size.x / 2 - wide / 2 + wide * i / 5.0, size.y * 0.52 + sin(i * 2.1 + Way.leg(Save.cfg)) * size.y * 0.04))
	if state == "won":
		var b := Btn.make(Rect2(size.x / 2 - 170, size.y - 128, 340, 108), "next", "Go on", Color("4e7f4b"), func():
			stood[Save.who] = 0
			arrive())
		b.size_px = 48
		add_child(b)
		return
	for i in 5: add_child(card(i))
	if state == "chest":
		var g := Btn.make(Rect2(size.x / 2 - 190, size.y - 128, 380, 108), "star", "Open it!", Color("7a3e5d"), open_chest)
		g.size_px = 48
		add_child(g)
		var gift := Btn.make(Rect2(spots[5] - Vector2(84, 96), Vector2(168, 180)), "", "", Color("e9b23b"), open_chest)
		gift.set_meta("read", "Open it!")
		gift.picked = true
		gift.draw_more = func(q: Btn, c: Vector2): Act.pin(q, "e_gift", c, 130, 0.0 if Art.calm() else sin(t * 9) * 0.08)
		add_child(gift)
		return
	var go_at := Rect2(size.x / 2 + 220, size.y - 128, 250, 108)
	var g := Btn.make(go_at, "next", "Go!", Color("4e7f4b"), go)
	g.size_px = 50
	add_child(g)
	var other := Btn.make(Rect2(size.x / 2 - 470, size.y - 128, 128, 108), "again", "", Color("8a5a3a"), change)
	other.set_meta("read", "Something else")
	add_child(other)
	var dry := Know.waiting(Save.cfg).size()
	var patch := Btn.make(Rect2(size.x / 2 - 616, size.y - 128, 134, 108), "", "", Color("4e7f4b"), func(): main.open("patch"))
	patch.set_meta("read", "My Garden")
	patch.draw_more = func(q: Btn, c: Vector2):
		Act.stand(q, "g_pot1", c + Vector2(-20, 44), 42)
		Act.stand(q, "e_tulip", c + Vector2(-20, 10), 62)
		Act.pin(q, "g_can", c + Vector2(34, 4), 56)
		if dry:
			Act.pin(q, "g_drop", Vector2(q.size.x - 14, 12), 50)
			Art.text(q, str(mini(dry, 99)), Vector2(q.size.x - 14, 18), 20, Color.WHITE)
	add_child(patch)
	# The Skill Check, with the number of skills that are ready to be confirmed
	var ready := Mastery.codes().filter(func(c): return Mastery.due(Save.cfg, c)).size()
	var show := Btn.make(Rect2(size.x / 2 + 482, size.y - 128, 134, 108), "", "", Color("2f5d8a"), func(): main.open("check"))
	show.set_meta("read", "Show what you know")
	show.draw_more = func(q: Btn, c: Vector2):
		Art.panel(q, Rect2(c.x - 34, c.y - 40, 68, 80), Art.CREAM)
		for i in 3:
			q.draw_circle(Vector2(c.x - 18, c.y - 22 + i * 22), 7, Color(["c4472d", "e9b23b", "4e7f4b"][i]), true, -1, true)
			q.draw_line(Vector2(c.x - 4, c.y - 22 + i * 22), Vector2(c.x + 23, c.y - 22 + i * 22), Art.INK, 5, true)
		if ready:
			Art.star(q, Vector2(q.size.x - 16, 14), 25)
			Art.text(q, str(mini(ready, 99)), Vector2(q.size.x - 16, 15), 20, Art.INK)
	add_child(show)

## Everybody who plays here. One tap goes to their own path.
func faces() -> void:
	var list := Save.players()
	for i in list.size():
		var id: int = list[i]
		var b := Btn.make(Rect2(size.x - 48 - (list.size() - i) * 100 + 12, 24, 88, 88), "", "", Color("2a7f7a") if id == Save.who else Color("8d867b"), func(): become(id))
		b.picked = id == Save.who
		b.set_meta("read", Save.name_of(id))
		b.draw_more = func(q: Btn, c: Vector2): Art.number(q, Save.face(id), c + Vector2(0, 28), 58)
		add_child(b)

func become(id: int) -> void:
	if id == Save.who:
		hop = 1.0
		Sound.play("jump", 1.2)
		return
	Save.switch_to(id)
	Sound.play("whoosh")
	arrive.call_deferred()

func build_start() -> void:
	start_cards(self, func():
		stood[Save.who] = 0
		arrive.call_deferred())

## Three places to begin. Our Town asks the same question.
static func start_cards(host: Control, then: Callable) -> void:
	var size := host.size
	var w := minf(340, (size.x - 120) / 3 - 24)
	for i in 3:
		var id: String = ["little", "middle", "big"][i]
		var words: String = ["Count to 10", "Add to 20", "Big numbers"][i]
		var b := Btn.make(Rect2(size.x / 2 + (i - 1.5) * (w + 24) + 12, size.y / 2 - 130, w, 320), "", "", Color(["2a7f7a", "2f5d8a", "7a3e5d"][i]), func():
			Way.start(Save.cfg, id)
			Save.write()
			then.call())
		b.set_meta("read", words)
		b.draw_more = func(q: Btn, c: Vector2):
			Art.panel(q, Rect2(20, 22, w - 40, 206), Art.CREAM)
			var m := Vector2(c.x, 124)
			match i:
				0: for k in 5: Act.pin(q, "e_duck", m + Vector2((k % 3 - 1) * 84 + (42 if k > 2 else 0), -40 + (k / 3) * 84), 76, 0.0 if Art.calm() else sin(host.t * 3 + k) * 0.06)
				1:
					Art.piece(q, Rect2(m - Vector2(118, 40), Vector2(84, 84)), true)
					Art.text(q, "8", m - Vector2(76, 0), 52, Art.CREAM)
					Art.text(q, "+", m, 56, Art.INK)
					Art.piece(q, Rect2(m + Vector2(34, -40), Vector2(84, 84)), true)
					Art.text(q, "5", m + Vector2(76, 0), 52, Art.CREAM)
				2: Act.blocks(q, m, 143, minf(12.0, (w - 80) / Act.blocks_wide(143)))
			Art.text(q, words, Vector2(c.x, 274), host.fit(words, w - 30, 42), Art.CREAM)
		host.add_child(b)

func kind_at(i: int) -> String:
	var k: String = Way.KINDS[i]
	if k == "break":
		if main.app == null: return "again"
		return "book" if Way.leg(Save.cfg) % 2 == 0 else "read"
	return k

func card(i: int) -> Btn:
	var at := Way.at(Save.cfg)
	var now: bool = i == at
	var kind := kind_at(i)
	if now: kind = stop.what if stop.kind == "break" else stop.kind
	var got: Array = Way.marks(Save.cfg)
	var b := Btn.make(Rect2(spots[i] - Vector2(82, 78), Vector2(164, 164)), "", "", Color("c4472d") if now else Color("4e7f4b") if i < at else Color("8d867b"), func():
		if now: go()
		else: Sound.say(["path_doneone"] if i < at else ["path_soon_" + kind]))
	b.picked = now
	b.draw_more = func(q: Btn, c: Vector2):
		if i < at:
			for s in 3: Art.star(q, c + Vector2((s - 1) * 46, -6 if s == 1 else 4), 24 if s == 1 else 20, s < got[i])
			q.draw_polyline(PackedVector2Array([c + Vector2(-16, 46), c + Vector2(-4, 58), c + Vector2(20, 34)]), Color("e9b23b"), 10, true)
			return
		var up := c - Vector2(0, 20)
		match kind:
			"book": Act.pin(q, "e_book", up, 78)
			"read": Fam.fit(q, Fam.pic("res://siren/art/fire_truck.png"), up, Vector2(86, 78))
			"big" when not now: Art.star(q, up, 38)
			"again" when not now: q.glyph_named("again", up, 28)
			_:
				if now:
					if stop.has("focus"): Act.pin(q, "g_can", up, 84)
					elif stop.mode == "num": Art.text(q, "+3", up, 44, Art.CREAM)
					else: Act.pin(q, LOOK[stop.mode][0], up, 78)
				else: Art.text(q, "?", up, 72, Art.CREAM)
		Art.text(q, KIND_WORDS[kind], c + Vector2(0, 50), 28, Art.CREAM)
	return b

# ---------------------------------------------------------------- what the buttons do
func go() -> void:
	if state != "walk" or stop.is_empty(): return
	if stop.kind == "break":
		if stop.what == "book": main.app.open("books")
		else: main.app.play("siren", "open_read")
		return
	if stop.has("focus"):
		main.open(stop.screen, {mode = stop.mode, level = stop.level, salt = stop.salt, focus = stop.focus, tour = true, trail = true})
		return
	main.open(Levels.screen(stop.mode, stop.level), {mode = stop.mode, level = stop.level, salt = stop.salt, tour = true, trail = true})

func change() -> void:
	if state != "walk": return
	stop = Way.swap(Save.cfg)
	Save.write()
	Sound.play("whoosh")
	Sound.say(["path_swap"] + lines())
	burst(spots[Way.at(Save.cfg)], 12)
	build.call_deferred()

func open_chest() -> void:
	if state != "chest": return
	won = Save.path_chest()
	state = "won"
	Sound.play("win")
	Sound.say(["path_open"])
	for k in 4: burst(Vector2(size.x * (k + 0.5) / 4, 220), 22)
	build.call_deferred()

func burst(p: Vector2, n: int) -> void:
	if Art.calm(): return
	for k in n: bits.append({p = p, v = Vector2.from_angle(randf() * TAU) * randf_range(90, 330) - Vector2(0, 240), c = Color(Art.SCRAPS[k % Art.SCRAPS.size()]), r = randf_range(5, 11)})

func _gui_input(e: InputEvent) -> void:
	# The runner is ticklish
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and state in ["walk", "chest"] and e.position.distance_to(feet() - Vector2(0, 60)) < 80:
		hop = 1.0
		Sound.play("giggle")

# ---------------------------------------------------------------- the picture
func along(f: float) -> Vector2:
	var k := clampi(int(f), 0, 4)
	return spots[k].lerp(spots[k + 1], f - k)

func feet() -> Vector2: return along(going) - Vector2(0, 86)

func _process(d: float) -> void:
	t += d
	hop = maxf(0, hop - d * 1.8)
	for x in bits:
		x.v.y += 900 * d
		x.p += x.v * d
	bits = bits.filter(func(x): return x.p.y < size.y + 40)
	if state in ["walk", "chest"]: going = move_toward(going, Way.at(Save.cfg), d * (4.0 if Art.calm() else 0.9))
	if state in ["start", "chest"]: for c in get_children(): if c is Btn: c.queue_redraw()
	queue_redraw()

func _draw() -> void:
	var g := size.y - 150
	Art.scenery(self, size, 300 + (Way.leg(Save.cfg) * 5 + going) * 160.0, world(), g)
	var s := title()
	var room := size.x - 2 * maxf(260, 60 + Save.players().size() * 100)
	Art.text(self, s, Vector2(size.x / 2, 66), fit(s, room, 58), Art.INK, 16)
	match state:
		"start": Art.text(self, "Where should we start?", Vector2(size.x / 2, 176), 46, Art.INK, 16)
		"won":
			var c := Vector2(size.x / 2, size.y / 2 - 30)
			Art.halo(self, c, 180)
			Fam.fit(self, Fam.sticker(won), c, Vector2(220, 220))
			Art.star(self, c + Vector2(250, 0), 34)
			Art.text(self, "+5", c + Vector2(322, 0), 56, Art.INK, 16)
			Art.runner(self, "num", Save.face(), Vector2(size.x / 2 - 330, g - absf(sin(t * 5)) * (0.0 if Art.calm() else 40.0)), 190, t * 5, false, true)
		_: trail()
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)

func trail() -> void:
	# The road, on wooden posts so that nothing hangs in the air
	var g := size.y - 146
	for i in 6:
		var p: Vector2 = spots[i]
		for k in [-34, 34]: draw_rect(Rect2(p.x + k - 9, p.y + 60, 18, g - p.y - 60), Color("8a5a3a"))
		draw_rect(Rect2(p.x - 48, p.y + 112, 96, 13), Color("a8713f"))
	var line := PackedVector2Array()
	for i in 61: line.append(along(i / 60.0 * 5) + Vector2(0, 34))
	draw_polyline(line, Color("7a4e2c"), 46, true)
	draw_polyline(line, Color("f3e2bd"), 34, true)
	for i in range(1, 60, 3): draw_line(line[i], line[i + 1], Color("b98147"), 6, true)
	if state == "walk": Act.pin(self, "e_gift", spots[5] - Vector2(0, 26), 128)
	var walking := absf(going - Way.at(Save.cfg)) > 0.01
	var foot := feet()
	var up := sin(hop * PI) * 46
	Art.shadow(self, foot + Vector2(0, 2), 100 - up * 0.6)
	if Save.buddy() != "" and going > 0.35: Art.buddy(self, foot - Vector2(92, absf(sin(t * 5)) * (0.0 if Art.calm() else 10.0)), Save.buddy(), 70)
	Art.runner(self, "num", Save.face(), foot - Vector2(0, up), 104, t * (11 if walking else 4), hop > 0, state == "chest")
	if state != "walk": return
	# What is next, in words
	var r := Rect2(size.x / 2 - 330, size.y - 128, 538, 102)
	Art.panel(self, r, Art.CREAM)
	var big: String
	var small: String
	if stop.kind == "break":
		big = "Story Books" if stop.what == "book" else "Reading Rescue"
		small = "Pick a book and read it to the end" if stop.what == "book" else "Do one job in Siren City"
	else:
		big = place()[1]
		small = place()[2]
	Art.text(self, big, r.position + Vector2(r.size.x / 2, 36), fit(big, r.size.x - 40, 42), Art.INK)
	Art.text(self, small, r.position + Vector2(r.size.x / 2, 76), fit(small, r.size.x - 30, 27), Color("7a3e5d"))
