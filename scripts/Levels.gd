class_name Levels
## Level recipes. Every puzzle is solved by code before a child sees it.
## s starts, d pieces on the track, c how many pieces, hi biggest number,
## takes smallest number of pieces needed, minus: must take away, ten: must cross 10.
const NUM := [
	{s = [1], d = [1, 2], c = 3, hi = 5, takes = 1},
	{s = [1], d = [1, 2, 3], c = 3, hi = 10, takes = 1},
	{s = [1], d = [1, 2, 3, 4], c = 4, hi = 10, takes = 2},
	{s = [2, 3, 4], d = [1, 2, 3, -1, -2], c = 4, hi = 10, takes = 1, minus = true},
	{s = [5, 6, 7], d = [1, 2, 3, -1, -2, -3], c = 4, hi = 10, takes = 2, minus = true},
	{s = [8, 9, 10], d = [1, 2, -2, -3, -4], c = 5, hi = 10, takes = 2, minus = true},
	{s = [1], d = [2, 3, 4, 5, 10], c = 4, hi = 20, takes = 2, ten = true},
	{s = [6, 7, 8], d = [2, 3, 4, 5], c = 4, hi = 20, takes = 1, ten = true},
	{s = [7, 8, 9], d = [2, 3, 4, 5, 6], c = 4, hi = 20, takes = 2, ten = true},
	{s = [4, 5, 6], d = [5, 6, 7, 8, 3], c = 5, hi = 20, takes = 2, ten = true},
	{s = [1, 2], d = [6, 7, 8, 9, 3], c = 5, hi = 20, takes = 2, ten = true},
	{s = [1, 3, 5], d = [2, 4, 6, 8, 9, 3], c = 5, hi = 20, takes = 3, ten = true},
	{s = [20], d = [-1, -2, -3, -4, -5], c = 4, hi = 20, takes = 2, minus = true},
	{s = [13, 14, 15], d = [-2, -3, -4, -5, -6], c = 4, hi = 20, takes = 1, minus = true, ten = true},
	{s = [11, 12, 13], d = [3, 4, 5, -2, -3], c = 4, hi = 20, takes = 2, minus = true},
	{s = [6, 7, 8], d = [6, 7, 8, -2, -3, -4], c = 5, hi = 20, takes = 2, minus = true, ten = true},
	{s = [14, 15, 16], d = [4, 5, -6, -7, -8, -9], c = 5, hi = 20, takes = 2, minus = true, ten = true},
	{s = [1], d = [9, 8, 7, 6, -3, -4, -5], c = 6, hi = 20, takes = 3, minus = true, ten = true},
	# Make a ten: every answer jumps over 10, and the ten frame shows the split
	{s = [9], d = [2, 3, 4, 5, 6], c = 3, hi = 20, takes = 1, ten = true},
	{s = [8], d = [3, 4, 5, 6, 7], c = 3, hi = 20, takes = 1, ten = true},
	{s = [7, 6], d = [4, 5, 6, 7, 8], c = 3, hi = 20, takes = 1, ten = true},
	{s = [11, 12, 13], d = [-3, -4, -5, -6], c = 3, hi = 20, takes = 1, minus = true, ten = true},
	{s = [14, 15, 16], d = [-6, -7, -8, -9], c = 4, hi = 20, takes = 1, minus = true, ten = true},
	{s = [4, 5, 6], d = [7, 8, 9, -7, -8, -9], c = 5, hi = 20, takes = 2, minus = true},
]
## Clocks: s are starting minutes. inside: stay in the hour. over: the answer is in a different hour.
const CLOCK := [
	{s = [0], d = [5, 10], c = 3, takes = 1, inside = true},
	{s = [0], d = [15, 30], c = 3, takes = 1, inside = true},
	{s = [0, 5, 10], d = [5, 10, 20], c = 4, takes = 2, inside = true},
	{s = [0, 15], d = [5, 10, 15, 30], c = 4, takes = 2, inside = true},
	{s = [30, 40], d = [5, 10, -5, -10], c = 4, takes = 1, minus = true, inside = true},
	{s = [45, 50, 55], d = [-5, -10, -15, -20, 5], c = 4, takes = 2, minus = true, inside = true},
	{s = [50, 55], d = [5, 10], c = 3, takes = 1, over = true},
	{s = [45, 30], d = [15, 30], c = 3, takes = 1, over = true},
	{s = [40, 50], d = [10, 20, 30], c = 4, takes = 2, over = true},
	{s = [0, 30], d = [60, 30], c = 4, takes = 2, over = true},
	{s = [35, 45, 55], d = [5, 10, 15, 20, 30], c = 4, takes = 2, over = true},
	{s = [15, 30, 45], d = [60, 15, 30, 10], c = 5, takes = 3, over = true},
	{s = [5, 10], d = [-10, -20, -5], c = 3, takes = 1, minus = true, over = true},
	{s = [0, 15], d = [-15, -30], c = 4, takes = 2, minus = true, over = true},
	{s = [0, 30], d = [-60, -30, 30], c = 4, takes = 2, minus = true, over = true},
	{s = [50, 10], d = [20, 30, -5, -10], c = 4, takes = 2, minus = true, over = true},
	{s = [20, 40], d = [60, -15, -20, 30], c = 5, takes = 2, minus = true, over = true},
	{s = [25, 35, 55], d = [60, -60, 20, 15, -10, -5], c = 6, takes = 3, minus = true, over = true},
	# Read the clock. read = face: the gate is a clock face. read = digits: the runner is, and the gate is digits
	{s = [0, 30], d = [30, 60], c = 3, takes = 1, read = "face"},
	{s = [0, 30], d = [30, 60], c = 3, takes = 1, read = "digits"},
	{s = [0, 15, 30], d = [15, 30, 60], c = 3, takes = 1, read = "face"},
	{s = [0, 15, 45], d = [15, 30, -15], c = 4, takes = 1, read = "digits"},
	{s = [0, 5, 10, 20], d = [5, 10, 20, 30], c = 4, takes = 2, read = "face"},
	{s = [5, 25, 40, 55], d = [5, 10, 20, -5, -10, 60], c = 5, takes = 2, read = "digits"},
]
## Big numbers to 100: tens, tens and ones, skip counting, then coins.
const BIG := [
	{s = [10, 20], d = [10, 20], c = 3, hi = 100, takes = 1},
	{s = [10, 20, 30], d = [10, 20, 30], c = 4, hi = 100, takes = 2},
	{s = [20, 30], d = [10, 20, 40], c = 4, hi = 100, takes = 2},
	{s = [80, 90, 100], d = [-10, -20, -30], c = 4, hi = 100, takes = 2, minus = true},
	{s = [40, 50, 60], d = [10, 20, 30, -10, -20], c = 4, hi = 100, takes = 2, minus = true},
	{s = [10, 20], d = [50, 30, 20, -10, -20], c = 5, hi = 100, takes = 3, minus = true},
	{s = [12, 23, 34], d = [10, 20], c = 3, hi = 100, takes = 1},
	{s = [11, 24, 35], d = [1, 2, 3, 10], c = 4, hi = 100, takes = 2},
	{s = [21, 32, 43], d = [10, 20, 1, 2, 5], c = 4, hi = 100, takes = 2},
	{s = [57, 68, 79], d = [-10, -20, -1, -2], c = 4, hi = 100, takes = 2, minus = true},
	{s = [28, 39, 47], d = [1, 2, 3, 4, 10], c = 5, hi = 100, takes = 2},
	{s = [36, 48, 55], d = [10, 20, 5, -1, -2, -10], c = 5, hi = 100, takes = 3, minus = true},
	{s = [0, 10, 20], d = [10], c = 5, hi = 100, takes = 2},
	{s = [0, 5, 10], d = [5], c = 5, hi = 100, takes = 2},
	{s = [0, 2, 4, 6], d = [2], c = 5, hi = 100, takes = 2},
	{s = [100, 90, 80], d = [-10, -5], c = 5, hi = 100, takes = 2, minus = true},
	{s = [20, 25, 30], d = [5, 10], c = 5, hi = 100, takes = 3},
	{s = [10, 20, 30], d = [2, 5, 10], c = 6, hi = 100, takes = 3},
	{s = [1, 2, 5], d = [1, 5], c = 4, hi = 100, takes = 2, coin = true},
	{s = [5, 10], d = [5, 10], c = 4, hi = 100, takes = 2, coin = true},
	{s = [1, 5, 10], d = [1, 5, 10], c = 5, hi = 100, takes = 2, coin = true},
	{s = [10, 25], d = [10, 25], c = 4, hi = 100, takes = 2, coin = true},
	{s = [5, 25], d = [5, 10, 25], c = 5, hi = 100, takes = 3, coin = true},
	{s = [30, 50], d = [25, 10, 5, -5, -10], c = 5, hi = 100, takes = 2, minus = true, coin = true},
]
## Every six levels is a place: world, name, what it teaches, story.
const PLACES := {
	num = [
		["meadow", "Sunny Meadow", "Up to 10", "Bramble is hiding Bunny. Let's run!"],
		["ocean", "Coral Bay", "Up to 20", "Old Crab won't let Octopus go."],
		["candy", "Candy Land", "Mix it up", "Cake Grump has Bear."],
		["space", "Star Moon", "Make a ten", "Make a ten to get past Longshanks."]],
	clock = [
		["town", "Clock Town", "In the hour", "Tick-Tock locked Owl in the tower."],
		["snow", "Snowy Peaks", "Over the hour", "Shag the yeti has Penguin."],
		["meadow", "Sunny Meadow", "Back and forth", "Bunny got lost in time."],
		["space", "Star Moon", "Read the clock", "Read the clocks to get past Longshanks."],
		["town", "Day and Night", "a.m. and p.m.", "Tick-Tock mixed up day and night. Set him straight!"]],
	big = [
		["candy", "Candy Land", "Tens", "Jump by tens to find Bear."],
		["ocean", "Coral Bay", "Tens and ones", "Octopus needs you!"],
		["snow", "Snowy Peaks", "Skip counting", "Skip count up the hill to Penguin."],
		["town", "Clock Town", "Coins", "Market day! Use your coins to help Owl."]],
	puz = [
		["snow", "Balance Peak", "Make both sides equal", "Shag jammed the scale. Make both sides equal!"],
		["town", "Tower Town", "Stack to the flag", "Stack blocks to reach Owl."],
		["space", "Cannon Moon", "Launch to fill the tank", "Launch the right numbers past Longshanks."],
		["candy", "Mix-Up Machines", "Balance, stack and launch", "Every machine is here!"]],
	times = [
		["meadow", "Egg Hunt", "Equal groups", "Put the same number in every basket."],
		["farm", "Carrot Farm", "Rows and columns", "Corvin is after Chick. Plant in rows!"],
		["space", "Leap Moon", "Same-size jumps", "Help Frog hop the same size every time."],
		["town", "Times Market", "Times tables", "Show Tick-Tock what you know."]],
	frac = [
		["town", "Pizza Place", "Fair shares", "Tick-Tock ate Owl's lunch. Make fair shares!"],
		["ocean", "Shape Bay", "Find and fit shapes", "Old Crab broke the pictures. Fix them!"],
		["snow", "Paper Peaks", "Fold and match", "Fold and match to get past Shag."],
		["candy", "Fraction Bakery", "Name, color, compare", "Cake Grump wants the whole cake!"],
		["space", "Fraction Station", "Add, take away, compare", "Longshanks is out of fuel. Add up the tanks!"]],
	meas = [
		["farm", "Ruler Ranch", "Inches", "Corvin mixed up the rulers. Help Chick measure!"],
		["candy", "Sweet Scales", "Ounces and pounds", "Cake Grump says it's all heavy. Weigh it!"],
		["ocean", "Pour Bay", "Cups, pints, quarts, gallons", "Old Crab spilled the cups. Fill them up!"],
		["snow", "Weather Mountain", "Feet, weather and graphs", "Shag wants to know all about today."],
		["meadow", "Graph Garden", "Grow a graph", "Bramble wants a garden he can count."],
		["candy", "Toy Room", "Sort and count", "Cake Grump threw the toys everywhere!"],
		["farm", "Worm Line-Up", "Short, longer, longest", "Corvin wants the longest worm. Line them up!"],
		["ocean", "Guess and Measure", "Guess, then measure", "Old Crab bets that you can not guess it."]],
	count = [
		["meadow", "Counting Meadow", "Count to 20", "Bramble keeps mixing them up. Count with me!"],
		["snow", "Snow Writing", "Write your numbers", "Shag hid the numbers under the snow."],
		["candy", "Party Plates", "More, fewer, the same", "Cake Grump always wants the bigger plate."],
		["town", "Stepping Stones", "Count on to 120", "Tick-Tock took some stones. What comes next?"],
		["ocean", "Shell Cartons", "Ten and some more", "Old Crab has too many shells. Pack them in tens!"],
		["ocean", "Crocodile River", "Which is bigger?", "The crocodile is hungry. He only eats the bigger one!"]],
	lab = [
		["farm", "Hen House", "Parts of ten", "The hen hid her eggs from Corvin."],
		["town", "Fact Birds", "Facts by heart", "Every fact you know sets a paper bird free."],
		["space", "Mystery Box", "Find the missing number", "Longshanks hid a number in the box."],
		["meadow", "Dance Floor", "Odd and even", "Everybody needs a partner. Bramble wants to dance too!"],
		["town", "True or False", "What = means", "Tick-Tock built a machine, and it makes mistakes. Catch them!"],
		["snow", "Flip and Group", "Add in any order", "Shag stacks blocks the hard way. Show him an easy one!"]],
	spot = [
		["snow", "Hide and Seek", "Above, below, behind", "Bunny is hiding. Can you find her?"],
		["farm", "Stick and Clay", "Build any shape", "Corvin says it can not be done. Show him!"],
		["candy", "Block City", "Small shapes make big ones", "Cake Grump knocked the city down. Build it again!"],
		["snow", "Shape Detective", "Follow the clues", "Shag hid in a crowd of shapes. Find him!"],
		["candy", "Tile the Floor", "Rows and columns", "Cake Grump wants a new floor. No gaps!"]],
	story = [
		["town", "Story Theater", "Math stories", "The curtain is going up. Every story hides a number."],
		["town", "Dollar Store", "Coins and dollars", "The store is open! Tick-Tock runs the cash register."]],
	thou = [
		["ocean", "Hundreds Harbor", "Numbers to 1,000", "Load the ship and let it sail."],
		["farm", "Trading Post", "Trade to add and take away", "Corvin trades ten of these for one of those."],
		["meadow", "Number Line Leap", "Jump by tens and ones", "Help Frog leap past Bramble."],
		["space", "Hundred Chart Hop", "Ten more, ten less", "Help Frog hop past Longshanks."]],
	# The reading world
	abc = [
		["town", "Alphabet Train", "Letters, big and little", "Every letter needs a seat. All aboard!"],
		["ocean", "Sand Letters", "Write your letters", "Write in the wet sand before Old Crab does."]],
	ear = [
		["ocean", "Sound Bubbles", "What letters say", "Listen, and pop the letter that makes the sound."],
		["space", "Rhyme Rockets", "Words that rhyme", "Rhymes make the rocket fly past Longshanks."],
		["candy", "Beat Band", "Beats and sounds in words", "Cake Grump has no beat. Show him how!"]],
	word = [
		["snow", "Word Slide", "Sound it out", "Slide down the word, one sound at a time."],
		["candy", "Cookie Words", "Spell it", "Bake a word before Cake Grump eats the letters."],
		["meadow", "Firefly Words", "Words to know by sight", "Shh! The fireflies carry words tonight."],
		["farm", "Two Baskets", "Sort the words", "Corvin mixed up all the words. Sort them!"]],
	tale = [
		["town", "Silly Sentences", "Build a sentence", "Tick-Tock dropped the words. Hang them up again!"],
		["candy", "Read and Do", "Read it, then do it", "Read what the note says, and make it happen."],
		["space", "Word Monster", "What words mean", "He is always hungry, and he only eats words."],
		["meadow", "Story Time", "Short stories", "Read along, and see what happens."]],
}
## Places with an activity of their own: scripts/k2/<name>.gd. Stars are saved under that name, so places can change order.
const ACTS := {clock = ["", "", "", "", "Day"], meas = ["", "", "", "", "Garden", "Clean", "Worms", "Guess"], count = ["Tally", "Trace", "Plates", "Road", "Tens", "Croc"], lab = ["Eggs", "Flash", "Box", "Dance", "Truth", "Flip"], spot = ["Where", "Sticks", "City", "Clue", "Tile"], story = ["Story", "Store"], thou = ["Harbor", "Trade", "Leap", "Hop"],
	abc = ["Train", "Sand"], ear = ["Bubbles", "Rhyme", "Drum"], word = ["Slide", "Bake", "Glow", "Swipe"], tale = ["Silly", "Doit", "Monster", "Storytime"]}
