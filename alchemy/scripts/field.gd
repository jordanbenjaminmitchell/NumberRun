extends Control
## One siege. Tap or hold the field to use the wand. Tap a bottle, then the field, to throw it.
## The world of the engine is 905 wide (30 to 935) and stands on y = 443. px() and world() go between that and the screen.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
const Siege := preload("res://alchemy/engine/siege.gd")
const Setups := preload("res://alchemy/engine/potion_setups.gd")
const TALL := {minion = 58, runner = 58, bruiser = 88, warden = 62, regenerator = 64, healer = 60, veil = 64, ram = 68, scribe = 62, rival = 84, shield = 72, flyer = 58, construct = 92, burrower = 56, summoner = 64, siphon = 56, bomber = 54, splitter = 62, phantom = 64, harrier = 62, spitter = 62}
const CHEERS := {shattered = "Crack!", pull_followup = "Combo!", armor_followup = "Soft spot!", steam_combo = "Steam!", shatter_combo = "Shatter!", echo_combo = "Again!", wet_combo = "Steam!", ignited = "Whoosh!", exposed = "Found you!", interrupted = "Stopped!", call = "Stopped!", drain = "Stopped!", spit = "Stopped!", dive = "Stopped!", fuse_pause = "Stopped!", fuse_slow = "Fizzle!", fuse_stop = "Fizzle!", blast_half = "Small boom!"}
const DOCK := 128.0
var g
var s
var k := 1.4
var ox := 0.0
var base := 0.0
var t := 0.0
var acc := 0.0
var chosen := "Spell"
var aim := Vector2.INF        # where the finger is, in the world
var finger := -9
var waiting := {}             # a throw that is a moment too early
var resting := false          # the pause card
var over := -1.0              # counts up when the siege has ended
var tray := 0                 # which page of the dock
var slots: Array = []         # [rect, what]
var fx: Array = []
var seen := {}                # foes on the field: id to {x, y, kind, hit}
var gone: Array = []          # foes that run home at dawn
var shake := 0.0
var pose := 0.0
var note := ""
var note_t := 0.0
var help_rest := 0.0
var coach := ""               # the first night shows one thing at a time
var coached := {}
var teach := false
var said := {}
var back_drop := Node2D.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	s = g.sim
	rng.seed = 7
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back_drop.show_behind_parent = true
	back_drop.draw.connect(paint_back)
	add_child(back_drop)
	teach = g.set_up.get("coached", false) != true and s.day == 1
	resized.connect(fit)
	fit()
	for e in s.schedule: P.pic("f_" + e.kind)
	for b in s.stock: if s.stock[b] > 0: P.pic("b_" + b)
	g.sounds.tune("rival" if s.day in [3, 6, 9] else "siege")
	if s.phase == "planning":
		s.start()
		g.keep()
	else: rest()
	for e in s.enemies: seen[e.id] = {x = e.x, y = e.y, kind = e.kind, hit = 0.0, born = 1.0}

func fit() -> void:
	k = clampf(minf(size.x / 905.0, (size.y - DOCK - 60) / 370.0), 0.8, 2.4)
	ox = size.x - 905 * k
	base = size.y - DOCK - 8
	back_drop.queue_redraw()
	make_slots()

func px(w: Vector2) -> Vector2: return Vector2(ox + (w.x - 30) * k, base + (w.y - 522) * k)
func world(p: Vector2) -> Vector2: return Vector2(30 + (p.x - ox) / k, 522 + (p.y - base) / k)

# ---------------------------------------------------------------- the dock
func bottles() -> Array:
	var out := []
	for b in s.stock: if s.stock[b] > 0: out.append(b)
	# Fire and Water keep their place, then whatever there is most of
	out.sort_custom(func(a, b):
		var x: int = {"Fire": 999, "Water": 998}.get(a, s.stock[a])
		var y: int = {"Fire": 999, "Water": 998}.get(b, s.stock[b])
		return x > y if x != y else a < b)
	return out

func make_slots() -> void:
	slots.clear()
	var y := size.y - DOCK + 10
	var h := DOCK - 20
	slots.append([Rect2(14, y, 118, h), "Spell"])
	slots.append([Rect2(140, y, 104, h), "Turret"])
	slots.append([Rect2(size.x - 118, y, 104, h), "bulb"])
	var all: Array = bottles()
	for m in s.unlocked_spells: all.append(m)
	var x := 262.0
	var room := int((size.x - 128 - x) / 104.0)
	if all.size() > room:
		room -= 1
		slots.append([Rect2(size.x - 128 - 92, y, 88, h), "more"])
	var pages := maxi(1, ceili(all.size() / float(maxi(1, room))))
	tray = posmod(tray, pages)
	for i in room:
		var at := tray * room + i
		if at >= all.size(): break
		slots.append([Rect2(x + i * 104, y, 96, h), all[at]])

func press_slot(what: String) -> void:
	match what:
		"more":
			tray += 1
			make_slots()
			g.sounds.play("tap")
		"bulb": helper()
		"Turret":
			if s.deployments_left > 0 and s.turret.life <= 0:
				chosen = "Turret" if chosen != "Turret" else "Spell"
				g.sounds.play("tap")
			else: g.sounds.play("knock")
		_:
			if s.Night.SPELLS.has(what):
				var why: String = s.Magic.block_reason(s, what)
				if why != "":
					g.sounds.play("knock")
					if why.begins_with("Needs"): tell("Not enough mana yet")
					elif why.begins_with("Deploy"): tell("Place your turret first")
					elif why.begins_with("3 "): tell("Three is enough!")
					return
			chosen = what if chosen != what else "Spell"
			g.sounds.play("tap")

## The light bulb picks a good answer and throws it. It only does what the player could do.
func helper() -> void:
	if help_rest > 0 or s.phase != "siege" or over >= 0: return
	var q: Dictionary = Setups.choose(s)
	if q.is_empty():
		var near := {}
		for e in s.enemies: if e.hp > 0 and e.x > 222 and e.x < 931 and (near.is_empty() or e.x < near.x): near = e
		if near.is_empty(): return
		q = {kind = "Spell", point = Vector2(near.x, clampf(near.y - 15, 306, 462))}
	help_rest = 1.0 if s.gentle else 2.5
	g.sounds.play("sparkle", 1.2)
	fx.append({what = "bulb", p = q.point, t = 0.0, long = 0.7})
	use(q.kind, q.point)

