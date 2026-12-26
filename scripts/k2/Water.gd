extends "res://scripts/Act.gd"
## A short quiz about one skill, asked in My Garden. A miss shows a picture that helps, and then the child tries again.
var tried: Array = []
var helped := false
func _init() -> void:
	mode = "num"
	focus = "K.OA.1"
func recipe() -> Array: return Focus.quiz(focus, salt)
func gathered() -> Array: return recipe()
func backdrop() -> String: return "meadow"
func words() -> String: return q.text
func ask_lines() -> Array: return q.lines
func setup(i: int) -> void:
	super(i)
	tried = []
	helped = false
func controls() -> void:
	clear_box()
	if stage != "play": return
	answers(q.choices, choose, 210, func(b: Btn, c: Vector2, v: Variant): Quiz.paint(b, c, q.draw, v, 52), 62, tried)
func choose(i: int) -> void:
	if stage != "play" or i in tried: return
	if i != q.right:
		tried.append(i)
		helped = true
		miss(["almost"], "Not yet. Look again.")
		controls()
		return
	clear_box()
	right("yes%d" % (round_i % 3), q.why)
	Sound.add(q.why_lines)
func _draw() -> void:
	Art.scenery(self, size, 260, backdrop(), ground)
	head()
	var c := Vector2(size.x / 2, (190 + ground) / 2 + 10)
	var show: String = q.pic.get("show", "")
	if show != "": Quiz.scene(self, q.pic, c)
	elif helped and q.pic.has("hint"): Quiz.hint(self, q.pic, c)
	else:
		# The watering can waits beside the question
		var tip := 0.0 if Art.calm() else sin(t * 2) * 0.05
		pin(self, "g_can", c + Vector2(0, 20), 210, tip - (0.35 if stage == "pause" else 0.0))
	for x in bits: Art._scrap(self, x.p, x.p.y * 0.02, 8, x.c)
