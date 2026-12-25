"""The stories for Story Theater -> data/stories.json. 24 for each of the 6 levels, each with its own checked numbers.
Usage: python3 tools/stories.py          add --print to read them all"""
import json, random, sys
from pathlib import Path
R = random.Random(2026)
# animals and things that come and go: picture, one, many, where, come, go, went, came
CROWD = [("duck", "duck", "ducks", "in the pond", "swim over", "fly away", "flew away", "swam over"), ("frog", "frog", "frogs", "on a log", "hop up", "hop away", "hopped away", "hopped up"), ("cow", "cow", "cows", "in the field", "walk in", "walk out", "walked out", "walked in"),
  ("monkey", "monkey", "monkeys", "in a tree", "climb up", "climb down", "climbed down", "climbed up"), ("bee", "bee", "bees", "on a flower", "buzz over", "buzz away", "buzzed away", "buzzed over"), ("mouse", "mouse", "mice", "in the kitchen", "sneak in", "run off", "ran off", "sneaked in"),
  ("bus", "bus", "buses", "at the station", "drive in", "drive off", "drove off", "drove in"), ("turtle", "turtle", "turtles", "on the beach", "crawl up", "crawl away", "crawled away", "crawled up"), ("sheep", "sheep", "sheep", "on the hill", "trot over", "trot home", "trotted home", "trotted over"),
  ("plane", "plane", "planes", "at the airport", "land", "take off", "took off", "landed"), ("snail", "snail", "snails", "on the wall", "slide up", "slide off", "slid off", "slid up"), ("firetruck", "fire truck", "fire trucks", "at the station", "roll in", "race out", "raced out", "rolled in")]
# things a person can have: picture, one, many, get, got, lose, lost
STUFF = [("cookie", "cookie", "cookies", "bakes", "baked", "eats", "ate"), ("balloon", "balloon", "balloons", "gets", "got", "pops", "popped"), ("shell", "shell", "shells", "finds", "found", "gives away", "gave away"), ("car", "toy car", "toy cars", "gets", "got", "gives away", "gave away"),
  ("strawberry", "strawberry", "strawberries", "picks", "picked", "eats", "ate"), ("acorn", "acorn", "acorns", "finds", "found", "drops", "dropped"), ("book", "book", "books", "borrows", "borrowed", "gives back", "gave back"), ("coin", "coin", "coins", "finds", "found", "spends", "spent"),
  ("crayon", "crayon", "crayons", "finds", "found", "loses", "lost"), ("donut", "donut", "donuts", "bakes", "baked", "gives away", "gave away"), ("star", "sticker", "stickers", "wins", "won", "gives away", "gave away"), ("gem", "gem", "gems", "digs up", "dug up", "sells", "sold")]
WHO = [("liam", "Liam", "he"), ("ezra", "Ezra", "he"), ("meadow", "Bunny", "she"), ("town", "Owl", "he"), ("snow", "Penguin", "she"), ("candy", "Bear", "he"), ("farm", "Chick", "she"), ("ocean", "Octopus", "he")]
PAIRS = [("pig", "pigs", "horse", "horses", "animals", "in the barn"), ("apple", "apples", "banana", "bananas", "pieces of fruit", "in the bowl"), ("car", "cars", "truck", "trucks", "toys", "on the rug"), ("cat", "cats", "dog", "dogs", "pets", "on the couch"), ("tulip", "tulips", "daisy", "daisies", "flowers", "in the garden"),
  ("soccer", "soccer balls", "basketball", "basketballs", "balls", "in the bin"), ("cupcake", "cupcakes", "cookie", "cookies", "treats", "on the tray"), ("bluefish", "yellow fish", "fish", "blue fish", "fish", "in the tank"), ("ladybug", "ladybugs", "butterfly", "butterflies", "bugs", "on the leaf"), ("sailboat", "sailboats", "whale", "whales", "things", "in the bay")]
