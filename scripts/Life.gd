extends RefCounted
## What the neighbors of Our Town do all day. They run errands, meet each other, come to look when something is built,
## go home after dark, and remember which of the kids helped them.
const Fam := preload("res://scripts/Fam.gd")
## What they do at a building: the picture they think of, what they carry away, and how they move. "in" goes inside for a while.
const DO := {bakery = ["e_bread", "e_cupcake", "in"], ice = ["e_icecream", "e_icecream", "hop"], pond = ["e_duck", "", "look"], play = ["e_happy", "", "hop"], library = ["e_book", "e_book", "in"],
	school = ["e_pencil", "e_apple", "in"], band = ["e_note", "", "dance"], shop = ["e_gift", "e_gift", "in"], clock = ["e_clock", "", "look"], wheel = ["e_happy", "e_balloon", "hop"],
	rocket = ["e_moon", "", "look"], fire = ["e_firetruck", "", "look"], post = ["e_mailbox", "e_mail", "in"], tower = ["e_brick", "", "look"], house = ["e_house", "", "in"]}
## Small talk, in pictures.
const TALK := ["e_sun", "e_cupcake", "e_rainbow", "e_kite", "e_cookie", "e_star", "e_balloon", "e_note", "e_fish", "e_rocket", "e_tulip", "e_apple", "e_happy"]
const NEAR := 230.0
const FRIEND := 3            # this many good deeds make a best friend
var town                     # TownView
var hush := 8.0              # seconds before a neighbor may talk by itself again

func setup(view) -> void:
	town = view
	for w in town.pals: w.merge({who = who_of(w.pic), plan = {}, inside = 0.0, hold = "", keep = 0.0, say = "", tell = 0.0, met = 0.0, v = 90.0})

## The name in Help.WISHES of whoever is on a picture, or nothing for the animals from Siren City.
static func who_of(pic: String) -> String:
	if pic.contains("buddy_"): return pic.get_slice("buddy_", 1).get_slice(".", 0)
	if pic.contains("pilot_"): return "c" + pic.get_slice("pilot_", 1).get_slice(".", 0)
	return ""

func bubble(w: Dictionary, pic: String, secs: float) -> void:
	w.say = pic
	w.tell = secs

func spare(w: Dictionary) -> bool: return w.plan.is_empty() and w.inside <= 0

func walk_to(w: Dictionary, x: float, v := 90.0) -> void:
	w.to = clampf(x, town.WEST + 120, town.land() - 120)
	w.v = v

# ---------------------------------------------------------------- every frame
func tick(d: float) -> void:
	hush = maxf(0, hush - d)
	var kid: Dictionary = town.kids[town.lead]
	for w in town.pals:
		w.hop = maxf(0, w.hop - d * 2.0)
		w.tell = maxf(0, w.tell - d)
		w.met = maxf(0, w.met - d)
		w.keep = maxf(0, w.keep - d)
		if w.keep <= 0: w.hold = ""
		if w.inside > 0:
			w.inside -= d
			if w.inside <= 0:
				w.hop = 0.8
				w.idle = town.rng.randf_range(1, 3)
			continue
		var going: bool = absf(w.to - w.x) > 3
		if going:
			w.dir = int(signf(w.to - w.x))
			w.x = move_toward(w.x, w.to, w.v * d)
			w.phase += d * w.v / 10
		if not w.plan.is_empty(): follow_plan(w, d, going)
		else:
			w.idle -= d
			if w.idle < 0: decide(w)
		if w.met <= 0 and w.who != "" and absf(w.x - kid.x) < NEAR and kid.ride == "" and w.plan.get("kind", "") in ["", "do"]: greet(w, kid)

func decide(w: Dictionary) -> void:
	var r: float = town.rng.randf()
	w.idle = town.rng.randf_range(3, 8)
	if town.dark():
		# Bedtime. Most of them go home, and whoever is still up yawns
		if r < 0.6 and errand(w, true): return
		if r < 0.8: bubble(w, "e_moon", 2.6)
		return
	if r < 0.55 and errand(w, false): return
	if r < 0.8 and meet(w): return
	walk_to(w, w.x + town.rng.randf_range(-600, 600))

## Goes to a building that stands, and not too far away.
func errand(w: Dictionary, home: bool) -> bool:
	var spots: Array = []
	for i in town.lots.size():
		var id: String = town.lots[i]
		if id == "" or town.work.has(id) or absf(town.lot_x(i) - w.x) > 1700: continue
		if not home or id.begins_with("house"): spots.append(i)
	if spots.is_empty(): return false
	var i: int = spots[town.rng.randi() % spots.size()]
	w.plan = {kind = "do", lot = i, t = 0.0, on = false}
	walk_to(w, town.lot_x(i) + (0.0 if home else town.rng.randf_range(-130, 130)))
	return true

func meet(w: Dictionary) -> bool:
	for q in town.pals:
		if is_same(q, w) or not spare(q) or absf(q.x - w.x) > 700: continue
		var m: float = (q.x + w.x) / 2
		var side := 1.0 if q.x >= w.x else -1.0
		w.plan = {kind = "chat", with = q, t = 0.0, turn = 0, first = true}
		q.plan = {kind = "chat", with = w, t = 0.0, turn = 1, first = false}
		walk_to(w, m - side * 46)
		walk_to(q, m + side * 46)
		return true
	return false

