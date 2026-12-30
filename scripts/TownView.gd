extends Control
## Mitchell Fam Town: walk around, put up buildings with a hammer, and play in all of them. Two can walk at once.
## The town is drawn 720 high and scaled to the screen, so a tap is turned into town places by world_of().
const Fam := preload("res://scripts/Fam.gd")
const Act := preload("res://scripts/Act.gd")
const G := 540.0             # where the grass begins
const LAND := 540.0          # from one building to the next
const FIRST := 640.0
const WALK := G + 58
const WEST := -620.0         # the edge of town, where the fair is
const STALL := -290.0
const ROAD := G + 140
const TUNE := [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0]     # Twinkle, Twinkle on eight bars
const STEPS := [0, 2, 4, 5, 7, 9, 11, 12]
const BARS := ["c4472d", "e07a2f", "e9b23b", "4e7f4b", "2a7f7a", "2f5d8a", "7a3e5d", "b0476a"]
const CARS := ["police_car", "ambulance", "mail_truck", "dump_truck", "tow_truck", "excavator"]
## Windows that shine after dark, in the pixels of each picture.
const PANES := {house = [[86, 250, 58, 62], [258, 250, 58, 62]], fire = [[356, 196, 44, 54], [356, 300, 44, 54], [266, 262, 50, 60]], school = [[44, 260, 42, 62], [104, 260, 42, 62], [330, 260, 42, 62], [390, 260, 42, 62], [44, 360, 42, 56], [104, 360, 42, 56], [330, 360, 42, 56], [390, 360, 42, 56]],
	library = [[92, 204, 62, 108], [296, 204, 62, 108]], shop = [[74, 128, 56, 54], [300, 128, 56, 54], [74, 298, 160, 92]], bakery = [[74, 126, 54, 50], [322, 126, 54, 50], [72, 298, 180, 88]], post = [[66, 196, 74, 74], [330, 196, 74, 74]], clock = [[128, 340, 44, 56]]}
var main
var app
var t := 0.0
var k := 1.0                 # screen pixels for one town pixel
var cam := 0.0
var look := false            # a finger is looking around, so the picture does not follow anybody
var state := "walk"          # walk, pick, deco, wish, gift, age
var flow := false            # the Play button is on: after one neighbor comes the next
var wishes: Array = []       # three neighbors who need help
var asking := 0              # the one who is talking
var thanks := {}             # somebody who was just helped, and the party after every fifth time
var leaf := 0                # the page of small things
var lot := 0                 # the land that is being chosen for
var pot := 0
var lots: Array = []
var work := {}
var deco: Array = []
var kids: Array = []         # the players
var pals: Array = []         # friends who came to visit
var life := preload("res://scripts/Life.gd").new()
var lead := 0                # which of the kids walks
var two := false             # two kids, two sets of buttons
var toys := {}
var cars: Array = []
var next_car := 5.0
var bits: Array = []
var world := Control.new()
var glow := Control.new()
var over := Control.new()
var door: Btn
var labor: Btn               # the fire station has two doors: one to Siren City, one to work
var press := Vector2.ZERO
var pressed := false
var moved := false
var held := {}               # finger -> [which kid, what]
var carry := {}              # a small thing on the finger: {what, at, from}
var hour := -1.0             # tests can set the time of day
var horn := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	add_child(horn)
	horn.volume_db = -8
	for c in [world, glow, over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.z_index = 2
	world.draw.connect(paint)
	glow.draw.connect(paint_glow)
	over.draw.connect(paint_over)
	refresh()
	var got := Help.back()
	wishes = Help.waiting()
	people()
	life.setup(self)
	if not got.is_empty(): welcome_back(got)
	hero = Town.news()
	if hero.size(): parade()
	resized.connect(build)
	cam = clampf(kids[lead].x - wide() / 2, WEST, maxf(WEST, land() - wide()))
	build()
	Sound.tune("meadow")
	fest = Season.showing()
	if fest != "" and thanks.is_empty() and hero.is_empty() and celebrate(): return
	if thanks.size() or hero.size(): return
	if flow and not Way.guess(Save.cfg):
		state = "age"
		build()
		Sound.say(["path_start"])
		return
	if flow and Town.built().any(Town.done):
		get_tree().create_timer(0.5).timeout.connect(next_wish)
		return
	var can := Town.choices().any(func(q): return Town.cost(q) <= pot) and lots.slice(0, Town.open_lots()).has("")
	Sound.say(["tw_first" if Town.built().is_empty() else "tw_hi"] + (["tw_build"] if can and not Town.built().is_empty() else []))

func refresh() -> void:
	pot = Town.stars()
	lots = Town.lots()
	work = Town.work()
	deco = Town.deco()

func toy(id: String) -> Dictionary:
	if not toys.has(id): toys[id] = {t = 0.0, on = false, n = 0, a = 0.0, v = 0.0, riders = [], list = []}
	return toys[id]

# ---------------------------------------------------------------- who is here
func people() -> void:
	var ids := Save.players()
	var spot := FIRST - 160
	for i in ids.size():
		var id: int = ids[i]
		var c := Save.file_of(id)
		var wear := {}
		for s in ["hat", "face", "back", "shoes", "trail"]: wear[s] = c.get_value("shop", "wear_" + s, "")
		kids.append({id = id, face = Save.face(id), wear = wear, x = spot + i * 110.0, to = spot + i * 110.0, dir = 1, phase = i * 1.7, hop = 0.0, ride = "", at = Vector2.ZERO, goal = {}, idle = 2.0 + i, treat = 0, pic = ""})
		if id == Save.who: lead = i
	# Buddies that anybody has freed, and the crew, move in as the town grows
	var who: Array = []
	for w in ["meadow", "farm", "town", "snow", "ocean", "candy", "space"]: if Save.saved(w): who.append("res://art/buddy_%s.png" % w)
	for p in ["3", "2", "4", "5"]: who.append("res://blocky/assets/art/pilot_%s.png" % p)
	# Whoever is waiting for help is not out for a walk
	who = who.filter(func(q): return not wishes.any(func(w): return face_of(Help.WISHES[w][0]) == q))
	# The ones who were helped come out first
	who.sort_custom(func(a, b): return remembered(a) > remembered(b))
	for i in mini(who.size(), ceili(Town.built().size() * 0.75) + (1 if Town.built().size() else 0)):
		pals.append({pic = who[i], x = rng.randf_range(300, maxf(900, land() - 300)), to = 600.0, dir = 1, phase = i * 0.9, hop = 0.0, idle = rng.randf_range(0, 5), y = [-6, 10, 24][i % 3]})

	# Whoever was rescued in Siren City lives here now
	for i in Town.friends():
		pals.append({pic = "res://art/e_%s.png" % Town.FRIENDS[i], x = rng.randf_range(300, maxf(900, land() - 300)), to = 600.0, dir = 1, phase = i * 1.3, hop = 0.0, idle = rng.randf_range(0, 5), y = [18, -2, 30][i % 3], small = 74.0})

static func remembered(pic: String) -> int:
	var all: Dictionary = Town.get_("mem", {}).get(preload("res://scripts/Life.gd").who_of(pic), {})
	return all.values().reduce(func(n, m): return n + m[0], 0)

## After rescues in Siren City: the trucks drive by with their lights on, and somebody new comes to say thank you.
var hero := {}
func parade() -> void:
	var x: float = kids[lead].x
	for i in mini(4, hero.many + 1): cars.append({pic = ["fire_truck", "police_car", "ambulance", "tow_truck"][i], x = x - 520 - i * 230, dir = 1, v = 250.0, hop = 0.0, proud = true})
	next_car = 14
	for i in hero.who.size():
		for w in pals: if w.pic.ends_with("e_%s.png" % hero.who[i]): w.merge({x = x + 130 + i * 80, to = x + 130 + i * 80, hop = 1.0, idle = 9.0}, true)
	Sound.play("win")
	Sound.add(["hp_hero"] + (["hp_friend"] if hero.who.size() else []))
	for n in 3: burst(Vector2(x + n * 120, G - 160), 14, 0.9)

# ---------------------------------------------------------------- the time of year
var fest := ""               # the party in the street, see Season.PARTIES
var rockets: Array = []      # fireworks: {p, t, c}
var next_rocket := 0.6

## The first look at a party day, or a party that was started at the fair. True when there is something to say.
func celebrate() -> bool:
	var gift := Season.fresh()
	if not gift and Season.party == "": return false
	if gift: refresh()
	Sound.play("win")
	Sound.say(Season.says() + (["sp_stars"] if gift else []))
	for w in kids + pals: w.hop = 1.0
	for n in 4: burst(Vector2(kids[lead].x + (n - 1) * 130, G - 200), 16, 1.0)
	if flow: get_tree().create_timer(7.0).timeout.connect(next_wish)
	return true

func at_fair() -> bool: return absf(kids[lead].x - STALL) < 210 and kids[lead].ride == ""

## The stall with the striped roof.
func paint_stall() -> void:
	var x := sx(STALL)
	if x < -330 or x > wide() + 330: return
	var s := Season.now()
	var c := Color(Season.COLOR[s])
	var base := G + 16
	Art.shadow(world, Vector2(x, base), 420)
	for e in [-1, 1]: world.draw_rect(Rect2(x + e * 176 - 8, base - 262, 16, 262), Color("7a4e2c"))
	world.draw_rect(Rect2(x - 168, base - 210, 336, 130), Color("6b4a35"))
	Art.panel(world, Rect2(x - 192, base - 104, 384, 104), Color("a8713f"))
	for i in 7: world.draw_line(Vector2(x - 160 + i * 53, base - 96), Vector2(x - 160 + i * 53, base - 6), Color("8f5d33"), 3)
	Art.panel(world, Rect2(x - 202, base - 122, 404, 24), Color("c98a45"))
	for i in 3: Act.stand(world, Season.COUNTER[s][i], Vector2(x - 104 + i * 104, base - 118), 74)
	for i in 8:
		var a := x - 212 + i * 53.0
		var col := c if i % 2 == 0 else Art.CREAM
		world.draw_colored_polygon(PackedVector2Array([Vector2(a + 14, base - 296), Vector2(a + 53, base - 296), Vector2(a + 53, base - 238), Vector2(a, base - 238)]) if i == 0 else PackedVector2Array([Vector2(a, base - 296), Vector2(a + (39 if i == 7 else 53), base - 296), Vector2(a + 53, base - 238), Vector2(a, base - 238)]), col)
		var scallop := PackedVector2Array()
		for q in 9: scallop.append(Vector2(a + 26.5 + cos(q * PI / 8) * 26.5, base - 239 + sin(q * PI / 8) * 20))
		world.draw_colored_polygon(scallop, col)
	if s == "winter":
		var snow := PackedVector2Array([Vector2(x - 204, base - 290)])
		for q in 17: snow.append(Vector2(x - 204 + q * 25.5, base - 306 - absf(sin(q * 1.7)) * 7))
		snow.append(Vector2(x + 204, base - 290))
		for q in 17: snow.append(Vector2(x + 204 - q * 25.5, base - 284 + absf(sin(q * 2.3)) * 9))
		world.draw_colored_polygon(snow, Color("f4f7f8"))
	Art.panel(world, Rect2(x - 146, base - 382, 306, 70), c)
	Art.text(world, Season.NAMES[s] + " Fair", Vector2(x + 24, base - 347), 38, Art.CREAM)
	Act.pin(world, Season.PIC[s], Vector2(x - 122, base - 350), 84, 0.0 if Art.calm() else sin(t * 1.6) * 0.08)

## Between the buildings stands what grows, or lies around, at this time of year.
func paint_season() -> void:
	var s := Season.now()
	var set_: Array = Season.GROUND[s]
	for i in range(-1, Town.open_lots()):
		var x := sx(lot_x(i) + LAND / 2) if i >= 0 else sx(-40.0)
		if x < -120 or x > wide() + 120: continue
		var side := 1 if i % 2 else -1
		if s == "winter": world.draw_colored_polygon(PackedVector2Array(range(17).map(func(q): return Vector2(x + cos(PI + q * PI / 16) * 84, G + 24 + sin(PI + q * PI / 16) * (24 + (q % 3) * 3)))), Color("fafcfc"))
		var list: Array = Season.PARTIES[fest][6].map(func(p): return [p, 128 if p in ["e_litpine", "e_scarecrow", "e_beach"] else 78]) if fest != "" else set_
		Act.stand(world, list[0][0], Vector2(x - 26 * side, G + 14), list[0][1])
		Act.stand(world, list[1][0], Vector2(x + 34 * side, G + 20), list[1][1] * 0.86)

## Lights or little flags across the street, and what flies over it.
func paint_fest() -> void:
	if fest == "": return
	var p: Array = Season.PARTIES[fest]
	var step := 300.0
	var from := floori(cam / step)
	for i in range(from, from + int(wide() / step) + 2):
		var a := Vector2(sx(i * step), 150 + (i % 2) * 22)
		var b := Vector2(sx((i + 1) * step), 150 + (absi(i + 1) % 2) * 22)
		var last := a
		for q in range(1, 11):
			var f := q / 10.0
			var at := a.lerp(b, f) + Vector2(0, sin(f * PI) * 46)
			world.draw_line(last, at, Color("5f4a3a"), 3, true)
			var c := Color(p[5][posmod(i * 10 + q, p[5].size())])
			if p[4] == "bulbs":
				if q % 2 == 0: world.draw_colored_polygon(Art.snipped(at + Vector2(0, 14), 11, 12), c)
			else:
				var mid := (last + at) / 2
				world.draw_colored_polygon(PackedVector2Array([last + Vector2(3, 1), at + Vector2(-3, 1), mid + Vector2(0, 32)]), c)
			last = at
	var calm := Art.calm()
	for i in (6 if p[7].size() else 0):
		var u := t * 0.6 + i * 1.7
		var x := fposmod(i * 311.0 + (0.0 if calm else t * (22 + i * 5)) - cam * 0.8, wide() + 200) - 100
		Act.pin(world, p[7][i % p[7].size()], Vector2(x, 232 + (i % 3) * 42 + (0.0 if calm else sin(u * 2) * 20)), 52, 0.0 if calm else sin(u) * 0.2)

func tick_fest(d: float) -> void:
	for r in rockets: r.t += d
	rockets = rockets.filter(func(r): return r.t < 1.7)
	if fest == "" or not Season.PARTIES[fest][8] or Art.calm(): return
	next_rocket -= d
	if next_rocket < 0:
		next_rocket = rng.randf_range(0.7, 1.5)
		rockets.append({p = Vector2(rng.randf_range(90, wide() - 90), rng.randf_range(70, 190)), t = 0.0, c = Color(Season.PARTIES[fest][5][rng.randi() % Season.PARTIES[fest][5].size()])})

## Paper fireworks: a tail that climbs, and then a star of strips. They are drawn on the glow, so the night does not dim them.
func paint_rockets() -> void:
	for r in rockets:
		if r.t < 0.5:
			var y := lerpf(G - 40, r.p.y, ease(r.t / 0.5, 0.5))
			glow.draw_line(Vector2(r.p.x, y), Vector2(r.p.x, y + 34), Color("f6d06a", 0.8), 5, true)
			continue
		var f: float = (r.t - 0.5) / 1.2
		for i in 14:
			var u := Vector2.from_angle(i * TAU / 14)
			var far := 104.0 * ease(f, 0.35) * (1.0 if i % 2 else 0.68)
			var at: Vector2 = r.p + u * far + Vector2(0, f * f * 34)
			glow.draw_line(at - u * 17 * (1 - f), at + u * 13 * (1 - f), Color(r.c if i % 2 else Color("f6d06a"), 1 - f * f), 7 * (1 - f * 0.6), true)

func wide() -> float: return size.x / k
func land() -> float: return FIRST + (Town.open_lots() - 0.5) * LAND + 60
func lot_x(i: int) -> float: return FIRST + i * LAND + 60
func lot_at(x: float) -> int: return clampi(roundi((x - FIRST - 60) / LAND), 0, Town.LOTS - 1)
func world_of(p: Vector2) -> Vector2: return Vector2(p.x / k + cam, p.y / k)
func sx(x: float) -> float: return x - cam
func dark() -> bool:
	var h: float = hour if hour >= 0 else float(Time.get_time_dict_from_system().hour)
	return h >= 19 or h < 6

# ---------------------------------------------------------------- buttons
func build() -> void:
	k = size.y / 720.0
	for c in [world, glow]:
		c.scale = Vector2(k, k)
		c.size = Vector2(wide(), 720)
	for c in get_children(): if c is Btn: c.queue_free()
	door = null
	labor = null
	over.z_index = 0 if state in ["wish", "gift", "age"] else 2     # the big card lies under its buttons
	match state:
		"pick": return build_pick()
		"wish": return build_wish()
		"gift": return build_gift()
		"age":
			add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("c4472d"), func(): main.open("menu")))
			preload("res://scripts/Path.gd").start_cards(self, func():
				state = "walk"
				build.call_deferred()
				if Town.built().any(Town.done): get_tree().create_timer(0.4).timeout.connect(next_wish)
				else: Sound.say(["tw_first"]))
			return
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("c4472d"), func(): main.open("menu")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var garden := Btn.make(Rect2(size.x - 136, 24, 88, 88), "", "", Color("4e7f4b"), func():
		state = "walk" if state == "deco" else "deco"
		carry = {}
		two = false
		Sound.say(["tw_deco" if state == "deco" else "tw_hi"])
		build.call_deferred())
	garden.picked = state == "deco"
	garden.set_meta("read", "Decorate")
	garden.draw_more = func(q: Btn, c: Vector2): Act.pin(q, "e_tulip", c, 66)
	add_child(garden)
	if kids.size() > 1 and state == "walk":
		var pair := Btn.make(Rect2(size.x - 236, 24, 88, 88), "people", "", Color("2f5d8a"), func():
			two = not two
			held = {}
			if two: together()
			build.call_deferred())
		pair.picked = two
		pair.set_meta("read", "Two players")
		add_child(pair)
	if state == "walk" and app != null:
		var fair := Btn.make(Rect2(size.x - (336 if kids.size() > 1 else 236), 24, 88, 88), "", "", Color(Season.COLOR[Season.now()]), func(): main.open("fair"))
		fair.set_meta("read", Season.NAMES[Season.now()] + " Fair")
		fair.draw_more = func(q: Btn, c: Vector2): Act.pin(q, Season.PIC[Season.now()], c, 66)
		add_child(fair)
	if state == "walk":
		door = Btn.make(Rect2(size.x / 2 - 150, size.y - 116, 300, 100), "next", "Go in", Color("c4472d"), go_in)
		door.size_px = 42
		door.visible = false
		add_child(door)
		labor = Btn.make(Rect2(size.x / 2 + 10, size.y - 116, 300, 100), "star", "Work", Color("2f5d8a"), go_work)
		labor.size_px = 42
		labor.visible = false
		add_child(labor)

