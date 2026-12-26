"""Everything the reading world reads: words cut into sounds, sentences and 24 short stories -> data/abc.json.
Every spoken line is listed under "say", and every word that has to be heard alone under "words". Usage: python3 tools/abc_words.py"""
import json, re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
# A picture for every letter and team, for hearing its sound in a word
KEY = dict(a="apple", b="ball", c="cat", d="dog", e="egg", f="fish", g="goat", h="hat", i="igloo", j="jar", k="kite", l="lion", m="moon", n="nose", o="octopus", p="pig", q="queen", r="rain", s="sun", t="tent", u="umbrella", v="van", w="web", x="fox", y="yoyo", z="zebra", sh="ship", ch="cheese", th="tooth", ng="king")
# Words to slide through. Letters that make one sound stay together, and after a colon comes the sound when the letters say something else.
SLIDE = ["c-a-t h-a-t b-a-t c-a-n f-a-n v-a-n m-a-n p-a-n d-o-g l-o-g f-o-x b-o-x",
  "p-i-g b-e-d h-e-n n-e-t p-e-n w-e-b l-e-g b-u-s s-u-n b-u-g m-u-g c-u-p n-u-t",
  "sh-i-p f-i-sh d-u-ck s-o-ck r-o-ck l-o-ck ch-i-ck k-i-ng r-i-ng w-i-ng sh-e-ll b-r-u-sh",
  "f-r-o-g d-r-u-m c-r-a-b f-l-a-g s-l-e-d c-l-o-ck t-r-u-ck p-l-a-n-t n-e-s-t t-e-n-t h-a-n-d s-w-i-m",
  "c-a:ai-k-e: s-n-a:ai-k-e: b-i:igh-k-e: k-i:igh-t-e: n-o:oa-s:z-e: b-o:oa-n-e: s-k-a:ai-t-e: p-l-a:ai-n-e: g-l-o:oa-b-e: r-o:oa-s:z-e:",
  "r-ai-n t-r-ai-n b-oa-t g-oa-t c-oa-t m-oo-n s-p-oo-n b-ee t-r-ee sh-ee-p s-t-ar c-ar c-or-n h-or-n l-igh-t n-igh-t l-ea:ee-f s-ea:ee-l r-oa-d"]
RIMES = dict(at="cat hat bat", an="can fan van man pan", og="dog log frog", ox="fox box", ig="pig", ed="bed sled", en="hen pen", et="net", eg="leg", eb="web", un="sun", us="bus", ug="bug mug", up="cup", ock="sock rock lock clock", ing="king ring wing", oat="goat boat coat", ee="bee tree", ar="star car jar", oon="moon spoon")
SAME = [["big", "huge"], ["little", "tiny"], ["fast", "quick"], ["happy", "glad"], ["yell", "shout"], ["jump", "leap"], ["begin", "start"], ["tired", "sleepy"], ["scared", "afraid"], ["mad", "angry"], ["rock", "stone"], ["gift", "present"], ["close", "shut"], ["smart", "clever"], ["cold", "chilly"], ["pretty", "lovely"]]
THINGS = "cat dog fish bear tree house car truck boat ball hat bed cup book apple cake star moon chair shoe".split()
DOINGS = "run jump sing sleep eat swim climb dance read cook throw walk talk laugh play help".split()
MANY = [["cat", "cats"], ["dog", "dogs"], ["box", "boxes"], ["bus", "buses"], ["foot", "feet"], ["mouse", "mice"], ["tooth", "teeth"], ["child", "children"], ["man", "men"], ["leaf", "leaves"], ["ball", "balls"], ["star", "stars"], ["duck", "ducks"], ["egg", "eggs"]]
ASKS = ["Can you see the moon?", "Do you like cake?", "Where is the cat?", "Who has my hat?", "What is in the box?", "Is it time to play?", "How old are you?", "Did you feed the fish?", "Why is the baby sad?", "Will you help me?"]
TELLS = ["The cat is asleep.", "I like to ride my bike.", "We went to the park.", "My dog can swim.", "The sun is hot.", "She has a red ball.", "He ate the apple.", "It is time for bed.", "The bird is in the tree.", "They play all day."]
JOIN = [["I wear a coat", "it is cold.", "because", ["but", "or"]], ["He is hungry", "he eats lunch.", "so", ["but", "or"]], ["The cat is little", "the lion is big.", "but", ["because", "or"]], ["We can walk", "we can ride the bus.", "or", ["because", "so"]], ["She laughs", "the joke is funny.", "because", ["but", "or"]],
  ["It is raining", "I need an umbrella.", "so", ["but", "or"]], ["I like the slide", "I do not like the swing.", "but", ["because", "or"]], ["You can paint", "you can read a book.", "or", ["because", "so"]], ["The baby cries", "he wants milk.", "because", ["but", "or"]], ["The sun is hot", "the snow melts.", "so", ["but", "or"]]]
