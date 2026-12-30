extends Control
const Fam := preload("res://scripts/Fam.gd")
## The home screen: a paper window for each game, and one for the town they build together.
const GAMES := [["numbers", "ABC 123 Journey", "4e7f4b"], ["arcade", "Arcade", "6a4a8c"], ["blocky", "Blocky Blaster", "2f5d8a"], ["bounce", "Moon Bounce", "4a4e8a"], ["town", "Our Town", "b0476a"], ["siren", "Siren City", "c4472d"]]
const KID_PICS := {liam = "res://blocky/assets/art/pilot_0.png", ezra = "res://blocky/assets/art/pilot_1.png"}
var main
var t := 0.0
var cards: Array = []
var held := {}
var big: Btn

func _ready() -> void:
	Sound.tune("meadow")
	newbie = preload("res://scripts/First.gd").due("hub")
	Sound.say(["hub_first" if newbie else "fam_pick"])
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	cards.clear()
	var gap := 20.0
	var many := GAMES.size()
	var w := minf(300, (size.x - 80 - gap * (many - 1)) / many)
	var low := size.y - 116      # the bottom row
	var mid := low - 128         # the big journey, the shop and the stickers
	var h := mid - 16 - 136
	var left := size.x / 2 - (w * many + gap * (many - 1)) / 2
	# All the names in one size, on two lines
	var sz := 38
	for g in GAMES: for part in two(g[1]): sz = mini(sz, fit(part, w - 30, 38))
	for i in GAMES.size():
		var g: Array = GAMES[i]
		var b := Btn.make(Rect2(left + i * (w + gap), 136, w, h), "", "", Color(g[2]), func(): choose(g[0]))
		b.draw_more = func(q: Btn, c: Vector2):
			q.drawn(g[1])
			if Save.fam_day().done.has(g[0]):
				var p := Vector2(q.size.x - 26, 22)
				q.draw_colored_polygon(Art.snipped(p, 30, 14), Art.CREAM)
				q.draw_colored_polygon(Art.snipped(p, 25, 14), Color("4e7f4b"))
				q.draw_polyline(PackedVector2Array([p + Vector2(-11, 0), p + Vector2(-3, 10), p + Vector2(13, -11)]), Art.CREAM, 6, true)
			var parts := two(g[1])
			for n in parts.size():
				var part: String = parts[n]
				var wd := Art.font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
				q.draw_string(Art.font, Vector2(c.x - wd / 2, q.size.y - 74 + (n + (2 - parts.size()) * 0.5) * sz * 1.02 + (c.y - (q.size.y - 7) / 2) + sz * 0.33), part, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Art.CREAM)
		add_child(b)
		# The picture sits in a cut-out window, so nothing spills over the frame
		var win := Control.new()
		win.position = Vector2(18, 18)
		win.size = Vector2(w - 36, h - 122)
		win.clip_contents = true
		win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.draw.connect(scene.bind(g[0], win))
		b.add_child(win)
		cards.append(win)
	var full := w * many + gap * (many - 1)
	# One clear way to go: Play is the next stop on their own path
	var jw := full * 0.36
	var sw := (full - jw - 64) / 4
	var go := Btn.make(Rect2(left, mid - 6, jw, 120), "", "", Color("4e7f4b"), func():
		if newbie: preload("res://scripts/First.gd").seen("hub")
		main.play("numbers", "path"))
	go.set_meta("read", "Play")
	go.picked = true
	go.draw_more = func(q: Btn, c: Vector2):
		q.draw_colored_polygon(PackedVector2Array([Vector2(36, c.y - 34), Vector2(36, c.y + 34), Vector2(92, c.y)]), Art.CREAM)
		var px := 76
		while px > 30 and Art.font.get_string_size("Play", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > jw * 0.36: px -= 1
		Art.text(q, "Play", Vector2(108 + jw * 0.18, c.y), px, Art.CREAM)
		road(q, 126 + jw * 0.38, jw - 40, c.y)
	add_child(go)
	big = go
	if newbie: point_at.call_deferred(go)
	# Somebody in town is waiting for help
	var wish: Array = Help.WISHES[Help.waiting()[Help.helps() % 3]]
	var help := Btn.make(Rect2(left + jw + 16, mid, sw, 112), "", "", Color("c4472d"), play_now)
	help.set_meta("read", "Help")
	help.draw_more = func(q: Btn, c: Vector2):
		var hop := 0.0 if Art.calm() else maxf(0, sin(t * 3)) * 6
		Fam.stand(q, preload("res://scripts/TownView.gd").face_of(wish[0]), Vector2(c.x - 36, c.y + 16 - hop), 62)
		Art.panel(q, Rect2(c.x + 4, c.y - 46, 62, 56), Art.CREAM)
		Fam.fit(q, Art.pic(wish[2]), Vector2(c.x + 35, c.y - 19), Vector2(44, 40))
		Art.text(q, "Help", Vector2(c.x, c.y + 34), 32, Art.CREAM)
	add_child(help)
	for i in 3:
		var words: String = ["Books", "Make", "My Things"][i]
		var b := Btn.make(Rect2(left + jw + 32 + sw + i * (sw + 16), mid, sw, 112), "", "", Color(["2a7f7a", "d9692a", "7a3e5d"][i]), func(): main.open(["books", "make", "things"][i]))
		b.draw_more = func(q: Btn, c: Vector2):
			var pics: Array = [[Art.pic("k_redhat"), Art.pic("e_book"), Art.pic("e_rocket")], [Art.pic("e_drum"), Art.pic("e_crayon"), Art.pic("e_hammer")], [Art.pic("hat_wizard"), Fam.pic("res://siren/art/fire_truck.png"), Art.pic("sticker_star")]][i]
			var room := minf(64, (sw - 24) / 3)
			for k in 3: Fam.fit(q, pics[k], Vector2(c.x + (k - 1) * room, c.y - 18), Vector2(room - 6, 54))
			Art.text(q, words, Vector2(c.x, c.y + 34), fit(words, sw - 20, 32), Art.CREAM)
		add_child(b)
	var me := Btn.make(Rect2(left, size.y - 116, 300, 88), "", "", Color("2a7f7a"), func(): main.open("players"))
	me.draw_more = func(q: Btn, c: Vector2):
		Art.number(q, Save.face(), Vector2(46, c.y + 28), 56)
		Art.text(q, Save.name_of(), Vector2(182, c.y), fit(Save.name_of(), 190, 34), Art.CREAM)
	add_child(me)
	var right := left + full
	add_child(Btn.make(Rect2(right - 88, size.y - 116, 88, 88), "gear", "", Color("4a4e8a"), func(): main.play("numbers", "settings")))
	add_child(Reader.button(Rect2(right - 188, size.y - 116, 88, 88)))
	# All three games on one day: a present. Until then it is only a sign, and the games themselves carry the check marks
	sign_at = Rect2(left + 316, size.y - 116, right - 204 - left - 316, 88)
	if ready_prize():
		var gift := Btn.make(sign_at, "", "", Color("e9b23b"), func(): main.open("prize"))
		gift.set_meta("read", "Open your prize!")
		gift.picked = true
		gift.draw_more = func(q: Btn, c: Vector2):
			var hop := 0.0 if Art.calm() else absf(sin(t * 4)) * 8
			Fam.fit(q, Art.pic("e_gift"), Vector2(60, c.y - hop), Vector2(76, 76))
			Art.text(q, "Open your prize!", Vector2(c.x + 34, c.y), fit("Open your prize!", q.size.x - 150, 44), Art.INK)
		add_child(gift)
	else:
		var words: String = "See you tomorrow!" if Save.fam_day().prize else "Play all three for a prize!"
		var sign := Btn.make(sign_at, "", "", Art.CREAM, next_stop)
		sign.set_meta("read", words)
		sign.draw_more = func(q: Btn, c: Vector2):
			var done: int = Save.fam_day().done.size()
			var room := q.size.x - 190
			Art.text(q, words, Vector2(16 + room / 2, c.y), fit(words, room - 10, 32), Art.INK)
			for i in 3:
				var p := Vector2(q.size.x - 150 + i * 52, c.y)
				q.draw_colored_polygon(Art.snipped(p, 21, 12), Color("4e7f4b") if done > i else Color("d8cfbd"))
				if done > i: q.draw_polyline(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(-2, 8), p + Vector2(11, -9)]), Art.CREAM, 5, true)
		add_child(sign)

