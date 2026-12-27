"""The question bank of the Skill Check. Ten questions for every standard that can be asked on a screen, three answers each.
Every wrong answer is a mistake children really make, and its name goes into the report for grown-ups.
Skills that have to be heard or seen (counting out loud, writing, explaining) are in ASK: a grown-up asks, and says how it went."""
import json, pathlib, random, zlib
ROOT = pathlib.Path(__file__).parents[1]; BANK, SAY = {}, {}; N = 10
R = random.Random(12)
def key(t): return "ck_%08x" % zlib.crc32(t.encode())
def add(std, text, right, wrong, say=None, pic=None, draw="num", clips=None):
    """wrong: [(value, what the mistake was), ...]. text is on the screen, say is what the voice says."""
    seen = [right]; keep = []
    for w in wrong:
        v, why = w if isinstance(w, tuple) else (w, "")
        if v not in seen and not (isinstance(v, int) and v < 0): seen.append(v); keep.append((v, why))
        if len(keep) == 2: break
    if len(keep) < 2: return False
    lines = clips or [key(say or text)]
    if not clips: SAY[key(say or text)] = say or text
    q = dict(q=text, say=lines, a=[right] + [k[0] for k in keep], why=[k[1] for k in keep], draw=draw)
    if pic: q["pic"] = pic
    sig = json.dumps([q["q"], q["say"], q.get("pic"), right], sort_keys=True); L = BANK.setdefault(std, [])
    if len(L) >= N or any(o["_"] == sig for o in L): return False
    q["_"] = sig; L.append(q); return True
def fill(std, f):
    for _ in range(600):
        if len(BANK.get(std, [])) >= N: return
        f()
    assert len(BANK.get(std, [])) >= N, (std, len(BANK.get(std, [])))
