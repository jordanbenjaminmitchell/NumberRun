"""The storybooks -> data/books.json. {k} is the child in the story, always the first word of a page, so that any recorded name fits in front.
Nobody says he or she about the child. A page: world, pictures [picture, across 0-1, up from the ground, how tall, how it moves], where the child stands, words, question, answers (the right one first)."""
import json, re
from pathlib import Path
B = []
def book(name, grade, cover, tint, *pages): B.append(dict(name=name, grade=grade, cover=cover, tint=tint, skin={"hat": "@k_redhat"} if name == "The Red Hat" else {}, pages=[dict(zip(["world", "art", "kid", "text", "ask", "answers", "std"], p)) for p in pages]))
K, S, W = "RL.K.1", "RL.K.3", "RL.1.1"
book("The Red Hat", "K", "@k_redhat", "c4472d",
 ("meadow", [["@k_redhat", .72, 0, 120, "sway"]], .4, "{k} has a red hat.", "What is red?", ["hat", "leaf", "cup"], K),
 ("meadow", [["@k_redhat", .7, 210, 110, "fly"], ["leaf", .52, 170, 50, "fly"], ["leaf", .86, 260, 46, "fly"]], .25, "The wind takes the hat!", "What did the wind take?", ["hat", "ball", "kite"], K),
 ("farm", [["cow", .68, 0, 190, ""], ["@k_redhat", .625, 138, 84, "sway"]], .22, "The hat lands on a cow.", "Who has the hat now?", ["cow", "pig", "horse"], S),
 ("farm", [["cow", .3, 0, 190, "hop"], ["@k_redhat", .245, 138, 84, "hop"], ["duck", .78, 0, 110, "sway"]], -1, "The cow walks up to a duck.", "Who does the cow walk to?", ["duck", "cat", "frog"], S),
 ("farm", [["cow", .22, 0, 180, ""], ["duck", .66, 0, 150, "hop"], ["@k_redhat", .625, 112, 80, "hop"]], -1, "Now the duck has the hat on!", "Who has the hat on now?", ["duck", "cow", "pig"], S),
 ("meadow", [["bread", .5, 0, 80, ""], ["duck", .72, 0, 150, "sway"], ["@k_redhat", .685, 112, 80, "sway"]], .3, "{k} gives the duck some bread.", "What does the duck eat?", ["bread", "cake", "corn"], K),
 ("meadow", [["duck", .72, 0, 150, "hop"], ["@k_redhat", .52, 120, 100, "sway"]], .32, "The duck gives the hat back.", "What did the duck give back?", ["hat", "bread", "sock"], K),
 ("meadow", [["duck", .66, 0, 150, "hop"], ["@k_redhat", .34, 150, 90, "hop"], ["heart", .52, 210, 70, "fly"]], .34, "{k} has a red hat and a new friend!", "Who is the new friend?", ["duck", "horse", "dog"], S))
