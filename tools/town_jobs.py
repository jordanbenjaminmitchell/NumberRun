"""Everything there is to read in Town Jobs: three places to work, six days each, ten rounds a day. Writes data/jobs.json.
Each round has a sentence to read and something to work out, and each day names one math and one reading standard.
voices.py reads the lines from here. Usage: python3 tools/town_jobs.py"""
import json, re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
W = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
T = {2: "twenty", 3: "thirty", 4: "forty", 5: "fifty", 6: "sixty", 7: "seventy", 8: "eighty", 9: "ninety"}
def word(n): return W[n] if n <= 20 else T[n // 10] + ("" if n % 10 == 0 else "-" + W[n % 10])
ONE = dict(pies="pie", cakes="cake", donuts="donut", cookies="cookie", cupcakes="cupcake", hats="hat", coats="coat", boots="boot", mittens="mitten", socks="sock")
def some(n, what): return f"{n} {what if n != 1 else ONE[what]}"
def box(text, want, shelf, **k): return dict(toy="box", text=text, want=want, shelf=shelf, **k)
def tale(text, ask, answer, choices, sum_, pic): return dict(toy="tale", text=text, ask=ask, answer=answer, choices=choices, sum=sum_, pic=pic)

B0 = [box(f"{some(n, w).capitalize()}, please.", {ONE[w]: n}, [ONE[w]] + [ONE[x] for x in more]) for n, w, more in (
    (2, "pies", ("cakes",)), (3, "cakes", ("donuts",)), (4, "donuts", ("pies",)), (5, "cookies", ("cakes",)), (3, "cupcakes", ("pies", "donuts")), (6, "pies", ("cookies", "cakes")), (4, "cakes", ("cupcakes", "pies")),
    (7, "donuts", ("cookies", "pies")), (8, "cookies", ("donuts", "cakes")), (5, "cupcakes", ("cookies", "cakes")))]
B1 = [box(f"I want {some(a, x)} and {some(b, y)}.", {ONE[x]: a, ONE[y]: b}, [ONE[x], ONE[y], ONE[z]], total=a + b) for a, x, b, y, z in (
    (2, "cakes", 1, "pies", "donuts"), (3, "donuts", 2, "pies", "cakes"), (4, "pies", 1, "cakes", "cookies"), (2, "cookies", 4, "donuts", "pies"), (5, "cakes", 2, "cookies", "cupcakes"),
    (3, "pies", 3, "cakes", "donuts"), (1, "cupcakes", 6, "cookies", "cakes"), (4, "donuts", 4, "cakes", "pies"), (6, "pies", 3, "cookies", "donuts"), (5, "cupcakes", 5, "donuts", "cookies"))]
B2 = [box(f"Can I get {a} {c} cookies and {b} {d} cookies?", {c: a, d: b}, [c, d, e], total=a + b) for a, c, b, d, e in (
    (5, "red", 6, "blue", "green"), (7, "pink", 4, "green", "blue"), (8, "yellow", 3, "red", "pink"), (6, "blue", 6, "pink", "red"), (9, "green", 4, "yellow", "blue"),
    (7, "red", 7, "green", "yellow"), (5, "pink", 8, "blue", "red"), (9, "yellow", 6, "pink", "green"), (8, "blue", 8, "red", "pink"), (9, "green", 9, "yellow", "blue"))]
B3 = [box(s, {w: n}, [w], have=h, room=h + n, sum=f"{h} + {n} = {h + n}") for s, w, h, n in (
    ("This box holds 10. It has 6 pies in it. Fill it up!", "pie", 6, 4), ("This box holds 10. It has 7 donuts in it. Fill it up!", "donut", 7, 3), ("There are 4 cakes in the box. Make it 10.", "cake", 4, 6),
    ("There are 8 cookies in the box. Make it 12.", "cookie", 8, 4), ("This box has room for 12. It has 7 cupcakes so far. Put in the rest.", "cupcake", 7, 5), ("I have 5 pies. I need 11 for my party. Can you help?", "pie", 5, 6),
    ("There are 9 donuts in the box. Make it 15.", "donut", 9, 6), ("This box has room for 14. It has 8 cakes so far. Put in the rest.", "cake", 8, 6), ("I have 9 cookies. I need 16 for my class. Can you help?", "cookie", 9, 7), ("There are 11 cupcakes in the box. Make it 20.", "cupcake", 11, 9))]
B4 = [box(s.format(word(n)), {w: n}, [w], tens=True, sum=f"{n // 10} tens and {n % 10} ones = {n}") for s, w, n in (
    ("We need {} pies for the fair.", "pie", 13), ("The school needs {} cookies.", "cookie", 24), ("Please make {} donuts for the fire station.", "donut", 31), ("Our team has {} players. One cake each, please.", "cake", 16),
    ("The library wants {} cupcakes for story day.", "cupcake", 27), ("We need {} cookies for a very big party.", "cookie", 45), ("There are {} people on the train. They all want pie!", "pie", 38), ("Please make {} donuts before lunch.", "donut", 52),
    ("The whole town is coming! We need {} cupcakes.", "cupcake", 64), ("Grandma asked for {} cookies. She has a lot of friends.", "cookie", 43))]
B5 = [tale(*a, "e_" + p) for *a, p in (
    ("There were 12 pies on the shelf. We sold 5. Then Dad baked 4 more.", "How many pies are there now?", 11, [11, 7, 21], "12 \u2212 5 + 4 = 11", "pie"),
    ("Mom made 20 donuts. The mail team ate 6. The fire team ate 8.", "How many donuts are left?", 6, [6, 14, 34], "20 \u2212 6 \u2212 8 = 6", "donut"),
    ("One tray holds 10 cookies. We filled 3 trays. Then we made 7 more.", "How many cookies did we make?", 37, [37, 20, 13], "30 + 7 = 37", "cookie"),
    ("A cake is 25 cents. A donut is 10 cents. Sam got 1 cake and 2 donuts.", "How many cents did Sam pay?", 45, [45, 35, 28], "25 + 10 + 10 = 45", "cake"),
    ("We had 30 cupcakes. We sold 15 in the morning and 5 after lunch.", "How many cupcakes are left?", 10, [10, 20, 50], "30 \u2212 15 \u2212 5 = 10", "cupcake"),
    ("A pie is 50 cents. Kim has 2 quarters and 1 dime. She gets a pie.", "How many cents does Kim have left?", 10, [10, 60, 25], "60 \u2212 50 = 10", "pie"),
    ("Dad baked 18 rolls. He put 9 in a bag and gave away 4 of the rest.", "How many rolls are not in the bag now?", 5, [5, 9, 13], "18 \u2212 9 \u2212 4 = 5", "bread"),
    ("We made 24 cookies. We put the same number in 2 boxes.", "How many cookies are in one box?", 12, [12, 22, 26], "12 + 12 = 24", "cookie"),
    ("There are 4 rows of donuts. Each row has 5. A dog ate 1!", "How many donuts are left?", 19, [19, 20, 8], "20 \u2212 1 = 19", "donut"),
    ("We need 40 cakes. We made 22 before lunch and 10 after lunch.", "How many more cakes do we need?", 8, [8, 32, 18], "40 \u2212 32 = 8", "cake"))]

def post(text, goal, doors, **k): return dict(toy="post", text=text, goal=goal, doors=doors, **k)
NAMES = (("Sam", 4, ("Sam", 6), ("Pam", 4), ("Tim", 6)), ("Kim", 2, ("Tim", 2), ("Kim", 5), ("Ken", 5)), ("Ben", 7, ("Ben", 1), ("Bea", 7), ("Dan", 1)), ("Max", 9, ("Mac", 9), ("Max", 6), ("Meg", 6)), ("Dot", 8, ("Dot", 3), ("Don", 8), ("Deb", 3)),
    ("Ann", 12, ("Ann", 2), ("Ana", 12), ("Dan", 2)), ("Rob", 15, ("Rob", 5), ("Bob", 15), ("Ron", 5)), ("Jill", 13, ("Bill", 13), ("Jill", 3), ("Jack", 3)), ("Pete", 14, ("Pete", 4), ("Pat", 14), ("Meg", 4)), ("Tess", 16, ("Tess", 6), ("Jess", 16), ("Tom", 6)))
M0 = [post(f"To {n}. House {a}.", [n, a], [[n, a], *map(list, more)]) for n, a, *more in NAMES]
def home(c, w, extra=None): return dict(c=c, w=w, has=extra or "")
def look(text, *d): return post(text, 0, [*d], look="house")
M1 = [look("Go to the red house. It has 3 windows.", home("red", 3), home("red", 1), home("blue", 3), home("green", 1)), look("Go to the blue house. It has 2 windows.", home("blue", 2), home("blue", 4), home("red", 2), home("yellow", 4)),
    look("Go to the green house with 4 windows.", home("green", 4), home("green", 2), home("yellow", 4), home("blue", 2)), look("Go to the house with a tree and 1 window.", home("blue", 1, "tree"), home("blue", 3, "tree"), home("red", 1), home("green", 1, "flag")),
    look("Go to the yellow house with 5 windows.", home("yellow", 5), home("yellow", 3), home("green", 5), home("red", 3)), look("The house is blue. It has a flag and 2 windows.", home("blue", 2, "flag"), home("blue", 2, "tree"), home("blue", 4, "flag"), home("red", 2, "flag")),
    look("The house is not red. It has 3 windows.", home("green", 3), home("red", 3), home("green", 1), home("red", 5)), look("Look for a cat and 4 windows. That is the house!", home("yellow", 4, "cat"), home("yellow", 4), home("red", 2, "cat"), home("green", 3, "cat")),
    look("The house has more than 3 windows. It is red.", home("red", 5), home("red", 2), home("blue", 5), home("red", 3)), look("The house has no flag. It is green and has 6 windows.", home("green", 6), home("green", 6, "flag"), home("green", 4), home("blue", 6))]
def drive(text, *steps): return dict(toy="drive", text=text, steps=[list(s) for s in steps])
R, L, U, D = (1, 0), (-1, 0), (0, -1), (0, 1)
def go(d, n): return (d[0] * n, d[1] * n)
M2 = [drive("Go right 3 blocks.", go(R, 3)), drive("Go up 2 blocks.", go(U, 2)), drive("Go right 2 blocks. Then go up 1 block.", go(R, 2), go(U, 1)), drive("Go up 3 blocks. Then go right 4 blocks.", go(U, 3), go(R, 4)),
    drive("First go right 5 blocks. Next go up 2 blocks.", go(R, 5), go(U, 2)), drive("Go up 1 block. Go right 4 blocks. Go up 1 more block.", go(U, 1), go(R, 4), go(U, 1)), drive("Go right 6 blocks. Oops, that is too far! Go back left 2 blocks.", go(R, 6), go(L, 2)),
    drive("Go up 3 blocks. Then go right 2 blocks. Last, go down 1 block.", go(U, 3), go(R, 2), go(D, 1)), drive("Go right 4 blocks. Go up 3 blocks. Then go left 1 block.", go(R, 4), go(U, 3), go(L, 1)), drive("Go up 2 blocks, right 5 blocks, and then down 1 block.", go(U, 2), go(R, 5), go(D, 1))]
def stamps(text, goal, *have): return dict(toy="stamps", text=text, goal=goal, stamps=list(have))
M3 = [stamps("This card needs 6 cents.", 6, 5, 1), stamps("This card needs 8 cents to get to Grandma.", 8, 5, 1), stamps("A letter to the school needs 11 cents.", 11, 10, 5, 1), stamps("Send this to the farm. It needs 13 cents.", 13, 10, 5, 1),
    stamps("This big card needs 16 cents.", 16, 10, 5, 1), stamps("Dad sent a long letter. It needs 12 cents.", 12, 10, 2, 1), stamps("This one goes across the sea! It needs 17 cents.", 17, 10, 5, 1), stamps("The box has a hat in it. It needs 14 cents.", 14, 10, 2, 5),
    stamps("This letter is for the king. It needs 19 cents.", 19, 10, 5, 2, 1), stamps("The last box is very heavy. It needs 20 cents.", 20, 10, 5, 2, 1)]
def riddle(text, *n): return post(text, n[0], list(n), look="door")
M4 = [riddle("My house number has 4 tens and 7 ones.", 47, 74, 44, 57), riddle("My house number has 6 tens and 2 ones.", 62, 26, 60, 52), riddle("My number is 10 more than 35.", 45, 36, 25, 55), riddle("My number is 1 less than 50.", 49, 51, 40, 59),
    riddle("My number has 8 tens and no ones.", 80, 8, 18, 88), riddle("My number is more than 60 and less than 70.", 65, 56, 75, 59), riddle("My number has 5 ones and 3 tens.", 35, 53, 33, 55), riddle("My number is 10 less than 92.", 82, 91, 102, 93),
    riddle("Both parts of my number are the same. It has 7 tens.", 77, 70, 17, 71), riddle("My number has 3 ones. It has 6 more tens than ones.", 93, 63, 39, 36)]
M5 = [tale(*a, "e_" + p) for *a, p in (
    ("The truck has 45 letters. We take 20 to the school.", "How many letters are still in the truck?", 25, [25, 65, 43], "45 \u2212 20 = 25", "mail"),
    ("We got 32 cards today. We got 46 cards yesterday.", "How many cards is that in all?", 78, [78, 14, 70], "32 + 46 = 78", "mail"),
    ("There are 60 boxes. 35 of them are big. The rest are small.", "How many boxes are small?", 25, [25, 95, 35], "60 \u2212 35 = 25", "box"),
    ("The mail truck went 27 miles. Then it went 13 miles more.", "How many miles did it go?", 40, [40, 14, 30], "27 + 13 = 40", "truck"),
    ("Pat had 50 stamps. She used 18 of them.", "How many stamps does Pat have now?", 32, [32, 68, 42], "50 \u2212 18 = 32", "mail"),
    ("One bag has 38 letters in it. The other bag has 25.", "How many more letters are in the first bag?", 13, [13, 63, 23], "38 \u2212 25 = 13", "mail"),
    ("We need 90 stamps. We have 64 so far.", "How many more stamps do we need?", 26, [26, 36, 74], "90 \u2212 64 = 26", "mail"),
    ("Main Street gets 29 letters. Hill Street gets 29 letters too.", "How many letters do both streets get?", 58, [58, 48, 0], "29 + 29 = 58", "mailbox"),
    ("There were 71 boxes in the back room. A truck took 40, and a bike took 1.", "How many boxes are left?", 30, [30, 31, 41], "71 \u2212 41 = 30", "box"),
    ("The dog chased 1 mail carrier on Monday and 2 on Tuesday. On Friday it got 17 treats and ate 9.", "How many treats are left?", 8, [8, 3, 26], "17 \u2212 9 = 8", "dog"))]

F0 = [box(t, w, s, wear=True) for t, w, s in (
    ("Get 1 hat and 2 boots.", dict(hat=1, boot=2), ["hat", "boot", "sock"]), ("Get 1 hat and 1 coat.", dict(hat=1, coat=1), ["coat", "hat", "mitten"]), ("Get 2 coats and 2 hats.", dict(coat=2, hat=2), ["hat", "coat", "boot"]), ("We need 4 boots.", dict(boot=4), ["sock", "boot", "hat"]),
    ("Get 3 hats and 1 bell.", dict(hat=3, bell=1), ["bell", "hat", "boot"]), ("Get 2 coats and 4 boots.", dict(coat=2, boot=4), ["boot", "hat", "coat"]), ("We need 1 ax and 3 hats.", dict(hammer=1, hat=3), ["hat", "hammer", "coat"]), ("Get 1 light, 1 hat and 2 boots.", dict(light=1, hat=1, boot=2), ["boot", "light", "hat", "sock"]),
    ("Get 2 hats, 2 coats and 4 boots.", dict(hat=2, coat=2, boot=4), ["coat", "boot", "hat", "bell"]), ("We need 5 hats. We do not need coats.", dict(hat=5), ["coat", "hat"]))]
F0[6] = box("We need 1 bell and 3 lights.", dict(bell=1, light=3), ["light", "bell", "coat"], wear=True)
def climb(text, goal, start=1, pic="cat"): return dict(toy="climb", text=text, goal=goal, start=start, pic=pic)
F1 = [climb("The cat is on floor 3.", 3), climb("Go up to floor 5!", 5), climb("A dog is on floor 4.", 4, pic="dog"), climb("Look! The smoke is on floor 6.", 6, pic="fire"), climb("The cat ran up to floor 8.", 8), climb("Can you get the kite? It is on floor 7.", 7, pic="kite"),
    climb("The fire is on the top floor. The top floor is 10.", 10, pic="fire"), climb("The bird is not on floor 5. It is on floor 9.", 9, pic="bird"), climb("A man on floor 6 needs help.", 6, pic="man"), climb("The ball is one floor below floor 8.", 7, pic="ball")]
F2 = [climb("You are on floor 3. Go up 4 more floors.", 7, 3), climb("You are on floor 2. Go up 6 more floors.", 8, 2, "fire"), climb("You are on floor 9. Go down 3 floors.", 6, 9, "dog"), climb("You are on floor 5. Go up 5 more floors.", 10, 5), climb("You are on floor 10. Go down 6 floors.", 4, 10, "bird"),
    climb("You are on floor 4. Go up 3 floors, and then 1 more.", 8, 4, "kite"), climb("You are on floor 8. The cat is 5 floors below you.", 3, 8), climb("You are on floor 1. The smoke is 8 floors above you.", 9, 1, "fire"), climb("You are on floor 7. Go up 2 floors. Then go down 4 floors.", 5, 7, "dog"), climb("You are on floor 6. Go down 5 floors. Then go up 1 floor.", 2, 6, "ball")]
def hose(text, far, each): return dict(toy="hose", text=text, far=far, each=each)
F3 = [hose("The fire is 30 feet away. Each hose is 10 feet long.", 30, 10), hose("The fire is 50 feet away. Each hose is 10 feet long.", 50, 10), hose("Each hose is 5 feet long. The fire is 20 feet away.", 20, 5), hose("The fire is 70 feet away. Each hose is 10 feet long.", 70, 10),
    hose("Each hose is 5 feet long. The fire is 35 feet away.", 35, 5), hose("The barn is 60 feet from the truck. Each hose is 10 feet long.", 60, 10), hose("Each hose is 2 feet long. That is short! The fire is 12 feet away.", 12, 2), hose("The boat is 45 feet from the truck. Each hose is 5 feet long.", 45, 5),
    hose("Each hose is 10 feet long. The fire is far away. It is 90 feet!", 90, 10), hose("The tree is 16 feet from the truck. Each hose is 2 feet long.", 16, 2)]
F4 = [tale(*a, "e_" + p) for *a, p in (
    ("There are 9 people in the shop. 5 of them get out.", "How many people are still in the shop?", 4, [4, 14, 5], "9 \u2212 5 = 4", "man"),
    ("6 fire trucks were at the station. Then 5 more came.", "How many trucks are there now?", 11, [11, 1, 10], "6 + 5 = 11", "firetruck"),
    ("We saved 8 cats and 7 dogs today.", "How many pets did we save?", 15, [15, 1, 16], "8 + 7 = 15", "cat"),
    ("There are 14 children in the class. 6 are out on the grass.", "How many children are still in the class?", 8, [8, 20, 9], "14 \u2212 6 = 8", "children"),
    ("The truck has 12 lights. 3 of them do not work.", "How many lights work?", 9, [9, 15, 8], "12 \u2212 3 = 9", "light"),
    ("Red Team has 13 people. Blue Team has 9 people.", "How many more people are on Red Team?", 4, [4, 22, 5], "13 \u2212 9 = 4", "man"),
    ("We had some water. We used 7 buckets. Now we have 8 buckets.", "How many buckets did we have at first?", 15, [15, 1, 14], "8 + 7 = 15", "bucket"),
    ("The bell rang 5 times on Monday, 5 times on Tuesday and 4 times on Friday.", "How many times did it ring?", 14, [14, 10, 9], "5 + 5 + 4 = 14", "bell"),
    ("We need 17 boots. We can find only 9.", "How many boots do we still need?", 8, [8, 26, 9], "17 \u2212 9 = 8", "boot"),
    ("16 ducks were on the road. 8 ducks went back to the pond.", "How many ducks are still on the road?", 8, [8, 24, 7], "16 \u2212 8 = 8", "duck"))]
F5 = [tale(*a, "e_" + p) for *a, p in (
    ("The bell rang, and 2 trucks went out. Each truck had 4 helpers. Then 3 more helpers came by bike.", "How many helpers came?", 11, [11, 9, 7], "4 + 4 + 3 = 11", "firetruck"),
    ("A mother duck lost 12 ducklings. We found 5 in a drain and 4 under a car.", "How many are still lost?", 3, [3, 9, 21], "12 \u2212 5 \u2212 4 = 3", "duck"),
    ("The oven at the bakery was smoking. We used 20 gallons of water, and then 15 more. There was no fire. It was burned toast!", "How many gallons did we use?", 35, [35, 5, 25], "20 + 15 = 35", "bread"),
    ("Our ladder is 40 feet long. The tree is 25 feet tall, and the cat is at the very top.", "How much longer is the ladder than the tree?", 15, [15, 65, 25], "40 \u2212 25 = 15", "ladder"),
    ("30 people were on the big wheel when it stopped. We helped 10 down. After lunch we helped 10 more.", "How many people are still up there?", 10, [10, 20, 50], "30 \u2212 10 \u2212 10 = 10", "wheel"),
    ("Smoke alarms need new batteries. We put 2 in every alarm. The school has 6 alarms.", "How many batteries did we use?", 12, [12, 8, 4], "2 + 2 + 2 + 2 + 2 + 2 = 12", "bell"),
    ("It rained all night. The water came up 6 inches, then 8 more. In the morning it went down 5 inches.", "How many inches of water are left?", 9, [9, 14, 19], "6 + 8 \u2212 5 = 9", "rain"),
    ("We washed the trucks on Saturday. There are 3 trucks, and each truck has 6 wheels. We washed every wheel.", "How many wheels did we wash?", 18, [18, 9, 12], "6 + 6 + 6 = 18", "truck"),
    ("The pumper holds 100 gallons. We used 40 on the barn and 30 on the hay.", "How many gallons are left?", 30, [30, 70, 60], "100 \u2212 40 \u2212 30 = 30", "farm"),
    ("Today 25 kids came to see the station. 13 rode in the truck. The rest slid down the pole, and so did 2 teachers!", "How many people slid down the pole?", 14, [14, 12, 15], "25 \u2212 13 + 2 = 14", "children"))]

DAYS = dict(
    bakery=[("One order", ["K.CC.5", "RF.K.3c"], B0), ("This and that", ["K.OA.2", "RF.K.4"], B1), ("Color cookies", ["1.OA.6", "RF.1.3g"], B2), ("Fill the box", ["1.OA.8", "RF.1.4a"], B3), ("Trays of ten", ["1.NBT.2", "RF.1.4a"], B4), ("Busy day", ["2.OA.1", "RF.2.3f"], B5)],
    post=[("Names and numbers", ["K.CC.3", "RF.K.3d"], M0), ("Find the house", ["K.CC.5", "RF.K.4"], M1), ("Follow the way", ["K.G.1", "RF.1.4a"], M2), ("Stamps", ["1.OA.6", "RF.1.4a"], M3), ("Number riddles", ["1.NBT.2", "RF.1.4a"], M4), ("Mail math", ["2.NBT.5", "RF.2.3f"], M5)],
    fire=[("Gear up", ["K.CC.5", "RF.K.3c"], F0), ("Up the ladder", ["K.CC.4", "RF.K.4"], F1), ("More floors", ["1.OA.5", "RF.1.4a"], F2), ("Hook up the hose", ["1.MD.2", "RF.1.4a"], F3), ("Is everybody safe?", ["1.OA.1", "RF.1.4a"], F4), ("Fire report", ["2.OA.1", "RI.1.1"], F5)])
LETTER = dict(winter="w", spring="g", summer="u", fall="a")
if __name__ == "__main__": import sys; sys.modules["town_jobs"] = sys.modules["__main__"]
import season_jobs; DAYS |= season_jobs.SEASONS
def spoken(s):
    s = re.sub(r"\d+", lambda m: word(int(m[0])).replace("-", " ") if int(m[0]) < 100 else "one hundred", s)
    return s[0].upper() + s[1:]
SAY = {}
for k, days in DAYS.items():
    for d, (_n, _s, rounds) in enumerate(days):
        assert len(rounds) == 10, (k, d, len(rounds))
        for i, r in enumerate(rounds):
            r["say"] = f"tj_{LETTER.get(k, k[0])}{d}_{i}"; SAY[r["say"]] = spoken(r["text"])
            if "ask" in r: SAY[r["say"] + "q"] = spoken(r["ask"])
if __name__ == "__main__":
    out = {k: [dict(name=n, std=s, rounds=r) for n, s, r in d] for k, d in DAYS.items()}
    (ROOT / "data/jobs.json").write_text(json.dumps(out, indent=0, ensure_ascii=False) + "\n")
    print(sum(len(d[2]) for v in DAYS.values() for d in v), "rounds,", len(SAY), "lines")
