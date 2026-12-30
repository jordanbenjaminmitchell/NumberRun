extends Control
## Moon Bounce: the player's own character bounces by itself, a finger steers, and the way goes from the ground, through every layer of the air, to the Moon.
## The heights are real. Every rest stop is a real place in the sky, and between two stops the ruler counts evenly.
## A fall is never the end of the fun: a soap bubble brings the player back up, and there are rest stops to start from next time.
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
const LEG := 3600.0           # pixels from one rest stop to the next
const MOON := 7               # the rest stop that is the Moon
const MILE := 5280.0
## How high every rest stop really is, in feet, and what is there. NOAA puts the top of the weather at about 7 miles and the
## stratosphere up to 31, space begins at 62, the space station flies at 250, and the Moon is 238,855 miles away.
const STOPS := [0.0, 1000.0, MILE, 7 * MILE, 31 * MILE, 62 * MILE, 250 * MILE, 239000 * MILE]
const PLACES := ["Earth", "Skyscraper", "Clouds", "Airplanes", "Cold sky", "Space!", "Space station", "The Moon!"]
const STARTS := ["", "Start at the skyscraper", "Start at the clouds", "Start at the airplanes", "Start in the cold sky", "Start in space", "Start at the station", "Start on the Moon"]
## One mark on the ruler, in feet, for every part of the way.
const MARKS := [100.0, 500.0, MILE, 3 * MILE, 5 * MILE, 20 * MILE, 20000 * MILE, 20000 * MILE]
## Things to fly past, at the height where they really are: part of the way, feet, picture, size, words, voice.
const SIGHTS := [[0, 100.0, "e_tree", 0, "Tall tree", "mb_tree"], [1, 2000.0, "balloon", 190, "Hot air balloon", "mb_air"], [2, 5.5 * MILE, "", 250, "Highest mountain", "mb_peak"],
	[3, 20 * MILE, "e_balloon", 170, "Weather balloon", "mb_weather"], [4, 50 * MILE, "", 170, "Shooting stars", "mb_meteor"], [5, 100 * MILE, "", 200, "Northern lights", "mb_lights"], [6, 22000 * MILE, "", 150, "Satellite", "mb_sat"]]
const PULL := 1500.0
const JUMP := 830.0           # goes up about 230 pixels
const HERO := 84.0
## The sky, its color, the music and the beast of every part of the way. The higher it is, the darker, because there is less and less air.
const ZONES := [["meadow", "ffffff", "meadow", "town"], ["meadow", "cfe6ff", "town", "town"], ["snow", "cfe8ff", "ocean", "snow"], ["snow", "7fa3e0", "candy", "candy"], ["snow", "4a5a9c", "snow", "snow"], ["space", "ffffff", "space", "space"], ["space", "ffffff", "space", "space"], ["space", "d8c8ff", "space", "space"]]
## What moves from side to side there, with a board on top.
const FLIERS := [[], ["police_helicopter", "medevac_helicopter", "sar_helicopter", "fire_helicopter"], ["e_jet"], ["e_balloon"], ["k_stone"], ["space_shuttle", "128760"], ["128760", "space_shuttle"], ["128760"]]
## What floats by to help: how long it lasts, and its color.
const HELP := {rocket = [2.3, "c4472d"], hat = [9.0, "e9b23b"], bubble = [0.0, "6aa5c9"], jack = [15.0, "e07a2f"], blocks = [13.0, "5f8f4f"], shoes = [9.0, "7a3e5d"], snow = [6.0, "8fbfe0"], poison = [6.0, "5f9f3f"]}
## These two are thrown at monsters, so they are counted and do not run out by themselves.
const AMMO := ["snow", "poison"]
const PICS := {rocket = "res://blocky/assets/art/prop_rocket.png", hat = "res://art/hat_propeller.png", bubble = "", jack = "res://art/e_jack.png", blocks = "res://blocky/assets/art/block_2.png", shoes = "res://art/e_shoe.png", snow = "res://art/k_snowball.png", poison = ""}
var main
var app
var rng := RandomNumberGenerator.new()
var state := "ready"          # ready, play, save (in the bubble), over, moon
var t := 0.0
var pos := Vector2.ZERO       # the feet. y counts up from the street
var vel := Vector2.ZERO
var cam := 0.0                # how high the bottom of the screen is
var steer := -1.0             # where the finger is, or -1
var keys := 0.0
var spots: Array = []         # {x, y, w, kind, from, wide, ph, sq, gone, pic, stop, drum}
var stars: Array = []         # {p, t}
var gifts: Array = []         # {p, kind, t}
var foes: Array = []          # {p, b, ph, hit}
var bits: Array = []          # confetti and puffs: {p, v, c, t, r}
var words: Array = []         # words that float up: {p, s, t}
var on := {}                  # helpers that are working now, and the seconds that are left
var bag: Array = []
var top_y := 0.0              # how far the way has been built
var last_x := 0.0
var next_gift := 0.0
var next_foe := 0.0
var stop := 0                 # the last rest stop that was reached
var from_stop := 0
var high := 0.0               # the highest point of this trip, in pixels
var got := 0
var falls := 0
var jumps := 0                # every landing. The record is the fewest from the Earth to the Moon
var hard := false            # three hearts: a fall or a monster from below takes one, and then the trip is over
var safe := 0.0              # after losing a heart nothing can take the next one for a moment
var balls: Array = []         # on their way to a monster: {p, from, foe, kind, t}
var ammo := "snow"           # what is thrown when there is some of both: the one that was found last
var record := false           # this trip was the best one
var bubbles := 3
var easy := 0.0               # grows after a fall and shrinks at a rest stop: everything to land on gets wider
var wide := 1.0
var spin := 0.0
var sq := 0.0
var sqv := 0.0
var lean := 0.0
var home_spot := {}
var glad := 0.0
var held := {}
var steered := false
var signs: Array = []
var seen := 0                 # the next thing to fly past

func best() -> float: return Save.cfg.get_value("bounce", "best", 0.0)
## The fewest jumps from the Earth to the Moon, or 0 when nobody got there yet.
func fewest(h := hard) -> int: return Save.cfg.get_value("bounce", "jumps_hard" if h else "jumps", 0)
func farthest() -> int: return Save.cfg.get_value("bounce", "stop", 0)
## Nobody is counting when the clock is off: then there is always another bubble.
func endless() -> bool: return Save.pace() == "wait" and not hard
## Everything gets a little faster on the way up, and more so in hard mode.
func quick() -> float:
	if Art.calm(): return 1.0
	return 1.0 + clampf(high / LEG / MOON, 0, 1.3) * (0.45 if hard else 0.28) + (0.06 if hard else 0.0)
## How high that is for real, in feet.
func real(y: float) -> float:
	var f := maxf(y, 0) / LEG
	var k := int(f)
	if k >= MOON: return STOPS[MOON] + (f - MOON) * 100000 * MILE
	return lerpf(STOPS[k], STOPS[k + 1], f - k)
## And back again, from feet to a place on the screen.
func place(k: int, ft: float) -> float:
	var top: float = STOPS[k + 1] if k < MOON else STOPS[MOON] + 100000 * MILE
	return (k + (ft - STOPS[mini(k, MOON)]) / (top - STOPS[mini(k, MOON)])) * LEG
static func commas(n: int) -> String:
	var a := str(n)
	for i in range(a.length() - 3, 0, -3): a = a.insert(i, ",")
	return a
## Feet close to the ground, and miles from the clouds on.
func say_height(ft: float, long := false) -> String:
	if ft < MILE - 1: return commas(int(ft)) + (" feet" if long else " ft")
	var m := int(ft / MILE + 0.001)
	if m > 1000: m = m / 100 * 100
	return "%s mile%s" % [commas(m), "" if m == 1 else "s"] if long else commas(m) + " mi"
func jump_height() -> float: return JUMP * JUMP / (2 * PULL)

func _ready() -> void:
	rng.randomize()
	clip_contents = true
	resized.connect(_size)
	Art.tidy_pics()
	begin(0, false)
	seen = SIGHTS.size()
	_size()
	Sound.say(["mb_hi_pc" if Fam.PC else "mb_hi"])

