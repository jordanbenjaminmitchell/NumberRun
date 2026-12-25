"""The 250 words, their pictures and the sentences for Reading Rescues -> siren/data/words.json.
220 of them are the Dolch sight words, in their five steps. The other 30 are nouns with a picture. Usage: python3 tools/words.py"""
import json
from pathlib import Path
STEPS = ["""a and away big blue can come down find for funny go help here I in is it jump little look make me my not one play red run said see the three to two up we where yellow you""",
"""all am are at ate be black brown but came did do eat four get good have he into like must new no now on our out please pretty ran ride saw say she so soon that there they this too under want was well went what white who will with yes""",
"""after again an any as ask by could every fly from give going had has her him his how just know let live may of old once open over put round some stop take thank them then think walk were when""",
"""always around because been before best both buy call cold does don't fast first five found gave goes green its made many off or pull read right sing sit sleep tell their these those upon us use very wash which why wish work would write your""",
"""about better bring carry clean cut done draw drink eight fall far full got grow hold hot hurt if keep kind laugh light long much myself never only own pick seven shall show six small start ten today together try warm"""]
S = "siren/art/"
NOUNS = {"cat": S + "128008", "dog": S + "128054", "fish": S + "128031", "bee": S + "128029", "duck": S + "129414", "cow": S + "128046", "fox": S + "129418", "bear": S + "129528", "sun": S + "127774", "moon": S + "127769",
  "star": S + "11088", "rain": S + "127783", "tree": S + "127795", "house": S + "127968", "door": S + "128682", "car": S + "128663", "bus": S + "128652", "truck": S + "128666", "train": S + "128642", "boat": S + "9973",
  "ball": S + "9917", "box": S + "128230", "hat": S + "129506", "bell": S + "128276", "egg": S + "129370", "cake": S + "127874", "kite": S + "129665", "bird": S + "129436", "baby": S + "128118", "fire": S + "128293"}
# More pictures, only for hearing the first letter
MORE = {"apple": "art/sticker_apple", "crown": S + "128081", "dinosaur": S + "129430", "elephant": S + "128024", "flower": "art/sticker_flower", "gift": S + "127873", "ice": S + "129482", "jeep": S + "128665", "kangaroo": S + "129432", "ladder": S + "129692", "lollipop": S + "127853",
  "mouse": S + "128045", "magnet": S + "129522", "octopus": "art/buddy_ocean", "owl": "art/buddy_town", "penguin": "art/buddy_snow", "pizza": S + "127829", "rabbit": "art/buddy_meadow", "robot": S + "129302", "rocket": S + "128640", "sheep": S + "128017", "turtle": S + "128034", "umbrella": "art/back_umbrella", "van": S + "128656", "watermelon": S + "127817"}
MANY = {"cat": "cats", "dog": "dogs", "duck": "ducks", "star": "stars", "ball": "balls", "egg": "eggs"}
def sentences():
    out = []
    def add(step, text, **k): out.append(dict(step=step, text=text, **k))
    for n, m in MANY.items():
        for i, w in enumerate(["one", "two", "three", "four", "five"], 1):
            if (i + len(n) + len(out)) % 2: continue
            add(0 if i < 4 else 1 if i == 4 else 3, f"I see {w} {n if i == 1 else m}.", kind="count", what=n, n=i)
    for c, step in [("red", 0), ("blue", 0), ("yellow", 0), ("black", 1), ("white", 1), ("brown", 1), ("green", 3)]:
        add(step, f"Look at the {c} ball.", kind="color", color=c); add(max(step, 1), f"Do you like my {c} ball?" , kind="color", color=c)
    for n in ["cat", "dog", "duck", "bear"]:
        add(0, f"The {n} is in the box.", kind="place", what=n, where="in"); add(1, f"The {n} is on the box.", kind="place", what=n, where="on"); add(1, f"The {n} is under the box.", kind="place", what=n, where="under")
    for n in ["dog", "fish", "truck", "house"]: add(0, f"See the big {n}.", kind="size", what=n, size="big"); add(0, f"See the little {n}.", kind="size", what=n, size="little")
    for step, t, n in [(0, "I can see the {}.", "moon"), (0, "Where is my {}?", "hat"), (0, "Come and play with the {}.", "dog"), (0, "Help me find the {}.", "cat"), (1, "We ate all of the {}.", "cake"), (1, "She will ride on the {}.", "bus"), (1, "They want to get into the {}.", "boat"), (1, "He saw a pretty {}.", "bird"), (1, "Please get the new {}.", "ball"),
      (2, "Let him fly the {}.", "kite"), (2, "Stop and look at the old {}.", "train"), (2, "Open the {} and walk in.", "door"), (2, "Thank you for the {}.", "egg"), (2, "How many times did the {} ring?", "bell"), (3, "Wash the car before it gets cold.", "car"), (3, "The {} goes very fast.", "truck"), (3, "Sit down and read about the {}.", "bear"), (3, "Which {} did you buy?", "hat"), (3, "Do not wake the {}.", "baby"),
      (4, "The {} is hot, so do not get too close.", "fire"), (4, "We can start to clean the {} today.", "house"), (4, "Bring the {} a drink.", "cow"), (4, "Never try to hold a {}.", "bee"), (4, "The {} is warm and full of light.", "sun"), (4, "The {} laughed and ran far away.", "fox")]: add(step, t.format(n), kind="what", what=n)
    return out
def key(w): return w.lower().replace("'", "")
if __name__ == "__main__":
    steps = [s.split() for s in STEPS]; every = [w for s in steps for w in s] + list(NOUNS)
    assert len(every) == 250 == len({key(w) for w in every}), len(every)
    p = Path(__file__).resolve().parents[1] / "siren/data/words.json"
    p.write_text(json.dumps(dict(steps=steps, nouns=NOUNS, more=MORE, many=MANY, sentences=sentences()), indent=1)); print([len(s) for s in steps], len(NOUNS), len(MORE), len(sentences()))
    for f in list(NOUNS.values()) + list(MORE.values()): assert (p.parents[2] / (f + ".png")).exists(), f
