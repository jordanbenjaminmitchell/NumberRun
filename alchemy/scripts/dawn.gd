extends Control
## The morning after: what went well, what hurt the tower, and one thing to try.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
var g
var s
var t := 0.0
var won := false
var worst := ""
func _ready() -> void:
	s = g.sim
	won = s.phase == "victory"
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var most := 0.0
	for k in s.stats.tower_damage:
		if s.stats.tower_damage[k] > most:
			most = s.stats.tower_damage[k]
			worst = k
	if most < 4 and won: worst = ""
	g.sounds.tune("night")
	var lines: Array = ["u_win%d" % (s.day % 3)] if won else ["u_lose"]
	if worst != "": lines.append("f_" + worst)
	if won and not s.stats.has("paid"):
		# Once for every night, also when the page is opened again
		s.stats.paid = true
		g.reward(2)
		g.keep()
	g.say(lines)
	resized.connect(build)
	build()
func back() -> bool: return false
func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		g.sounds.play("tap")
		g.go("title")))
	var b := Key.make(Rect2(size.x / 2 - 250, size.y - 132, 500, 112), "next", "Next night" if won else "Try again", P.GREEN, func():
		g.sounds.play("ding")
		if won: s.next_night()
		else: g.new_run()
		g.keep()
		g.go("night"))
	b.picked = true
	b.size_px = 46
	add_child(b)
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var bg := P.pic("night")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2(0, 0, bg.get_width() * z, bg.get_height() * z), false, Color(1.5, 1.15, 0.95) if won else Color(0.75, 0.75, 0.9))
	if won:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.72, 0.42, 0.5))
		P.fit(self, "i_Sun", Vector2(size.x / 2, 250 - minf(1, t) * 40), Vector2(420, 420), Color(1, 1, 1, 0.55))
	P.title(self, "Good morning!" if won else "The tower is worn out", Vector2(size.x / 2 + 20, 66), 66, t)
	var r := Rect2(size.x / 2 - 540, 134, 1080, size.y - 296)
	P.panel(self, r, P.CREAM)
	var y := r.position.y
	# Three numbers in a row
	var row := [["g_heart", str(ceili(s.hp)), "hearts left"], ["f_minion", str(int(s.stats.kills)), "sent home"], ["g_steam", str(int(s.stats.reactions)), "made steam"]]
	if s.stats.get("cast_stops", {}).size():
		var n := 0
		for k in s.stats.cast_stops: n += s.stats.cast_stops[k]
		row[2] = ["f_scribe", str(n), "spells stopped"]
	if s.stats.has("contract_gold"): row.append(["g_coin", "+%d" % s.stats.contract_gold, "deal done"])
	var w := r.size.x / row.size()
	for i in row.size():
		var c := Vector2(r.position.x + w * (i + 0.5), y + 82)
		P.fit(self, row[i][0], c - Vector2(66, 0), Vector2(108, 108))
		P.text(self, row[i][1], c + Vector2(42, -14), 60, P.RED)
		P.text(self, row[i][2], c + Vector2(42, 34), 23, P.GREY)
	draw_rect(Rect2(r.position.x + 40, y + 154, r.size.x - 80, 3), Color(P.INK, 0.15))
	if worst != "":
		P.fit(self, "f_" + worst, Vector2(r.position.x + 122, y + 162 + (r.size.y - 166) / 2), Vector2(170, r.size.y - 186))
		P.left(self, g.words.foes[worst][0] + ("" if won else " got you!"), Vector2(r.position.x + 236, y + 198), 36, P.RED)
		P.para(self, g.words.foes[worst][1], Rect2(r.position.x + 236, y + 226, 470, r.size.y - 240), 28)
		var help := answers()
		for i in help.size():
			var c := Vector2(r.end.x - 74 - i * 124, y + 164 + (r.size.y - 176) / 2)
			P.fit(self, "b_" + help[i], c, Vector2(112, r.size.y - 206))
			P.text(self, s.POTIONS[help[i]].label, Vector2(c.x, r.end.y - 28), P.size_for(s.POTIONS[help[i]].label, 118, 22), P.INK)
	else:
		P.hero(self, g.hero(), Vector2(r.position.x + 150, r.end.y - 20), minf(170, r.size.y - 200), t * 8, 0, true)
		P.para(self, g.ui("win%d" % (s.day % 3)), Rect2(r.position.x + 290, y + 188, 700, 100), 38)

## Two bottles that work on whoever did the most damage. The ones that can be brewed come first.
func answers() -> Array:
	var i: Dictionary = s.ENEMIES[worst]
	var role: String = i.get("role", "")
	var all: Array = ["Water", "Fire", "Air"]
	if i.armor > 4: all = ["Acid", "Iron", "Digestion"]
	if i.get("shield", 0) > 0: all = ["Salt", "Sun", "Aether"]
	if i.get("regen", 0) > 0 or i.get("heal_aura", 0) > 0: all = ["Vinegar", "Sulfur", "Salt"]
	if role in ["bomb", "spit", "burrow"]: all = ["Water", "Liquid", "Flood"]
	if role == "phase" or i.get("veiled", false): all = ["Sun", "Dye"]
	if role in ["ward", "summon", "siphon"]: all = ["Moon", "Air", "Salt"]
	if worst == "rival": all = ["Fire", "Air", "Quicksilver"]
	all.sort_custom(func(a, b): return s.can_brew(a) and not s.can_brew(b))
	return all.slice(0, 2)
