extends Control
## Who is playing? Up to four players, each with their own stars, paint, stickers and progress.
var main
var making := false
var know: Btn             # hear the name
var note := ""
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

const HubGd := preload("res://scripts/Hub.gd")
var pics := {}
func kid_pic(q: CanvasItem, kid: String, at: Vector2, h: float) -> void:
	if not pics.has(kid): pics[kid] = load(HubGd.KID_PICS[kid])
	var tx: Texture2D = pics[kid]
	var s := tx.get_size() * (h / tx.get_height())
	q.draw_texture_rect(tx, Rect2(at - s / 2, s), false)

func build_list() -> void:
	var list := Save.players()
	var many := mini(Save.MOST, list.size() + 1)
	for i in list.size():
		var id: int = list[i]
		var r := spot(i, many)
		var b := Btn.make(r, "", "", Art.CREAM, func():
			Save.switch_to(id)
			if Save.cfg.get_value("first", "tour", false):
				look_around()
				return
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
		var e := Btn.make(Rect2(r.get_center().x - 112, r.end.y + 14, 224, 76), "brush", "Change", Color("8d867b"), func():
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
	# The crew on top, and the numbers below
	for i in 16:
		var n: int = Art.CREW_FACES[i] if i < 7 else i - 6
		var r := Rect2(size.x / 2 - 7 * 62 + i * 124 + 4, 18, 116, 138) if i < 7 else Rect2(size.x / 2 - 9 * 55 + (i - 7) * 110 + 4, 166, 102, 112)
		var b := Btn.make(r, "", "", Art.CREAM, func():
			face = n
			Sound.say(["av_%d" % -n if n < 0 else "n_%d" % n])
			build.call_deferred())
		b.picked = face == n
		b.set_meta("read", Art.crew_of(n)[0] if n < 0 else str(n))
		b.draw_more = func(q: Btn, c: Vector2): Art.number(q, n, Vector2(c.x, c.y + (47 if n < 0 else 37)), 80 if n < 0 else 74)
		add_child(b)
	typed = LineEdit.new()
	typed.position = Vector2(size.x / 2 - 260, 300)
	typed.size = Vector2(520, 84)
	typed.max_length = 16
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
	typed.text_changed.connect(func(_s): name_row.call_deferred())
	add_child(typed)
	# One tap instead of typing
	for i in 2:
		var n: String = ["Liam", "Ezra"][i]
		var b := Btn.make(Rect2(size.x / 2 + (-526 if i == 0 else 276), 296, 250, 92), "", "", Color(["2f5d8a", "c4472d"][i]), func():
			typed.text = n
			face = -1 if n == "Liam" else -2
			name_row.call_deferred())
		b.draw_more = func(q: Btn, c: Vector2):
			kid_pic(q, n.to_lower(), Vector2(56, c.y), 74)
			Art.text(q, n, Vector2(160, c.y), 40, Art.CREAM)
		add_child(b)
	var ok := Btn.make(Rect2(size.x / 2 - 160, 410, 320, 104), "check", "OK", Color("4e7f4b"), save_it)
	ok.size_px = 48
	add_child(ok)
	know = null
	name_row()

## The recording of the typed name: one that came with the game, one from this family, or none yet.
func own_id() -> int:
	if FileAccess.file_exists(Save.own_name(0)): return 0
	return editing if editing and typed.text.strip_edges() == people_name() and FileAccess.file_exists(Save.own_name(editing)) else -1

## Under the name: can the voice say it?
func name_row() -> void:
	if know and is_instance_valid(know): know.queue_free()
	know = null
	note = ""
	if typed == null or not is_instance_valid(typed): return
	var n := typed.text.strip_edges()
	if n == "":
		queue_redraw()
		return
	var slug := Save.known(n)
	var can := slug != "" or own_id() >= 0
	note = "The voice can say %s!" % n if can else "The voice does not know %s yet, so it will just say hi." % n
	if not can: return queue_redraw()
	know = Btn.make(Rect2(size.x / 2 - 130, 600, 260, 92), "voice", "Hear it", Color("7a3e5d"), func():
		if slug != "": Sound.say(["names/%s_hi" % slug])
		else: Sound.play_own(own_id()))
	know.size_px = 36
	add_child(know)
	queue_redraw()

func drop_tape() -> void:
	if FileAccess.file_exists(Save.own_name(0)): DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.own_name(0)))

## A recording from an older version belongs to a player from now on.
func keep_tape(id: int) -> void:
	if FileAccess.file_exists(Save.own_name(0)) and Save.known(typed.text) == "": DirAccess.rename_absolute(ProjectSettings.globalize_path(Save.own_name(0)), ProjectSettings.globalize_path(Save.own_name(id)))

func people_name() -> String:
	return Save.people.get_value(str(editing), "name", "")

func save_it() -> void:
	if not (making or editing): return
	if editing:
		Save.enlist(editing, face, typed.text)
		keep_tape(editing)
	else:
		var id := Save.add_player(face, typed.text)
		if id:
			keep_tape(id)
			Save.switch_to(id)
	Sound.play("plus")
	var fresh := making
	close()
	if fresh:
		look_around()

## Somebody new sees all the games first.
func look_around() -> void:
	Save.cfg.set_value("first", "tour", false)
	Save.write()
	var host = main if main.is_in_group("app") else main.app
	if host: host.open("tour")
	else: main.open("menu")

func close() -> void:
	drop_tape()
	making = false
	editing = 0
	build.call_deferred()

func _process(d: float) -> void:
	t += d
	for b in get_children(): if b is Btn: b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	Art.scenery(self, size, 300, "meadow", size.y - 40)
	if not (making or editing): Art.text(self, "Who is playing?", Vector2(size.x / 2, 74), 62, Art.INK, 22)
	if note != "" and (making or editing):
		var w := minf(size.x - 60, Art.font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 50)
		Art.panel(self, Rect2(size.x / 2 - w / 2, 528, w, 52), Art.CREAM)
		Art.text(self, note, Vector2(size.x / 2, 554), 30 if w < size.x - 61 else 24, Art.INK)
