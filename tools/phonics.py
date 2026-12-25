"""Everything the reading rescues teach, level by level -> siren/data/reading.json. Run words.py first: it holds the sight words and the sentences.
Usage: python3 tools/phonics.py [--print]"""
import json, re, sys
from pathlib import Path
W = lambda s: s.split()
# ---- pictures that rhyme
RHYMES = [W(x) for x in ["cat hat bat", "dog log frog", "star car jar", "bee tree key three", "bear chair pear", "goat boat coat", "king ring wing", "rain train plane", "snail whale mail", "bed sled bread", "pie eye fly tie", "sock rock lock clock", "fan van pan can man", "kite light night", "bug mug", "bell shell", "house mouse", "moon spoon", "corn horn", "hen pen", "book hook", "seal wheel", "fox box", "snake cake", "truck duck", "peach beach", "bone phone"]]
# ---- word families, by their ending
FAMILIES = {"at": "cat hat bat sat mat", "an": "can fan man ran van", "ig": "pig big dig wig", "op": "hop top mop stop", "ug": "bug hug rug mug", "en": "hen ten pen men", "it": "sit hit bit fit", "ot": "hot pot dot not", "ed": "red bed fed sled", "un": "run sun fun bun"}
# ---- beats
BEATS = {1: "cat dog fish bus star tree truck sheep frog duck cheese horse", 2: "rabbit monkey tiger rocket pizza robot pencil carrot apple turtle lion cookie balloon guitar spider penguin zebra lemon mailbox rainbow", 3: "elephant banana butterfly strawberry octopus umbrella dinosaur kangaroo tomato ladybug pineapple broccoli"}
# ---- the vowel in the middle
SHORT = dict(a="cat hat bat can pan fan van man", e="bed web net pen hen leg", i="pig", o="dog fox box log", u="bug mug nut bus cup sun")
VOWELS = dict(a=("cat hat bat can hand flag crab", "cake rain train snake plane whale skate"), e=("bed web net pen hen leg sled", "bee tree key seal leaf sheep queen"), i=("pig fish ship chick lips", "kite bike light pie tie eye night"), o=("dog fox box frog sock lock clock", "boat goat coat bone nose road phone"), u=("bug mug duck sun cup drum truck", "cube flute moon spoon broom"))
# ---- two or more letters, one sound: word -> (before, letters, after)
DIGRAPHS = "sh:ship sh:shell sh:sheep sh:shoe sh:shark sh:shirt fi:sh: bru:sh: ch:chick ch:chair ch:cherry ch:cheese pea:ch: bea:ch: wh:whale wh:wheel th:three too:th: tee:th: ph:phone ri:ng: ki:ng: wi:ng: clo:ck: lo:ck: du:ck: tru:ck: so:ck: ro:ck:"
TEAMS = "r:ai:n tr:ai:n sn:ai:l m:ai:l b:ee: tr:ee: sh:ee:p ch:ee:se wh:ee:l qu:ee:n t:ee:th b:oa:t g:oa:t c:oa:t r:oa:d s:oa:p m:oo:n sp:oo:n br:oo:m t:oo:th c:ar: st:ar: j:ar: sh:ar:k c:or:n h:or:n b:ir:d sh:ir:t l:igh:t n:igh:t l:ea:f p:ea:s s:ea:l p:ea:ch b:ea:ch"
def cut(s):
    out = []
    for q in s.split():
        p = q.split(":")
        if len(p) == 2: p = ["", p[0], p[1][len(p[0]):]]
        out.append(dict(word="".join(p), before=p[0], gap=p[1], after=p[2]))
    return out