TRIPLES = [("pig", "pigs", "cow", "cows", "duck", "ducks", "animals", "on the farm"), ("apple", "apples", "orange", "oranges", "strawberry", "strawberries", "pieces of fruit", "in the basket"), ("car", "cars", "bus", "buses", "train", "trains", "toys", "in the box"), ("rose", "roses", "tulip", "tulips", "sunflower", "sunflowers", "flowers", "in the vase"),
  ("cookie", "cookies", "donut", "donuts", "cupcake", "cupcakes", "treats", "on the plate"), ("bee", "bees", "ant", "ants", "snail", "snails", "bugs", "in the grass"), ("lion", "lions", "tiger", "tigers", "monkey", "monkeys", "animals", "at the zoo"), ("kite", "kites", "balloon", "balloons", "plane", "planes", "things", "in the sky")]
out = []; seen = []
one = lambda n, a, b: a if n == 1 else b
cap = lambda s: s[0].upper() + s[1:]
def are(n): return "is" if n == 1 else "are"
def s_(v, n): # "hops up" for one, "hop up" for many
    if n != 1: return v
    w = v.split(); w[0] = {"fly": "flies", "buzz": "buzzes", "race": "races", "crawl": "crawls"}.get(w[0], w[0] + "s"); return " ".join(w)
class Again(Exception): pass
def add(level, kind, text, eq, n, pics, nums, unknown, std, **more):
    if any(o["text"] == text for o in out): raise Again
    out.append(dict(level=level, kind=kind, text=text, eq=eq, n=n, pics=pics, nums=nums, unknown=unknown, std=std, **more))
def nums(lo, hi, least=2):
    """a + b = c with c between lo and hi, and no pair of numbers used again right away."""
    while True:
        c = R.randint(lo, hi); a = R.randint(least, c - least); b = c - a
        if a != b and (a, b) not in seen: seen.append((a, b)); del seen[:-7]; return a, b, c
def crowd(level, i, op, miss, lo, hi, least=2):
    p, o, m, at, come, go, went, came = CROWD[i % len(CROWD)]; a, b, c = nums(lo, hi, least); std = {1: "K.OA.2", 2: "K.OA.2", 3: "1.OA.1", 4: "1.OA.1", 5: "2.OA.1"}[level]
    if op == "+":
        t = {"c": [f"{a} {one(a, o, m)} {are(a)} {at}.", f"{b} more {s_(come, b)}.", f"How many {m} are {at} now?"], "b": [f"{a} {one(a, o, m)} {are(a)} {at}.", f"Some more {come}. Now there are {c}.", f"How many {m} {came}?"], "a": [f"Some {m} are {at}.", f"{b} more {s_(come, b)}. Now there are {c}.", f"How many {m} were there at the start?"]}[miss]
        add(level, "add", t, {"c": f"{a} + {b} = ?", "b": f"{a} + ? = {c}", "a": f"? + {b} = {c}"}[miss], dict(a=a, b=b, c=c)[miss], [p], [a, b, c], miss, std)
    else:   # c - b = a
        t = {"a": [f"{c} {m} are {at}.", f"{b} {one(b, o, m)} {s_(go, b)}.", f"How many {m} are left?"], "b": [f"{c} {m} are {at}.", f"Some {go}. Now {a} {are(a)} left.", f"How many {m} {went}?"], "c": [f"Some {m} are {at}.", f"{b} {one(b, o, m)} {s_(go, b)}. Now {a} {are(a)} left.", f"How many {m} were there at the start?"]}[miss]
        add(level, "sub", t, {"a": f"{c} - {b} = ?", "b": f"{c} - ? = {a}", "c": f"? - {b} = {a}"}[miss], dict(a=a, b=b, c=c)[miss], [p], [c, b, a], {"a": "c", "b": "b", "c": "a"}[miss], std)
