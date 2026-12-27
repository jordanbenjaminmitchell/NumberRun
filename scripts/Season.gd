class_name Season
## The time of year in Our Town. It follows the calendar of the phone, and a child can visit any other season at the fair.
const ALL := ["winter", "spring", "summer", "fall"]
const NAMES := {winter = "Winter", spring = "Spring", summer = "Summer", fall = "Fall"}
const PIC := {winter = "e_snow", spring = "e_tulip", summer = "e_sun", fall = "e_maple"}
const COLOR := {winter = "2f5d8a", spring = "b0476a", summer = "e07a2f", fall = "8a5a3a"}
## The hills behind the town.
const WORLD := {winter = "snow", spring = "spring", summer = "meadow", fall = "fall"}
## What lies on the counter of the fair, and what stands between the buildings.
const COUNTER := {winter = ["e_mug", "e_mitten", "e_gift"], spring = ["e_egg", "e_plant", "e_basket"], summer = ["e_lemonade", "e_peach", "e_pineapple"], fall = ["e_apple", "e_pie", "e_corn"]}
const GROUND := {winter = [["e_pine", 128], ["e_snowman", 88]], spring = [["e_tulip", 58], ["e_daisy", 50]], summer = [["e_sunflower", 96], ["e_strawberry", 40]], fall = [["e_pumpkin", 52], ["e_hay", 62]]}
## Which of the small things in Town.DECO belong to a season: from there on, four each.
const SHELF := {winter = 24, spring = 28, summer = 32, fall = 36}
const JOB := {winter = "e_snowman", spring = "e_plant", summer = "e_lemonade", fall = "e_apple"}
const WORK := {winter = "Snow Day", spring = "Garden Day", summer = "Lemonade Stand", fall = "Pumpkin Patch"}
const BOOK := {winter = 19, spring = 20, summer = 21, fall = 22}

## season, name, first and last day, what hangs over the street, colors, what stands around, what flies, fireworks
const PARTIES := {
	lights = ["winter", "Winter Lights", "12-10", "12-30", "bulbs", ["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "e4848e"], ["e_litpine", "e_gift"], [], false],
	newyear = ["winter", "New Year", "12-31", "01-01", "flags", ["e9b23b", "7a3e5d", "fbf3e0"], ["e_mirrorball", "e_clock"], ["e_star"], true],
	heart = ["winter", "Heart Day", "02-12", "02-14", "flags", ["c4472d", "e4848e", "fbf3e0"], ["e_teddy", "e_rose"], ["e_heart"], false],
	flower = ["spring", "Flower Day", "03-20", "03-22", "flags", ["e4848e", "e9b23b", "4e7f4b", "fbf3e0"], ["e_tulip", "e_rose"], ["e_butterfly", "e_bee"], false],
	beach = ["summer", "Beach Day", "06-20", "06-22", "flags", ["2a7f7a", "e9b23b", "e07a2f"], ["e_beach", "e_sandcastle"], ["e_ball"], false],
	fireworks = ["summer", "Fireworks Night", "07-03", "07-04", "flags", ["c4472d", "fbf3e0", "2f5d8a"], ["e_flag", "e_popcorn"], [], true],
	pumpkin = ["fall", "Pumpkin Night", "10-28", "10-31", "bulbs", ["e07a2f", "7a3e5d", "e9b23b"], ["e_pumpkin", "e_scarecrow"], ["e_ghost", "e_bat"], false],
	thanks = ["fall", "Thank-You Dinner", "", "", "flags", ["8a5a3a", "e07a2f", "e9b23b", "c4472d"], ["e_pie", "e_corn"], ["e_maple"], false],
	birthday = ["", "Birthday", "", "", "flags", ["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "e4848e"], ["e_cake", "e_gift"], ["e_balloon"], true]}

static var picked := ""        # a season that is being visited
static var party := ""         # a party that was started at the fair
static var fake := {}          # tests can set the date: {year, month, day}

static func date() -> Dictionary: return fake if fake.size() else Time.get_date_dict_from_system()
static func day_key() -> String: return "%02d-%02d" % [date().month, date().day]
static func real() -> String: return ALL[(int(date().month) % 12) / 3]
static func now() -> String: return picked if picked != "" else real()
static func world() -> String: return WORLD[now()]
static func parties(s: String) -> Array: return PARTIES.keys().filter(func(p): return PARTIES[p][0] == s)

## The fourth Thursday of November.
static func dinner(year: int) -> int:
	var first: int = Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string("%04d-11-01" % year)).weekday
	return 1 + posmod(4 - first, 7) + 21

static func holiday() -> String:
	var k := day_key()
	for p in PARTIES:
		var a: String = PARTIES[p][2]
		var b: String = PARTIES[p][3]
		if a == "": continue
		if (k >= a and k <= b) if a <= b else (k >= a or k <= b): return p
	return "thanks" if date().month == 11 and date().day == dinner(date().year) else ""

# ---------------------------------------------------------------- birthdays
## Month and day only, kept on this phone. A grown-up can set them.
static func bday(id: int) -> String: return str(Save.people.get_value(str(id), "bday", ""))
static func set_bday(id: int, d: String) -> void:
	if d == "": 
		if Save.people.has_section_key(str(id), "bday"): Save.people.erase_section_key(str(id), "bday")
	else: Save.people.set_value(str(id), "bday", d)
	Save.keep_list()
static func whose() -> Array: return Save.players().filter(func(i): return bday(i) == day_key() or bday(i) == "02-29" and day_key() == "02-28" and date().year % 4 != 0)

## What is going on in the street right now.
static func showing() -> String:
	if party != "": return party
	if picked != "" and picked != real(): return ""
	return "birthday" if whose().size() else holiday()

## The first visit on a party day brings five stars for the town. True only that once.
const PRESENT := 5
static func fresh() -> bool:
	if party != "": return false
	var p := showing()
	if p == "": return false
	var k := "%d %s" % [date().year if date().month > 1 else date().year - 1, p + ("".join(whose()) if p == "birthday" else "")]
	var had: Array = Town.get_("partied", [])
	if k in had: return false
	Town.set_("partied", (had + [k]).slice(-20))
	Town.bank(PRESENT)
	return true

## The greeting, with the name when it is one of the names that were recorded.
static func says() -> Array:
	var p := showing()
	if p != "birthday" or whose().is_empty(): return ["sp_" + p] if p != "" else []
	return whose().map(func(i): return {liam = "hbd_l", ezra = "hbd_e"}.get(Save.call_of(i), "hbd_x"))