ri = R.randint; pick = R.choice
ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split(); TENS = "x x twenty thirty forty fifty sixty seventy eighty ninety".split()
def w(n):
    if n < 0: return "minus " + w(-n)
    if n < 20: return ONES[n]
    if n < 100: return TENS[n // 10] + ("-" + ONES[n % 10] if n % 10 else "")
    if n < 1000: return ONES[n // 100] + " hundred" + (" " + w(n % 100) if n % 100 else "")
    return "one thousand"
flip = lambda n: int(str(n)[::-1])
NAMES = ["Mia", "Sam", "Leo", "Ana", "Ben", "Zoe"]; THINGS = [("apples", "apple"), ("shells", "shell"), ("cookies", "cookie"), ("balls", "ball"), ("fish", "fish"), ("cars", "car"), ("flowers", "daisy"), ("stars", "star")]
OFF1, OFF = "one too few", "one too many"

# ================================================================ kindergarten math
def f():
    n = ri(4, 95); add("K.CC.2", f"Start at {n}. What comes next?", n + 1, [(n - 1, "counted back"), (n + 10, "jumped by ten"), (n + 2, "skipped one")], f"Start at {w(n)}. What number comes next?")
fill("K.CC.2", f)
def f():
    n = ri(4, 10); th, p = pick(THINGS)
    if R.random() < .5: add("K.CC.4", f"One more comes. How many now?", n + 1, [(n, "did not add the new one"), (n + 2, OFF), (1, "said only the new one")], f"There are {w(n)} {th}. One more comes. How many are there now?", dict(show="dots", n=n, how="line", pic=p))
    else: add("K.CC.4", f"They all move around. How many now?", n, [(n + 1, "thinks moving makes more"), (n - 1, "thinks moving makes fewer")], f"There are {w(n)} {th}. They all move around. How many are there now?", dict(show="dots", n=n, how="scatter" if n <= 10 else "line", pic=p))
fill("K.CC.4", f)
def f():
    how = pick(["line", "array", "circle", "scatter"]); n = ri(5, 10) if how in ("scatter", "circle") else ri(7, 20); th, p = pick(THINGS); add("K.CC.5", f"How many {th}?", n, [(n - 1, "missed one"), (n + 1, "counted one twice"), (n + 2, "")], None, dict(show="dots", n=n, how=how, pic=p))
fill("K.CC.5", f)
def f():
    a = ri(2, 9); b = pick([a, a + 1, a - 1, a + 3, max(1, a - 2)]);
    if b < 1 or b > 10: return
    (t1, p1), (t2, p2) = R.sample(THINGS, 2); right = "The same" if a == b else (t1.capitalize() if a > b else t2.capitalize()); o = [t1.capitalize(), t2.capitalize(), "The same"]
    add("K.CC.6", "Which has more, or is it the same?", right, [(x, "did not match them one by one") for x in o if x != right], f"Are there more {t1}, more {t2}, or is it the same?", dict(show="groups", n=[a, b], pics=[p1, p2]), "word")
fill("K.CC.6", f)
def f():
    n = ri(3, 8); up = R.random() < .5; r = ri(n + 1, 10) if up else ri(1, n - 1); o = [x for x in range(1, 11) if (x <= n if up else x >= n)]; R.shuffle(o)
    add("K.CC.7", f"Which is {'more' if up else 'less'} than {n}?", r, [(x, "mixed up more and less" if x != n else "the same is not more or less") for x in o], f"Which number is {'greater' if up else 'less'} than {w(n)}?")
fill("K.CC.7", f)
def f():
    a, b = ri(2, 6), ri(1, 4); plus = R.random() < .5
    if plus: add("K.OA.1", "Which one fits the picture?", f"{a} + {b}", [(f"{a} - {b}", "took away instead of adding"), (f"{a} + {b + 1}", "miscounted a part"), (f"{a + b} + {b}", "used the whole as a part")], None, dict(show="frame", a=a, b=b))
    elif a > b: add("K.OA.1", "Some are crossed out. Which one fits?", f"{a} - {b}", [(f"{a} + {b}", "added instead of taking away"), (f"{a - b} - {b}", "started from what is left"), (f"{b} - {a}", "")], "Some are crossed out. Which one fits the picture?", dict(show="frame", a=a, b=-b))
fill("K.OA.1", f)
def story(std, top, lo=1):
    a, b = ri(lo + 1, top - lo), ri(lo, 9); n = pick(NAMES); th, _ = pick(THINGS)
    if R.random() < .5:
        if a + b > top: return
        t = f"{n} has {a} {th}. {n} gets {b} more. How many now?"; add(std, t, a + b, [(a - b, "took away instead of adding"), (a + b - 1, OFF1), (a + b + 1, OFF), (b, "said the last number")], f"{n} has {w(a)} {th}. {n} gets {w(b)} more. How many {th} does {n} have now?")
    else:
        if b >= a: return
        t = f"{n} has {a} {th}. {n} gives away {b}. How many are left?"; add(std, t, a - b, [(a + b, "added instead of taking away"), (a - b + 1, "counted the start number"), (b, "said the last number")], f"{n} has {w(a)} {th}. {n} gives away {w(b)}. How many are left?")
fill("K.OA.2", lambda: story("K.OA.2", 10))
def f():
    n = ri(5, 10); a = ri(1, n - 1); c = ri(1, n - 1); d = ri(1, n - 1); add("K.OA.3", f"Which one makes {n}?", f"{a} + {n - a}", [(f"{c} + {n - c + 1}", OFF), (f"{d} + {n - d - 1}" if n - d - 1 > 0 else f"{d} + {n - d + 2}", OFF1)], f"Which one makes {w(n)}?")
fill("K.OA.3", f)
def f():
    a = ri(1, 9); add("K.OA.4", f"{a} + ? = 10", 10 - a, [(a, "said the number that was there"), (11 - a, OFF), (9 - a, OFF1)], f"Here {'is' if a == 1 else 'are'} {w(a)}. How many more to make ten?", dict(show="frame", a=a, b=0))
    if len(BANK["K.OA.4"]) == 9: add("K.OA.4", "7 + ? = 10", 3, [(4, OFF), (7, "said the number that was there")], "What goes with seven to make ten?")
fill("K.OA.4", f)
def f():
    a, b = ri(0, 5), ri(1, 4)
    if R.random() < .5 and a + b <= 5: add("K.OA.5", f"{a} + {b} = ?", a + b, [(abs(a - b), "took away instead of adding"), (a + b + 1, OFF), (a + b - 1, OFF1)], f"What is {w(a)} plus {w(b)}?")
    elif a >= b: add("K.OA.5", f"{a} - {b} = ?", a - b, [(a + b, "added instead of taking away"), (a - b + 1, "counted the start number"), (b, "")], f"What is {w(a)} take away {w(b)}?")
fill("K.OA.5", f)
def f():
    n = ri(11, 19); add("K.NBT.1", f"Which one is {n}?", f"10 + {n - 10}", [(f"1 + {n - 10}", "read the 1 as one, not as ten"), (f"10 + {n - 10 + 1 if n < 19 else 8}", OFF if n < 19 else OFF1), (f"{n - 10} + 1", "read the 1 as one")], f"Which one is the same as {w(n)}?", dict(show="frame", a=10, b=n - 10) if len(BANK.get("K.NBT.1", [])) % 2 else None)
    n = ri(11, 19); add("K.NBT.1", f"10 and {n - 10} more. What number?", n, [((n - 10) * 10 + 1, "turned the digits around"), (n - 10, "forgot the ten"), (n + 1 if n < 19 else 18, OFF if n < 19 else OFF1)], f"Ten, and {w(n - 10)} more. What number is that?")
fill("K.NBT.1", f)
for t, r, a, b in (("how heavy a pumpkin is", "scale", "ruler", "thermo"), ("how long a table is", "ruler", "scale", "cup"), ("how much juice there is", "cup", "ruler", "thermo"), ("how hot the soup is", "thermo", "scale", "ruler"), ("how tall a plant is", "ruler", "cup", "scale"), ("how heavy a dog is", "scale", "cup", "ruler"), ("how cold it is outside", "thermo", "cup", "scale"), ("how much water fits in a pail", "cup", "thermo", "ruler"), ("how wide a door is", "ruler", "thermo", "cup"), ("how heavy a backpack is", "scale", "thermo", "cup")): add("K.MD.1", f"Which one tells {t}?", r, [(a, "mixed up what is measured"), (b, "mixed up what is measured")], draw="tool")
def f():
    L = R.sample(range(3, 11), 3); long = R.random() < .5; P = R.sample(["crayon", "fish", "spoon", "worm", "feather", "brush"], 3); r = L.index(max(L) if long else min(L)); add("K.MD.2", f"Which one is the {'longest' if long else 'shortest'}?", "ABC"[r], [("ABC"[i], "mixed up longer and shorter" if L[i] == (min(L) if long else max(L)) else "did not line up the ends") for i in sorted((i for i in range(3) if i != r), key=lambda i: L[i] == (min(L) if long else max(L)), reverse=True)], None, dict(show="lengths", n=L, pics=P))
fill("K.MD.2", f)
def f():
    P = R.sample(["apple", "star", "ball", "fish", "daisy", "car"], 3); C = [ri(1, 5) for _ in range(3)]; i = ri(0, 2); m = [p for p, c in zip(P, C) for _ in range(c)]; R.shuffle(m); nm = {"apple": "apples", "star": "stars", "ball": "balls", "fish": "fish", "daisy": "flowers", "car": "cars"}[P[i]]; add("K.MD.3", f"How many {nm}?", C[i], [(sum(C), "counted everything"), (C[i] + 1, "counted one twice"), (max(1, C[i] - 1), "missed one"), (C[i] + 2, "")], None, dict(show="mix", pics=m))
fill("K.MD.3", f)
WHERE = {"above": "above", "below": "below", "beside": "next to", "in": "inside", "front": "in front of", "behind": "behind"}
for i, (h, p) in enumerate((("above", "ball"), ("below", "cat"), ("beside", "dog"), ("in", "duck"), ("front", "ball"), ("behind", "cat"), ("above", "bird"), ("below", "ball"), ("beside", "frog"), ("in", "teddy"))):
    o = {"above": ["below", "beside"], "below": ["above", "beside"], "beside": ["in", "above"], "in": ["behind", "below"], "front": ["behind", "in"], "behind": ["front", "above"]}[h]; add("K.G.1", f"Where is the {p}?", WHERE[h].capitalize() + " the box", [(WHERE[x].capitalize() + " the box", f"mixed up {WHERE[h]} and {WHERE[x]}") for x in o], None, dict(show="place", how=h, pic=p), "word")
SH = [("triangle", "square", "circle"), ("square", "triangle", "hexagon"), ("rectangle", "circle", "triangle"), ("circle", "oval", "square"), ("hexagon", "square", "triangle"), ("triangle", "rhombus", "trapezoid"), ("cube", "sphere", "cone"), ("cone", "cylinder", "cube"), ("cylinder", "cone", "sphere"), ("sphere", "cube", "cylinder")]
for i, (a, b, c) in enumerate(SH): add("K.G.2", f"Find the {a}.", dict(k=a, turn=[0, .5, .4, 0, .3, 2.4, 0, 0, 0, 0][i]), [(dict(k=b, turn=.2), f"mixed up {a} and {b}"), (dict(k=c, turn=0), f"mixed up {a} and {c}")], draw="shape")
FLAT = ["circle", "square", "triangle", "rectangle", "hexagon", "oval", "trapezoid"]; SOLID = ["cube", "sphere", "cone", "cylinder", "square_pyramid", "rectangular_prism"]
def f():
    s = R.random() < .5; a, b = (SOLID, FLAT) if s else (FLAT, SOLID); r = pick(a); x = R.sample(b, 2); add("K.G.3", f"Which one is {'solid' if s else 'flat'}?", dict(k=r, turn=0), [(dict(k=y, turn=0), "mixed up flat and solid") for y in x], f"Which shape is {'solid, like a real block' if s else 'flat, like a drawing'}?", None, "shape")
fill("K.G.3", f)
SIDES = dict(triangle=3, square=4, rectangle=4, hexagon=6, pentagon=5, trapezoid=4, rhombus=4)
def f():
    k = pick(list(SIDES)); s = SIDES[k]; t = pick(["sides", "corners"]); add("K.G.4", f"How many {t}?", s, [(s + 1, "counted one twice"), (s - 1, "missed one"), (s + 2, "")], f"How many {t} does this shape have?", dict(show="shape", k=k, turn=pick([0, .4, 1.1])))
fill("K.G.4", f)
for t, r, x, y in (("two squares side by side", "rectangle", "triangle", "circle"), ("two halves of a circle", "circle", "square", "triangle"), ("two triangles that are halves of a square", "square", "circle", "hexagon"), ("four small squares, two and two", "square", "triangle", "hexagon"), ("three squares in a row", "rectangle", "square", "triangle"), ("six triangles around one point", "hexagon", "square", "circle"), ("four small triangles that make a big one", "triangle", "square", "circle"), ("two short rectangles, end to end", "rectangle", "triangle", "circle"), ("four quarter circles", "circle", "rectangle", "triangle"), ("two trapezoids, long sides together", "hexagon", "triangle", "circle")): add("K.G.6", f"Put together {t}. What do you get?", dict(k=r, turn=0), [(dict(k=x, turn=0), "could not picture the new shape"), (dict(k=y, turn=0), "could not picture the new shape")], draw="shape", pic=dict(show="parts", what=t))

# ================================================================ grade 1 math
def f():
    a, b = ri(3, 12), ri(3, 9); n = pick(NAMES); th, _ = pick(THINGS); k = ri(0, 3)
    if k == 0 and a + b <= 20: add("1.OA.1", f"{n} has {a} {th}, then gets some more. Now {n} has {a + b}. How many more?", b, [(2 * a + b, "added the two numbers"), (b + 1, "counted the start number"), (a, "said a number from the story")], f"{n} has {w(a)} {th}. Then {n} gets some more. Now {n} has {w(a + b)}. How many more did {n} get?")
    if k == 1 and a > b: add("1.OA.1", f"{n} has {a} {th}. {pick([x for x in NAMES if x != n])} has {b}. How many more does {n} have?", a - b, [(a + b, "added instead of comparing"), (a - b + 1, "counted the start number"), (a, "said the bigger number")])
    if k == 2 and a + b <= 20: add("1.OA.1", f"Some {th} are in a box. {b} more go in. Now there are {a + b}. How many were there first?", a, [(a + 2 * b, "added the two numbers"), (a + 1, OFF), (b, "said a number from the story")], f"Some {th} are in a box. {w(b).capitalize()} more go in. Now there are {w(a + b)}. How many were in the box at first?")
    if k == 3: story("1.OA.1", 20, 3)
fill("1.OA.1", f)
def f():
    a, b, c = ri(2, 8), ri(1, 7), ri(1, 7); s = a + b + c
    if s <= 20: add("1.OA.2", f"{a} + {b} + {c} = ?", s, [(a + b, "left out the last number"), (s + 1, OFF), (s - 1, OFF1)], f"What is {w(a)} plus {w(b)} plus {w(c)}?")
fill("1.OA.2", f)
def f():
    a, b = ri(3, 9), ri(2, 9)
    if a == b: return
    if R.random() < .6: add("1.OA.3", f"{a} + {b} = {a + b}.  What is {b} + {a}?", a + b, [(abs(a - b), "thinks turning it around changes it"), (a + b + 1, "counted again and slipped"), (a + b - 1, "counted again and slipped")], f"{w(a).capitalize()} plus {w(b)} is {w(a + b)}. So what is {w(b)} plus {w(a)}?")
    else:
        c = 10 - a
        if c > 0 and b != c: add("1.OA.3", f"Which is the same as {a} + {b} + {c}?", f"10 + {b}", [(f"10 + {a}", "left out the wrong number"), (f"{a} + {b}", "left out a number"), (f"10 + {c}", "")], f"Which one is the same as {w(a)} plus {w(b)} plus {w(c)}?")
fill("1.OA.3", f)
def f():
    a, b = ri(10, 18), ri(3, 9)
    if 2 < a - b < 11: add("1.OA.4", f"{a} - {b} = ?   Which one helps?", f"{b} + ? = {a}", [(f"{a} + {b} = ?", "added the two numbers"), (f"{a} + ? = {b}", "turned the parts around")], f"Which one helps you find {w(a)} take away {w(b)}?")
fill("1.OA.4", f)
def f():
    a, b = ri(5, 9), ri(2, 3); cnt = lambda s: ", ".join(str(s + i) for i in range(b)); add("1.OA.5", f"{a} + {b}: start at {a}. How do you count on?", cnt(a + 1), [(cnt(a), "counted the start number"), (cnt(a + 2), "skipped one"), (cnt(1), "started over at one")], f"To find {w(a)} plus {w(b)}, start at {w(a)}. Which counting is right?")
fill("1.OA.5", f)
def f():
    a, b = ri(2, 10), ri(2, 10); s = a + b
    if R.random() < .5: add("1.OA.6", f"{a} + {b} = ?", s, [(s - 1, OFF1), (s + 1, OFF), (abs(a - b), "took away instead of adding")], f"What is {w(a)} plus {w(b)}?")
    elif s > 9: add("1.OA.6", f"{s} - {a} = ?", b, [(b + 1, "counted the start number"), (s + a, "added instead of taking away"), (b - 1, OFF1)], f"What is {w(s)} take away {w(a)}?")
fill("1.OA.6", f)
def f():
    a, b, c = ri(2, 7), ri(1, 5), ri(1, 6); s = a + b; d = s - c
    if d < 1 or c in (a, b): return
    add("1.OA.7", "Which one is true?", pick([f"{a} + {b} = {c} + {d}", f"{s} = {a} + {b}"]), [(f"{a} + {b} = {s} + {c}", "reads = as 'the answer comes next'"), (f"{s} = {a} + {b + 1}", "did not work out both sides")])
fill("1.OA.7", f)
def f():
    a, b = ri(2, 10), ri(2, 9); s = a + b
    k = ri(0, 2)
    if k == 0: add("1.OA.8", f"{a} + ? = {s}", b, [(s + a, "added the two numbers"), (b + 1, "counted the start number"), (b - 1, OFF1)], f"{w(a).capitalize()} plus what makes {w(s)}?")
    if k == 1: add("1.OA.8", f"{s} - ? = {a}", b, [(s + a, "added the two numbers"), (a, "said a number that was there"), (b + 1, "counted the start number")], f"{w(s).capitalize()} take away what leaves {w(a)}?")
    if k == 2: add("1.OA.8", f"? - {a} = {b}", s, [(abs(a - b), "took away instead of adding"), (s - 1, OFF1), (b, "")], f"What number take away {w(a)} leaves {w(b)}?")
fill("1.OA.8", f)
def f():
    n = pick([ri(98, 118), ri(38, 97), 99, 100, 109]); back = R.random() < .35
    if back: add("1.NBT.1", f"?, {n + 1}, {n + 2}", n, [(n - 1, "counted back too far"), (n + 3, "counted on instead of back"), (n - 9, "")], f"What number comes just before {w(n + 1)}?")
    else: add("1.NBT.1", f"{n - 2}, {n - 1}, ?", n, [(n + 9, "jumped by ten"), (n - 3, "counted back"), (n + 1, "skipped one")], f"{w(n - 2).capitalize()}, {w(n - 1)}. What comes next?")
fill("1.NBT.1", f)
def f():
    t, o = ri(1, 9), ri(1, 9)
    if t == o: return
    n = t * 10 + o
    if R.random() < .5: add("1.NBT.2", "What number is this?", n, [(flip(n), "turned tens and ones around"), (t + o, "counted every piece as one"), (n + 10 if n < 90 else n - 10, "one ten off")], "What number do these blocks show?", dict(show="blocks", h=0, t=t, o=o))
    else: add("1.NBT.2", f"How many tens are in {n}?", t, [(o, "said the ones"), (n, "said the whole number"), (t + 1, "")], f"How many tens are in {w(n)}?")
fill("1.NBT.2", f)
def f(std="1.NBT.3", lo=12, hi=99):
    a = ri(lo, hi); b = pick([flip(a), a + ri(1, 8), a - ri(1, 8), a, ri(lo, hi)])
    if not lo <= b <= hi: return
    r = ">" if a > b else "<" if a < b else "="; add(std, f"{a}  ?  {b}", r, [(x, "mixed up the signs" if r != "=" and x != "=" else "did not compare every digit") for x in ([">", "<", "="] if r == "=" else ["<" if r == ">" else ">", "="])], f"Which sign goes between {w(a)} and {w(b)}?")
fill("1.NBT.3", f)
def f():
    t = ri(1, 7); a = t * 10 + ri(1, 9); b = pick([ri(2, 9), pick([10, 20, 30])]); s = a + b
    if s > 99: return
    add("1.NBT.4", f"{a} + {b} = ?", s, [(a + b * 10 if b < 10 and a + b * 10 < 130 else a + b // 10, "added tens to ones"), (s - 10 if a % 10 + b % 10 >= 10 else s + 10, "one ten off"), (s + 1, OFF)], f"What is {w(a)} plus {w(b)}?")
fill("1.NBT.4", f)
def f():
    a = ri(11, 88); up = R.random() < .5; s = a + (10 if up else -10); add("1.NBT.5", f"10 {'more' if up else 'less'} than {a}?", s, [(a + (1 if up else -1), "changed the ones, not the tens"), (a - (10 if up else -10), "mixed up more and less"), (a, "")], f"What is ten {'more' if up else 'less'} than {w(a)}?")
fill("1.NBT.5", f)
def f():
    a, b = ri(3, 9), ri(1, 8)
    if a - b >= 1: add("1.NBT.6", f"{a * 10} - {b * 10} = ?", (a - b) * 10, [(a - b, "forgot that they are tens"), ((a + b) * 10, "added instead of taking away"), ((a - b + 1) * 10, "counted the start number")], f"What is {w(a * 10)} take away {w(b * 10)}?")
fill("1.NBT.6", f)
C3 = [("red", "blue", "green"), ("green", "red", "yellow"), ("yellow", "blue", "red"), ("blue", "green", "yellow")]
for i in range(5):
    a, b, c = C3[i % 4]; long = i % 2 == 0; add("1.MD.1", f"{a.capitalize()} is longer than {b}. {b.capitalize()} is longer than {c}. Which is {'longest' if long else 'shortest'}?", (a if long else c).capitalize(), [((c if long else a).capitalize(), "mixed up longest and shortest"), (b.capitalize(), "only used the last clue")], f"The {a} string is longer than the {b} one. The {b} string is longer than the {c} one. Which one is the {'longest' if long else 'shortest'}?", None, "word")
def f():
    L = R.sample(range(3, 11), 3); P = R.sample(["crayon", "fish", "spoon", "worm", "feather", "brush"], 3); o = sorted(range(3), key=lambda i: L[i]); s = ", ".join("ABC"[i] for i in o); add("1.MD.1", "Shortest to longest?", s, [(", ".join("ABC"[i] for i in o[::-1]), "went from longest to shortest"), (", ".join("ABC"[i] for i in (o[1], o[0], o[2])), "mixed up two of them")], "Which one goes from the shortest to the longest?", dict(show="lengths", n=L, pics=P))
fill("1.MD.1", f)
def f():
    n = ri(3, 9); p = pick(["crayon", "pencil", "fish", "spoon", "worm"]); add("1.MD.2", "How many squares long?", n, [(n + 1, "counted an end twice"), (n - 1, "missed one"), (n + 2, "")], "How many squares long is it?", dict(show="tiles", n=n, pic=p))
fill("1.MD.2", f)
hm = lambda v: f"{(v // 60 - 1) % 12 + 1}:{v % 60:02d}"
def tw(v): h = w((v // 60 - 1) % 12 + 1); m = v % 60; return h + (" o'clock" if m == 0 else " oh " + w(m) if m < 10 else " " + w(m))
def f():
    v = ri(1, 23) * 30; add("1.MD.3", "What time is it?", hm(v), [(hm((v + 60) % 720), "read the next hour") if v % 60 else (hm((v % 60) * 5 + (v // 60) * 5 % 60 + 720), "mixed up the hands") if False else (hm((v + 720 - 60) % 720), "read the wrong hour"), (hm(v - 30 if v % 60 else v + 30), "mixed up o'clock and half past"), (hm((v + 60) % 720), "read the next hour")], None, dict(show="clock", v=v))
fill("1.MD.3", f)
KINDS3 = [("Dogs", "Cats", "Fish"), ("Red", "Blue", "Green"), ("Apples", "Pears", "Plums"), ("Bikes", "Cars", "Buses")]
def graph(std, how, top, names=3, scale=1):
    nm = list(pick(KINDS3)) + (["Other"] if names == 4 else []); v = R.sample(range(1, top + 1), len(nm)); i, j = R.sample(range(len(nm)), 2)
    if v[i] < v[j]: i, j = j, i
    k = ri(0, 2); P = dict(show="graph", how=how, names=nm, vals=v)
    if k == 0: add(std, f"How many {nm[i].lower()}?", v[i], [(v[j], "read the wrong row"), (v[i] + 1, "one too many"), (sum(v), "counted everything")], None, P)
    if k == 1: add(std, f"How many more {nm[i].lower()} than {nm[j].lower()}?", v[i] - v[j], [(v[i], "read one row and did not compare"), (v[i] + v[j], "added instead of comparing"), (v[i] - v[j] + 1, OFF)], None, P)
    if k == 2: add(std, "How many in all?", sum(v), [(max(v), "read only the biggest row"), (sum(v) - 1, OFF1), (sum(v) + 1, OFF)], None, P)
fill("1.MD.4", lambda: graph("1.MD.4", "tally", 8))
for t, r, a, b in (("a triangle a triangle", "3 sides and 3 corners", "It is red", "It is big"), ("a square a square", "4 sides the same, and square corners", "It stands flat", "It is blue"), ("a rectangle a rectangle", "4 sides and 4 square corners", "It is long", "It is green"), ("a circle a circle", "It is round, with no corners", "It is small", "It is yellow"), ("a hexagon a hexagon", "6 sides", "It is orange", "It points up")): add("1.G.1", f"What makes {t}?", r, [(a, "looked at the color or the way it stands"), (b, "looked at the size or the color")], draw="word")
for t, r, a, b in (("A triangle is turned upside down. What is it now?", "Still a triangle", "A diamond", "Not a shape"), ("A square is painted red. What is it now?", "Still a square", "A new shape", "A rectangle that is not a square"), ("A shape has 3 straight sides, but they do not meet. Is it a triangle?", "No, it has to be closed", "Yes, it has 3 sides", "Only if it is big"), ("A shape has 4 sides. Can it be a triangle?", "No", "Yes", "Only if it is small"), ("Which does NOT change what shape it is?", "Its color", "How many sides it has", "If it is closed")): add("1.G.1", t, r, [(a, "goes by looks, not by sides and corners"), (b, "goes by looks, not by sides and corners")], draw="word")
for t, r, x, y in (("two triangles that are halves of a rectangle", "rectangle", "circle", "hexagon"), ("a square and a rectangle, side by side", "rectangle", "triangle", "circle"), ("two half circles, flat sides together", "circle", "oval", "square"), ("three triangles, side by side", "trapezoid", "circle", "square"), ("eight cubes, two and two and two", "cube", "sphere", "cone"), ("two cubes, side by side", "rectangular_prism", "cube", "cylinder"), ("two short cylinders, one on top of the other", "cylinder", "cone", "cube"), ("two triangles that share a side", "rhombus", "circle", "hexagon"), ("four quarter circles", "circle", "square", "triangle"), ("six triangles around one point", "hexagon", "trapezoid", "circle")): add("1.G.2", f"Put together {t}. What do you get?", dict(k=r, turn=0), [(dict(k=x, turn=0), "could not picture the new shape"), (dict(k=y, turn=0), "could not picture the new shape")], draw="shape", pic=dict(show="parts", what=t))
def f(std="1.G.3", D=((2, "halves"), (4, "fourths"))):
    d, nm = pick(D); food = pick(["circle", "square"]) if d != 3 else "circle"; o = pick([x for x, _ in D if x != d] + ([3] if len(D) == 2 else []))
    if R.random() < .5: add(std, f"Which one shows {nm}?", dict(food=food, a=0, b=d, even=1), [(dict(food=food, a=0, b=d, even=0), "the parts are not equal"), (dict(food=food, a=0, b=o, even=1), "counted the parts wrong")], f"Which one is cut into {nm}?", None, "model")
    else: add(std, "What is each part called?", f"One {dict(halves='half', fourths='fourth', thirds='third')[nm]}", [(f"One {x}", "mixed up the names of the parts") for x in ("half", "third", "fourth") if x != dict(halves="half", fourths="fourth", thirds="third")[nm]], None, dict(show="model", food=food, a=1, b=d), "word")
def f1():
    f(); d = pick([2, 4]); add("1.G.3", f"Cut into {d} or {6 - d} equal parts. Which has bigger parts?" if d == 2 else "More equal parts. What happens to each part?", "2 parts" if d == 2 else "It gets smaller", [("4 parts" if d == 2 else "It gets bigger", "thinks more parts means bigger parts"), ("They are the same", "did not compare the parts")], "One pizza is cut into two equal parts. Another one is cut into four. Which one has the bigger parts?" if d == 2 else "A pizza is cut into more equal parts. What happens to each part?", None, "word")
fill("1.G.3", f1)

# ================================================================ grade 2 math
def f():
    a, b, c = ri(12, 60), ri(5, 30), ri(3, 20); n = pick(NAMES); th, _ = pick(THINGS); s = a + b - c
    if c < a and s <= 100: add("2.OA.1", f"{n} has {a} {th}, gets {b} more, then gives away {c}. How many now?", s, [(a + b, "stopped after the first step"), (a + b + c, "added every number"), (a - b - c, "took away both times") if a > b + c else (s + 10, "one ten off")], f"{n} has {w(a)} {th}. {n} gets {w(b)} more, and then gives away {w(c)}. How many {th} does {n} have now?")
fill("2.OA.1", f)
def f():
    a, b = ri(5, 10), ri(4, 10); s = a + b
    if R.random() < .5: add("2.OA.2", f"{a} + {b} = ?", s, [(s - 1, OFF1), (s + 1, OFF), (s + 2, "")], f"What is {w(a)} plus {w(b)}?")
    elif s > 11: add("2.OA.2", f"{s} - {a} = ?", b, [(b + 1, "counted the start number"), (b - 1, OFF1), (b + 2, "")], f"What is {w(s)} minus {w(a)}?")
fill("2.OA.2", f)
def f():
    odd = R.random() < .5; r = 2 * ri(2, 9) + odd; o = R.sample([x for x in range(3, 21) if x % 2 != odd], 2); add("2.OA.3", f"Which one is {'odd' if odd else 'even'}?", r, [(x, "mixed up odd and even") for x in o]) if len(BANK.get("2.OA.3", [])) < 6 else None
    n = ri(5, 15); add("2.OA.3", "Is it odd or even?", "Odd" if n % 2 else "Even", [("Even" if n % 2 else "Odd", "did not make pairs"), ("You can not tell", "")], None, dict(show="pairs", n=n), "word")
fill("2.OA.3", f)
def f():
    a, b = ri(2, 5), ri(2, 5)
    if a == b: return
    if R.random() < .5: add("2.OA.4", "Which one fits the rows?", " + ".join([str(b)] * a), [(" + ".join([str(b)] * (a + 1)), "one row too many"), (f"{a} + {b}", "added the rows and the columns")], None, dict(show="array", a=a, b=b))
    else: add("2.OA.4", "How many in all?", a * b, [(a + b, "added the rows and the columns"), (a * b - b, "missed a row"), (a * b + 1, "")], None, dict(show="array", a=a, b=b))
fill("2.OA.4", f)
def f():
    h, t, o = ri(1, 6), ri(0, 9), ri(1, 9); n = h * 100 + t * 10 + o
    if len({h, t, o}) < 3: return
    if R.random() < .55: add("2.NBT.1", "What number is this?", n, [(h * 100 + o * 10 + t, "turned tens and ones around"), (o * 100 + t * 10 + h, "turned hundreds and ones around"), (h + t + o, "counted every piece as one")], "What number do these blocks show?", dict(show="blocks", h=h, t=t, o=o))
    else: add("2.NBT.1", f"What is the {t or o} worth in {n}?" if t else f"How many hundreds in {n}?", t * 10 if t else h, [(t, "said the digit, not what it is worth"), (t * 100, "one place too high")] if t else [(o, "said the ones"), (n, "said the whole number")], f"What is the {w(t)} worth in {w(n)}?" if t else f"How many hundreds are in {w(n)}?")
fill("2.NBT.1", f)
def f():
    s = pick([5, 10, 100]); a = s * ri(1, 6 if s == 100 else 14); L = [a + s * i for i in range(4)]; add("2.NBT.2", f"{L[0]}, {L[1]}, {L[2]}, ?", L[3], [(L[2] + 1, "counted by ones"), (L[3] + s, "skipped one"), (L[2] + (10 if s != 10 else 5), "changed the size of the jump")], f"Count by {w(s) if s != 100 else 'hundred'}s. {w(L[0]).capitalize()}, {w(L[1])}, {w(L[2])}. What comes next?")
fill("2.NBT.2", f)
def f():
    h, t, o = ri(1, 9), ri(0, 9), ri(1, 9); n = h * 100 + t * 10 + o
    if R.random() < .5: add("2.NBT.3", w(n).capitalize(), n, [(h * 1000 + t * 10 + o, "wrote the hundred with all its zeros"), (h * 100 + o * 10 + t, "turned tens and ones around") if o != t else (n + 10, "one ten off")], f"Which number is {w(n)}?")
    elif t: add("2.NBT.3", f"{h * 100} + {t * 10} + {o} = ?", n, [(h * 100 + o * 10 + t, "turned tens and ones around") if o != t else (n + 10, "one ten off"), (h + t + o, "added only the digits"), (int(f"{h}0{t}{o}"), "kept a zero")], f"{w(h * 100).capitalize()}, plus {w(t * 10)}, plus {w(o)}. What number is that?")
fill("2.NBT.3", f)
fill("2.NBT.4", lambda: globals()["cmp"]("2.NBT.4", 112, 998) if "cmp" in globals() else None) if False else None
def g():
    a = ri(112, 989); x = str(a); b = pick([int(x[0] + x[2] + x[1]), int(x[2] + x[1] + x[0]), a, a + pick([-10, 10, -1, 1])])
    if not 100 < b < 1000: return
    r = ">" if a > b else "<" if a < b else "="; add("2.NBT.4", f"{a}  ?  {b}", r, [("<" if r != "<" else ">", "mixed up the signs" if r != "=" else "did not compare every digit"), ("=" if r != "=" else ">", "did not compare every digit")], f"Which sign goes between {w(a)} and {w(b)}?")
fill("2.NBT.4", g)
def f():
    a, b = ri(15, 78), ri(12, 60)
    if R.random() < .5 and a + b <= 100: add("2.NBT.5", f"{a} + {b} = ?", a + b, [(a + b - 10, "forgot the new ten") if a % 10 + b % 10 >= 10 else (a + b + 10, "one ten too many"), (a + b + 1, OFF), (abs(a - b), "took away instead of adding")], f"What is {w(a)} plus {w(b)}?")
    elif a > b + 5: add("2.NBT.5", f"{a} - {b} = ?", a - b, [((a // 10 - b // 10) * 10 + abs(a % 10 - b % 10), "took the smaller digit from the bigger one") if a % 10 < b % 10 else (a - b + 10, "one ten off"), (a - b + 10, "forgot to open a ten"), (a - b - 1, OFF1)], f"What is {w(a)} minus {w(b)}?")
fill("2.NBT.5", f)
def f():
    a = [ri(10, 35) for _ in range(4)]; s = sum(a); add("2.NBT.6", " + ".join(map(str, a)) + " = ?", s, [(s - a[-1], "left out a number"), (s - 10, "forgot the new ten"), (s + 10, "one ten too many")], "What is " + " plus ".join(map(w, a)) + "?") if s <= 130 else None
fill("2.NBT.6", f)
def f():
    a, b = ri(120, 640), ri(105, 340)
    if R.random() < .5: add("2.NBT.7", f"{a} + {b} = ?", a + b, [(a + b - 10, "forgot the new ten") if a % 10 + b % 10 >= 10 else (a + b - 100, "one hundred off") , (a + b + 100, "one hundred too many"), (a + b - 100, "forgot the new hundred")], f"What is {w(a)} plus {w(b)}?") if a + b < 1000 else None
    elif a > b + 50: add("2.NBT.7", f"{a} - {b} = ?", a - b, [(int("".join(str(abs(int(x) - int(y))) for x, y in zip(str(a), str(b)))), "took the smaller digit from the bigger one"), (a - b + 100, "forgot to open a hundred"), (a - b + 10, "forgot to open a ten")], f"What is {w(a)} minus {w(b)}?")
fill("2.NBT.7", f)
def f():
    a = ri(120, 880); d = pick([10, 100]); up = R.random() < .5; s = a + (d if up else -d); add("2.NBT.8", f"{d} {'more' if up else 'less'} than {a}?", s, [(a + (110 - d) * (1 if up else -1), "changed the wrong place"), (a - (d if up else -d), "mixed up more and less"), (a + (1 if up else -1), "changed the ones")], f"What is {'ten' if d == 10 else 'one hundred'} {'more' if up else 'less'} than {w(a)}?")
fill("2.NBT.8", f)
def f():
    a = ri(1, 7) * 10 + pick([7, 8, 9]); b = ri(12, 40); k = 10 - a % 10
    if b > k and a + b <= 100: add("2.NBT.9", f"Why is {a} + {b} the same as {a + k} + {b - k}?", f"{k} moved from {b} to {a}", [(f"{k} more {'was' if k == 1 else 'were'} added", "thinks the total changed"), ("Both have a plus sign", "looked at the signs, not the numbers")], f"Why is {w(a)} plus {w(b)} the same as {w(a + k)} plus {w(b - k)}?", None, "word")
fill("2.NBT.9", f)
def f(): n = ri(2, 11); add("2.MD.1", "How many inches long?", n, [(n + 1, "started at 1, not at 0"), (n - 1, "read the mark before the end"), (n + 2, "")], "How many inches long is it?", dict(show="ruler", n=n, pic=pick(["crayon", "fish", "spoon", "worm", "brush", "feather"])))
fill("2.MD.1", f)
for t, r, a, b in (("A rug is 6 feet long. How many inches is it?", "More than 6", "Fewer than 6", "Exactly 6"), ("A table is 36 inches long. How many feet is it?", "Fewer than 36", "More than 36", "Exactly 36"), ("You measure a wall in inches, then in feet. Which number is bigger?", "The inches", "The feet", "They are the same"), ("You measure a path in feet, then in yards. Which number is smaller?", "The yards", "The feet", "They are the same"), ("A door is 7 feet tall. How many inches is it?", "More than 7", "Fewer than 7", "Exactly 7"), ("A string is 100 centimeters. How many meters is it?", "Fewer than 100", "More than 100", "Exactly 100"), ("Why do you need more inches than feet?", "Inches are shorter", "Inches are longer", "Inches are newer"), ("You measure a bus. Which takes the fewest?", "Yards", "Feet", "Inches"), ("You measure a book. Which gives the biggest number?", "Inches", "Feet", "Yards"), ("A rope is 2 yards. How many feet is it?", "More than 2", "Fewer than 2", "Exactly 2")): add("2.MD.2", t, r, [(a, "thinks a longer unit gives a bigger number"), (b, "thinks the unit does not matter")], draw="word")
for t, r, a, b in (("a crayon", "3 inches", "3 feet", "30 feet"), ("a door", "7 feet", "7 inches", "70 feet"), ("a car", "15 feet", "15 inches", "150 feet"), ("your thumb", "2 inches", "2 feet", "20 inches"), ("a bed", "6 feet", "6 inches", "60 feet"), ("a spoon", "6 inches", "6 feet", "60 inches"), ("a bus", "40 feet", "4 feet", "40 inches"), ("a book", "10 inches", "10 feet", "1 inch"), ("a kitchen table", "5 feet", "5 inches", "50 feet"), ("a new pencil", "7 inches", "7 feet", "70 inches")): add("2.MD.3", f"About how long is {t}?", r, [(a, "mixed up inches and feet"), (b, "could not picture the length")], draw="word")
def f():
    a, b = ri(4, 11), ri(2, 9)
    if a > b: add("2.MD.4", "How much longer is A than B?", a - b, [(a, "said how long A is"), (a + b, "added instead of comparing"), (a - b + 1, OFF)], "How many inches longer is A than B?", dict(show="ruler2", n=[a, b], pics=R.sample(["crayon", "fish", "spoon", "worm", "brush"], 2)))
fill("2.MD.4", f)
def f():
    a, b = ri(18, 70), ri(9, 30); n = pick(NAMES)
    if R.random() < .5: add("2.MD.5", f"A string is {a} inches. {n} cuts off {b}. How long is it now?", a - b, [(a + b, "added instead of taking away"), (a - b + 10, "one ten off"), (b, "")], f"A string is {w(a)} inches long. {n} cuts off {w(b)} inches. How long is it now?") if a > b + 3 else None
    elif a + b <= 100: add("2.MD.5", f"{n} walks {a} feet, then {b} more. How far?", a + b, [(a - b, "took away instead of adding") if a > b else (a + b + 10, "one ten too many"), (a + b - 10, "one ten off"), (a, "")], f"{n} walks {w(a)} feet, and then {w(b)} feet more. How far is that?")
fill("2.MD.5", f)
def f():
    s = pick([1, 5, 10]); lo = s * ri(0, 4) * (2 if s > 1 else 1); k = ri(2, 8); add("2.MD.6", "What number is the arrow on?", lo + k * s, [(lo + (k + 1) * s, "one mark too far"), (lo + (k - 1) * s, "one mark too few"), (k, "counted the marks, not the numbers")], None, dict(show="line", lo=lo, step=s, at=k))
fill("2.MD.6", f)
def f():
    v = ri(1, 143) * 5
    if v % 30: add("2.MD.7", "What time is it?", hm(v), [(f"{(v % 60 // 5 - 1) % 12 + 1}:{v // 60 * 5 % 60:02d}", "mixed up the two hands"), (hm((v + 60) % 720), "read the next hour"), (hm(v + 5), "five minutes off")], None, dict(show="clock", v=v))
fill("2.MD.7", f)
def f():
    C = sorted([pick([25, 10, 10, 5, 5, 1]) for _ in range(ri(3, 5))], reverse=True); s = sum(C)
    if s <= 100 and len(set(C)) > 1: add("2.MD.8", "How many cents?", f"{s}\u00a2", [(f"{len(C)}\u00a2", "counted the coins"), (f"{s + 5}\u00a2", "mixed up a nickel and a dime"), (f"{s - 5}\u00a2", "mixed up a nickel and a dime")], "How many cents is this?", dict(show="coins", c=C))
fill("2.MD.8", f)
def f():
    lo = ri(2, 5); v = [ri(0, 4) for _ in range(5)]; i = ri(0, 4)
    if v[i] == 0 or sum(v) < 5: return
    P = dict(show="graph", how="line", names=[str(lo + k) for k in range(5)], vals=v)
    if R.random() < .5: add("2.MD.9", f"How many are {lo + i} inches long?", v[i], [(lo + i, "read the number line, not the marks"), (v[i] + 1, OFF), (sum(v), "counted everything")], f"Each X is one pencil. How many are {w(lo + i)} inches long?", P)
    else: add("2.MD.9", "How many were measured in all?", sum(v), [(5, "counted the numbers, not the marks"), (sum(v) - 1, OFF1), (max(v), "read only the tallest")], "Each X is one pencil. How many pencils were measured in all?", P)
fill("2.MD.9", f)
fill("2.MD.10", lambda: graph("2.MD.10", pick(["bar", "picture"]), 9, 4))
for t, r, a, b in (("3 straight sides", "triangle", "square", "circle"), ("5 corners", "pentagon", "hexagon", "square"), ("6 sides", "hexagon", "pentagon", "octagon"), ("4 sides, but no square corners", "rhombus", "square", "triangle"), ("6 faces that are all the same", "cube", "sphere", "cone"), ("4 square corners, 2 long sides and 2 short sides", "rectangle", "square", "triangle"), ("no corners at all", "circle", "triangle", "square"), ("only one pair of sides that run side by side", "trapezoid", "rectangle", "triangle"), ("4 sides that are all the same, and square corners", "square", "rectangle", "pentagon"), ("fewer sides than a square", "triangle", "pentagon", "hexagon")): add("2.G.1", f"Which has {t}?", dict(k=r, turn=0), [(dict(k=a, turn=0), "missed part of the clue"), (dict(k=b, turn=0), "missed the clue")], draw="shape")
def f():
    a, b = ri(2, 4), ri(2, 6); add("2.G.2", "How many squares fit?", a * b, [(a + b, "added the rows and the columns"), (a * b - 1, "missed one"), (2 * (a + b), "counted around the edge"), (a * b + 1, "")], "How many squares cover this rectangle?", dict(show="grid", a=a, b=b))
fill("2.G.2", f)
fill("2.G.3", lambda: f3())if False else None
def f3():
    d, nm, one = pick([(2, "halves", "half"), (3, "thirds", "third"), (4, "fourths", "fourth")]); food = pick(["circle", "square"]); k = ri(0, 2)
    if k == 0: add("2.G.3", f"Which one shows {nm}?", dict(food=food, a=0, b=d, even=1), [(dict(food=food, a=0, b=d, even=0), "the parts are not equal"), (dict(food=food, a=0, b=4 if d == 3 else 3, even=1), "counted the parts wrong")], f"Which one is cut into {nm}?", None, "model")
    if k == 1: add("2.G.3", "How much is colored?", f"One {one}", [(f"One {x}", "mixed up the names of the parts") for x in ("half", "third", "fourth") if x != one], None, dict(show="model", food=food, a=1, b=d), "word")
    if k == 2: add("2.G.3", f"How many {nm} make one whole?", d, [(d + 1, OFF), (d - 1 if d > 2 else 1, OFF1), (1, "")])
fill("2.G.3", f3)

# ================================================================ reading and language
def words(std, rows, text, say, why, draw="word", clips=None):
    for r in rows:
        a, *o = r[-3:]; x = r[:-3]; add(std, text.format(*x), a, [(o[0], why[0]), (o[1], why[-1])], say.format(*x) if say else None, None, draw, [c.format(*x) if isinstance(c, str) else c for c in clips] if clips else None)
words("RF.K.1d", [(a.upper(), a, b, c) for a, b, c in ("bdp", "gqj", "hnb", "mnw", "eac", "rnt", "ftj", "lit", "uvn", "qpg")], "Find little {0}", "Find the little letter {0}.", ["mixed up letters that look alike"])
words("RF.K.2a", [("cat", "hat", "cup", "dog"), ("star", "car", "sun", "ball"), ("cake", "snake", "cup", "kite"), ("bee", "tree", "bug", "bed"), ("goat", "boat", "gift", "cow"), ("moon", "spoon", "mop", "star"), ("bear", "pear", "bed", "ant"), ("fox", "box", "fish", "sock"), ("bug", "rug", "bee", "bag"), ("king", "ring", "kite", "crown")], "Which one rhymes with {0}?", "Which one rhymes with {0}?", ["heard the first sound, not the end", "did not hear the rhyme"], "pic")
def f():
    for n, L in ((1, "dog sun cake fish"), (2, "tiger pumpkin rabbit pencil"), (3, "banana elephant umbrella dinosaur butterfly")):
        for x in L.split(): add("RF.K.2b", x.capitalize() + ": how many beats?", n, [(n + 1, "counted one beat too many"), (n - 1 if n > 1 else 3, "missed a beat")], f"Clap the word {x}. How many beats does it have?")
fill("RF.K.2b", f)
words("RF.K.2c", [("c", "at", "cat", "hat", "cup"), ("d", "og", "dog", "log", "duck"), ("s", "un", "sun", "bun" if False else "run", "sock"), ("p", "ig", "pig", "wig", "pen"), ("b", "ed", "bed", "red" if False else "bread", "bug"), ("h", "en", "hen", "pen", "hat"), ("f", "ox", "fox", "box", "fish"), ("c", "an", "can", "pan", "cup"), ("n", "et", "net", "vet" if False else "jet", "nut"), ("b", "ug", "bug", "rug", "bag")], "Put the sounds together", "", ["kept the end, lost the first sound", "kept the first sound, lost the end"], "pic", ["ck_blend", "sd_{0}", "rm_{1}"])
SAY["ck_blend"] = "Put these sounds together. Which picture is it?"
words("RF.K.2d", [("sun", "sock", "ball", "hat"), ("dog", "duck", "cat", "fish"), ("moon", "mop", "star", "bed"), ("bear", "bus", "fox", "pig"), ("fish", "fan", "dog", "cup"), ("tiger", "top", "lion", "bee"), ("pig", "pen", "cow", "net"), ("hat", "horse", "cat", "sun"), ("lion", "leaf", "bear", "moon"), ("nest", "nut", "egg", "fox")], "Which starts like {0}?", "Which one starts with the same sound as {0}?", ["did not hear the first sound"], "pic")
words("RF.K.2e", [("cat", "H", "hat", "cap", "hot"), ("pig", "W", "wig", "pin", "wag"), ("dog", "L", "log", "dot", "leg"), ("sun", "R", "run", "sum", "ran"), ("hen", "P", "pen", "hem", "pan"), ("bug", "R", "rug", "bun", "rag"), ("top", "M", "mop", "tap", "map"), ("jam", "H", "ham", "jar", "him"), ("net", "J", "jet", "nut", "jot"), ("box", "F", "fox", "bop", "fix")], "{0}: change the first letter to {1}", "Take the word {0}. Change the first letter to {1}. Which word is it now?", ["changed the wrong part"])
words("RF.K.3a", [(x, x, a, b) for x, a, b in (("m", "n", "w"), ("s", "z", "f"), ("t", "d", "p"), ("b", "d", "p"), ("f", "v", "t"), ("g", "k", "j"), ("l", "r", "y"), ("n", "m", "h"), ("p", "b", "q"), ("h", "n", "f"))], "Which letter says this?", "", ["mixed up sounds that are close"], "word", ["ck_whichsays", "sd_{0}"])
SAY["ck_whichsays"] = "Which letter makes this sound?"
words("RF.K.3b", [("a", "apple", "cat", "cake", "cup"), ("e", "egg", "bed", "bee", "bad"), ("i", "igloo", "pig", "kite", "peg"), ("o", "octopus", "dog", "goat", "dig"), ("u", "umbrella", "sun", "cute", "sat"), ("a", "ant", "map", "mail", "mop"), ("e", "elephant", "pen", "peel", "pan"), ("i", "ink", "fish", "five", "fox"), ("o", "otter", "mop", "moon", "map"), ("u", "up", "bug", "blue", "bag")], "Which has the sound in {1}?", "Listen to how {1} starts. Which word has that same sound in the middle?", ["picked a long vowel", "picked another vowel"])
words("RF.K.3c", [(a, a, b, c) for a, b, c in (("the", "then", "he"), ("said", "sad", "and"), ("you", "your", "yes"), ("was", "saw", "has"), ("they", "them", "the"), ("of", "off", "on"), ("have", "had", "here"), ("what", "want", "that"), ("are", "and", "ear"), ("she", "he", "see"))], "Which word?", "Find the word: {0}.", ["mixed up words that look alike"])
words("RF.K.3d", [(a, a, b, c) for a, b, c in (("cat", "cot", "cut"), ("pin", "pan", "pen"), ("hop", "hip", "hot"), ("bed", "bad", "bid"), ("map", "mop", "mat"), ("dig", "dog", "dug"), ("sun", "sin", "run"), ("ten", "tin", "tan"), ("bug", "bag", "bud"), ("fan", "fin", "fun"))], "Which word?", "Find the word: {0}.", ["mixed up one letter"])
words("RF.K.4", [(a, b, c, d) for a, b, c, d in (("The cat is on the bed.", "cat", "dog", "car"), ("I see a red bus.", "bus", "bike", "ball"), ("A pig can run.", "pig", "hen", "pen"), ("The sun is hot.", "sun", "moon", "hat"), ("I have a big hat.", "hat", "cup", "cat"), ("The dog can dig.", "dog", "duck", "fish"), ("We sit on a log.", "log", "frog", "bed"), ("He has a net.", "net", "nut", "jet"), ("The fox is in the box.", "fox", "bear", "ox" if False else "owl"), ("She can see a bug.", "bug", "rug", "bus"))], "{0}", "Read it by yourself. Which picture goes with it?", ["read only part of it", "guessed"], "pic")
words("L.K.1b", [("something you do", *x) for x in (("run", "table", "dog"), ("jump", "tree", "cup"), ("eat", "apple", "chair"), ("sing", "bird", "song"), ("sleep", "bed", "pillow"))] + [("a thing", *x) for x in (("ball", "kick", "run"), ("shoe", "walk", "jump"), ("cake", "bake", "eat"), ("book", "read", "sing"), ("car", "drive", "go"))], "Which is {0}?", "Which word is {0}?", ["mixed up things and actions"])
words("L.K.1e", [("The bird sits ___ the tree.", "in", "of", "to"), ("The cup is ___ the table.", "on", "of", "for"), ("We walk ___ school.", "to", "on", "of"), ("This gift is ___ you.", "for", "on", "off"), ("I come ___ my house.", "from", "of", "on"), ("The dog runs ___ of the house.", "out", "to", "for"), ("I play ___ my friend.", "with", "of", "on"), ("The cat jumps ___ the bed.", "off", "of", "for"), ("The ball is ___ the box.", "in", "to", "of"), ("She sits ___ the window.", "by", "of", "for")], "{0}", "Which word fits? {0}", ["picked a little word that does not fit"])
words("L.K.2a", [("I like my dog.", "i like my dog.", "I Like My Dog."), ("The cat is big.", "the cat is big.", "the Cat is big."), ("We can run.", "we can run.", "we Can run."), ("My mom and I sing.", "My mom and i sing.", "my mom and I sing."), ("Can I play?", "Can i play?", "can I play?"), ("It is hot.", "it is hot.", "it Is hot."), ("You and I ran.", "You and i ran.", "you and i ran."), ("She has a hat.", "she has a hat.", "she has a Hat."), ("Look at me.", "look at me.", "look at Me."), ("Now I see it.", "Now i see it.", "now i see it.")], "Which one is written right?", "Which sentence is written right?", ["missed a big letter", "big letters in the wrong place"])
words("L.K.2b", [("Where is the cat", "?", ".", ","), ("I see a frog", ".", "?", ","), ("Look out", "!", "?", ","), ("Can you swim", "?", ".", "!"), ("We went home", ".", "?", ","), ("Who is there", "?", ".", ","), ("My dog is black", ".", "?", ","), ("How old are you", "?", "!", "."), ("What a big whale", "!", "?", ","), ("The bus is here", ".", "?", ",")], "{0} __", "Which mark goes at the end? {0}", ["mixed up telling and asking", "that mark does not end a sentence"], "num")
words("L.K.2d", [(a, a, b, c) for a, b, c in (("dog", "dig", "bog"), ("cat", "kat", "cet"), ("sun", "sin", "zun"), ("bed", "bad", "deb"), ("pig", "peg", "pik"), ("hat", "het", "hta"), ("mop", "map", "nop"), ("red", "rad", "rde"), ("cup", "kup", "cop"), ("ten", "tin", "tne"))], "How do you spell it?", "How do you spell {0}?", ["wrong vowel or letter", "letters mixed up"])
words("L.K.5a", [("dog", "cat", "cow", "apple", "dog", "cow"), ("apple", "banana", "pear", "shoe", "apple", "pear"), ("car", "bus", "bike", "cat", "car", "bike"), ("shirt", "hat", "sock", "cake", "shirt", "hat"), ("drum", "guitar", "flute", "fish", "drum", "flute"), ("rose", "tulip", "daisy", "truck", "rose", "tulip"), ("bird", "duck", "owl", "chair", "bird", "duck"), ("bed", "chair", "couch", "bee", "bed", "chair"), ("sun", "moon", "star", "pig", "sun", "moon"), ("fork" if False else "spoon", "cup", "pan", "dinosaur", "spoon", "cup")], "Which one does not belong?", "{0}, {1} and {2} belong together. Which picture does not belong with them?", ["did not see what the others have in common"], "pic")
words("L.K.5b", [("big", "small", "tall", "huge"), ("hot", "cold", "warm", "sun"), ("up", "down", "over", "high"), ("fast", "slow", "quick", "run"), ("happy", "sad", "glad", "smile"), ("day", "night", "sun", "noon"), ("open", "closed", "door", "wide"), ("wet", "dry", "rain", "water"), ("old", "new", "gray", "big"), ("full", "empty", "cup", "much")], "The opposite of {0}?", "What is the opposite of {0}?", ["picked a word that goes with it, not the opposite"])
words("RF.1.1a", [("The dog ran home.", "the dog ran home", "the dog Ran home."), ("I can swim.", "i can swim", "I can swim"), ("Where is my hat?", "where is my hat", "Where is my hat"), ("We like cake.", "we like cake.", "We like cake"), ("Stop that bus!", "stop that bus", "Stop that bus"), ("My cat is soft.", "my cat is soft.", "My cat is soft"), ("Do you see it?", "do you see it?", "Do you see it"), ("They play ball.", "they play ball", "they Play ball."), ("It was fun.", "it was fun.", "It was fun"), ("She read a book.", "she read a book", "She read a book")], "Which is a whole sentence?", "Which one has everything a sentence needs?", ["missed the big letter at the start", "missed the mark at the end"])
words("RF.1.2a", [("long A", "cake", "cat", "car"), ("long I", "kite", "kit", "king"), ("long O", "rope", "rock", "room"), ("short U", "tub", "tube", "tooth"), ("long E", "feet", "fed", "fern"), ("short A", "cap", "cape", "carp"), ("short I", "pin", "pine", "pen"), ("short O", "hop", "hope", "hoop"), ("long U", "cute", "cut", "cat"), ("short E", "net", "neat", "nut")], "Which has a {0}?", "Which word has a {0} sound?", ["mixed up long and short", "picked another vowel sound"])
words("RF.1.2b", [("sh", "i", "p", "ship", "sip", "shop"), ("f", "r", "o", "frog", "fog", "flag") if False else ("ch", "i", "n", "chin", "shin", "chip"), ("th", "i", "n", "thin", "tin", "then"), ("b", "oa", "t", "boat", "bat", "coat"), ("r", "ai", "n", "rain", "ran", "train"), ("sh", "ee", "p", "sheep", "ship", "sleep"), ("m", "oo", "n", "moon", "man", "spoon"), ("c", "ar", "t", "cart", "cat", "card"), ("n", "igh", "t", "night", "net", "light"), ("ch", "ee", "k", "cheek", "check", "seek"), ("f", "or", "t", "fort", "fat", "port")], "Put the sounds together", "", ["lost a sound", "changed a sound"], "word", ["ck_blendw", "sd_{0}", "sd_{1}", "sd_{2}"])
SAY["ck_blendw"] = "Put these sounds together. Which word is it?"
def f():
    for x, n in (("ship", 3), ("cat", 3), ("frog", 4), ("go", 2), ("stop", 4), ("fish", 3), ("me", 2), ("hand", 4), ("chin", 3), ("clap", 4)): add("RF.1.2d", "How many sounds?", n, [(len(x) if len(x) != n else n + 1, "counted letters, not sounds" if len(x) != n else "counted one too many"), (n - 1, "missed a sound")], f"How many sounds do you hear in the word {x}?")
fill("RF.1.2d", f)
words("RF.1.3a", [(a, a, b, c) for a, b, c in (("ship", "sip", "chip"), ("chin", "shin", "thin"), ("thumb", "tum", "shum"), ("fish", "fis", "fich"), ("much", "mush", "muck"), ("bath", "bash", "bat"), ("shop", "chop", "sop"), ("when", "wen", "then"), ("lunch", "lunsh", "lunk"), ("duck", "duch", "dush"))], "Which word?", "Which word is {0}?", ["dropped a letter of the team", "mixed up two letter teams"])
words("RF.1.3b", [(a, b, c, d) for a, b, c, d in (("crab", "crab", "cab" if False else "cat", "car"), ("frog", "frog", "fox", "dog"), ("drum", "drum", "duck", "dress"), ("sled", "sled", "sleep", "bed"), ("flag", "flag", "frog", "fan"), ("nest", "nest", "net", "nut"), ("hand", "hand", "ham", "hat"), ("lamp" if False else "tent", "tent", "ten" if False else "net", "tree"), ("clock", "clock", "lock", "sock"), ("brick", "brick", "bike", "bird"))], "{0}", "Read the word by yourself. Which picture is it?", ["read only some of the letters", "guessed from the first letter"], "pic")
words("RF.1.3c", [(a, a, b, c) for a, b, c in (("cake", "cak", "caik"), ("rain", "ran", "rane"), ("bike", "bik", "beek"), ("boat", "bot", "bout"), ("tree", "tre", "trey"), ("home", "hom", "houm"), ("play", "pla", "plaw"), ("cute", "cut", "coot"), ("team", "tem", "tame"), ("game", "gam", "gime"))], "Which word?", "Which word is {0}?", ["read it with a short vowel", "wrong vowel team"])
def f():
    for x, n in (("rabbit", 2), ("cat", 1), ("pumpkin", 2), ("umbrella", 3), ("fish", 1), ("tiger", 2), ("banana", 3), ("sunset", 2), ("dinosaur", 3), ("green", 1)): add("RF.1.3d", x, n, [(n + 1, "counted one beat too many"), (n - 1 if n > 1 else 3, "missed a beat")], "Read the word. How many beats does it have?")
fill("RF.1.3d", f)
words("RF.1.3e", [(a, b, c, d) for a, b, c, d in (("sunset", "sun + set", "suns + et", "s + unset"), ("rabbit", "rab + bit", "ra + bbit", "rabb + it"), ("napkin", "nap + kin", "na + pkin", "napk + in"), ("basket", "bas + ket", "ba + sket", "b + asket"), ("picnic", "pic + nic", "pi + cnic", "picn + ic"), ("muffin", "muf + fin", "mu + ffin", "m + uffin"), ("magnet", "mag + net", "ma + gnet", "magn + et"), ("insect", "in + sect", "ins + ect", "i + nsect"), ("cactus", "cac + tus", "ca + ctus", "cact + us"), ("puppet", "pup + pet", "pu + ppet", "p + uppet"))], "{0}: which two parts?", "Which two beats make this word?", ["cut the word in the wrong place"])
words("RF.1.3f", [("Yesterday we ___ ball.", "played", "play", "playing"), ("She is ___ now.", "jumping", "jumped", "jump"), ("I see two ___.", "cats", "cat", "cating"), ("He ___ over the log yesterday.", "jumped", "jumping", "jump"), ("They are ___ a song.", "singing", "sing", "singed"), ("We have three ___.", "boxes", "box", "boxing"), ("Last night it ___.", "rained", "raining", "rain"), ("The dog is ___.", "barking", "barked", "bark"), ("Mom ___ the car last week.", "washed", "washing", "wash"), ("I am ___ my lunch.", "eating", "eated", "eat")], "{0}", "Which word fits? {0}", ["picked the wrong ending", "left the ending off"])
words("RF.1.3g", [(a, a, b, c) for a, b, c in (("could", "cold", "cloud"), ("there", "three", "then"), ("were", "where", "wear"), ("again", "gain", "along"), ("know", "now", "knew"), ("every", "very", "ever"), ("from", "form", "for"), ("some", "same", "come"), ("walk", "wall", "work"), ("thank", "think", "than"))], "Which word?", "Find the word: {0}.", ["mixed up words that look alike"])
STORY = [("Tom has a red kite. The wind is strong. The kite goes up, up, up!", "What does Tom have?", "A kite", "A ball", "A dog"), ("Ann lost her hat. She looked under the bed. There it was!", "Where was the hat?", "Under the bed", "In the yard", "On the chair"), ("It is cold today. Ben puts on his coat and mittens.", "Why does Ben put on a coat?", "It is cold", "It is dark", "He is late"), ("The duck swims. Then it eats. Then it goes to sleep.", "What does the duck do last?", "It sleeps", "It swims", "It eats"), ("Mia plants a seed. She gives it water. A flower grows.", "What did Mia plant?", "A seed", "A tree", "A rock"), ("Sam and Dad bake bread. The kitchen smells good.", "Who bakes with Sam?", "Dad", "Mom", "Ben"), ("The bus is full. Ana has to stand.", "Why does Ana stand?", "The bus is full", "She is tall", "She is home"), ("The frog sits on a log. A fly comes by. Snap!", "What did the frog do?", "It ate the fly", "It fell asleep", "It sang"), ("Leo wakes up. He sees white snow. He gets his sled.", "What will Leo do?", "Go sledding", "Go swimming", "Go to bed"), ("Zoe has two fish. One is gold. One is blue.", "How many fish does Zoe have?", "2", "1", "3")]
for t, q, a, b, c in STORY: add("RF.1.4a", q, a, [(b, "did not find it in the text"), (c, "guessed")], "Read it by yourself. Then answer. " + q, dict(show="text", t=t), "word")
words("L.1.1c", [("One dog. Two ___.", "dogs", "dog", "doges"), ("The girls ___ home.", "run", "runs", "running"), ("The girl ___ home.", "runs", "run", "running"), ("One box. Three ___.", "boxes", "box", "boxs"), ("The bird ___.", "sings", "sing", "singing"), ("The birds ___.", "sing", "sings", "singing"), ("One dish. Four ___.", "dishes", "dish", "dishs"), ("We ___ to school.", "walk", "walks", "walking"), ("He ___ milk.", "likes", "like", "liking"), ("They ___ milk.", "like", "likes", "liking")], "{0}", "Which word fits? {0}", ["mixed up one and more than one", "that ending does not fit"])
words("L.1.1e", [("Yesterday I ___ home.", "walked", "walk", "will walk"), ("Tomorrow I ___ my friend.", "will see", "saw", "sees"), ("Now I ___ here.", "am", "was", "will be"), ("Last week we ___ cake.", "baked", "bake", "will bake"), ("Next year I ___ seven.", "will be", "was", "am"), ("Yesterday she ___ sick.", "was", "is", "will be"), ("Tomorrow he ___ ball.", "will play", "played", "plays"), ("Last night they ___.", "danced", "dance", "will dance"), ("Right now she ___ a book.", "is reading", "read", "will read"), ("Yesterday we ___ to the park.", "went", "go", "will go")], "{0}", "Which word fits? {0}", ["mixed up now, before and later"])
words("L.1.1g", [("I like apples ___ pears.", "and", "but", "because"), ("I am sad ___ I lost my hat.", "because", "but", "or"), ("Do you want milk ___ juice?", "or", "so", "but"), ("I ran fast, ___ I was late.", "but", "or", "so"), ("It rained, ___ I got wet.", "so", "or", "but"), ("I ate ___ I was hungry.", "because", "but", "or"), ("The cat is small ___ fast.", "and", "so", "because"), ("Is it a dog ___ a wolf?", "or", "and", "so"), ("I called him, ___ he did not hear me.", "but", "so", "or"), ("I was cold, ___ I got a coat.", "so", "but", "or")], "{0}", "Which word fits? {0}", ["picked a joining word with another meaning"])
words("L.1.2b", [("What time is it", "?", ".", "!"), ("We ate lunch", ".", "?", ","), ("Watch out", "!", "?", ","), ("Did you see that", "?", ".", ","), ("The train is late", ".", "?", ","), ("Hooray, we won", "!", "?", ","), ("Why is it dark", "?", ".", ","), ("She has a sister", ".", "?", ","), ("Help me", "!", "?", ","), ("Are we there yet", "?", ".", ",")], "{0} __", "Which mark goes at the end? {0}", ["mixed up telling, asking and calling out", "that mark does not end a sentence"], "num")
words("L.1.2d", [(a, a, b, c) for a, b, c in (("ship", "sip", "shep"), ("rain", "ran", "rein"), ("cake", "cak", "kake"), ("tree", "tre", "chree"), ("boat", "bot", "bote"), ("chin", "shin", "chen"), ("play", "pla", "plai"), ("night", "nit", "nite"), ("duck", "duk", "duch"), ("green", "gren", "grean"))], "How do you spell it?", "How do you spell {0}?", ["left out a letter of the team", "spelled it by ear"])
words("L.1.5b", [("a bird that swims", "duck", "owl", "fish"), ("a big cat with stripes", "tiger", "lion", "zebra"), ("a thing that keeps you dry", "umbrella", "sponge", "cup"), ("an animal with a trunk", "elephant", "whale", "horse"), ("a thing that tells time", "clock", "phone" if False else "drum", "book"), ("a fruit that is long and yellow", "banana", "lemon", "carrot"), ("an animal that carries its house", "snail", "worm", "bee"), ("a thing you wear on your foot", "shoe", "hat", "foot"), ("a cold thing to eat", "icecream", "pizza", "snowman"), ("an animal that hops and has a pouch", "kangaroo", "rabbit", "frog")], "Which is {0}?", "Which one is {0}?", ["used only part of the clue"], "pic")
words("L.1.5d", [("happy", "glad", "sad", "sleepy"), ("big", "large", "little", "round"), ("fast", "quick", "slow", "far"), ("start", "begin", "stop", "wait"), ("little", "small", "tall", "short" if False else "loud"), ("shut", "close", "open", "door"), ("mad", "angry", "calm", "sick"), ("shout", "yell", "whisper", "talk"), ("sick", "ill", "healthy", "tired"), ("noisy", "loud", "quiet", "funny")], "Which means the same as {0}?", "Which word means almost the same as {0}?", ["picked the opposite", "picked a word that only goes with it"])
words("RF.2.3a", [(a, a, b, c) for a, b, c in (("pine", "pin", "pen"), ("hope", "hop", "hoop"), ("cap", "cape", "cup"), ("cub", "cube", "cab"), ("bite", "bit", "bet"), ("mad", "made", "mud"), ("tape", "tap", "tip"), ("slid", "slide", "sled"), ("note", "not", "net"), ("kit", "kite", "cut"))], "Which word?", "Which word is {0}?", ["mixed up long and short", "wrong vowel"])
words("RF.2.3b", [(a, a, b, c) for a, b, c in (("coin", "con", "cone"), ("cloud", "clod", "clown"), ("book", "bock", "boat"), ("toy", "toe", "tie"), ("bread", "breed", "brad"), ("town", "ton", "tone"), ("soup", "sop", "soap"), ("paw", "pay", "pow"), ("night", "nit", "neat"), ("chief", "chef", "chaff"))], "Which word?", "Which word is {0}?", ["read one letter of the team", "mixed up two vowel teams"])
words("RF.2.3f", [(a, a, b, c) for a, b, c in (("because", "become", "before"), ("people", "purple", "pebble"), ("friend", "fiend", "find"), ("would", "world", "wood"), ("enough", "though", "even"), ("answer", "ankle", "another"), ("heard", "head", "heart"), ("through", "thought", "though"), ("weather", "whether", "water"), ("always", "away", "almost"))], "Which word?", "Find the word: {0}.", ["mixed up words that look alike"])
words("L.2.1b", [("foot", "feet", "foots", "feets"), ("mouse", "mice", "mouses", "mices"), ("child", "children", "childs", "childrens"), ("tooth", "teeth", "tooths", "teeths"), ("man", "men", "mans", "mens"), ("goose", "geese", "gooses", "geeses"), ("sheep", "sheep", "sheeps", "shoop"), ("leaf", "leaves", "leafs", "leave"), ("woman", "women", "womans", "womens"), ("person", "people", "peoples", "persones")], "One {0}, two...?", "One {0}. Two what?", ["only added an S", "changed it twice"])
words("L.2.4b", [("not happy", "unhappy", "rehappy", "happily"), ("read again", "reread", "unread", "reading"), ("not kind", "unkind", "rekind", "kindly"), ("tell again", "retell", "untell", "telling"), ("not fair", "unfair", "refair", "fairly"), ("fill again", "refill", "unfill", "filled"), ("open a zipper", "unzip", "rezip", "zipped"), ("build again", "rebuild", "unbuild", "building"), ("not safe", "unsafe", "resafe", "safely"), ("before school", "preschool", "unschool", "reschool")], "Which word means {0}?", "Which word means {0}?", ["mixed up two word beginnings", "looked at the end of the word"])
words("L.2.4d", [("a house for a bird", "birdhouse", "housebird", "birding"), ("a coat for the rain", "raincoat", "coatrain", "rainbow"), ("a brush for teeth", "toothbrush", "brushtooth", "toothpick"), ("a box for sand", "sandbox", "boxsand", "sandwich"), ("a ball you kick with your foot", "football", "footstep", "ballfoot"), ("a room for a bed", "bedroom", "roombed", "bedtime"), ("a man made of snow", "snowman", "mansnow", "snowball"), ("a cake in a cup", "cupcake", "cakecup", "cupboard"), ("the time to go to bed", "bedtime", "timebed", "bedroom"), ("a fish that looks like a star", "starfish", "fishstar", "starlight")], "Which word is {0}?", "Which word is {0}?", ["put the parts in the wrong order", "used only one part of the clue"])

# ================================================================ what a grown-up has to see or hear
ASK = {"K.CC.1": "Ask them to count out loud to 100 by ones, and then by tens.", "K.CC.3": "Say five numbers from 0 to 20, and have them write each one on paper.", "K.G.5": "Give them sticks, clay or a pencil. Ask for a triangle, a square and a circle.",
  "RF.K.1a": "Open a book. Ask where to start reading, and have them follow the words with a finger.", "L.K.1a": "Say ten letters, big and little, and have them write each one.", "L.K.1f": "Say a short sentence, such as The dog runs. Ask them to make it longer.", "RL.K.1": "Read a story together. Ask who it is about, and what happened.", "RL.K.3": "After a story, ask who is in it, where it is, and what the biggest thing was that happened.", "RI.K.1": "Read a book with true facts. Ask two questions about what it says.",
  "L.1.1a": "Say ten letters, big and little, and have them write each one neatly.", "L.1.1j": "Ask them to tell you about their day in one long sentence, with and, but or because.", "RL.1.1": "After a story, ask who, what, where and why.", "RL.1.2": "Ask them to tell a story again in their own words, in order.", "RL.1.3": "After a story, ask them to describe one person in it, and the place.", "RI.1.1": "Read a page of true facts. Ask two questions that the page answers.",
  "RL.2.1": "After a story, ask why something happened, and have them show you where it says so.", "RL.2.2": "Read a fable or a story with a lesson. Ask what it teaches.", "RL.2.3": "After a story, ask what somebody did about a problem.", "RL.2.5": "Ask how the story starts, what happens next, and how it ends."}
# Which answers may be heard. Words that have to be read stay silent, and so do sums.
HEAR = {"L.K.1b", "L.K.1e", "L.K.5b", "L.1.1c", "L.1.1e", "L.1.1g", "L.1.5d", "L.2.1b"}; READ_IT = ("RF.", "L.", "RL.", "RI.")
out = {}
for std, L in BANK.items():
    for q in L:
        if q["draw"] == "word" and (std in HEAR or not std.startswith(READ_IT)):
            q["hear"] = [key(x) for x in q["a"]]
            for x in q["a"]: SAY[key(x)] = x
        if q["draw"] == "pic" and std not in ("RF.K.4", "RF.1.3b"): q["hear"] = [key(x) for x in q["a"]]; SAY.update({key(x): dict(icecream="ice cream").get(x, x) for x in q["a"]})
for std, L in BANK.items():
    assert len(L) == N, (std, len(L))
    for i, q in enumerate(L): q.pop("_"); assert len(q["a"]) == 3 and len({json.dumps(x) for x in q["a"]}) == 3, (std, q); q["id"] = f"{std}/{i + 1}"
    out[std] = L
for x in list(SAY): SAY[x] = SAY[x].replace("___", "blank")
(ROOT / "data/check.json").write_text(json.dumps(dict(bank=out, ask=ASK), separators=(",", ":"), ensure_ascii=False)); (ROOT / "tools/check_say.json").write_text(json.dumps(SAY, separators=(",", ":"), ensure_ascii=False))
if __name__ == "__main__": print(len(out), "standards,", sum(map(len, out.values())), "questions,", len(ASK), "to ask,", len(SAY), "recordings")
