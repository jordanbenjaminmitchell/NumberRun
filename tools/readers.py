"""The order in which letters and sounds are taught, and little books that only use what has been taught.
Everything that asks a child to sound out a word goes by STEPS: the word slide, the cookie words, the bubbles and these books.
Usage: python3 tools/readers.py checks that every word in every book can be read at its step."""
import re
# step: the new letters, words with a picture, more words to spell. Letters that make one sound stay together, and after a colon comes the sound when they say something else.
STEPS = [
 ("c a t h n", "c-a-t h-a-t c-a-n a-n-t", "a-t t-a-n"),
 ("m p", "m-a-n m-a-p c-a-p p-a-n h-a-m", "m-a-t n-a-p t-a-p p-a-t"),
 ("o d g", "d-o-g p-o-t t-o-p m-o-p h-o-t", "d-a-d h-o-p d-o-t n-o-t g-o-t m-a-d"),
 ("i s", "p-i-g p-i-n s-a-d", "s-i-t d-i-g i-t h-i-d p-i-t"),
 ("b f", "b-a-t b-a-g b-i-b f-a-n", "b-i-g f-i-t f-o-g b-i-t f-a-t"),
 ("e r", "h-e-n p-e-n n-e-t b-e-d", "t-e-n r-e-d g-e-t r-a-n p-e-t"),
 ("u l", "s-u-n b-u-g b-u-s c-u-p m-u-g n-u-t l-o-g l-e-g l-i-p-s r-u-n t-u-b r-u-g", "f-u-n h-u-g m-u-d u-p c-u-t"),
 ("j w v x z y k qu", "v-a-n w-e-b f-o-x b-o-x j-a-m j-e-t w-i-g", "y-e-s z-i-p s-i-x w-e-t k:c-i-d"),
 ("ck ll ss", "d-u-ck:c s-o-ck:c r-o-ck:c l-o-ck:c b-e-ll:l h-i-ll:l", "b-a-ck:c p-a-ck:c k:c-i-ck:c f-e-ll:l m-e-ss:s"),
 ("sh ch", "sh-i-p f-i-sh sh-e-ll:l ch-i-ck:c", "sh-o-p w-i-sh d-i-sh ch-i-n sh-e-d"),
 ("th ng", "k:c-i-ng r-i-ng w-i-ng", "th-i-n b-a-th s-i-ng l-o-ng m-a-th"),
 ("nd nt st lk ft", "n-e-s-t t-e-n-t h-a-n-d m-i-l-k:c g-i-f-t p-a-n-t-s", "s-a-n-d j-u-m-p h-e-l-p l-o-s-t"),
 ("fr dr cr fl sl tr pl", "f-r-o-g d-r-u-m c-r-a-b f-l-a-g s-l-e-d c-l-o-ck:c t-r-u-ck:c p-l-a-n-t s-w-i-m d-r-e-ss:s b-r-u-sh b-r-i-ck:c", "s-t-o-p c-l-a-p s-l-i-d g-r-a-b"),
 ("a_e i_e", "c-a:ai-k:c-e: s-n-a:ai-k:c-e: b-i:igh-k:c-e: k:c-i:igh-t-e: s-k:c-a:ai-t-e: p-l-a:ai-n-e:", "m-a:ai-k:c-e: r-i:igh-d-e: f-i:igh-v-e: g-a:ai-m-e:"),
 ("o_e", "n-o:oa-s:z-e: b-o:oa-n-e: g-l-o:oa-b-e: r-o:oa-s:z-e:", "h-o:oa-m-e: s-t-o:oa-n-e: h-o:oa-p-e:"),
 ("ee ea", "b-ee t-r-ee sh-ee-p f-ee-t t-ee-th l-ea:ee-f s-ea:ee-l", "s-ee g-r-ee-n ea:ee-t r-ea:ee-d"),
 ("ai ay oa", "r-ai-n t-r-ai-n s-n-ai-l m-ai-l b-oa-t g-oa-t c-oa-t s-oa-p r-oa-d", "p-l-ay:ai d-ay:ai w-ai-t"),
 ("igh oo", "l-igh-t n-igh-t m-oo-n s-p-oo-n b-r-oo-m t-oo-th", "h-igh z-oo f-oo-d"),
 ("ar or er", "s-t-ar c-ar j-ar sh-ar-k:c c-or-n h-or-n f-ar-m", "f-or-k:c b-ar-n p-ar-k:c")]