func _size() -> void:
	if state == "ready":
		pos.x = size.x / 2
		cam = pos.y - 470
	build()

# ---------------------------------------------------------------- buttons
func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(20, 24, 84, 84), "home", "", Color("c4472d"), func(): main.open("menu")))
	var c := size / 2
	match state:
		"ready":
			var y := size.y - 416
			var far := mini(farthest(), MOON)
			var go := Btn.make(Rect2(c.x - 210, y, 420, 116), "", "Bounce!", Color("4e7f4b"), func(): start(0))
			go.size_px = 54
			go.picked = true
			add_child(go)
			var h := Btn.make(Rect2(c.x - 210, y + 132, 420, 96), "", "", Color("7a3e5d"), func(): start(0, true))
			h.set_meta("read", "Hard mode")
			h.draw_more = func(q: Btn, m: Vector2):
				Art.text(q, "Hard mode", Vector2(150, m.y), 40, Art.CREAM)
				Art.panel(q, Rect2(268, m.y - 27, 134, 54), Art.CREAM, 0, 0, false)
				for i in 3: Fam.fit(q, Art.pic("e_heart"), Vector2(296 + i * 39, m.y), Vector2(36, 36))
			add_child(h)
			if far > 0:
				var b := Btn.make(Rect2(c.x - 210, y + 244, 420, 96), "", STARTS[far], Color("2f5d8a"), func(): start(far))
				b.size_px = 32
				add_child(b)
		"over":
			var b := Btn.make(Rect2(c.x - 210, c.y + 110, 420, 110), "", "Try again!" if hard else "Bounce again!", Color("4e7f4b"), again)
			b.size_px = 44
			b.picked = true
			add_child(b)
			if stop > 0 or hard:
				var a := Btn.make(Rect2(c.x - 210, c.y + 236, 420, 90), "", "Easy mode" if hard else "Start on Earth", Color("2f5d8a"), func(): start(0))
				a.size_px = 34
				add_child(a)
		"moon":
			var r := Btn.make(Rect2(c.x - 210, size.y - 374, 420, 110), "", "Beat my record!", Color("4e7f4b"), func(): start(0, hard))
			r.size_px = 44
			r.picked = true
			add_child(r)
			var b := Btn.make(Rect2(c.x - 210, size.y - 250, 420, 90), "", "Keep going!", Color("2f5d8a"), go_on)
			b.size_px = 34
			add_child(b)
			var a := Btn.make(Rect2(c.x - 210, size.y - 136, 420, 90), "", "Back home", Color("c4472d"), func(): main.open("menu"))
			a.size_px = 34
			add_child(a)

func start(at: int, h := false) -> void:
	hard = h
	begin(at, true)
	if hard: Sound.say(["mb_hard"])
	Sound.play("whoosh")

## After the last bubble the trip goes on from the rest stop, and so does the counting.
func again() -> void:
	if hard: return start(0, true)
	var n := jumps
	var f := from_stop
	start(stop)
	jumps = n
	from_stop = f

func begin(at: int, play: bool) -> void:
	state = "play" if play else "ready"
	for a in [spots, stars, gifts, foes, bits, words, bag, balls]: a.clear()
	safe = 0
	on.clear()
	stop = at
	from_stop = at
	got = 0
	falls = 0
	jumps = 0
	record = false
	bubbles = 3
	easy = 0
	wide = 1
	spin = 0
	glad = 0
	var y := at * LEG
	pos = Vector2(size.x / 2, y)
	vel = Vector2(0, JUMP if play else 0.0)
	high = y
	cam = y - (210.0 if play else 470.0)
	steer = -1
	last_x = size.x / 2
	top_y = y
	next_gift = y + 520
	next_foe = y + 1300
	seen = 0
	while seen < SIGHTS.size() and place(SIGHTS[seen][0], SIGHTS[seen][1]) < y: seen += 1
	spots.append(rest(at))
	grow()
	Sound.tune(ZONES[zone_at(y)][2])
	build()

func rest(k: int) -> Dictionary:
	return {x = size.x / 2, y = k * LEG, w = 4000.0, kind = "rest", ph = 0.0, sq = 0.0, gone = 0.0, stop = k, drum = false, pic = ""}

func zone_at(y: float) -> int: return clampi(int(floorf(y / LEG + 0.001)), 0, ZONES.size() - 1)

# ---------------------------------------------------------------- the way up
## Every next thing to land on can always be reached from the one before. Soap bubbles, stars and helpers come on top of that.
func grow() -> void:
	var w := maxf(size.x, 400.0)
	while top_y < cam + size.y + 500:
		var z := zone_at(top_y)
		var hard := clampf(top_y / LEG / (MOON - 1), 0, 1)
		var gap := minf(lerpf(108, 158, hard) + rng.randf_range(-16, 14), jump_height() * 0.74)
		var y := top_y + gap
		var line := (floorf(top_y / LEG + 0.001) + 1) * LEG
		if y > line - 60 and line - top_y > 160: y = (top_y + line) / 2
		if y > line - 60:
			spots.append(rest(roundi(line / LEG)))
			top_y = line
			last_x = w / 2
			continue
		var wd := lerpf(136, 98, hard)
		var x := rng.randf_range(wd / 2 + 14, w - wd / 2 - 14)
		# Not straight above the last one, and not all the way across either
		if absf(x - last_x) < 70: x = last_x + (110 if last_x < w / 2 else -110)
		x = clampf(x, last_x - 300, last_x + 300)
		var kind := "plain"
		if z == 1 and rng.randf() < 0.42 or z > 1 and rng.randf() < 0.2 + hard * 0.1: kind = "fly"
		var s := {x = x, y = y, w = wd + (26 if kind == "fly" else 0), kind = kind, ph = rng.randf() * TAU, sq = 0.0, gone = 0.0, stop = -1, drum = kind == "plain" and rng.randf() < 0.1, pic = "" if z == 0 else FLIERS[z][rng.randi() % FLIERS[z].size()], from = x, wide = rng.randf_range(60, 120)}
		if kind == "fly": s.from = clampf(x, s.w / 2 + s.wide + 6, w - s.w / 2 - s.wide - 6)
		spots.append(s)
		# A soap bubble beside it: one bounce, and it pops
		if z > 0 and rng.randf() < 0.3:
			var sx := w - x if absf(w - 2 * x) > 150 else (90.0 if x > w / 2 else w - 90)
			spots.append({x = sx, y = y + gap * 0.4, w = 92.0, kind = "soap", ph = rng.randf() * TAU, sq = 0.0, gone = 0.0, stop = -1, drum = false, pic = ""})
		if rng.randf() < 0.24: stars.append({p = Vector2(clampf(lerpf(last_x, x, 0.5) + rng.randf_range(-90, 90), 40, w - 40), y + rng.randf_range(50, 110)), t = rng.randf() * 9})
		if y > next_gift:
			next_gift = y + rng.randf_range(1000, 1500)
			if bag.is_empty():
				bag = HELP.keys()
				for i in range(bag.size() - 1, 0, -1):
					var k := rng.randi_range(0, i)
					var q = bag[i]
					bag[i] = bag[k]
					bag[k] = q
			gifts.append({p = Vector2(clampf(w - x, 60, w - 60), y + 70), kind = bag.pop_back(), t = 0.0})
		elif y > next_foe and z > 0:
			next_foe = y + rng.randf_range(1300, 2100) * (0.7 if hard else 1.0) * (0.6 if armed() != "" else 1.0)
			foes.append({p = Vector2(70.0 if x > w / 2 else w - 70, y + gap * 0.3), b = Beast.make(ZONES[z][3]), ph = rng.randf() * TAU, hit = 0.0})
		last_x = x
		top_y = y
	spots = spots.filter(func(s): return s.gone < 1 and s.y > cam - 260)
	stars = stars.filter(func(s): return s.p.y > cam - 80)
	gifts = gifts.filter(func(s): return s.p.y > cam - 80)
	foes = foes.filter(func(s): return s.p.y > cam - 200 and s.get("down", 0.0) < 0.4)

