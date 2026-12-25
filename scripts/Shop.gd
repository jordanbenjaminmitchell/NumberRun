extends Control
## One shop for all three games. Tap to buy, tap again to take off. Nothing here costs real money.
const Fam := preload("res://scripts/Fam.gd")
const TABS := [["hat", "Hats", "hat_wizard"], ["face", "Faces", "face_stars"], ["back", "Backs", "back_pack"], ["shoes", "Shoes", "shoe_boots"], ["trail", "Trails", "sticker_star"],
	["rider", "Riders", "buddy_town"], ["puff", "Puffs", "sticker_rainbow"], ["block", "Blocks", "plus"], ["sky", "Places", "sticker_barn"]]
## What the voice says, and which game a tab belongs to: one color for each game, the same as on the home screen.
const TOLD := {rider = "sh_rider", puff = "sh_puff", block = "sh_block", sky = "sh_sky"}
const GAME := {rider = "c4472d", puff = "c4472d", block = "2f5d8a", sky = "2f5d8a"}
const ITEMS := [
	["hat", "cap", 5], ["hat", "bow", 8], ["hat", "beanie", 8], ["hat", "straw", 10], ["hat", "party", 12], ["hat", "ears", 14], ["hat", "chef", 15], ["hat", "flowers", 16], ["hat", "cowboy", 18],
	["hat", "wizard", 20], ["hat", "grad", 22], ["hat", "fire", 24], ["hat", "tophat", 26], ["hat", "pirate", 28], ["hat", "crown", 30], ["hat", "propeller", 34], ["hat", "viking", 38], ["hat", "astro", 45],
	["face", "nose", 5], ["face", "glasses", 8], ["face", "mustache", 10], ["face", "patch", 12], ["face", "monocle", 14], ["face", "goggles", 16], ["face", "hearts", 20], ["face", "shades", 24], ["face", "mask", 28], ["face", "stars", 32],
	["back", "pack", 10], ["back", "flag", 12], ["back", "cape", 16], ["back", "umbrella", 18], ["back", "balloons", 20], ["back", "guitar", 24], ["back", "shell", 28], ["back", "wings", 34], ["back", "jet", 42], ["back", "dragon", 50],
	["shoes", "blue", 4], ["shoes", "green", 6], ["shoes", "boots", 10], ["shoes", "slippers", 12], ["shoes", "gold", 15], ["shoes", "cowboy", 18], ["shoes", "flippers", 20], ["shoes", "rainbow", 25], ["shoes", "skates", 28], ["shoes", "rocket", 40],
	["trail", "bubbles", 10], ["trail", "leaves", 12], ["trail", "hearts", 15], ["trail", "stars", 18], ["trail", "snow", 20], ["trail", "notes", 22], ["trail", "confetti", 25], ["trail", "rainbow", 28], ["trail", "paint", 32], ["trail", "fire", 40],
]
## What the voice calls each thing.
const NAMES := {hat_cap = "Baseball cap", hat_bow = "Hair bow", hat_beanie = "Winter hat", hat_straw = "Straw hat", hat_party = "Party hat", hat_ears = "Bunny ears", hat_chef = "Chef hat", hat_flowers = "Flower crown", hat_cowboy = "Cowboy hat",
	hat_wizard = "Wizard hat", hat_grad = "Graduation cap", hat_fire = "Fire helmet", hat_tophat = "Top hat", hat_pirate = "Pirate hat", hat_crown = "Gold crown", hat_propeller = "Propeller hat", hat_viking = "Viking helmet", hat_astro = "Space helmet",
	face_nose = "Red nose", face_glasses = "Glasses", face_mustache = "Mustache", face_patch = "Eye patch", face_monocle = "Monocle", face_goggles = "Goggles", face_hearts = "Heart glasses", face_shades = "Sunglasses", face_mask = "Hero mask", face_stars = "Star glasses",
	back_pack = "Backpack", back_flag = "Flag", back_cape = "Hero cape", back_umbrella = "Umbrella", back_balloons = "Balloons", back_guitar = "Guitar", back_shell = "Turtle shell", back_wings = "Butterfly wings", back_jet = "Jet pack", back_dragon = "Dragon wings",
	shoes_blue = "Blue shoes", shoes_green = "Green shoes", shoes_boots = "Boots", shoes_slippers = "Bunny slippers", shoes_gold = "Gold shoes", shoes_cowboy = "Cowboy boots", shoes_flippers = "Flippers", shoes_rainbow = "Rainbow shoes", shoes_skates = "Roller skates", shoes_rocket = "Rocket boots",
	trail_bubbles = "Bubble trail", trail_leaves = "Leaf trail", trail_hearts = "Heart trail", trail_stars = "Star trail", trail_snow = "Snow trail", trail_notes = "Music trail", trail_confetti = "Confetti trail", trail_rainbow = "Rainbow trail", trail_paint = "Paint trail", trail_fire = "Fire trail",
	rider_meadow = "Bunny", rider_farm = "Chick", rider_town = "Owl", rider_snow = "Penguin", rider_ocean = "Octopus", rider_candy = "Bear", rider_space = "Alien", rider_liam = "Liam", rider_ezra = "Ezra", rider_mako = "Mako", rider_omi = "Omi", rider_opi = "Opi", rider_lizzy = "Lizzy", rider_nova = "Nova",
	puff_stars = "Star puffs", puff_hearts = "Heart puffs", puff_snow = "Snow puffs", puff_bubbles = "Bubble puffs", puff_notes = "Music puffs", puff_balloons = "Balloon puffs", puff_donuts = "Donut puffs", puff_fire = "Fire puffs", puff_rainbow = "Rainbow puffs",
	block_dots = "Dot blocks", block_stripes = "Stripe blocks", block_checks = "Checker blocks", block_stars = "Star blocks", block_hearts = "Heart blocks", block_numbers = "Number blocks", block_beasts = "Animal blocks", block_trucks = "Truck blocks",
	sky_meadow = "Meadow", sky_farm = "Farm", sky_town = "Clock town", sky_snow = "Snowy mountains", sky_ocean = "Ocean", sky_candy = "Candy land", sky_space = "Outer space"}
