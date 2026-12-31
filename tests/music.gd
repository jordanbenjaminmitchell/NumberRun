extends "res://tests/books.gd"
## The Music Room: every sound, every song played with a real finger, chords, sliding, the copy game, the beat and recordings.
## Run with: godot --headless --fixed-fps 60 --script tests/music.gd
var B: GDScript
var T: GDScript
var mu

func on_board(p: Vector2) -> Vector2: return mu.board.get_global_transform_with_canvas() * p
func key(k: int) -> Vector2:
	var r: Rect2 = mu.key_box(k)
	return on_board(Vector2(r.get_center().x, r.size.y * (0.4 if not k in mu.WHITE else 0.85) + r.position.y))
func strike(k: int, i := 0) -> void: await tap(key(k), i)
func read_btn(what: String) -> Node:
	for b in buttons(mu): if b.get_meta("read", "") == what or b.label == what: return b
	check(false, "a button for " + what)
	return null
func go(what: String) -> void:
	var b := read_btn(what)
	if b: await tap(middle(b))
	await frames(3)

func whole(name: String) -> void:
	var list := buttons(mu)
	for a in list.size():
		var r := Rect2(list[a].global_position, list[a].size)
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1).encloses(r), "%s: a button is off the screen, %s" % [name, r])
		for b in a: check(not r.grow(-2).intersects(Rect2(list[b].global_position, list[b].size).grow(-2)), "%s: two buttons overlap, %s %s" % [name, r, list[b].get_rect()])
		if mu.board.visible: check(not r.grow(-3).intersects(Rect2(mu.board.global_position, mu.board.size)), "%s: a button lies on the instrument, %s" % [name, r])
		var read: String = list[a].get_meta("read", list[a].label)
		if read != "": check(have("ui_" + load("res://scripts/Reader.gd").slug(read)), "%s: no voice for %s" % [name, read])

func sounds() -> void:
	for n in B.TUNED:
		check(B.LOUD.has(n) and B.TAIL.has(n), n + " has a loudness and an end")
		for s in B.TUNED[n]: check(ResourceLoader.exists("res://tunes/%s_%d.wav" % [n, s]), "%s %d" % [n, s])
		if n != "guitar": for k in range(60, 80): check(absi(B.nearest(n, k + B.HIGHER.get(n, 0)) - k - B.HIGHER.get(n, 0)) <= (6 if n == "robot" else 5), "%s is not stretched too far at %d" % [n, k])
	for d in B.DRUMS: check(ResourceLoader.exists("res://tunes/d_%s.wav" % d), d)
	var M: GDScript = load("res://scripts/Music.gd")
	for q in M.SOUNDS: check(B.TUNED.has(q[0]), q[0])
	for c in M.CHORDS: for k in c[1]: check(absi(B.nearest("guitar", k) - k) <= 3, "chord %s %d" % [c[0], k])
	for i in M.IDEAS: check(i.size() == M.ROWS.size() and i.all(func(r): return r.length() == 8), "an idea for a beat")
	check(T.LIST.size() >= 19, "%d songs" % T.LIST.size())
	var ids := {}
	for s in T.LIST:
		check(not ids.has(s.id), s.id + " is there once")
		ids[s.id] = true
		check(ResourceLoader.exists("res://art/%s.png" % s.pic) and have("ui_" + load("res://scripts/Reader.gd").slug(s.name)), s.name + " has a picture and a voice")
		for l in s.lines.size(): check(T.notes(s, l).size() <= 13, "%s line %d fits on the paper" % [s.id, l])
		for q in T.all_notes(s): check(q.m >= 60 and q.m <= 76 and q.beats >= 0.25 and q.beats <= 4, "%s: note %d for %s" % [s.id, q.m, q.beats])
	var abc: Dictionary = T.find("abc")
	check("".join(range(4).map(func(l): return "".join(T.notes(abc, l).map(func(q): return q.word)))) == "ABCDEFGHIJKLMNOPQRSTUVWXY&Z", "the whole alphabet")