book("Too Many Cats", "K", "cat", "4a4e8a",
 ("town", [["cat", .66, 0, 150, "sway"]], .36, "{k} has one cat.", "What pet is in the story?", ["cat", "dog", "fish"], K),
 ("town", [["cat", .4, 0, 140, "hop"], ["cat", .6, 0, 140, "hop"], ["cat", .8, 0, 140, "hop"]], .17, "Two more cats come in. Now there are three!", "How many cats are there now?", ["three", "two", "five"], K),
 ("town", [["cat", .36, 0, 130, "sway"], ["cat", .54, 0, 130, "sway"], ["cat", .72, 0, 130, "sway"], ["milk", .88, 0, 120, ""]], .14, "The cats want milk.", "What do the cats want?", ["milk", "juice", "cake"], K),
 ("town", [["bed", .6, 0, 210, ""], ["cat", .5, 110, 100, "hop"], ["cat", .62, 120, 100, "hop"], ["cat", .74, 105, 100, "hop"]], .22, "The cats jump on the bed.", "Where do the cats jump?", ["bed", "boat", "car"], S),
 ("town", [["drum", .56, 0, 130, "shake"], ["cat", .38, 0, 130, "hop"], ["cat", .74, 0, 130, "hop"], ["bell", .88, 60, 80, "shake"]], -1, "The cats play the drum. Boom, boom!", "What do the cats play?", ["drum", "horn", "bell"], K),
 ("town", [["bed", .42, 0, 210, ""], ["moon", .84, 250, 90, ""], ["cat", .72, 0, 120, "hop"], ["drum", .84, 0, 100, "shake"]], .2, "{k} can not sleep. It is too loud!", "Why is it hard to sleep?", ["It is too loud.", "It is too cold.", "There is no bed."], W),
 ("town", [["book", .52, 60, 90, "sway"], ["cat", .64, 0, 120, ""], ["cat", .77, 0, 120, ""], ["cat", .9, 0, 120, ""]], .36, "{k} reads the cats a book.", "What do the cats hear?", ["book", "bell", "drum"], K),
 ("town", [["bed", .5, 0, 240, ""], ["cat", .4, 130, 90, ""], ["cat", .5, 140, 90, ""], ["cat", .6, 126, 90, ""], ["moon", .84, 250, 100, ""]], -1, "All the cats fall asleep. Good night!", "What do the cats do at the end?", ["They sleep.", "They swim.", "They eat."], S))
book("The Little Seed", "Grade 1", "sunflower", "4e7f4b",
 ("farm", [["nut", .62, 0, 60, "sway"]], .4, "{k} finds a little seed.", "How big is the seed?", ["It is little.", "It is very big.", "It is as big as a car."], W),
 ("farm", [["nut", .62, 4, 54, ""], ["bucket", .82, 0, 100, ""]], .4, "{k} digs a hole and drops it in.", "Where does the seed go?", ["In a hole", "In a cup", "In a hat"], W),
 ("farm", [["bucket", .4, 0, 110, "sway"], ["sun", .78, 220, 130, "spin"], ["plant", .6, 0, 40, ""]], .2, "It needs water and sun.", "What does the seed need?", ["Water and sun", "Milk and cake", "A coat"], W),
 ("farm", [["rain", .4, 210, 130, "shake"], ["rain", .74, 230, 130, "shake"], ["umbrella", .24, 190, 130, ""]], .24, "The rain comes down. Drip, drop!", "What gives the seed water?", ["rain", "moon", "bee"], K),
 ("farm", [["plant", .6, 0, 120, "sway"]], .32, "A green leaf peeks out.", "What came out first?", ["leaf", "sunflower", "apple"], S),
 ("farm", [["plant", .5, 0, 140, "shake"], ["snail", .72, 0, 110, "sway"]], .24, "A hungry snail wants to eat it!", "What is the problem?", ["A snail wants to eat it.", "The sun is gone.", "The seed is lost."], "RL.1.3"),
 ("farm", [["carrot", .56, 0, 90, ""], ["snail", .7, 0, 120, "hop"], ["plant", .9, 0, 150, "sway"]], .3, "{k} gives the snail a carrot.", "What does the snail eat?", ["carrot", "cheese", "pie"], K),
 ("farm", [["sunflower", .66, 0, 270, "sway"], ["bee", .82, 210, 74, "fly"], ["snail", .88, 0, 80, ""]], .36, "Now the sunflower is so tall! The bee says thank you.", "What did the seed turn into?", ["sunflower", "tree", "corn"], "RL.1.3"))