# ---------------------------------------------------------------- fingers
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down(e.position, -1)
		else: up(e.position, -1)
	elif e is InputEventMouseMotion and finger == -1: move(e.position)
	elif e is InputEventScreenTouch and e.index > 0:
		# A second finger can pick a bottle while the first one keeps the wand going
		if e.pressed:
			for q in slots: if q[0].grow(4).has_point(e.position): press_slot(q[1])

func down(p: Vector2, who: int) -> void:
	if resting or over >= 0: return
	if Rect2(10, 8, 94, 94).has_point(p):
		g.sounds.play("tap")
		return rest()
	for q in slots: if q[0].grow(4).has_point(p): return press_slot(q[1])
	if p.y > size.y - DOCK: return
	finger = who
	move(p)
	if coach == "bottle" or coach == "steam_pick": return
	if chosen == "Spell": use("Spell", aim)

## On a computer: the numbers pick what is in the dock, the space bar is the light bulb, and P is a rest.
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or resting or over >= 0: return
	if e.keycode == KEY_SPACE: helper()
	elif e.keycode == KEY_P: rest()
	elif e.keycode >= KEY_1 and e.keycode <= KEY_9:
		var list: Array = slots.filter(func(q): return not q[1] in ["bulb", "more"])
		if e.keycode - KEY_1 < list.size(): press_slot(list[e.keycode - KEY_1][1])
	else: return
	get_viewport().set_input_as_handled()

func move(p: Vector2) -> void:
	var w := world(p)
	aim = Vector2(clampf(w.x, 222, 931), clampf(w.y, 308, 531))

func up(p: Vector2, who: int) -> void:
	if finger != who: return
	finger = -9
	if chosen != "Spell" and aim != Vector2.INF:
		# Sliding down to the bottles is a change of mind
		if p.y < size.y - DOCK:
			if chosen == "Turret": place()
			else: use(chosen, aim)
	aim = Vector2.INF

func place() -> void:
	var best := -1
	for i in 3: if absf(s.PADS[i].x - aim.x) < 100 and (best < 0 or absf(s.PADS[i].x - aim.x) < absf(s.PADS[best].x - aim.x)): best = i
	if best >= 0 and s.place_turret(best): chosen = "Spell"

func use(what: String, at: Vector2) -> void:
	if s.phase != "siege": return
	# Close to the turret means: load it
	if s.POTIONS.has(what) and s.turret.life > 0 and at.distance_to(s.PADS[s.turret.pad]) < 52: at = s.PADS[s.turret.pad]
	if s.cast(what, at):
		waiting = {}
		pose = 0.35
		if what != "Spell":
			g.sounds.play("whoosh", 1.0 if s.POTIONS.has(what) else 1.3)
			if chosen == what: chosen = "Spell"
			make_slots()
	elif s.cast_cooldown > 0 and what != "Spell": waiting = {what = what, at = at, t = 0.8}

func tell(words: String) -> void:
	note = words
	note_t = 2.2

# ---------------------------------------------------------------- time
func _process(d: float) -> void:
	d = minf(d, 0.1)
	if not resting:
		t += d
		step(d)
	queue_redraw()

func step(d: float) -> void:
	shake = maxf(0, shake - d * 3)
	pose = maxf(0, pose - d)
	note_t = maxf(0, note_t - d)
	help_rest = maxf(0, help_rest - d)
	for f in fx: f.t += d
	fx = fx.filter(func(f): return f.t < f.long)
	for f in gone:
		f.x += d * (170 + f.fast)
		f.t += d
	if over >= 0:
		over += d
		if over > 2.6:
			set_process(false)
			g.carry_on()
		return
	if teach: lesson()
	if coach != "" and coach != "wand" and coach != "help": return events()
	if finger != -9 and chosen == "Spell" and aim != Vector2.INF: use("Spell", aim)
	if not waiting.is_empty():
		waiting.t -= d
		if waiting.t <= 0: waiting = {}
		else: use(waiting.what, waiting.at)
	acc += d
	while acc >= 1.0 / 60:
		s.tick(1.0 / 60)
		acc -= 1.0 / 60
	events()
	var now := {}
	for e in s.enemies:
		var old = seen.get(e.id)
		if old == null:
			old = {x = e.x, y = e.y, kind = e.kind, hit = 0.0, born = 0.0}
			if e.x < 900 and e.kind != "rival": fx.append({what = "puff", p = Vector2(e.x, e.y - 20), t = 0.0, long = 0.6, r = 34})
		old.hit = maxf(0, old.hit - d)
		old.born += d
		old.x = e.x
		old.y = lerpf(old.y, e.y, minf(1, d * 9))
		now[e.id] = old
	if s.phase == "siege": seen = now
	if s.clock > 17 and not said.has("rush"):
		said.rush = true
		tell("Here comes a big rush!")
		if g.sounds.quiet(): g.say(["u_rush"])
	if s.hp < 35 and not said.has("low"):
		said.low = true
		if g.sounds.quiet(): g.say(["u_low"])
	if s.phase in ["victory", "defeat"]: finish()

func finish() -> void:
	over = 0.0
	finger = -9
	coach = ""
	if teach:
		g.set_up.coached = true
		g.Keep.keep_settings(g.set_up)
	for id in seen: gone.append({x = seen[id].x, y = seen[id].y, kind = seen[id].kind, t = randf(), fast = randf() * 90})
	seen = {}
	g.keep()
	if s.phase == "victory":
		g.sounds.play("win")
		var mine: Dictionary = g.set_up
		mine.best = maxi(int(mine.get("best", 0)), s.day)
		g.Keep.keep_settings(mine)
	else:
		g.sounds.play("dizzy")
		shake = 1.5

