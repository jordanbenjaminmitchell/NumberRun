extends Control
## A snowball fight in Siren City, with the crew. Tap somebody to throw, tap the snow to run out of the way.
## Nobody loses: whoever is hit is a snowman for a moment, and at the end there is hot cocoa for everybody.
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
var game                     # Siren City
var rng := RandomNumberGenerator.new()
var state := "play"          # play, win
var level := 1
var t := 0.0
var hits := 0
var goal := 8
var me := {}
var pal := {}
var kids: Array = []         # {face, x, y, to, h, snow, wait, wind, ph, laugh}
var balls: Array = []        # {from, to, t, long, high, who, aim}
var bits: Array = []         # {p, v, t, r}
var words: Array = []        # {p, s, t}
var rest := 0.0
var run := false             # a finger is leading the player
var hinted := false

func open(g) -> void:
	game = g
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(build)
	Sound.tune("snow")
	begin(1)
	Sound.say(["sb_hi_pc" if Fam.PC else "sb_hi"])

func far_y() -> float: return size.y * 0.53
func near_y() -> float: return size.y - 74

func begin(n: int) -> void:
	level = n
	state = "play"
	hits = 0
	goal = mini(14, 6 + level * 2)
	balls.clear()
	rest = 0
	# The player, their brother or a friend next to them, and the others across the snow
	var mine := Save.face()
	var all: Array = Art.CREW_FACES.filter(func(f): return f != mine)
	var friend: int = -2 if mine == -1 else -1
	all.erase(friend)
	for i in range(all.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var q = all[i]
		all[i] = all[k]
		all[k] = q
	me = kid(mine, size.x * 0.42, near_y(), 190)
	pal = kid(friend, size.x * 0.68, near_y() - 14, 170)
	kids.clear()
	for i in mini(5, 2 + level): kids.append(kid(all[i % all.size()], size.x * (0.2 + 0.6 * i / maxf(1, mini(5, 2 + level) - 1)), far_y() + (i % 2) * size.y * 0.07, 122 + (i % 2) * 14))
	build()

func kid(face: int, x: float, y: float, h: float) -> Dictionary:
	return {face = face, x = x, y = y, to = x, h = h, snow = 0.0, wait = rng.randf_range(1.6, 4.2), wind = 0.0, ph = rng.randf() * 6, laugh = 0.0, go = false, lucky = 0.0}

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(24, 22, 88, 88), "home", "", Color("c4472d"), leave))
	add_child(Btn.make(Rect2(128, 22, 88, 88), "voice", "", Color("2f5d8a"), func(): Sound.say(["sb_hi_pc" if Fam.PC else "sb_hi"])))
	if state == "win":
		var a := Btn.make(Rect2(size.x / 2 - 400, size.y - 130, 390, 104), "", "Again!", Color("4e7f4b"), func(): begin(level + 1))
		a.size_px = 46
		a.picked = true
		add_child(a)
		var b := Btn.make(Rect2(size.x / 2 + 10, size.y - 130, 390, 104), "", "Back to town", Color("c4472d"), leave)
		b.size_px = 42
		add_child(b)

func leave() -> void: game.snow_over()
func back() -> void: leave()

# ---------------------------------------------------------------- playing
func mid(k: Dictionary) -> Vector2: return Vector2(k.x, k.y - k.h * 0.6)

## A tap up in the field throws there, and a tap down in the snow runs there.
func act(p: Vector2) -> void:
	if state != "play": return
	if p.y > size.y * 0.74:
		me.to = clampf(p.x, 80, size.x - 80)
		run = true
		return
	run = false
	throw(p)

func throw(p: Vector2) -> void:
	if state != "play" or rest > 0 or me.snow > 0: return
	rest = 0.32
	hinted = true
	# Whoever stands there is meant. Later on they run, and it has to be aimed better
	var aim := -1
	for i in kids.size():
		if kids[i].snow > 0: continue
		var reach := maxf(64, 150 - level * 16)
		if mid(kids[i]).distance_to(p) < reach and (aim < 0 or mid(kids[i]).distance_to(p) < mid(kids[aim]).distance_to(p)): aim = i
	toss(mid(me) - Vector2(0, 40), p if aim < 0 else mid(kids[aim]), 0.42, 90, "me", aim)
	me.laugh = 0.3
	Sound.play("whoosh", 1.3)

## The space bar throws at whoever is closest from side to side.
func throw_near() -> void:
	var best := {}
	for k in kids: if k.snow <= 0 and (best.is_empty() or absf(k.x - me.x) < absf(best.x - me.x)): best = k
	throw(mid(best) if not best.is_empty() else Vector2(me.x, far_y() - 60))