var main
var tab := "hat"
var t := 0.0

static func all_items() -> Array:
	return ITEMS + Fam.ITEMS

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	if not "app" in main: add_child(Reader.button(Rect2(24, size.y - 104, 88, 88)))
	var left := maxf(330, size.x * 0.3)
	var room := size.x - left - 40
	var tw := room / TABS.size() - 8
	for i in TABS.size():
		var q: Array = TABS[i]
		var b := Btn.make(Rect2(left + i * (tw + 8), 18, tw, 100), "", q[1], Color(GAME.get(q[0], "4e7f4b")), func():
			tab = q[0]
			Sound.say([TOLD.get(tab, "sh_wear")])
			build.call_deferred())
		b.picture = q[2]
		b.size_px = 25
		b.picked = tab == q[0]
		add_child(b)
	var list: Array = all_items().filter(func(it): return it[0] == tab)
	var across := 5 if list.size() <= 10 else 6
	var down := int(ceil(list.size() / float(across)))
	var cw := room / across - 12
	var ch := minf(212, (size.y - 150) / maxi(3, down) - 12)
	for i in list.size():
		var it: Array = list[i]
		var id: String = it[0] + "_" + it[1]
		var own: bool = Save.owns(id)
		var on: bool = own and Save.wearing(it[0]) == it[1]
		var b := Btn.make(Rect2(left + (i % across) * (cw + 12), 134 + (i / across) * (ch + 12), cw, ch), "", "", Color("cfe0b4") if own else Art.CREAM, choose.bind(it))
		b.picked = on
		b.set_meta("read", NAMES.get(id, it[1].capitalize()))
		b.draw_more = func(q: Btn, c: Vector2):
			var s := minf(cw - 20, ch - 62)
			show_item(q, it, c - Vector2(0, 20), s)
			var foot := Vector2(c.x, q.size.y - 32)
			if own: q.draw_polyline(PackedVector2Array([foot + Vector2(-14, -2), foot + Vector2(-3, 9), foot + Vector2(16, -13)]), Color("4e7f4b") if on else Color("8d867b"), 8, true)
			else:
				Art.star(q, foot - Vector2(24, 0), 15, Save.wallet() >= it[2])
				Art.text(q, str(it[2]), foot + Vector2(12, 0), 28, Art.INK)
		add_child(b)