func events() -> void:
	for e in s.events:
		match e.type:
			"cast": if e.kind == "Spell": g.sounds.play("pop", randf_range(1.5, 1.8))
			"impact":
				var r: float = e.get("radius", 60)
				fx.append({what = "splat" if s.POTIONS.has(e.kind) else "zap", p = e.pos, r = r, kind = e.kind, t = 0.0, long = 0.55 if e.kind != "Spell" else 0.28, n = fx.size()})
				if s.POTIONS.has(e.kind): g.sounds.play({"Fire": "thud", "Earth": "thud", "Iron": "bong", "Lead": "bong", "Cannonball": "bong", "Air": "whoosh", "Sandstorm": "whoosh", "Saltpeter": "bong", "Fulminate": "bong", "VolatileSpirits": "bong", "Time": "ding", "SolarClock": "ding"}.get(e.kind, "splash"), randf_range(0.9, 1.1))
				elif e.kind != "Spell": g.sounds.play("sparkle", 1.1)
			"reaction":
				fx.append({what = "word", p = e.pos - Vector2(0, 60), s = "Steam!", t = 0.0, long = 1.1})
				g.sounds.play("squeak", 0.7)
				coached.steam = true
			"hit": if seen.has(e.enemy): seen[e.enemy].hit = 0.12
			"death":
				fx.append({what = "bye", p = e.pos - Vector2(0, 24), kind = e.kind, t = 0.0, long = 0.7, n = randi() % 99})
				g.sounds.play("pop", randf_range(0.8, 1.25))
			"counter":
				fx.append({what = "word", p = e.pos - Vector2(0, 76), s = CHEERS.get(e.kind, "Nice!"), t = 0.0, long = 1.0})
				if CHEERS.get(e.kind, "") == "Stopped!": g.sounds.play("boing", 1.2)
			"tower_shot", "turret_shot", "turret_link": fx.append({what = "bolt", p = e.pos, from = e.from, kind = e.get("kind", "Spell"), t = 0.0, long = 0.16})
			"turret_pulse": fx.append({what = "zap", p = e.pos, r = e.radius, kind = e.kind, t = 0.0, long = 0.35, n = 0})
			"tower_hit":
				shake = minf(1.0, shake + e.get("amount", 3) * 0.12)
				g.sounds.play("bump")
			"deploy":
				g.sounds.play("trade")
				coached.turret = true
			"load":
				g.sounds.play("ding")
				tell("Loaded! %d shots" % s.turret.shots)
			"turret_expired": tell("The turret is all done")
			"empty": tell("No more of those")
			"rival_arrived":
				tell("The rival is here!")
				g.say(["u_rival"])
				g.sounds.play("bong", 0.8)
			"rival_warning": fx.append({what = "word", p = Vector2(s.rival.x, 250), s = "Now!", t = 0.0, long = 1.0})
			"rival_cast", "moon_cast":
				fx.append({what = "zap", p = e.pos, r = 110, kind = s.route, t = 0.0, long = 0.6, n = 0})
				g.sounds.play("whoosh", 0.7)
			"rival_interrupted": g.sounds.play("boing", 1.2)
			"rival_routed":
				tell("The rival ran away!")
				g.say(["u_routed"])
				g.sounds.play("win", 1.2)
			"synergy_discovered": tell("New trick: " + s.Synergies.DATA[e.id].title + "!")
			"contract_counter_done": tell("Deal done!")
	s.events.clear()

# ---------------------------------------------------------------- the first night
func coach_on(what: String, line: String) -> void:
	if coach == what: return
	s.cast_cooldown = 0.0
	coach = what
	if line != "": g.say([line])

func lesson() -> void:
	var alive: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x < 880)
	if coach == "" :
		if not coached.has("wand") and alive.size(): coach_on("wand", "u_t_wand")
		elif coached.has("wand") and not coached.has("bottle") and s.clock > 7 and alive.size() >= 2 and s.stock.get("Fire", 0) > 0: coach_on("bottle", "u_t_bottle")
		elif coached.has("bottle") and not coached.has("turret") and s.clock > 11.5 and s.deployments_left > 0: coach_on("turret", "u_t_turret")
		elif coached.has("turret") and not coached.has("water") and s.clock > 14 and alive.size() >= 3 and s.stock.get("Water", 0) > 0: coach_on("water", "u_t_water")
		elif coached.has("water") and not coached.has("steam") and s.stock.get("Fire", 0) > 0 and alive.any(func(e): return e.wet > 1): coach_on("steam", "u_t_steam")
		elif coached.has("water") and not coached.has("help") and s.clock > 21: coach_on("help", "u_t_help")
	match coach:
		"wand":
			if s.stats.basic_casts >= 3 or s.clock > 6.5: done("wand")
		"bottle":
			if chosen == "Fire" and not said.has("throw"):
				said.throw = true
				g.say(["u_t_throw"])
			if s.stats.throws > 0: done("bottle")
		"turret": if s.turret.life > 0: done("turret")
		"water": if s.projectiles.any(func(p): return p.kind == "Water"): done("water")
		"steam": if s.projectiles.any(func(p): return p.kind == "Fire"): done("steam")
		"help": if s.clock > 25 or help_rest > 0: done("help")

func done(what: String) -> void:
	coached[what] = true
	coach = ""
	g.sounds.play("ding")

## Where the paper hand points.
func hand_at() -> Vector2:
	var slot := func(n: String) -> Vector2:
		for q in slots: if q[1] == n: return q[0].get_center()
		return Vector2.INF
	var crowd := func() -> Vector2:
		var best := Vector2.INF
		var n := 0
		for a in s.enemies:
			if a.hp <= 0 or a.x < 240 or a.x > 900: continue
			var c := 0
			for b in s.enemies: if b.hp > 0 and absf(a.x - b.x) < 80: c += 1
			if c > n:
				n = c
				best = Vector2(a.x, a.y - 15)
		return px(best) if best != Vector2.INF else best
	match coach:
		"wand", "": return crowd.call()
		"bottle", "steam": return crowd.call() if chosen == "Fire" else slot.call("Fire")
		"water": return crowd.call() if chosen == "Water" else slot.call("Water")
		"turret": return px(s.PADS[1]) if chosen == "Turret" else slot.call("Turret")
		"help": return slot.call("bulb")
	return Vector2.INF