# ---- building words
CVC = W("cat dog pig hen bed sun bus fox box hat bat net pen van can pan web log mug bug cup leg fan man jar key")[:24]
CHAINS = [W(x) for x in ["cat hat hot pot", "pig big bag bug", "sun run ran fan", "bed red rid hid", "ten pen pan can", "log dog dig big", "hop top tap map", "mug hug hut hat", "sit hit hat cat", "cup cap map mop", "net pet pen hen", "bus bug bag big", "man can cat cut", "fox box bop hop"]]
CHUNKS = [q.split("-") for q in W("sh-i-p f-i-sh d-u-ck t-r-u-ck c-l-o-ck s-l-e-d d-r-u-m c-r-a-b f-l-a-g sh-e-ll b-r-u-sh p-l-a-n-t f-r-o-g ch-i-ck r-o-ck l-o-ck r-i-ng w-i-ng s-n-a-ck s-t-o-p")]
SILENT = W("cake snake bike kite nose bone cube flute skate plane globe")
PARTS = [q.split("-") for q in W("rab-bit pen-cil rock-et mon-key tur-tle sun-flower rain-bow car-rot spi-der pop-corn cup-cake ro-bot pan-cake snow-man mail-box foot-ball mag-net le-mon")]
# ---- endings
VERBS = W("jump walk play help look wash paint cook climb talk kick pull")
MORE_THAN_ONE = [["foot", "feet"], ["mouse", "mice"], ["tooth", "teeth"], ["child", "children"], ["man", "men"], ["cat", "cats"], ["box", "boxes"], ["bus", "buses"], ["leaf", "leaves"], ["dog", "dogs"], ["goose", "geese"], ["woman", "women"]]
# ---- what words mean
GROUPS = [["animals", "Only animals ride this bus!", W("cat dog fish frog bear lion tiger zebra monkey horse goat snake")], ["food", "This bus is just for food!", W("pizza apple bread cheese carrot cookie banana corn cake lemon pancake tomato")], ["clothes", "Only things you wear ride this bus!", W("hat coat shirt dress pants shoe boot sock vest crown")],
  ["things that go", "Only things that go ride this bus!", W("car truck train plane boat bike rocket taxi firetruck sled")], ["things that make music", "Only things that make music ride this bus!", W("drum guitar horn flute bell")], ["things in the sky", "Only things in the sky ride this bus!", W("sun moon star rainbow plane bird kite")], ["things with wheels", "Only things with wheels ride this bus!", W("car bus truck bike taxi skateboard firetruck van")], ["parts of the body", "Only parts of the body ride this bus!", W("nose eye foot leg hand lips tooth")]]
OPPOSITES = [q.split("-") for q in W("big-little hot-cold up-down happy-sad day-night fast-slow in-out stop-go old-new over-under full-empty wet-dry push-pull first-last long-short black-white asleep-awake open-closed loud-quiet hard-soft")]
RIDDLES = [["I swim, and I say quack.", "duck", "fish dog"], ["I have a very long nose.", "elephant", "mouse turtle"], ["I hop, and I have long ears.", "rabbit", "frog cat"], ["I carry my house on my back.", "turtle", "bird dog"], ["You open me when it rains.", "umbrella", "book door"], ["I am cold, and I have a carrot nose.", "snowman", "penguin rabbit"], ["I spin a web.", "spider", "bee ant"], ["I wake you up in the morning.", "clock", "bed moon"],
  ["You wear me on your foot.", "shoe", "hat shirt"], ["I shine at night.", "moon", "sun cake"], ["I have eight arms, and I live in the sea.", "octopus", "crab spider"], ["You bounce me and throw me.", "basketball", "egg drum"], ["I am yellow, and I am very sour.", "lemon", "banana sun"], ["I keep food cold when it is full of ice.", "cube", "fire cup"], ["I help you see in the dark.", "light", "watch bell"], ["I have a mane, and I roar.", "lion", "horse sheep"],
  ["You put letters in me.", "mailbox", "taxi book"], ["I put out fires.", "firetruck", "bus boat"], ["I am long, and I have no legs.", "snake", "dog lion"], ["You tell time with me.", "watch", "ring phone"], ["I jump, and my baby rides in my pocket.", "kangaroo", "monkey rabbit"], ["I fly at night, and I say hoo.", "owl", "duck plane"], ["You brush your teeth with me.", "toothbrush", "pencil spoon"], ["I pop when I get hot.", "popcorn", "ball corn"]]