## The maps where reading is learned. The others are math.
const READING := ["abc", "ear", "word", "tale"]

## The activity at a level, or nothing for the worlds that share one screen.
static func act(mode: String, level: int) -> String:
	var list: Array = ACTS.get(mode, [])
	var page := (level - 1) / 6
	return list[page] if page >= 0 and page < list.size() else ""

## Which screen plays a level.
static func screen(mode: String, level: int) -> String:
	if act(mode, level) != "": return "act"
	return {puz = "puzzle", times = "times", frac = "frac", meas = "meas"}.get(mode, "run")

static func star_key(mode: String, level: int) -> String:
	var a := act(mode, level)
	return "%s_%d" % [mode, level] if a == "" else "%s_%d" % [a.to_lower(), (level - 1) % 6 + 1]

## What each place practices, by place. Activities say it question by question.
const STD := {num = [["K.OA.1", "K.OA.5", "1.OA.5"], ["1.OA.5", "1.OA.6"], ["1.OA.6"], ["1.OA.6", "2.OA.2"]], clock = [["1.MD.3"], ["1.MD.3", "2.MD.7"], ["2.MD.7"], ["2.MD.7"]], big = [["1.NBT.4", "1.NBT.6", "K.CC.1"], ["1.NBT.4", "1.NBT.5"], ["2.NBT.2"], ["2.MD.8"]],
	puz = [["1.OA.7", "1.OA.8"], ["1.OA.8", "1.OA.6"], ["1.OA.8"], ["1.OA.7", "1.OA.8"]], times = [["2.OA.4"], ["2.OA.4"], ["2.NBT.2"], ["2.OA.4"]], frac = [["1.G.3", "2.G.3"], ["K.G.2", "K.G.6", "1.G.2"], ["1.G.3", "K.G.4"], ["2.G.3"], ["2.G.3"]],
	meas = [["1.MD.2", "2.MD.1", "K.MD.1"], ["K.MD.2", "K.MD.1"], ["K.MD.2"], ["1.MD.4", "2.MD.1"]]}