# ---------------------------------------------------------------- pausing
func rest() -> void:
	if over >= 0 or resting: return
	resting = true
	finger = -9
	aim = Vector2.INF
	g.keep()
	var c := size / 2
	var card := Control.new()
	card.name = "Rest"
	card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	card.mouse_filter = MOUSE_FILTER_STOP
	card.draw.connect(func():
		card.draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.2, 0.55))
		P.panel(card, Rect2(c - Vector2(300, 220), Vector2(600, 440)), P.CREAM)
		P.title(card, "Time for a rest", c - Vector2(0, 160), 54, 0)
		P.text(card, "Your game is saved.", c - Vector2(0, 98), 26, P.GREY))
	add_child(card)
	card.add_child(Key.make(Rect2(c.x - 240, c.y - 64, 480, 112), "next", "Keep playing", P.GREEN, func():
		resting = false
		card.queue_free()))
	card.add_child(Key.make(Rect2(c.x - 240, c.y + 72, 232, 96), "home", "Leave", P.RED, func(): g.go("title")))
	var snd := Key.make(Rect2(c.x + 8, c.y + 72, 232, 96), "music", "Music", P.BLUE, func(): g.flip("music"))
	snd.draw_more = func(q, _m): q.faint = not g.on("music")
	card.add_child(snd)

func back() -> bool:
	if resting:
		return false
	rest()
	return true

# ---------------------------------------------------------------- drawing
func paint_back() -> void:
	var q := back_drop
	var road := px(Vector2(30, 430)).y
	var sky := P.pic("night")
	var z := maxf(size.x / sky.get_width(), road / sky.get_height() * 1.05)
	q.draw_texture_rect(sky, Rect2(0, road - sky.get_height() * z * 0.98, sky.get_width() * z, sky.get_height() * z), false)
	for n in [["far", 0.72, 8], ["wood", 0.66, 6]]:
		var tx := P.pic(n[0])
		var h: float = tx.get_height() * n[1] * k * 0.62
		var w := h * tx.get_width() / tx.get_height()
		var x := -120.0
		while x < size.x:
			q.draw_texture_rect(tx, Rect2(x, road - h + n[2], w, h), false)
			x += w
	var gr := P.pic("ground")
	var gh := size.y - road
	var gw := gh * gr.get_width() / gr.get_height() * 0.9
	var x2 := 0.0
	while x2 < size.x:
		q.draw_texture_rect(gr, Rect2(x2, road, gw, gh), false)
		x2 += gw
	if s.day >= 3:
		# The bridge for those who come along the top
		var a := px(Vector2(355, 446))
		var b := px(Vector2(424, 400))
		var e := Vector2(size.x + 20, b.y)
		for i in 7:
			var x := lerpf(b.x + 20, size.x, i / 6.0)
			q.draw_rect(Rect2(x, b.y, 9 * k, px(Vector2(0, 446)).y - b.y), Color("6b4228"))
		q.draw_polyline(PackedVector2Array([a + Vector2(2, 5), b + Vector2(2, 5), e + Vector2(2, 5)]), P.SHADE, 13 * k)
		q.draw_polyline(PackedVector2Array([a, b, e]), Color("a8713f"), 11 * k)
		q.draw_polyline(PackedVector2Array([a - Vector2(0, 3 * k), b - Vector2(0, 3 * k), e - Vector2(0, 3 * k)]), Color("c08a52"), 3 * k)

func tower() -> void:
	var tx := P.pic("tower")
	var h := 300 * k
	var w := h * tx.get_width() / tx.get_height()
	var at := px(Vector2(88, 152))
	if not P.calm: at.x += sin(t * 50) * 5 * minf(1, shake)
	draw_texture_rect(tx, Rect2(at, Vector2(w, h)), false, Color.WHITE.lerp(Color("ffb0a0"), minf(1, shake) * 0.5))
	# Plasters for where it hurts
	for i in int((100 - s.hp) / 22.0): plaster(px([Vector2(130, 330), Vector2(178, 290), Vector2(126, 396), Vector2(172, 372)][i]), [0.4, -0.5, -0.3, 0.6][i])
	P.hero(self, g.hero(), px(Vector2(214, 357)), 54 * k, t * (8 if over >= 0 and s.phase == "victory" else 2.4), 0.16 * minf(1, pose * 4), over >= 0 and s.phase == "victory")

func plaster(c: Vector2, a: float) -> void:
	draw_set_transform(c, a)
	draw_rect(Rect2(Vector2(-15, -6) * k + Vector2(1, 3), Vector2(30, 12) * k), P.SHADE)
	draw_rect(Rect2(Vector2(-15, -6) * k, Vector2(30, 12) * k), Color("e6c39a"))
	draw_rect(Rect2(Vector2(-6, -6) * k, Vector2(12, 12) * k), Color("f4e2c8"))
	draw_set_transform(Vector2.ZERO)

func tint(kind: String) -> Color:
	if s.POTIONS.has(kind): return s.POTIONS[kind].color
	if s.Night.SPELLS.has(kind): return Color(s.Night.SPELLS[kind].color)
	return Color("fff0b8")

func _draw() -> void:
	if s == null: return
	if over >= 0 and s.phase == "victory": draw_rect(Rect2(0, 0, size.x, size.y), Color(1.0, 0.78, 0.5, minf(0.32, over * 0.3)))
	else: draw_rect(Rect2(0, 0, size.x, size.y), Color(1.0, 0.7, 0.5, 0.13 * pow(s.clock / 30.0, 2)))
	for z in s.zones: puddle(z)
	pads()
	if s.schedule.any(func(q): return q.kind == "rival") and s.clock > 5 and s.rival_outcome != "routed": perch()
	tower()
	for c in s.constructs: helper_out(c)
	var list: Array = s.enemies.filter(func(e): return e.hp > 0 and seen.has(e.id))
	list.sort_custom(func(a, b): return a.y < b.y if a.y != b.y else a.id < b.id)
	for e in list: foe(e)
	for f in gone: runaway(f)
	for p in s.projectiles: flying(p)
	for f in fx: effect(f)
	weather()
	aiming()
	hud()
	dock()
	if teach and coach != "": pointer()
	if note_t > 0 and over < 0: P.text(self, note, Vector2(size.x / 2, 152), 34, P.INK, true)