RIDDLES = [r for r in RIDDLES if r[1] != "cube"]
COMPOUNDS = [q.split("-") for q in W("sun-flower rain-bow snow-man cup-cake foot-ball pan-cake fire-truck sea-shell mail-box butter-fly lady-bug tooth-brush pop-corn star-fish moon-light eye-ball dog-house tree-house")]
FIXES = [["not happy", "unhappy", "happy"], ["not safe", "unsafe", "safe"], ["not kind", "unkind", "kind"], ["not fair", "unfair", "fair"], ["not able", "unable", "able"], ["not lucky", "unlucky", "lucky"], ["not locked", "unlocked", "locked"], ["read again", "reread", "read"], ["paint again", "repaint", "paint"], ["fill again", "refill", "fill"], ["tell again", "retell", "tell"], ["build again", "rebuild", "build"], ["use again", "reuse", "use"], ["play again", "replay", "play"], ["heat again", "reheat", "heat"]]
# ---- little stories: sentences, question, right answer, two others. A picture is used when there is one for all three.
WHO = [("Liam has a pet frog. It hops into his hat!", "What pet does Liam have?", "frog", "cat dog"), ("Ezra sees a big truck. It is stuck in the mud.", "What is stuck?", "truck", "boat bus"), ("A duck is on the bed. It wants to sleep!", "Who is on the bed?", "duck", "pig bear"), ("Mom made a hot pizza. The dog ate it!", "Who ate the pizza?", "dog", "mouse cow"), ("Liam and Ezra play ball. The ball lands on a goat.", "Who did the ball hit?", "goat", "horse cat"), ("The bus has a flat tire. A monkey fixes it.", "Who fixes the bus?", "monkey", "robot lion"),
  ("A robot bakes a cake. It puts a sock on top!", "What is on top of the cake?", "sock", "star egg"), ("The bear can not find her key. A bird has it.", "Who has the key?", "bird", "fox bear"), ("Ezra gets a gift. A turtle is inside!", "What is in the gift?", "turtle", "drum shoe"), ("The pig rides a bike. He rings the bell.", "What does the pig ride?", "bike", "train horse"), ("The queen has a cold. She drinks hot tea in the tent.", "Who has a cold?", "queen", "king baby"), ("Liam sees a snake. Oh, it is just a sock!", "What did Liam really see?", "sock", "snake worm")]
WHY = [("It is raining. Liam has no coat. He runs to the bus.", "Why does Liam run?", "It is raining.", "He is late.|He sees a dog."), ("The baby is crying. Ezra gives her a teddy bear. Now she smiles.", "What made the baby smile?", "a teddy bear", "a cookie|a song"), ("The cat is up in the tree. The firetruck comes with a ladder. The cat is safe!", "Where was the cat?", "in the tree", "on the truck|under the bed"), ("Penguin wants to go to the beach. She packs a hat. It is too hot, so she goes home.", "Why did Penguin go home?", "It was too hot.", "She lost her hat.|It was dark."),
  ("The lion lost his voice. He can not roar. He drinks some warm tea.", "What is the lion's problem?", "He can not roar.", "He is hungry.|He is lost."), ("Ezra plants a seed. He gives it water. Soon a flower grows.", "What did the seed need?", "water", "a hat|a book"), ("The bus will not start. A mouse is in the engine! The mouse hops out.", "Why did the bus not start?", "A mouse was in it.", "It had no gas.|It was too full."), ("Liam makes a boat out of a box. He puts it in the tub. It gets soft and sinks.", "Why did the boat sink?", "The box got wet.", "It hit a rock.|A duck sat on it."),
  ("The king wants a cake. The cook has no eggs. A hen helps!", "How does the hen help?", "She gives eggs.", "She eats cake.|She sings."), ("It is dark. The owl wakes up. The rabbit goes to bed.", "When does the owl wake up?", "at night", "at noon|after lunch"), ("Two dogs want one bone. They pull and pull. The bone breaks, and they each get half.", "What did the dogs want?", "the bone", "a ball|a bed"), ("The snowman wants to see summer. The sun comes out. Now he is a puddle!", "What happened to the snowman?", "He melted.", "He ran away.|He grew big.")]
ORDER = [("Ezra puts on his socks. Then he puts on his boots. Last, he jumps in a puddle!", "What did he do first?", "put on his socks", "put on his boots|jumped in a puddle"), ("Liam mixes the eggs. Next, he bakes the cake. At the end, he eats it all.", "What did he do last?", "ate the cake", "baked the cake|mixed the eggs"), ("First, the bell rings. Next, the truck races out. Then the fire is gone.", "What happened first?", "The bell rang.", "The truck raced out.|The fire was gone."), ("The egg cracks. A chick peeks out. Then it says peep!", "What happened after the egg cracked?", "A chick peeked out.", "It said peep.|It went to sleep."),
  ("A frog sits on a log. The log rolls. Splash! The frog swims away.", "What happened last?", "The frog swam away.", "The log rolled.|The frog sat down."), ("Mom gets the mail. She opens a big box. A clown pops out!", "What did Mom do first?", "got the mail", "opened the box|met a clown"), ("The bee looks for a flower. She finds a rose. She takes the sweet juice home.", "What did the bee find?", "a rose", "her home|a tree"), ("The pirates dig a hole. They find a chest. It is full of socks!", "What did they do before they found the chest?", "dug a hole", "put on socks|sailed home"),
  ("Liam washes the car. Then a bird flies over. Oh no! He washes it again.", "Why did he wash it again?", "The bird made a mess.", "He likes soap.|It rained."), ("The train stops. The people get on. The whistle blows, and off they go.", "What happened after the people got on?", "The whistle blew.", "The train stopped.|They went to bed."), ("Ezra builds a tall tower. The cat walks by. Crash! Ezra laughs and builds a new one.", "What did Ezra do at the end?", "built a new one", "cried|fed the cat"), ("The moon comes up. The wolf howls. All the lights turn on. Then they howl too!", "What happened after the wolf howled?", "The lights turned on.", "The moon came up.|The wolf slept.")]