DO = dict(what=["cat", "dog", "duck", "bear", "hat", "egg"], where=["in", "on", "under", "next to"], colors=["red", "blue", "yellow", "green", "black", "white"], sizes=["big", "little"], many={"2": "two", "3": "three", "4": "four"})
# world, name, pages [words, pictures], questions [question, right, wrong, standard], or an order of three things that happened
def T(level, world, name, pages, asks=(), order=()): return dict(level=level, world=world, name=name, pages=[dict(text=t, art=a.split()) for t, a in pages], asks=[dict(q=q, answers=[r] + w, std=s) for q, r, w, s in asks], order=[dict(text=t, art=a) for t, a in order])
TALES = [
 T(1, "farm", "Pig in the Mud", [("The pig is hot.", "sun pig"), ("The pig sees mud.", "pig bucket"), ("The pig sits in the mud. It is happy!", "pig happy")], [("Who is hot?", "pig", ["duck", "cat"], "RL.K.1"), ("How does the pig feel at the end?", "happy", ["sad", "cold"], "RL.K.3")]),
 T(1, "ocean", "The Big Fish", [("A little fish is lost.", "fish"), ("A big whale helps the fish.", "whale fish"), ("The fish is home. Thank you, whale!", "fish whale seashell")], [("Who is lost?", "fish", ["whale", "crab"], "RL.K.1"), ("Who helps?", "whale", ["fish", "duck"], "RL.K.3")]),
 T(1, "meadow", "My Kite", [("I have a red kite.", "kite"), ("The kite is in the tree.", "tree kite"), ("A bird gets my kite.", "bird kite")], [("Where is the kite?", "tree", ["bed", "boat"], "RL.K.3"), ("Who gets the kite?", "bird", ["dog", "frog"], "RL.K.1")]),
 T(1, "town", "The Cake", [("Mom has a cake.", "lady cake"), ("The dog eats the cake.", "dog cake"), ("Oh no! We eat a pie.", "pie")], [("What does the dog eat?", "cake", ["pie", "egg"], "RL.K.1"), ("What do we eat?", "pie", ["cake", "pizza"], "RL.K.1")]),
 T(2, "farm", "Hen and the Egg", [("Hen cannot find her egg.", "hen"), ("She looks in the barn. She looks in the bucket.", "hen barnhouse bucket"), ("The egg is in a hat!", "hat egg"), ("Crack! Out comes a chick.", "chick hen")], [("Where is the egg?", "hat", ["bucket", "boat"], "RL.K.3"), ("What comes out of the egg?", "chick", ["fish", "snake"], "RL.K.1")]),
 T(2, "snow", "Snow Day", [("It is a snow day. There is no school!", "snow school"), ("Bear and Fox ride a sled.", "sled bear fox"), ("They make a snowman.", "snowman bear fox"), ("Then they drink hot milk by the fire.", "fire milk")], [("What do they ride?", "sled", ["bus", "bike"], "RL.K.1"), ("What do they make?", "snowman", ["cake", "kite"], "RL.K.1")]),
 T(2, "ocean", "Crab Can Dance", [("Crab wants to dance.", "crab"), ("Octopus plays a drum.", "octopus drum"), ("Crab goes left. Crab goes right.", "crab"), ("Now all the fish dance too!", "fish crab bluefish")], [("What does Octopus play?", "drum", ["guitar", "bell"], "RL.K.1"), ("Who wants to dance?", "crab", ["shark", "whale"], "RL.K.3")]),
 T(2, "town", "Up, Up, Up", [("Mouse has a balloon.", "mouse balloon"), ("The balloon goes up. Mouse goes up too!", "balloon mouse"), ("Mouse lands on the moon.", "moon mouse"), ("The moon is cheese. Yum!", "cheese mouse")], [("Where does Mouse land?", "moon", ["tree", "house"], "RL.K.3"), ("What does Mouse eat?", "cheese", ["bread", "corn"], "RL.K.1")]),
 T(3, "meadow", "Bees", [("Bees live in a hive.", "bee"), ("They fly from flower to flower.", "bee sunflower tulip"), ("They bring back a sweet drink called nectar.", "bee daisy"), ("The bees turn it into honey.", "bee jar")], [("Where do bees live?", "in a hive", ["in a pond", "in a cave"], "RI.K.1"), ("What do bees make?", "honey", ["milk", "bread"], "RI.K.1")]),
 T(3, "snow", "Penguins", [("A penguin is a bird, but it cannot fly.", "penguin"), ("Its wings help it swim fast.", "penguin sea"), ("It eats fish.", "penguin fish"), ("When it is cold, penguins stand close together to stay warm.", "penguin penguin penguin")], [("What do the wings help it do?", "swim", ["fly", "sing"], "RI.1.1"), ("Why do penguins stand close together?", "to stay warm", ["to play a game", "to find fish"], "RI.1.1")]),
 T(3, "space", "The Moon", [("The moon goes around the Earth.", "globe moon"), ("It has no air and no rain.", "moon"), ("It does not make its own light. The sun shines on it.", "sun moon"), ("People went there in a rocket.", "rocket moon")], [("What makes the moon bright?", "the sun", ["a lamp", "the rain"], "RI.1.1"), ("How did people get to the moon?", "in a rocket", ["on a bus", "in a boat"], "RI.K.1")]),
 T(3, "farm", "From Seed to Plant", [("A seed goes into the ground.", "plant"), ("It needs water and sun.", "rain sun"), ("First, roots grow down. Then a stem grows up.", "plant"), ("Leaves use the light to make food.", "leaf sun")], [("What grows first?", "the roots", ["the leaves", "the stem"], "RI.1.1"), ("What does a seed need?", "water and sun", ["shoes and a hat", "milk and bread"], "RI.K.1")]),
 T(4, "town", "The Loud Drum", [("Lion got a new drum. Boom, boom, boom!", "lion drum"), ("Owl put a pillow on his head. He sleeps in the day.", "owl bed"), ("Lion saw that Owl was tired.", "lion owl"), ("So Lion played in the park, far away.", "lion park drum")], [("Why could Owl not sleep?", "The drum was loud.", ["The sun was hot.", "He was hungry."], "RL.1.1"), ("What did Lion do to help?", "He went to the park.", ["He bought a bed.", "He sang a song."], "RL.1.3")]),
 T(4, "candy", "Too Many Cookies", [("Monkey made ten cookies.", "monkey cookie"), ("He ate them all before dinner!", "cookie monkey"), ("His tummy hurt, and he could not eat his pizza.", "monkey pizza"), ("The next day, he ate one cookie and shared the rest.", "monkey cookie elephant")], [("Why did his tummy hurt?", "He ate too many cookies.", ["He ate the pizza.", "He ran too fast."], "RL.1.1"), ("What did he do the next day?", "He shared.", ["He slept all day.", "He made a pie."], "RL.1.3")]),
 T(4, "ocean", "The Quiet Turtle", [("Turtle never talked at school.", "turtle school"), ("One day, Seal lost her red ball.", "seal ball"), ("Turtle knew where it was. She took a big breath and told Seal.", "turtle seal"), ("Seal gave her a hug. Now they talk every day.", "turtle seal heart")], [("Why did Turtle talk?", "She knew where the ball was.", ["She wanted lunch.", "She was mad."], "RL.1.1"), ("How did Seal feel?", "thankful", ["angry", "sleepy"], "RL.1.3")]),
 T(4, "meadow", "Rain on the Parade", [("The animals had a parade.", "elephant rabbit pig"), ("Then it began to rain!", "rain"), ("Everybody was wet and sad.", "rabbit pig rain"), ("Frog jumped into a puddle and laughed. Soon they all jumped too.", "frog rabbit pig")], [("Why were they sad?", "It rained on the parade.", ["They lost a hat.", "They were hungry."], "RL.1.1"), ("Who made them laugh?", "Frog", ["Elephant", "Bear"], "RL.1.3")]),
 T(5, "farm", "Making Bread", [("First, Hen mixed the bread.", "hen bread"), ("Next, she put it in the hot oven.", "hen fire"), ("Last, everybody ate it with butter.", "bread butter pig")], [], [("mixed the bread", "e_hen"), ("put it in the oven", "e_fire"), ("ate it with butter", "e_butter")]),
 T(5, "town", "Getting Ready", [("In the morning, Panda woke up and got out of bed.", "panda bed"), ("Then he brushed his teeth.", "panda toothbrush"), ("After that, he rode the bus to school.", "bus school")], [], [("got out of bed", "e_bed"), ("brushed his teeth", "e_toothbrush"), ("rode the bus", "e_bus")]),
 T(5, "meadow", "The Lost Mitten", [("Squirrel lost a mitten in the woods.", "squirrel mitten"), ("A mouse found it and slept inside.", "mouse mitten"), ("Squirrel saw the mouse. So he let her keep it.", "squirrel mouse heart")], [], [("lost a mitten", "e_mitten"), ("slept inside", "e_mouse"), ("let her keep it", "e_heart")]),
 T(5, "space", "Robot Goes to Mars", [("Robot built a rocket out of boxes.", "robot box"), ("Then he flew up past the moon.", "rocket moon"), ("At the end, he put a flag on Mars.", "robot flag")], [], [("built a rocket", "e_box"), ("flew past the moon", "e_moon"), ("put up a flag", "e_flag")]),
 T(6, "farm", "Slow and Steady", [("Rabbit laughed at Turtle. \"You are so slow!\"", "rabbit turtle"), ("They had a race. Rabbit ran far ahead, so she took a nap.", "rabbit tree"), ("Turtle kept going, step by step.", "turtle road"), ("When Rabbit woke up, Turtle had won!", "turtle flag rabbit")], [("What does this story teach?", "Keep trying, and do not give up.", ["Naps are bad for you.", "Rabbits are mean."], "RL.2.2"), ("Why did Rabbit lose?", "She stopped to take a nap.", ["She got lost.", "She hurt her foot."], "RL.2.3")]),
 T(6, "town", "The Lion and the Mouse", [("Lion caught a little mouse, but he let her go.", "lion mouse"), ("\"One day I will help you,\" said Mouse. Lion laughed.", "mouse lion"), ("The next day, Lion was stuck in a net.", "net lion"), ("Mouse chewed the net and set him free!", "mouse lion heart")], [("What does this story teach?", "Little friends can be a big help.", ["Lions should not laugh.", "Nets are strong."], "RL.2.2"), ("Why did Mouse help Lion?", "He had been kind to her.", ["He gave her cheese.", "She was scared."], "RL.2.3")]),
 T(6, "ocean", "The Best Shell", [("Crab had a big shell. Snail had a tiny one.", "crab seashell snail"), ("\"I want a big shell too,\" said Snail.", "snail"), ("Crab let her try it. It was so heavy that Snail could not move!", "snail seashell"), ("Snail put on her own shell. It was just right.", "snail happy")], [("What did Snail learn?", "What you have can be just right.", ["Big shells are the best.", "Crabs are not nice."], "RL.2.2"), ("Why could Snail not move?", "The shell was too heavy.", ["She was asleep.", "The sea was cold."], "RL.2.3")]),
 T(6, "meadow", "The Ant and the Singer", [("All summer, Ant put away food. Frog sang songs.", "ant corn note"), ("\"Come and sing!\" said Frog. \"Winter is coming,\" said Ant.", "ant frog"), ("Winter came. Frog was cold and had no food.", "snow frog"), ("Ant shared her corn, and Frog sang for her all winter.", "ant corn frog note")], [("What does this story teach?", "Get ready, and share with friends.", ["Songs are too loud.", "Winter is fun."], "RL.2.2"), ("What did Ant do when Frog had no food?", "She shared her corn.", ["She went to sleep.", "She sang a song."], "RL.2.3")])]
