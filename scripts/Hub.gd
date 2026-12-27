extends Control
const Fam := preload("res://scripts/Fam.gd")
## The home screen: four paper windows, one for each game and one for the town they build together.
const GAMES := [["numbers", "ABC 123 Journey", "4e7f4b"], ["blocky", "Blocky Blaster", "2f5d8a"], ["siren", "Siren City", "c4472d"], ["town", "Our Town", "b0476a"]]
const KID_PICS := {liam = "res://blocky/assets/art/pilot_0.png", ezra = "res://blocky/assets/art/pilot_1.png"}
var main
var t := 0.0
var cards: Array = []
var held := {}
var big: Btn

func _ready() -> void:
	Sound.tune("meadow")
	Sound.say(["fam_pick"])
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	cards.clear()
	var gap := 20.0
	var w := minf(360, (size.x - 80 - gap * 3) / 4)
	var low := size.y - 116      # the bottom row
	var mid := low - 128         # the big journey, the shop and the stickers
	var h := mid - 16 - 136
	var left := size.x / 2 - (w * 4 + gap * 3) / 2
	# All four names in one size
	var sz := 42
	for g in GAMES: sz = mini(sz, fit(g[1], w - 24, 42))
	for i in 4:
		var g: Array = GAMES[i]
		var b := Btn.make(Rect2(left + i * (w + gap), 136, w, h), "", "", Color(g[2]), func(): choose(g[0]))
		b.draw_more = func(q: Btn, c: Vector2):
			q.drawn(g[1])
			var wd := Art.font.get_string_size(g[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			q.draw_string(Art.font, Vector2(c.x - wd / 2, q.size.y - 38 + (c.y - (q.size.y - 7) / 2) + sz * 0.33), g[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Art.CREAM)
		add_child(b)
		# The picture sits in a cut-out window, so nothing spills over the frame
		var win := Control.new()
		win.position = Vector2(18, 18)
		win.size = Vector2(w - 36, h - 90)
		win.clip_contents = true
		win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.draw.connect(scene.bind(g[0], win))
		b.add_child(win)
		cards.append(win)
	var full := w * 4 + gap * 3
	# The big one: straight to somebody in town who needs help
	var jw := full * (0.29 if full > 1300 else 0.34)
	var wish: Array = Help.WISHES[Help.waiting()[Help.helps() % 3]]
	var go := Btn.make(Rect2(left, mid - 6, jw, 120), "", "", Color("4e7f4b"), play_now)
	go.set_meta("read", "Play")
	go.picked = true
	go.draw_more = func(q: Btn, c: Vector2):
		q.draw_colored_polygon(PackedVector2Array([Vector2(40, c.y - 34), Vector2(40, c.y + 34), Vector2(98, c.y)]), Art.CREAM)
		# As big as fits between the arrow and whoever is waiting
		var big_px := 76
		while big_px > 30 and Art.font.get_string_size("Play", HORIZONTAL_ALIGNMENT_LEFT, -1, big_px).x > jw - 318: big_px -= 1
		Art.text(q, "Play", Vector2(108 + (jw - 318) / 2, c.y), big_px, Art.CREAM)
		var hop := 0.0 if Art.calm() else maxf(0, sin(t * 3)) * 8
		var at := Vector2(jw - 150, c.y + 48)
		Fam.stand(q, preload("res://scripts/TownView.gd").face_of(wish[0]), at - Vector2(0, hop), 100)
		Art.panel(q, Rect2(jw - 98, c.y - 48, 82, 74), Art.CREAM)
		Fam.fit(q, Art.pic(wish[2]), Vector2(jw - 57, c.y - 11), Vector2(58, 52))
	add_child(go)
	big = go
	var pw := full * (0.16 if full > 1300 else 0.15)
	var way := Btn.make(Rect2(left + jw + 16, mid, pw, 112), "", "", Color("c4472d"), func(): main.play("numbers", "path"))
	way.draw_more = func(q: Btn, c: Vector2): preload("res://scripts/Menu.gd").way_card(q, c, pw)
	add_child(way)
	var small := ["Books", "Music", "Color", "Shop", "Stickers"]
	var sw := (full - jw - pw - 32 - 64) / 5
	# One size for all five, so none of them looks more important
	var px := 36
	for n in small: px = mini(px, fit(n, sw - 20, 36))
	for i in 5:
		var b := Btn.make(Rect2(left + jw + pw + 32 + i * (sw + 16), mid, sw, 112), "", "", Color(["4e7f4b", "2a7f7a", "b0476a", "b98147", "7a3e5d"][i]), func(): main.open(["books", "music", "color", "shop", "book"][i]))
		b.draw_more = func(q: Btn, c: Vector2):
			var many := 3
			if i == 2: palette(q, Vector2(c.x, c.y - 18), sw)
			else: for k in many: Fam.fit(q, [[Art.pic("k_redhat"), Art.pic("e_book"), Art.pic("e_rocket")], [Art.pic("e_drum"), Art.pic("e_note"), Art.pic("e_guitar")], [], [Art.pic("hat_wizard"), Fam.pic("res://siren/art/helicopter.png"), Fam.pic("res://blocky/assets/art/block_3.png")], [Art.pic("sticker_b_town"), Art.pic("sticker_fam_trio"), Art.pic("sticker_rocket")]][i][k], Vector2(c.x + (k - 1) * sw * 0.29, c.y - 18), Vector2(sw * 0.3, 58))
			Art.text(q, small[i], Vector2(c.x, c.y + 32), px, Art.CREAM)
		add_child(b)
	var me := Btn.make(Rect2(left, size.y - 116, 300, 88), "", "", Color("2a7f7a"), func(): main.open("players"))
	me.draw_more = func(q: Btn, c: Vector2):
		Art.number(q, Save.face(), Vector2(46, c.y + 28), 56)
		Art.text(q, Save.name_of(), Vector2(182, c.y), fit(Save.name_of(), 190, 34), Art.CREAM)
	add_child(me)
	var right := left + full
	# Whose name the voice says is in the settings of every game
	var from := left + 316
	var room := right - 404 - from
	var trip := Btn.make(Rect2(from, size.y - 116, room, 88), "", "", Color("e9b23b"), next_stop)
	trip.draw_more = func(q: Btn, c: Vector2): journey(q, c)
	add_child(trip)
	add_child(Btn.make(Rect2(right - 88, size.y - 116, 88, 88), "gear", "", Color("4a4e8a"), func(): main.play("numbers", "settings")))
	add_child(Reader.button(Rect2(right - 388, size.y - 116, 88, 88)))
	var n := 0
	for k in ["music", "voice"]:
		var b := Btn.make(Rect2(right - 188 - n * 100, size.y - 116, 88, 88), k, "", Color("2a7f7a"), func(): pass)
		b.off = not Save.on(k)
		b.pressed.connect(func():
			b.off = not Save.toggle(k)
			Sound.refresh()
			b.queue_redraw())
		add_child(b)
		n += 1

## Three pots of paint with a number on each.
func palette(q: Btn, c: Vector2, w: float) -> void:
	var r := minf(24, w * 0.15)
	for k in 3:
		var at := c + Vector2((k - 1) * r * 2.05, -5 if k == 1 else 4)
		q.draw_colored_polygon(Art.snipped(at, r, 14), Color(["e9b23b", "6aa5c9", "5f8f4f"][k]))
		Art.text(q, str(k + 1), at, int(r * 1.3), Art.INK)

## Three stops on a paper road, one in each game, and a prize at the end.
func journey(q: Btn, c: Vector2) -> void:
	var d := Save.fam_day()
	var w := q.size.x
	Art.text(q, "Big Journey", Vector2(w * 0.19, c.y - 14), fit("Big Journey", w * 0.32, 40), Art.INK)
	var words: String = "See you tomorrow!" if d.prize else ("Open your prize!" if d.done.size() >= 3 else "%d of 3 today" % d.done.size())
	Art.text(q, words, Vector2(w * 0.19, c.y + 24), fit(words, w * 0.32, 26), Art.INK)
	var from := Vector2(w * 0.43, c.y)
	var gap := (w * 0.92 - from.x) / 3
	q.draw_line(from, from + Vector2(gap * 3, 0), Color("fbf3e0"), 16)
	for i in 3:
		var p := from + Vector2(i * gap, 0)
		var on: bool = Save.STOPS[i] in d.done
		q.draw_colored_polygon(Art.snipped(p, minf(40, gap * 0.45), 18), Color("4e7f4b") if on else Color("fbf3e0"))
		match i:
			0: Art.number(q, Save.face(), p + Vector2(0, 21), 42)
			1: Fam.fit(q, Fam.pic("res://siren/art/fire_truck.png"), p, Vector2(1, 1) * minf(58, gap * 0.68))
			2: Fam.fit(q, Fam.pic("res://blocky/assets/art/block_1.png"), p, Vector2(40, 46))
		if on: q.draw_polyline(PackedVector2Array([p + Vector2(8, -24), p + Vector2(18, -13), p + Vector2(38, -38)]), Color("c4472d"), 8, true)
	var end := from + Vector2(gap * 3, 0)
	var ready: bool = d.done.size() >= 3 and not d.prize
	if ready: Art.halo(q, end, 52)
	Art.star(q, end, 34 + (sin(t * 5) * 4 if ready and not Art.calm() else 0.0), d.done.size() >= 3)

func play_now() -> void:
	wait_for(["hp_go"], 1.3)
	await done_waiting
	if is_inside_tree() and main: main.open("town", {flow = true})

## Goes straight to the next thing to do.
func next_stop() -> void:
	var d := Save.fam_day()
	if d.done.size() >= 3:
		main.open("prize")
		return
	wait_for(["fam_day"] if d.done.is_empty() else ["dailynext"], 1.9 if d.done.is_empty() else 0.8)
	await done_waiting
	if not is_inside_tree() or main == null: return
	if not "numbers" in d.done:
		var plan: Array = Save.daily().plan
		var s: Dictionary = plan[hash(Save.today()) % plan.size()]
		main.play("numbers", s.go, {mode = s.mode, level = s.level, salt = s.salt})
	elif not "siren" in d.done: main.play("siren", "open_today")
	else: main.play("blocky", "begin")

signal done_waiting
func wait_for(lines: Array, secs: float) -> void:
	Sound.say(lines)
	for b in get_children(): if b is Btn: b.disabled = true
	await get_tree().create_timer(secs if Save.on("voice") else 0.1).timeout
	done_waiting.emit()

func choose(game: String) -> void:
	Sound.say(["fam_" + game])
	# Long enough to hear the name
	set_process_input(false)
	for b in get_children(): if b is Btn: b.disabled = true
	await get_tree().create_timer(1.0 if Save.on("voice") else 0.1).timeout
	if not is_inside_tree() or main == null: return
	if game == "town": main.open("town")
	else: main.play(game)

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func _process(d: float) -> void:
	t += d * (0.4 if Art.calm() else 1.0)
	queue_redraw()
	for c in cards: c.queue_redraw()
	if big and is_instance_valid(big): big.queue_redraw()
	if Save.fam_day().done.size() == 3: for b in get_children(): if b is Btn: b.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("9fc9c0"))
	# Paper hills behind everything
	for q in [[0.62, "b4d6cc", 70.0, 0.0], [0.76, "8fbf9a", 46.0, 2.0], [0.9, "6fa77c", 30.0, 4.0]]:
		var p := PackedVector2Array([Vector2(0, size.y)])
		for i in 13: p.append(Vector2(size.x * i / 12.0, size.y * q[0] - sin(i * 1.1 + q[3]) * q[2]))
		p.append(size)
		draw_colored_polygon(p, Color(q[1]))
	var total := Art.cut_title(self, "Mitchell Fam Games", Vector2(size.x / 2 - 70, 70), 72, t)
	var star_at := Vector2(minf(size.x - 220, size.x / 2 + total / 2 - 40), 30)
	Art.panel(self, Rect2(star_at, Vector2(170, 80)), Art.CREAM)
	Art.star(self, star_at + Vector2(40, 40), 24)
	Art.text(self, str(Save.wallet()), star_at + Vector2(110, 40), fit(str(Save.wallet()), 100, 38), Art.INK)

func scene(game: String, win: Control) -> void:
	# The worlds are drawn for a whole screen, so a small window shows them at a smaller scale
	var small := minf(1.0, win.size.y / 310.0)
	win.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * small)
	win.set_meta("base", Transform2D(0, Vector2.ONE * small, 0, Vector2.ZERO))
	var s := win.size / small
	match game:
		"numbers":
			var g := s.y - 62
			Art.scenery(win, s, t * 70, "meadow", g)
			# A letter and a number, on the way together
			var h := minf(s.y * 0.38, s.x * 0.42)
			for k in 2:
				var x := s.x * (0.3 if k == 0 else 0.72)
				Art.shadow(win, Vector2(x, g + 4), h * 0.9)
				Art.runner(win, "abc" if k == 0 else "num", int(t / 2.4) % 3 + k, Vector2(x, g), h, t * 8 + k * PI)
		"blocky":
			win.draw_texture_rect(keep("res://blocky/assets/art/bg_navy_paper.png"), Rect2(Vector2.ZERO, Vector2(s.y, s.y) * 1.25), true)
			win.draw_texture_rect(keep("res://blocky/assets/art/prop_saturn.png"), Rect2(s.x * 0.62, 6, s.x * 0.34, s.x * 0.34), false)
			var k := minf(s.x / 6.4, s.y / 5.4)
			var o := Vector2(s.x / 2 - k * 3, s.y - k * 3.2 - 6)
			for q in [[0, 2, 1], [1, 2, 1], [1, 1, 1], [2, 2, 3], [3, 2, 3], [4, 2, 2], [5, 2, 2], [5, 1, 2], [4, 1, 0], [0, 1, 0]]: cube(win, o + Vector2(q[0], q[1]) * k, k, q[2])
			# One piece keeps falling into the gap
			var f := fmod(t, 2.6)
			var y := lerpf(-3.4, 0.0, minf(1, f / 1.5) ** 2) * k
			for q in [[2, 1, 0], [3, 1, 0], [3, 0, 0]]: cube(win, o + Vector2(q[0], q[1]) * k + Vector2(0, y), k, q[2])
		"siren":
			var g := s.y - 58
			Art.scenery(win, s, t * 120, "town", g)
			win.draw_rect(Rect2(0, g - 4, s.x, s.y), Color("59606e"))
			var x := -fposmod(t * 120, 90)
			while x < s.x:
				win.draw_rect(Rect2(x, g + 24, 48, 8), Art.CREAM)
				x += 90
			var h := s.y * 0.6
			var tx: Texture2D = keep("res://siren/art/fire_truck.png")
			var w := h * tx.get_width() / tx.get_height()
			win.draw_texture_rect(tx, Rect2(s.x / 2 - w / 2, g + 46 - h - absf(sin(t * 9)) * 3, w, h), false)

		"town":
			var g := s.y - 50
			Art.scenery(win, s, 300, "meadow", g)
			win.draw_rect(Rect2(0, g + 6, s.x, 60), Color("d3c8b0"))
			# The newest things that were built, or the first ones to come
			var up := Town.built()
			up = (up.slice(-3) if up.size() >= 3 else ["house1", "fire", "tower"]).filter(func(q): return q != "")
			for i in up.size():
				var tx: Texture2D = Art.pic({wheel = "t_wheel"}.get(up[i], Town.KINDS[up[i]][2]))
				var h := minf(s.y * [0.5, 0.66, 0.54][i % 3], s.x * 0.44 * tx.get_height() / tx.get_width())
				var wd := h * tx.get_width() / tx.get_height()
				win.draw_texture_rect(tx, Rect2(s.x * [0.24, 0.76, 0.5][i % 3] - wd / 2, g + 8 - h, wd, h), false)
			Art.runner(win, "num", Save.face(), Vector2(s.x * 0.5 + sin(t * 0.7) * s.x * 0.3, g + 34), s.y * 0.26, t * 8)

## Pictures vanish from the screen if nobody holds on to them.
func keep(path: String) -> Texture2D:
	if not held.has(path): held[path] = load(path)
	return held[path]

func cube(ci: Control, at: Vector2, k: float, c: int) -> void:
	ci.draw_rect(Rect2(at + Vector2(3, 6), Vector2(k - 3, k)), Color(0.05, 0.05, 0.1, 0.3))
	ci.draw_texture_rect(keep("res://blocky/assets/art/block_%d.png" % c), Rect2(at, Vector2(k - 3, k + 4)), false)
