extends Control
## My Garden: every skill is a plant. It grows with proof on different days, and it gets thirsty when it is time to ask again.
const Grown := preload("res://scripts/Grown.gd")
const Act := preload("res://scripts/Act.gd")
const FLOWERS := ["e_tulip", "e_sunflower", "e_daisy", "e_rose"]
## What is on each shelf. The first one holds the plants that need water most.
const TABS := [["now", "To water", "g_drop"], ["number", "Counting", "e_duck"], ["add", "Adding", "plus"], ["shape", "Shapes", "tool_ruler"], ["read", "Reading", "e_book"]]
const ACROSS := 6
var main
var tab := 0
var page := 0
var chosen := ""
var grew := ""               # the plant that just got water
var trail_on := false        # this was a stop on the path
var pour := 0.0
var t := 0.0
var bits: Array = []

func _ready() -> void:
	resized.connect(build)
	if grew != "":
		chosen = grew
		pour = 2.6
		tab = 1 + ["number", "add", "shape", "read"].find(bed(grew))
		page = maxi(0, list().find(grew)) / (ACROSS * 2)
		Sound.play("splash")
		Sound.say(["gd_" + {none = "grow", new = "grow", shaky = "wilt", close = "close", solid = "known", strong = "strong"}[Know.state(Save.cfg, grew)]])
	else:
		if list().is_empty(): tab = 1
		if not list().is_empty(): chosen = list()[0]
		Sound.say(["gd_hi" if not Know.waiting(Save.cfg).is_empty() else "gd_empty" if not Save.cfg.has_section(Know.SKILLS) else "gd_any"])
	build()

static func bed(code: String) -> String:
	var k := code.get_slice(".", 1)
	return "number" if k in ["CC", "NBT"] else "add" if k == "OA" else "shape" if k in ["MD", "G"] else "read"

static func codes() -> Array:
	var out: Array = []
	for g in Grown.STANDARDS: out.append_array(g.keys())
	return out

## The plants on a shelf: everything that was planted, and the next three seeds.
func list() -> Array:
	if tab == 0:
		var out := Know.waiting(Save.cfg)
		for want in ["close", "shaky", "new"]:
			for c in codes(): if out.size() < ACROSS * 2 and not c in out and Know.state(Save.cfg, c) == want: out.append(c)
		return out.filter(func(c): return Focus.can(c))
	var seeds := 0
	var all: Array = []
	for c in codes():
		if bed(c) != TABS[tab][0] or not Focus.can(c): continue
		if Know.state(Save.cfg, c) == "none":
			seeds += 1
			if seeds > 3: continue
		all.append(c)
	return all

