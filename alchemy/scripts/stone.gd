extends Control
## The Stone: thirty two names around it. Hold for nine nights and one of them is true.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
var g
var s
var t := 0.0
var at := ""
var binding := false      # nine nights are done
var ending := false
var pads := {}
var go_on: Button
func _ready() -> void:
	s = g.sim
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	at = s.pending_binding if binding else s.route
	g.say(["u_bind"] if binding else ["u_stone"])
	if binding: g.sounds.play("win")
	resized.connect(build)
	build()
func back() -> bool:
	if ending:
		ending = false
		build()
		return true
	return false
func middle() -> Vector2: return Vector2((size.x - 430) / 2, size.y * 0.52)
func spot(i: int) -> Vector2:
	# Two rings: sixteen outside, sixteen inside
	var out := i % 2 == 0
	var w := (size.x - 430) / 2 - 48
	var r := Vector2(w, size.y * 0.41) if out else Vector2(w * 0.64, size.y * 0.255)
	return middle() + Vector2.from_angle(TAU * i / 32 - PI / 2) * r
func build() -> void:
	for c in get_children(): c.queue_free()
	pads = {}
	if ending:
		add_child(Key.make(Rect2(size.x / 2 - 220, size.y - 130, 440, 110), "next", "Play on", P.GREEN, func():
			g.sounds.play("ding")
			ending = false
			build()))
		return
	if not binding: add_child(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		g.sounds.play("tap")
		g.go("title")))
	var names: Array = s.Campaign.canonical()
	for i in 32:
		var n: String = names[i]
		var b := Button.new()
		b.flat = true
		b.focus_mode = FOCUS_NONE
		for q in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		b.position = spot(i) - Vector2(37, 37)
		b.size = Vector2(74, 74)
		b.disabled = binding
		b.pressed.connect(func():
			at = n
			g.sounds.play("tap")
			go_button())
		add_child(b)
		pads[n] = spot(i)
	go_button()
func go_button() -> void:
	if go_on: go_on.queue_free()
	var r := Rect2(size.x - 414, size.y - 138, 384, 112)
	if binding: go_on = Key.make(r, "", "Say the name!", P.GREEN, bind)
	elif at == s.route and g.has_run() and s.phase != "defeat": go_on = Key.make(r, "next", "Keep going", P.GREEN, func():
		g.sounds.play("ding")
		g.carry_on())
	else: go_on = Key.make(r, "next", "Play this one" if not at in s.bound_essences else "Play it again", P.GREEN if not g.has_run() or s.phase == "defeat" else P.ORANGE, func():
		g.sounds.play("ding")
		g.start_name(at)
		g.carry_on())
	add_child(go_on)
func bind() -> void:
	if not s.bind_pending(): return
	g.reward(10)
	g.sounds.play("win")
	var n: int = s.bound_essences.size()
	s.phase = "defeat"            # this run is over, and it was a good one
	g.keep()
	var was: Array = s.bound_essences.duplicate()
	g.sim = g.Keep.fresh(g.on("easy", false))
	s = g.sim
	s.choose_route(s.Campaign.next_playable(was), s.Campaign.complete(was))
	g.keep()
	binding = false
	at = s.route
	ending = n == 32
	g.say(["u_end"] if ending else ["u_half"] if n == 16 else ["u_next"])
	build()
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var bg := P.pic("night")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2(0, 0, bg.get_width() * z, bg.get_height() * z), false)
	if ending: return the_end()
	var m := middle()
	var names: Array = s.Campaign.canonical()
	for i in 32:
		var n: String = names[i]
		var c := spot(i)
		var have: bool = n in s.bound_essences
		if have: draw_line(m, c, Color(P.GOLD, 0.75), 6, true)
		if n == at:
			draw_colored_polygon(P.star_points(c, 52 + (0.0 if P.calm else sin(t * 4) * 4), 0.75, 12, 0.0 if P.calm else t * 0.3), P.GOLD)
		draw_colored_polygon(P.snipped(c + Vector2(1, 4), 36, 16), P.SHADE)
		draw_colored_polygon(P.snipped(c, 36, 16), P.CREAM if have else Color("4b4272"))
		P.fit(self, "i_" + n, c, Vector2(56, 56), Color.WHITE if have or n == at else Color(0.72, 0.68, 0.9, 0.75))
	var glow: float = s.bound_essences.size() / 32.0
	draw_colored_polygon(P.star_points(m, 118 + 50 * glow, 0.8, 16, 0.0 if P.calm else t * 0.15), Color(P.GOLD, 0.2 + 0.5 * glow))
	P.fit(self, "g_stone", m, Vector2.ONE * (170 + (0.0 if P.calm else sin(t * 2) * 5)), Color.WHITE.lerp(Color(0.62, 0.6, 0.75), 1 - glow))
	P.title(self, "The Stone", Vector2(size.x - 222, 60), 56, t)
	var r := Rect2(size.x - 424, 112, 404, size.y - 272)
	P.panel(self, r, P.CREAM)
	var x := r.get_center().x
	P.fit(self, "f_rival", Vector2(x + 66, r.position.y + 92), Vector2(160, 160), Color.WHITE.lerp(s.POTIONS[at].color, 0.5))
	P.fit(self, "i_" + at, Vector2(x - 86, r.position.y + 92), Vector2(130, 130))
	P.text(self, at, Vector2(x, r.position.y + 200), 44, P.RED)
	var line: String = "Nine nights are over. Give the stone this name." if binding else "This name is true. You can play it again." if at in s.bound_essences else "Hold the tower for nine nights. The %s rival comes on nights 3, 6 and 9." % at
	var y := r.position.y + 230 + P.para(self, line, Rect2(r.position.x + 28, r.position.y + 230, r.size.x - 56, 110), 24, P.INK, true) + 10
	if not binding and at != s.route and g.has_run() and s.phase != "defeat": P.para(self, "This ends your run on night %d." % s.day, Rect2(r.position.x + 28, y, r.size.x - 56, 56), 22, P.RED, true)
	else: P.text(self, "%d of 32 names" % s.bound_essences.size(), Vector2(x, r.end.y - 34), 28, P.GREY)
func the_end() -> void:
	var c := Vector2(size.x / 2, size.y * 0.42)
	for i in 24:
		var a := TAU * i / 24 + (0.0 if P.calm else t * 0.2)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.06) * size.x, c + Vector2.from_angle(a + 0.06) * size.x]), Color(P.GOLD, 0.25))
	for i in 32: P.fit(self, "i_" + s.Campaign.canonical()[i], c + Vector2.from_angle(TAU * i / 32 - (0.0 if P.calm else t * 0.1)) * Vector2(size.x * 0.4, size.y * 0.26), Vector2(66, 66))
	P.fit(self, "g_stone", c, Vector2(300, 300))
	P.hero(self, g.hero(), c + Vector2(0, 190), 190, t * 7, 0, true)
	P.title(self, "Alchemist!", Vector2(size.x / 2, 64), 80, t)
	P.text(self, "You are not an apprentice anymore.", Vector2(size.x / 2, size.y - 168), 36, P.INK, true)
