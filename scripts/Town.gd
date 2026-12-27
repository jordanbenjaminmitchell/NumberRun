class_name Town
## What the family has built together. One town for everybody on this device.
## Every star that anybody earns in any of the three games also counts here, and building never takes stars out of a wallet.
const FILE := "user://town.cfg"
const LOTS := 18
const GIFT := 10             # the first house is on us
const BLOCKS := 10           # how tall the block tower gets before it comes down
## name, stars, picture, how big it is drawn, and what is behind the door
const KINDS := {
	house1 = ["House", 10, "t_house0", 0.86, "room"], house2 = ["House", 10, "t_house1", 0.86, "room"], house3 = ["House", 10, "t_house2", 0.86, "room"], house4 = ["House", 10, "t_house3", 0.86, "room"],
	ice = ["Ice Cream", 15, "t_ice", 0.86, ""], pond = ["Duck Pond", 15, "t_pond", 0.86, ""], bakery = ["Bakery", 20, "t_bakery", 0.88, "work"], fire = ["Fire Station", 20, "t_fire", 0.86, "siren"], play = ["Playground", 25, "t_play", 0.86, ""],
	post = ["Post Office", 25, "t_post", 0.88, "work"], tower = ["Block Tower", 30, "t_crane", 0.86, "blocky"], school = ["School", 35, "t_school", 0.86, "path"], band = ["Music Stage", 40, "t_band", 0.9, "music"], library = ["Library", 45, "t_library", 0.9, "books"],
	shop = ["Star Shop", 50, "t_shop", 0.88, "shop"], clock = ["Clock Tower", 60, "t_clock", 0.8, ""], wheel = ["Big Wheel", 70, "t_wheel", 0.92, ""], rocket = ["Rocket", 80, "t_rocket", 0.86, ""]}
## Small things that can stand anywhere on the grass: picture, how tall.
const DECO := [["e_tree", 150], ["e_pine", 160], ["t_lamp", 190], ["t_bench", 74], ["e_tulip", 76], ["e_sunflower", 104], ["e_mailbox", 92], ["e_snowman", 116], ["e_pumpkin", 66], ["e_flag", 124], ["e_mushroom", 58], ["e_teddy", 84],
	["e_igloo", 120], ["e_robot", 128], ["e_tent", 130], ["e_giraffe", 190], ["e_rainbow", 150], ["e_trex", 170], ["e_mirrorball", 90], ["e_elephant", 160], ["e_sailboat", 130], ["e_panda", 110], ["e_hedgehog", 62], ["e_whale", 140],
	["e_litpine", 190], ["e_sled", 64], ["e_gift", 72], ["e_skate", 70], ["e_birdhouse", 160], ["e_nest", 54], ["e_daisy", 76], ["e_umbrella", 110], ["e_beach", 150], ["e_sandcastle", 110], ["e_pineapple", 96], ["e_lemonade", 90], ["e_scarecrow", 170], ["e_hay", 82], ["e_corn", 104], ["e_acorn", 56]]
const ALWAYS := 24            # the ones after these belong to a season (Season.SHELF)
## The last ones of those are presents: each party of the neighbors brings one more.
const GIFTS := 12
static func shelf() -> Array: return range(Season.SHELF[Season.now()], Season.SHELF[Season.now()] + 4) + range(ALWAYS - GIFTS + mini(GIFTS, get_("gifts", 0)))
const DECO_COST := 2
const MOST_DECO := 60
## Where there is work to do.
const WORK := ["bakery", "post", "fire"]
const TAPS := 8              # taps it takes to put a building up

static var file: ConfigFile = null

static func book() -> ConfigFile:
	if file == null:
		file = ConfigFile.new()
		Save.read_file(file, FILE)
	return file

static func write() -> void: Save.write_file(book(), FILE)
## Lets go of what is in memory, so that the file is read again.
static func forget() -> void: file = null

static func get_(k: String, fallback: Variant) -> Variant: return book().get_value("town", k, fallback)
static func set_(k: String, v: Variant) -> void:
	book().set_value("town", k, v)
	write()

# ---------------------------------------------------------------- rescues
## Animals that move to town because of the rescues in Siren City: one after the first, and then one after every third.
const FRIENDS := ["cat", "duck", "dog", "rabbit", "pig", "hedgehog", "sheep", "squirrel", "turtle", "frog", "penguin", "koala"]
const EVERY := 3
static func rescues() -> int: return get_("rescues", 0)
static func friends(n := rescues()) -> int: return mini(FRIENDS.size(), (n + EVERY - 1) / EVERY)
## A call was answered in Siren City. The fire station is proud, and the town says thank you at the next visit.
static func rescued() -> void:
	book().set_value("town", "rescues", rescues() + 1)
	if "fire" in built():
		var uses: Dictionary = get_("uses", {}).duplicate()
		uses.fire = uses.get("fire", 0) + 1
		book().set_value("town", "uses", uses)
	write()
## What happened since somebody was last here: how many rescues, and who is new. Asking also forgets it.
static func news() -> Dictionary:
	var seen: int = get_("seen", 0)
	var n := rescues()
	if n <= seen: return {}
	set_("seen", n)
	return {many = n - seen, who = FRIENDS.slice(friends(seen), friends(n))}