SAY = {f"rm_{k}": k for k in RIMES}
SAY |= {f"sl_q{i}": t for i, t in enumerate(ASKS)} | {f"sl_t{i}": t for i, t in enumerate(TELLS)}
for i, (a, b, w, _) in enumerate(JOIN): SAY[f"sl_b{i}"] = f"{a}... hmm... {b}"; SAY[f"sl_j{i}"] = f"{a}, {w} {b}" if w != "because" else f"{a} because {b}"
for w in DO["what"]:
    for p in DO["where"]: SAY[f"dp_{w}_{p.replace(' ', '_')}"] = f"Put the {w} {p} the box."
    for z in DO["sizes"]: SAY[f"dt_{z}_{w}"] = f"Tap the {z} {w}."
    for n, m in DO["many"].items(): SAY[f"dn_{n}_{w}"] = f"Tap {m} {w}s."
for c in DO["colors"]: SAY[f"dt_{c}"] = f"Tap the {c} ball."; SAY[f"dh_{c}"] = f"Then tap the {c} ball."
bare = lambda s: [w for w in re.sub(r"[^a-z' ]", " ", s.lower()).replace("'", "").split()]
WORDS = set(KEY.values()) | set(THINGS) | set(DOINGS) | {w for p in MANY + SAME for w in p} | {"because", "but", "or", "so", "and"}
for v in RIMES.values(): WORDS |= set(v.split())
SL = [[dict(word="".join(p.split(":")[0] for p in w.split("-")), parts=[[p.split(":")[0], p.split(":")[1] if ":" in p else dict(k="c", ck="c", ll="l").get(p, p)] for p in w.split("-")]) for w in l.split()] for l in SLIDE]
for l in SL: WORDS |= {w["word"] for w in l}
for t in ASKS + TELLS + [x for j in JOIN for x in j[:3]] + list(SAY.values()): WORDS |= set(bare(t)) if not t in RIMES else set()
for n, s in enumerate(TALES):
    s["say"] = f"tt_{n}"; SAY[f"tt_{n}"] = s["name"] + "."
    for i, p in enumerate(s["pages"]): p["say"] = f"ta_{n}_{i}"; SAY[p["say"]] = p["text"].replace('"', ""); WORDS |= set(bare(p["text"]))
    for i, a in enumerate(s["asks"]):
        a["say"] = f"tq_{n}_{i}"; SAY[a["say"]] = a["q"]; a["pics"] = all((ROOT / f"art/e_{x}.png").exists() for x in a["answers"]); a["voices"] = []
        for k, x in enumerate(a["answers"]):
            if " " in x: a["voices"].append(f"tr_{n}_{i}_{k}"); SAY[a["voices"][-1]] = x[0].upper() + x[1:].rstrip(".") + "."
            else: a["voices"].append("wd_" + x.lower()); WORDS.add(x.lower())
    for i, o in enumerate(s["order"]): o["say"] = f"to_{n}_{i}"; SAY[o["say"]] = o["text"][0].upper() + o["text"][1:] + "."
