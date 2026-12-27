extends Control
## What math rescues and reading rescues have in common: the buttons, the waiting, the pointing hand and the houses in town.
const Fam = preload("res://scripts/Fam.gd")
const INK := Color("2a2622")
const GREEN := Color("4e7f4b")
const RED := Color("c4472d")
var game
var job := {}
var t := 0.0
var idle := 0.0
var state := "play"          # play, busy, won
var wait := 0.0
var then := Callable()
var btns := {}

func build() -> void: pass
func finish() -> void: pass

static func house(q: CanvasItem, at: Vector2, k: float, n: String, wall: Color) -> void:
	# A word needs a wider house than a number
	var word := n.length() > 2
	var px := 44 if word else 48
	var half := maxf(52.0, Art.font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2 + 26) if word else 52.0
	q.draw_colored_polygon(PackedVector2Array([at + Vector2(-half - 14, -20) * k, at + Vector2(0, -76) * k, at + Vector2(half + 14, -20) * k]), Color("7a3e5d"))
	q.draw_rect(Rect2(at + Vector2(-half, -22) * k, Vector2(half * 2, 84) * k), wall)
	q.draw_rect(Rect2(at + Vector2(12 - half, -10) * k, Vector2(half * 2 - 24, 58) * k), Color("fbf3e0"))
	Art.text(q, n, at + Vector2(0, 19) * k, int(px * k), INK)

## Every house in the running shows where it is, also from far away.
static func paint_houses(m) -> void:
	for i in m.math_sites.size():
		var q: Dictionary = m.math_sites[i]
		var at: Vector2 = m.on_ui(Vector3(q.at.x, 2.6, q.at.z))
		var side: Vector2 = at.clamp(Vector2(96, 206), Vector2(1030 if m.hud_retract < 0.5 and m.gm.profile.get("minimap", true) else 1184, 474))
		if m.seated():
			# From the seat a house stands where it is, or at the side of the window it is on
			side = at.clamp(Vector2(300, 180), Vector2(980, 440))
			if side.distance_to(at) > 4: side.y = 200 + i * 104
		var far := side.distance_to(at) > 4
		var bob := 0.0 if Art.calm() else sin(m.clock * 4 + i) * 5
		if far:
			var d := (at - side).normalized()
			var tip := side + d * 92
			var n := Vector2(-d.y, d.x) * 26
			m.ui.draw_colored_polygon(PackedVector2Array([tip, side + d * 56 + n, side + d * 56 - n]), RED)
		house(m.ui, side + Vector2(0, bob), 0.95 if far else 1.25, str(q.n), Color(["f6d68a", "8fc0c4", "e4848e"][i]))

func mid() -> float: return size.x / 2

func add(key: String, r: Rect2, icon: String, label: String, c: Color, act: Callable, px := 44) -> Btn:
	var b := Btn.make(r, icon, label, c, act)
	b.size_px = px
	add_child(b)
	btns[key] = b
	return b

## Holds everything still for a moment, then goes on.
func later(secs: float, what: Callable) -> void:
	state = "busy"
	wait = secs
	then = what

func ready_now() -> bool:
	idle = 0
	return state == "play"

func slip() -> void:
	job.slips += 1
	GameManager.haptic(20)
	Sound.play("bump")

func win(lines: Array) -> void:
	state = "won"
	build()
	GameManager.haptic(30)
	Sound.play("win")
	Sound.say(lines)
	wait = 2.8
	then = func():
		finish()
		game.math_solved()

func hand(at: Vector2) -> void:
	if state == "play" and get("q") is Dictionary: get("q")["helped"] = true
	var lift := 0.0 if Art.calm() else absf(sin(t * 4)) * 18
	# The picture points up, so turn it over to point at the button below
	draw_set_transform(at - Vector2(0, 50 + lift), PI)
	Fam.fit(self, Fam.pic("res://siren/art/128070.png"), Vector2.ZERO, Vector2(92, 92))
	draw_set_transform(Vector2.ZERO)

func top_of(key: String) -> Vector2:
	var b: Btn = btns[key]
	return b.position + Vector2(b.size.x / 2, 6)

## The whole sum in big numbers once it is solved.
func sum(s: String, y := 640.0) -> void:
	Art.panel(self, Rect2(mid() - 330, y - 56, 660, 112), GREEN)
	Art.text(self, s, Vector2(mid(), y), 76, Color("fbf3e0"))

func sum_at(s: String, r: Rect2, c: Color) -> void:
	Art.panel(self, r, c)
	var sz := 60
	while sz > 24 and Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > r.size.x - 40: sz -= 1
	Art.text(self, s, r.get_center(), sz, INK if c.get_luminance() > 0.5 else Color("fbf3e0"))