static func standards(mode: String, level: int) -> Array:
	var list: Array = STD.get(mode, [])
	var page := (level - 1) / 6
	return list[page] if page < list.size() else []

## How many places a world has. Each place is six levels.
static func pages(mode: String) -> int:
	return PLACES[mode].size()

static func count(mode: String) -> int:
	return pages(mode) * 6

static func world(mode: String, level: int) -> String:
	return PLACES[mode][(level - 1) / 6][0]

static func recipe(mode: String, level: int) -> Dictionary:
	return {num = NUM, clock = CLOCK, big = BIG}[mode][level - 1]

## Walk the track taking the pieces in mask. Returns the final value, or -1 if one would not fit.
static func walk(value: int, items: Array, mask: int, lo: int, hi: int) -> int:
	for i in items.size():
		if mask & (1 << i):
			value += items[i]
			if value < lo or value > hi: return -1
	return value

static func count_bits(m: int) -> int:
	var n := 0
	while m:
		n += m & 1
		m >>= 1
	return n

## Fewest pieces that land exactly on the target, as a mask. 0 when it cannot be done.
static func solve(value: int, items: Array, target: int, lo: int, hi: int) -> int:
	var best := 0
	for m in range(1, 1 << items.size()):
		if walk(value, items, m, lo, hi) == target and (best == 0 or count_bits(m) < count_bits(best)):
			best = m
	return best

