extends Control
## Munch Maze: run through a maze, eat every cookie, and stay away from the monsters. Six powers help.
## Every maze is new, the left half is the mirror of the right one, and there is never a dead end.
## The easy way can not be lost: whoever is caught starts again from the bottom and keeps everything. Hard mode has three hearts.
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
const W := 21
const H := 11
const HOME := Vector2i(10, 5)
const START := Vector2i(9, 9)
const DIRS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
## How long every power lasts, in seconds, and its color. The bubble stays until it is needed, and the poison works at once.
const POWERS := {star = [7.5, "e9b23b"], snow = [6.0, "8fbfe0"], shoes = [9.0, "7a3e5d"], jack = [11.0, "e07a2f"], bubble = [0.0, "6aa5c9"], poison = [0.0, "5f9f3f"]}
const PICS := {star = "", snow = "res://art/k_snowball.png", shoes = "res://art/e_shoe.png", jack = "res://art/e_jack.png", bubble = "", poison = ""}
## The floor, the walls, their light side, and the monsters that live there.
const LANDS := [["meadow", "cfdc9c", "4e7f4b", "6c9d5f", ["meadow", "farm", "town", "snow"]], ["candy", "f6d9dc", "b0476a", "d2718f", ["candy", "town", "ocean", "farm"]], ["snow", "dfeaf1", "5f8fb0", "8fb8d2", ["snow", "space", "candy", "meadow"]],
	["farm", "efdca4", "a8642e", "c98a45", ["farm", "meadow", "town", "candy"]], ["ocean", "bfe0dc", "2a7f7a", "4aa39b", ["ocean", "snow", "space", "farm"]], ["space", "3a3f6e", "8a7ab8", "ab9dd2", ["space", "town", "ocean", "candy"]]]
var main
var app
var rng := RandomNumberGenerator.new()
var state := "ready"          # ready, play, caught, win, over
var hard := false
var t := 0.0
var level := 1
var score := 0
var record := false
var hearts := 3
var open := PackedByteArray()  # 1 where somebody can walk
var dots := {}                 # cell -> true
var left_over := 0
var dist := PackedInt32Array() # steps from every cell to the player
var home_dist := PackedInt32Array()
var me := {}
var want := Vector2i.ZERO
var foes: Array = []
var gifts := {}                # cell -> kind
var treat := {}                # a cupcake that comes once: {at, t}
var bag: Array = []
var next_gift := 9.0
var on := {}
var chain := 0
var wait := 0.0
var bits: Array = []
var words: Array = []
var shots: Array = []          # drops of poison: {p, foe}
var eaten := 0
var k := 50.0                  # one cell on the screen
var o := Vector2.ZERO
var walls := Control.new()
var press := Vector2(-1, -1)
var slid := false
var steered := false

func best(h := hard) -> int: return Save.cfg.get_value("maze", "best_hard" if h else "best", 0)
func land() -> Array: return LANDS[(level - 1) % LANDS.size()]
func idx(c: Vector2i) -> int: return c.y * W + c.x
func wrap_x(c: Vector2i) -> Vector2i: return Vector2i(posmod(c.x, W), c.y)
func can_go(c: Vector2i) -> bool:
	c = wrap_x(c)
	return c.y >= 0 and c.y < H and open[idx(c)] == 1

func _ready() -> void:
	rng.randomize()
	walls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walls.show_behind_parent = true
	walls.draw.connect(paint_walls)
	add_child(walls)
	resized.connect(_size)
	new_maze()
	_size()
	Sound.say(["mz_hi_pc" if Fam.PC else "mz_hi"])

func _size() -> void:
	k = minf((size.x - 24) / W, (size.y - 128) / H)
	o = Vector2((size.x - k * W) / 2, 114 + (size.y - 122 - k * H) / 2)
	walls.size = size
	walls.queue_redraw()
	build()

# ---------------------------------------------------------------- the maze
func set_open(c: Vector2i, v := 1) -> void:
	open[idx(c)] = v
	open[idx(Vector2i(W - 1 - c.x, c.y))] = v