var sign_at := Rect2()
func ready_prize() -> bool:
	var d := Save.fam_day()
	return d.done.size() >= 3 and not d.prize

## The five stops of the path with a present at the end.
func road(q: Btn, x0: float, x1: float, y: float) -> void:
	var at := Way.at(Save.cfg)
	q.draw_line(Vector2(x0, y), Vector2(x1, y), Color("f3e2bd"), 14)
	var k := minf(1.0, (x1 - x0) / 5.0 / 40.0)
	for i in 5:
		var p := Vector2(lerpf(x0, x1, i / 5.0), y)
		q.draw_colored_polygon(Art.snipped(p, (19 if i == at else 15) * k, 11), Color("e9b23b") if i < at else Art.CREAM)
		if i == at: Art.number(q, Save.face(), p + Vector2(0, 14 - (0.0 if Art.calm() else absf(sin(t * 3)) * 6)), 48 * maxf(k, 0.8))
	preload("res://scripts/Act.gd").pin(q, "e_gift", Vector2(x1, y - 4), 56 * maxf(k, 0.8))

var newbie := false          # nobody has pressed Play yet
## A finger that taps the Play button, until it was pressed once.
func point_at(go: Btn) -> void:
	if not is_instance_valid(go) or not go.is_inside_tree(): return
	var hand := Control.new()
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.draw.connect(func():
		var down := fposmod(t * 0.8, 1.0) < 0.35
		var at := go.position + Vector2(go.size.x * 0.24, go.size.y * 0.62)
		if down: hand.draw_arc(at, 34 + fposmod(t * 0.8, 1.0) * 60, 0, TAU, 30, Color(Art.CREAM, 0.95), 7, true)
		Fam.fit(hand, Art.pic("e_hand"), at + Vector2(16, 46 if down else 60), Vector2(92, 92)))
	add_child(hand)
	set_meta("hand", hand)