func build_pick() -> void:
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func():
		state = "walk"
		build.call_deferred()))
	var list := Town.choices().slice(0, 6)
	var w := minf(196, (size.x - 80) / 6 - 10)
	for i in list.size():
		var id: String = list[i]
		var can := Town.cost(id) <= pot
		var b := Btn.make(Rect2(size.x / 2 + (i - list.size() / 2.0) * (w + 10) + 5, size.y / 2 - 130, w, 330), "", "", Color("2f5d8a") if can else Color("8d867b"), choose.bind(id))
		b.set_meta("read", name_of(id) if Reader.have("ui_" + Reader.slug(name_of(id))) else Town.KINDS[id][0])
		b.draw_more = func(q: Btn, c: Vector2):
			Art.panel(q, Rect2(14, 16, w - 28, 190), Art.CREAM)
			Fam.fit(q, Art.pic(KIND_PIC.get(id, Town.KINDS[id][2])), Vector2(c.x, 111), Vector2(w - 46, 166), Color.WHITE if can else Color(1, 1, 1, 0.55))
			Art.text(q, name_of(id), Vector2(c.x, 236), fit(name_of(id), w - 24, 32), Art.CREAM)
			Art.star(q, Vector2(c.x - 30, 284), 21, can)
			Art.text(q, str(Town.cost(id)), Vector2(c.x + 22, 284), 36, Art.CREAM)
		add_child(b)

const KIND_PIC := {wheel = "t_wheel", tower = "t_crane"}

func fit(s: String, w: float, sz: int) -> int:
	while sz > 12 and (Art.font if sz >= 36 or Art.has_digit(s) else Art.read).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func name_of(id: String) -> String:
	if not id.begins_with("house"): return Town.KINDS[id][0]
	var n := Save.name_of(int(id.right(1)))
	return n + ("' House" if n.to_lower().ends_with("s") else "'s House")

func choose(id: String) -> void:
	if state != "pick": return
	if not Town.start(lot, id):
		Sound.play("bump")
		Sound.say(["tw_more"])
		return
	refresh()
	state = "walk"
	Sound.play("coin")
	Sound.say(["tw_hammer"])
	build.call_deferred()

func go_work() -> void:
	var id: String = lots[lot_at(kids[lead].x)]
	if not id in Town.WORK or work.has(id): return
	Save.switch_to(kids[lead].id)
	main.work(id)

