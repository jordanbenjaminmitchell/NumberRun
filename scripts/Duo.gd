extends Control
## Two players, one screen. Race to the gates, or work together on one team number.
## Fingers are tracked one by one here, because ordinary buttons only follow the first finger.
const RANGES := [["To 10", "num", 3, 6], ["To 20", "num", 8, 11], ["Plus and minus", "num", 14, 17], ["To 100", "big", 8, 11]]
var main
var picks := [0, 1]
var stage := "setup"     # setup, play, done
var team := false
var goal := 0
var runs: Array = []
var first := -1
var waiting := 0.0
var rounds := 0
var rng := RandomNumberGenerator.new()
var top := Control.new()
var turn_to_move := 0

func _ready() -> void:
	rng.randomize()
	picks = Save.cfg.get_value("settings", "duo", [0, 1])
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.z_index = 5
	top.draw.connect(draw_top)
	add_child(top)
	resized.connect(func(): if stage == "setup": setup() else: fit())
	setup()
	Sound.say(["duo"])

func wipe() -> void:
	for c in get_children(): if c != top: c.queue_free()
	for c in top.get_children(): c.queue_free()
	runs.clear()

func setup() -> void:
	wipe()
	stage = "setup"
	Sound.tune("meadow")
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var w := minf(480, size.x / 2 - 70)
	for p in 2:
		for i in 4:
			var x: float = size.x / 2 + (24.0 if p else -24.0 - w)
			var b := Btn.make(Rect2(x, 156 + i * 96, w, 84), "", RANGES[i][0], Color("d9692a") if p else Color("2f5d8a"), func():
				picks[p] = i
				Save.cfg.set_value("settings", "duo", picks)
				Save.write()
				setup.call_deferred())
			b.picked = picks[p] == i
			b.size_px = 40
			add_child(b)
	var y := size.y - 152
	add_child(Btn.make(Rect2(size.x / 2 - 24 - w, y, w, 116), "fast", "Race", Color("b0476a"), start.bind(false)))
	add_child(Btn.make(Rect2(size.x / 2 + 24, y, w, 116), "people", "Team up", Color("4e7f4b"), start.bind(true)))
	for c in get_children(): if c is Btn and c.position.y > y - 1: c.size_px = 52
	queue_redraw()
	top.queue_redraw()

func start(together: bool) -> void:
	team = together
	begin.call_deferred()

func begin() -> void:
	wipe()
	stage = "play"
	first = -1
	rounds += 1
	waiting = 2.2
	goal = 0
	var worlds := ["meadow", "ocean", "candy", "space", "town", "snow"]
	var w: String = worlds[rng.randi() % 6]
	Sound.tune(w)
	for p in 2:
		var r: Array = RANGES[picks[p]]
		var g = load("res://scripts/Run.gd").new()
		g.duel = p + 1
		g.main = self
		g.team = team
		g.mode = r[1]
		g.level = rng.randi_range(r[2], r[3])
		if picks[0] == picks[1] and p == 1: g.level = runs[0].level
		g.salt = rng.randi() % 100000
		g.place = w
		g.frozen = true
		add_child(g)
		move_child(g, p)
		runs.append(g)
		goal += g.lv.target
	for g in runs: g.team_goal = goal
	fit()
	Sound.say(["team"] if team else ["race"])

func fit() -> void:
	for p in runs.size():
		var half := size.x / 2 - 4
		var wide := maxf(half, 860)
		var k := half / wide
		runs[p].set_anchors_preset(Control.PRESET_TOP_LEFT)
		runs[p].position = Vector2(p * (size.x / 2 + 4), 0)
		runs[p].scale = Vector2(k, k)
		runs[p].size = Vector2(wide, size.y / k)
		runs[p].clip_contents = true
		runs[p].rebuild()

