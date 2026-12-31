extends "res://tests/books.gd"
## The one link out of the app: hidden when it is off, behind a PIN when it is on, and opened once.
## Run with: godot --headless --fixed-fps 60 --script tests/about.gd
var opened: Array = []
var works := OK
func label(s: String) -> Array: return buttons(app.screen).filter(func(q): return q.label == s)
func hit(s: String) -> void:
	var l := label(s)
	if check(l.size() == 1, "a button that says " + s): await tap(middle(l[0]))
	await frames(3)
func type(s: String) -> void: for c in s: await hit(c)
func page():
	for c in app.screen.screen.get_children(): if c.get_script() == load("res://scripts/About.gd") and not c.is_queued_for_deletion(): return c
	return null
func about() -> void:
	app.screen.open("grown", {tab = "about"})
	await frames(4)

func run() -> void:
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	var A: GDScript = load("res://scripts/About.gd")
	A.opener = func(u: String) -> int:
		opened.append(u)
		return works
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 1, "Liam")
	app.play("numbers", "settings")
	await until("numbers")
	check(A.on == false, "off until tips work")
	for size_ in [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		root.size = size_
		await frames(3)
		A.on = false
		A.misses = 0
		save.people.set_value("grown", "pin", "")
		opened.clear()
		await about()
		check(page() != null and label("Grown-ups: unlock").is_empty() and label("Support on Ko-fi").is_empty(), "nothing to tap while it is off")
		inside_all("off")
		A.on = true
		await about()
		check(label("Support on Ko-fi").is_empty(), "locked")
		# The first time: a sum, then a PIN of their own
		await hit("Grown-ups: unlock")
		check(page().state == "sum", "a sum first")
		inside_all("the sum")
		await type("111")
		check(page().state == "sum" and page().misses == 1, "a wrong sum does not open it")
		await type(str(page().x * page().y))
		check(page().state == "new", "now a PIN")
		await type("4821")
		check(page().state == "open" and save.people.get_value("grown", "pin") != "4821", "it is open, and the PIN is not written down")
		inside_all("open")
		await hit("Support on Ko-fi")
		check(opened.is_empty() and page().state == "ask", "it asks first")
		inside_all("the question")
		await hit("Cancel")
		check(opened.is_empty() and page().state == "open", "cancel goes back")
		await hit("Support on Ko-fi")
		app.screen.back()
		await frames(3)
		check(page() != null and page().state == "open", "the back swipe closes the question")
		await hit("Support on Ko-fi")
		var b: Vector2 = middle(label("Open browser")[0])
		for i in 3: await tap(b)
		await frames(3)
		check(opened == ["https://ko-fi.com/jordanbmitchell"], "the right page, once, %s" % [opened])
		check(page().state == "locked" and label("Support on Ko-fi").is_empty(), "and locked again")
		# With the PIN
		page().quiet_until = 0
		await hit("Grown-ups: unlock")
		await type("4821")
		check(page().state == "open", "the PIN opens it")
		await hit("Support on Ko-fi")
		page().notification(NOTIFICATION_APPLICATION_PAUSED)
		await frames(3)
		check(page().state == "locked", "leaving the app locks it")
		await hit("Grown-ups: unlock")
		await type("4821")
		works = ERR_CANT_OPEN
		await hit("Support on Ko-fi")
		await hit("Open browser")
		check(page().state == "failed", "no browser is no problem")
		inside_all("no browser")
		await hit("OK")
		works = OK
		await about()
		check(page().state == "locked", "leaving the page locks it")
		# Guessing
		await hit("Grown-ups: unlock")
		for k in 3: await type("0000")
		check(page().state == "locked", "three wrong PINs lock it")
		await hit("Grown-ups: unlock")
		check(page().state == "locked" and page().note != "", "for a minute")
		A.rest_until = 0
		await hit("Grown-ups: unlock")
		await hit("Forgot the PIN")
		check(page().state == "sum", "a forgotten PIN needs the sum again")
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))

func inside_all(name: String) -> void:
	var s: Control = app.screen
	var list := buttons(s)
	for q in list: check(Rect2(Vector2.ZERO, s.size).grow(1).encloses(Rect2(q.global_position - s.global_position, q.size)), "%s: %s is on the screen" % [name, q.label])
	for i in list.size(): for j in i: check(not list[i].get_global_rect().grow(-3).intersects(list[j].get_global_rect().grow(-3)), "%s: %s and %s are apart" % [name, list[i].label, list[j].label])
