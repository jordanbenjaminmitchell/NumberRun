extends RefCounted
## What the three games share: things for the shop, one sticker book, and friends who visit each other.
const QuestKit := preload("res://siren/scripts/QuestKit.gd")
## The Windows version. FAM_PC=1 shows it on any computer.
static var PC := OS.has_feature("windows") or OS.has_environment("FAM_PC")

# ---------------------------------------------------------------- the shop
## Things for the other two games, in the same shape as the list in Shop.gd: [slot, name, price]
const ITEMS := [
	["rider", "meadow", 8], ["rider", "farm", 10], ["rider", "town", 12], ["rider", "snow", 14], ["rider", "ocean", 16], ["rider", "candy", 18], ["rider", "space", 20],
	["rider", "liam", 15], ["rider", "ezra", 15], ["rider", "mako", 22], ["rider", "omi", 24], ["rider", "opi", 26], ["rider", "lizzy", 28],
	["puff", "stars", 8], ["puff", "hearts", 10], ["puff", "snow", 12], ["puff", "bubbles", 14], ["puff", "notes", 16], ["puff", "balloons", 18], ["puff", "donuts", 22], ["puff", "fire", 26], ["puff", "rainbow", 30],
	["block", "dots", 8], ["block", "stripes", 10], ["block", "checks", 12], ["block", "stars", 14], ["block", "hearts", 16], ["block", "numbers", 20], ["block", "beasts", 26], ["block", "trucks", 30],
	["sky", "meadow", 12], ["sky", "farm", 14], ["sky", "town", 16], ["sky", "snow", 18], ["sky", "ocean", 20], ["sky", "candy", 24], ["sky", "space", 28],
]
const PILOTS := {liam = "0", ezra = "1", mako = "2", omi = "3", opi = "4", lizzy = "5"}
const PUFFS := {stars = "11088", hearts = "10084", snow = "10052", bubbles = "128167", notes = "127925", balloons = "127880", donuts = "127849", fire = "128293", rainbow = "127752"}
const PLAIN := ["dots", "stripes", "checks", "stars", "hearts"]

static var _kept := {}
## Pictures used while drawing have to be held on to.
static func pic(path: String) -> Texture2D:
	if not _kept.has(path): _kept[path] = load(path) if ResourceLoader.exists(path) else null
	return _kept[path]

static func rider(id: String) -> Texture2D:
	return pic("res://blocky/assets/art/pilot_%s.png" % PILOTS[id] if PILOTS.has(id) else "res://art/buddy_%s.png" % id)

static func puff(id: String) -> Texture2D:
	return pic("res://siren/art/%s.png" % PUFFS[id])

static func block_face(id: String, color: int) -> Texture2D:
	return pic("res://blocky/assets/art/sets/%s.png" % (id if id in PLAIN else "%s_%d" % [id, color % 4]))

## Fits a picture inside a box with its middle at c.
static func fit(q: CanvasItem, tx: Texture2D, c: Vector2, box: Vector2, tint := Color.WHITE) -> void:
	if tx == null: return
	var z := tx.get_size() * minf(box.x / tx.get_width(), box.y / tx.get_height())
	q.draw_texture_rect(tx, Rect2(c - z / 2, z), false, tint)

## Stands a picture on the point foot, with a shadow.
static func stand(q: CanvasItem, path: String, foot: Vector2, h: float) -> void:
	var tx := pic(path)
	if tx: q.draw_texture_rect(tx, Rect2(foot - Vector2(tx.get_width() * h / tx.get_height() / 2, h), Vector2(tx.get_width() * h / tx.get_height(), h)), false)

static func show_item(q: CanvasItem, it: Array, c: Vector2, s: float) -> void:
	match it[0]:
		"rider": fit(q, rider(it[1]), c, Vector2(s, s))
		"puff":
			for k in 3: fit(q, puff(it[1]), c + Vector2((k - 1) * s * 0.36, (k % 2) * 16 - 8), Vector2.ONE * s * (0.36 + k * 0.07))
		"block":
			for k in 4:
				var z := s * 0.44
				var at := c + Vector2((k % 2 - 0.5) * z, (k / 2 - 0.5) * z)
				cube(q, it[1], k, Rect2(at - Vector2(z, z) / 2, Vector2(z, z)))
		"sky":
			var w := s * 1.15
			var h := s * 0.8
			night(q, it[1], Rect2(c - Vector2(w, h) / 2, Vector2(w, h)))

static func cube(q: CanvasItem, kind: String, color: int, r: Rect2) -> void:
	q.draw_texture_rect(pic("res://blocky/assets/art/block_%d.png" % color), Rect2(r.position, Vector2(r.size.x, r.size.y * 1.21)), false)
	if kind != "": q.draw_texture_rect(block_face(kind, color), r, false)