func new_maze() -> void:
	open.resize(W * H)
	open.fill(0)
	# Dig through the left half, five rooms wide and five high
	var been := {Vector2i(4, 2): true}
	var stack: Array = [Vector2i(4, 2)]
	set_open(Vector2i(9, 5))
	while stack.size():
		var c: Vector2i = stack[-1]
		var ways: Array = DIRS.filter(func(d): return room_ok(c + d) and not been.has(c + d))
		if ways.is_empty():
			stack.pop_back()
			continue
		var d: Vector2i = ways[rng.randi() % ways.size()]
		been[c + d] = true
		set_open(c * 2 + Vector2i.ONE + d)
		set_open((c + d) * 2 + Vector2i.ONE)
		stack.append(c + d)
	# Doors in the middle, and a tunnel from one side to the other
	for r in [2, rng.randi() % 2, 3 + rng.randi() % 2]: open[idx(Vector2i(10, r * 2 + 1))] = 1
	open[idx(Vector2i(0, 5))] = 1
	open[idx(Vector2i(W - 1, 5))] = 1
	# No dead ends: one more door wherever there is only one
	for again in 2: for y in 5: for x in 5:
		var c := Vector2i(x, y) * 2 + Vector2i.ONE
		var shut: Array = DIRS.filter(func(d): return not can_go(c + d) and (room_ok(Vector2i(x, y) + d) or c.x + d.x == 10))
		var doors: int = DIRS.filter(func(d): return can_go(c + d)).size()
		if doors < 2 and shut.size(): set_open(c + shut[rng.randi() % shut.size()])
	for i in 3:
		var c := Vector2i(rng.randi() % 5, rng.randi() % 5)
		var d: Vector2i = DIRS[rng.randi() % 4]
		if room_ok(c + d): set_open(c * 2 + Vector2i.ONE + d)
	home_dist = steps_from(HOME)
	dots.clear()
	for y in H: for x in W: if open[y * W + x]: dots[Vector2i(x, y)] = true
	for c in [START, HOME]: dots.erase(c)
	gifts.clear()
	treat = {}
	eaten = 0
	next_gift = 9
	bag.clear()
	# Four powers wait near the corners
	for c in [Vector2i(1, 1), Vector2i(W - 2, 1), Vector2i(1, H - 2), Vector2i(W - 2, H - 2)]:
		gifts[c] = draw_gift_kind()
		dots.erase(c)
	left_over = dots.size()
	put_all()
	if walls.is_inside_tree(): walls.queue_redraw()
	Sound.tune({farm = "meadow"}.get(land()[0], land()[0]))

func room_ok(c: Vector2i) -> bool: return c.x >= 0 and c.x < 5 and c.y >= 0 and c.y < 5

func draw_gift_kind() -> String:
	if bag.is_empty():
		bag = POWERS.keys()
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var q = bag[i]
			bag[i] = bag[j]
			bag[j] = q
	return bag.pop_back()

## Everybody back to where they begin.
func put_all() -> void:
	me = {at = START, dir = Vector2i.ZERO, f = 0.0, look = 1.0}
	want = Vector2i.ZERO
	var many := mini(5, 2 + (level - 1) / 2 + (1 if hard else 0))
	var spots := [HOME, Vector2i(9, 5), Vector2i(11, 5), Vector2i(10, 1) if can_go(Vector2i(10, 1)) else Vector2i(9, 1), Vector2i(11, 1)]
	foes = foes.filter(func(f): return f.gone)
	many -= foes.size()
	for i in maxi(0, many):
		foes.append({at = spots[i], dir = Vector2i.ZERO, f = 0.0, kind = i, b = Beast.make(land()[4][i % 4]), sent = false, rest = 1.2 + i * 1.6, gone = false, ice = 0.0})
	on.erase("star")
	on.erase("snow")
	shots.clear()
	dist = steps_from(me.at)

