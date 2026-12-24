extends Control
## Who is playing? Up to four players, each with their own stars, paint, stickers and progress.
var main
var making := false
var editing := 0
var face := 2
var typed: LineEdit
var t := 0.0

func _ready() -> void:
	resized.connect(build)
	build()
	Sound.say(["whoplays"])

func build() -> void:
	var kept := typed.text if typed and is_instance_valid(typed) else ""
	for c in get_children(): c.queue_free()
	typed = null
	if making or editing: build_form(kept)
	else: build_list()
	queue_redraw()

func spot(i: int, many: int) -> Rect2:
	var w := minf(260, (size.x - 80) / 4 - 16)
	return Rect2(size.x / 2 + (i - many / 2.0) * (w + 16) + 8, size.y / 2 - 170, w, 320)

func build_list() -> void:
	var list := Save.players()
	var many := mini(Save.MOST, list.size() + 1)
	for i in list.size():
		var id: int = list[i]
		var r := spot(i, many)
		var b := Btn.make(r, "", "", Art.CREAM, func():
			Save.switch_to(id)
			Sound.say(["hello"])
			main.open("menu"))
		b.picked = id == Save.who
		b.draw_more = func(q: Btn, c: Vector2):
			Art.runner(q, "num", Save.face(id), Vector2(c.x, r.size.y - 96), 128, t * 4 if id == Save.who else 0.0)
			var s := Save.name_of(id)
			var sz := 36
			while sz > 18 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 30: sz -= 1
			Art.text(q, s, Vector2(c.x, r.size.y - 48), sz, Color("7a3e5d"))
		add_child(b)
		var e := Btn.make(Rect2(r.get_center().x - 60, r.end.y + 14, 120, 72), "brush", "", Color("8d867b"), func():
			editing = id
			face = Save.face(id)
			build.call_deferred())
		add_child(e)
	if list.size() < Save.MOST:
		var b := Btn.make(spot(list.size(), many), "plus", "New", Color("4e7f4b"), func():
			making = true
			face = 1
			while face < 9 and Save.players().any(func(p): return Save.face(p) == face): face += 1
			Sound.say(["newplayer"])
			build.call_deferred())
		b.size_px = 40
		add_child(b)

func build_form(kept: String) -> void:
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("7a3e5d"), func(): close()))
	for i in 9:
		var n := i + 1
		var b := Btn.make(Rect2(size.x / 2 - 9 * 58 + i * 116 + 4, 150, 108, 150), "", "", Art.CREAM, func():
			face = n
			build.call_deferred())
		b.picked = face == n
		b.draw_more = func(q: Btn, c: Vector2): Art.number(q, n, Vector2(c.x, c.y + 50), 100)
		add_child(b)
	typed = LineEdit.new()
	typed.position = Vector2(size.x / 2 - 260, 330)
	typed.size = Vector2(520, 84)
	typed.max_length = 10
	typed.placeholder_text = "Name"
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	typed.text = kept if kept != "" else (people_name() if editing else "")
	typed.add_theme_font_override("font", Art.font)
	typed.add_theme_font_size_override("font_size", 46)
	typed.add_theme_color_override("font_color", Art.INK)
	typed.add_theme_color_override("caret_color", Art.INK)
	typed.add_theme_color_override("font_placeholder_color", Color("a99d86"))
	var box := StyleBoxFlat.new()
	box.bg_color = Art.CREAM
	box.set_border_width_all(5)
	box.border_color = Color("e9b23b")
	for k in ["normal", "focus"]: typed.add_theme_stylebox_override(k, box)
	typed.text_submitted.connect(func(_s): save_it())
	add_child(typed)
	var ok := Btn.make(Rect2(size.x / 2 - 160, 440, 320, 104), "check", "OK", Color("4e7f4b"), save_it)
	ok.size_px = 48
	add_child(ok)

func people_name() -> String:
	return Save.people.get_value(str(editing), "name", "")

func save_it() -> void:
	if not (making or editing): return
	if editing: Save.enlist(editing, face, typed.text)
	else:
		var id := Save.add_player(face, typed.text)
		if id: Save.switch_to(id)
	Sound.play("plus")
	var fresh := making
	close()
	if fresh:
		Sound.say(["hello"])
		main.open("menu")

func close() -> void:
	making = false
	editing = 0
	build.call_deferred()

func _process(d: float) -> void:
	t += d
	for b in get_children(): if b is Btn: b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 300, "meadow", size.y - 40)
	Art.text(self, "Who is playing?" if not (making or editing) else "Pick your number", Vector2(size.x / 2, 74), 62, Art.INK, 22)
