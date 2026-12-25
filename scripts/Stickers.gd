extends Control
const Fam := preload("res://scripts/Fam.gd")
## The sticker book: seven scenes to decorate. Drag a sticker, or tap one to place it. Tap it on the page to change its size.
const WORLDS := ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]
const SIZES := [0.8, 1.15, 1.6]
const SIDE := 150.0
var main
var from := "daily"        # the screen to go back to
var others: Array = []     # stickers earned in the other two games
var page := 0
var placed: Array = []     # {id, x, y, s} for this page, as parts of the scene
var tray: Array = []
var first := 0
var held := {}
var was_tray := false
var press := Vector2.ZERO
var grip := Vector2.ZERO

func _ready() -> void:
	var b := Fam.book()
	others = b.siren.have + b.blocky.have
	page = Save.cfg.get_value("stickers", "page", 0)
	resized.connect(build)
	load_page()
	Sound.say(["stickers"])

func load_page() -> void:
	placed = Save.cfg.get_value("stickers", "page_%d" % page, []).duplicate(true)
	Sound.tune(WORLDS[page])
	build()

func store() -> void:
	Save.cfg.set_value("stickers", "page_%d" % page, placed)
	Save.cfg.set_value("stickers", "page", page)
	Save.write()

## Stickers that are not on any page yet.
func loose() -> Array:
	var have := Save.stickers() + others
	for p in 7:
		for s in (placed if p == page else Save.cfg.get_value("stickers", "page_%d" % p, [])): have.erase(s.id)
	if not held.is_empty(): have.erase(held.id)
	return have

func go_back() -> void:
	if from == "book" and main.app: main.app.open("book")
	else: main.open("daily")

func scene() -> Rect2:
	return Rect2(0, 0, size.x, size.y - 150)

func build() -> void:
	for c in get_children(): c.queue_free()
	tray = loose()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("2a7f7a"), go_back))
	for s in 2: add_child(Btn.make(Rect2(size.x - 244 + s * 104, 24, 92, 88), ["back", "next"][s], "", Color("7a3e5d"), func():
		store()
		page = posmod(page + s * 2 - 1, 7)
		load_page()))
	if tray.size() > shown():
		for s in 2: add_child(Btn.make(Rect2(20 if s == 0 else size.x - 88, size.y - 116, 68, 90), ["back", "next"][s], "", Color("2f5d8a"), func():
			first = clampi(first + (s * 2 - 1) * shown(), 0, maxi(0, tray.size() - 1) / shown() * shown())
			queue_redraw()))
	first = mini(first, maxi(0, tray.size() - 1) / shown() * shown())
	queue_redraw()

func shown() -> int:
	return int((size.x - 220) / 128)

func slot(i: int) -> Vector2:
	var many := mini(shown(), tray.size() - first)
	return Vector2(size.x / 2 + (i - (many - 1) / 2.0) * 128, size.y - 72)

func at(s: Dictionary) -> Vector2:
	return Vector2(s.x, s.y) * scene().size

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position)
		else: up(e.position)
	elif e is InputEventMouseMotion and not held.is_empty():
		held.p = e.position + grip
		queue_redraw()

func down(p: Vector2) -> void:
	press = p
	for i in range(placed.size() - 1, -1, -1):
		if at(placed[i]).distance_to(p) < SIDE * 0.42 * placed[i].s:
			held = placed[i]
			held.p = at(held)
			grip = held.p - p
			placed.remove_at(i)
			was_tray = false
			return
	for i in mini(shown(), tray.size() - first):
		if slot(i).distance_to(p) < 62:
			held = {id = tray[first + i], x = 0.5, y = 0.5, s = SIZES[1], p = p}
			grip = Vector2.ZERO
			was_tray = true
			tray = loose()
			return

func up(p: Vector2) -> void:
	if held.is_empty(): return
	var s := held
	held = {}
	var tapped := p.distance_to(press) < 14
	if tapped and was_tray: s.p = scene().size * Vector2(randf_range(0.3, 0.7), randf_range(0.45, 0.7))
	elif tapped: s.s = SIZES[(SIZES.find(s.s) + 1) % 3]
	if s.p.y < scene().size.y + 10 or tapped:
		var q: Vector2 = s.p.clamp(Vector2(60, 60), scene().size - Vector2(60, 40))
		placed.append({id = s.id, x = q.x / scene().size.x, y = q.y / scene().size.y, s = s.s})
		Sound.play("tap")
	store()
	build.call_deferred()

func put(id: String, p: Vector2, k: float, lift := 0.0) -> void:
	var s := SIDE * k
	Fam.fit(self, Fam.sticker(id), p - Vector2(0, lift), Vector2(s, s))

func _draw() -> void:
	Art.scenery(self, size, page * 430.0 + 160, WORLDS[page], size.y - 150)
	for s in placed: put(s.id, at(s), s.s)
	Art.panel(self, Rect2(14, size.y - 136, size.x - 28, 124), Color("e8d9b5"))
	if tray.is_empty() and held.is_empty(): Art.text(self, "Finish today's journey to get a sticker." if (Save.stickers() + others).is_empty() else "All your stickers are in the book!", Vector2(size.x / 2, size.y - 74), 30, Art.INK)
	for i in mini(shown(), tray.size() - first): put(tray[first + i], slot(i), 0.76)
	Art.text(self, "%d of %d" % [placed.size(), placed.size() + tray.size()], Vector2(size.x / 2, 62), 44, Art.INK, 16)
	if not held.is_empty(): put(held.id, held.p, held.s, 10)