func steps_from(c: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(W * H)
	out.fill(999)
	out[idx(c)] = 0
	var line: Array = [c]
	var i := 0
	while i < line.size():
		var q: Vector2i = line[i]
		i += 1
		for d in DIRS:
			var n := wrap_x(q + d)
			if n.y < 0 or n.y >= H or open[idx(n)] == 0 or out[idx(n)] < 999: continue
			out[idx(n)] = out[idx(q)] + 1
			line.append(n)
	return out

# ---------------------------------------------------------------- buttons
func build() -> void:
	for c in get_children(): if c != walls: c.queue_free()
	add_child(Btn.make(Rect2(20, 14, 84, 84), "home", "", Color("c4472d"), func(): main.open("menu")))
	var c := size / 2
	match state:
		"ready":
			var a := big("Munch!", Vector2(c.x - 210, c.y + 10), Color("4e7f4b"), func(): start(false))
			a.size_px = 54
			a.picked = true
			var h := Btn.make(Rect2(c.x - 210, c.y + 144, 420, 96), "", "", Color("7a3e5d"), func(): start(true))
			h.set_meta("read", "Hard mode")
			h.draw_more = func(q: Btn, m: Vector2):
				Art.text(q, "Hard mode", Vector2(150, m.y), 40, Art.CREAM)
				Art.panel(q, Rect2(268, m.y - 27, 134, 54), Art.CREAM, 0, 0, false)
				for i in 3: Fam.fit(q, Art.pic("e_heart"), Vector2(296 + i * 39, m.y), Vector2(36, 36))
			add_child(h)
		"win": big("Next maze!", Vector2(c.x - 210, c.y + 90), Color("4e7f4b"), next_maze).picked = true
		"over":
			big("Try again!", Vector2(c.x - 430, c.y + 90), Color("4e7f4b"), func(): start(true)).picked = true
			big("Easy mode", Vector2(c.x + 10, c.y + 90), Color("2f5d8a"), func(): start(false))

func big(s: String, at: Vector2, c: Color, act: Callable) -> Btn:
	var b := Btn.make(Rect2(at, Vector2(420, 112)), "", s, c, act)
	b.size_px = 46
	add_child(b)
	return b

func start(h: bool) -> void:
	hard = h
	level = 1
	score = 0
	hearts = 3
	record = false
	on.clear()
	foes.clear()
	new_maze()
	state = "play"
	Sound.play("whoosh")
	build()

func next_maze() -> void:
	level += 1
	on.clear()
	foes.clear()
	new_maze()
	state = "play"
	Sound.play("whoosh")
	build()

# ---------------------------------------------------------------- moving
func fast_me() -> float: return minf(6.2, 4.3 + level * 0.1) * (1.5 if on.has("shoes") else 1.0)
func fast(f: Dictionary) -> float:
	if f.sent: return 9.0
	var v := minf(5.4, 2.5 + level * 0.17 + (0.75 if hard else 0.0))
	return v * 0.6 if on.has("star") else v

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	for f in foes: if f.ice <= 0: f.b.tick(d)
	match state:
		"play": play(d)
		"caught":
			wait -= d
			if wait <= 0: after_caught()
	for b in bits:
		b.t += d
		b.v.y += 620 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.t < 0.9)
	for w in words: w.t += d
	words = words.filter(func(w): return w.t < 1.1)
	queue_redraw()

func play(d: float) -> void:
	for q in on.keys():
		if q == "bubble": continue
		on[q] -= d
		if on[q] <= 0: on.erase(q)
	if not on.has("star"): chain = 0
	key_way()
	walk_me(d)
	for f in foes: if not f.gone: walk_foe(f, d)
	if state != "play": return
	if on.has("jack"): fetch()
	for s in shots:
		var to := spot(s.foe) - Vector2(0, k * 0.4)
		s.p = s.p.move_toward(to, 1300 * d)
		if s.p.distance_to(to) < 16:
			s.foe.gone = true
			s.hit = true
			Sound.play("pop", 0.8)
			puff(to, 20, Color("7fc24f"))
			add_score(100, to, "Poof!")
	shots = shots.filter(func(s): return not s.has("hit"))
	next_gift -= d
	if next_gift < 0:
		next_gift = rng.randf_range(11, 16)
		if gifts.size() < 3: drop_gift()
	if not treat.is_empty():
		treat.t -= d
		if treat.t <= 0: treat = {}