# The six levels of the word slide: the first and the last step of each
BANDS = [(1, 4), (5, 8), (9, 11), (12, 13), (14, 15), (16, 19)]
def cut(s):
    parts = [(p.split(":") + [p])[:2] if ":" in p else [p, p] for p in s.split("-")]
    return dict(word="".join(p[0] for p in parts), parts=parts)
def slide():
    """Every word with a picture, by level."""
    return [[dict(cut(w), step=n) for n in range(a, b + 1) for w in STEPS[n - 1][1].split()] for a, b in BANDS]
def more(): return [[dict(cut(w), step=n) for n in range(a, b + 1) for w in STEPS[n - 1][2].split()] for a, b in BANDS]
def letters(): return [s[0].split() for s in STEPS]

# Little words that have to be known by sight, because their letters do not play fair yet
HEART = "a the i is has his to see no go he she and of go for by likes under".split()
SOUND = dict(ck="c", k="c", ll="l", ss="s", gg="g", ay="ai", ea="ee", qu="qu")
TEAMS = "igh ck ll ss sh ch th ng qu ee ea ai ay oa oo ar or er".split()
def step_of(parts):
    """The first step at which a child has learned everything in this word."""
    n = 0; w = "".join(p[0] for p in parts)
    for i, (l, s) in enumerate(parts):
        if s == "" and l == "e": k = 15 if any(p[1] == "oa" for p in parts) else 14
        else: k = next((j for j, x in enumerate(STEPS, 1) if l in x[0].split()), 99)
        n = max(n, k)
    v = [p[0] in list("aeiou") or p[0] in TEAMS and p[0][0] in "aeiou" and p[0] != "ng" for p in parts]
    first, last = v.index(True), len(v) - 1 - v[::-1].index(True)
    if first > 1: n = max(n, 13)
    # An s at the end of a word is easy to hear, any other two letters together come later
    tail = [p for p in parts[last + 1:] if p[1]]; tail = tail[:-1] if tail and tail[-1][0] == "s" and len(tail) > 1 else tail
    if len(tail) > 1 and len([p for p in parts if p[1]]) > 3: n = max(n, 12)
    return n
def sound_out(word, marks={}):
    """Cuts a word into the letters that go together. marks holds words that need help."""
    w = re.sub("[^a-z]", "", word.lower())
    if w in marks: return cut(marks[w])["parts"]
    out = []; i = 0; m = re.fullmatch(r"(.*?)([aio])([^aeiouy])e(s?)", w)
    if m: return sound_out(m[1])  + [[m[2], dict(a="ai", i="igh", o="oa")[m[2]]], [m[3], SOUND.get(m[3], m[3])], ["e", ""]] + ([["s", "s"]] if m[4] else []) if m[1] else [[m[2], dict(a="ai", i="igh", o="oa")[m[2]]], [m[3], SOUND.get(m[3], m[3])], ["e", ""]]
    while i < len(w):
        t = next((t for t in TEAMS if w.startswith(t, i)), w[i]); out.append([t, SOUND.get(t, t)]); i += len(t)
    return out
