extends SceneTree
## Color by Number: every picture with every kind of riddle, painted with a real finger, and what is kept for next time.
var done := 0
var bad := 0
var c
var snd
func _initialize() -> void: run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("WRONG: ", what)
		if bad > 30: quit(1)
func frames(n: int) -> void: for i in n: await process_frame
func have(clip: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % clip)
func finger(at: Vector2, down: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id; e.position = at; e.pressed = down
	root.push_input(e, true)
func slide(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0; e.position = at
	root.push_input(e, true)
func on_glass(i: int) -> Vector2:
	var q: Array = c.page.pieces[i - 1]
	return c.easel.get_global_transform_with_canvas() * (Vector2(q[1], q[2]) * c.easel.size.x / 1000.0)
func dab(i: int) -> void:
	finger(on_glass(i), true); finger(on_glass(i), false)
func worth(s: Dictionary):
	if s.dots > 0: return s.dots
	if "+" in s.text: return int(s.text.get_slice("+", 0)) + int(s.text.get_slice("+", 1))
	if "-" in s.text: return int(s.text.get_slice("-", 0)) - int(s.text.get_slice("-", 1))
	return int(s.text) if s.text.is_valid_int() else s.text
func buttons_fit(name: String) -> void:
	var list: Array = c.get_children().filter(func(b): return b is BaseButton and not b.is_queued_for_deletion())
	var Reader = load("res://scripts/Reader.gd")
	for a in list.size():
		var r := Rect2(list[a].position, list[a].size)
		check(Rect2(Vector2.ZERO, c.size).grow(1).encloses(r), "%s: off the screen %s" % [name, r])
		for b in a: check(not r.grow(-2).intersects(Rect2(list[b].position, list[b].size).grow(-2)), "%s: buttons overlap %s" % [name, r])
		if c.state != "list": check(not r.grow(-2).intersects(c.easel.get_rect()), "%s: a button on the picture %s" % [name, r])
		var read: String = list[a].get_meta("read", list[a].label)
		if read != "": check(have("ui_" + Reader.slug(read)), "%s: no voice for %s" % [name, read])

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	var app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	var save = root.get_node("Save"); snd = root.get_node("Sound")
	save.enlist(save.who, 1, "Liam")
	while app.where != "hub": await process_frame
	app.open("color"); await frames(5)
	c = app.screen
	var C = load("res://scripts/Coloring.gd")
	var all: Dictionary = C.all()
	check(all.size() == 27, "27 pictures, %d" % all.size())
	for k in ["hi", "num", "count", "add", "sub", "tens", "abc", "words", "free", "more", "next", "that", "look", "wash", "done"]: check(have("co_" + k), "co_" + k)
	for n in range(1, 100): check(have("n_%d" % n), "number %d" % n)
	for l in C.LETTERS: check(have("lt_" + l.to_lower()), "letter " + l)
	for p in C.PAINT: check(have("ui_" + p), "paint " + p)
	var known := {}
	for g in load("res://scripts/Grown.gd").STANDARDS: for s in g: known[s] = true
	for q in C.KINDS: for s in q[3]: check(known.has(s), "standard " + s)
	# Every picture is in one piece: the map, the lines, and a number that stands inside its own piece
	for n in all:
		var p: Dictionary = all[n]
		var im: Image = C.map_of(n)
		check(im.get_width() == 700 and im.get_height() == 525, n + " map")
		check(ResourceLoader.exists("res://art/color/%s.png" % n) and ResourceLoader.exists("res://art/color/%s_small.png" % n), n + " lines")
		check(have("ui_" + load("res://scripts/Reader.gd").slug(p.title)), n + " can be read")
		var seen := {}
		for y in range(0, 525, 3): for x in range(0, 700, 3): seen[int(round(im.get_pixel(x, y).r * 255))] = true
		for i in p.pieces.size():
			var q: Array = p.pieces[i]
			check(seen.has(i + 1), "%s piece %d is there" % [n, i + 1])
			check(int(round(im.get_pixel(int(q[1] * 0.7), int(q[2] * 0.7)).r * 255)) == i + 1, "%s: number %d stands in its own piece" % [n, i + 1])
			check(q[3] >= 14.5, "%s: piece %d is big enough for a finger, %s" % [n, i + 1, q[3]])
			check(C.PAINT.has(q[0]), n + " paint")
		check(not seen.has(0) and seen.size() == p.pieces.size(), "%s: nothing is left over" % n)
		check(C.paints_of(n).size() >= 3 and C.paints_of(n).size() <= 9, n + " number of paints")
	# Every riddle has one right paint
	for q in C.KINDS:
		c.pick_kind(q[0]); await frames(1)
		for n in C.shelf(q[0]):
			for again in 3:
				c.open_page(n)
				c.done = {}
				if q[0] == "free": continue
				var used := {}
				for p in c.order: check(not used.has(c.key[p]), "%s %s: two paints say %s" % [q[0], n, c.key[p]]); used[c.key[p]] = p
				for i in c.page.pieces.size():
					var w = worth(c.say[i])
					var k = c.key[c.page.pieces[i][0]]
					check(str(w).to_lower() == str(k).to_lower(), "%s %s: %s is not %s" % [q[0], n, w, k])
					if q[0] in ["add", "sub"] and c.say[i].text != str(k):
						check(have("eq_%d_%s%d" % [c.say[i].a, "p" if q[0] == "add" else "m", c.say[i].b]), "sum %s" % c.say[i].text)
						check(c.say[i].a <= 10 and c.say[i].b >= 1 and k <= 10, "within ten " + c.say[i].text)
			c.state = "list"
	print(all.size(), " pictures and all riddles checked, ", done, " checks")
	c.to_list(); await frames(2)
	save.cfg.erase_section("color"); c.pick_kind("num")
	for q in C.KINDS:
		c.pick_kind(q[0]); await frames(2); buttons_fit("list " + q[0])
		c.side = 9; c.build(); await frames(2); buttons_fit("last list " + q[0]); c.side = 0
	# With a finger: a picture of every kind from the first dab to the last
	var stars: int = save.wallet()
	var turn := 0
	for q in C.KINDS:
		c.pick_kind(q[0]); await frames(2)
		var n: String = C.shelf(q[0])[turn * 3 % C.shelf(q[0]).size()]
		if q[0] == "sub": n = "m_duck"
		turn += 1
		c.open_page(n); await frames(3); buttons_fit("%s %s" % [q[0], n])
		check(c.done.is_empty(), "starts blank")
		if q[0] != "free":
			# The wrong paint does not stick, and the right one is pointed out
			var wrong := 0
			for i in c.page.pieces.size(): if c.page.pieces[i][0] != c.pick and c.page.pieces[i][3] > 40: wrong = i + 1
			if wrong > 0:
				dab(wrong); await frames(1)
				check(not c.done.has(wrong) and c.slips == 1 and c.nudge == c.page.pieces[wrong - 1][0], "%s: the wrong paint is only a hint" % q[0])
			c.hint(); await frames(2)
			check(c.show_t > 0, "a hint")
			for p in c.order:
				var b = c.buttons[p]
				var at: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2)
				finger(at, true); await frames(1); finger(at, false)
				c.take(p); await frames(1)
				check(c.pick == p, "picks " + p)
				for i in c.page.pieces.size():
					if c.page.pieces[i][0] == p and not c.done.has(i + 1): dab(i + 1)
				await frames(2)
				if c.state == "paint": check(c.left(p) == 0, "%s %s: all of %s" % [q[0], n, p])
				# Halfway: away and back again, and it is still there
				if c.done.size() > c.page.pieces.size() / 2 and c.state == "paint" and not has_meta(q[0]):
					set_meta(q[0], true)
					var had: Dictionary = c.done.duplicate(); var keys: Dictionary = c.key.duplicate(); var said: Array = c.say.duplicate(true)
					app.open("menu"); await frames(5); app.open("color"); await frames(4); c = app.screen
					check(c.kind == q[0], "remembers the kind")
					c.open_page(n); await frames(2)
					check(c.done == had and c.key == keys and c.say == said, "%s: a half painted picture waits" % q[0])
		else:
			for i in c.page.pieces.size(): c.take(["red", "blue", "white"][i % 3]); dab(i + 1)
			await frames(2)
		await frames(4)
		check(c.state == "done", "%s %s is finished %d of %d" % [q[0], n, c.done.size(), c.page.pieces.size()])
		check(C.finished(n, q[0]) and c.won == 3, "it counts")
		buttons_fit("done " + n)
		await frames(90)
		check(c.look.get_shader_parameter("alive") > 0.0 or root.get_node("Art").calm(), "the picture moves")
		c.again(); await frames(3)
		check(c.state == "paint" and c.done.is_empty(), "again from the start")
		c.to_list(); await frames(3)
	check(save.wallet() == stars + 8 * 3, "stars %d" % (save.wallet() - stars))
	# Sliding over squares paints the ones that fit, and only those
	c.pick_kind("num"); c.open_page("m_heart"); await frames(3)
	c.take("yellow")
	finger(on_glass(1), true)
	for i in range(1, 34): slide(on_glass(i))
	finger(on_glass(33), false); await frames(2)
	for i in range(1, 34): check(c.done.has(i) == (c.page.pieces[i - 1][0] == "yellow"), "sliding, square %d" % i)
	check(c.slips == 0, "sliding is never wrong")
	# Starting over asks first
	c.wash_out(); await frames(2)
	check(not c.done.is_empty(), "one tap does not wash it off")
	c.wash_out(); await frames(2)
	check(c.done.is_empty(), "two taps do")
	# Two fingers, the back button, and leaving
	finger(on_glass(1), true, 0); finger(on_glass(2), true, 1); finger(on_glass(1), false, 0); finger(on_glass(2), false, 1)
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await frames(4)
	check(app.where == "color" and c.state == "list", "back to the pictures")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await frames(6)
	check(app.where == "hub", "and then home")
	check(snd.missing.is_empty(), "missing voices %s" % [snd.missing])
	print(done, " checks, ", bad, " wrong"); quit(1 if bad else 0)