## A new power, somewhere that is not too close.
func drop_gift() -> void:
	var list: Array = []
	for y in H: for x in W:
		var c := Vector2i(x, y)
		if open[idx(c)] and not gifts.has(c) and dist[idx(c)] > 6 and c.x > 0 and c.x < W - 1: list.append(c)
	if list.is_empty(): return
	var c: Vector2i = list[rng.randi() % list.size()]
	gifts[c] = draw_gift_kind()
	puff(center(c), 8, Color(POWERS[gifts[c]][1]))
	Sound.play("sparkle", 1.2)

func walk_me(d: float) -> void:
	# Turning round is always possible, at once
	if me.dir != Vector2i.ZERO and want == -me.dir:
		me.at = wrap_x(me.at + me.dir)
		me.dir = want
		me.f = 1 - me.f
	var go := fast_me() * d
	while go > 0:
		if me.dir == Vector2i.ZERO or me.f >= 1:
			if me.f >= 1:
				me.at = wrap_x(me.at + me.dir)
				me.f = 0.0
				arrive()
				if state != "play": return
			if want != Vector2i.ZERO and can_go(me.at + want): me.dir = want
			elif me.dir != Vector2i.ZERO and not can_go(me.at + me.dir): me.dir = Vector2i.ZERO
			if me.dir == Vector2i.ZERO: return
			if me.dir.x != 0: me.look = signf(me.dir.x)
		var step := minf(go, 1.0 - me.f)
		me.f += step
		go -= step
		if step <= 0.0001: go = 0
		if me.f > 0.999: me.f = 1.0

func arrive() -> void:
	dist = steps_from(me.at)
	eat(me.at)
	if gifts.has(me.at): take(me.at)
	if not treat.is_empty() and treat.at == me.at:
		add_score(200, center(me.at), "Yum! 200")
		Save.earn(1)
		Sound.play("sparkle")
		treat = {}

func eat(c: Vector2i) -> void:
	if not dots.has(c): return
	dots.erase(c)
	eaten += 1
	score += 10
	if eaten % 2: Sound.play("chomp", 1.1 + 0.1 * (eaten % 4))
	puff(center(c), 2, Color("c98a45"))
	if eaten == left_over / 2:
		treat = {at = HOME, t = 14.0}
		Sound.play("ding")
	if dots.is_empty(): win()

## Jack brings the cookies that are close by.
func fetch() -> void:
	for y in range(-2, 3): for x in range(-2, 3):
		var c := wrap_x(me.at + Vector2i(x, y))
		if c.y >= 0 and c.y < H and absi(x) + absi(y) < 4 and dots.has(c):
			eat(c)
			if state != "play": return

func take(c: Vector2i) -> void:
	var kind: String = gifts[c]
	gifts.erase(c)
	score += 50
	Sound.play("sparkle")
	Sound.say(["mz_" + kind])
	puff(center(c), 14, Color(POWERS[kind][1]))
	if kind == "poison":
		var who: Array = foes.filter(func(f): return not f.gone and not f.sent)
		who.sort_custom(func(a, b): return dist[idx(a.at)] < dist[idx(b.at)])
		if who.size(): shots.append({p = center(c), foe = who[0]})
		return
	on[kind] = POWERS[kind][0]
	if kind == "star":
		chain = 0
		for f in foes: if f.dir != Vector2i.ZERO and not f.sent and not f.gone: turn_round(f)
	if kind == "snow": for f in foes: f.ice = POWERS.snow[0]

func turn_round(f: Dictionary) -> void:
	f.at = wrap_x(f.at + f.dir)
	f.dir = -f.dir
	f.f = 1 - f.f

func walk_foe(f: Dictionary, d: float) -> void:
	f.ice = maxf(0, f.ice - d)
	if f.ice <= 0:
		if f.rest > 0: f.rest -= d
		else:
			f.f += fast(f) * d
			if f.dir == Vector2i.ZERO or f.f >= 1:
				if f.dir != Vector2i.ZERO: f.at = wrap_x(f.at + f.dir)
				f.f = fmod(f.f, 1.0) if f.dir != Vector2i.ZERO else 0.0
				if f.sent and f.at == HOME:
					f.sent = false
					f.rest = 1.6
					f.dir = Vector2i.ZERO
				else: f.dir = choose(f)
	if f.sent or f.ice > 0: return
	if spot(f).distance_to(spot(me)) < k * 0.62: meet(f)