func perch() -> void:
	var c := px(Vector2(812, 446))
	for q in [[0, 60, 66], [6, 28, 58], [-4, -4, 52], [2, -34, 46]]:
		var m := c + Vector2(q[0], -50 + q[1]) * k
		draw_colored_polygon(P.snipped(m + Vector2(2, 5), q[2] * k * 0.9, 11, 0.5), P.SHADE)
		draw_colored_polygon(P.snipped(m, q[2] * k * 0.9, 11, 0.5), Color("8d87a4").lightened(0.07 * (1 - q[1] / 34.0)))

func puddle(z: Dictionary) -> void:
	var c := px(Vector2(z.x, 446))
	var r: float = z.radius * k
	var a := clampf(z.life, 0, 1)
	var col := tint(z.kind)
	draw_colored_polygon(P.splat(c, r, int(z.x), 0.3), Color(col.darkened(0.25), 0.45 * a))
	draw_colored_polygon(P.splat(c - Vector2(0, 3), r * 0.86, int(z.x) + 2, 0.28), Color(col, 0.55 * a))
	if P.calm: return
	for i in 5:
		var f := fposmod(t * 0.55 + i * 0.2, 1.0)
		draw_colored_polygon(P.snipped(c + Vector2((i - 2) * r * 0.36 + sin(t * 2 + i) * 5, -f * 58 * k), (11 - f * 5) * k * 0.8, 9), Color(col.lightened(0.35), 0.5 * a * (1 - f)))

func pads() -> void:
	var show: bool = chosen == "Turret"
	for i in 3:
		var c := px(s.PADS[i])
		if show:
			var b: Vector2 = s.TurretTools.bounds(s, i)
			var hot: bool = aim != Vector2.INF and absf(aim.x - s.PADS[i].x) < 100
			if hot: draw_rect(Rect2(px(Vector2(b.x, 0)).x, px(Vector2(0, 300)).y, (b.y - b.x) * k, 150 * k), Color(P.GOLD, 0.16))
			P.ring(self, c, (34 + (0.0 if P.calm else sin(t * 6) * 4)) * k, P.GOLD, 7, 0.45)
		draw_colored_polygon(P.snipped(c + Vector2(1, 4), 25 * k, 16, 0.4), P.SHADE)
		draw_colored_polygon(P.snipped(c, 25 * k, 16, 0.4), Color("c08a52") if show else Color("8a6a50"))
		draw_colored_polygon(P.snipped(c, 16 * k, 14, 0.4), Color("6b4a34"))
	if s.turret.life > 0:
		var c := px(s.PADS[s.turret.pad])
		P.fit(self, "g_turret", c - Vector2(0, 14 * k), Vector2.ONE * 58 * k)
		var a := 0.0
		for e in s.enemies: if e.id == s.turret.target: a = clampf((px(Vector2(e.x, e.y - 20)) - c + Vector2(0, 24 * k)).angle(), -0.9, 0.5) if e.x > s.PADS[s.turret.pad].x else clampf((c - Vector2(0, 24 * k) - px(Vector2(e.x, e.y - 20))).angle(), -0.5, 0.9)
		var flip := 1.0
		for e in s.enemies: if e.id == s.turret.target and e.x < s.PADS[s.turret.pad].x: flip = -1.0
		draw_set_transform(c - Vector2(0, 26 * k), a, Vector2(flip, 1))
		P.fit(self, "g_barrel", Vector2(4 * k, 0), Vector2.ONE * 62 * k)
		draw_set_transform(Vector2.ZERO)
		P.ring(self, c - Vector2(0, 24 * k), 33 * k, Color(P.INK, 0.35), 7)
		P.ring(self, c - Vector2(0, 24 * k), 33 * k, P.GOLD, 5, 1.0, -PI / 2, -PI / 2 + TAU * s.turret.life / maxf(0.1, s.turret.duration))
		if s.turret.shots > 0:
			P.fit(self, "b_" + s.turret.load, c + Vector2(34, -42) * k, Vector2.ONE * 28 * k)
			P.text(self, str(s.turret.shots), c + Vector2(34, -18) * k, 24, P.CREAM)

func helper_out(c: Dictionary) -> void:
	var at := px(Vector2(c.x, 446))
	var left: float = c.life / maxf(0.1, c.max_life)
	if c.kind in ["Snare", "MawOfNight", "PrismSplitter"]:
		var r := 90 * k
		if c.kind == "MawOfNight":
			for i in 3: draw_colored_polygon(P.splat(at - Vector2(0, 8), r * (1 - i * 0.26), i + int(t * 6), 0.32), Color([Color("2b2050"), Color("4b3a86"), Color("7d5cff")][i], 0.75))
		P.fit(self, "m_" + c.kind, at - Vector2(0, 34 * k), Vector2.ONE * 46 * k)
	else:
		P.shadow(self, at, 60 * k)
		var bob := 0.0 if P.calm else sin(t * 5) * 4
		var high := 40.0 if c.kind in ["NeedlewingConstruct", "BombardDrone"] else 0.0
		P.fit(self, "c_" + c.kind, at - Vector2(0, (34 + high) * k - bob), Vector2.ONE * 74 * k)
	P.ring(self, at + Vector2(0, 8), 20 * k, P.GOLD, 4, 0.5, -PI / 2, -PI / 2 + TAU * left)

