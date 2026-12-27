extends Control
## Inside a house. Everything can be tapped, and children, food and balls can be picked up by more than one finger at once.
const Fam := preload("res://scripts/Fam.gd")
const Act := preload("res://scripts/Act.gd")
const TownView := preload("res://scripts/TownView.gd")
var FLOOR := 640.0           # lower on a tall screen
const WALLS := ["e6cfa0", "a9cfc8", "e4b7b0", "b9cf9a", "b6bfe0", "f0b98a"]
const FOOD := ["e_apple", "e_banana", "e_cookie", "e_pizza", "e_carrot", "e_grapes", "e_cheese", "e_cupcake", "e_strawberry", "e_pancake"]
const TOYS := ["e_ball", "e_soccer", "e_basketball", "e_teddy", "e_yoyo", "e_dino"]
const SHOWS := [["e_duck", "2f6f8f"], ["e_firetruck", "8a5a3a"], ["e_rocket", "2b2f55"], ["e_dinosaur", "4e7f4b"], ["e_fish", "2a7f7a"]]
var main
var app
var house := 1
var t := 0.0
var k := 1.0
var kids: Array = []         # {who, face, wear, p, v, held, sit, naps}
var things: Array = []       # food and toys: {pic, food, p, v, held, turn}
var soap := Soapy.new()        # what floats out of the tub
var bars := {}
var open := false            # the fridge
var show_n := 0              # 0 is off
var dim := false
var sky := 0                 # sun, rain, snow
var cat := {x = 700.0, to = 500.0, idle = 2.0, dir = 1, hop = 0.0}
var fingers := {}            # finger -> {what, from, moved, last, at}
var world := Control.new()
var horn := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	add_child(horn)
	horn.volume_db = -8
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world)
	world.draw.connect(paint)
	fit()
	var ids := Save.players()
	# The one who lives here comes first
	ids.erase(house)
	ids.push_front(house)
	for i in ids.size():
		var c := Save.file_of(ids[i])
		var wear := {}
		for s in ["hat", "face", "back", "shoes", "trail"]: wear[s] = c.get_value("shop", "wear_" + s, "")
		kids.append({who = ids[i], face = Save.face(ids[i]), wear = wear, p = Vector2(mid() - 90 + i * 110, FLOOR), v = Vector2.ZERO, held = false, sit = "", hops = 0, phase = i * 1.3, fun = 0.0})
	resized.connect(build)
	build()
	Sound.tune("candy")
	Sound.say(["tw_room"])

func fit() -> void:
	# Everything has to fit across, also on a squarer tablet
	k = minf(size.y / 720.0, size.x / 1260.0)
	world.scale = Vector2(k, k)
	world.size = Vector2(size.x / k, size.y / k)
	var was := FLOOR
	FLOOR = tall() - 80
	for w in kids: w.p.y += FLOOR - was
func wide() -> float: return size.x / k
func tall() -> float: return size.y / k
func mid() -> float: return wide() / 2

func build() -> void:
	fit()
	for c in get_children(): if c is Btn: c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("c4472d"), func(): main.open("town")))
	add_child(Reader.button(Rect2(152, 24, 88, 88)))
	var wall := Btn.make(Rect2(size.x - 136, 24, 88, 88), "brush", "", Color("7a3e5d"), func():
		var all: Dictionary = Town.get_("walls", {}).duplicate()
		all[house] = (int(all.get(house, house - 1)) + 1) % WALLS.size()
		Town.set_("walls", all)
		Sound.play("whoosh"))
	wall.set_meta("read", "Paint")
	add_child(wall)

# ---------------------------------------------------------------- where everything stands
func bed() -> Rect2: return Rect2(mid() - 610, FLOOR - 190, 380, 200)
func lamp() -> Rect2: return Rect2(mid() - 236, FLOOR - 214, 86, 214)
func pane() -> Rect2: return Rect2(mid() - 500, 150, 236, 226)
func telly() -> Rect2: return Rect2(mid() - 140, FLOOR - 270, 260, 260)
func bar(i: int) -> Rect2: return Rect2(mid() - 150 + i * 39, 160, 35, 130 - i * 9)
func fridge() -> Rect2: return Rect2(mid() + 150, FLOOR - 306, 192, 302)
func tub() -> Rect2: return Rect2(mid() + 350, FLOOR - 176, 276, 176)
func box() -> Rect2: return Rect2(mid() + 410, FLOOR - 330, 190, 138)     # the toys live on a shelf over the tub