func choose(f: Dictionary) -> Vector2i:
	var ways: Array = DIRS.filter(func(d): return can_go(f.at + d))
	if ways.size() > 1: ways.erase(-f.dir)
	if ways.is_empty(): return Vector2i.ZERO
	var map: PackedInt32Array = home_dist if f.sent else dist
	var near := func(a, b): return map[idx(wrap_x(f.at + a))] < map[idx(wrap_x(f.at + b))]
	if f.sent:
		ways.sort_custom(near)
		return ways[0]
	if on.has("star"):
		ways.sort_custom(near)
		return ways[-1]
	var smart := minf(0.92, 0.42 + level * 0.06 + (0.2 if hard else 0.0))
	var far: int = dist[idx(f.at)]
	match f.kind % 4:
		1: smart *= 0.75                       # goes where the player will be
		2: smart = smart if far < 7 else 0.15   # looks around, and chases from close by
		3: smart = smart if far > 6 else 0.3    # shy up close
	if rng.randf() > smart: return ways[rng.randi() % ways.size()]
	if f.kind % 4 == 1:
		var goal: Vector2i = me.at + me.dir * 4
		ways.sort_custom(func(a, b): return Vector2(f.at + a).distance_to(goal) < Vector2(f.at + b).distance_to(goal))
	else: ways.sort_custom(near)
	return ways[0]

func meet(f: Dictionary) -> void:
	if on.has("star"):
		chain += 1
		f.sent = true
		f.b.bonk(1.3, signf(spot(me).x - spot(f).x), false)
		Sound.play("boing", 0.8 + chain * 0.12)
		add_score(100 * int(pow(2, chain)), spot(f), "")
		Save.earn(1)
		return
	if on.has("bubble"):
		on.erase("bubble")
		f.sent = true
		Sound.play("pop")
		puff(spot(me), 18, Color("bfe3ee"))
		words.append({p = spot(me) - Vector2(0, k), s = "Pop!", t = 0.0})
		return
	state = "caught"
	wait = 1.5
	Sound.play("dizzy")
	if hard: hearts -= 1
	keep_best()
	if not hard or hearts > 0: Sound.say(["mz_oops"])

func after_caught() -> void:
	if hard and hearts <= 0:
		state = "over"
		Sound.play("whoosh", 0.7)
		Sound.say(["mz_best" if record else "mz_over"])
		build()
		return
	put_all()
	state = "play"

func win() -> void:
	state = "win"
	Save.earn(3)
	score += 500
	keep_best()
	Sound.play("win")
	Sound.say(["mz_win"])
	for i in 50: bits.append({p = Vector2(rng.randf() * size.x, size.y * 0.55), v = Vector2(rng.randf_range(-200, 200), rng.randf_range(-560, -220)), t = 0.0, r = rng.randf_range(5, 10), c = Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "b0476a"][i % 5])})
	build.call_deferred()

func add_score(n: int, p: Vector2, s: String) -> void:
	score += n
	words.append({p = p - Vector2(0, k * 0.7), s = s if s != "" else str(n), t = 0.0})

func keep_best() -> void:
	if score <= best(): return
	record = best() > 0
	Save.cfg.set_value("maze", "best_hard" if hard else "best", score)
	Save.cfg.set_value("maze", "level", maxi(level, Save.cfg.get_value("maze", "level", 0)))
	Save.write()

func _exit_tree() -> void: keep_best()

func puff(p: Vector2, n: int, c: Color) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = p, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(60, 200) - Vector2(0, 60), t = 0.3, r = rng.randf_range(3, 7), c = c.lightened(rng.randf() * 0.3)})

# ---------------------------------------------------------------- hands
func turn(d: Vector2) -> void:
	if state != "play" or d.length() < 1: return
	steered = true
	want = Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))