## A ABC 123 Journey world after dark, so Blocky's light blocks and words stay easy to see.
const DUSK := Color(0.42, 0.5, 0.68)
static func night(q: CanvasItem, world: String, r: Rect2) -> void:
	var sky := pic("res://art/%s_sky.png" % world)
	var k := maxf(r.size.x / sky.get_width(), r.size.y / sky.get_height())
	var part := r.size / k
	q.draw_texture_rect_region(sky, r, Rect2((sky.get_size() - part) / 2, part), DUSK)
	var deep := r.size.y * (0.3 if r.size.y > r.size.x else 0.6)
	for n in ["far", "mid", "near"]:
		var tx := pic("res://art/%s_%s.png" % [world, n])
		var across := r.size.x / deep * tx.get_height()
		q.draw_texture_rect_region(tx, Rect2(r.position + Vector2(0, r.size.y - deep), Vector2(r.size.x, deep)), Rect2(200, 0, minf(across, tx.get_width() - 200), tx.get_height()), DUSK)

# ---------------------------------------------------------------- friends who visit
## Who stands on the prize card: the pilot with the player's own name, or Omi the teacher.
static func kid_pilot() -> int:
	# An avatar from the crew plays as itself
	if Save.face() < 0: return [0, 1, 2, 3, 4, 5, 5, 0][-Save.face() - 1]
	return {liam = 0, ezra = 1}.get(Save.call_of(), 3)

## A rescue truck drives past from the left with somebody riding on top. t counts from the start.
static func parade(q: CanvasItem, t: float, ground: float, wide: float, h := 110.0) -> void:
	var f := t / 3.4
	if f <= 0 or f >= 1: return
	var tx := pic("res://siren/art/%s.png" % ["fire_truck", "police_car", "ambulance", "dump_truck"][Save.earned() % 4])
	var w := h * tx.get_width() / tx.get_height()
	var x := lerpf(-w, wide + w, f)
	var up := 0.0 if Art.calm() else absf(sin(t * 14)) * 4
	Art.shadow(q, Vector2(x, ground), w * 0.9)
	var who := Save.wearing("rider")
	fit(q, rider(who if who != "" else ["meadow", "farm", "town", "snow"][Save.earned() / 4 % 4]), Vector2(x - w * 0.1, ground - h * 0.98 - up), Vector2(h * 0.62, h * 0.62))
	# The pictures of the trucks look to the left, so turn them round
	q.draw_set_transform(Vector2(x, ground - up), 0, Vector2(-1, 1))
	q.draw_texture_rect(tx, Rect2(-w / 2, -h * 0.94, w, h), false)
	q.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- one sticker book
const TABS := [["numbers", "ABC 123 Journey"], ["siren", "Siren City"], ["blocky", "Blocky Blaster"], ["family", "Family"]]
const TOWN_PAGES := ["town", "dino", "moon", "bay", "train"]

static func _file(name: String) -> Dictionary:
	var path := Save.folder() + name
	if not FileAccess.file_exists(path): return {}
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary else {}

## Every sticker in one part of the book, and which of them this player has.
static func page(kind: String) -> Dictionary:
	var all: Array = []
	var have := {}
	match kind:
		"numbers":
			all = Save.STICKERS.duplicate()
			for s in Save.stickers(): have[s] = true
		"family":
			all = Save.FAM.duplicate()
			for s in Save.stickers(): have[s] = true
		"siren":
			QuestKit.info("town", "")
			for w in TOWN_PAGES: for id in QuestKit._catalog.get(w, {}): all.append("s:%s:%s" % [w, id])
			var got: Variant = _file("siren.json").get("stickers", [])
			if got is Array: for s in got: have["s:" + str(s)] = true
		"blocky":
			for id in CardCatalog.get_verified_ids(): all.append("k:%d" % id)
			var got: Variant = _file("blocky.json").get("found", [])
			if got is Array: for s in got: have["k:%d" % int(s)] = true
	return {all = all, have = all.filter(func(s): return have.has(s))}

## Counts all four parts once, which also lets the family stickers catch up.
static func book() -> Dictionary:
	var out := {}
	for t in TABS: out[t[0]] = page(t[0])
	Save.town_have = out.siren.have.size()
	Save.blocky_have = out.blocky.have.size()
	Save.fam_check()
	out.family = page("family")
	return out

static func sticker(id: String) -> Texture2D:
	if id.begins_with("s:"):
		var p := id.split(":")
		var icon: String = p[2] if p[1] == "town" else str(QuestKit.info(p[1], p[2]).icon)
		return pic("res://siren/art/%s.png" % (str(icon.unicode_at(0)) if icon.length() == 1 else icon))
	if id.begins_with("k:"): return pic("res://blocky/assets/art/stickers/sticker_%d.png" % posmod(int(CardCatalog.get_card(int(id.substr(2))).get("icon", 0)), 33))
	return pic("res://art/sticker_%s.png" % id)
