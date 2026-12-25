extends SceneTree
func _initialize():
	call_deferred("test_history")

func test_history():
	var m = load("res://blocky/scenes/Main.tscn").instantiate()
	root.add_child(m)
	m.start_run(2,1)
	m.g["target"] = 100000000
	m.g.b.fill(null)
	m.g.star_tiles = []
	m.g.build = [10]
	var dot := [{"x":0,"y":0,"c":0,"s":-1,"h":0}]
	m.g.tray = [dot,dot,dot]
	for i in range(1,10):
		m.g.b[i] = GameEngine.tile_fixed(0,-1)
		m.g.b[i*10] = GameEngine.tile_fixed(0,-1)
	m.g.combo = 1
	assert(GameEngine.apply_move(m.g,0,0,0))
	var move: Dictionary = m.g.history[0]
	assert(move.lines == 2 and move.combo == 2)
	assert(is_equal_approx(move.mult,1.5*1.25*1.2))
	assert(move.stickers.size() >= 1)
	assert(GameEngine.apply_move(m.g,1,3,3))
	m._write_save()
	m._load_save()
	assert(m.resume_saved_run())
	m._run_action("score_history",null)
	assert(m.score_index==1)
	m._run_action("score_turn",0)
	assert(m._score_rows(m.g.history[0]).size()>=8)
	var before = m.g.clock
	m._process(0.5)
	assert(m.g.clock==before)
	m._run_action("score_close",null)
	m._process(0.5)
	assert(m.g.clock<before)
	print("Score history passed: two-line clear, streak, pilot, sticker, restart, review, timer.")
	quit()