## Through the door: into a room, or into the game that lives there. Leaving that game comes back to town.
func go_in() -> void:
	if at_fair():
		Save.switch_to(kids[lead].id)
		return main.open("fair")
	var id: String = lots[lot_at(kids[lead].x)]
	if id == "" or work.has(id): return
	# Whoever walked up to the door is the one who plays
	if Town.KINDS[id][4] != "room": Save.switch_to(kids[lead].id)
	match Town.KINDS[id][4]:
		"room": main.visit(int(id.right(1)))
		"path": main.from_town("numbers", "path")
		"siren", "blocky": main.from_town(Town.KINDS[id][4])
		"work": main.work(id)
		"books", "shop", "music": main.from_town(Town.KINDS[id][4])

# ---------------------------------------------------------------- neighbors who need help
static func face_of(who: String) -> String:
	return "res://blocky/assets/art/pilot_%s.png" % who.right(1) if who.length() == 2 else "res://art/buddy_%s.png" % who

## Each one stands between two buildings, next to their own building when it is there. Never two in one place.
func wish_x(i: int) -> float:
	var used := {}
	var room := Town.open_lots() - 1
	for k in i + 1:
		var id: String = wishes[k]
		var g: int = lots.find(Help.WISHES[id][1]) if Help.WISHES[id][1] != "" else -1
		if g < 0 or g >= room: g = hash(id) % room
		while used.has(g): g = (g + 1) % room
		used[g] = true
		if k == i: return lot_x(g) + LAND / 2 - 26
	return 0.0

func ask(i: int) -> void:
	if state != "walk" or thanks.size(): return
	asking = i
	state = "wish"
	held = {}
	Sound.play("ding", 1.3)
	var x := wish_x(i)
	kids[lead].x = x - 120
	kids[lead].to = x - 120
	kids[lead].dir = 1
	kids[lead].goal = {}
	look = false
	Sound.say(["hw_" + wishes[i]])
	build.call_deferred()

func next_wish() -> void:
	if not is_inside_tree() or state != "walk" or thanks.size(): return
	# The third one is a surprise, so it comes up after some math and some reading
	ask(Help.helps() % 3)

func build_wish() -> void:
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), func():
		Sound.hush()
		flow = false
		state = "walk"
		build.call_deferred()))
	add_child(Btn.make(Rect2(152, 24, 88, 88), "voice", "", Color("7a3e5d"), func(): Sound.say(["hw_" + wishes[asking]])))
	var c := card()
	var b := Btn.make(Rect2(size.x / 2 - 210, c.end.y - 60, 420, 124), "check", "I can help!", Color("4e7f4b"), help)
	b.size_px = 50
	add_child(b)

func card() -> Rect2: return Rect2(size.x / 2 - minf(520, size.x / 2 - 50), size.y / 2 - 230, minf(1040, size.x - 100), 390)

func help() -> void:
	if state != "wish": return
	state = "gone"
	Save.switch_to(kids[lead].id)
	# Another child may need another level, so it is picked now
	var how := Help.begin(asking)
	Help.now.x = kids[lead].x
	if app == null: return
	match how[0]:
		"act": main.from_town("numbers", "act", {mode = how[1], level = Help.fit(Save.cfg, how[1], how[2])[0], tour = true, errand = true})
		"book": main.from_town("books")
		"music": main.from_town("music")
		"siren": main.from_town("siren", how[1])
		"blocky": main.from_town("blocky", "begin")
		"work": main.work(how[1])

func welcome_back(got: Dictionary) -> void:
	thanks = got
	thanks.t = 0.0
	var x: float = clampf(got.get("x", FIRST), 200, land() - 300)
	kids[lead].x = x
	kids[lead].to = x
	for w in kids: w.hop = 1.0
	Sound.play("win")
	Sound.say(["th_" + got.who] + (["hp_party"] if got.party else []))
	for n in 4: burst(Vector2(x + (n - 1) * 110, G - 160), 18, 1.0)

func tick_thanks(d: float) -> void:
	thanks.t += d
	var last := 8.0 if thanks.party else 3.6
	if thanks.party and int(thanks.t * 2.4) != int((thanks.t - d) * 2.4):
		var n := int(thanks.t * 2.4)
		Sound.play("ding", pow(2.0, STEPS[TUNE[n % TUNE.size()]] / 12.0))
		for w in kids + pals: if w.hop <= 0: w.hop = 1.0
		burst(Vector2(cam + rng.randf_range(100, wide() - 100), G - 330), 12, 0.8)
	if thanks.t < last: return
	var was := thanks
	thanks = {}
	refresh()
	if was.party:
		thanks_gift = was.gift
		state = "gift"
		Sound.say(["hp_gift" if was.gift >= 0 else "hp_stars"])
		build.call_deferred()
	elif flow: next_wish()
	else: Sound.say(["hp_more"])

var thanks_gift := -1
func build_gift() -> void:
	var c := card()
	if thanks_gift >= 0:
		var put_it := Btn.make(Rect2(size.x / 2 - 420, c.end.y - 60, 410, 124), "", "Put it in town", Color("7a3e5d"), func():
			state = "deco"
			flow = false
			leaf = Town.shelf().find(thanks_gift) / SHELF
			Sound.say(["tw_deco"])
			build.call_deferred())
		put_it.size_px = 46
		add_child(put_it)
	var b := Btn.make(Rect2(size.x / 2 + 10 if thanks_gift >= 0 else size.x / 2 - 170, c.end.y - 60, 340, 124), "next", "Go on", Color("4e7f4b"), func():
		state = "walk"
		build.call_deferred()
		if flow: get_tree().create_timer(0.3).timeout.connect(next_wish))
	b.size_px = 50
	add_child(b)

## Somebody waves, with a picture of what they need over their head.
func paint_wish(i: int) -> void:
	if thanks.size() and absf(wish_x(i) - kids[lead].x) < 260: return
	var x := sx(wish_x(i))
	if absf(x - wide() / 2) > wide() / 2 + 120: return
	var w: Array = Help.WISHES[wishes[i]]
	var calm := Art.calm()
	var up := 0.0 if calm else maxf(0, sin(t * 3.2 + i * 2)) * 14
	Art.shadow(world, Vector2(x, WALK), 92 - up)
	stand(face_of(w[0]), Vector2(x, WALK - up), 104)
	bubble(world, Vector2(x + 8, WALK - 158 - (0.0 if calm else sin(t * 2 + i) * 4)), w[2])

func stand(pic: String, foot: Vector2, h: float, tilt := 0.0) -> void:
	var tx := Fam.pic(pic)
	var z := tx.get_size() * h / tx.get_height()
	world.draw_set_transform(foot, tilt)
	world.draw_texture_rect(tx, Rect2(Vector2(-z.x / 2, -z.y * 0.97), z), false)
	world.draw_set_transform(Vector2.ZERO)

func bubble(on: Control, c: Vector2, pic: String) -> void:
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 34), c + Vector2(8, 34), c + Vector2(-14, 62)]), Art.CREAM)
	Art.panel(on, Rect2(c - Vector2(50, 46), Vector2(100, 88)), Art.CREAM)
	Fam.fit(on, Art.pic(pic), c - Vector2(0, 2), Vector2(70, 62))

func paint_thanks() -> void:
	var x: float = sx(kids[lead].x) + 120
	var up := 0.0 if Art.calm() else absf(sin(thanks.t * 6)) * 40
	Art.shadow(world, Vector2(x, WALK), 92 - up * 0.5)
	stand(face_of(thanks.who), Vector2(x, WALK - up), 112, 0.0 if Art.calm() else sin(thanks.t * 6) * 0.12)
	Act.pin(world, "e_heart", Vector2(x + 6, WALK - 160 - up * 0.4), 64)

## What a building shows for all the help it had: a star sign, then flowers, then balloons.
func paint_proud(id: String, x: float, base: float) -> void:
	var n := Help.uses(id)
	if n < 1: return
	var c := Vector2(x - 184, base)
	if n >= 3: for i in 2: Act.stand(world, ["e_tulip", "e_daisy"][i], c + Vector2(-34 + i * 68, 10), 62)
	world.draw_rect(Rect2(c.x - 4, c.y - 66, 8, 70), Color("7a4e2c"))
	Art.panel(world, Rect2(c.x - 44, c.y - 104, 88, 50), Art.CREAM)
	Art.star(world, c + Vector2(-20, -79), 16)
	Art.text(world, str(n), c + Vector2(18, -79), 30, Art.INK)
	if n >= 6: for i in 3: Act.pin(world, "e_balloon", c + Vector2((i - 1) * 40, -160 - (i % 2) * 26 - (0.0 if Art.calm() else sin(t * 1.6 + i) * 6)), 66, sin(t + i) * 0.08)

## Five good deeds make a party.
func paint_jar() -> void:
	var r := Rect2(470, 28, 236, 76)
	Art.panel(over, r, Art.CREAM)
	var n := Help.helps() % Help.PARTY
	if thanks.get("party", false): n = Help.PARTY
	for i in Help.PARTY:
		var c := r.position + Vector2(34 + i * 42, 38)
		Fam.fit(over, Art.pic("e_heart"), c, Vector2(38, 38), Color.WHITE if i < n else Color(0.55, 0.5, 0.45, 0.28))

func paint_party() -> void:
	var w := size.x
	for i in 22:
		var a := Vector2(w * i / 21.0, 128 + sin(i / 21.0 * PI * 3) * 12)
		var b := Vector2(w * (i + 1) / 21.0, 128 + sin((i + 1) / 21.0 * PI * 3) * 12)
		over.draw_line(a, b, Color("7a4e2c"), 3)
		over.draw_colored_polygon(PackedVector2Array([a + Vector2(6, 2), b + Vector2(-6, 2), (a + b) / 2 + Vector2(0, 46)]), Color(BARS[i % 8]))
	for i in 9:
		var f := fposmod(thanks.t * 0.16 + i * 0.37, 1.15)
		Act.pin(over, "e_balloon", Vector2(w * (0.06 + i * 0.11) + sin(thanks.t * 1.4 + i) * 14, size.y * (1.05 - f)), 104, sin(thanks.t + i) * 0.1)

