class_name Help
## Neighbors in Our Town who need a hand. Three wait at a time, and helping one opens a game that fits the child.
## Every fifth good deed is a party, with a present for the town.
const WHO := {meadow = "Bunny", farm = "Chick", town = "Owl", snow = "Penguin", ocean = "Octopus", candy = "Bear", space = "Frog", c2 = "Mako", c3 = "Omi", c4 = "Opi", c5 = "Lizzy"}
const PARTY := 5
## who, the building it belongs to, the picture in the bubble, and how to help. The words are in tools/voices.py, and in SAY.
const WISHES := {
	tally = ["meadow", "", "e_carrot", ["act", "count", 0]], trace = ["snow", "school", "e_snow", ["act", "count", 1]], plates = ["candy", "ice", "k_plate", ["act", "count", 2]], road = ["town", "clock", "k_stone", ["act", "count", 3]],
	tens = ["ocean", "pond", "e_shell", ["act", "count", 4]], croc = ["ocean", "pond", "e_fish", ["act", "count", 5]],
	eggs = ["farm", "", "e_egg", ["act", "lab", 0]], flash = ["town", "school", "e_bird", ["act", "lab", 1]], box = ["space", "rocket", "e_box", ["act", "lab", 2]], dance = ["meadow", "band", "e_dance", ["act", "lab", 3]],
	truth = ["town", "clock", "e_robot", ["act", "lab", 4]], flip = ["snow", "tower", "e_cube", ["act", "lab", 5]],
	where = ["meadow", "play", "e_rabbit", ["act", "spot", 0]], sticks = ["farm", "play", "e_log", ["act", "spot", 1]], city = ["candy", "tower", "e_brick", ["act", "spot", 2]], clue = ["snow", "", "e_puzzle", ["act", "spot", 3]], tile = ["candy", "bakery", "k_crate", ["act", "spot", 4]],
	garden = ["meadow", "", "e_tulip", ["act", "meas", 4]], clean = ["candy", "school", "e_teddy", ["act", "meas", 5]], worms = ["farm", "", "e_worm", ["act", "meas", 6]], guess = ["ocean", "pond", "tool_ruler", ["act", "meas", 7]],
	day = ["town", "clock", "e_clock", ["act", "clock", 4]], show = ["town", "band", "e_happy", ["act", "story", 0]], store = ["town", "shop", "e_coin", ["act", "story", 1]],
	ship = ["ocean", "pond", "e_ship", ["act", "thou", 0]], trade = ["farm", "shop", "k_ten", ["act", "thou", 1]], leap = ["space", "play", "k_lily", ["act", "thou", 2]], hop = ["space", "rocket", "e_rocket", ["act", "thou", 3]],
	train = ["town", "school", "e_train", ["act", "abc", 0]], sand = ["ocean", "pond", "e_beach", ["act", "abc", 1]], bubbles = ["ocean", "pond", "e_bluefish", ["act", "ear", 0]], rhyme = ["space", "rocket", "e_moon", ["act", "ear", 1]], drum = ["candy", "band", "e_drum", ["act", "ear", 2]],
	slide = ["snow", "play", "e_sled", ["act", "word", 0]], bake = ["candy", "bakery", "e_cookie", ["act", "word", 1]], glow = ["meadow", "library", "r_jar", ["act", "word", 2]], swipe = ["farm", "school", "e_basket", ["act", "word", 3]],
	silly = ["town", "school", "e_pencil", ["act", "tale", 0]], doit = ["candy", "post", "e_mail", ["act", "tale", 1]], monster = ["space", "ice", "r_monster", ["act", "tale", 2]], tale = ["meadow", "library", "e_read", ["act", "tale", 3]],
	book = ["town", "library", "e_book", ["book"]], heromath = ["c3", "fire", "e_firetruck", ["siren", "open_math"]], heroread = ["c2", "fire", "e_phone", ["siren", "open_read"]], blocks = ["c4", "tower", "e_cube", ["blocky"]],
	bakery = ["c5", "bakery", "e_cupcake", ["work", "bakery"]], post = ["c2", "post", "e_mailbox", ["work", "post"]], fire = ["c3", "fire", "e_helmet", ["work", "fire"]], tune = ["farm", "band", "e_note", ["music"]],
	winter = ["snow", "", "e_snowman", ["work", "winter"]], spring = ["meadow", "", "e_plant", ["work", "spring"]], summer = ["ocean", "", "e_lemonade", ["work", "summer"]], fall = ["farm", "", "e_pumpkin", ["work", "fall"]]}