func free_play() -> void:
	whole("keyboard")
	# Every key, black and white, once
	for k in mu.WHITE.slice(0, mu.many()) + mu.blacks():
		var n: int = mu.band.played
		down(key(k))
		await process_frame
		check(mu.held(k) and mu.band.played == n + 1, "key %d sounds" % k)
		up(key(k))
		await process_frame
		check(not mu.held(k), "key %d is let go" % k)
	# Three fingers at once, and each is let go by itself
	var n: int = mu.band.played
	for i in 3: down(key([60, 64, 67][i]), i)
	await process_frame
	check(mu.fingers.size() == 3 and mu.band.played == n + 3 and mu.held(60) and mu.held(64) and mu.held(67), "a chord")
	up(key(64), 1)
	await process_frame
	check(mu.held(60) and not mu.held(64) and mu.held(67), "one finger up")
	for i in [0, 2]: up(key(60), i)
	await process_frame
	check(mu.fingers.is_empty(), "all up")
	# Sliding plays each key on the way
	n = mu.band.played
	down(key(60))
	await process_frame
	for k in [62, 64, 65, 67, 69]:
		move(key(k))
		await process_frame
	up(key(69))
	await frames(2)
	check(mu.band.played == n + 6, "sliding plays six, %d" % (mu.band.played - n))
	# More notes than there are voices, and then it is quiet again
	for r in 4: for k in mu.WHITE.slice(0, 10): await strike(k)
	check(mu.band.busy() <= B.VOICES, "never too many")
	# Every sound of the keyboard
	for q in mu.SOUNDS:
		await go(q[1])
		check(mu.sound == q[0], "the keyboard is a " + q[1])
		await strike(64)
	check(save.cfg.get_value("music", "sound", "") == "dogs", "the sound is remembered")
	await go("Piano")
	await go("Xylophone")
	whole("xylophone")
	for k in [60, 61, 72, 76]: await strike(k)
	# The guitar: a tap on a chord, and a finger over the strings
	await go("Guitar")
	whole("guitar")
	for i in mu.CHORDS.size():
		await tap(on_board(mu.chord_box(i).get_center()))
		n = mu.band.played
		await frames(20)
		check(mu.chord == i and mu.band.played - n >= mu.CHORDS[i][1].size() - 2, "chord %s" % mu.CHORDS[i][0])
	n = mu.band.played
	var x: float = mu.neck().get_center().x
	down(on_board(Vector2(x, mu.string_y(0) - mu.string_gap() * 0.45)))
	await process_frame
	for s in mu.strings().size():
		move(on_board(Vector2(x, mu.string_y(s) + mu.string_gap() * 0.45)))
		await process_frame
	up(on_board(Vector2(x, 0)))
	check(mu.band.played - n == mu.strings().size(), "each string once, %d" % (mu.band.played - n))
	# The drums, two hands
	await go("Drums")
	whole("drums")
	for i in mu.PADS.size():
		n = mu.band.played
		var s: Array = mu.pad_spot(mu.PADS[i])
		check(Rect2(Vector2.ZERO, mu.board.size).grow(12).encloses(Rect2(s[0] - Vector2(s[1], s[1]), Vector2(s[1], s[1]) * 2)), "%s is on the board" % mu.PADS[i][0])
		for k in i: check(s[0].distance_to(mu.pad_spot(mu.PADS[k])[0]) > (s[1] + mu.pad_spot(mu.PADS[k])[1]) * 0.9, "%s and %s do not overlap" % [mu.PADS[i][0], mu.PADS[k][0]])
		await tap(on_board(s[0]))
		check(mu.band.played == n + 1 and mu.lit.has(mu.PADS[i][0]), mu.PADS[i][0] + " sounds")
	down(on_board(mu.pad_spot(mu.PADS[0])[0]), 0)
	down(on_board(mu.pad_spot(mu.PADS[6])[0]), 1)
	await process_frame
	check(mu.lit.has("crash") and mu.lit.has("kick"), "both hands")
	for i in 2: up(Vector2.ZERO, i)