static func show_item(q: CanvasItem, it: Array, c: Vector2, s: float) -> void:
	match it[0]:
		"rider", "puff", "block", "sky": Fam.show_item(q, it, c, s)
		"trail":
			Art.panel(q, Rect2(c - Vector2(s * 0.62, s * 0.4), Vector2(s * 1.24, s * 0.8)), Color("35506b"), 0, 0, false)
			for k in 3: Art.bit(q, it[1], c + Vector2((k - 1) * s * 0.36, (k % 2) * 14 - 7), 2 + k, 1.0, 1.0)
		"shoes":
			var plain: bool = Art.SHOES.has(it[1])
			for k in 2:
				var w := s * 0.62
				var tint := Color.WHITE
				if plain: tint = Color(Art.SHOES[it[1]]) if it[1] != "rainbow" else Color(["e9b23b", "2a7f7a"][k])
				q.draw_texture_rect(Art.pic("shoe" if plain else "shoe_" + it[1]), Rect2(c + Vector2((k - 0.5) * s * 0.5 - w / 2, -w * 0.34), Vector2(w, w * 0.667)), false, tint)
		_:
			var tx := Art.pic(it[0] + "_" + it[1])
			var k := s / maxf(tx.get_width(), tx.get_height()) * (1.12 if it[0] != "face" else 1.2)
			var z := Vector2(tx.get_width(), tx.get_height()) * k
			q.draw_texture_rect(tx, Rect2(c - z / 2 - (Vector2(0, z.y * 0.1) if it[0] == "hat" else Vector2.ZERO), z), false)

func choose(it: Array) -> void:
	var id: String = it[0] + "_" + it[1]
	var had := Save.owns(id)
	if not Save.buy(id, it[2]):
		Sound.say(["poor"])
		return
	Save.wear(it[0], "" if had and Save.wearing(it[0]) == it[1] else it[1])
	if not had: Sound.play("win")
	build.call_deferred()

## The truck with the friend and the puffs picked so far.
func show_truck(foot: Vector2, w: float) -> void:
	var up := 0.0 if Art.calm() else absf(sin(t * 9)) * 4
	Art.shadow(self, foot + Vector2(0, 4), w)
	var p := Save.wearing("puff")
	if p != "":
		for i in 4:
			var f := fposmod(t * 0.7 + i * 0.25, 1.0)
			Fam.fit(self, Fam.puff(p), foot + Vector2(w * 0.36 + f * 70, -w * 0.12 - f * 90), Vector2.ONE * (26 + f * 26), Color(1, 1, 1, 1 - f))
	var r := Save.wearing("rider")
	if r != "": Fam.fit(self, Fam.rider(r), foot - Vector2(-w * 0.06, w * 0.86 + up), Vector2(w, w) * 0.44)
	Fam.fit(self, Fam.pic("res://siren/art/fire_truck.png"), foot - Vector2(0, w * 0.355 + up), Vector2(w, w))

## A small board with the blocks and the place picked so far.
func show_board(r: Rect2) -> void:
	Art.panel(self, r.grow(14), Art.CREAM)
	var sky := Save.wearing("sky")
	if sky != "": Fam.night(self, sky, r)
	else: draw_texture_rect(Fam.pic("res://blocky/assets/art/bg_navy_paper.png"), r, false)
	var z := r.size.x / 6
	for y in 4:
		for x in 6:
			if (x * 7 + y * 3) % 5 < 4 - (3 - y): Fam.cube(self, Save.wearing("block"), (x + y * 2) % 4, Rect2(r.position + Vector2(x * z, r.size.y - z * 1.24 - (3 - y) * z), Vector2(z, z)))

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _draw() -> void:
	var g := size.y - 130
	Art.scenery(self, size, t * 90, "meadow", g)
	var left := maxf(330, size.x * 0.3)
	var foot := Vector2(left * 0.52, g)
	var h := minf(230, left * 0.6)
	if tab in ["rider", "puff"]: show_truck(foot, minf(left * 0.8, 330))
	elif tab in ["block", "sky"]: show_board(Rect2(foot.x - minf(left * 0.4, 170), g - 330, minf(left * 0.8, 340), 336))
	else:
		Art.shadow(self, foot + Vector2(0, 4), h * 1.05)
		Art.trail(self, foot, h, t * 8)
		Art.runner(self, "num", Save.face(), foot, h, t * 8)
	Art.panel(self, Rect2(152, 34, minf(150, left - 170), 72), Art.CREAM)
	Art.star(self, Vector2(182, 70), 20)
	Art.text(self, str(Save.wallet()), Vector2(152 + minf(150, left - 170) * 0.62, 70), 34, Art.INK)
	var mine := all_items().filter(func(it): return Save.owns(it[0] + "_" + it[1])).size()
	Art.text(self, "%d of %d" % [mine, all_items().size()], Vector2(left * 0.5, size.y - 44), 30, Art.INK, 16)