MARKS = dict(nose="n-o:oa-s:z-e:", dream="d-r-ea:ee-m", bugs="b-u-g-s:z", dogs="d-o-g-s:z", nods="n-o-d-s:z", hugs="h-u-g-s:z", runs="r-u-n-s:z", sings="s-i-ng-s:z", smells="s-m-e-ll:l-s:z", bikes="b-i:igh-k:c-e:-s", bakes="b-a:ai-k:c-e:-s", makes="m-a:ai-k:c-e:-s", rides="r-i:igh-d-e:-s:z", waves="w-a:ai-v-e:-s:z", sails="s-ai-l-s:z", zooms="z-oo-m-s:z", stars="s-t-ar-s:z", gets="g-e-t-s", tugs="t-u-g-s:z", smiles="s-m-i:igh-l-e:-s:z")
K, S = "RL.K.1", "RL.K.3"
# step, name, cover, color, pages: world, pictures [picture, across, up, tall, how it moves], words, and maybe a question with three pictures (the right one first) and its standard
R = [
 (2, "Cat Nap", "cat", "b98147",
  ("meadow", [["cat", .5, 0, 200, "sway"]], "The cat can nap.", None),
  ("meadow", [["man", .36, 0, 230, "sway"], ["map", .58, 60, 120, "sway"]], "The man has a map.", ("What does the man have?", ["map", "pan", "hat"], K)),
  ("meadow", [["man", .36, 0, 230, "sway"], ["cat", .62, 0, 160, ""]], "The man can pat the cat.", None),
  ("meadow", [["man", .36, 0, 230, "hop"], ["cat", .6, 0, 160, "shake"]], "Pat, pat, pat!", ("What does the man pat?", ["cat", "ant", "map"], K)),
  ("meadow", [["cat", .5, 0, 200, "hop"], ["map", .5, 170, 110, "hop"]], "The cat has the map!", None),
  ("meadow", [["man", .3, 0, 230, "shake"], ["cat", .72, 0, 170, "hop"], ["map", .72, 145, 100, "hop"]], "The man has no map!", ("Who has the map now?", ["cat", "man", "ant"], S))),
 (3, "Mop, Dog, Mop!", "mop", "2f5d8a",
  ("town", [["man", .4, 0, 230, "sway"], ["mop", .58, 0, 200, "sway"]], "Dad got a mop.", ("What did Dad get?", ["mop", "pot", "hat"], K)),
  ("town", [["dog", .56, 0, 170, "hop"], ["mop", .42, 0, 200, "shake"]], "The dog got the mop!", None),
  ("town", [["dog", .6, 0, 170, "hop"], ["mop", .45, 0, 200, "sway"], ["cat", .28, 0, 140, "sway"]], "The cat can hop on top.", ("Who can hop on top?", ["cat", "man", "ant"], S)),
  ("town", [["dog", .62, 0, 170, "shake"], ["mop", .46, 0, 200, "shake"], ["cat", .455, 170, 120, "shake"]], "Mop, dog, mop!", None),
  ("town", [["man", .3, 0, 230, "shake"], ["dog", .64, 0, 170, "hop"], ["cat", .82, 0, 140, "hop"]], "Dad can not mop!", None),
  ("town", [["man", .5, 0, 230, "hop"], ["pot", .5, 215, 80, "hop"], ["dog", .74, 0, 160, "hop"], ["cat", .26, 0, 140, "hop"]], "Dad has a pot on!", ("What is on Dad?", ["pot", "cat", "mop"], K))),
 (4, "The Hot Pig", "pig", "c4472d",
  ("farm", [["pig", .46, 0, 180, "sway"], ["sun", .8, 230, 100, "spin"]], "The pig is hot.", ("Who is hot?", ["pig", "dog", "cat"], K)),
  ("farm", [["mudpit", .56, -50, 230, ""], ["pig", .34, 0, 180, "shake"]], "Dig, pig, dig!", None),
  ("farm", [["mudpit", .5, -60, 260, ""], ["pig", .5, 0, 180, "sway"]], "The pig sits in the pit.", ("Who sits in the pit?", ["pig", "man", "ant"], K)),
  ("farm", [["mudpit", .5, -60, 280, ""], ["pig", .58, 0, 170, "sway"], ["dog", .34, 60, 150, "hop"]], "The dog hops in.", None),
  ("farm", [["mudpit", .5, -60, 300, ""], ["pig", .62, 0, 170, "sway"], ["dog", .44, 0, 150, "sway"], ["cat", .22, 70, 130, "hop"]], "The cat hops in.", ("Who hops in last?", ["cat", "pig", "dog"], S)),
  ("farm", [["mudpit", .5, -60, 320, ""], ["pig", .64, 0, 170, "hop"], ["dog", .48, 0, 150, "hop"], ["cat", .34, 0, 130, "hop"], ["ant", .88, 0, 60, "sway"]], "Sit in it, ant!", None)),
 (5, "The Big Bag", "bag", "4e7f4b",
  ("town", [["man", .32, 0, 230, "sway"], ["bag", .6, 0, 180, ""]], "Dad has a big bag.", ("What does Dad have?", ["bag", "pan", "fan"], K)),
  ("town", [["bag", .5, 0, 220, "shake"], ["bat", .78, 170, 100, "fly"]], "Is it a bat? No!", None),
  ("town", [["bag", .5, 0, 220, "shake"], ["fan", .78, 150, 110, "spin"]], "Is it a fan? No!", None),
  ("town", [["man", .25, 0, 230, "shake"], ["bag", .56, 0, 200, "hop"]], "The bag hops!", ("What hops?", ["bag", "fan", "man"], K)),
  ("town", [["man", .3, 0, 230, "hop"], ["bag", .56, 0, 200, "shake"]], "Dad pats the bag.", None),
  ("town", [["bag", .5, 0, 180, ""], ["cat", .5, 130, 150, "hop"], ["hat", .5, 262, 60, "hop"]], "It is a fat cat in a hat!", ("Who is in the bag?", ["cat", "bat", "pig"], S))),
 (6, "Hen in the Bed", "hen", "7a3e5d",
  ("farm", [["hen", .5, 0, 180, "hop"]], "The red hen ran and ran.", ("Who ran?", ["hen", "pig", "cat"], K)),
  ("farm", [["man", .3, 0, 230, "sway"], ["hen", .66, 0, 160, "hop"]], "The hen ran to Dad.", None),
  ("snow", [["bed", .5, 0, 220, ""], ["hen", .49, 95, 100, "shake"]], "The hen hid in the bed.", ("Where is the hen?", ["bed", "pot", "bag"], K)),
  ("snow", [["bed", .56, 0, 220, "shake"], ["man", .24, 0, 230, "shake"]], "Is it a hat? Is it a bag?", None),
  ("snow", [["bed", .52, 0, 220, "shake"], ["hen", .51, 120, 130, "hop"], ["man", .2, 0, 230, "hop"]], "No! It is a hen in the bed!", None),
  ("snow", [["man", .52, 50, 200, ""], ["bed", .5, 0, 240, ""], ["hen", .48, 105, 90, "sway"], ["heart", .6, 210, 60, "fly"]], "Dad and the hen nap in the bed.", ("Who naps with Dad?", ["hen", "dog", "ant"], S))),
 (7, "The Bug Bus", "bug", "2a7f7a",
  ("town", [["bus", .5, 0, 210, "shake"], ["bug", .48, 165, 80, "sway"]], "A bug runs the bus.", ("Who runs the bus?", ["bug", "man", "pig"], K)),
  ("town", [["bus", .6, 0, 210, ""], ["dog", .24, 0, 140, "hop"]], "The dog gets on.", None),
  ("town", [["bus", .62, 0, 210, ""], ["nut", .16, 0, 70, "hop"], ["nut", .24, 0, 70, "hop"], ["nut", .32, 0, 70, "hop"]], "Ten nuts get on.", ("What gets on?", ["nut", "cup", "egg"], K)),
  ("town", [["bus", .4, 0, 210, "shake"], ["log", .8, 0, 120, ""]], "The bus hits a log!", None),
  ("town", [["bus", .5, 0, 210, "shake"], ["nut", .3, 230, 70, "fly"], ["nut", .5, 260, 70, "fly"], ["nut", .7, 230, 70, "fly"]], "Up, up, up go the nuts!", ("What goes up?", ["nut", "bus", "log"], S)),
  ("town", [["bus", .5, 0, 210, "hop"], ["bug", .48, 175, 80, "hop"], ["dog", .82, 0, 140, "hop"]], "It is fun to run a bus!", None)),
 (8, "Six in a Box", "fox", "d9772e",
  ("meadow", [["box", .5, 0, 180, ""], ["fox", .5, 110, 140, "sway"]], "The fox sits in a box.", ("Where is the fox?", ["box", "van", "web"], K)),
  ("meadow", [["box", .5, 0, 180, "shake"], ["fox", .5, 110, 140, "hop"]], "Is the box a van? Yes!", ("What is the box now?", ["van", "bus", "jet"], S)),
  ("space", [["box", .5, 90, 160, "shake"], ["fox", .5, 190, 120, "shake"], ["star", .2, 240, 50, "spin"], ["star", .82, 210, 50, "spin"]], "Is the box a jet? Zip, zip, zip!", None),
  ("meadow", [["rain", .5, 210, 120, "sway"], ["box", .5, 0, 130, "shake"], ["fox", .74, 0, 150, "shake"]], "The box gets wet. Yuk!", None),
  ("meadow", [["fox", .62, 0, 170, "shake"], ["cat", .28, 0, 150, "hop"], ["box", .4, 0, 200, ""]], "The cat has a big, big box.", ("Who has a big box?", ["cat", "pig", "hen"], S)),
  ("meadow", [["box", .5, 0, 200, "shake"], ["fox", .48, 140, 110, "hop"], ["cat", .53, 140, 110, "hop"], ["dog", .22, 0, 130, "hop"], ["pig", .78, 0, 130, "hop"], ["hen", .9, 0, 100, "hop"], ["bug", .1, 0, 60, "hop"]], "Get in! Six can fit!", None)),
 (10, "Jack and the Sock", "jack", "4a4e8a",
  ("town", [["jack", .5, 0, 210, "hop"]], "Jack is a pup.", None),
  ("town", [["jack", .42, 0, 200, "hop"], ["sock", .64, 40, 110, "sway"]], "Jack has a red sock. Yum!", ("What does Jack have?", ["sock", "fish", "shell"], K)),
  ("farm", [["duck", .5, 0, 180, "shake"]], "Duck is mad. It is his sock!", ("Who is mad?", ["duck", "chick", "hen"], S)),
  ("farm", [["jack", .7, 0, 180, "hop"], ["sock", .84, 60, 80, "sway"], ["duck", .26, 0, 160, "hop"]], "Run, Jack, run! Jack hid in a shed.", None),
  ("farm", [["tub", .52, 0, 200, "shake"], ["jack", .52, 110, 160, "shake"], ["sock", .78, 130, 80, "fly"]], "Such bad luck! Jack fell in the tub.", ("What did Jack fall in?", ["tub", "box", "bed"], K)),
  ("farm", [["jack", .38, 0, 200, "hop"], ["duck", .6, 0, 170, "hop"], ["sock", .74, 90, 80, "sway"], ["heart", .49, 220, 60, "fly"]], "Jack hugs Duck. Duck gets his sock back.", None)),
 (11, "The King Can Sing", "king", "8a5a3a",
  ("town", [["king", .44, 0, 230, "sway"], ["ring", .66, 100, 100, "sway"]], "The king has a big ring.", ("What does the king have?", ["ring", "bell", "duck"], K)),
  ("town", [["king", .5, 0, 230, "hop"], ["bell", .24, 180, 90, "shake"], ["bell", .76, 180, 90, "shake"]], "The king can sing. Ding, dong, ding!", None),
  ("town", [["king", .28, 0, 220, "hop"], ["cat", .62, 0, 150, "shake"], ["fish", .82, 0, 100, "shake"]], "The thin cat hid. The fish hid.", ("Who hid?", ["cat", "king", "pig"], S)),
  ("town", [["king", .5, 0, 230, "shake"]], "The king sat. No song.", None),
  ("snow", [["tub", .5, 0, 190, ""], ["king", .5, 100, 190, "sway"]], "The king got in his bath.", ("Where is the king?", ["tub", "ship", "bed"], K)),
  ("snow", [["tub", .5, 0, 190, "shake"], ["king", .5, 100, 190, "hop"], ["cat", .22, 0, 150, "hop"], ["fish", .8, 40, 100, "hop"]], "The cat and the fish sing a long song!", None)),
 (13, "The Stuck Truck", "truck", "c4472d",
  ("farm", [["mudpit", .5, -50, 280, ""], ["truck", .5, 0, 190, "shake"]], "The truck is stuck in the mud.", ("What is stuck?", ["truck", "sled", "drum"], K)),
  ("farm", [["mudpit", .56, -50, 280, ""], ["truck", .56, 0, 190, ""], ["frog", .26, 0, 130, "hop"]], "The frog can help. Push, frog, push!", None),
  ("farm", [["mudpit", .5, -50, 280, ""], ["truck", .5, 0, 190, "shake"], ["frog", .24, 0, 120, "shake"], ["crab", .8, 0, 110, "sway"]], "The crab can help. Grab it, crab!", ("Who can grab?", ["crab", "frog", "duck"], S)),
  ("farm", [["mudpit", .42, -50, 280, ""], ["truck", .42, 0, 190, "shake"], ["jack", .8, 0, 160, "hop"]], "Jack the pup tugs and tugs.", None),
  ("farm", [["mudpit", .4, -50, 280, ""], ["truck", .6, 30, 190, "hop"], ["frog", .24, 0, 120, "hop"]], "Pop! Splat! Mud lands on the frog.", ("Who has mud on?", ["frog", "crab", "sheep"], S)),
  ("farm", [["truck", .5, 0, 210, "hop"], ["frog", .24, 0, 120, "hop"], ["crab", .78, 0, 110, "hop"], ["jack", .5, 160, 110, "hop"]], "Jump on the truck! Clap, clap, clap!", None)),
 (15, "Snake Bakes a Cake", "snake", "4e7f4b",
  ("candy", [["snake", .5, 0, 180, "sway"]], "Snake likes to bake.", None),
  ("candy", [["snake", .36, 0, 170, "sway"], ["cake", .64, 0, 170, ""]], "Snake makes a cake. It smells so fine!", ("What does Snake make?", ["cake", "bone", "rose"], K)),
  ("meadow", [["bike", .5, 0, 160, "shake"], ["snake", .49, 100, 130, "shake"], ["cake", .56, 100, 70, "shake"]], "Snake rides home on a bike.", ("What does Snake ride?", ["bike", "skate", "plane"], K)),
  ("meadow", [["bike", .4, 0, 160, "shake"], ["snake", .39, 100, 130, "shake"], ["@k_stone", .72, 0, 80, ""]], "Oh no! The bike hits a stone.", None),
  ("meadow", [["snake", .36, 0, 170, "shake"], ["cake", .66, 190, 120, "spin"]], "The cake is up, up, up in the sun.", ("What went up?", ["cake", "kite", "snake"], S)),
  ("meadow", [["snake", .5, 0, 190, "hop"], ["cake", .505, 172, 90, "hop"]], "Plop! It lands on his nose. Yum!", None)),
 (17, "Goat and the Boat", "goat", "57879a",
  ("sea", [["boat", .5, 0, 190, "sway"], ["goat", .5, 90, 140, "sway"]], "Goat sails his boat on the sea.", ("What does Goat sail?", ["boat", "train", "leaf"], K)),
  ("sea", [["boat", .5, 0, 190, "shake"], ["goat", .5, 90, 140, "shake"], ["rain", .5, 230, 110, "sway"]], "Rain, rain, rain! The boat has a leak.", None),
  ("sea", [["sheep", .72, 0, 160, "hop"], ["coat", .54, 30, 100, "sway"], ["boat", .24, 0, 150, "sway"]], "Sheep waits on the beach in a green coat.", ("Who waits on the beach?", ["sheep", "snail", "goat"], S)),
  ("sea", [["boat", .4, 0, 190, "sway"], ["goat", .4, 90, 140, "hop"], ["soap", .7, 0, 90, "sway"], ["sheep", .86, 0, 140, "hop"]], "Sheep has soap. Soap can plug the leak!", ("What can plug the leak?", ["soap", "feet", "mail"], K)),
  ("sea", [["boat", .5, 0, 190, "sway"], ["goat", .47, 90, 130, "hop"], ["sheep", .53, 90, 130, "hop"]], "Goat and Sheep eat and play.", None),
  ("sea night", [["boat", .5, 0, 190, "sway"], ["goat", .47, 90, 130, "sway"], ["sheep", .53, 90, 130, "sway"], ["moon", .8, 230, 80, ""]], "At the end of the day, they float and dream.", None)),
 (19, "Shark at the Farm", "shark", "2f5d8a",
  ("farm night", [["moon", .5, 200, 110, ""], ["barnhouse", .76, 0, 200, ""], ["sheep", .3, 0, 130, "sway"]], "The moon is bright at the farm.", ("What is bright?", ["moon", "car", "corn"], K)),
  ("farm night", [["car", .5, 0, 170, "shake"], ["shark", .48, 100, 130, "shake"]], "Zoom! A shark drives up in a red car.", ("Who drives up?", ["shark", "goat", "bee"], S)),
  ("farm night", [["car", .54, 0, 170, "shake"], ["shark", .52, 100, 130, "shake"], ["horn", .24, 150, 100, "shake"]], "He toots his horn. Toot, toot, toot!", None),
  ("farm night", [["sheep", .3, 0, 140, "shake"], ["goat", .5, 0, 150, "shake"], ["pig", .7, 0, 130, "shake"]], "The sheep, the goat, and the pig wake up.", None),
  ("farm night", [["shark", .36, 0, 180, "sway"], ["corn", .6, 60, 110, "sway"], ["goat", .8, 0, 150, "sway"]], "The shark needs corn for his soup.", ("What does the shark need?", ["corn", "star", "soap"], K)),
  ("farm night", [["shark", .5, 0, 180, "sway"], ["goat", .26, 0, 140, "sway"], ["sheep", .74, 0, 130, "sway"], ["star", .3, 240, 50, "spin"], ["star", .5, 270, 50, "spin"], ["star", .7, 240, 50, "spin"]], "They eat corn soup under the stars.", None))]