book("The Lost Penguin", "Grade 1", "penguin", "2a7f7a",
 ("town", [["door", .7, 0, 220, "shake"]], .38, "{k} hears a knock on the door.", "Where is the knock?", ["door", "bed", "bus"], K),
 ("town", [["door", .8, 0, 210, ""], ["penguin", .62, 0, 130, "sway"]], .34, "It is a little penguin, and she is lost.", "What is wrong?", ["She is lost.", "She is hungry.", "She is asleep."], "RL.1.3"),
 ("town", [["bus", .54, 0, 210, "hop"], ["penguin", .5, 118, 70, "hop"]], -1, "They take the bus to find her home.", "How do they go?", ["bus", "boat", "bike"], K),
 ("farm", [["sun", .74, 210, 160, "spin"], ["penguin", .52, 0, 130, "shake"], ["cactus", .9, 0, 150, ""]], .3, "The farm is too hot for a penguin.", "Why is the farm not her home?", ["It is too hot.", "It is too cold.", "It is too dark."], W),
 ("town", [["horn", .68, 200, 100, "shake"], ["truck", .8, 0, 150, "hop"], ["penguin", .46, 0, 130, "shake"]], .26, "The city is too loud. Honk, honk!", "Why is the city not her home?", ["It is too loud.", "It is too quiet.", "It is too wet."], W),
 ("snow", [["snow", .5, 220, 70, "spin"], ["snow", .7, 180, 60, "spin"], ["snow", .88, 240, 64, "spin"], ["penguin", .6, 0, 140, "hop"]], .34, "Then they feel something cold and soft. It is snow!", "What is cold and soft?", ["snow", "sun", "rock"], K),
 ("snow", [["penguin", .42, 0, 110, "hop"], ["penguin", .7, 0, 180, "sway"], ["penguin", .84, 0, 190, "sway"]], .16, "The penguin sees her mom and dad!", "Who does the penguin see?", ["Her mom and dad", "A bear", "A snowman"], "RL.1.3"),
 ("snow", [["penguin", .5, 0, 130, "hop"], ["penguin", .66, 0, 180, "hop"], ["penguin", .8, 0, 190, "hop"], ["heart", .42, 180, 70, "fly"]], .34, "{k} gets a great big penguin hug.", "How do the penguins feel now?", ["happy", "sad", "asleep"], "RL.1.3"))
book("The Box Rocket", "Grade 2", "rocket", "7a3e5d",
 ("town", [["box", .66, 0, 200, ""]], .36, "{k} has a big box, some tape, and an idea.", "What are the three things?", ["A box, tape, and an idea", "A cat, a dog, and a fish", "A box, a bike, and a bell"], "RL.2.1"),
 ("town", [["box", .6, 0, 230, "shake"], ["scissors", .84, 60, 100, "sway"]], .32, "{k} cuts out a door. Then the windows go in.", "What came first?", ["The door", "The windows", "The wings"], "RL.2.5"),
 ("space", [["rocket", .58, 60, 250, "shake"], ["fire", .58, 0, 80, "shake"]], -1, "Three, two, one, blast off! The rocket shakes and roars.", "What does the rocket do?", ["It shakes and roars.", "It sinks.", "It sings a song."], "RL.2.1"),
 ("space", [["rocket", .78, 0, 210, ""], ["star", .5, 240, 50, "spin"], ["star", .34, 280, 40, "spin"]], .4, "The moon is gray and quiet. Nobody is there. Or is somebody there?", "What is the moon like?", ["Gray and quiet", "Loud and red", "Full of trees"], "RL.2.1"),
 ("space", [["@buddy_space", .6, 0, 170, "sway"], ["robot", .82, 0, 120, ""]], .28, "A small green alien is crying. His ship is broken.", "Why is the alien crying?", ["His ship is broken.", "He lost his hat.", "He is sleepy."], "RL.2.3"),
 ("space", [["@buddy_space", .78, 0, 160, "hop"], ["rocket", .6, 0, 180, "shake"], ["hammer", .47, 90, 80, "sway"]], .34, "{k} fixes it with the last of the tape.", "What fixed the ship?", ["The tape", "Some glue", "A magnet"], "RL.2.3"),
 ("space", [["@buddy_space", .66, 0, 180, "hop"], ["cookie", .5, 90, 70, "sway"], ["cookie", .82, 70, 70, "sway"]], .34, "The alien is so happy that he shares his moon cookies.", "How does the alien say thanks?", ["He shares his cookies.", "He sings a song.", "He draws a picture."], "RL.2.3"),
 ("town", [["shoe", .58, 0, 90, "sway"], ["shoe", .7, 0, 90, "sway"], ["star", .64, 100, 40, "spin"], ["box", .88, 0, 150, ""]], .36, "{k} is home in time for supper, with moon dust on both shoes!", "How do we know the trip was real?", ["There is moon dust on the shoes.", "It is time for supper.", "The box is big."], "RL.2.1"))