# ---------------------------------------------------------------- stars
## Every star the family ever earned, less what the town has used.
static func stars() -> int:
	var n: int = GIFT + get_("bank", 0) - get_("spent", 0)
	for id in Save.players(): n += earned_by(id)
	return n

static func earned_by(id: int) -> int:
	var c := Save.file_of(id)
	return maxi(0, c.get_value("fam", "earned", c.get_value("shop", "stars", 0)) - c.get_value("fam", "moved", 0))

## Somebody left the game. What they gave to the town stays.
static func bank(n: int) -> void: set_("bank", get_("bank", 0) + n)

static func pay(n: int) -> bool:
	if stars() < n: return false
	set_("spent", get_("spent", 0) + n)
	return true

# ---------------------------------------------------------------- buildings
static func lots() -> Array:
	var l: Array = get_("lots", []).duplicate()
	while l.size() < LOTS: l.append("")
	return l

static func built() -> Array: return lots().filter(func(k): return k != "")
static func has(k: String) -> bool: return k in lots()
static func cost(k: String) -> int: return KINDS[k][1]

## What can still be built, cheapest first. There is a house for every player.
static func choices() -> Array:
	var here := Save.players()
	return KINDS.keys().filter(func(k): return not has(k) and (not k.begins_with("house") or int(k.right(1)) in here))

## Puts a building on an empty piece of land. It still has to be put together.
static func start(lot: int, k: String) -> bool:
	var l := lots()
	if l[lot] != "" or has(k) or not pay(cost(k)): return false
	l[lot] = k
	set_("lots", l)
	var w := work()
	w[k] = 0
	set_("work", w)
	return true

static func work() -> Dictionary: return get_("work", {}).duplicate()
static func done(k: String) -> bool: return has(k) and not work().has(k)

## One tap with the hammer. True when that was the last one.
static func hammer(k: String) -> bool:
	var w := work()
	if not w.has(k): return false
	w[k] += 1
	var last: bool = w[k] >= TAPS
	if last: w.erase(k)
	set_("work", w)
	if last: Save.fam_check()
	return last

## Two buildings trade places, or one moves to empty land.
static func move(a: int, b: int) -> void:
	var l := lots()
	var k: String = l[a]
	l[a] = l[b]
	l[b] = k
	set_("lots", l)

## How many pieces of land can be reached: everything built, and a few more.
static func open_lots() -> int:
	var l := lots()
	var last := 0
	for i in LOTS: if l[i] != "": last = i + 1
	return clampi(maxi(last + 1, built().size() + 2), 4, LOTS)

# ---------------------------------------------------------------- small things
static func deco() -> Array: return get_("deco", []).duplicate(true)

static func place(what: int, x: float) -> bool:
	var d := deco()
	if d.size() >= MOST_DECO or not pay(DECO_COST): return false
	d.append([what, x])
	set_("deco", d)
	return true

static func take_back(i: int) -> void:
	var d := deco()
	d.remove_at(i)
	set_("deco", d)
	set_("spent", get_("spent", 0) - DECO_COST)

static func shift(i: int, x: float) -> void:
	var d := deco()
	d[i][1] = x
	set_("deco", d)

# ---------------------------------------------------------------- moving to another phone
static func pack() -> Dictionary: return {lots = lots(), work = work(), deco = deco(), best = get_("best", 0), towers = get_("towers", 0), left = stars(), gifts = get_("gifts", 0), helps = get_("helps", 0), uses = get_("uses", {}), rescues = rescues()}

## A town that comes with a player is only used where nothing has been built yet.
static func unpack(d: Variant) -> void:
	if not d is Dictionary or built().size() > 0 or not d.get("lots") is Array or d.lots.size() < 16 or d.lots.size() > LOTS: return
	# Towns from before the bakery and the post office had less land
	while d.lots.size() < LOTS: d.lots.append("")
	var seen := {}
	for k in d.lots:
		if not k is String or (k != "" and (not KINDS.has(k) or seen.has(k))): return
		if k != "": seen[k] = true
	if seen.is_empty(): return
	var things: Array = []
	if d.get("deco") is Array:
		for q in d.deco:
			if things.size() < MOST_DECO and q is Array and q.size() == 2 and q[0] is int and q[0] >= 0 and q[0] < DECO.size() and (q[1] is float or q[1] is int): things.append([q[0], float(q[1])])
	var before := stars()
	set_("lots", d.lots)
	set_("work", {})
	set_("deco", things)
	if d.get("gifts") is int: set_("gifts", clampi(d.gifts, 0, GIFTS))
	if d.get("helps") is int: set_("helps", maxi(0, d.helps))
	if d.get("uses") is Dictionary and d.uses.keys().all(func(q): return KINDS.has(q) and d.uses[q] is int): set_("uses", d.uses)
	# It was paid for on the other phone, with stars that came along with the player
	var used := things.size() * DECO_COST
	for k in seen: used += cost(k)
	set_("spent", get_("spent", 0) + mini(used, maxi(0, before)))