def stuff(level, i, op, miss, lo, hi, least=2):
    p, o, m, get, got, lose, lost = STUFF[i % len(STUFF)]; w, name, he = WHO[i % len(WHO)]; a, b, c = nums(lo, hi, least); std = {1: "K.OA.2", 2: "K.OA.2", 3: "1.OA.1", 4: "1.OA.1", 5: "2.OA.1"}[level]; He = cap(he)
    if op == "+":
        t = {"c": [f"{name} has {a} {one(a, o, m)}.", f"{He} {get} {b} more.", f"How many {m} does {name} have now?"], "b": [f"{name} has {a} {one(a, o, m)}.", f"{He} {get} some more. Now {he} has {c}.", f"How many {m} did {name} get?"], "a": [f"{name} has some {m}.", f"{He} {get} {b} more. Now {he} has {c}.", f"How many {m} did {name} have at the start?"]}[miss]
        add(level, "add", t, {"c": f"{a} + {b} = ?", "b": f"{a} + ? = {c}", "a": f"? + {b} = {c}"}[miss], dict(a=a, b=b, c=c)[miss], [p], [a, b, c], miss, std, who=[w])
    else:
        t = {"a": [f"{name} has {c} {m}.", f"{He} {lose} {b}.", f"How many {m} does {name} have left?"], "b": [f"{name} has {c} {m}.", f"{He} {lose} some. Now {he} has {a}.", f"How many {m} are gone?"], "c": [f"{name} has some {m}.", f"{He} {lose} {b}. Now {he} has {a}.", f"How many {m} did {name} have at the start?"]}[miss]
        add(level, "sub", t, {"a": f"{c} - {b} = ?", "b": f"{c} - ? = {a}", "c": f"? - {b} = {a}"}[miss], dict(a=a, b=b, c=c)[miss], [p], [c, b, a], {"a": "c", "b": "b", "c": "a"}[miss], std, who=[w])
def part(level, i, miss, lo, hi, least=2):
    p, m, p2, m2, both, at = PAIRS[i % len(PAIRS)]; a, b, c = nums(lo, hi, least); std = {1: "K.OA.2", 2: "K.OA.2", 3: "1.OA.1", 5: "2.OA.1"}[level]
    t = [f"There are {a} {m} {at}.", f"There are {b} {m2} too.", f"How many {both} are there in all?"] if miss == "c" else [f"There are {c} {both} {at}.", f"{a} are {m}. The rest are {m2}.", f"How many are {m2}?"]
    add(level, "part", t, f"{a} + {b} = ?" if miss == "c" else f"{a} + ? = {c}", c if miss == "c" else b, [p, p2], [a, b, c], miss, std)
def split(level, i):
    p, m, p2, m2, both, at = PAIRS[i % len(PAIRS)]; c = [5, 6, 7, 8][i % 4]; a = R.randint(1, c - 1); b = c - a
    if a == b: a += 1; b -= 1
    add(level, "split", [f"There are {c} {both} {at}.", f"Some are {m} and some are {m2}.", "Which one could it be?"], f"{c} = ? + ?", c, [p, p2], [a, b, c], "both", "K.OA.3")
def comp(level, i, miss, lo, hi, least=2):
    p, o, m, *_ = STUFF[i % len(STUFF)]; (w, name, he), (w2, name2, he2) = WHO[i % 8], WHO[(i + 3) % 8]; small, d, big = nums(lo, hi, least); std = {2: "1.OA.1", 4: "1.OA.1", 5: "2.OA.1"}[level]; fewer = i // 6 % 2 == 1
    if miss == "d": t = [f"{name} has {big} {m}.", f"{name2} has {small} {one(small, o, m)}.", (f"How many fewer {m} does {name2} have than {name}?" if fewer else f"How many more {m} does {name} have than {name2}?")]; eq, n = f"{big} - {small} = ?", d
    elif miss == "big": t = [f"{name2} has {small} {one(small, o, m)}.", (f"{name2} has {d} fewer than {name}." if fewer else f"{name} has {d} more than {name2}."), f"How many {m} does {name} have?"]; eq, n = f"{small} + {d} = ?", big
    else: t = [f"{name} has {big} {m}.", (f"{name2} has {d} fewer than {name}." if fewer else f"{name} has {d} more than {name2}."), f"How many {m} does {name2} have?"]; eq, n = f"{big} - {d} = ?", small
    add(level, "comp", t, eq, n, [p], [big, small, d], miss, std, who=[w, w2])
def three(level, i):
    p, m, p2, m2, p3, m3, both, at = TRIPLES[i % len(TRIPLES)]
    while True:
        a, b, d = [R.randint(2, 9) for _ in range(3)]
        if 10 <= a + b + d <= 20 and len({a, b, d}) == 3 and (10 in (a + b, b + d, a + d) or i % 3 == 2): break
    add(level, "three", [f"There are {a} {m} {at}.", f"There are {b} {m2} and {d} {m3} too.", f"How many {both} are there in all?"], f"{a} + {b} + {d} = ?", a + b + d, [p, p2, p3], [a, b, d, a + b + d], "c", "1.OA.2")