## A runner calls this when it reaches its gate.
func arrived(g) -> void:
	if not team:
		if first < 0:
			first = g.duel
			Sound.say(["p%d" % first])
		g.win_now()
		if runs[0].state == "win" and runs[1].state == "win": finish()
		return
	if runs[0].state != "hold" or runs[1].state != "hold": return
	if runs[0].value + runs[1].value == goal:
		for r in runs: r.win_now()
		Sound.say(["both"])
		finish()
		return
	# One player gets another stretch of track while the other waits
	var a: int = turn_to_move
	for k in 2:
		var need: int = goal - runs[1 - a].value
		if need >= runs[a].lv.lo and need <= runs[a].lv.hi: break
		a = 1 - a
	var want: int = clampi(goal - runs[1 - a].value, runs[a].lv.lo, runs[a].lv.hi)
	if want == runs[a].value: a = 1 - a
	runs[a].retry(clampi(goal - runs[1 - a].value, runs[a].lv.lo, runs[a].lv.hi))
	turn_to_move = 1 - a
	Sound.say(["hold"])

func finish() -> void:
	stage = "done"
	Save.earn(3)
	Sound.play("win")
	await get_tree().create_timer(2.6).timeout
	if stage != "done" or not is_inside_tree(): return
	var c := size / 2
	for q in [[-330, "home", Color("2a7f7a"), func(): main.open("menu")], [-105, "grid", Color("e07a2f"), setup.call_deferred], [120, "again", Color("4e7f4b"), begin.call_deferred]]:
		top.add_child(Btn.make(Rect2(c.x + q[0], c.y - 20, 210, 130), q[1], "", q[2], q[3]))
	top.queue_redraw()

func _process(d: float) -> void:
	if stage == "play" and waiting > 0:
		waiting -= d
		if waiting <= 0: for g in runs: g.frozen = false
	top.queue_redraw()

func _input(e: InputEvent) -> void:
	if stage != "play": return
	var at := Vector2.INF
	if e is InputEventScreenTouch and e.pressed: at = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: at = e.position
	elif e is InputEventKey and e.pressed and not e.is_echo() and waiting <= 0:
		match e.keycode:
			KEY_S: runs[0].tap()
			KEY_A: runs[0].take()
			KEY_L: runs[1].tap()
			KEY_K: runs[1].take()
			KEY_1, KEY_2, KEY_3: runs[0].pick(e.keycode - KEY_1)
			KEY_8, KEY_9, KEY_0: runs[1].pick(2 if e.keycode == KEY_0 else e.keycode - KEY_8)
	if at != Vector2.INF and waiting <= 0:
		touch(at)
		get_viewport().set_input_as_handled()

func touch(at: Vector2) -> void:
	for g in runs:
		var p: Vector2 = (at - g.position) / g.scale
		if Rect2(Vector2.ZERO, g.size).has_point(p): g.finger(p)

func _draw() -> void:
	if stage != "setup": return
	Art.scenery(self, size, 500, "meadow", size.y - 60)
	Art.text(self, "2 Players", Vector2(size.x / 2, 76), 76, Color.WHITE, 24)

func draw_top() -> void:
	if stage == "setup": return
	top.draw_rect(Rect2(size.x / 2 - 6, 0, 12, size.y), Art.CREAM)
	if waiting > 0:
		Art.text(top, "Ready..." if waiting > 0.7 else "Go!", size / 2, 150, Color("e9b23b"), 40)
	if team and runs.size() == 2:
		var r := Rect2(size.x / 2 - 112, size.y - 96, 224, 82)
		Art.panel(top, r, Color("fbf3e0") if runs[0].value + runs[1].value != goal else Color("cfe0b4"), 30, 7)
		Art.text(top, "%d + %d = %d" % [runs[0].value, runs[1].value, runs[0].value + runs[1].value], r.get_center(), 36, Art.INK)
	if stage == "done":
		var s := "Great teamwork!" if team else ("Blue wins!" if first == 1 else "Orange wins!")
		Art.text(top, s, Vector2(size.x / 2, size.y / 2 - 100), 92, Color("e9b23b") if team else (Color("fbf3e0") if first == 1 else Color("fbf3e0")), 34)