func foe(e: Dictionary) -> void:
	var m: Dictionary = seen[e.id]
	var h: float = TALL.get(e.kind, 60) * k * (0.72 if e.max_hp <= 24 else 1.0)
	var foot := px(Vector2(m.x, m.y + 4))
	var up: bool = e.get("air", false)
	var hidden: bool = e.get("buried", false)
	var a := 1.0
	if e.veiled and e.status.get("reveal", 0) <= 0 and e.x >= s.TOWER_X + 80: a = 0.45
	if s.Roster.phased(e): a = 0.45
	if e.kind != "rival": P.shadow(self, px(Vector2(m.x, 447 if m.y > 420 or up else m.y + 4)), h * (0.6 if up else 0.85), 0.6 if up else 1.0)
	if hidden:
		for i in 3: draw_colored_polygon(P.snipped(foot + Vector2((i - 1) * 15, -5 - (6 if i == 1 else 0)) * k, 13 * k, 9, 0.7), Color("7a5a3e").lightened(i * 0.05))
		return
	var walk: float = t * (9 if e.kind in ["runner", "harrier"] else 6) + e.id * 1.7
	var still: bool = e.stun > 0 or e.sleep > 0 or P.calm
	var hop := 0.0 if still else absf(sin(walk)) * (3.5 if not up else 6.0) * k
	var lean := 0.0 if still else sin(walk) * 0.07
	if e.x <= s.TOWER_X + 1 and e.windup >= 0: lean -= 0.22 * (1 - clampf(e.windup, 0, 1))
	if e.role_state == "charge": lean -= 0.18
	var tall := 1.0 + (0.14 if m.hit > 0 else 0.0)
	var born := minf(1.0, m.born * 5)
	var tx := P.pic("f_" + e.kind)
	var col := Color(1, 1, 1, a)
	if e.kind == "rival": col = Color.WHITE.lerp(tint(s.route), 0.5)
	if e.wet > 0: col = col * Color(0.72, 0.88, 1.15)
	if e.burn > 0 or e.effects.values().any(func(q): return q.get("burn", 0) > 0): col = col * Color(1.2, 0.85, 0.7)
	if e.sleep > 0: col = col * Color(0.8, 0.78, 1.0)
	if m.hit > 0.05: col = Color(1.6, 1.6, 1.6, a)
	draw_set_transform(foot - Vector2(0, hop), lean, Vector2(born * (2 - tall) * (-1 if e.confuse > 0 else 1), born * tall))
	draw_texture_rect(tx, Rect2(-h * 0.53, -h, h * 1.06, h * 1.06), false, col)
	draw_set_transform(Vector2.ZERO)
	var head := foot - Vector2(0, h + 6 + hop)
	if e.shield > 0.5: P.ring(self, foot - Vector2(0, h * 0.48), h * 0.6, Color("8fd8f0", 0.85), 5)
	if e.armor < e.base_armor - 0.5: P.fit(self, "i_Acid", foot + Vector2(h * 0.36, -h * 0.2), Vector2.ONE * 17 * k)
	if e.get("contract_target", false): P.star(self, head - Vector2(0, 18), 15)
	if e.hp < e.max_hp - 0.5:
		var w := maxf(34, h * 0.62)
		draw_rect(Rect2(head.x - w / 2 - 2, head.y - 5, w + 4, 10), Color(P.INK, 0.75))
		draw_rect(Rect2(head.x - w / 2, head.y - 3, w * clampf(e.hp / e.max_hp, 0, 1), 6), P.GREEN.lightened(0.25) if e.hp > e.max_hp * 0.5 else P.GOLD if e.hp > e.max_hp * 0.25 else P.RED)
	if e.sleep > 0: P.text(self, "Zz", head - Vector2(-12, 14 + (0.0 if P.calm else sin(t * 3) * 4)), 26, P.CREAM)
	elif e.confuse > 0 or e.stun > 0.2: for i in 3: draw_colored_polygon(P.star_points(head + Vector2(cos(t * 6 + i * 2.1) * 20, sin(t * 6 + i * 2.1) * 6 - 6), 7), P.GOLD)
	# Something is about to happen: a burst with a mark in it that fills up
	var telling: bool = e.windup >= 0 and (e.kind == "rival" or e.role_state == "tell") or e.role_state == "charge"
	if telling and not still or telling and P.calm:
		var c := head - Vector2(0, 24)
		var beat := 1.0 + (0.0 if P.calm else sin(t * 14) * 0.1)
		draw_colored_polygon(P.star_points(c, 25 * beat, 0.66, 9), P.INK)
		draw_colored_polygon(P.star_points(c, 21 * beat, 0.66, 9), P.RED)
		P.text(self, "!", c, 28, P.CREAM)

func runaway(f: Dictionary) -> void:
	var h: float = TALL.get(f.kind, 60) * k
	draw_set_transform(px(Vector2(f.x, f.y)) - Vector2(0, absf(sin(f.t * 13)) * 12), sin(f.t * 13) * 0.12, Vector2(-1, 1))
	var tired: bool = s.phase == "defeat"
	draw_texture_rect(P.pic("f_" + f.kind), Rect2(-h * 0.53, -h, h * 1.06, h * 1.06), false, Color.WHITE if not tired else Color(1, 1, 1, maxf(0, 1 - over * 0.5)))
	draw_set_transform(Vector2.ZERO)

func flying(p: Dictionary) -> void:
	var f := clampf(p.elapsed / maxf(0.01, p.duration), 0, 1)
	var at := px(p.from.lerp(p.to, f))
	if p.kind == "Spell":
		draw_line(px(p.from.lerp(p.to, maxf(0, f - 0.3))), at, Color("fff0b8", 0.7), 6, true)
		draw_colored_polygon(P.star_points(at, 13 * k * 0.8, 0.45, 5, t * 9), P.GOLD)
		return
	at.y -= sin(f * PI) * 90 * k
	draw_set_transform(at, 0.0 if P.calm else f * 9)
	P.fit(self, "b_" + p.kind, Vector2.ZERO, Vector2.ONE * 42 * k)
	draw_set_transform(Vector2.ZERO)