func spot_x(s: Dictionary) -> float:
	return s.from + sin(s.ph + t * 1.1) * s.wide if s.kind == "fly" else s.x

func broad(s: Dictionary) -> float: return s.w * wide if s.kind != "soap" else s.w

# ---------------------------------------------------------------- moving
func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	if state in ["play", "save"]: for i in 3: step(d * quick() / 3)
	elif state in ["ready", "moon"] and not Art.calm():
		# A little hop on the spot
		pos.y = stop * LEG + absf(sin(t * 3.2)) * 26
	if state == "moon": cam = lerpf(cam, pos.y - size.y * 0.4, 1 - exp(-d * 4))
	tidy(d)
	queue_redraw()

func step(d: float) -> void:
	var want := 1.0 + easy * 0.13 + (0.75 if on.has("blocks") else 0.0)
	wide = move_toward(wide, want, d * 2)
	for k in on.keys():
		if k == "bubble" or k in AMMO: continue
		on[k] -= d
		if on[k] <= 0:
			on.erase(k)
			if k == "rocket": vel.y = 720
	for s in spots:
		s.sq = lerpf(s.sq, 0.0, minf(1, d * 9))
		if s.gone > 0: s.gone += d * 4
	if state == "save": return ride(d)
	# Steering: the closer to the finger, the slower, so it stops right over it
	var go := 0.0
	if steer >= 0: go = clampf((steer - pos.x) * 7.5, -640, 640)
	elif keys != 0: go = keys * 460
	vel.x = lerpf(vel.x, go, 1 - exp(-d * 13))
	pos.x += vel.x * d
	if pos.x < 34 or pos.x > size.x - 34:
		pos.x = clampf(pos.x, 34, size.x - 34)
		vel.x = 0
	var was := pos.y
	if on.has("rocket"): vel.y = lerpf(vel.y, 1050, 1 - exp(-d * 5))
	else:
		vel.y -= PULL * d * (0.5 if on.has("hat") and vel.y < 0 else 1.0)
		vel.y = maxf(vel.y, -250 if on.has("hat") else -1150)
	pos.y += vel.y * d
	spin = maxf(0, spin - d)
	safe = maxf(0, safe - d)
	fly(d)
	glad = maxf(0, glad - d)
	if vel.y <= 0: for s in spots:
		if s.gone == 0 and was >= s.y and pos.y <= s.y and absf(pos.x - spot_x(s)) < broad(s) / 2 + 20:
			land(s)
			if state != "play": return
			break
	# Flying past a rest stop counts too. The Moon is big enough to stop anybody
	var line := (stop + 1) * LEG
	if pos.y > line + 24:
		if stop + 1 == MOON:
			pos.y = line
			high = line
		arrive(stop + 1)
		if state != "play": return
	if seen < SIGHTS.size():
		var q: Array = SIGHTS[seen]
		if pos.y > place(q[0], q[1]) - 120:
			seen += 1
			Sound.say([q[5]])
	touch_things(d)
	if state != "play": return
	high = maxf(high, pos.y)
	cam = maxf(cam, lerpf(cam, pos.y - size.y * 0.46, 1 - exp(-d * 7)))
	grow()
	if pos.y < cam - 110: fall()

func land(s: Dictionary) -> void:
	pos.y = s.y
	sqv -= 7
	s.sq = 1
	if stop < MOON: jumps += 1
	var big: bool = s.drum
	vel.y = JUMP * (1.55 if big else 1.0) * (1.32 if on.has("shoes") else 1.0)
	if big:
		Sound.play("bong", 1.2)
		glad = 0.9
		puff(Vector2(pos.x, s.y), 9, Color("e9b23b"))
	else: Sound.play("boing", rng.randf_range(0.92, 1.08))
	if s.kind == "soap":
		s.gone = 0.01
		Sound.play("pop")
		puff(Vector2(spot_x(s), s.y), 10, Color("bfe3ee"))
	if s.kind == "rest" and s.stop > stop: arrive(s.stop)

func arrive(k: int) -> void:
	stop = k
	bubbles = 3
	easy = maxf(0, easy - 1)
	glad = 1.6
	Save.earn(2)
	if k != MOON: words.append({p = pos + Vector2(0, 150), s = say_height(real(k * LEG), true) + "!", t = 0.0})
	for i in 40: bits.append({p = pos + Vector2(rng.randf_range(-200, 200), rng.randf_range(60, 380)), v = Vector2(rng.randf_range(-90, 90), rng.randf_range(80, 330)), c = Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "b0476a"][i % 5]), t = 0.0, r = rng.randf_range(5, 9)})
	keep_best()
	if k > farthest():
		Save.cfg.set_value("bounce", "stop", k)
		Save.write()
	Sound.play("win")
	Sound.tune(ZONES[mini(k, ZONES.size() - 1)][2])
	if k == MOON:
		state = "moon"
		vel = Vector2.ZERO
		on.clear()
		Save.earn(5)
		got += 5
		# Getting there in fewer jumps than ever before
		record = from_stop == 0 and (fewest() == 0 or jumps < fewest())
		if record:
			Save.cfg.set_value("bounce", "jumps_hard" if hard else "jumps", jumps)
			Save.write()
		Sound.say(["mb_moon", "mb_took"] + preload("res://scripts/Act.gd").say_num(jumps) + ["mb_jumps"] + (["mb_record"] if record else []))
		build.call_deferred()
	else: Sound.say(["mb_stop%d" % k] if k < MOON else ["mb_wow"])

func go_on() -> void:
	state = "play"
	vel = Vector2(0, JUMP)
	pos.y = stop * LEG
	Sound.play("whoosh")
	build()

func keep_best() -> void:
	if high / LEG > best():
		Save.cfg.set_value("bounce", "best", high / LEG)
		Save.write()

func middle() -> Vector2: return pos + Vector2(0, HERO * 0.6)

func touch_things(d: float) -> void:
	var me := middle()
	var jack := on.has("jack")
	for s in stars:
		s.t += d
		if jack and s.p.distance_to(me) < 430: s.p = s.p.move_toward(me, d * 760)
		if s.p.distance_to(me) < 62:
			s.t = -1
			got += 1
			Save.earn(1)
			Sound.play("coin", 1 + minf(got, 12) * 0.03)
			puff(s.p, 6, Color("e9b23b"))
	stars = stars.filter(func(s): return s.t >= 0)
	for q in gifts:
		q.t += d
		if jack and q.p.distance_to(me) < 430: q.p = q.p.move_toward(me, d * 620)
		if q.p.distance_to(me) < 74:
			q.t = -1
			take(q.kind)
	gifts = gifts.filter(func(q): return q.t >= 0)
	for f in foes:
		if f.has("ice"): continue_ice(f, d)
		else:
			f.b.tick(d)
			f.ph += d
		f.hit = maxf(0, f.hit - d)
		var at := foe_at(f)
		if f.get("down", 0.0) > 0:
			# Poof: it gets small and green, and is gone
			f.down += d
			continue
		if f.has("ice"):
			# Frozen: it can not hurt anybody, and the ice throws everybody up extra high
			if vel.y < 0 and absf(pos.x - f.ice.x) < 74 and pos.y < f.ice.y + 124 and pos.y > f.ice.y + 60:
				pos.y = f.ice.y + 124
				vel.y = JUMP * 1.55
				sqv -= 7
				glad = 0.8
				Sound.play("ding", 1.3)
				puff(f.ice + Vector2(0, 110), 9, Color("cfeaf7"))
			continue
		if f.hit > 0 or on.has("rocket"): continue
		if absf(pos.x - at.x) < 74 and pos.y < at.y + 104 and pos.y + HERO > at.y + 10:
			f.hit = 0.9
			if vel.y < 0 and pos.y > at.y + 40:
				# Right on the head: up you go, and it sees stars
				f.b.bonk(1.4, signf(pos.x - at.x), false)
				vel.y = JUMP * 1.3
				sqv -= 7
				glad = 0.8
				got += 1
				Save.earn(1)
				Sound.play("boing", 0.7)
				words.append({p = at + Vector2(0, 150), s = "Boing!", t = 0.0})
			else:
				f.b.tickle()
				vel.y = minf(vel.y, 60)
				vel.x = 420 * (1 if pos.x > at.x else -1)
				spin = 0.7
				Sound.play("bump")
				if hard and safe <= 0 and lose_heart(): return