func toss(from: Vector2, to: Vector2, long: float, high: float, who: String, aim := -1) -> void:
	balls.append({from = from, to = to, t = 0.0, long = long, high = high, who = who, aim = aim})

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	rest = maxf(0, rest - d)
	for k in kids + [me, pal]:
		k.snow = maxf(0, k.snow - d)
		k.laugh = maxf(0, k.laugh - d)
		k.lucky = maxf(0, k.lucky - d)
		k.ph += d * (11 if k.go else 3)
	if state == "play": play(d)
	fly(d)
	for b in bits:
		b.t += d
		b.v.y += 700 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.t < 0.8)
	for w in words: w.t += d
	words = words.filter(func(w): return w.t < 1.1)
	queue_redraw()

func keys() -> float:
	if not Fam.PC: return 0.0
	return clampf(float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)), -1, 1)

func play(d: float) -> void:
	var way := keys()
	if way != 0: me.to = clampf(me.x + way * 60, 80, size.x - 80)
	walk(me, 560, d)
	# The friend runs about and helps a little
	pal.wait -= d
	if pal.snow <= 0:
		if absf(pal.x - pal.to) < 4 and rng.randf() < d * 0.7: pal.to = rng.randf_range(100, size.x - 100)
		if pal.wait < 0:
			pal.wait = rng.randf_range(3.4, 5.4)
			var i := rng.randi() % kids.size()
			if kids[i].snow <= 0: toss(mid(pal) - Vector2(0, 40), mid(kids[i]), 0.55, 110, "pal", i if rng.randf() < 0.6 else -1)
	walk(pal, 240, d)
	for k in kids:
		if k.snow > 0:
			k.go = false
			k.wind = 0
			continue
		if k.wind > 0:
			# The snowball is up in the air for a moment, so there is time to run
			k.go = false
			k.wind -= d
			if k.wind <= 0:
				var at: Dictionary = me if rng.randf() < 0.65 else pal
				toss(k_hand(k), Vector2(clampf(at.x + rng.randf_range(-50, 50), 60, size.x - 60), at.y - 60), maxf(0.85, 1.35 - level * 0.09), 150, "them")
				Sound.play("whoosh", 0.95)
			continue
		k.wait -= d
		if k.wait < 0:
			k.wait = rng.randf_range(2.4, 4.6) * maxf(0.55, 1.1 - level * 0.09)
			k.wind = 0.75
		elif absf(k.x - k.to) < 4 and rng.randf() < d * 1.1: k.to = clampf(k.x + rng.randf_range(-260, 260), 90, size.x - 90)
		walk(k, 110 + level * 26, d)

func k_hand(k: Dictionary) -> Vector2: return Vector2(k.x + k.h * 0.3, k.y - k.h * 1.25)

func walk(k: Dictionary, speed: float, d: float) -> void:
	k.go = k.snow <= 0 and absf(k.to - k.x) > 3
	if k.go: k.x = move_toward(k.x, k.to, speed * d)

func fly(d: float) -> void:
	for b in balls:
		b.t += d / b.long
		# A snowball that is meant for somebody follows them a little
		if b.aim >= 0 and b.aim < kids.size(): b.to = b.to.lerp(mid(kids[b.aim]), minf(1, d * 14))
		if b.t < 1: continue
		splat(b)
	balls = balls.filter(func(b): return b.t < 1)

func splat(b: Dictionary) -> void:
	puff(b.to, 12)
	if b.who == "them":
		for k in [me, pal]: if absf(k.x - b.to.x) < 62 and k.snow <= 0 and k.lucky <= 0 and state == "play":
			k.snow = 1.5
			k.lucky = 3.5      # nobody is hit twice in a row
			Sound.play("splash", 1.2)
			Sound.play("giggle", 1.1)
			if is_same(k, me):
				words.append({p = mid(me) - Vector2(0, 110), s = "Brrr!", t = 0.0})
				me.to = me.x
				run = false
			return
		Sound.play("thud", 1.5)
		return
	for i in kids.size():
		var k: Dictionary = kids[i]
		if k.snow > 0 or (i != b.aim and mid(k).distance_to(b.to) > 58): continue
		k.snow = 1.7
		Sound.play("splash", 1.1)
		Sound.play("giggle", rng.randf_range(0.9, 1.25))
		words.append({p = mid(k) - Vector2(0, 80), s = ["Splat!", "Ha ha!", "Got me!"][rng.randi() % 3], t = 0.0})
		if state != "play": return
		hits += 1
		if hits >= goal: win()
		return
	Sound.play("thud", 1.6)