## Sliding a finger in any direction runs there. A short tap runs toward the place that was tapped.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press = e.position
			slid = false
		else:
			if press.x >= 0 and not slid: turn(e.position - spot(me))
			press = Vector2(-1, -1)
	elif e is InputEventMouseMotion and press.x >= 0 and e.position.distance_to(press) > 30:
		turn(e.position - press)
		press = e.position
		slid = true

func key_way() -> void:
	if not Fam.PC: return
	var x := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var y := float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))
	# With two keys down, the one that was not going yet wins, so corners are easy
	if x != 0 and y != 0:
		if me.dir.x != 0: x = 0
		else: y = 0
	if x != 0 or y != 0: turn(Vector2(x, y))

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	var way: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_A: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_D: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_W: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_S: Vector2.DOWN}.get(e.keycode, Vector2.ZERO)
	if way != Vector2.ZERO: turn(way)
	elif e.keycode in [KEY_SPACE, KEY_ENTER]:
		match state:
			"ready": start(false)
			"win": next_maze()
			"over": start(hard)
			_: return
	else: return
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- drawing
func center(c: Vector2i) -> Vector2: return o + (Vector2(c) + Vector2(0.5, 0.5)) * k
func spot(a: Dictionary) -> Vector2: return center(a.at) + Vector2(a.dir) * a.f * k

func paint_walls() -> void:
	var l := land()
	Art.scenery(walls, size, 300, {farm = "farm"}.get(l[0], l[0]), size.y - 40)
	walls.draw_rect(Rect2(Vector2.ZERO, size), Color(Color(l[1]).darkened(0.25), 0.55))
	Art.panel(walls, Rect2(o - Vector2(6, 6), Vector2(W, H) * k + Vector2(12, 12)), Color(l[1]))
	# Bushes, all along the walls. First the shadows, so that they never fall on another bush
	var list: Array = []
	for y in H: for x in W:
		var c := Vector2i(x, y)
		if open[idx(c)]: continue
		list.append(center(c))
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n.x < W and n.y < H and not open[idx(n)]: list.append(center(c) + Vector2(d) * k * 0.5)
	for p in list: walls.draw_colored_polygon(Art.snipped(p + Vector2(3, 7), k * 0.37, 11), Color(0.1, 0.08, 0.15, 0.25))
	for p in list: walls.draw_colored_polygon(Art.snipped(p, k * 0.37, 11), Color(l[2]))
	for i in list.size(): walls.draw_colored_polygon(Art.snipped(list[i] - Vector2(k * 0.05, k * 0.08), k * 0.25, 9), Color(l[3]).lightened(0.05 * (i % 3)))
	if l[0] in ["meadow", "candy"]:
		for i in range(0, list.size(), 7): walls.draw_colored_polygon(Art.snipped(list[i] + Vector2(k * 0.08, -k * 0.06), k * 0.075, 6), Color(["f3e2bd", "e9b23b", "e07a8f"][i % 3]))