## Hard mode: one heart less. True when that was the last one.
func lose_heart() -> bool:
	bubbles -= 1
	safe = 1.8
	if bubbles > 0:
		words.append({p = pos + Vector2(0, 150), s = "Ouch!", t = 0.0})
		return false
	bubbles = 0
	over()
	return true

func over() -> void:
	state = "over"
	vel = Vector2.ZERO
	on.clear()
	balls.clear()
	keep_best()
	Sound.play("whoosh", 0.7)
	Sound.say(["mb_over"])
	build.call_deferred()

# ---------------------------------------------------------------- snowballs and poison
func armed() -> String:
	if on.has(ammo): return ammo
	for k in AMMO: if on.has(k): return k
	return ""
func continue_ice(f: Dictionary, d: float) -> void: f.cold = minf(1, f.cold + d * 5)
func foe_mid(f: Dictionary) -> Vector2: return foe_at(f) + Vector2(0, 62)
func can_hit(f: Dictionary) -> bool:
	if f.get("down", 0.0) > 0 or f.has("ice") or balls.any(func(b): return is_same(b.foe, f)): return false
	var y: float = f.p.y - cam
	return y > -90 and y < size.y - 60

## Throws at whoever is there, and says if there was somebody.
func throw_at(p: Vector2, reach := 120.0) -> bool:
	var kind := armed()
	if state != "play" or kind == "": return false
	var best_foe := {}
	for f in foes: if can_hit(f) and foe_mid(f).distance_to(p) < reach:
		if best_foe.is_empty() or foe_mid(f).distance_to(p) < foe_mid(best_foe).distance_to(p): best_foe = f
	if best_foe.is_empty(): return false
	balls.append({p = middle(), from = middle(), foe = best_foe, kind = kind, t = 0.0})
	on[kind] -= 1
	if on[kind] <= 0: on.erase(kind)
	Sound.play("whoosh", 1.4 if kind == "snow" else 1.8)
	return true

func fly(d: float) -> void:
	for b in balls:
		var to := foe_mid(b.foe)
		if b.kind == "poison":
			# Straight at it
			b.p = b.p.move_toward(to, 1900 * d)
			if b.p.distance_to(to) > 26: continue
			b.foe.down = 0.01
			Sound.play("pop", 0.8)
			puff(to, 22, Color("7fc24f"))
			words.append({p = to + Vector2(0, 90), s = "Poof!", t = 0.0})
		else:
			# A snowball goes up and over
			b.t += d / 0.45
			b.p = b.from.lerp(to, minf(1, b.t)) + Vector2(0, 460 * b.t * (1 - b.t))
			if b.t < 1: continue
			b.foe.ice = foe_at(b.foe)
			b.foe.cold = 0.0
			Sound.play("splash", 1.2)
			puff(to, 16, Color("e8f3fa"))
			words.append({p = to + Vector2(0, 90), s = "Frozen!", t = 0.0})
		b.foe = {}
		got += 1
		Save.earn(1)
	balls = balls.filter(func(b): return not b.foe.is_empty())

func foe_at(f: Dictionary) -> Vector2: return f.ice if f.has("ice") else Vector2(clampf(f.p.x + sin(f.ph * 0.9) * 46, 60, size.x - 60), f.p.y + sin(f.ph * 1.7) * 10)

func take(kind: String) -> void:
	on[kind] = HELP[kind][0]
	if kind in AMMO: ammo = kind
	glad = 0.8
	Sound.play("sparkle")
	Sound.say(["mb_%s_pc" % kind if kind in AMMO and Fam.PC else "mb_" + kind])
	puff(middle(), 14, Color(HELP[kind][1]))
	if kind == "rocket":
		spin = 0
		Sound.play("whoosh", 0.8)

## Down past the bottom of the screen. A bubble comes and carries the player to the next good place.
func fall() -> void:
	falls += 1
	easy = minf(5, easy + 1)
	keep_best()
	var free := on.has("bubble")
	if free: on.erase("bubble")
	elif hard:
		if lose_heart(): return
		words.clear()
	elif not endless():
		if bubbles == 0: return over()
		bubbles -= 1
	state = "save"
	on.clear()
	spin = 0
	vel = Vector2.ZERO
	pos.y = cam - 100
	var good: Array = spots.filter(func(s): return s.kind in ["plain", "rest"] and s.gone == 0 and s.y > cam + size.y * 0.2)
	good.sort_custom(func(a, b): return a.y < b.y)
	home_spot = good[0]
	# Whoever waits there makes room
	foes = foes.filter(func(f): return absf(f.p.y - home_spot.y) > 240)
	Sound.play("splash", 1.3)
	if falls <= 2 or falls % 4 == 0: Sound.say(["mb_save"])

func ride(d: float) -> void:
	var to := Vector2(clampf(home_spot.x, 60, size.x - 60) if home_spot.kind != "rest" else pos.x, home_spot.y + 74)
	var dist := pos.distance_to(to)
	pos = pos.move_toward(to, d * clampf(dist * 3.2, 150, 760))
	sqv -= sin(t * 5) * 0.05
	if dist < 4:
		state = "play"
		vel = Vector2.ZERO
		steer = -1 if steer < 0 else steer
		Sound.play("pop")
		puff(middle(), 14, Color("bfe3ee"))

func puff(p: Vector2, n: int, c: Color) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = p, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(90, 230), c = c.lightened(rng.randf() * 0.3), t = 0.4, r = rng.randf_range(4, 8)})

func tidy(d: float) -> void:
	sqv += (-sq * 260 - sqv * 11) * d
	sq = clampf(sq + sqv * d, -0.3, 0.3)
	lean = lerpf(lean, clampf(vel.x * 0.0006, -0.3, 0.3), minf(1, d * 9))
	for b in bits:
		b.t += d
		b.v.y -= 420 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.t < 1.5)
	for w in words: w.t += d
	words = words.filter(func(w): return w.t < 1.6)
	if on.has("rocket") and not Art.calm(): bits.append({p = pos + Vector2(rng.randf_range(-12, 12), -26), v = Vector2(rng.randf_range(-60, 60), -260), c = Color(["e9b23b", "e07a2f", "fbf3e0"][rng.randi() % 3]), t = 0.9, r = rng.randf_range(7, 13)})

# ---------------------------------------------------------------- fingers
func _gui_input(e: InputEvent) -> void:
	# A tap on a monster throws a snowball. The other hand can do that while the first one steers
	if e is InputEventScreenTouch and e.index > 0 and e.pressed: throw_at(Vector2(e.position.x, size.y - e.position.y + cam))
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and steer < 0 and throw_at(Vector2(e.position.x, size.y - e.position.y + cam)): return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: steer = clampf(e.position.x, 0, size.x) if e.pressed else -1.0
	elif e is InputEventMouseMotion and steer >= 0:
		steer = clampf(e.position.x, 0, size.x)
		steered = true

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_echo(): return
	if e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		# Whichever is still held counts, so quick changes from one to the other never stop
		keys = float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		if e.pressed:
			keys = -1.0 if e.keycode in [KEY_LEFT, KEY_A] else 1.0
			steered = true
	elif e.pressed and e.keycode in [KEY_SPACE, KEY_UP, KEY_W] and state == "play": throw_at(middle(), 2000)
	elif e.pressed and e.keycode in [KEY_SPACE, KEY_ENTER] and state in ["ready", "over", "moon"]:
		if state == "over": again()
		else: start(0, hard)

func _exit_tree() -> void: keep_best()

# ---------------------------------------------------------------- drawing
func at(p: Vector2) -> Vector2: return Vector2(p.x, size.y - (p.y - cam))