if __name__ == "__main__":
    for s in TALES:
        for p in s["pages"]:
            for a in p["art"]: assert (ROOT / f"art/e_{a}.png").exists(), (s["name"], a)
        for o in s["order"]: assert (ROOT / f"art/{o['art']}.png").exists(), o
    for l in SL:
        for w in l:
            if not (ROOT / f"art/e_{w['word']}.png").exists(): print("no picture", w["word"])
    for k in KEY.values():
        if not (ROOT / f"art/e_{k}.png").exists(): print("no picture", k)
    for a, v in RIMES.items():
        for w in v.split():
            if not (ROOT / f"art/e_{w}.png").exists(): print("no picture", w)
    (ROOT / "data/abc.json").write_text(json.dumps(dict(key=KEY, slide=SL, rimes={k: v.split() for k, v in RIMES.items()}, same=SAME, things=THINGS, doings=DOINGS, many=MANY, asks=ASKS, tells=TELLS, join=[dict(a=a, b=b, right=w, wrong=x) for a, b, w, x in JOIN], do=DO, tales=TALES, words=sorted(WORDS)), separators=(",", ":")))
    print(len(SAY), "lines", len(WORDS), "words", sum(not (ROOT / f"voice/wd_{w}.mp3").exists() for w in WORDS), "new")