func paint_card() -> void:
	over.draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.09, 0.12, 0.35))
	if state == "age":
		Art.text(over, "Where should we start?", Vector2(size.x / 2, 66), 52, Art.INK, 16)
		return
	var c := card()
	Art.panel(over, c, Art.CREAM)
	if state == "gift":
		if thanks_gift >= 0:
			Art.halo(over, c.get_center() + Vector2(0, 4), 100)
			Fam.fit(over, Art.pic(Town.DECO[thanks_gift][0]), c.get_center() + Vector2(0, 4), Vector2(200, 180))
			Art.text(over, "A present for the town!", Vector2(size.x / 2, c.position.y + 44), 40, Art.INK)
		else:
			for i in 10: Art.star(over, c.get_center() + Vector2((i % 5 - 2) * 90, -70 + (i / 5) * 80), 32)
			Art.text(over, "10 stars for the town!", Vector2(size.x / 2, c.position.y + 44), 40, Art.INK)
		return
	var w: Array = Help.WISHES[wishes[asking]]
	var bob := 0.0 if Art.calm() else absf(sin(t * 3)) * 10
	Fam.stand(over, face_of(w[0]), Vector2(c.position.x + 150, c.end.y - 62 - bob), 270)
	Art.text(over, Help.WHO[w[0]], Vector2(c.position.x + 300 + (c.size.x - 330) / 2, c.position.y + 46), 40, Color("c4472d"))
	Fam.fit(over, Art.pic(w[2]), Vector2(c.end.x - 130, c.end.y - 122), Vector2(170, 130))
	var words: String = Help.SAY[wishes[asking]]
	var wd := c.size.x - 360
	over.draw_multiline_string(Art.read, Vector2(c.position.x + 310, c.position.y + 122), words, HORIZONTAL_ALIGNMENT_LEFT, wd, 42 if words.length() < 74 else 36, 5, Art.INK)

# ---------------------------------------------------------------- fingers
## Two sets of buttons, one in each bottom corner: left, right and play.
func pad(who: int, what: int) -> Rect2:
	var x: float = [20.0, 136.0, 252.0][what]
	return Rect2(x, size.y - 128, 108, 108) if who == 0 else Rect2(size.x - 360 + [0.0, 116.0, 232.0][what], size.y - 128, 108, 108)

func walkers() -> Array:
	if not two: return [lead]
	return [lead, (lead + 1) % kids.size()]

func on_pad(p: Vector2) -> Array:
	for w in 2: for i in 3: if pad(w, i).grow(6).has_point(p): return [w, i]
	return []