func keep(path: String) -> Texture2D:
	if not held.has(path): held[path] = load(path)
	return held[path]

func _draw() -> void:
	backdrop()
	sights()
	ruler()
	# The big rest stops first, so that nothing to land on hides behind the Moon
	if state != "ready": for first in [true, false]: for s in spots: if (s.kind == "rest") == first: draw_spot(s)
	# Signs go in front, so they can always be read
	for q in signs: sign_at(q[0], q[1], q[2])
	for s in spots: if s.kind == "rest" and s.stop > 0: rest_sign(s, at(Vector2(0, s.y)))
	if state != "ready": for s in stars: Art.star(self, at(s.p) + Vector2(0, 0.0 if Art.calm() else sin(s.t * 3) * 5), 23)
	if state != "ready": for q in gifts: draw_gift(q.kind, at(q.p) + Vector2(0, 0.0 if Art.calm() else sin(q.t * 2.4) * 8), 40)
	for f in foes:
		var foot := at(foe_at(f))
		if f.get("down", 0.0) > 0:
			var left := clampf(1 - f.down / 0.35, 0.01, 1)
			f.b.paint(self, foot - Vector2(0, 62 * (1 - left)), 0.0, 124 * left)
			for i in 5: draw_colored_polygon(Art.snipped(foot + Vector2((i - 2) * 26, -62 - (i % 2) * 30 - f.down * 90), 24 * left, 9), Color("7fc24f", 0.8))
			continue
		f.b.paint(self, foot, 0.0, 124)
		if f.has("ice"): ice_block(foot, f.cold)
		elif armed() != "" and state == "play" and can_hit(f): draw_arc(foot - Vector2(0, 62), 74 + (0.0 if Art.calm() else sin(t * 6) * 4), 0, TAU, 40, Color(Art.CREAM, 0.9), 6, true)
	for b in balls:
		if b.kind == "poison": gift_pic("poison", at(b.p), 26)
		else: Fam.fit(self, keep(PICS.snow), at(b.p), Vector2(40, 40))
	if state != "over" and (safe <= 0 or Art.calm() or fmod(t, 0.24) < 0.15): hero()
	for b in bits: draw_colored_polygon(Art.snipped(at(b.p), b.r * (1.6 - b.t), 7), b.c)
	for w in words: Art.text(self, w.s, at(w.p) - Vector2(0, w.t * 60), 54, Art.INK, 18)
	hud()
	# Nobody has steered yet: a finger shows how
	if state == "play" and best() < 0.4 and not steered:
		var p := Vector2(size.x * (0.5 + sin(t * 2) * 0.28), size.y - 190)
		if Fam.PC: Keys.arrows(self, Vector2(size.x / 2, size.y - 190), 62, Vector2(signf(sin(t * 2)), 0))
		else: draw_line(Vector2(size.x * 0.22, p.y - 40), Vector2(size.x * 0.78, p.y - 40), Color(Art.CREAM, 0.8), 8, true)
		if not Fam.PC: Fam.fit(self, Art.pic("e_hand"), p, Vector2(96, 96))
	if state == "ready": title()
	elif state == "over": card("What a trip!")
	elif state == "moon": card("You are on the Moon!")

## One sky melts into the next around every rest stop. Far things go by more slowly.
func backdrop() -> void:
	var f := maxf((cam + size.y * 0.5) / LEG, 0)
	if Save.on("contrast", false):
		draw_rect(Rect2(Vector2.ZERO, size), Color("fffbea"))
		return
	var z := clampi(int(f), 0, ZONES.size() - 1)
	sky(z, 1.0)
	var mix := smoothstep(0.7, 1.06, f - z)
	if mix > 0 and z < ZONES.size() - 1: sky(z + 1, mix)
	# Clouds are only down here, where the weather is. The stars come out where the air gets thin
	for i in 12:
		var deep := 0.25 + fposmod(i * 0.37, 1.0) * 0.4
		var y := fposmod(i * 211.0 + cam * deep, size.y + 260) - 130
		var x := fposmod(i * 0.618, 1.0) * size.x + (0.0 if Art.calm() else sin(t * 0.3 + i) * 16)
		if f < 3: Fam.fit(self, keep("res://siren/art/9729.png"), Vector2(x, y), Vector2(1, 1) * (70 + deep * 90), Color(1, 1, 1, (0.35 + deep * 0.4) * clampf((3 - f) * 3, 0, 1)))
		if f > 3.6: draw_colored_polygon(Art.snipped(Vector2(fposmod(x * 1.7, size.x), y), 2 + deep * 4, 7), Color(1, 1, 0.92, clampf((f - 3.6) * 1.4, 0, 0.9)))
	# From space the whole Earth can be seen. It gets smaller, and the Moon gets bigger
	if f > 4.7 and f < MOON - 0.1:
		var far := clampf((f - 5) / (MOON - 5.0), 0, 1)
		var r := lerpf(size.x * 1.1, 34, pow(far, 0.42))
		earth(Vector2(size.x * lerpf(0.5, 0.2, pow(far, 0.5)), size.y - 130 + r * lerpf(0.86, 0.0, pow(far, 0.5)) + (4.98 - minf(f, 4.98)) * 1500), r)
		Fam.fit(self, Art.pic("e_moon"), Vector2(size.x * 0.68, 230), Vector2.ONE * lerpf(56, 200, far * far))
	# The ground, with everything as tall as it really is
	var g := at(Vector2.ZERO).y
	if g < size.y + 460:
		for n in ["far", "mid", "near"]: draw_texture(Art.pic("meadow_" + n), Vector2(-300, g + 6 - 460))
	if g < size.y + LEG + 100: tower(g)
	if g < size.y + 460:
		draw_texture_rect(Art.pic("meadow_ground"), Rect2(0, g, 2048, maxf(300, size.y - g)), false)
		for i in 2: Fam.stand(self, "res://art/t_house%d.png" % i, Vector2(size.x * [0.3, 0.86][i], g + 6), 86)

func earth(c: Vector2, r: float) -> void:
	draw_colored_polygon(Art.snipped(c, r * 1.05, 60), Color(0.55, 0.8, 1, 0.25))
	draw_colored_polygon(Art.snipped(c, r, 60), Color("4a8fc4"))
	for q in [[-0.35, -0.42, 0.34], [-0.2, 0.12, 0.24], [0.34, -0.5, 0.26], [0.42, -0.08, 0.32], [-0.62, -0.2, 0.2]]: draw_colored_polygon(Art.snipped(c + Vector2(q[0], q[1]) * r, r * q[2], 9), Color("5f9f56"))
	for q in [[-0.1, -0.66, 0.3], [0.5, -0.34, 0.24], [-0.5, 0.02, 0.26]]: draw_line(c + Vector2(q[0] - q[2] * 0.5, q[1]) * r, c + Vector2(q[0] + q[2] * 0.5, q[1] - 0.04) * r, Color(1, 1, 1, 0.75), r * 0.07, true)

## A skyscraper of 1,000 feet, from the street to the first rest stop.
func tower(g: float) -> void:
	var w := size.x * 0.34
	var x := size.x * 0.58
	var top := g - LEG + 40
	draw_rect(Rect2(x + 8, maxf(top, -20), w, size.y + 60), Color(0.1, 0.1, 0.15, 0.12))
	draw_rect(Rect2(x, maxf(top, -20), w, minf(g, size.y + 40) - maxf(top, -20)), Color("a9b6c4"))
	var row := 60.0
	for i in range(maxi(0, int((g - size.y) / row) - 1), int((g + 60) / row) + 1):
		var y := g - 70 - i * row
		if y < top + 14: break
		for k in 4: draw_rect(Rect2(x + w * (0.08 + k * 0.23), y, w * 0.15, 36), Color("e9d9a4") if (i * 7 + k * 5) % 6 == 0 else Color("8398ab"))