## What happens if a child never jumps: pieces that do not fit bounce off.
static func grab_all(value: int, items: Array, lo: int, hi: int) -> int:
	for d in items:
		if value + d >= lo and value + d <= hi: value += d
	return value

static func pick(rng: RandomNumberGenerator, a: Array) -> int:
	return a[rng.randi() % a.size()]

## Smart practice: makes a few puzzles and keeps the one that uses the most shaky facts.
static func make(mode: String, level: int, salt := 0, shaky := {}) -> Dictionary:
	var best := one(mode, level, salt)
	if shaky.is_empty(): return best
	var top := practice(mode, best, shaky)
	for k in range(1, 13):
		var p := one(mode, level, salt * 100 + k + 5000)
		var n := practice(mode, p, shaky)
		if n > top:
			top = n
			best = p
	return best

## How many shaky facts come up on the shortest way to the target.
static func practice(mode: String, p: Dictionary, shaky: Dictionary) -> int:
	var m := solve(p.start, p.items, p.target, p.lo, p.hi)
	var v: int = p.start
	var n := 0
	for i in p.items.size():
		if m & (1 << i):
			if shaky.has(fact(mode, v, p.items[i])): n += 1
			v += p.items[i]
	return n

## The name of a fact. Clock facts are grouped by the jump and whether it leaves the hour.
static func fact(mode: String, v: int, d: int) -> String:
	if mode != "clock": return "%d%s%d" % [v, "+" if d > 0 else "-", absi(d)]
	var over := v / 60 != (v + d) / 60 and absi(d) != 60
	return "clock%s%d%s" % ["+" if d > 0 else "-", absi(d), " over" if over else ""]