func beat_test() -> void:
	await go("Beat")
	whole("beat")
	await go("Clear")
	for c in [0, 4]: await tap(on_board(mu.cell(0, c).get_center()))
	await tap(on_board(mu.cell(1, 2).get_center()))
	check(mu.beat[0] == [true, false, false, false, true, false, false, false] and mu.beat[1][2], "three squares")
	await frames(30)
	await go("Play")
	var n: int = mu.band.played
	await frames(int(60 * 8 * 30.0 / mu.SPEEDS[mu.speed]) * 2)
	check(absi(mu.band.played - n - 6) <= 1, "three sounds each time around, %d in two" % (mu.band.played - n))
	# It goes on while the keyboard is played
	await go("Keyboard")
	check(mu.beating, "the beat goes on")
	n = mu.band.played
	await frames(200)
	check(mu.band.played > n + 2, "behind the keyboard too")
	await go("Beat")
	await go("Faster")
	check(mu.speed == 2, "faster")
	await go("New beat")
	await go("Stop")
	check(not mu.beating, "and it stops")
	check(save.cfg.get_value("music", "beat").size() == mu.ROWS.size(), "the beat is kept")
	await go("Keyboard")

func a_song(id: String, wrong: int) -> void:
	await go(T.find(id).name)
	check(mu.state == "song" and mu.phase == "follow", id + " opens")
	whole(id)
	var list: Array = T.all_notes(T.find(id))
	for i in list.size():
		check(mu.wanted() == list[i].m, "%s: the star is on note %d" % [id, i])
		if i < wrong:
			await strike(60 if list[i].m != 60 else 62)
			check(mu.at == i, "a wrong key changes nothing")
		await strike(list[i].m)
	check(mu.phase == "done" and mu.won == (3 if wrong <= 3 else 2 if wrong <= 10 else 1), "%s is played, %d stars" % [id, mu.won])
	await frames(50)
	whole(id + " is done")
	check(T.stars(id) == mu.won, "the stars are kept")

func songs() -> void:
	await go("Songs")
	check(mu.state == "list", "the list")
	whole("songs")
	var stars: int = save.earned()
	for i in T.LIST.size():
		await a_song(T.LIST[i].id, [0, 4, 11][i % 3] if T.LIST[i].id != "buns" else 0)
		await go("More songs")
	check(save.earned() > stars, "songs bring stars")
	# Listen in the middle, and go on from there
	await go("Jingle Bells")
	for k in [64, 64, 64]: await strike(k)
	await go("Listen")
	check(mu.phase == "listen" and mu.auto.size() > 0, "it plays")
	await frames(90)
	await strike(72)
	await go("Stop")
	check(mu.phase == "follow" and mu.at == 3, "back to where the child was, %d" % mu.at)
	mu.step_back()
	await frames(4)
	# With the band, all the way
	await go("Hot Cross Buns")
	for q in T.all_notes(T.find("buns")): await strike(q.m)
	await frames(50)
	await go("With the band")
	check(mu.phase == "encore", "the band plays")
	whole("band")
	await hold(func(): return mu.phase == "done", "to the end")
	await frames(3)
	# Without the star: it only comes after two wrong keys
	await go("By myself")
	check(mu.reading and mu.wanted() == -1, "no star")
	for i in 2: await strike(76)
	check(mu.wanted() == 64, "but help when it is needed")
	await strike(64)
	check(mu.wanted() == -1 and mu.at == 1, "and then alone again")
	mu.step_back()
	await frames(4)
	mu.step_back()
	await frames(4)
	check(mu.state == "play", "back at the instruments")

func copy() -> void:
	await go("Copy Me")
	whole("copy")
	await hold(func(): return mu.phase == "repeat", "my turn")
	check(mu.seq.size() == 2, "two notes to begin with")
	var one: int = mu.seq[0]
	await strike(60 if one != 60 else 64)
	check(mu.phase == "wait" and mu.tries == 1, "a wrong one plays it again")
	var guard := 0
	while mu.phase != "won" and guard < 20:
		guard += 1
		await hold(func(): return mu.phase in ["repeat", "won"], "round %d" % guard)
		if mu.phase == "won": break
		var list: Array = mu.seq.duplicate()
		for k in list:
			check(k in mu.pool(), "only keys that are in play")
			await strike(k)
	check(mu.phase == "won" and mu.seq.size() == mu.GOAL and save.cfg.get_value("music", "copy") == mu.GOAL, "eight notes")
	await frames(4)
	whole("copy is won")
	await go("Play again")
	check(mu.seq.size() == 2, "from the start")
	mu.step_back()
	await frames(4)