const SAY := {
	tally = "I picked a big pile of things, and I lost count. Can you count with me?", trace = "The snow covered all the house numbers. Can you write them again?", plates = "I am having a party! Which plate has more?", road = "Some stepping stones are gone, and I can't get home. What number comes next?",
	tens = "I found so many shells! Can you help me pack them in tens?", croc = "There is a hungry crocodile in the river! Show him the bigger number, and he will let us pass.",
	eggs = "The hen hid her eggs all over the hen house. Can you help me find them?", flash = "Some paper birds are stuck in a cage. Every answer sets one free!", box = "There is a secret number in my box. Can you find out what it is?", dance = "We want to dance, but everybody needs a partner. Can you match us up?",
	truth = "This machine keeps making mistakes. Can you tell what is true, and what is not?", flip = "I have to stack all these blocks. Is there an easier way?",
	where = "We are playing hide and seek, and I can't find my friend. Will you look?", sticks = "I want to build shapes with sticks and clay. Can you show me how?", city = "My block city fell down! Can you build it up again?", clue = "I lost a shape, but I know some clues. Can you find it?", tile = "I need a new floor, with no gaps. Will you help me lay the tiles?",
	garden = "Let's plant a garden that we can count. Will you help me?", clean = "The toys are everywhere! Can you help me sort them?", worms = "Look at all these worms! Can you line them up, from short to long?", guess = "How long do you think it is? Take a guess, and then we will measure.",
	day = "I mixed up day and night again. Can you help me fix it?", show = "The show is about to start! Can you help me tell the story?", store = "My store is so busy today. Can you help me count the money?",
	ship = "This ship has to leave soon. Can you help me load it?", trade = "I want to trade ten small blocks for one big one. Can you help me?", leap = "I need to make a big leap. How far should I jump?", hop = "Hop with me! Ten more, ten less, all the way to the rocket.",
	train = "All aboard! The letters can't find their seats. Can you help them?", sand = "The waves washed my letters away. Can you write them in the sand?", bubbles = "Listen! My bubbles can talk. Can you pop the right one?", rhyme = "My rocket only flies on rhymes. Can you find words that rhyme?", drum = "Our band needs a drummer. Can you play the beats in a word?",
	slide = "Want to go sledding? We sound out a word on the way down!", bake = "I am baking words today. Can you help me put the letters in?", glow = "Shh! The fireflies are carrying words. Can you catch the right one?", swipe = "My words are all mixed up. Which basket do they go in?",
	silly = "I dropped my sentence, and all the words fell out. Can you put it back together?", doit = "I got a note, but I can't read it. Can you read it, and do what it says?", monster = "There is a monster here, and he only eats words! Will you feed him?", tale = "Come and sit with me. Let's read a short story.",
	book = "I love story books. Will you read one with me?", heromath = "Siren City needs a hero who is good with numbers. Can you go?", heroread = "Siren City sent us a message. Can you read it, and save the day?", blocks = "The builders need more blocks. Will you clear a board of Blocky Blaster for them?",
	bakery = "The bakery is full of hungry people! Can you work there today?", post = "There are so many letters today! Can you help at the post office?", fire = "The fire station needs one more helper. Is it you?", tune = "I love music, but I only know how to clap! Will you play a song for me?",
	winter = "It is snowing, and the Winter Fair is open! Can you help me there?", spring = "The Spring Fair is open, and I have so much to plant! Will you help me?", summer = "It is so hot! Can you help me at the lemonade stand?", fall = "The pumpkins are ready! Can you help me at the Fall Fair?"}
const THANKS := {meadow = "Thank you! You are the best helper in town.", farm = "Yay! Thank you so much!", town = "Thank you! That was very smart.", snow = "Thank you! You are so cool.", ocean = "Thank you! I wish I could give you eight high fives.", candy = "Thank you! You deserve a big bear hug.", space = "Thank you! I am so happy that I could hop to the moon.",
	c2 = "Thank you! You saved the day.", c3 = "Thank you! That was super.", c4 = "Thank you! What a team we are.", c5 = "Thank you! I knew that you could do it."}

## The help that is going on right now: {id, slot, who, done}. It is over when the child is back in town.
static var now := {}

static func waiting() -> Array:
	var list: Array = Town.get_("wishes", []).duplicate()
	var ok := list.size() == 3
	for i in list.size(): if not list[i] is String or not WISHES.has(list[i]) or not can(list[i]) or list.count(list[i]) > 1: ok = false
	if not ok:
		list = []
		for i in 3: list.append(choose(i, list))
		Town.set_("wishes", list)
	return list

## Work needs a place to work in, and the builders need a tower to build.
static func can(id: String) -> bool:
	var w: Array = WISHES[id]
	if id in Season.ALL: return id == Season.real()
	return not (w[3][0] in ["work", "blocky"] and not Town.done(w[1]))