func _input(e: InputEvent) -> void:
	if not two or state != "walk": return
	var i := -1
	var p := Vector2.ZERO
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		i = e.index
		p = e.position
	elif (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e is InputEventMouseMotion and not held.has(100): return
		i = 100
		p = e.position
	if i < 0: return
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if held.has(i): held[i] = on_pad(p) if on_pad(p).size() and on_pad(p)[1] < 2 else []
		return
	if not e.pressed:
		held.erase(i)
		return
	var hit := on_pad(p)
	if hit.is_empty(): return
	held[i] = hit
	if hit[1] == 2: near_play(walkers()[hit[0]])

## The play button uses whatever stands closest.
func near_play(w: int) -> void:
	if kids[w].ride != "": return
	for i in wishes.size(): if absf(wish_x(i) - kids[w].x) < 110:
		lead = w
		return ask(i)
	kids[w].hop = 1.0
	use(lot_at(kids[w].x), w, Vector2(kids[w].x, G - 40))

## The keyboard on a computer. With two walkers, A and D are one child and the arrows are the other.
func key_way(i: int) -> float:
	if not Fam.PC or app != null and app.where != "town": return 0.0
	var mine := walkers()
	if not i in mine: return 0.0
	var way := 0.0
	if not two or i == mine[0]: way += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	if not two or i == mine[1]: way += float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
	return clampf(way, -1, 1)

func _unhandled_key_input(e: InputEvent) -> void:
	if not Fam.PC or not e.pressed or e.is_echo() or state != "walk" or thanks.size() or e.alt_pressed: return
	var one: int = walkers()[0]
	var other: int = walkers()[-1]
	match e.physical_keycode if e.physical_keycode != 0 else e.keycode:
		KEY_SPACE, KEY_W: near_play(one)
		KEY_UP: near_play(other)
		KEY_ENTER, KEY_KP_ENTER: if door and door.visible: go_in()
		_: return
	get_viewport().set_input_as_handled()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and pressed:
		if state == "deco" and not carry.is_empty():
			carry.at = e.position
			return
		if not moved and e.position.distance_to(press) > 18: moved = true
		if moved and not two:
			look = true
			cam = clampf(cam - e.relative.x / k, WEST, maxf(WEST, land() - wide()))
		return
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	if e.pressed:
		if two and on_pad(e.position).size(): return
		pressed = true
		moved = false
		press = e.position
		if state == "deco": grab(e.position)
		return
	if not pressed: return
	pressed = false
	if state == "deco":
		if not carry.is_empty(): let_go(e.position)
	elif state == "walk" and not moved: touch(world_of(e.position))

func touch(p: Vector2) -> void:
	for i in wishes.size(): if absf(p.x - wish_x(i)) < 66 and p.y > WALK - 214 and p.y < WALK + 14: return ask(i)
	for w in kids + pals:
		if w.get("inside", 0.0) > 0: continue
		var at: Vector2 = Vector2(w.x, WALK + w.get("y", 0)) if w.get("ride", "") == "" else w.at
		if absf(p.x - at.x) < 44 and p.y > at.y - 104 and p.y < at.y + 12:
			w.hop = 1.0
			Sound.play("giggle", 1.15 if w.pic != "" else 1.0)
			if w in kids and not two and w.ride == "":
				lead = kids.find(w)
				look = false
			elif w in pals and life.tapped(w): pass
			elif w.pic.contains("pilot_"):
				var say: String = {"2": "fr_c_mako", "3": "fr_c_omi", "4": "fr_c_opi", "5": "fr_c_lizzy"}.get(w.pic.get_slice("pilot_", 1).get_slice(".", 0), "")
				if say != "": Sound.say([say])
			return
	for c in cars: if absf(p.x - c.x) < 90 and p.y > ROAD - 100:
		c.hop = 1.0
		Sound.play("honk", rng.randf_range(0.85, 1.2))
		return
	var i := lot_at(p.x)
	if p.y < G + 26 and absf(p.x - lot_x(i)) < 250 and i < Town.open_lots():
		if use(i, lead, p): return
	if not two and kids[lead].ride == "":
		kids[lead].to = clampf(p.x, WEST + 90, land() - 90)
		kids[lead].goal = {}
		look = false

## Uses what stands on a piece of land. The ones that can be ridden wait until the child has walked there.
func use(i: int, w: int, p: Vector2) -> bool:
	if i >= Town.open_lots(): return false
	var id: String = lots[i]
	if id == "":
		if Town.choices().is_empty(): return false
		if absf(p.x - lot_x(i)) > 150: return false
		lot = i
		state = "pick"
		held = {}
		Sound.play("tap")
		Sound.say(["tw_pick"])
		build.call_deferred()
		return true
	if work.has(id):
		hammer(i, id)
		return true
	var kid: Dictionary = kids[w]
	if id in ["fire", "wheel", "rocket", "play"] and kid.ride == "" and absf(kid.x - lot_x(i)) > 190:
		if not two:
			kid.to = lot_x(i)
			kid.goal = {lot = i, p = p}
			look = false
		return true
	if not two and kid.ride == "" and absf(kid.x - lot_x(i)) > 230:
		kid.to = lot_x(i) + (150.0 if kid.x > lot_x(i) else -150.0)
		look = false
	play(id, i, w, p)
	return true

func hammer(i: int, id: String) -> void:
	var last := Town.hammer(id)
	work = Town.work()
	var n: int = Town.TAPS if last else work[id]
	Sound.play("knock", 0.9 + n * 0.05)
	toy(id).a = 1.0
	Act.buzz(14)
	burst(Vector2(lot_x(i), G - n * 34), 8, 0.6)
	life.hammered(lot_x(i), last)
	if not last:
		Sound.say(["n_%d" % n])
		return
	refresh()
	Sound.play("win")
	Sound.say(["tw_built", "tb_" + ("house" if id.begins_with("house") else id)])
	for q in 5: burst(Vector2(lot_x(i) + (q - 2) * 90, G - 260), 20, 1.0)
	for w in kids: w.hop = 1.0
	# Work and block games can be asked for from now on
	wishes = Help.waiting()
	if flow: get_tree().create_timer(3.6).timeout.connect(next_wish)
	build.call_deferred()

# ---------------------------------------------------------------- the toys
func sound_file(path: String) -> void:
	horn.stream = load("res://siren/audio/" + path)
	horn.play()

func play(id: String, i: int, w: int, p: Vector2) -> void:
	var q := toy(id)
	var kid: Dictionary = kids[w]
	var x := lot_x(i)
	if id.begins_with("house"):
		q.on = not q.on
		Sound.play("ding", 1.3 if q.on else 1.0)
		if q.on: Sound.say(["tw_home"])
		return
	match id:
		"ice":
			if kid.treat >= 5: return
			kid.treat += 1
			kid.eat = 2.6
			Sound.play("pop", 0.9 + kid.treat * 0.1)
			Sound.say(["n_%d" % kid.treat])
		"pond":
			q.list.append({x = clampf(p.x, x - 170, x + 170), t = 0.0})
			if q.list.size() > 5: q.list.pop_front()
			q.v = 1.0
			Sound.play("splash", rng.randf_range(1.0, 1.4))
			Sound.play("quack", rng.randf_range(0.85, 1.25))
		"fire", "wheel", "rocket", "play":
			if kid.ride != "" or w in q.riders: return
			# A ride takes up to two, and only before it sets off
			if q.on and (q.t > (4.6 if id == "rocket" else 0.7) or q.riders.size() >= 2):
				Sound.play("ding", 1.5)
				return
			if not q.on:
				q.on = true
				q.t = 0.0
				q.n = -1
				if id == "fire": sound_file("sirens/fire_truck%d.wav" % (rng.randi() % 3))
				elif id == "wheel": Sound.play("ding", 1.2)
			q.riders.append(w)
			kid.ride = id
			kid.goal = {}
			kid.to = kid.x
		"tower":
			if q.v > 0 or q.n >= Town.BLOCKS or q.list.any(func(b): return b.y > 0): return
			q.list.append({c = rng.randi() % 4, off = sin(t * 1.4) * 11.0, y = 1.0})
			q.n += 1
			Sound.play("whoosh", 1.3)
			Sound.say(["n_%d" % q.n])
		"bakery":
			q.v = 1.0
			Sound.play("chomp" if rng.randf() < 0.3 else "ding", 1.1)
		"post":
			q.v = 1.0
			Sound.play("whoosh", 1.4)
		"school":
			q.v = 1.0
			Sound.play("ding", 0.75)
			get_tree().create_timer(0.35).timeout.connect(func(): if is_inside_tree(): Sound.play("ding", 0.6))
		"library":
			q.v = 1.0
			Sound.play("sparkle")
		"shop":
			q.v = 1.0
			Sound.play("coin")
		"clock":
			var h: int = Time.get_time_dict_from_system().hour % 12
			q.n = 12 if h == 0 else h
			q.t = 0.0
			q.a = 0.0
		"band":
			for b in 8: if bar(i, b).has_point(p):
				note_of(q, b)
				q.on = false
				return
			# Anywhere else, and the stage plays a tune by itself
			q.on = not q.on
			q.n = 0
			q.t = 0.0

func bar(i: int, b: int) -> Rect2:
	var h := 150.0 - b * 11
	return Rect2(lot_x(i) - 168 + b * 43, G - 24 - h, 38, h)

func note_of(q: Dictionary, b: int) -> void:
	Sound.play("ding", pow(2.0, STEPS[b] / 12.0))
	q.list = q.list.filter(func(v): return v.b != b) + [{b = b, t = 1.0}]
	for w in kids + pals: if w.hop <= 0 and w.get("ride", "") == "": w.hop = 0.6

func finish(id: String, i: int) -> void:
	var q := toy(id)
	q.on = false
	for w in q.riders:
		kids[w].ride = ""
		kids[w].x = lot_x(i) + 60.0 * q.riders.find(w) + (140.0 if id == "play" else 0.0)
		kids[w].to = kids[w].x
		kids[w].hop = 1.0
	q.riders = []

func tick_toys(d: float) -> void:
	for i in lots.size():
		var id: String = lots[i]
		if id == "" or not toys.has(id): continue
		var q: Dictionary = toys[id]
		var x := lot_x(i)
		q.a = maxf(0, q.a - d * 3) if id != "wheel" else q.a
		match id:
			"ice", "clock": pass
			_: q.v = maxf(0, q.v - d * 0.8) if id != "wheel" else q.v
		match id:
			"pond":
				for b in q.list: b.t += d
				q.list = q.list.filter(func(b): return b.t < 5)
			"fire":
				if not q.on: continue
				q.t += d
				for n in q.riders.size():
					var w: Dictionary = kids[q.riders[n]]
					var c := truck(i)
					w.at = c.at + Vector2((-30 + n * 62) * c.dir, -84 if q.t > 0.4 else -40)
					w.x = c.at.x
				if q.t > 8.2: finish(id, i)
			"wheel":
				if q.on: q.t += d
				q.v = move_toward(q.v, 1.0 if q.on and q.t < 8.5 else 0.06, d * 0.7)
				q.a += q.v * d
				for n in q.riders.size():
					var w: Dictionary = kids[q.riders[n]]
					w.at = hub(i) + Vector2.from_angle(q.a + PI / 2 + n * PI) * 168 + Vector2(0, 62)
					w.x = x
				# Everybody gets off at the bottom
				if q.on and q.t > 8.5 and (absf(wrapf(q.a, -PI, PI)) < 0.12 or q.t > 14): finish(id, i)
			"rocket":
				if not q.on: continue
				q.t += d
				var n := 5 - int(q.t)
				if n != q.n and n >= 1:
					q.n = n
					Sound.say(["n_%d" % n])
				elif q.t >= 5 and q.n > 0:
					q.n = 0
					Sound.play("whoosh", 0.6)
					Sound.play("bong", 0.5)
					Sound.say(["tw_blast"])
				for r in q.riders.size():
					var w: Dictionary = kids[q.riders[r]]
					w.at = nose(i) + Vector2(-16 + 32 * r if q.riders.size() > 1 else 0, 214)
					w.x = x
				if q.t > 5 and q.t < 6.6 and not Art.calm(): burst(nose(i) + Vector2(0, 330), 3, 0.7)
				if q.t > 12: finish(id, i)
			"play":
				if not q.on: continue
				q.t += d
				for n in q.riders.size():
					var w: Dictionary = kids[q.riders[n]]
					var f: float = q.t - n * 0.8
					w.at = slide(i, f)
					w.x = x
				if q.t > 1.5 and q.n < 0:
					q.n = 0
					sound_file("horns/15_slide_whistle_up.wav")
				if q.t > 3.0 + (q.riders.size() - 1) * 0.8: finish(id, i)
			"tower":
				for b in q.list: if b.y > 0:
					b.y = maxf(0, b.y - d * 1.9)
					if b.y == 0:
						Sound.play("thud", 1.2)
						q.a = 1.0
						if q.n >= Town.BLOCKS:
							q.v = 2.2
							Sound.play("win")
							Sound.say(["tw_tall"])
							Town.set_("towers", Town.get_("towers", 0) + 1)
							for n in 4: burst(Vector2(x + (n - 1.5) * 90, G - 330), 18, 1.0)
				if q.n >= Town.BLOCKS and q.v <= 0 and q.list.all(func(b): return b.y == 0):
					for b in q.list.size(): burst(Vector2(x + 40, G - 20 - b * 30), 5, 0.9, [["c4472d", "2f5d8a", "e9b23b", "4e7f4b"][q.list[b].c]])
					Sound.play("trade", 0.7)
					Sound.play("thud", 0.7)
					q.list = []
					q.n = 0
			"clock":
				if q.n > 0:
					q.t += d
					if q.t > 0.05:
						q.t = -1.0
						q.n -= 1
						q.a = 1.0
						q.v += 1
						Sound.play("bong")
						Sound.say(["n_%d" % int(q.v)])
				elif q.v > 0:
					q.t += d
					if q.t > 0.4: q.v = 0
			"band":
				for b in q.list: b.t -= d * 2.4
				q.list = q.list.filter(func(b): return b.t > 0)
				if q.on:
					q.t += d
					if q.t > 0:
						note_of(q, TUNE[q.n])
						q.t = -0.42 if q.n % 7 != 6 else -0.84
						q.n += 1
						if q.n >= TUNE.size(): q.on = false

# ---- where the moving parts are
func truck(i: int) -> Dictionary:
	var f := clampf((toy("fire").t - 0.8) / 7.0, 0, 1)
	var out := sin(f * PI)
	var x := lot_x(i) - 82 + out * 900
	return {at = Vector2(x, lerpf(G + 10, ROAD - 8, clampf(out * 5, 0, 1))), dir = 1 if f < 0.5 else -1, f = f}

func hub(i: int) -> Vector2: return Vector2(lot_x(i), G - 240)

func nose(i: int) -> Vector2:
	var q := toy("rocket")
	var up := 0.0
	if q.on and q.t > 5:
		var f: float = q.t - 5
		up = 900.0 * f * f * 0.55 if f < 2.0 else maxf(0, 1900 - (f - 3.2) * 520) if f > 3.2 else 2000.0
	return Vector2(lot_x(i) + 36, G - 334 - up)

func slide(i: int, f: float) -> Vector2:
	var o := Vector2(lot_x(i) - 560 * 0.43, G + 14 - 400 * 0.86)
	var road := [[0.0, Vector2(74, 392)], [1.1, Vector2(76, 110)], [1.4, Vector2(128, 104)], [1.7, Vector2(166, 138)], [1.95, Vector2(206, 214)], [2.2, Vector2(246, 294)], [2.45, Vector2(286, 344)], [2.7, Vector2(340, 372)], [3.0, Vector2(380, 392)]]
	for n in road.size() - 1:
		if f <= road[n + 1][0]: return o + (road[n][1] as Vector2).lerp(road[n + 1][1], clampf((f - road[n][0]) / (road[n + 1][0] - road[n][0]), 0, 1)) * 0.86
	return o + road[-1][1] * 0.86

# ---------------------------------------------------------------- small things on the grass
func tray(i: int) -> Rect2:
	var n := shown().size() + 1 + int(leaves() > 1)
	var w := minf(96, (size.x - 60) / n - 6)
	return Rect2(size.x / 2 + (i - n / 2.0) * (w + 6) + 3, size.y - 112, w, 96)

const SHELF := 12
func leaves() -> int: return (Town.shelf().size() - 1) / SHELF + 1
func shown() -> Array: return Town.shelf().slice(leaf * SHELF, (leaf + 1) * SHELF)

func deco_y(i: int) -> float: return G + 12 + (i % 3) * 5

func grab(p: Vector2) -> void:
	if leaves() > 1 and tray(shown().size() + 1).has_point(p):
		leaf = (leaf + 1) % leaves()
		Sound.play("tap")
		return
	for i in shown().size(): if tray(i).has_point(p):
		if pot < Town.DECO_COST or deco.size() >= Town.MOST_DECO:
			Sound.play("bump")
			Sound.say(["tw_more" if pot < Town.DECO_COST else "tw_full"])
			return
		carry = {what = shown()[i], at = p, from = -1}
		Sound.play("pop")
		return
	var w := world_of(p)
	for i in range(deco.size() - 1, -1, -1):
		var h: float = Town.DECO[deco[i][0]][1]
		if absf(w.x - deco[i][1]) < maxf(34, h * 0.42) and w.y > deco_y(i) - h - 8 and w.y < deco_y(i) + 14:
			carry = {what = deco[i][0], at = p, from = i}
			Sound.play("pop", 0.9)
			return

func let_go(p: Vector2) -> void:
	var c := carry
	carry = {}
	var x := clampf(world_of(p).x, WEST + 60, land() - 60)
	var down := p.y > size.y - 118
	if c.from >= 0:
		if down:
			Town.take_back(c.from)
			Sound.play("minus")
		else:
			Town.shift(c.from, x)
			Sound.play("thud", 1.3)
	elif not down and Town.place(c.what, x):
		Sound.play("thud", 1.3)
		burst(Vector2(x, G), 6, 0.4)
	refresh()

# ---------------------------------------------------------------- time
func together() -> void:
	var a: Dictionary = kids[walkers()[0]]
	var b: Dictionary = kids[walkers()[1]]
	look = false
	if absf(a.x - b.x) > wide() - 260: b.x = clampf(a.x + 130, WEST + 90, land() - 90)
	b.to = b.x
	a.to = a.x
	b.goal = {}
	Sound.say(["tw_two"])

func burst(p: Vector2, n: int, power := 1.0, colors: Array = []) -> void:
	if Art.calm(): return
	if bits.size() > 300: bits = bits.slice(120)
	var pool: Array = colors if colors.size() else Art.SCRAPS
	for i in n: bits.append({p = p, v = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(80, 320) * power - Vector2(0, 220 * power), c = Color(pool[rng.randi() % pool.size()]), r = rng.randf_range(5, 11)})

func _process(d: float) -> void:
	d = minf(d, 0.1)
	t += d
	for b in bits:
		b.v.y += 900 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.p.y < 760)
	tick_toys(d)
	tick_fest(d)
	if state in ["walk", "deco"]:
		move_kids(d)
		life.tick(d)
	drive(d)
	if thanks.size(): tick_thanks(d)
	# The picture follows the child, or the middle of two
	var aim: float = kids[lead].x
	if two: aim = (kids[walkers()[0]].x + kids[walkers()[1]].x) / 2
	if not look: cam = lerpf(cam, clampf(aim - wide() / 2, WEST, maxf(WEST, land() - wide())), 1 - pow(0.02, d))
	if door:
		var id: String = lots[lot_at(kids[lead].x)]
		var near := absf(kids[lead].x - lot_x(lot_at(kids[lead].x))) < 235
		var fair := at_fair()
		var show: bool = fair and app != null or id != "" and near and not work.has(id) and Town.KINDS[id][4] != "" and kids[lead].ride == "" and (app != null or Town.KINDS[id][4] == "room")
		if show != door.visible: door.visible = show
		if fair: id = ""
		var both: bool = show and id == "fire"
		if both != labor.visible:
			labor.visible = both
			door.position.x = size.x / 2 - (310 if both else 150)
		var says := "Work" if show and id != "" and Town.KINDS[id][4] == "work" else "Go in"
		if says != door.label:
			door.label = says
			door.icon_name = "star" if says == "Work" else "next"
			door.color = Color("2f5d8a") if says == "Work" else Color("c4472d")
			door.queue_redraw()
	world.queue_redraw()
	glow.queue_redraw()
	over.queue_redraw()
	world.self_modulate = Color(0.6, 0.64, 0.92) if dark() else Color.WHITE