## The things that are really found at that height, with a sign.
func sights() -> void:
	signs.clear()
	for q in SIGHTS:
		var c := at(Vector2(0, place(q[0], q[1])))
		if c.y < -330 or c.y > size.y + 420: continue
		c.x = size.x * (0.3 if q[0] % 2 else 0.7)
		var bob := 0.0 if Art.calm() else sin(t * 1.3) * 8
		var under := 100.0
		match q[5]:
			"mb_tree":
				# Standing on the ground, and 100 feet tall next to the houses
				c.x = size.x * 0.13
				Fam.stand(self, "res://art/e_tree.png", Vector2(c.x + 20, at(Vector2.ZERO).y + 4), place(0, 100.0))
				c.x = 210
				under = -34
			"mb_peak":
				var w := size.x * 0.5
				draw_colored_polygon(PackedVector2Array([Vector2(c.x, c.y), Vector2(c.x + w * 0.4, c.y + 210), Vector2(c.x + w, c.y + 560), Vector2(c.x - w, c.y + 560), Vector2(c.x - w * 0.34, c.y + 170)]), Color("8b95ab"))
				draw_colored_polygon(PackedVector2Array([Vector2(c.x, c.y), Vector2(c.x + w * 0.24, c.y + 126), Vector2(c.x + w * 0.1, c.y + 104), Vector2(c.x + 4, c.y + 150), Vector2(c.x - w * 0.1, c.y + 98), Vector2(c.x - w * 0.23, c.y + 116)]), Color("fbf8f0"))
				for i in 6: Fam.fit(self, keep("res://siren/art/9729.png"), Vector2(size.x * i / 5.0, c.y + 540 + (i % 2) * 24), Vector2(240, 200), Color(1, 1, 1, 0.95))
				under = 210
			"mb_meteor":
				for i in 4:
					var f := fposmod(t * 0.35 + i * 0.27, 1.0) if not Art.calm() else 0.4 + i * 0.1
					var p := Vector2(size.x * (1.1 - f * 1.2), c.y - 210 + i * 80 + f * 190)
					draw_colored_polygon(PackedVector2Array([p + Vector2(4, -9), p + Vector2(110, -40), p + Vector2(8, 9)]), Color("e9b23b", 0.75))
					draw_colored_polygon(Art.snipped(p, 11, 8), Color("fbf3e0"))
			"mb_lights":
				for i in 3:
					var a := PackedVector2Array()
					var b := PackedVector2Array()
					for k in 13:
						var x := size.x * k / 12.0
						var y := c.y - 90 + i * 66 + sin(k * 0.7 + i + (0.0 if Art.calm() else t * 0.8)) * 34
						a.append(Vector2(x, y))
						b.append(Vector2(x, y + 120))
					b.reverse()
					draw_colored_polygon(a + b, Color(["7fd6a0", "6ac5b8", "b98ad0"][i], 0.3))
			"mb_air":
				Fam.fit(self, Art.pic("balloon"), c + Vector2(0, bob - 20), Vector2(200, 200))
				for k in [-1, 1]: draw_line(c + Vector2(k * 34, bob + 58), c + Vector2(k * 18, bob + 96), Color("8a5a3a"), 3, true)
				Fam.fit(self, Art.pic("e_basket"), c + Vector2(0, bob + 112), Vector2(56, 56))
				under = 180
			"mb_weather":
				draw_line(c + Vector2(0, bob + 60), c + Vector2(0, bob + 150), Color("fbf3e0"), 3, true)
				draw_colored_polygon(Art.snipped(c + Vector2(0, bob), 74, 26), Color("e3e8ea"))
				draw_colored_polygon(Art.snipped(c + Vector2(-8, bob - 10), 58, 22), Color("f6f5ef"))
				Art.panel(self, Rect2(c + Vector2(-22, bob + 142), Vector2(44, 34)), Color("e07a2f"))
				under = 220
			"mb_sat": satellite(c + Vector2(0, bob), 1.0)
			_: Fam.fit(self, Art.pic(q[2]), c + Vector2(0, bob), Vector2.ONE * q[3])
		if state != "ready": signs.append([Vector2(clampf(c.x, 128, size.x - 168), c.y + under), q[4], say_height(q[1], true) if q[1] != 5.5 * MILE else "5 and a half miles"])

func sign_at(c: Vector2, a: String, b: String) -> void:
	Art.panel(self, Rect2(c - Vector2(112, 34), Vector2(224, 72)), Color(Art.CREAM, 0.94))
	Art.text(self, a, c - Vector2(0, 13), 23, Art.INK)
	Art.text(self, b, c + Vector2(0, 17), 23, Color("c4472d"))

func satellite(c: Vector2, k: float) -> void:
	draw_line(c - Vector2(100, 0) * k, c + Vector2(100, 0) * k, Color("cfc8b4"), 7 * k, true)
	for s in [-1, 1]:
		draw_rect(Rect2(c + Vector2(s * 72 - 32, -24) * k, Vector2(64, 48) * k), Color("2f5d8a"))
		for i in 3: draw_line(c + Vector2(s * 72 - 16 + i * 16, -24) * k, c + Vector2(s * 72 - 16 + i * 16, 24) * k, Color("8fb6d8"), 2.5 * k)
	Art.panel(self, Rect2(c - Vector2(28, 34) * k, Vector2(56, 68) * k), Color("e9b23b"))
	draw_colored_polygon(Art.snipped(c - Vector2(0, 44) * k, 20 * k, 14), Art.CREAM)

func sky(z: int, a: float) -> void:
	var tx := Art.pic(ZONES[z][0] + "_sky")
	var k := maxf(size.x / tx.get_width(), size.y / tx.get_height())
	var part := size / k
	draw_texture_rect_region(tx, Rect2(Vector2.ZERO, size), Rect2((tx.get_width() - part.x) * 0.3, 0, part.x, part.y), Color(Color(ZONES[z][1]), a))

## A number line that stands up. Every part of the way has its own marks.
func ruler() -> void:
	for z in range(maxi(0, int(cam / LEG)), int((cam + size.y) / LEG) + 1):
		var k := mini(z, MOON)
		var low: float = STOPS[k] + (z - k) * 100000 * MILE
		var top: float = STOPS[k + 1] if k < MOON else low + 100000 * MILE
		var ft: float = (floorf(low / MARKS[k] + 0.01) + 1) * MARKS[k]
		while ft < top - MARKS[k] * 0.3:
			var y := at(Vector2(0, (z + (ft - low) / (top - low)) * LEG)).y
			if y > 130 and y < size.y + 20:
				var s := say_height(ft)
				var w := Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 18
				draw_colored_polygon(PackedVector2Array([Vector2(0, y - 3), Vector2(18, y - 2), Vector2(18, y + 3), Vector2(0, y + 4)]), Color(Art.CREAM, 0.9))
				Art.panel(self, Rect2(18, y - 16, w, 32), Color(Art.CREAM, 0.88), 0, 0, false)
				Art.text(self, s, Vector2(18 + w / 2, y), 21, Art.INK)
			ft += MARKS[k]

