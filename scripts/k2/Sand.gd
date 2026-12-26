extends "res://scripts/k2/Trace.gd"
## Sand Letters: a finger draws in the wet sand, stroke by stroke. Then something that starts with the letter washes up.
func recipe() -> Array:
	skin = ["e0bd80", "a9804a", "f0dcae", "8a5a2c", "2a7f7a"]
	return Kit.sand((level - 1) % 6 + 1, salt)
func fact() -> String: return "writing letters"
func words() -> String:
	if stage != "play": return "%s is for %s" % [q.c, q.word]
	return "Write the letter you hear" if q.blind else "Write %s" % q.c
func ask_lines() -> Array: return q.lines + (["lt_" + q.c.to_lower()] if q.blind and show else [])
func signs() -> Array: return [q.c]
func strokes(c: String) -> Array: return Abc.pen(c)
func written() -> void:
	down_now = false
	burst(Vector2(size.x * 0.4, 380), 24, 1.0, ["e0bd80", "f0dcae", "8fc0c4", "fbf3e0"])
	Sound.play("splash")
	right("yes%d" % (round_i % 3), "", 3.0)
	Sound.say(["yes%d" % (round_i % 3), "lt_" + q.c.to_lower(), "wd_" + q.word])
func guides(r: Rect2) -> void:
	for y in [[0.05, false], [0.42 if q.c == q.c.to_lower() else 0.75, true], [1.0 if q.c == q.c.to_lower() else 1.45, false]]:
		var at: float = 176 + y[0] / 1.5 * tall()
		if y[1]: draw_dashed_line(Vector2(r.position.x + 12, at), Vector2(r.end.x - 12, at), Color("a9804a", 0.7), 4, 14)
		else: draw_line(Vector2(r.position.x + 12, at), Vector2(r.end.x - 12, at), Color("8a5a2c", 0.7), 5)
func draw_trace() -> void:
	super()
	var c := Vector2((panel_end() + size.x) / 2, (180 + ground) / 2)
	if stage == "play":
		var tell_: bool = not q.blind or show
		Art.panel(self, Rect2(c.x - 105, c.y - (130 if tell_ else 80), 210, 260 if tell_ else 160), Art.CREAM)
		load("res://scripts/k2/ReadAct.gd").ear(self, c - Vector2(0, 66 if tell_ else 0), 2.0)
		if tell_: draw_string(Art.read, c + Vector2(-60, 96), q.c, HORIZONTAL_ALIGNMENT_CENTER, 120, 110, Art.INK)
	else:
		var up := minf(1, anim * 2)
		pin(self, "e_" + q.word, c + Vector2(0, (1 - up) * 220 - 30 - (0.0 if Art.calm() else absf(sin(t * 5)) * 14)), 220)
		Art.panel(self, Rect2(c.x - 130, c.y + 118, 260, 84), Art.CREAM)
		var w := Art.read.get_string_size(q.word, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
		draw_string(Art.read, c + Vector2(-w / 2, 178), q.word, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Art.INK)
		draw_string(Art.read, c + Vector2(-w / 2, 178), q.word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color("c4472d"))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.position.x > panel_end() + 40 and e.position.y > 170 and e.position.y < ground: Sound.say(ask_lines())
	super(e)