HEART += ["they", "so", "oh", "push", "soup", "of"]
def books():
    out = []
    for step, name, cover, tint, *pages in R:
        P = []; known = []
        for world, art, text, ask in pages:
            cuts = []
            for w in text.split():
                b = re.sub("[^a-z]", "", w.lower())
                if b in HEART: cuts.append([]); known.append(b)
                else: cuts.append(sound_out(b, MARKS))
            p = dict(world=world, art=art, kid=-1, text=text, cuts=cuts)
            if ask: p.update(ask=ask[0], answers=ask[1], std=ask[2], pics=True)
            P.append(p)
        out.append(dict(name=name, grade="K" if step < 12 else "Grade 1", cover=cover, tint=tint, skin={}, step=step, own=1, heart=sorted(set(known)), pages=P))
    return out
if __name__ == "__main__":
    bad = 0
    for n, s in enumerate(STEPS, 1):
        for w in (s[1] + " " + s[2]).split():
            c = cut(w)
            if step_of(c["parts"]) > n: print("too early:", n, w, step_of(c["parts"])); bad += 1
    for b in books():
        for p in b["pages"]:
            for w, c in zip(p["text"].split(), p["cuts"]):
                if c and step_of(c) > b["step"]: print("too hard:", b["name"], b["step"], w, c, step_of(c)); bad += 1
        print(b["step"], b["name"], "| by heart:", " ".join(b["heart"]))
    print("words", sum(len(s[1].split()) for s in STEPS), "+", sum(len(s[2].split()) for s in STEPS), "bad", bad)