# ---------------------------------------------------------------- fingers
func _input(e: InputEvent) -> void:
	var i := -1
	if e is InputEventScreenTouch or e is InputEventScreenDrag: i = e.index
	elif (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device != InputEvent.DEVICE_ID_EMULATION: i = 100
	if i < 0: return
	var p: Vector2 = e.position / k
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if fingers.has(i): slide(fingers[i], p)
	elif e is InputEventScreenTouch or e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if p.y * k > 120: fingers[i] = pick(p)
		elif fingers.has(i):
			let_go(fingers[i], p)
			fingers.erase(i)

func pick(p: Vector2) -> Dictionary:
	var f := {what = {}, from = p, moved = false, at = p, speed = Vector2.ZERO}
	for list in [things, kids]:
		for n in range(list.size() - 1, -1, -1):
			var w: Dictionary = list[n]
			var tall := 62.0 if w.has("pic") else 128.0
			if w.held or absf(p.x - w.p.x) > tall * 0.62 or p.y > w.p.y + 14 or p.y < w.p.y - tall - 16: continue
			w.held = true
			if w.has("sit"): w.sit = ""
			f.what = w
			Sound.play("pop", 1.2)
			return f
	return f

func slide(f: Dictionary, p: Vector2) -> void:
	f.speed = f.speed.lerp((p - f.at) * 40, 0.4)
	f.at = p
	if p.distance_to(f.from) > 14: f.moved = true
	if f.what.is_empty(): soap.breeze(p, f.speed)
	if not f.what.is_empty(): f.what.p = Vector2(clampf(p.x, 40, wide() - 40), clampf(p.y + (30.0 if f.what.has("pic") else 64.0), 150, FLOOR))

func let_go(f: Dictionary, p: Vector2) -> void:
	var w: Dictionary = f.what
	if w.is_empty():
		if not f.moved: touch(p)
		return
	w.held = false
	w.v = f.speed.limit_length(1100) if w.has("pic") else Vector2(0, minf(f.speed.y, 300))
	if not f.moved and w.has("who"):
		w.v.y = -520
		w.fun = 1.0
		Sound.play("giggle")
	if w.get("food", false): feed(w)

## Food goes in when it is dropped near a mouth.
func feed(w: Dictionary) -> void:
	for q in kids: if absf(q.p.x - w.p.x) < 78 and w.p.y > q.p.y - 170 and w.p.y < q.p.y + 20:
		things.erase(w)
		q.fun = 1.4
		Sound.play("chomp")
		if rng.randf() < 0.3: get_tree().create_timer(0.7).timeout.connect(func(): if is_inside_tree(): Sound.play("burp"))
		return

func sound_file(path: String) -> void:
	horn.stream = load("res://siren/audio/" + path)
	horn.play()

func toss(list: Array, from: Vector2, food: bool) -> void:
	var same := things.filter(func(w): return w.food == food)
	if same.size() >= 7:
		var old: Dictionary = same[0]
		if not old.held: things.erase(old)
	things.append({pic = list[rng.randi() % list.size()], food = food, p = from, v = Vector2(rng.randf_range(-330, -90), rng.randf_range(-420, -260)), held = false, turn = 0.0})
	Sound.play("boing" if not food else "pop")

func touch(p: Vector2) -> void:
	var hit := soap.at(p, 18)
	if not hit.is_empty():
		Sound.play("pop", Soapy.pitch(hit))
		soap.pop(hit, p)
		return
	if absf(p.x - cat.x) < 60 and p.y > FLOOR - 78 and p.y < FLOOR + 40:
		cat.hop = 1.0
		sound_file("horns/17_cat_meow.wav")
		return
	for i in 8: if bar(i).grow(3).has_point(p):
		bars[i] = 1.0
		Sound.play("ding", pow(2.0, TownView.STEPS[i] / 12.0))
		for w in kids: w.fun = maxf(w.fun, 0.7)
		return
	if box().has_point(p): toss(TOYS, box().get_center() - Vector2(0, 60), false)
	elif fridge().has_point(p) or open and Rect2(fridge().end.x, fridge().position.y, 100, 302).has_point(p):
		if not open:
			open = true
			Sound.play("knock", 1.2)
		toss(FOOD, fridge().get_center() - Vector2(0, 40), true)
	elif tub().has_point(p):
		Sound.play("splash", 1.3)
		blow(7)
	elif telly().has_point(p):
		show_n = (show_n + 1) % (SHOWS.size() + 1)
		Sound.play("tap", 0.8)
		if show_n: sound_file(["horns/05_duck_quack.wav", "horns/02_big_air_horn.wav", "horns/14_laser_zap.wav", "horns/13_dino_roar.wav", "horns/18_magic_sparkle.wav"][show_n - 1])
	elif lamp().grow(12).has_point(p):
		dim = not dim
		Sound.play("tap", 1.3)
	elif pane().has_point(p):
		sky = (sky + 1) % 3
		Sound.play("whoosh")
	elif bed().has_point(p): Sound.play("boing", 0.8)

# ---------------------------------------------------------------- moving about
func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	for w in kids: move_kid(w, d)
	for w in things:
		if w.held: continue
		w.v.y += 1500 * d
		w.p += w.v * d
		w.turn += w.v.x * d * 0.02
		if w.p.x < 40 or w.p.x > wide() - 40:
			w.p.x = clampf(w.p.x, 40, wide() - 40)
			w.v.x *= -0.7
		if w.p.y > FLOOR + 24:
			w.p.y = FLOOR + 24
			var soft: bool = w.food or w.pic == "e_teddy"
			if w.v.y > 160 and not soft: Sound.play("thud", 1.6)
			w.v = Vector2(w.v.x * (0.5 if soft else 0.8), -w.v.y * (0.2 if soft else 0.62) if w.v.y > 120 else 0.0)
	soap.room = Rect2(16, 128, wide() - 32, FLOOR - 118)
	soap.step(d)
	# Balls, toys and children push them out of the way
	for w in things: soap.shove(w.p - Vector2(0, 30), 30, w.v if not w.held else Vector2.ZERO)
	for w in kids: if w.sit != "tub": soap.shove(w.p - Vector2(0, 64), 44, Vector2(0, w.v.y))
	# Somebody in the tub keeps making more
	if kids.any(func(w): return w.sit == "tub") and rng.randf() < d * 0.9 and soap.list.size() < 26: blow(1)
	for i in bars: bars[i] = maxf(0, bars[i] - d * 2.4)
	cat.hop = maxf(0, cat.hop - d * 1.8)
	cat.idle -= d
	if cat.idle < 0:
		cat.idle = rng.randf_range(4, 9)
		cat.to = rng.randf_range(120, wide() - 120)
	if absf(cat.to - cat.x) > 3:
		cat.dir = int(signf(cat.to - cat.x))
		cat.x = move_toward(cat.x, cat.to, 110 * d)
	world.queue_redraw()

## Some float off one by one, and some stay on the water as foam.
func blow(n: int) -> void:
	soap.sticky = true
	soap.melt = true
	soap.gust = 34.0
	soap.lift = 52.0
	for i in n:
		var b := soap.add(Vector2(tub().position.x + rng.randf_range(44, 232), tub().position.y + 40), rng.randf_range(13, 34), Vector2(rng.randf_range(-70, 70), rng.randf_range(-190, -60)))
		b.life = rng.randf_range(9, 20)
		if i % 3 == 2:
			b.lift = 0.0
			b.home = Vector2(b.p.x, tub().position.y + 34)
			b.pull = 9.0

func move_kid(w: Dictionary, d: float) -> void:
	w.fun = maxf(0, w.fun - d)
	w.phase += d * 3
	if w.held or w.sit != "": return
	w.v.y += 1700 * d
	w.p.y += w.v.y * d
	# The bed throws you back up a few times, and then it is time for a nap
	var b := bed()
	var top := b.position.y + 96
	if w.v.y > 0 and w.p.x > b.position.x + 20 and w.p.x < b.end.x - 10 and w.p.y >= top and w.p.y < top + 60:
		w.p.y = top
		w.hops += 1
		if w.hops > 5:
			w.sit = "bed"
			w.hops = 0
			return
		w.v.y = -760 + w.hops * 40
		w.fun = 0.8
		Sound.play("boing", 0.9 + w.hops * 0.08)
		return
	var c := tub()
	if w.v.y > 0 and w.p.x > c.position.x + 30 and w.p.x < c.end.x - 30 and w.p.y >= c.end.y - 60 and w.p.y < c.end.y - 10 and w.p.y - w.v.y * d < c.end.y - 60:
		w.p.y = c.end.y - 44
		w.sit = "tub"
		Sound.play("splash")
		touch(c.get_center())
		return
	if w.p.y >= FLOOR:
		w.p.y = FLOOR
		w.v.y = 0
		w.hops = 0

# ---------------------------------------------------------------- the picture
func put(pic: String, r: Rect2) -> void: world.draw_texture_rect(Art.pic(pic), r, false)

func paint() -> void:
	var w := wide()
	var tint := Color(WALLS[int(Town.get_("walls", {}).get(house, house - 1)) % WALLS.size()])
	world.draw_rect(Rect2(0, 0, w, tall()), tint)
	var x := fposmod(mid(), 90) - 90
	while x < w:
		world.draw_rect(Rect2(x, 0, 42, FLOOR - 40), tint.lightened(0.12))
		x += 90
	world.draw_rect(Rect2(0, FLOOR - 52, w, 14), Color("fbf3e0"))
	world.draw_rect(Rect2(0, FLOOR - 38, w, tall() - FLOOR + 38), Color("b98147"))
	x = fposmod(mid(), 150) - 150
	while x < w:
		world.draw_line(Vector2(x, FLOOR - 38), Vector2(x - (mid() - x) * 0.12, tall()), Color("a06c38"), 4)
		x += 150
	put("t_rug", Rect2(mid() - 300, FLOOR + 6, 560, 70))
	view()
	put("t_pane", pane())
	# The bars hang on the wall
	Art.panel(world, Rect2(mid() - 170, 146, 344, 20), Color("7a4e2c"))
	for i in 8:
		var r := bar(i).grow(bars.get(i, 0.0) * 3)
		Art.panel(world, r, Color(TownView.BARS[i]).lightened(bars.get(i, 0.0) * 0.35))
		world.draw_circle(Vector2(r.get_center().x, r.position.y + 16), 4, Art.CREAM, true, -1, true)
	# Whose house this is
	var name := Save.name_of(house)
	var sz := 34
	while sz > 14 and Art.read.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 150: sz -= 1
	Art.panel(world, Rect2(mid() + 196, 150, 190, 74), Color("8a5a3a"))
	Art.panel(world, Rect2(mid() + 206, 158, 170, 56), Art.CREAM)
	Art.text(world, name, Vector2(mid() + 291, 186), sz, Art.INK)
	put("t_bigbed", bed())
	put("t_lamp", lamp())
	Art.panel(world, Rect2(box().position.x - 16, box().end.y - 6, box().size.x + 32, 20), Color("7a4e2c"))
	put("t_toybox", box())
	var f := fridge()
	put("t_fridge_open" if open else "t_fridge", Rect2(f.position, Vector2(f.size.x * (330.0 / 210 if open else 1.0), f.size.y)))
	telly_show()
	for q in kids: if q.sit == "tub": child(q)
	put("t_tub", tub())
	for q in kids: if q.sit != "tub" and not q.held: child(q)
	var up: float = sin(cat.hop * PI) * 40
	Art.shadow(world, Vector2(cat.x, FLOOR + 34), 80)
	Act.stand(world, "e_cat", Vector2(cat.x, FLOOR + 34 - up), 84, 0.0, -float(cat.dir))
	for q in things:
		if not q.held: Art.shadow(world, Vector2(q.p.x, FLOOR + 26), 56)
		Act.pin(world, q.pic, q.p - Vector2(0, 30), 64, 0.0 if q.food else q.turn)
	for q in kids: if q.held: child(q)
	soap.paint(world, 0.34)
	if dim:
		world.draw_rect(Rect2(0, 0, w, tall()), Color(0.08, 0.08, 0.24, 0.5))
		# The lamp and the television still shine
		for r in 3: world.draw_circle(lamp().position + Vector2(43, 42), 40 + r * 34, Color(0.98, 0.84, 0.45, 0.16), true, -1, true)

func view() -> void:
	var r := pane().grow(-20)
	r.size.y -= 12
	var h: int = Time.get_time_dict_from_system().hour
	var night := h >= 19 or h < 6
	world.draw_rect(r, Color("2b2f55") if night else Color(["9fd0d8", "8d9fae", "c9d8e2"][sky]))
	world.draw_rect(Rect2(r.position.x, r.end.y - 46, r.size.x, 46), Color("5d8a50") if sky < 2 else Color("f6f3ea"))
	Act.pin(world, "e_moon" if night else "e_sun", r.position + Vector2(56, 50), 62)
	if sky: for i in 16:
		var p := Vector2(r.position.x + fposmod(i * 47.0 + (t * 14 if sky == 2 else 0.0), r.size.x), r.position.y + fposmod(i * 61.0 + t * (330 if sky == 1 else 60), r.size.y - 8))
		if sky == 1: world.draw_line(p, p + Vector2(-3, 14), Color("dff0ea"), 3, true)
		else: world.draw_circle(p, 5, Color.WHITE, true, -1, true)

func telly_show() -> void:
	var r := telly()
	put("t_tv", r)
	if show_n == 0: return
	var s: Array = SHOWS[show_n - 1]
	var c := Rect2(r.position + Vector2(44, 68) * r.size.x / 330, Vector2(206, 154) * r.size.x / 330)
	world.draw_rect(c, Color(s[1]))
	Act.pin(world, s[0], c.get_center() + Vector2(sin(t * 1.4) * 34, -absf(sin(t * 5)) * 14 + 6), 88, sin(t * 3) * 0.12)

func child(w: Dictionary) -> void:
	Art.outfit = w.wear
	if w.sit == "bed":
		# Tucked in, with the head on the pillow and the eyes shut
		var head := bed().position + Vector2(96, 92)
		world.draw_set_transform(head, -0.5)
		Art.number(world, w.face, Vector2(0, 18), 84)
		for e in [-1, 1]: world.draw_arc(Vector2(e * 9, -36), 7, 0.2, PI - 0.2, 10, Art.INK, 4, true)
		world.draw_set_transform(Vector2.ZERO)
		var bb := bed()
		world.draw_texture_rect_region(Art.pic("t_bigbed"), Rect2(bb.position + Vector2(130, 88) * bb.size.x / 420, Vector2(270, 88) * bb.size.x / 420), Rect2(130, 88, 270, 88))
		for n in 3: Art.text(world, "z", head + Vector2(20, -20) + Vector2(-40 - n * 22, -70 - n * 26 - sin(t * 2 + n) * 5), 26 + n * 8, Color("2f5d8a"))
	else:
		var air: bool = w.held or w.p.y < FLOOR - 4 and w.sit == ""
		if not w.held and w.sit == "" and not (w.p.x > bed().position.x and w.p.x < bed().end.x): Art.shadow(world, Vector2(w.p.x, FLOOR + 4), 110)
		Art.runner(world, "num", w.face, w.p + Vector2(0, 0 if w.sit == "" else 10), 118, w.phase if not air else 0.0, air, w.fun > 0 or w.held)
	Art.outfit = {}