book("The Bridge Monster", "Grade 2", "@k_bridge", "8a5a3a",
 ("meadow", [["@k_bridge", .6, 0, 230, ""], ["sheep", .2, 0, 100, "shake"], ["pig", .9, 0, 90, "shake"]], -1, "Everybody says that a monster lives under the bridge.", "Where does the monster live?", ["Under the bridge", "In a cave", "Up in a tree"], "RL.2.1"),
 ("meadow", [["@k_bridge", .72, 0, 230, ""]], .3, "{k} is a little scared, but goes to look anyway.", "Which word tells about that?", ["brave", "sleepy", "silly"], "RL.2.3"),
 ("meadow", [["@monster_meadow", .64, 0, 240, "sway"]], .26, "The monster is big and green, with leaves for hair.", "What is the monster's hair made of?", ["leaf", "corn", "grapes"], "RL.2.1"),
 ("meadow", [["@monster_meadow", .62, 0, 240, "shake"]], .26, "Please do not run, says the monster. Everybody always runs.", "How does the monster feel?", ["lonely", "angry", "hungry"], "RL.2.3"),
 ("meadow", [["@monster_meadow", .66, 0, 240, "sway"], ["bread", .47, 0, 80, ""]], .32, "{k} sits down and shares a sandwich instead.", "What do they share?", ["A sandwich", "A secret", "A bike"], "RL.2.1"),
 ("meadow", [["@k_bridge", .78, 0, 200, "shake"], ["@monster_meadow", .5, 0, 240, "hop"]], .24, "The monster laughs so hard that the bridge shakes!", "Why does the bridge shake?", ["The monster laughs so hard.", "A truck drives by.", "It is windy."], "RL.2.3"),
 ("meadow", [["@monster_meadow", .5, 0, 230, "hop"], ["chair", .2, 0, 120, ""], ["cake", .72, 0, 110, ""], ["pig", .86, 0, 100, "hop"], ["sheep", .32, 0, 100, "hop"]], -1, "The next day, everybody comes. They bring chairs, games, and cake.", "When does everybody come?", ["The next day", "That night", "In winter"], "RL.2.5"),
 ("meadow", [["@monster_meadow", .56, 0, 240, "hop"], ["pig", .76, 0, 100, "hop"], ["sheep", .9, 0, 110, "hop"], ["heart", .42, 190, 70, "fly"]], .3, "Nobody says monster now. They say friend.", "What did everybody learn?", ["The monster is kind.", "Bridges are scary.", "Cake is bad."], "RL.2.1"))
def words(s): return [w for w in re.sub(r"[^a-z' ]", "", s.lower().replace("{k}", "")).replace("'", "").split()]
if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    # The little books that a child reads alone come after the story books, so that nobody's stars move
    import readers; B += readers.books()
    for n, b in enumerate(B):
        if b.get("own"): continue
        assert len(b["pages"]) == 8
        for i, p in enumerate(b["pages"]):
            assert p["text"].count("{k}") == p["text"].startswith("{k} "), p["text"]
            assert not re.search(r"\b(he|she|him|her|his)\b", p["text"].lower()) or "{k}" not in p["text"], p["text"]
            p["pics"] = all((root / f"art/e_{x}.png").exists() for x in p["answers"])
            for a in p["art"] + ([[x] for x in p["answers"]] if " " not in "".join(p["answers"]) else []):
                f = a[0][1:] if a[0][0] == "@" else "e_" + a[0]
                if not (root / f"art/{f}.png").exists(): print("no picture", n, i, a[0])
    (root / "data/books.json").write_text(json.dumps(B, separators=(",", ":")))
    print(len(B), "books,", len({w for b in B for p in b["pages"] for w in words(p["text"])}), "different words")