func effect(f: Dictionary) -> void:
	var q: float = f.t / f.long
	var c := px(f.p)
	match f.what:
		"splat":
			var col := tint(f.kind)
			var r: float = f.r * k * (1 - pow(1 - q, 3))
			draw_colored_polygon(P.splat(c, r, f.n), Color(col.darkened(0.15), 0.55 * (1 - q)))
			draw_colored_polygon(P.splat(c, r * 0.72, f.n + 3), Color(col.lightened(0.25), 0.75 * (1 - q)))
			if not P.calm:
				for i in 9:
					var a: float = TAU * i / 9 + f.n
					draw_colored_polygon(P.snipped(c + Vector2.from_angle(a) * r * (0.8 + 0.4 * q) + Vector2(0, q * q * 50), maxf(1.5, 9 * (1 - q)) * k * 0.8, 7), Color(col, 1 - q))
		"zap":
			P.ring(self, c, f.r * k * (0.4 + 0.6 * q), Color(tint(f.kind).lightened(0.2), 0.8 * (1 - q)), 7 * (1 - q) + 1)
			if f.kind == "Spell": for i in 6: draw_colored_polygon(P.star_points(c + Vector2.from_angle(TAU * i / 6 + 0.4) * f.r * k * 0.5 * q, maxf(1, 9 * (1 - q))), P.GOLD)
			elif s.Night.SPELLS.has(f.kind): P.fit(self, "m_" + f.kind, c - Vector2(0, 30 * q), Vector2.ONE * 60 * k * (1 - q * 0.4), Color(1, 1, 1, 1 - q))
		"bye":
			for i in 8:
				var v := Vector2.from_angle(TAU * i / 8 + f.n) * 60 * q * k + Vector2(0, q * q * 60)
				draw_set_transform(c + v, q * 8 + i)
				draw_rect(Rect2(-5, -4, 10, 8), Color([P.RED, P.GOLD, P.BLUE, P.GREEN, P.CREAM, P.PINK][i % 6], 1 - q * q))
			draw_set_transform(Vector2.ZERO)
			P.fit(self, "g_steam", c, Vector2.ONE * (50 + 40 * q) * k * 0.8, Color(1, 1, 1, 0.85 * (1 - q)))
			P.fit(self, "g_coin", c - Vector2(0, 50 * q * k), Vector2.ONE * 19 * k, Color(1, 1, 1, 1 - q * q))
		"puff": P.fit(self, "g_steam", c, Vector2.ONE * f.r * 2 * k * (0.6 + q * 0.6), Color(0.86, 0.8, 1, 0.9 * (1 - q)))
		"bolt": draw_line(px(f.from), c, Color(tint(f.kind).lightened(0.3), 1 - q), 6 * (1 - q) + 2, true)
		"bulb": P.ring(self, c, 60 * (1 - q) * k + 8, P.GOLD, 6)
		"word":
			var sz := int(34 * (1.0 + 0.3 * maxf(0, 0.2 - q) * 5))
			var at := c - Vector2(0, q * 34)
			draw_string_outline(P.font, at - Vector2(P.wide(f.s, sz) / 2, 0), f.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 11, Color(P.CREAM, minf(1, 3 - q * 3)))
			draw_string(P.font, at - Vector2(P.wide(f.s, sz) / 2, 0), f.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(P.RED, minf(1, 3 - q * 3)))

func weather() -> void:
	if P.calm: return
	var b: Dictionary = s.buffs
	var kinds := {Snowfall = Color("ffffff"), AcidRain = Color("9fd45a"), Heatwave = Color("f28a2e"), GoldenHaze = Color("f1c45b"), Tailwind = Color("d5f7ff"), Thundercloud = Color("d5d8ff")}
	for n in kinds:
		if b.get(n, 0) <= 0: continue
		for i in 26:
			var fall := fposmod(t * (0.35 if n != "Tailwind" else 0.8) + i * 0.137, 1.0)
			var at := Vector2(fposmod(i * 211.0 + (t * 320 if n == "Tailwind" else sin(t + i) * 24), size.x), fall * base if n != "Tailwind" else 180 + i * 17.0)
			if n in ["Tailwind"]: draw_line(at, at - Vector2(46, 0), Color(kinds[n], 0.6), 4, true)
			elif n == "Thundercloud": if i < 3 and fmod(t + i * 0.33, 1.0) < 0.12: draw_polyline(PackedVector2Array([Vector2(at.x, 90), Vector2(at.x - 24, 230), Vector2(at.x + 14, 240), Vector2(at.x - 10, px(Vector2(0, 440)).y)]), P.GOLD, 7)
			else: draw_colored_polygon(P.snipped(at, 6, 6), Color(kinds[n], 0.8))
	if b.get("EclipseGloom", 0) > 0 or b.get("MagnetStorm", 0) > 0: draw_rect(Rect2(0, 0, size.x, base), Color(0.12, 0.08, 0.3, 0.3))

func aiming() -> void:
	if aim == Vector2.INF or chosen in ["Spell", "Turret"] or over >= 0: return
	var c := px(aim)
	var load_it: bool = s.POTIONS.has(chosen) and s.turret.life > 0 and aim.distance_to(s.PADS[s.turret.pad]) < 52
	if load_it:
		c = px(s.PADS[s.turret.pad])
		P.ring(self, c - Vector2(0, 20 * k), 44 * k, P.GOLD, 8)
		P.text(self, "Load it!", c - Vector2(0, 84 * k), 34, P.INK, true)
		return
	var r: float = s.POTIONS[chosen].radius + s.bonuses.get("potion_radius", 0) if s.POTIONS.has(chosen) else maxf(34.0, s.Magic.aim_preview(chosen).get("radius", 60))
	var n := 0
	for e in s.enemies:
		if e.hp <= 0 or Vector2(e.x, e.y - 12).distance_to(aim) > r: continue
		n += 1
		P.ring(self, px(Vector2(e.x, e.y + 2)), 24 * k, P.GOLD, 5, 0.4)
	draw_colored_polygon(P.snipped(c, r * k, 30), Color(tint(chosen), 0.22))
	P.ring(self, c, r * k, Color(P.CREAM, 0.95), 5)
	var from := px(s.ORIGIN)
	var arc := PackedVector2Array()
	for i in 19: arc.append(from.lerp(c, i / 18.0) - Vector2(0, sin(i / 18.0 * PI) * 90 * k))
	for i in range(0, 18, 2): draw_line(arc[i], arc[i + 1], Color(P.CREAM, 0.8), 5, true)
	if n > 1: P.text(self, str(n), c - Vector2(0, r * k + 26), 36, P.INK, true)

func bar(at: Vector2, w: float, pic: String, part: float, col: Color, label: String) -> void:
	P.panel(self, Rect2(at, Vector2(w, 46)), P.CREAM)
	draw_rect(Rect2(at + Vector2(42, 11), Vector2(w - 52, 24)), Color("d9ceb6"))
	draw_rect(Rect2(at + Vector2(42, 11), Vector2((w - 52) * clampf(part, 0, 1), 24)), col)
	P.fit(self, pic, at + Vector2(20, 23), Vector2(52, 52))
	P.text(self, label, at + Vector2(42 + (w - 52) / 2, 23), 22, P.INK if part < 0.5 else P.CREAM)