## One is about math, one is about reading, and the third is anything else.
static func slot_of(id: String) -> int:
	var how: Array = WISHES[id][3]
	return 2 if how[0] != "act" else 1 if how[1] in Levels.READING else 0

static func choose(slot: int, busy: Array) -> String:
	var recent: Array = Town.get_("wished", [])
	var best := ""
	var low := 1e9
	for id in WISHES:
		if slot_of(id) != slot or id in busy or not can(id): continue
		var cost := randf() * 1.2
		if WISHES[id][3][0] == "act": cost += cost_of(Save.cfg, id)
		var ago := recent.rfind(id)
		if ago >= 0: cost += 4.0 * (ago + 1) / recent.size()
		for b in busy: if WISHES[b][0] == WISHES[id][0]: cost += 6.0      # nobody stands in two places
		if Town.done(WISHES[id][1]): cost -= 0.5
		if cost < low:
			low = cost
			best = id
	return best

## The level that fits this child best in one place, and how badly it fits.
static func fit(c: ConfigFile, mode: String, page: int) -> Array:
	var goal: float = Way.skill(c, Way.BANDS[mode][page][0]) + 0.2
	var best := 1
	var low := 1e9
	for i in range(1, 7):
		var l := page * 6 + i
		var d := Way.hard(mode, l)
		var cost: float = absf(d - goal) + maxf(0, d - goal) * 1.5 + [0.0, 0.15, 0.3, 0.5][clampi(Way.stars(c, mode, l), 0, 3)]
		var ph := Phonics.gap(c, mode, page, i)
		if ph > 0: cost += 5.0
		if ph < 0 and d < goal + 0.4: cost = minf(cost, 0.4)
		if cost < low:
			low = cost
			best = l
	return [best, low]

static func cost_of(c: ConfigFile, id: String) -> float:
	var how: Array = WISHES[id][3]
	return minf(9.0, fit(c, how[1], how[2])[1] * 2.0)

# ---------------------------------------------------------------- helping
static func begin(slot: int) -> Array:
	var id: String = waiting()[slot]
	now = {id = id, slot = slot, who = WISHES[id][0], done = false}
	return WISHES[id][3]

## Something was finished in one of the games. If that is what a neighbor asked for, the help is done.
static func tick(what: String) -> void:
	if not now.is_empty() and WISHES[now.id][3][0] == what: now.done = true

## Back in town. Returns what was done, or nothing when the child came back early.
static func back() -> Dictionary:
	var n := now
	now = {}
	if n.is_empty() or not n.done: return {}
	var list := waiting()
	if list[n.slot] != n.id: return {}
	var recent: Array = Town.get_("wished", []).duplicate()
	recent.append(n.id)
	Town.book().set_value("town", "wished", recent.slice(-24))
	var home: String = WISHES[n.id][1]
	if home != "":
		var uses: Dictionary = Town.get_("uses", {}).duplicate()
		uses[home] = uses.get(home, 0) + 1
		Town.book().set_value("town", "uses", uses)
	var busy := list.duplicate()
	busy.remove_at(n.slot)
	list[n.slot] = choose(n.slot, busy + [n.id])
	Town.book().set_value("town", "wishes", list)
	Town.set_("helps", helps() + 1)
	Save.fam_add("helps")
	n.home = home
	remember(n.who, Save.who, n.id)
	n.party = helps() % PARTY == 0
	if n.party: n.gift = gift()
	return n

## Every neighbor remembers who helped, how often, and with what the last time: {who: {player: [times, wish]}}
static func remember(who: String, kid: int, id: String) -> void:
	var all: Dictionary = Town.get_("mem", {}).duplicate(true)
	if not all.has(who): all[who] = {}
	all[who][str(kid)] = [int(all[who].get(str(kid), [0])[0]) + 1, id]
	Town.set_("mem", all)

static func memory(who: String, kid: int) -> Array:
	return Town.get_("mem", {}).get(who, {}).get(str(kid), [])

## A player left, and the next one with this number is somebody else.
static func forget(kid: int) -> void:
	var all: Dictionary = Town.get_("mem", {}).duplicate(true)
	for who in all: all[who].erase(str(kid))
	Town.set_("mem", all)

static func helps() -> int: return Town.get_("helps", 0)
static func uses(id: String) -> int: return Town.get_("uses", {}).get(id, 0)

## A party brings something new for the town, or stars when there is nothing new left. The first one to put down is free.
static func gift() -> int:
	var n: int = Town.get_("gifts", 0)
	if n >= Town.GIFTS:
		Town.bank(10)
		return -1
	Town.set_("gifts", n + 1)
	Town.bank(Town.DECO_COST)
	return Town.ALWAYS - Town.GIFTS + n