func draw_spot(s: Dictionary) -> void:
	var p := at(Vector2(spot_x(s), s.y))
	if p.y < -160 or p.y > size.y + 220: return
	var w := broad(s)
	var dip: float = s.sq * 9
	if s.kind == "rest": return draw_rest(s, p)
	if s.kind == "soap":
		var c := p + Vector2(0, 30 + dip)
		var r: float = 44 * (1 + s.gone * 0.5)
		draw_colored_polygon(Art.snipped(c, r, 26), Color(0.75, 0.9, 0.95, 0.42 * (1 - s.gone)))
		draw_arc(c, r, 0, TAU, 28, Color(1, 1, 1, 0.85 * (1 - s.gone)), 4, true)
		draw_arc(c, r * 0.74, 3.5, 4.4, 8, Color(1, 1, 1, 0.95 * (1 - s.gone)), 6, true)
		return
	if s.kind == "fly":
		var tx: Texture2D = Art.pic(s.pic) if s.pic.begins_with("e_") or s.pic.begins_with("k_") else keep("res://siren/art/%s.png" % s.pic)
		var wd: float = {e_balloon = 104.0, k_stone = 120.0, e_jet = 136.0}.get(s.pic, 148.0)
		var z := Vector2(wd, wd * tx.get_height() / tx.get_width())
		# A board on top, so it is easy to see where to land
		draw_texture_rect(tx, Rect2(p.x - z.x / 2, p.y + 2 + dip, z.x, z.y), false)
	var r := Rect2(p.x - w / 2, p.y + dip, w, 26)
	if on.has("blocks"):
		var n := maxi(3, roundi(w / 34))
		for i in n: Fam.cube(self, "", (i + int(s.y)) % 4, Rect2(r.position.x + i * w / n, r.position.y, w / n, w / n))
	else:
		var z := zone_at(s.y)
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(6, 12), r.position + Vector2(r.size.x + 4, 12), r.end + Vector2(2, 9), Vector2(r.position.x + 8, r.end.y + 9)]), Color(0.1, 0.08, 0.12, 0.22))
		match z:
			0, 1: plank(r, Color("a8713f"), Color("5f8f4f") if z == 0 else Color("e9b23b"))
			2: plank(r, Color("7fa9b8"), Color("fbf8f0"))
			3: plank(r, Color("8a5a3a"), Color("e79aae"))
			4: plank(r, Color("5f86a8"), Color("dff1f7"))
			_: plank(r, Color("3d4468"), Color("6aa5c9"))
	if s.drum:
		var z := 62.0
		Fam.fit(self, Art.pic("e_drum"), p + Vector2(0, 2 + dip - z * 0.36), Vector2(z * (1 + s.sq * 0.16), z * (1 - s.sq * 0.2)))

## A board with something soft on top: grass, icing or snow.
func plank(r: Rect2, wood: Color, soft: Color) -> void:
	r.size.y = 34
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(3, 8), Vector2(r.end.x - 2, r.position.y + 7), r.end - Vector2(6, 2), Vector2(r.position.x + 7, r.end.y)]), wood)
	draw_line(r.position + Vector2(12, 25), Vector2(r.end.x - 12, r.position.y + 24), wood.darkened(0.18), 3, true)
	var top := PackedVector2Array([r.position + Vector2(0, 2), Vector2(r.end.x, r.position.y)])
	var n := maxi(4, int(r.size.x / 15))
	for i in n + 1: top.append(Vector2(r.end.x - r.size.x * i / n, r.position.y + 14 + (3.5 if i % 2 else -1.5)))
	draw_colored_polygon(top, soft)

func draw_rest(s: Dictionary, p: Vector2) -> void:
	if s.stop == 0: return
	if s.stop == MOON:
		var r := size.x * 1.5
		draw_colored_polygon(Art.snipped(p + Vector2(0, r - 10), r, 90), Color("cfc8b4"))
		draw_colored_polygon(Art.snipped(p + Vector2(0, r), r, 90), Color("ece5d2"))
		for i in 6: draw_colored_polygon(Art.snipped(p + Vector2([-210, -120, 30, 150, 230, -40][i], [90, 190, 120, 210, 80, 280][i]), [34, 22, 40, 28, 18, 30][i], 16), Color("d3cbb5"))
	elif s.stop == 1:
		# The roof of the skyscraper
		draw_rect(Rect2(0, p.y + 6, size.x, 44), Color("7d8b9a"))
		draw_rect(Rect2(0, p.y + 2, size.x, 14), Color("c9d2da"))
	elif s.stop == 6:
		# The space station: long arms, blue panels and white rooms
		draw_rect(Rect2(0, p.y + 22, size.x, 14), Color("cfc8b4"))
		for i in 5:
			var x := size.x * (i + 0.5) / 5
			draw_rect(Rect2(x - 44, p.y + 44, 88, 116), Color("2f5d8a"))
			for k in 5: draw_line(Vector2(x - 44, p.y + 60 + k * 21), Vector2(x + 44, p.y + 60 + k * 21), Color("8fb6d8"), 3)
		Art.panel(self, Rect2(size.x * 0.1, p.y + 2, size.x * 0.8, 50), Color("ece5d2"))
		for i in 6: draw_colored_polygon(Art.snipped(Vector2(size.x * (0.2 + i * 0.12), p.y + 27), 12, 14), Color("6aa5c9"))
	elif s.stop >= 3:
		# High up there are no clouds to stand on, so it is a long shiny board
		draw_rect(Rect2(0, p.y + 14, size.x, 26), Color("5b678f"))
		draw_rect(Rect2(0, p.y + 2, size.x, 16), Color("dfe8f2"))
		for i in 9: Art.star(self, Vector2(size.x * (i + 0.5) / 9, p.y + 28), 9)
	else:
		# A bank of clouds from side to side
		for row in 2: for i in 9:
			var x := size.x * i / 8.0
			draw_colored_polygon(Art.snipped(Vector2(x, p.y + 44 + row * 18), 46 + (i * 5) % 3 * 7, 18), Color("d9e4e6") if row == 0 and i % 2 else Color("fbf8f0"))
		draw_rect(Rect2(0, p.y + 44, size.x, 58), Color("fbf8f0"))

func rest_sign(s: Dictionary, p: Vector2) -> void:
	if p.y > size.y + 200 or p.y < -40: return
	var post := Vector2(size.x - 120, p.y + 8)
	draw_line(post - Vector2(40, 0), post - Vector2(40, 120), Color("8a5a3a"), 9, true)
	post.x -= 40
	Art.panel(self, Rect2(post.x - 118, post.y - 168, 236, 86), Color("c4472d"))
	Art.text(self, PLACES[s.stop] if s.stop <= MOON else "Deep space", post - Vector2(0, 144), 29, Art.CREAM)
	Art.text(self, say_height(real(s.y), true), post - Vector2(0, 109), 27, Color("f7d98a"))

func draw_gift(kind: String, c: Vector2, r: float) -> void:
	draw_colored_polygon(Art.snipped(c + Vector2(2, 6), r, 20), Color(0.1, 0.08, 0.12, 0.24))
	draw_colored_polygon(Art.snipped(c, r, 20), Art.CREAM)
	draw_colored_polygon(Art.snipped(c, r * 0.88, 20), Color(HELP[kind][1]).lightened(0.35))
	gift_pic(kind, c, r)

func gift_pic(kind: String, c: Vector2, r: float) -> void:
	if kind == "bubble":
		draw_arc(c, r * 0.52, 0, TAU, 24, Color.WHITE, r * 0.1, true)
		draw_arc(c, r * 0.32, 3.5, 4.5, 8, Color.WHITE, r * 0.12, true)
	elif kind == "poison":
		# A round paper bottle with something green in it
		draw_rect(Rect2(c + Vector2(-0.18, -0.72) * r, Vector2(0.36, 0.5) * r), Color("e3eef0"))
		draw_rect(Rect2(c + Vector2(-0.24, -0.86) * r, Vector2(0.48, 0.2) * r), Color("8a5a3a"))
		draw_colored_polygon(Art.snipped(c + Vector2(0, 0.16) * r, r * 0.56, 18), Color("e3eef0"))
		draw_colored_polygon(Art.snipped(c + Vector2(0, 0.2) * r, r * 0.46, 18), Color("5fb52f"))
		for q in [[-0.16, 0.1, 0.1], [0.14, 0.26, 0.13], [0.05, -0.05, 0.07]]: draw_circle(c + Vector2(q[0], q[1]) * r, q[2] * r, Color("b9ea7c"), true, -1, true)
	elif kind == "blocks":
		for i in 3: Fam.cube(self, "", i, Rect2(c + Vector2((i - 1.5) * r * 0.44, -r * 0.26), Vector2(r * 0.44, r * 0.44)))
	else: Fam.fit(self, keep(PICS[kind]), c, Vector2(r, r) * 1.36)