func hud() -> void:
	# The pause button
	var b := Rect2(18, 16, 76, 76)
	P.panel(self, b, P.RED)
	for x in [-11, 11]: draw_line(b.get_center() + Vector2(x, -17), b.get_center() + Vector2(x, 17), P.CREAM, 11)
	bar(Vector2(112, 16), 218, "g_heart", s.hp / 100.0, P.RED, str(ceili(s.hp)))
	bar(Vector2(112, 68), 218, "g_mana", s.mana / maxf(1, s.max_mana()), P.BLUE, str(int(s.mana)))
	# The night goes by from the moon to the sun
	var r := Rect2(372, 34, size.x - 372 - 236, 28)
	P.panel(self, r.grow(6), Color("2a2550"))
	for q in [10, 20]: draw_line(Vector2(r.position.x + r.size.x * q / 30.0, r.position.y), Vector2(r.position.x + r.size.x * q / 30.0, r.end.y), Color(P.CREAM, 0.35), 3)
	draw_rect(Rect2(r.position, Vector2(r.size.x * s.clock / 30.0, r.size.y)), Color("8f5a80").lerp(P.GOLD, s.clock / 30.0))
	P.fit(self, "i_Moon", r.position + Vector2(-4, 14), Vector2(54, 54))
	P.fit(self, "i_Sun", Vector2(r.end.x + 4, r.position.y + 14), Vector2(66, 66))
	P.fit(self, "f_minion", r.position + Vector2(r.size.x * s.clock / 30.0, 10), Vector2(46, 46))
	P.panel(self, Rect2(size.x - 190, 16, 172, 60), P.PURPLE)
	P.text(self, "Night %d" % s.day, Vector2(size.x - 104, 44), 32)
	if not s.rival.is_empty() and s.rival.hp > 0 and s.rival_outcome == "active":
		var w := 300.0
		var at := Vector2(size.x - w - 18, 88)
		bar(at, w, "i_" + s.route, s.rival.hp / s.rival.max_hp, P.PINK, "Rival")

func dock() -> void:
	draw_rect(Rect2(0, size.y - DOCK, size.x, DOCK), Color("4a3040"))
	draw_rect(Rect2(0, size.y - DOCK, size.x, 7), Color("a8713f"))
	for q in slots:
		var r: Rect2 = q[0]
		var what: String = q[1]
		var c := r.get_center()
		var lit := chosen == what
		if lit: P.panel(self, r.grow(6), P.GOLD)
		var blocked := false
		var base_col := Color("f3e2bd")
		match what:
			"Spell": base_col = P.TEAL
			"Turret":
				base_col = P.ORANGE
				blocked = s.deployments_left <= 0 or s.turret.life > 0
			"bulb":
				base_col = P.PURPLE
				blocked = help_rest > 0
			"more": base_col = P.BLUE
			_: if s.Night.SPELLS.has(what): base_col = Color("d6cbe8")
		P.panel(self, r, base_col)
		match what:
			"Spell":
				draw_line(c + Vector2(-26, 30), c + Vector2(16, -14), Color("7a4e2c"), 11, true)
				P.star(self, c + Vector2(22, -20), 22)
				P.text(self, "Wand", Vector2(c.x + 20, r.end.y - 16), 20, P.CREAM)
			"Turret":
				P.fit(self, "g_whole", c - Vector2(0, 6), Vector2(84, 84), Color(1, 1, 1, 0.4 if blocked else 1.0))
				P.text(self, "x%d" % s.deployments_left, Vector2(r.end.x - 20, r.end.y - 16), 24, P.CREAM)
			"bulb":
				var l := c - Vector2(0, 8)
				draw_circle(l, 25, P.GOLD if not blocked else P.GREY, true, -1, true)
				draw_rect(Rect2(l + Vector2(-11, 22), Vector2(22, 15)), P.CREAM)
				if not blocked: for i in 5: draw_line(l + Vector2.from_angle(PI + i * PI / 4) * 31, l + Vector2.from_angle(PI + i * PI / 4) * 41, P.CREAM, 5, true)
			"more": draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -22), c + Vector2(20, 0), c + Vector2(-16, 22)]), P.CREAM)
			_:
				if s.POTIONS.has(what):
					P.fit(self, "b_" + what, c - Vector2(0, 5), Vector2(92, 92))
					draw_circle(Vector2(r.end.x - 15, r.end.y - 16), 17, P.RED, true, -1, true)
					P.text(self, str(int(s.stock.get(what, 0))), Vector2(r.end.x - 15, r.end.y - 16), 23, P.CREAM)
				else:
					var cost: float = s.Magic.spell_cost(s, what)
					var cool: float = s.spell_cooldowns.get(what, 0.0)
					P.fit(self, "m_" + what, c - Vector2(0, 8), Vector2(76, 76), Color(1, 1, 1, 0.45 if cool > 0 or s.mana < cost else 1.0))
					if cool > 0: draw_rect(Rect2(r.position + Vector2(6, 6), Vector2((r.size.x - 12) * minf(1, cool / maxf(0.1, float(s.Night.SPELLS[what].cooldown))), 7)), P.BLUE)
					P.fit(self, "i_Water", Vector2(r.position.x + 22, r.end.y - 14), Vector2(24, 24))
					P.text(self, str(int(cost)), Vector2(r.position.x + 52, r.end.y - 14), 21, P.INK)

func pointer() -> void:
	var at := hand_at()
	var line: String = {wand = "Tap a foe! Hold to keep zapping.", bottle = "Tap the Fire bottle!" if chosen != "Fire" else "Now tap the crowd!", turret = "Tap the turret!" if chosen != "Turret" else "Tap a glowing circle!", water = "Tap Water!" if chosen != "Water" else "Throw it on them!", steam = "They are wet. Tap Fire!" if chosen != "Fire" else "Throw it! Make steam!", help = "Stuck? Tap the light bulb!"}.get(coach, "")
	P.text(self, line, Vector2(size.x / 2, 148), 38, P.INK, true)
	if at == Vector2.INF: return
	var press := fmod(t, 1.0) < 0.4
	if press: P.ring(self, at, 42, P.RED, 8)
	P.fit(self, "e_hand", at + Vector2(22, 48 if press else 66), Vector2(96, 96))