## Three answers to pick from: the right one and two near misses, smallest first.
static func choices(mode: String, v: int, d: int, rng: RandomNumberGenerator) -> Array:
	var right := v + d
	var near: Array = [right - 1, right + 1, right - 2, right + 2, v - d, right + 10, right - 10]
	if mode == "clock": near = [right - 5, right + 5, right + 10, right - 10, right + 60, right - 60, v - d]
	if mode == "big": near = [right - 1, right + 1, right - 10, right + 10, right + 5, right - 5, right + 2, v - d]
	var top := {num = 20, clock = 839, big = 100}[mode] as int
	var out: Array = [right]
	for tries in 60:
		var n := pick(rng, near)
		if out.size() < 3 and not out.has(n) and n != v and n >= (60 if mode == "clock" else 0) and n <= top: out.append(n)
	out.sort()
	return out

static func boss(level: int) -> bool:
	return level % 6 == 0

static func one(mode: String, level: int, salt: int) -> Dictionary:
	var r := recipe(mode, level)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s-%d-%d" % [mode, level, salt])
	for attempt in 3000:
		var lo := 0
		var hi: int = r.get("hi", 0)
		var start := pick(rng, r.s)
		if mode == "clock":
			var hour := rng.randi_range(3, 9)
			start += hour * 60
			lo = hour * 60 if r.has("inside") else 60
			hi = hour * 60 + 59 if r.has("inside") else 779
		var items: Array = []
		for i in int(r.c): items.append(pick(rng, r.d))
		var goals := {}
		for m in range(1, 1 << items.size()):
			var v := walk(start, items, m, lo, hi)
			if v >= 0:
				if not goals.has(v): goals[v] = []
				goals[v].append(m)
		var all := grab_all(start, items, lo, hi)
		var good: Array = []
		for v in goals:
			if v == start or v == all or v == 0: continue
			if r.has("over") and v / 60 == start / 60: continue
			if r.has("ten") and (v > 10) == (start > 10): continue
			var ok := true
			for m in goals[v]:
				if count_bits(m) < r.takes: ok = false
				if r.has("minus"):
					var has_minus := false
					for i in items.size():
						if m & (1 << i) and items[i] < 0: has_minus = true
					if not has_minus: ok = false
			if ok: good.append(v)
		if not good.is_empty():
			good.sort()
			return {start = start, items = items, target = pick(rng, good), lo = lo, hi = hi, read = r.get("read", ""), coin = r.has("coin")}
	push_error("No puzzle for %s %d" % [mode, level])
	return {}

## A short extra stretch after a miss. It always has a way to land on the target.
static func fix(mode: String, level: int, value: int, target: int, lo: int, hi: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	for d in recipe(mode, level).d:
		for s in [d, -d]:
			if not pool.has(s): pool.append(s)
	for size in [3, 4]:
		for attempt in 800:
			var items: Array = []
			for i in size: items.append(pick(rng, pool))
			if solve(value, items, target, lo, hi) and grab_all(value, items, lo, hi) != target:
				return items
	# Far away: walk toward the target in the biggest steps that fit
	var out: Array = []
	var steps := [10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
	if mode == "clock": steps = [60, 30, 20, 15, 10, 5]
	elif mode == "big": steps = [25, 10, 5, 1] if recipe(mode, level).has("coin") else [50, 40, 30, 20, 10, 5, 4, 3, 2, 1]
	var left := absi(target - value)
	for s in steps:
		while left >= s:
			out.append(s * signi(target - value))
			left -= s
	return out

static func show(mode: String, v: int) -> String:
	if mode != "clock": return str(v)
	var h := (v / 60) % 12
	return "%d:%02d" % [h if h else 12, v % 60]