def story(q):
    lines = re.findall(r"[^.!?]+[.!?]", q[0]); o = q[3].split("|") if "|" in q[3] else q[3].split()
    return dict(lines=[x.strip() for x in lines], ask=q[1], right=q[2], wrong=o)
DATA = dict(rhymes=RHYMES, families={k: W(v) for k, v in FAMILIES.items()}, beats={str(k): W(v) for k, v in BEATS.items()}, short={k: W(v) for k, v in SHORT.items()}, vowels={k: [W(a), W(b)] for k, (a, b) in VOWELS.items()}, digraphs=cut(DIGRAPHS), teams=cut(TEAMS), cvc=CVC, chains=CHAINS, chunks=CHUNKS, silent=SILENT, parts=PARTS,
  verbs=VERBS, plurals=MORE_THAN_ONE, groups=[dict(name=a, say=b, words=c) for a, b, c in GROUPS], opposites=OPPOSITES, riddles=[dict(text=a, right=b, wrong=W(c)) for a, b, c in RIDDLES], compounds=COMPOUNDS, fixes=FIXES, who=[story(q) for q in WHO], why=[story(q) for q in WHY], order=[story(q) for q in ORDER])
LINES = []       # whole sentences to record, rd_0, rd_1 ...
def line(s):
    if s not in LINES: LINES.append(s)
    return LINES.index(s)
for k in ["who", "why", "order"]:
    for q in DATA[k]: q["say"] = [line(x) for x in q["lines"]]; q["ask_say"] = line(q["ask"]); q["right_say"] = line(q["right"].capitalize() if " " in q["right"] else q["right"]) if " " in q["right"] or k != "who" else -1; q["wrong_say"] = [line(x.capitalize()) if k != "who" else -1 for x in q["wrong"]]
for q in DATA["riddles"]: q["say"] = line(q["text"])
for q in DATA["groups"]: q["line"] = line(q["say"])
for q in DATA["fixes"]: q.append(line(f"Which word means {q[0]}?"))
def words():
    """Every single word that can be tapped, spelled the way it is said alone."""
    out = []
    def add(*ws):
        for w in ws:
            w = w.strip(".,!?").replace("'", "").lower() if w != "I" else "i"
            if w and w not in out: out.append(w)
    for r in RHYMES + CHAINS + OPPOSITES + MORE_THAN_ONE: add(*r)
    for d in (FAMILIES, BEATS, SHORT): [add(*W(v)) for v in d.values()]
    for a, b in VOWELS.values(): add(*W(a), *W(b))
    for q in DATA["digraphs"] + DATA["teams"]: add(q["word"])
    add(*CVC, *SILENT)
    for q in CHUNKS + PARTS + COMPOUNDS: add("".join(q))
    for q in COMPOUNDS: add(*q)
    for v in VERBS: add(v, v + "ed", v + "ing")
    for q in GROUPS: add(*q[2])
    for q in DATA["riddles"]: add(*q["text"].split(), q["right"], *q["wrong"])
    for q in FIXES: add(q[1], q[2], *q[0].split())
    for k in ["who", "why", "order"]:
        for q in DATA[k]:
            for x in q["lines"] + [q["ask"], q["right"]] + q["wrong"]: add(*x.split())
    return out
if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]; (root / "siren/data/reading.json").write_text(json.dumps(DATA)); ws = words(); have = [w for w in ws if (root / f"voice/wd_{w}.mp3").exists()]
    print(len(ws), "words", len(have), "already recorded,", len(LINES), "lines")
    pics = set(sum(RHYMES, []) + CVC + SILENT + sum([W(v) for v in BEATS.values()], []) + [q["word"] for q in DATA["digraphs"] + DATA["teams"]] + sum([q[2] for q in GROUPS], []) + sum([[q["right"]] + q["wrong"] for q in DATA["riddles"] + DATA["who"]], []) + sum([W(a) + W(b) for a, b in VOWELS.values()], []) + sum([W(v) for v in SHORT.values()], []) + ["".join(p) for p in PARTS])
    print("no picture:", sorted(w for w in pics if not (root / f"art/e_{w}.png").exists()))
    print("sounds alike:", [w for w in ws if ws.count(w) > 1])