func move_kids(d: float) -> void:
	var mine := walkers()
	for i in kids.size():
		var w: Dictionary = kids[i]
		w.hop = maxf(0, w.hop - d * 2.0)
		if w.get("eat", 0.0) > 0:
			w.eat -= d
			if w.eat <= 0:
				Sound.play("chomp")
				if w.treat >= 4: get_tree().create_timer(0.5).timeout.connect(func(): if is_inside_tree(): Sound.play("burp"))
				w.treat = 0
				w.hop = 1.0
		if w.ride != "": continue
		var way := 0.0
		var by_key := key_way(i)
		if by_key != 0 and not two:
			w.x = clampf(w.x + by_key * 380 * d, WEST + 90, land() - 90)
			w.to = w.x
			w.goal = {}
			way = by_key
			look = false
		elif two and i in mine:
			way += by_key
			for h in held.values(): if h.size() and mine[h[0]] == i and h[1] < 2: way += -1.0 if h[1] == 0 else 1.0
			if way != 0:
				var x := clampf(w.x + way * 330 * d, WEST + 90, land() - 90)
				var other: Dictionary = kids[mine[1] if i == mine[0] else mine[0]]
				if absf(x - other.x) < wide() - 220 or absf(x - other.x) < absf(w.x - other.x): w.x = x
			w.to = w.x
		else:
			if i != lead or two:
				# Nobody is steering this one, so it wanders around near the others
				w.idle -= d
				if w.idle < 0:
					w.idle = rng.randf_range(4, 9)
					w.to = clampf(kids[lead].x + rng.randf_range(-420, 420), WEST + 90, land() - 90)
			var speed := 420.0 if i == lead else 150.0
			if absf(w.to - w.x) > 4:
				way = signf(w.to - w.x)
				w.x = move_toward(w.x, w.to, speed * d)
			elif not w.goal.is_empty():
				var g: Dictionary = w.goal
				w.goal = {}
				use(g.lot, i, g.p)
		if way != 0: w.dir = int(signf(way))
		w.phase += d * (11 if way != 0 else 3)
		w.air = w.hop > 0
		w.going = way != 0

## Trucks from Siren City drive by now and then.
func drive(d: float) -> void:
	next_car -= d
	if next_car < 0 and Town.built().size() and not toy("fire").on:
		next_car = rng.randf_range(9, 18)
		var way := 1 if rng.randf() < 0.5 else -1
		cars.append({pic = CARS[rng.randi() % CARS.size()], x = cam - 200 if way > 0 else cam + wide() + 200, dir = way, v = rng.randf_range(190, 300), hop = 0.0})
	for c in cars:
		c.x += c.dir * c.v * d
		if c.get("proud", false) and c.hop <= 0: c.hop = 1.0
		c.hop = maxf(0, c.hop - d * 2.4)
	cars = cars.filter(func(c): return c.x > WEST - 400 and c.x < land() + 1200 and absf(c.x - cam - wide() / 2) < wide() + 700)

# ---------------------------------------------------------------- the picture
## A town picture standing on the point (x, base). part is how much of it is up so far.
func put(pic: String, x: float, base: float, s: float, part := 1.0, tilt := 0.0) -> void:
	var tx := Art.pic(pic)
	var z := tx.get_size()
	if tilt != 0:
		world.draw_set_transform(Vector2(x, base), tilt)
		world.draw_texture_rect(tx, Rect2(Vector2(-z.x / 2, -z.y) * s, z * s), false)
		world.draw_set_transform(Vector2.ZERO)
		return
	var h := z.y * part
	world.draw_texture_rect_region(tx, Rect2(x - z.x * s / 2, base - h * s, z.x * s, h * s), Rect2(0, z.y - h, z.x, h))

func paint() -> void:
	var w := wide()
	if dark() and not Save.on("contrast", false): night_sky(w)
	else: Art.scenery(world, Vector2(w, 720), cam + 4096, Season.world(), G)
	if Season.now() == "winter": world.draw_rect(Rect2(0, G - 2, w, 30), Color("eef3f5"))
	# Pavement and road
	world.draw_rect(Rect2(0, G + 24, w, 56), Color("d3c8b0"))
	world.draw_rect(Rect2(0, G + 24, w, 7), Color("efe6d0"))
	world.draw_rect(Rect2(0, G + 76, w, 8), Color("a89c84"))
	world.draw_rect(Rect2(0, G + 84, w, 78), Color("59606e"))
	world.draw_rect(Rect2(0, G + 162, w, 40), Color({winter = "e6edf0", spring = "6f9a55", summer = "4e7f4b", fall = "a8873f"}[Season.now()]))
	var x := -fposmod(cam, 120)
	while x < w:
		world.draw_line(Vector2(x, G + 30), Vector2(x - 8, G + 76), Color("b8ad95"), 3)
		world.draw_rect(Rect2(x + 20, G + 120, 58, 8), Color("f3e2bd"))
		x += 120
	paint_fest()
	paint_season()
	welcome()
	paint_stall()
	for i in Town.open_lots():
		if absf(sx(lot_x(i)) - w / 2) < w / 2 + 320: paint_lot(i)
	for i in deco.size():
		if not carry.is_empty() and carry.from == i: continue
		var q: Array = Town.DECO[deco[i][0]]
		if absf(sx(deco[i][1]) - w / 2) < w / 2 + 120: Act.stand(world, q[0], Vector2(sx(deco[i][1]), deco_y(i)), q[1])
	if not carry.is_empty():
		var q: Array = Town.DECO[carry.what]
		var p := world_of(carry.at)
		if carry.at.y < size.y - 118:
			Art.shadow(world, Vector2(sx(p.x), G + 14), q[1] * 0.7)
			Act.stand(world, q[0], Vector2(sx(p.x), minf(p.y + q[1] / 2, G + 14)), q[1])
	var all: Array = pals + kids
	all.sort_custom(func(a, b): return a.get("y", 0) < b.get("y", 0))
	for i in wishes.size(): paint_wish(i)
	for q in all: if q.get("ride", "") == "" and q.get("inside", 0.0) <= 0: walker(q)
	for q in pals: if q.inside <= 0: life.paint(q)
	if thanks.size(): paint_thanks()
	for c in cars:
		var tx := Fam.pic("res://siren/art/%s.png" % c.pic)
		vehicle(tx, Vector2(sx(c.x), ROAD - 8 - sin(c.hop * PI) * 26), 96, c.dir)
	ride_truck()
	for b in bits: Art._scrap(world, Vector2(sx(b.p.x), b.p.y), b.p.y * 0.02 + b.r, b.r * 0.8, b.c)

## The same hills after bedtime, with a moon and stars.
func night_sky(w: float) -> void:
	world.draw_rect(Rect2(0, 0, w, 720), Color("5b6cae"))
	for i in 26: world.draw_colored_polygon(Btn.star(Vector2(fposmod(i * 173.0, w), 30 + fposmod(i * 97.0, 260)), 4 + (0.0 if Art.calm() else 3 * absf(sin(t * 1.2 + i))) + i % 3, 0.4, 4), Color("ffeeb0"))
	Act.pin(world, "e_moon", Vector2(w * 0.76, 170), 130, 0.0, Color(1.5, 1.45, 1.3))
	Art._strip(world, Season.world() + "_far", 4096 + cam * 0.1, G + 6, w)
	Art._strip(world, Season.world() + "_mid", 4096 + cam * 0.32, G + 6, w)
	Art._strip(world, Season.world() + "_near", 4096 + cam, G + 4, w)
	world.draw_rect(Rect2(0, G, w, 200), Color("dfe8ee") if Season.now() == "winter" else Color("4e7f4b"))

func vehicle(tx: Texture2D, foot: Vector2, h: float, dir: int) -> void:
	var z := tx.get_size() * h / tx.get_height()
	Art.shadow(world, foot, z.x * 0.95)
	world.draw_set_transform(foot - Vector2(0, 0.0 if Art.calm() else absf(sin(t * 12)) * 3), 0, Vector2(-dir, 1))
	world.draw_texture_rect(tx, Rect2(Vector2(-z.x / 2, -z.y * 0.95), z), false)
	world.draw_set_transform(Vector2.ZERO)

func welcome() -> void:
	var x := sx(250)
	if x < -400: return
	for s in [-150, 150]: world.draw_rect(Rect2(x + s - 9, G - 176, 18, 196), Color("7a4e2c"))
	Art.panel(world, Rect2(x - 192, G - 236, 384, 128), Color("a8713f"))
	Art.panel(world, Rect2(x - 178, G - 224, 356, 104), Art.CREAM)
	Art.text(world, "Mitchell Fam Town", Vector2(x, G - 190), 38, Color("c4472d"))
	var n := Town.built().size() - work.size()
	Art.text(world, "%d %s" % [n, "building" if n == 1 else "buildings"], Vector2(x, G - 148), 27, Art.INK)