func _draw() -> void:
	var crumb := Color("a8642e") if land()[0] != "space" else Color("f3e2bd")
	for c in dots:
		var p := center(c)
		draw_circle(p + Vector2(1, 2), k * 0.155, Color(0.1, 0.08, 0.15, 0.25))
		draw_circle(p, k * 0.155, crumb)
		draw_circle(p - Vector2(k, k) * 0.03, k * 0.035, crumb.darkened(0.45) if land()[0] != "space" else Color("c98a45"))
	for c in gifts: power(gifts[c], center(c) + Vector2(0, 0.0 if Art.calm() else sin(t * 3 + c.x) * 3), k * 0.5)
	if not treat.is_empty() and (treat.t > 3 or fmod(t, 0.4) < 0.25): Fam.fit(self, Art.pic("e_cupcake"), center(treat.at), Vector2(k, k) * 0.95)
	for f in foes: if not f.gone: draw_foe(f)
	if state != "over": hero()
	for s in shots: power("poison", s.p, 18, false)
	for b in bits: draw_colored_polygon(Art.snipped(b.p, b.r * (1.3 - b.t), 7), b.get("c", Art.CREAM))
	for w in words: Art.text(self, w.s, w.p - Vector2(0, w.t * 40), 34, Art.INK, 12)
	hud()
	match state:
		"ready": card("Munch Maze", ("Best: %s" % commas(best(false)) if best(false) else "Eat every cookie!") + ("     Hard: %s" % commas(best(true)) if best(true) else ""))
		"win": card("Maze %d is done!" % level, "%s points" % commas(score))
		"over": card("New best score!" if record else "Great munching!", "%s points" % commas(score))
	if state == "play" and not steered and t > 0.6:
		var p := spot(me)
		if Fam.PC: Keys.arrows(self, p - Vector2(0, k * 2.4), 44, [Vector2.LEFT, Vector2.UP, Vector2.RIGHT][int(t * 1.6) % 3], false)
		else:
			var f := fmod(t, 1.4) / 1.4
			Fam.fit(self, Art.pic("e_hand"), p + Vector2(lerpf(-10, 150, smoothstep(0.1, 0.8, f)), 30), Vector2(84, 84))

func card(a: String, b: String) -> void:
	var c := size / 2
	Art.panel(self, Rect2(c + Vector2(-330, -200), Vector2(660, 250 if state != "ready" else 190)), Art.CREAM)
	Art.text(self, a, c - Vector2(0, 130), 64, Art.INK)
	Art.text(self, b, c - Vector2(0, 50), 36, Color("c4472d"))

func draw_foe(f: Dictionary) -> void:
	var p := spot(f) + Vector2(0, k * 0.42)
	var tall := k * 1.3
	if f.sent:
		# On the way home: only small and dizzy
		f.b.dizzy = maxf(f.b.dizzy, 0.5)
		draw_set_transform(Vector2.ZERO)
		f.b.paint(self, p, 0.0, tall * 0.62)
		return
	if on.has("star") and state == "play":
		var blink: bool = on.star < 2.0 and fmod(t, 0.3) < 0.15
		draw_arc(p - Vector2(0, tall * 0.45), tall * 0.62, 0, TAU, 26, Color("fffdf0") if blink else Color("e9b23b"), 5, true)
		f.b.dizzy = maxf(f.b.dizzy, 0.12)
	f.b.paint(self, p, 0.0, tall)
	if f.ice > 0:
		var a := 1.0 if f.ice > 1.2 or fmod(t, 0.3) < 0.2 else 0.5
		var r := Rect2(p - Vector2(tall * 0.52, tall * 1.02), Vector2(tall, tall) * 1.05)
		draw_rect(r, Color(0.72, 0.9, 1.0, 0.6 * a))
		draw_line(r.position + Vector2(8, 10), r.position + Vector2(8, r.size.y * 0.5), Color(1, 1, 1, 0.9 * a), 4, true)
		draw_line(r.position + Vector2(17, 9), r.position + Vector2(17, r.size.y * 0.32), Color(1, 1, 1, 0.9 * a), 4, true)
		for i in 4: draw_colored_polygon(Art.snipped(r.position + Vector2((i + 0.5) * r.size.x / 4, 1), r.size.x * 0.14, 8), Color(1, 1, 1, a))