def two(level, i):
    p, o, m, get, got, lose, lost = STUFF[i % len(STUFF)]; (w, name, he), (w2, name2, he2) = WHO[i % 8], WHO[(i + 5) % 8]; He = cap(he); how = i % 4
    while True:
        a, b, d = R.randint(12, 60), R.randint(5, 38), R.randint(4, 30)
        n = [a + b - d, a - b + d, a + b + d, a - b - d][how]
        if len({a, b, d}) == 3 and 5 <= n <= 100 and a + b <= 100 and a - b > 0 and (d % 10 == 0 or b % 10 == 0 or i % 3 == 0): break
    t = [[f"{name} has {a} {m}.", f"{He} {get} {b} more. Then {he} gives {d} to {name2}.", f"How many {m} does {name} have now?"], [f"{name} has {a} {m}.", f"{He} {lose} {b}. Then {he} {get} {d} more.", f"How many {m} does {name} have now?"],
      [f"{name} has {a} {m}. {name2} has {b}.", f"Then they both find {d} more in a box.", f"How many {m} do they have together?"], [f"There are {a} {m}.", f"{name} takes {b}. {name2} takes {d}.", f"How many {m} are left?"]][how]
    add(level, "two", t, [f"{a} + {b} - {d} = ?", f"{a} - {b} + {d} = ?", f"{a} + {b} + {d} = ?", f"{a} - {b} - {d} = ?"][how], n, [p], [a, b, d, n], ["+-", "-+", "++", "--"][how], "2.OA.1", who=[w, w2])
def go(f):
    while True:
        try: return f()
        except Again: pass
for i in range(24):
    go([lambda: crowd(1, i, "+", "c", 4, 10), lambda: stuff(1, i, "-", "a", 5, 10), lambda: part(1, i, "c", 4, 10), lambda: crowd(1, i, "-", "a", 5, 10), lambda: stuff(1, i, "+", "c", 4, 10), lambda: part(1, i + 3, "c", 5, 10)][i % 6])
for i in range(24):
    go([lambda: crowd(2, i + 2, "+", "b", 5, 10), lambda: comp(2, i, "d", 5, 10), lambda: part(2, i + 5, "b", 5, 10), lambda: split(2, i // 6 + 1), lambda: crowd(2, i, "-", "b", 5, 10), lambda: stuff(2, i, "+", "b", 6, 10)][i % 6])
for i in range(24):
    go([lambda: three(3, i // 3), lambda: stuff(3, i, "+", "b", 11, 19, 3), lambda: crowd(3, i, "-", "b", 11, 20, 3), lambda: three(3, i // 3 + 4), lambda: part(3, i, "b", 11, 20, 3), lambda: stuff(3, i, "-", "b", 11, 20, 3)][i % 6])
for i in range(24):
    go([lambda: comp(4, i, "d", 11, 20, 3), lambda: comp(4, i, "big", 11, 20, 3), lambda: crowd(4, i, "+", "a", 11, 20, 3), lambda: comp(4, i, "small", 11, 20, 3), lambda: stuff(4, i, "-", "c", 11, 20, 3), lambda: comp(4, i + 2, "small", 11, 20, 3)][i % 6])
for i in range(24):
    go([lambda: stuff(5, i, "+", "c", 35, 95, 12), lambda: comp(5, i, "d", 35, 95, 12), lambda: crowd(5, i, "-", "a", 35, 95, 12), lambda: part(5, i, "b", 35, 95, 12), lambda: comp(5, i, "small", 35, 95, 12), lambda: stuff(5, i, "+", "a", 35, 95, 12)][i % 6])
for i in range(24): go(lambda: two(6, i))
lines = []
for s in out:
    s["say"] = []
    for x in s["text"]:
        if x not in lines: lines.append(x)
        s["say"].append(lines.index(x))
if __name__ == "__main__":
    p = Path(__file__).resolve().parents[1] / "data"; p.mkdir(exist_ok=True); (p / "stories.json").write_text(json.dumps(out)); (p / "story_lines.json").write_text(json.dumps(lines, indent=0)); print(len(out), "stories", len(lines), "lines")
    if "--print" in sys.argv: [print(s["level"], s["kind"], "|", " ".join(s["text"]), "|", s["eq"], "->", s["n"]) for s in out]