func recording() -> void:
	save.cfg.set_value("music", "mine", [])
	await go("Record")
	check(mu.rec.size() > 0, "recording")
	await frames(60)
	for k in [60, 64, 67]:
		await strike(k)
		await frames(10)
	await go("Drums")
	await tap(on_board(mu.pad_spot(mu.PADS[5])[0]))
	await go("Stop")
	var mine: Array = T.mine()
	check(mine.size() == 1 and mine[0].size() == 4 and mine[0][0] == [0, "piano", 60] and mine[0][3][2] == "snare" and mine[0][3][0] > 400, "it is written down, %s" % [mine])
	await go("Record")
	await go("Stop")
	check(T.mine().size() == 1, "silence is not a song")
	await go("Songs")
	whole("with a song of my own")
	var n: int = mu.band.played
	await go("My song 1")
	await hold(func(): return mu.auto.is_empty(), "my song")
	check(mu.band.played == n + 4, "it plays the same four")
	for i in 7: T.add_mine([[0, "cats", 60 + i]])
	check(T.mine().size() == T.KEEP, "six at most")
	mu.build()
	await frames(3)
	whole("six songs")
	await go("Erase")
	whole("sure?")
	await go("Keep it")
	check(T.mine().size() == T.KEEP, "kept")
	await go("Erase")
	await go("Erase")
	check(T.mine().size() == T.KEEP - 1 and T.mine()[0][0][2] == 65, "and thrown away")
	mu.step_back()
	await frames(4)
	await go("Keyboard")

func run() -> void:
	load("res://scripts/Season.gd").fake = {year = 2026, month = 6, day = 10}
	save = root.get_node("Save")
	snd = root.get_node("Sound")
	root.size = flat
	B = load("res://scripts/Band.gd")
	T = load("res://scripts/Tunes.gd")
	root.get_node("Save").set_meta("bare", true)  # players of its own
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await until("welcome")
	save.enlist(save.who, 5, "Liam")
	save.set_call("liam")
	app.open("menu")
	await until("hub")
	sounds()
	var sizes := [Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]
	for i in sizes.size():
		flat = sizes[i]
		root.size = flat
		await frames(4)
		app.open("make")
		await frames(4)
		await press(app.screen, "Music")
		await until("music")
		mu = app.screen
		await frames(4)
		check(snd.away and not snd.music.playing, "the music of the menu is quiet")
		await free_play()
		await beat_test()
		if i == 0: await songs()
		else:
			await go("Songs")
			whole("songs")
			await a_song("birthday", 2)
			mu.step_back()
			mu.step_back()
			await frames(4)
		await copy()
		await recording()
		# The phone goes to sleep in the middle of it
		await go("Beat")
		if not mu.beating: await go("Play")
		down(on_board(Vector2(mu.board.size.x / 2, mu.board.size.y / 2)))
		mu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		check(not mu.beating and mu.fingers.is_empty() and mu.band.busy() == 0, "all quiet in the background")
		await frames(3)
		up(Vector2.ZERO)
		await go("Songs")
		app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await frames(4)
		check(app.where == "music" and mu.state == "play", "one step back")
		app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await until("hub")
		check(not snd.away, "and the music of the menu is back")
		print("%s done, %d checks" % [flat, done])
	# From the stage in town, for a neighbor
	var H: GDScript = load("res://scripts/Help.gd")
	var Town: GDScript = load("res://scripts/Town.gd")
	Town.set_("lots", ["house1", "band", "fire"])
	Town.set_("wishes", ["eggs", "drum", "tune"])
	check(H.waiting()[2] == "tune" and have("hw_tune") and H.begin(2) == ["music"], "somebody wants to hear a song")
	app.from_town("music")
	await until("music")
	mu = app.screen
	mu.open_song("buns")
	await frames(4)
	for q in T.all_notes(T.find("buns")): await strike(q.m)
	check(H.now.done, "that is what they asked for")
	mu.main.open("menu")
	await until("town")
	check(H.helps() == 1, "thank you")
	check(snd.missing.is_empty(), "silent lines %s" % [snd.missing])
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