func hero() -> void:
	var p := spot(me) + Vector2(0, k * 0.42)
	var tall := k * 1.06
	var go: bool = me.dir != Vector2i.ZERO and state == "play"
	Art.shadow(self, p, tall)
	if on.has("shoes") and go and not Art.calm(): for i in 3: draw_line(p - Vector2(me.dir) * k * 0.5 + Vector2(-abs(me.dir.y) * (i - 1) * 9, -tall * (0.2 + i * 0.25) * absi(me.dir.x)), p - Vector2(me.dir) * k * 1.0 + Vector2(-abs(me.dir.y) * (i - 1) * 9, -tall * (0.2 + i * 0.25) * absi(me.dir.x)), Color(1, 1, 1, 0.7), 4, true)
	var lean := 0.0 if Art.calm() else (sin(t * 16) * 0.1 if go else sin(t * 3) * 0.03)
	if state == "caught" and not Art.calm(): lean = (1.5 - wait) * 9
	var up := absf(sin(t * 16)) * 5 if go and not Art.calm() else 0.0
	if state == "win": up = absf(sin(t * 7)) * 16
	draw_set_transform_matrix(Transform2D(lean, p - Vector2(0, up + tall * 0.5)) * Transform2D(0, Vector2(0, tall * 0.5)))
	Art.number(self, Save.face(), Vector2.ZERO, tall)
	draw_set_transform(Vector2.ZERO)
	var c := p - Vector2(0, tall * 0.55)
	if on.has("bubble"):
		draw_circle(c, tall * 0.78, Color(0.75, 0.92, 1, 0.28))
		draw_arc(c, tall * 0.78, 0, TAU, 32, Color(1, 1, 1, 0.95), 4, true)
	if on.has("star"): for i in 3: Art.star(self, c + Vector2.from_angle(t * 4 + i * TAU / 3) * tall * 0.8, 9)
	if on.has("jack"): Fam.fit(self, keep(PICS.jack), p - Vector2(me.look * k * 0.62, k * 0.2), Vector2(k, k) * 0.6)

var held := {}
func keep(path: String) -> Texture2D:
	if not held.has(path): held[path] = load(path)
	return held[path]

func power(kind: String, c: Vector2, r: float, plate := true) -> void:
	if plate:
		draw_colored_polygon(Art.snipped(c + Vector2(2, 5), r, 18), Color(0.1, 0.08, 0.12, 0.28))
		draw_colored_polygon(Art.snipped(c, r, 18), Art.CREAM)
		draw_colored_polygon(Art.snipped(c, r * 0.86, 18), Color(POWERS[kind][1]).lightened(0.35))
	match kind:
		"star": Art.star(self, c, r * 0.6)
		"bubble":
			draw_arc(c, r * 0.5, 0, TAU, 24, Color.WHITE, r * 0.11, true)
			draw_arc(c, r * 0.3, 3.5, 4.5, 8, Color.WHITE, r * 0.13, true)
		"poison":
			draw_rect(Rect2(c + Vector2(-0.18, -0.72) * r, Vector2(0.36, 0.5) * r), Color("e3eef0"))
			draw_rect(Rect2(c + Vector2(-0.24, -0.86) * r, Vector2(0.48, 0.2) * r), Color("8a5a3a"))
			draw_colored_polygon(Art.snipped(c + Vector2(0, 0.16) * r, r * 0.56, 18), Color("e3eef0"))
			draw_colored_polygon(Art.snipped(c + Vector2(0, 0.2) * r, r * 0.46, 18), Color("5fb52f"))
		_: Fam.fit(self, keep(PICS[kind]), c, Vector2(r, r) * 1.3)

func hud() -> void:
	var c := size.x / 2
	if state == "ready": return
	Art.panel(self, Rect2(c - 150, 18, 300, 78), Art.CREAM)
	Art.text(self, commas(score), Vector2(c, 48), 44, Art.INK)
	Art.text(self, ("Best " + commas(maxi(best(), score))) if best() > 0 else "Maze %d" % level, Vector2(c, 80), 21, Color("c4472d"))
	Art.panel(self, Rect2(120, 26, 170, 62), Art.CREAM)
	Art.text(self, "Maze %d" % level, Vector2(205, 57), 32, Art.INK)
	if hard: for i in 3: Fam.fit(self, Art.pic("e_heart"), Vector2(330 + i * 44, 57), Vector2(42, 42), Color.WHITE if i < hearts else Color(0.1, 0.1, 0.2, 0.4))
	# The powers that are working, and the time they have left
	var x := size.x - 60
	for q in on:
		power(q, Vector2(x, 56), 30)
		if q != "bubble": draw_arc(Vector2(x, 56), 36, -PI / 2, -PI / 2 + TAU * clampf(on[q] / POWERS[q][0], 0, 1), 30, Color("c4472d"), 7, true)
		x -= 84

func commas(n: int) -> String: return preload("res://scripts/Bounce.gd").commas(n)