func follow_plan(w: Dictionary, d: float, going: bool) -> void:
	var p: Dictionary = w.plan
	match p.kind:
		"do":
			if going: return
			var id: String = town.lots[p.lot]
			if id == "" or town.work.has(id): return done(w)
			var how: Array = DO["house" if id.begins_with("house") else id]
			if not p.on:
				p.on = true
				bubble(w, how[0], 2.2)
			p.t += d
			match how[2]:
				"hop": if w.hop <= 0: w.hop = 1.0
				"dance":
					w.phase += d * 7
					if int(p.t * 2) % 2 != int((p.t - d) * 2) % 2: w.dir = -w.dir
				"in": if p.t > 1.1:
					w.inside = town.rng.randf_range(16, 30) if town.dark() else town.rng.randf_range(4, 8)
					w.hold = how[1]
					w.keep = w.inside + 14
					return done(w)
			if p.t > 5.5:
				if how[1] != "":
					w.hold = how[1]
					w.keep = 14.0
				done(w)
		"chat":
			var q: Dictionary = p.with
			if q.plan.get("kind", "") != "chat" or not is_same(q.plan.with, w): return done(w)
			if going or absf(q.to - q.x) > 3: return
			w.dir = 1 if q.x > w.x else -1
			p.t += d
			# They take turns, a picture at a time
			var n := int(p.t / 1.5)
			if n > 4: return done(w)
			if n % 2 == p.turn and w.tell <= 0 and p.t - n * 1.5 < 0.4:
				bubble(w, "e_heart" if n >= 3 else TALK[town.rng.randi() % TALK.size()], 1.3)
				w.hop = 0.5
		"look":
			if going: return
			w.dir = 1 if p.x > w.x else -1
			p.t += d
			if p.t > p.last: done(w)
			elif p.cheer and w.hop <= 0: w.hop = 1.0
		"along":
			# A best friend walks beside the child for a while
			var kid: Dictionary = town.kids[town.lead]
			p.t += d
			if absf(kid.x - w.x) > 130: walk_to(w, kid.x - 96 * kid.dir, 250.0 if absf(kid.x - w.x) > 300 else 170.0)
			if fmod(p.t, 6.0) < d: bubble(w, "e_heart", 1.6)
			if p.t > 24: done(w)

func done(w: Dictionary) -> void:
	w.plan = {}
	w.v = 90.0
	w.idle = town.rng.randf_range(1.5, 5)

# ---------------------------------------------------------------- what the family does
## The hammer goes: two come to watch. When the building stands, everybody comes to cheer.
func hammered(x: float, last: bool) -> void:
	var list: Array = town.pals.filter(func(w): return w.inside <= 0 and absf(w.x - x) < 1700)
	list.sort_custom(func(a, b): return absf(a.x - x) < absf(b.x - x))
	for i in mini(list.size(), 9 if last else 2):
		var w: Dictionary = list[i]
		w.plan = {kind = "look", x = x, t = 0.0, last = 5.0 if last else 3.0, cheer = last}
		var side := -1.0 if i % 2 == 0 else 1.0
		walk_to(w, x + side * (150 + i / 2 * 62), 330.0 if last else 200.0)
		bubble(w, "e_happy" if last else "e_hammer", 3.4)

## What a neighbor remembers of this child: how often they helped, and with what.
func memory(w: Dictionary) -> Array: return Help.memory(w.who, town.kids[town.lead].id) if w.who != "" else []

func greet(w: Dictionary, kid: Dictionary) -> void:
	w.met = 45.0
	var m := memory(w)
	if m.is_empty(): return
	w.dir = 1 if kid.x > w.x else -1
	w.hop = 1.0
	# They think of the very thing that this child helped them with
	bubble(w, Help.WISHES[m[1]][2] if Help.WISHES.has(m[1]) else "e_heart", 3.2)
	# One best friend at a time comes along, the others wave
	var best: bool = m[0] >= FRIEND and not town.pals.any(func(q): return q.plan.get("kind", "") == "along")
	if best: w.plan = {kind = "along", t = 0.1}
	else:
		done(w)
		w.idle = 3.5
	if hush > 0 or not Sound.quiet() or town.state != "walk" or town.flow or town.thanks.size(): return
	hush = 40.0
	Sound.say(["mem_best" if best else "mem_" + w.who])

## A tap. True when the neighbor had something of its own to say.
func tapped(w: Dictionary) -> bool:
	var m := memory(w)
	if m.is_empty():
		bubble(w, TALK[town.rng.randi() % TALK.size()], 2.0)
		return false
	bubble(w, Help.WISHES[m[1]][2] if Help.WISHES.has(m[1]) else "e_heart", 3.0)
	Sound.say(["mem_" + w.who])
	return true

# ---------------------------------------------------------------- the picture
func paint(w: Dictionary) -> void:
	var foot := Vector2(town.sx(w.x), town.WALK + w.get("y", 0) - sin(clampf(w.hop, 0, 1) * PI) * 44)
	if absf(foot.x - town.wide() / 2) > town.wide() / 2 + 100: return
	var tall: float = w.get("small", 88.0)
	if w.hold != "": Fam.fit(town.world, Art.pic(w.hold), foot + Vector2(34 * w.dir, -tall * 0.42), Vector2(38, 38))
	if w.tell <= 0: return
	var c := foot + Vector2(10, -tall - 44)
	var k := clampf(w.tell * 6, 0.05, 1)
	var on: Control = town.world
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 20) * k, c + Vector2(6, 20) * k, c + Vector2(-10, 40) * k]), Art.CREAM)
	Art.panel(on, Rect2(c - Vector2(34, 32) * k, Vector2(68, 60) * k), Art.CREAM)
	Fam.fit(on, Art.pic(w.say), c - Vector2(0, 2), Vector2(46, 42) * k)