func win() -> void:
	state = "win"
	Save.earn(3)
	if level > Save.cfg.get_value("snow", "round", 0):
		Save.cfg.set_value("snow", "round", level)
		Save.write()
	Sound.play("win")
	Sound.say(["sb_win"])
	for k in kids + [me, pal]:
		k.snow = 0
		k.wind = 0
		k.go = false
	for i in 40: bits.append({p = Vector2(rng.randf() * size.x, size.y * 0.5), v = Vector2(rng.randf_range(-200, 200), rng.randf_range(-520, -200)), t = 0.0, r = rng.randf_range(5, 11)})
	build.call_deferred()

func puff(p: Vector2, n: int) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = p, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(90, 280) - Vector2(0, 120), t = 0.0, r = rng.randf_range(4, 10)})

# ---------------------------------------------------------------- hands
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.index > 0 and e.pressed: act(e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: act(e.position)
		else: run = false
	elif e is InputEventMouseMotion and run: me.to = clampf(e.position.x, 80, size.x - 80)

func _unhandled_key_input(e: InputEvent) -> void:
	if not Fam.PC or not e.pressed or e.is_echo(): return
	if e.keycode in [KEY_SPACE, KEY_UP, KEY_W, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		if state == "win":
			if e.keycode in [KEY_SPACE, KEY_ENTER]: begin(level + 1)
		else: throw_near()

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var g := size.y * 0.44
	Art.scenery(self, size, 420, "snow", maxf(210, g))
	draw_rect(Rect2(0, g, size.x, size.y - g), Color("e6f0f6"))
	for q in [[0.5, "dbe8f1"], [0.68, "eef5f9"], [0.86, "f8fbfc"]]:
		var p := PackedVector2Array([Vector2(0, size.y)])
		for i in 17: p.append(Vector2(size.x * i / 16.0, size.y * q[0] + sin(i * 1.3 + q[0] * 20) * 9))
		p.append(size)
		draw_colored_polygon(p, Color(q[1]))
	for q in [[0.08, 0.6, 150], [0.93, 0.62, 160]]: Fam.stand(self, "res://art/e_snowman.png", Vector2(size.x * q[0], size.y * q[1]), q[2])
	# Where the next one will land
	for b in balls: if b.who == "them":
		var r := 26 + 26 * clampf(b.t, 0, 1)
		draw_set_transform(Vector2(b.to.x, b.to.y + 62), 0, Vector2(1, 0.34))
		draw_circle(Vector2.ZERO, r, Color(0.2, 0.3, 0.45, 0.28))
		draw_set_transform(Vector2.ZERO)
	for i in kids.size(): if kids[i].y < far_y() + 4: somebody(kids[i])
	wall(size.x * 0.3, far_y() + 26, 0.8)
	wall(size.x * 0.72, far_y() + 26, 0.8)
	for i in kids.size(): if kids[i].y >= far_y() + 4: somebody(kids[i])
	somebody(pal)
	somebody(me)
	if state == "win": for k in kids + [me, pal]: cocoa(Vector2(k.x + k.h * 0.34, k.y - k.h * 0.46 - hop(k)), k.h * 0.17)
	for b in balls:
		var f: float = clampf(b.t, 0, 1)
		var p: Vector2 = b.from.lerp(b.to, f) - Vector2(0, b.high * 4 * f * (1 - f))
		var s := lerpf(30, 58, f) if b.who == "them" else lerpf(54, 28, f)
		Fam.fit(self, Art.pic("k_snowball"), p, Vector2(s, s))
	for b in bits: draw_colored_polygon(Art.snipped(b.p, b.r * (1.2 - b.t), 8), Color("ffffff"))
	for w in words: Art.text(self, w.s, w.p - Vector2(0, w.t * 50), 42, Art.INK, 14)
	hud()

func hop(k: Dictionary) -> float: return 0.0 if Art.calm() or state != "win" else absf(sin(t * 5 + k.ph)) * 26

func somebody(k: Dictionary) -> void:
	var foot := Vector2(k.x, k.y - hop(k))
	Art.shadow(self, Vector2(k.x, k.y), k.h * 0.8)
	if k.snow > 0:
		# A snowman with a face in it, that shakes itself free at the end
		var shake := sin(t * 40) * 5 if k.snow < 0.5 and not Art.calm() else 0.0
		Art.number(self, k.face, foot, k.h)
		var m := foot + Vector2(shake, 0)
		for q in [[0, -0.26, 0.42], [-0.3, -0.5, 0.17], [0.3, -0.46, 0.18], [0, -1.18, 0.26], [0.2, -1.02, 0.14], [-0.22, -1.04, 0.15]]:
			draw_colored_polygon(Art.snipped(m + Vector2(q[0], q[1]) * k.h + Vector2(2, 4), q[2] * k.h, 18), Color(0.2, 0.3, 0.45, 0.16))
			draw_colored_polygon(Art.snipped(m + Vector2(q[0], q[1]) * k.h, q[2] * k.h, 18), Color("fbfdfe"))
		return
	var lean: float = 0.0 if Art.calm() else sin(k.ph) * (0.09 if k.go else 0.025)
	var up: float = absf(sin(k.ph)) * 8 if k.go and not Art.calm() else 0.0
	if k.laugh > 0: lean += 0.16
	draw_set_transform(foot - Vector2(0, up), lean, Vector2.ONE)
	Art.number(self, k.face, Vector2.ZERO, k.h)
	draw_set_transform(Vector2.ZERO)
	if k.wind > 0: Fam.fit(self, Art.pic("k_snowball"), k_hand(k), Vector2.ONE * lerpf(42, 22, k.wind / 0.75))

## A paper mug of cocoa with two marshmallows, and steam.
func cocoa(c: Vector2, r: float) -> void:
	draw_arc(c + Vector2(r * 0.95, r * 0.1), r * 0.5, -PI / 2, PI / 2, 14, Color("9c3524"), r * 0.24, true)
	Art.panel(self, Rect2(c - Vector2(r, r), Vector2(r * 2, r * 2.1)), Color("c4472d"), 0, 0, false)
	draw_set_transform(c - Vector2(0, r * 0.95), 0, Vector2(1, 0.36))
	draw_circle(Vector2.ZERO, r * 1.02, Art.CREAM)
	draw_circle(Vector2.ZERO, r * 0.86, Color("6b3f26"))
	draw_set_transform(Vector2.ZERO)
	for q in [[-0.3, -1.06], [0.28, -0.98]]: draw_colored_polygon(Art.snipped(c + Vector2(q[0], q[1]) * r, r * 0.27, 8), Color("fffdf8"))
	for i in 2:
		var p := PackedVector2Array()
		for k in 7: p.append(c + Vector2((i - 0.5) * r * 0.8 + sin(k * 1.2 + t * (0.0 if Art.calm() else 3.0) + i) * r * 0.16, -r * (1.6 + k * 0.2)))
		draw_polyline(p, Color(1, 1, 1, 0.75), r * 0.13, true)

func wall(x: float, y: float, s: float) -> void:
	for i in 5:
		var c := Vector2(x + (i - 2) * 46 * s, y - (1 - absf(i - 2) * 0.35) * 14)
		draw_colored_polygon(Art.snipped(c + Vector2(2, 5), 34 * s, 16), Color(0.2, 0.3, 0.45, 0.2))
		draw_colored_polygon(Art.snipped(c, 34 * s, 16), Color("fbfdfe"))

func hud() -> void:
	var w := goal * 44 + 40.0
	Art.panel(self, Rect2(size.x / 2 - w / 2, 28, w, 74), Color("2f5d8a"))
	for i in goal: Fam.fit(self, Art.pic("k_snowball"), Vector2(size.x / 2 - w / 2 + 42 + i * 44, 64), Vector2.ONE * (40 if i < hits else 30), Color.WHITE if i < hits else Color(1, 1, 1, 0.25))
	if state == "win": Art.text(self, "Hot cocoa for everybody!", Vector2(size.x / 2, 150), 50, Art.INK, 18)
	elif not hinted and t > 1.0 and kids.size():
		if Fam.PC:
			Keys.arrows(self, Vector2(me.x + 230 if me.x < size.x * 0.6 else me.x - 260, near_y() - 40), 40, Vector2(signf(sin(t * 2)), 0), false)
			Keys.cap(self, Rect2(me.x - 60, me.y - me.h * 1.6, 120, 44), "Space", fmod(t, 1.0) < 0.4)
		else:
			var p := mid(kids[0])
			var down := fmod(t, 1.2) < 0.5
			if down: draw_arc(p, 40, 0, TAU, 28, Color("c4472d"), 7, true)
			Fam.fit(self, Art.pic("e_hand"), p + Vector2(20, 44 if down else 60), Vector2(92, 92))