func paint_lot(i: int) -> void:
	var id: String = lots[i]
	var x := sx(lot_x(i))
	var base := G + 14
	if id == "":
		if Town.choices().is_empty(): return
		var cheap: int = Town.cost(Town.choices()[0])
		var can := pot >= cheap
		put("t_plot", x + 92, base + 4, 1.0)
		put("t_sign", x, base + 2, 1.15)
		var beat := 1.0 if Art.calm() or not can else 1.0 + sin(t * 5) * 0.07
		if can: Act.pin(world, "e_hammer", Vector2(x, base - 155), 74 * beat, 0.0 if Art.calm() else sin(t * 5) * 0.16)
		else:
			Art.star(world, Vector2(x - 28, base - 154), 21)
			Art.text(world, str(cheap), Vector2(x + 26, base - 153), 36, Art.INK)
		return
	if work.has(id):
		scaffold(x, base, id)
		return
	paint_kind(id, i, x, base, 1.0)
	# Snow on the roof
	if Season.now() == "winter" and ResourceLoader.exists("res://art/cap_%s.png" % Town.KINDS[id][2].substr(2)): put("cap_" + Town.KINDS[id][2].substr(2), x, base, Town.KINDS[id][3])
	paint_proud(id, x, base)

func scaffold(x: float, base: float, id: String) -> void:
	var n: int = work[id]
	var bump: float = toy(id).a * 6
	var part := (n + 0.0) / Town.TAPS
	put("t_plot", x - 60, base + 2, 1.6)
	put("t_plot", x + 60, base + 2, 1.4)
	if n: put({wheel = "t_wheelbase"}.get(id, Town.KINDS[id][2]), x, base + bump, Town.KINDS[id][3], part)
	for s in [-215, 0, 215]: world.draw_rect(Rect2(x + s - 7, base - 380, 14, 380), Color("8a5a3a", 0.95))
	for r in 3: world.draw_rect(Rect2(x - 225, base - 118 - r * 122, 450, 13), Color("c99a55"))
	var beat := 0.0 if Art.calm() else sin(t * 6) * 0.3
	Act.pin(world, "e_hammer", Vector2(x + 90, base - 190 + bump), 116, beat - bump * 0.08)
	Art.text(world, "%d of %d" % [n, Town.TAPS], Vector2(x - 90, base - 180), 40, Art.INK, 16)

func paint_kind(id: String, i: int, x: float, base: float, _part: float) -> void:
	var s: float = Town.KINDS[id][3]
	var pic: String = Town.KINDS[id][2]
	var q := toy(id)
	if not id in ["pond", "play", "band", "tower", "rocket", "wheel"]: Art.shadow(world, Vector2(x, base), Art.pic(pic).get_width() * s * 1.05)
	if id.begins_with("house"):
		if q.on and not Art.calm():
			for n in 4:
				var f := fposmod(t * 0.35 + n * 0.25, 1)
				world.draw_colored_polygon(Art.snipped(Vector2(x + 95 + sin(f * 5 + n) * 14, base - 420 - f * 80), 9 + f * 16, 10), Color(0.98, 0.95, 0.88, 0.75 * (1 - f)))
		put(pic, x, base, s)
		var n := Save.name_of(int(id.right(1)))
		var plate := Rect2(x - 62, base - 212, 124, 36)
		Art.panel(world, plate, Art.CREAM)
		Art.text(world, n, plate.get_center(), fit(n, 108, 27), Art.INK)
		return
	match id:
		"pond":
			put(pic, x, base + 18, s)
			for n in 3:
				var home := x + (n - 1) * 116 + sin(t * 0.5 + n * 2) * 34
				if q.list.size(): home = lerpf(home, sx(q.list[-1].x) + (n - 1) * 50, 0.75)
				var a: float = lerpf(toy("duck%d" % n).get("x", home), home, 0.05)
				toy("duck%d" % n).x = a
				var up: float = absf(sin(q.v * 9 + n)) * 26 * q.v
				Act.stand(world, "e_duck", Vector2(a, base - 26 + n * 7 - up + (0.0 if Art.calm() else sin(t * 2 + n) * 2)), 62, 0.0, 1.0 if home <= a else -1.0)
			for b in q.list: for r in 2: world.draw_arc(Vector2(sx(b.x), base - 28), (b.t * 26 + r * 14), PI * 0.05, PI * 0.95, 20, Color("dff0ea", maxf(0, 0.8 - b.t * 0.5)), 4, true)
			if q.v > 0.35:
				var f: float = (1 - q.v) / 0.65
				Act.pin(world, "e_fish", Vector2(x - 90 + f * 180, base - 30 - sin(f * PI) * 130), 56, f * 2.4 - 1.2)
		"fire":
			put(pic, x, base, s)
			var open := clampf(q.t * 1.6, 0, 1) * clampf((8.2 - q.t) * 2, 0, 1) if q.on else 0.0
			var c := Rect2(x + (50 - 235) * s, base - (470 - 256) * s, 180 * s, 196 * s)
			if not q.on or truck(i).f <= 0.0:
				var tx := Fam.pic("res://siren/art/fire_truck.png")
				world.draw_set_transform(Vector2(c.get_center().x, c.end.y), 0, Vector2(-1, 1))
				world.draw_texture_rect(tx, Rect2(-68, -112, 136, 112), false)
				world.draw_set_transform(Vector2.ZERO)
			var h: float = c.size.y * (1 - open)
			if h > 4: world.draw_texture_rect_region(Art.pic("t_firedoor"), Rect2(c.position, Vector2(c.size.x, h)), Rect2(0, 210 * open, 196, 210 * (1 - open)))
			Act.pin(world, "t_bell", Vector2(x + (378 - 235) * s, base - (470 - 112) * s), 44, sin(t * 18) * 0.4 if q.on and q.t < 2 else 0.0)
		"school":
			put(pic, x, base, s)
			Act.pin(world, "t_bell", Vector2(x, base - (470 - 84) * s), 50, sin(t * 16) * 0.5 * q.v)
			Art.text(world, "School", Vector2(x, base - (470 - 289) * s), 25, Art.INK)
		"library":
			put(pic, x, base, s)
			if q.v > 0: for n in 5:
				var f := clampf((1 - q.v) * 1.5 - n * 0.1, 0, 1)
				if f > 0 and f < 1: Act.pin(world, "e_book", Vector2(x + (n - 2) * 40 * (1 + f), base - 130 - sin(f * PI) * 240), 52, f * 5 + n)
		"shop":
			put(pic, x, base, s)
			if q.v > 0: Art.star(world, Vector2(x, base - (430 - 142) * s - sin(q.v * PI) * 30), 44 + sin(q.v * PI) * 16)
			for n in 3: Fam.fit(world, Art.pic(["hat_wizard", "hat_crown", "hat_pirate"][n]), Vector2(x + (154 - 215 + (n - 1) * 48) * s, base - (430 - 346) * s), Vector2(42, 60))
		"bakery":
			# Steam from the oven, and a pie that jumps out of the window when somebody taps it
			if not Art.calm(): for n in 4:
				var f := fposmod(t * 0.3 + n * 0.25, 1)
				world.draw_colored_polygon(Art.snipped(Vector2(x + 102 + sin(f * 5 + n) * 12, base - 424 * s - f * 84), 9 + f * 17, 10), Color(0.98, 0.95, 0.88, 0.8 * (1 - f)))
			put(pic, x, base, s)
			if q.v > 0: Act.pin(world, "e_pie", Vector2(x - 56, base - 96 - sin(q.v * PI) * 120), 84, sin(q.v * 9) * 0.2)
		"post":
			put(pic, x, base, s)
			if q.v > 0: for n in 4:
				var f := clampf((1 - q.v) * 1.4 - n * 0.12, 0, 1)
				if f > 0 and f < 1: Act.pin(world, "e_mail", Vector2(x + 118 + f * (40 - n * 90), base - 100 - sin(f * PI) * (180 + n * 26)), 54, f * 4 + n)
		"ice": put(pic, x, base, s)
		"clock":
			put(pic, x, base, s, 1.0, sin(t * 30) * 0.008 * q.a)
			var now := Time.get_time_dict_from_system()
			Art.clock(world, Vector2(x, base - (560 - 160) * s), 66, (now.hour % 12) * 60.0 + now.minute)
		"band": paint_band(i, x, base, s, q)
		"play":
			put(pic, x, base, s)
			var push := 0.16 + (0.5 if q.on else 0.0)
			for n in 2:
				var top := Vector2(x + (420 + n * 82 - 280) * s, base - (400 - 76) * s)
				var a := 0.0 if Art.calm() else sin(t * 2.6 + n * 1.3) * push
				var seat := top + Vector2(sin(a), cos(a)) * 212
				for r in [-26, 26]: world.draw_line(top + Vector2(r, 0), seat + Vector2(r, 0), Color("3b3a48"), 4, true)
				Act.pin(world, "t_seat", seat, 74, -a)
			for n in q.riders: walker(kids[n], kids[n].at - Vector2(cam, 0), 84)
		"tower":
			put(pic, x, base, s)
			var wob: float = sin(t * 7) * 0.05 * minf(1, q.v) if q.n >= Town.BLOCKS else sin(t * 20) * 0.012 * q.a
			var foot := Vector2(x + 40, base - 20)
			var swing := sin(t * 1.4) * 11.0
			var arm := base - 434 * s
			world.draw_line(Vector2(x + 40 + swing, arm), Vector2(x + 40 + swing, arm + 26), Color("3b3a48"), 5, true)
			for n in q.list.size():
				var b: Dictionary = q.list[n]
				var y: float = lerpf(foot.y - (n + 1) * 30, arm + 28, b.y * b.y)
				var r := Rect2(foot.x + b.off + wob * n * n * 6 - 26, y, 52, 32)
				world.draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0.13, 0.09, 0.12, 0.22))
				world.draw_texture_rect(Fam.pic("res://blocky/assets/art/block_%d.png" % b.c), r, false)
			Art.text(world, str(q.n), Vector2(x - 96, base - 200), 54, Art.INK, 16)
		"wheel":
			var c := hub(i) - Vector2(cam, 0)
			put("t_wheelbase", x, base, s)
			var tx := Art.pic("t_wheel")
			world.draw_set_transform(c, q.a)
			world.draw_texture_rect(tx, Rect2(-tx.get_size() * s / 2, tx.get_size() * s), false)
			world.draw_set_transform(Vector2.ZERO)
			for n in 8:
				var p := c + Vector2.from_angle(q.a + PI / 2 + n * TAU / 8) * 168
				var who: int = q.riders[0] if n == 0 and q.riders.size() else q.riders[1] if n == 4 and q.riders.size() > 1 else -1
				if who >= 0: walker(kids[who], p + Vector2(0, 58), 70)
				elif n % 2 == 1: Fam.fit(world, Fam.rider(["meadow", "town", "snow", "candy"][n / 2]), p + Vector2(0, 26), Vector2(50, 50))
				world.draw_texture_rect(Art.pic("t_car"), Rect2(p.x - 41, p.y, 82, 78), false)
		"rocket":
			put("t_pad", x - 10, base, s)
			var p := nose(i) - Vector2(cam, 0)
			var flying: bool = q.on and q.t > 5
			if flying and q.t < 8:
				for n in 3: world.draw_colored_polygon(PackedVector2Array([p + Vector2(-30 + n * 8, 320), p + Vector2(30 - n * 8, 320), p + Vector2(sin(t * 40 + n) * 6, 320 + 130 - n * 34)]), Color(["c4472d", "e07a2f", "e9b23b"][n]))
			if flying and q.t > 8.2 and q.t < 11.9:
				# It comes home under a parachute
				var top := p + Vector2(0, -120)
				for r in [-90, -30, 30, 90]: world.draw_line(top + Vector2(r, 20), p + Vector2(0, 20), Color("3b3a48"), 3, true)
				for n in 6: world.draw_colored_polygon(PackedVector2Array([top + Vector2(-110 + n * 36.6, 24), top + Vector2(-110 + (n + 1) * 36.6, 24), top + Vector2(-80 + (n + 1) * 26.6, -50), top + Vector2(-80 + n * 26.6, -50)]), Color("c4472d" if n % 2 else "fbf3e0"))
			var tx := Art.pic("t_rocket")
			var shake := sin(t * 50) * 2.5 if q.on and q.t > 3.5 and q.t < 6 and not Art.calm() else 0.0
			world.draw_texture_rect(tx, Rect2(p.x - 86 + shake, p.y, 172, 327), false)
			if q.riders.size(): for n in q.riders.size():
				var f: int = kids[q.riders[n]].face
				Art.number(world, f, p + Vector2((n - (q.riders.size() - 1) / 2.0) * 20 + shake, 145), 32)
			if q.on and q.t < 5: Art.text(world, str(maxi(1, 5 - int(q.t))), Vector2(x - 150, base - 240), 110, Art.INK, 16)
		_: put(pic, x, base, s)      # whatever is new still stands there