func play_now() -> void:
	wait_for(["hp_go"], 1.3)
	await done_waiting
	if is_inside_tree() and main: main.open("town", {flow = true})

## The sign: goes to a game that was not played yet today.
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

## The name of a game on two lines.
func two(s: String) -> Array: return ["ABC 123", "Journey"] if s.begins_with("ABC") else Array(s.split(" "))

func choose(game: String) -> void:
	Sound.say(["fam_" + game])
	# Long enough to hear the name
	set_process_input(false)
	for b in get_children(): if b is Btn: b.disabled = true
	await get_tree().create_timer(1.0 if Save.on("voice") else 0.1).timeout
	if not is_inside_tree() or main == null: return
	if game in ["town", "bounce", "arcade"]: main.open(game)
	else: main.play(game)

func fit(s: String, w: float, sz: int) -> int:
	while sz > 16 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: sz -= 1
	return sz

func _process(d: float) -> void:
	if newbie and has_meta("hand") and is_instance_valid(get_meta("hand")): get_meta("hand").queue_redraw()
	t += d * (0.4 if Art.calm() else 1.0)
	queue_redraw()
	for c in cards: c.queue_redraw()
	if big and is_instance_valid(big): big.queue_redraw()
	for b in get_children(): if b is Btn and b.draw_more.is_valid(): b.queue_redraw()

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
			win.draw_texture_rect(keep("res://blocky/assets/art/bg_navy_paper.png"), Rect2(Vector2.ZERO, Vector2.ONE * maxf(s.x, s.y)), true)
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

		"bounce":
			var tx: Texture2D = Art.pic("space_sky")
			win.draw_texture_rect_region(tx, Rect2(Vector2.ZERO, s), Rect2(400, 0, 900 * s.x / s.y, 900) if s.x < s.y else Rect2(300, 0, 900, 900 * s.y / s.x))
			Fam.fit(win, Art.pic("e_moon"), Vector2(s.x * 0.74, s.y * 0.22), Vector2.ONE * s.x * 0.36)
			# Up, and up, and up
			var step := s.y * 0.42
			var up := fposmod(t * 0.8, 1.0)
			for i in range(-1, 4):
				var y := s.y - 40 - (i - up) * step
				var x := s.x * (0.3 if posmod(i + int(t * 0.8), 2) == 0 else 0.68)
				Art.panel(win, Rect2(x - s.x * 0.19, y, s.x * 0.38, 22), Color("6aa5c9"))
			var side := int(t * 0.8) % 2
			var from := s.x * (0.68 if side == 0 else 0.3)
			var to := s.x * (0.3 if side == 0 else 0.68)
			Art.runner(win, "num", Save.face(), Vector2(lerpf(from, to, smoothstep(0, 1, up)), s.y - 40 - step + up * step + lerpf(step, 0, up) - sin(up * PI) * step * 0.75 - up * step * 0.0), s.y * 0.26, t * 5, true)
		"arcade":
			# Two cabinets that blink, and somebody at one of them
			win.draw_rect(Rect2(Vector2.ZERO, s), Color("463a66"))
			for x in 8: for y in 2: if (x + y) % 2: win.draw_rect(Rect2(x * s.x / 7 - 8, s.y - 50 + y * 25, s.x / 7, 25), Color("5a4a80"))
			for i in 2:
				var x := s.x * (0.27 + i * 0.46)
				var bw := s.x * 0.4
				var r := Rect2(x - bw / 2, s.y * 0.16, bw, s.y * 0.72)
				Art.panel(win, r, Color(["4e7f4b", "c4472d"][i]))
				win.draw_rect(Rect2(r.position + Vector2(bw * 0.12, r.size.y * 0.2), Vector2(bw * 0.76, r.size.y * 0.36)), Color("1f2333"))
				for k in 3: Art.star(win, r.position + Vector2(bw * (0.26 + k * 0.24), r.size.y * (0.38 + sin(t * 3 + k + i * 2) * 0.09)), bw * 0.075)
				for k in 4: win.draw_circle(r.position + Vector2(bw * (0.18 + k * 0.21), r.size.y * 0.1), 5, Color("fff3c4") if (int(t * 3) + k) % 2 else Color("e9b23b"))
				win.draw_line(Vector2(x, r.position.y + r.size.y * 0.74), Vector2(x + sin(t * 3 + i) * 7, r.position.y + r.size.y * 0.63), Color("d8cfbd"), 6, true)
				win.draw_circle(Vector2(x + sin(t * 3 + i) * 7, r.position.y + r.size.y * 0.62), 9, Color("e9b23b"))
			Art.runner(win, "num", Save.face(), Vector2(s.x * 0.5, s.y - 8), s.y * 0.3, t * 6)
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
