extends Control
## Pick a beast to battle. Beasts join once they have been met on the map, and every win counts toward a medal.
const WORLDS := ["meadow", "ocean", "candy", "space", "town", "snow", "farm"]
const NAMES := {meadow = "Bramble", ocean = "Old Crab", candy = "Cake Grump", space = "Longshanks", town = "Tick Tock", snow = "Shag", farm = "Corvin"}
var main
var beasts := {}

func _ready() -> void:
	for w in WORLDS: beasts[w] = Beast.make(w)
	resized.connect(build)
	build()
	Sound.say(["arena"])

## Bramble is always ready. The others wait until their gate has been passed once.
static func ready(w: String) -> bool:
	return w == "meadow" or Save.saved(w)

static func medal(w: String) -> String:
	var n: int = Save.cfg.get_value("arena", w, 0)
	return "" if n == 0 else ("bronze" if n < 3 else ("silver" if n < 6 else "gold"))

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var w := minf(280, (size.x - 80) / 4 - 16)
	var h := minf(270, (size.y - 170) / 2 - 14)
	for i in 7:
		var id: String = WORLDS[i]
		var row := i / 4
		var many := 4 if row == 0 else 3
		var x := size.x / 2 + (i % 4 - many / 2.0) * (w + 16) + 8
		var ok := ready(id)
		var b := Btn.make(Rect2(x, 136 + row * (h + 14), w, h), "", "", Color(["8fb36a", "57a69a", "e4a79c", "7a84b0", "d9a066", "9db9bd", "e2b13c"][i]) if ok else Color("8d867b"), func(): go(id))
		b.draw_more = func(k: Btn, c: Vector2):
			var s := minf(k.size.x * 0.8, k.size.y - 62)
			k.draw_texture_rect(Art.pic("monster_" + id), Rect2(c - Vector2(s / 2, k.size.y / 2 - 6), Vector2(s, s)), false, Color.WHITE if ok else Color(0.12, 0.1, 0.14, 0.75))
			if not ok: Art.text(k, "?", c - Vector2(0, 34), 90, Art.CREAM)
			Art.text(k, NAMES[id] if ok else "Not yet", Vector2(c.x, k.size.y - 36), 32, Art.INK if ok else Art.CREAM)
			var m := medal(id)
			if m != "": k.draw_texture_rect(Art.pic("medal_" + m), Rect2(k.size.x - 74, 6, 64, 80), false)
		add_child(b)

func go(id: String) -> void:
	if ready(id): main.open("battle", {arena = id, mode = "num", level = 1})
	else: Sound.say(["locked"])

func _draw() -> void:
	Art.scenery(self, size, 1500, "meadow", size.y - 40)
	Art.text(self, "Beast Battles", Vector2(size.x / 2, 68), 62, Art.INK, 20)