func paint_band(i: int, x: float, base: float, s: float, q: Dictionary) -> void:
	put("t_band", x, base, s)
	world.draw_rect(Rect2(x - 180, G - 92, 360, 12), Color("7a4e2c"))
	world.draw_rect(Rect2(x - 180, G - 60, 360, 12), Color("7a4e2c"))
	for b in 8:
		var r := bar(i, b)
		r.position.x -= cam
		var hit := 0.0
		for v in q.list: if v.b == b: hit = v.t
		r = r.grow(hit * 4)
		Art.panel(world, r, Color(BARS[b]).lightened(hit * 0.35))
		for y in [18, r.size.y - 18]: world.draw_circle(r.position + Vector2(r.size.x / 2, y), 5, Art.CREAM, true, -1, true)

func walker(w: Dictionary, at := Vector2.INF, h := 96.0) -> void:
	var up := sin(clampf(w.hop, 0, 1) * PI) * 44
	var foot := Vector2(sx(w.x), WALK + w.get("y", 0)) if at == Vector2.INF else at
	if at == Vector2.INF: Art.shadow(world, foot, 96 - up * 0.6)
	if w.pic != "":
		var tx := Fam.pic(w.pic)
		var z: Vector2 = tx.get_size() * w.get("small", 88.0) / tx.get_height()
		var bob := 0.0 if Art.calm() else absf(sin(w.phase)) * 6
		world.draw_set_transform(foot - Vector2(0, up + bob), 0, Vector2(w.dir, 1))
		world.draw_texture_rect(tx, Rect2(Vector2(-z.x / 2, -z.y * 0.97), z), false)
		world.draw_set_transform(Vector2.ZERO)
		return
	Art.outfit = w.wear
	Art.runner(world, "num", w.face, foot - Vector2(0, up), h, w.phase, w.hop > 0.05, w.hop > 0.05 or w.ride != "")
	Art.outfit = {}
	if w.treat > 0:
		var c := foot + Vector2(62 * w.dir, -70 - up)
		world.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(13, 0), c + Vector2(0, 40)]), Color("d99a4a"))
		for n in w.treat: world.draw_colored_polygon(Art.snipped(c - Vector2(0, 8 + n * 21), 17, 14), Color(["e4848e", "fbf3e0", "8a5a3a", "9ccf9a", "e9b23b"][n]))

func ride_truck() -> void:
	var i := lots.find("fire")
	if i < 0 or not toy("fire").on: return
	var c := truck(i)
	if c.f <= 0: return
	var p: Vector2 = c.at - Vector2(cam, 0)
	for n in toy("fire").riders.size(): walker(kids[toy("fire").riders[n]], p + Vector2((-34 + n * 60) * c.dir, -92), 78)
	vehicle(Fam.pic("res://siren/art/fire_truck.png"), p, 126, c.dir)
	if int(t * 6) % 2: world.draw_circle(p + Vector2(46 * c.dir, -112), 10, Color("8fc0ff"), true, -1, true)

## What shines after dark is drawn on a layer of its own, so the night does not dim it.
func paint_glow() -> void:
	var night := dark()
	paint_rockets()
	if night and fest != "" and Season.PARTIES[fest][4] == "bulbs": paint_bulbs()
	for i in Town.open_lots():
		var id: String = lots[i]
		if id == "" or work.has(id): continue
		var home := id.begins_with("house")
		if not (night or home and toy(id).on): continue
		var tx := Art.pic(Town.KINDS[id][2])
		var s: float = Town.KINDS[id][3]
		var o := Vector2(sx(lot_x(i)) - tx.get_width() * s / 2, G + 14 - tx.get_height() * s)
		for r in PANES.get("house" if home else id, []):
			var a := Rect2(o + Vector2(r[0], r[1]) * s, Vector2(r[2], r[3]) * s)
			glow.draw_rect(a, Color("f6d06a", 0.88))
			glow.draw_line(Vector2(a.get_center().x, a.position.y), Vector2(a.get_center().x, a.end.y), Color("b98230"), 4)
			glow.draw_line(Vector2(a.position.x, a.get_center().y), Vector2(a.end.x, a.get_center().y), Color("b98230"), 4)
	for i in deco.size(): if night and Town.DECO[deco[i][0]][0] == "t_lamp" and not (not carry.is_empty() and carry.from == i):
		var p := Vector2(sx(deco[i][1]), deco_y(i) - 152)
		for r in 3: glow.draw_circle(p, 22 + r * 22, Color(0.98, 0.84, 0.45, 0.2), true, -1, true)

## The lights over the street shine after dark.
func paint_bulbs() -> void:
	var p: Array = Season.PARTIES[fest]
	var from := floori(cam / 300.0)
	for i in range(from, from + int(wide() / 300.0) + 2):
		var a := Vector2(sx(i * 300.0), 150 + (i % 2) * 22)
		var b := Vector2(sx((i + 1) * 300.0), 150 + (absi(i + 1) % 2) * 22)
		for q in range(2, 11, 2):
			var at := a.lerp(b, q / 10.0) + Vector2(0, sin(q / 10.0 * PI) * 46 + 14)
			var c := Color(p[5][posmod(i * 10 + q, p[5].size())]).lightened(0.25)
			var on := 1.0 if Art.calm() else 0.65 + 0.35 * sin(t * 2.4 + q + i)
			glow.draw_circle(at, 26, Color(c, 0.2 * on), true, -1, true)
			glow.draw_circle(at, 10, c, true, -1, true)

func paint_over() -> void:
	# The family's stars
	var r := Rect2(256, 28, 200, 76)
	if state in ["wish", "gift", "age"]: return paint_card()
	if state != "pick":
		Art.panel(over, r, Art.CREAM)
		Art.star(over, r.position + Vector2(44, 38), 24)
		Art.text(over, str(pot), r.position + Vector2(126, 38), fit(str(pot), 120, 40), Art.INK)
	if state == "pick":
		Art.text(over, "What should we build?", Vector2(size.x / 2, 66), 52, Art.INK, 16)
		Art.panel(over, Rect2(size.x / 2 - 105, 128, 210, 72), Art.CREAM)
		Art.star(over, Vector2(size.x / 2 - 61, 164), 23)
		Art.text(over, str(pot), Vector2(size.x / 2 + 21, 164), fit(str(pot), 120, 40), Art.INK)
	if state == "walk": paint_jar()
	if thanks.get("party", false): paint_party()
	if state == "deco":
		var n := shown().size()
		over.draw_rect(Rect2(0, size.y - 122, size.x, 122), Color("7a4e2c"))
		over.draw_rect(Rect2(0, size.y - 122, size.x, 8), Color("a8713f"))
		for i in n:
			var c := tray(i)
			Art.panel(over, c, Art.CREAM if pot >= Town.DECO_COST else Color("c9bfa8"))
			Fam.fit(over, Art.pic(Town.DECO[shown()[i]][0]), c.get_center() - Vector2(0, 8), Vector2(c.size.x - 18, 66))
		var bin := tray(n)
		Art.panel(over, bin, Color("8d867b"))
		Fam.fit(over, Art.pic("k_bin"), bin.get_center(), Vector2(bin.size.x - 20, 60))
		if leaves() > 1:
			var m := tray(n + 1)
			Art.panel(over, m, Color("2f5d8a"))
			over.draw_colored_polygon(PackedVector2Array([m.get_center() + Vector2(20, -4), m.get_center() + Vector2(-14, -28), m.get_center() + Vector2(-14, 20)]), Art.CREAM)
		Art.star(over, Vector2(486, 66), 15)
		Art.text(over, "%d each" % Town.DECO_COST, Vector2(556, 66), 27, Art.INK, 16)
		if not carry.is_empty() and carry.at.y >= size.y - 118: Fam.fit(over, Art.pic(Town.DECO[carry.what][0]), carry.at, Vector2(100, 100))
	if two and state == "walk":
		for w in 2:
			var kid: Dictionary = kids[walkers()[w]]
			for i in 3:
				var c := pad(w, i)
				var on := held.values().any(func(h): return h.size() and h[0] == w and h[1] == i)
				Art.panel(over, c, Color(["2a7f7a", "d9692a"][w]).lightened(0.25 if on else 0.0))
				var m := c.get_center()
				if i < 2:
					var s := -1 if i == 0 else 1
					over.draw_colored_polygon(PackedVector2Array([m + Vector2(s * 26, 0), m + Vector2(-s * 16, -28), m + Vector2(-s * 16, 28)]), Art.CREAM)
				else: Art.star(over, m, 32)
			var mid := pad(w, 0).position + Vector2(168, -46)
			Art.number(over, kid.face, mid + Vector2(0, 30), 56)