func ice_block(foot: Vector2, cold: float) -> void:
	var r := Rect2(foot - Vector2(66, 128), Vector2(132, 134))
	Art.panel(self, r.grow(8 * (1 - cold)), Color(0.72, 0.9, 1.0, 0.62 * cold), 0, 0, false)
	for q in [[18, 20, 18, 62], [32, 18, 32, 42], [104, 78, 104, 112]]: draw_line(r.position + Vector2(q[0], q[1]), r.position + Vector2(q[2], q[3]), Color(1, 1, 1, 0.85 * cold), 6, true)
	for i in 5: draw_colored_polygon(Art.snipped(r.position + Vector2(14 + i * 26, 2 + (i % 2) * 4), 15, 9), Color(0.98, 1, 1, cold))

func hero() -> void:
	var foot := at(pos)
	var air := state == "play" or absf(sin(t * 3.2)) > 0.3
	var turn := lean + (spin / 0.7 * TAU if spin > 0 and not Art.calm() else 0.0)
	var stretch := 1.0 + sq + (clampf(vel.y / 9000, -0.05, 0.09) if not Art.calm() else 0.0)
	var up := HERO * 0.5
	if on.has("rocket"): Fam.fit(self, keep(PICS.rocket), foot - Vector2(0, 28), Vector2(150, 170))
	var base := Transform2D(turn, Vector2(2.0 - stretch, stretch), 0, foot - Vector2(0, up)) * Transform2D(0, Vector2(0, up))
	set_meta("base", base)
	draw_set_transform_matrix(base)
	Art.runner(self, "num", Save.face(), Vector2.ZERO, HERO, t * 5, air, glad > 0 or state == "moon")
	set_meta("base", Transform2D.IDENTITY)
	draw_set_transform(Vector2.ZERO)
	if on.has("hat"):
		var hat := foot - Vector2(0, HERO * 1.62)
		Fam.fit(self, keep(PICS.hat), hat, Vector2(66, 62))
		var blade := 1.0 if Art.calm() else sin(t * 40)
		draw_line(hat + Vector2(-58 * blade, -28), hat + Vector2(58 * blade, -28), Color(1, 1, 1, 0.75), 9, true)
	if on.has("shoes"): for s in [-1, 1]: Fam.fit(self, keep(PICS.shoes), foot + Vector2(s * 20, -8), Vector2(46, 40))
	if on.has("jack"): Fam.fit(self, keep(PICS.jack), foot + Vector2(-62 if pos.x > 120 else 62, -34 - (0.0 if Art.calm() else absf(sin(t * 7)) * 18)), Vector2(62, 62))
	if state == "save" or on.has("bubble"):
		var c := at(middle())
		var r := 84.0 + (0.0 if Art.calm() else sin(t * 5) * 3)
		draw_colored_polygon(Art.snipped(c, r, 30), Color(0.75, 0.9, 0.95, 0.3 if state == "save" else 0.16))
		draw_arc(c, r, 0, TAU, 34, Color(1, 1, 1, 0.9 if state == "save" else 0.6), 5, true)
		draw_arc(c, r * 0.8, 3.6, 4.4, 8, Color.WHITE, 8, true)

func hud() -> void:
	if state == "ready": return
	var c := size.x / 2
	Art.panel(self, Rect2(c - 142, 28, 268, 76), Art.CREAM)
	var tall := say_height(real(high), true)
	var px := 40
	while Art.font.get_string_size(tall, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 240: px -= 1
	Art.text(self, tall, Vector2(c - 8, 66), px, Art.INK)
	# How many jumps so far, and the number to beat
	var beat := fewest() if from_stop == 0 else 0
	var said := "%d jump%s" % [jumps, "" if jumps == 1 else "s"]
	if state != "moon":
		Art.panel(self, Rect2(c - 142, 112, 268, 74 if beat > 0 else 48), Art.CREAM)
		Art.text(self, said, Vector2(c - 8, 137), 28, Art.INK)
	if beat > 0 and state != "moon": Art.text(self, "Record: %d" % beat, Vector2(c - 8, 166), 23, Color("c4472d"))
	journey()
	Art.panel(self, Rect2(size.x - 120, 28, 106, 76), Art.CREAM)
	Art.star(self, Vector2(size.x - 98, 66), 21)
	Art.text(self, str(got), Vector2(size.x - 54, 66), 36, Art.INK)
	if hard: for i in 3: Fam.fit(self, Art.pic("e_heart"), Vector2(size.x - 104 + i * 34, 128), Vector2(36, 36), Color.WHITE if i < bubbles else Color(0.1, 0.1, 0.2, 0.35))
	elif not endless(): for i in 3:
		var p := Vector2(size.x - 104 + i * 30, 124)
		draw_colored_polygon(Art.snipped(p, 12, 16), Color(0.75, 0.9, 0.95, 0.8 if i < bubbles else 0.15))
		draw_arc(p, 12, 0, TAU, 18, Color(1, 1, 1, 0.95 if i < bubbles else 0.35), 3, true)
	# The helpers that are working, with the time they have left around them
	var y := 170.0
	for k in on:
		var p := Vector2(52, y)
		draw_gift(k, p, 27)
		if k in AMMO:
			Art.text(self, str(int(on[k])), p + Vector2(26, 22), 28, Art.INK, 8)
			if Fam.PC and k == armed(): Keys.cap(self, Rect2(p + Vector2(-34, 34), Vector2(68, 26)), "Space")
		elif k != "bubble": draw_arc(p, 33, -PI / 2, -PI / 2 + TAU * clampf(on[k] / HELP[k][0], 0, 1), 30, Art.CREAM, 7, true)
		y += 78

## The whole way at a glance, from the Earth at the bottom to the Moon at the top.
func journey() -> void:
	var x := size.x - 26
	var a := size.y - 90
	var b := 220.0
	draw_line(Vector2(x, a), Vector2(x, b), Color(Art.CREAM, 0.85), 10, true)
	for i in range(1, MOON): draw_colored_polygon(Art.snipped(Vector2(x, lerpf(a, b, i / float(MOON))), 9, 10), Color("e9b23b") if i <= stop else Color("b8ad98"))
	earth(Vector2(x, a), 17)
	Fam.fit(self, Art.pic("e_moon"), Vector2(x, b - 8), Vector2(38, 38))
	Art.number(self, Save.face(), Vector2(x, lerpf(a, b, clampf(high / LEG / MOON, 0, 1)) + 14), 34)

func title() -> void:
	Art.text(self, "Moon Bounce", Vector2(size.x / 2, size.y * 0.15), 66, Art.INK, 18)
	Fam.fit(self, Art.pic("e_moon"), Vector2(size.x * 0.74, size.y * 0.3), Vector2(140, 140))
	if best() > 0: Art.text(self, "Best: " + say_height(real(best() * LEG), true), Vector2(size.x * 0.33, size.y * 0.25), 28, Art.INK, 18)
	var y := size.y * 0.25 + 40
	for h in [false, true]: if fewest(h) > 0:
		Art.text(self, ("Hard record: %d jumps" if h else "Moon record: %d jumps") % fewest(h), Vector2(size.x * 0.33, y), 28, Color("c4472d"), 18)
		y += 40

func card(s: String) -> void:
	var c := Vector2(size.x / 2, size.y / 2 - 60 if state == "over" else size.y * 0.25)
	Art.panel(self, Rect2(c - Vector2(230, 130), Vector2(460, 270)), Art.CREAM)
	var px := 48
	while Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 410: px -= 1
	Art.text(self, s, c - Vector2(0, 78), px, Art.INK)
	if state == "moon":
		Art.text(self, "%d jumps" % jumps, c - Vector2(0, 14), 56, Color("c4472d"))
		var under := "New record!" if record else "Record: %d jumps" % fewest() if fewest() > 0 else ""
		if from_stop > 0: under = "Start on Earth for a record"
		Art.text(self, under, c + Vector2(0, 36), 30, Art.INK)
		if record and not Art.calm(): for i in 2: Art.star(self, c + Vector2(-150 + i * 300, 36 + sin(t * 5 + i) * 5), 22)
	else: Art.text(self, say_height(real(high), true), c, 50, Color("c4472d"))
	Art.star(self, c + Vector2(-40, 82), 24)
	Art.text(self, str(got), c + Vector2(22, 82), 44, Art.INK)