func go_back() -> void: main.open("path")

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), go_back))
	if main.app: add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var wide := minf(204, (size.x - 90) / 5 - 12)
	for i in 5:
		var b := Btn.make(Rect2(size.x / 2 + (i - 2.5) * (wide + 12) + 6, 124, wide, 78), "", "", Color("2f5d8a") if i == tab else Color("8d867b"), func():
			tab = i
			page = 0
			grew = ""
			chosen = list()[0] if not list().is_empty() else ""
			build.call_deferred())
		b.picked = i == tab
		b.set_meta("read", TABS[i][1])
		b.draw_more = func(q: Btn, c: Vector2):
			if i == 2: Art.text(q, "+", Vector2(38, c.y - 4), 64, Color("e9b23b"))
			else: Act.pin(q, TABS[i][2], Vector2(38, c.y), 50)
			var sz := 28
			while sz > 14 and Art.font.get_string_size(TABS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > wide - 82: sz -= 1
			Art.text(q, TABS[i][1], Vector2(38 + (wide - 14) / 2, c.y), sz, Art.CREAM)
		add_child(b)
	var all := list()
	var many := ACROSS * 2
	page = clampi(page, 0, maxi(0, (all.size() - 1) / many))
	for i in mini(many, all.size() - page * many): add_child(plant(all[page * many + i], i))
	if all.size() > many:
		for s in 2:
			var b := Btn.make(Rect2(20 if s == 0 else size.x - 96, 330, 76, 110), ["back", "next"][s], "", Color("2f5d8a"), func():
				page = posmod(page + [-1, 1][s], (all.size() - 1) / many + 1)
				build.call_deferred())
			add_child(b)
	if trail_on:
		var go := Btn.make(Rect2(size.x / 2 + 250, size.y - 122, 250, 102), "next", "Go on", Color("4e7f4b"), go_back)
		go.size_px = 42
		add_child(go)
	elif chosen != "":
		var go := Btn.make(Rect2(size.x / 2 + 250, size.y - 122, 250, 102), "", "", Color("4e7f4b"), water)
		go.set_meta("read", "Water it")
		go.draw_more = func(q: Btn, c: Vector2):
			Act.pin(q, "g_can", Vector2(52, c.y), 78)
			Art.text(q, "Water it", Vector2(168, c.y), 33, Art.CREAM)
		add_child(go)
	queue_redraw()

func spot(i: int) -> Rect2:
	var w := minf(178, (size.x - 230) / ACROSS)
	return Rect2(size.x / 2 + (i % ACROSS - ACROSS / 2.0) * w, 216 + (i / ACROSS) * shelf(), w, shelf() - 14)

func shelf() -> float: return (size.y - 216 - 134) / 2

func plant(code: String, i: int) -> Btn:
	var r := spot(i)
	var b := preload("res://scripts/Pot.gd").new()
	b.position = r.position
	b.size = r.size
	b.pressed.connect(func():
		chosen = code
		grew = ""
		Sound.play("pop", randf_range(0.9, 1.2))
		build.call_deferred())
	b.set_meta("read", Grown.plain(code))
	b.code = code
	b.host = self
	b.state = Know.state(Save.cfg, code)
	b.dry = Know.thirsty(Save.cfg, code)
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	return b

func water() -> void:
	if chosen == "": return
	var w := Focus.pick(Save.cfg, chosen)
	if w.is_empty(): return
	Focus.remember(Save.cfg, w)
	Save.write()
	main.open(w.screen, {mode = w.mode, level = w.level, salt = w.salt, focus = w.focus})

## How a plant is doing, for the strip at the bottom.
static func words(c: ConfigFile, code: String) -> String:
	if Know.thirsty(c, code): return "Thirsty! Do you still know it?"
	return {none = "A new seed", new = "Growing", shaky = "Needs more water", close = "Almost a flower", solid = "You know it!", strong = "You know it for good!"}[Know.state(c, code)]

func _process(d: float) -> void:
	t += d
	if pour > 0:
		pour = maxf(0, pour - d)
		if pour == 0 and Know.known(Know.state(Save.cfg, grew)):
			Sound.play("win")
			if not Art.calm(): for k in 40: bits.append({p = Vector2(size.x / 2, 260), v = Vector2.from_angle(randf() * TAU) * randf_range(120, 380) - Vector2(0, 240), c = Color(Art.SCRAPS[k % Art.SCRAPS.size()]), r = randf_range(5, 11)})
	for x in bits:
		x.v.y += 900 * d
		x.p += x.v * d
	bits = bits.filter(func(x): return x.p.y < size.y + 40)
	for b in get_children(): if b.has_meta("pot"): b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 140, "meadow", size.y - 118)
	Art.text(self, "My Garden", Vector2(size.x / 2, 66), 58, Art.INK, 16)
	var w := minf(178, (size.x - 230) / ACROSS) * ACROSS + 40
	for i in 2:
		var y := 216 + (i + 1) * shelf() - 20
		draw_rect(Rect2(size.x / 2 - w / 2 + 6, y + 8, w, 18), Color(0.13, 0.09, 0.12, 0.2))
		Geo.cut(self, PackedVector2Array([Vector2(size.x / 2 - w / 2, y), Vector2(size.x / 2 + w / 2, y), Vector2(size.x / 2 + w / 2 - 4, y + 18), Vector2(size.x / 2 - w / 2 + 4, y + 18)]), Color("a8713f"), 5)
	if list().is_empty():
		Art.text(self, "Play a little, and plants will grow here.", Vector2(size.x / 2, 216 + shelf()), 36, Art.INK, 16)
		return
	var r := Rect2(size.x / 2 - 500, size.y - 122, 730, 98)
	Art.panel(self, r, Art.CREAM)
	if chosen == "": return
	var s := Grown.plain(chosen)
	var sz := 40
	while sz > 20 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 40: sz -= 1
	Art.text(self, s, r.position + Vector2(r.size.x / 2, 34), sz, Art.INK)
	Art.text(self, words(Save.cfg, chosen), r.position + Vector2(r.size.x / 2, 74), 27, Color("7a3e5d"))
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02 + x.r, x.r * 0.8, x.c)
