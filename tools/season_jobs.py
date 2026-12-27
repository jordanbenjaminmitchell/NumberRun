"""The work at the four season fairs: six days each, ten rounds a day. town_jobs.py puts them next to the other jobs.
Toys of their own: snow (dress a snowman), rows (plant a garden), mix (fill a pitcher), coins (pay), weigh (make a scale even)."""
def box(text, want, shelf, **k): return dict(toy="box", text=text, want=want, shelf=shelf, **k)
def tale(text, ask, answer, choices, sum_, pic): return dict(toy="tale", text=text, ask=ask, answer=answer, choices=choices, sum=sum_, pic="e_" + pic)
def snow(text, hat, scarf, n, have=0, **k): return dict(toy="snow", text=text, hat=hat, scarf=scarf, goal=n, have=have, **k)
def rows(text, r, e, plant, **k): return dict(toy="rows", text=text, rows=r, each=e, plant=plant, **k)
def mix(text, lemon, cup, spoon, **k): return dict(toy="mix", text=text, want={a: b for a, b in (("lemon", lemon), ("cup", cup), ("spoon", spoon)) if b}, shelf=["lemon", "cup", "spoon"], **k)
def coins(text, goal, *have, pic="e_sled"): return dict(toy="coins", text=text, goal=goal, stamps=list(have), pic=pic)
def weigh(text, *left, have=(5, 1), pic="pumpkin"): return dict(toy="weigh", text=text, goal=sum(left), left=list(left), stamps=list(have), pic=pic)
def tot(text, a, x, b, y, z, xs=None): return box(text, {x: a, y: b}, [x, y, z], total=a + b)
def fill(text, w, h, n): return box(text, {w: n}, [w], have=h, room=h + n, sum=f"{h} + {n} = {h + n}")
from town_jobs import word
def tens(text, w, n): return box(text.format(word(n)), {w: n}, [w], tens=True, sum=f"{n // 10} tens and {n % 10} ones = {n}")
M = "\u2212"

W0 = [snow("Put on a red hat. Give him 3 buttons.", "red", "", 3), snow("Put on a blue hat. Give him 2 buttons.", "blue", "", 2), snow("He wants a green scarf and 4 buttons.", "", "green", 4), snow("He wants a red scarf and 5 buttons.", "", "red", 5),
    snow("Put on a green hat and a red scarf.", "green", "red", 0), snow("Put on a red hat and a blue scarf. Give him 1 button.", "red", "blue", 1), snow("He wants a blue hat, a red scarf, and 6 buttons.", "blue", "red", 6), snow("Give him 7 buttons. He does not want a hat.", "", "", 7),
    snow("He wants a green hat, a green scarf, and 8 buttons.", "green", "green", 8), snow("Give him a blue scarf and 9 buttons. No hat, please!", "", "blue", 9)]
W1 = [tot("I am cold! I want 2 mittens and 1 hat.", 2, "mitten", 1, "hat", "sock"), tot("We need 4 socks and 2 boots.", 4, "sock", 2, "boot", "hat"), tot("Can I get 1 coat and 2 mittens?", 1, "coat", 2, "mitten", "boot"), tot("Three of us are cold. We want 3 hats and 3 coats.", 3, "hat", 3, "coat", "sock"),
    tot("I want 6 mittens and 2 hats for my kids.", 6, "mitten", 2, "hat", "coat"), tot("We go sledding soon! We need 4 boots and 3 hats.", 4, "boot", 3, "hat", "mitten"), tot("My cat had kittens. I want 8 tiny socks and 1 coat.", 8, "sock", 1, "coat", "hat"), tot("I want 5 hats and 4 coats for the ski team.", 5, "hat", 4, "coat", "boot"),
    tot("Mom wants 6 socks and 4 mittens.", 6, "sock", 4, "mitten", "hat"), tot("The bears woke up cold! They want 2 coats and 8 boots.", 2, "coat", 8, "boot", "sock")]
W2 = [fill("This tray holds 10 mugs of cocoa. It has 7 on it. Fill it up!", "mug", 7, 3), fill("Ten kids want cocoa. We have 5 mugs so far. Make it 10.", "mug", 5, 5), fill("There are 8 cookies on the plate. Make it 11.", "cookie", 8, 3), fill("This box has room for 12 gifts. It has 9 so far. Put in the rest.", "gift", 9, 3),
    fill("We lit 6 lights on the tree. Make it 13.", "light", 6, 7), fill("The rack holds 14 sleds. It has 9 on it. Fill it up!", "sled", 9, 5), fill("I made 8 snowballs. I want 15 for my fort. Can you help?", "snow", 8, 7), fill("There are 7 mugs of cocoa. The band wants 16.", "mug", 7, 9),
    fill("The skate shop had 9 skates. Bring more, and make it 18.", "skate", 9, 9), fill("There are 12 mittens in the lost box. Make it 20, so everybody gets some.", "mitten", 12, 8)]
W3 = [snow("Put on a red hat. He has 2 buttons. Give him 3 more.", "red", "", 5, 2, sum="2 + 3 = 5"), snow("Put on a blue scarf. He has 4 buttons. Give him 2 more.", "", "blue", 6, 4, sum="4 + 2 = 6"), snow("He has 5 buttons. Oops, 2 fell off! Put on a green hat.", "green", "", 3, 5, sum=f"5 {M} 2 = 3"),
    snow("He has 6 buttons. Make it 10. Then put on a red scarf.", "", "red", 10, 6, sum="6 + 4 = 10"), snow("He has 8 buttons. A bird took 3 of them. Put on a blue hat.", "blue", "", 5, 8, sum=f"8 {M} 3 = 5"), snow("He has 3 buttons. Double them! Then put on a green scarf.", "", "green", 6, 3, sum="3 + 3 = 6"),
    snow("He has 7 buttons. Give him 4 more, and a red hat.", "red", "", 11, 7, sum="7 + 4 = 11"), snow("He has 12 buttons. That is too many! Take off 5. He wants a blue scarf.", "", "blue", 7, 12, sum=f"12 {M} 5 = 7"), snow("He has 9 buttons. He wants 1 less, a green hat, and a red scarf.", "green", "red", 8, 9, sum=f"9 {M} 1 = 8"),
    snow("He has 6 buttons. His brother has 12. Make them the same, and add a blue hat.", "blue", "", 12, 6, sum="6 + 6 = 12")]
W4 = [coins("One sled ride costs 6 cents.", 6, 5, 1), coins("A mug of cocoa costs 8 cents.", 8, 5, 1, pic="e_mug"), coins("You want to skate. That is 11 cents.", 11, 10, 5, 1, pic="e_skate"), coins("A big cookie costs 15 cents.", 15, 10, 5, 1, pic="e_cookie"), coins("A warm hat costs 23 cents.", 23, 10, 5, 1, pic="hat_beanie"),
    coins("Mittens are 30 cents today.", 30, 10, 5, pic="e_mitten"), coins("A kite that looks like a snowflake! It costs 27 cents.", 27, 25, 10, 5, 1, pic="e_kite"), coins("Two rides cost 40 cents.", 40, 25, 10, 5), coins("Soup with bread is 36 cents.", 36, 25, 10, 5, 1, pic="e_bread"), coins("The winter bell costs 52 cents.", 52, 25, 10, 5, 1, pic="e_bell")]
W5 = [tale(*a) for a in (
    ("We made 14 snowmen. The sun melted 6 of them. Then we made 3 more.", "How many snowmen are there now?", 11, [11, 8, 23], f"14 {M} 6 + 3 = 11", "snowman"),
    ("It snowed 5 inches on Monday, 4 inches on Tuesday, and 3 inches on Friday.", "How many inches of snow fell in all?", 12, [12, 9, 7], "5 + 4 + 3 = 12", "snow"),
    ("There were 20 sleds at the hill. 8 went down first, and then 7 more went down.", "How many sleds are still at the top?", 5, [5, 12, 35], f"20 {M} 8 {M} 7 = 5", "sled"),
    ("Ana has 9 mittens. She lost 1 in the snow. Her aunt gave her 4 new ones.", "How many mittens does Ana have now?", 12, [12, 8, 14], f"9 {M} 1 + 4 = 12", "mitten"),
    ("We sold 25 mugs of cocoa in the morning and 30 after lunch. Then it got really cold, and we sold 10 more.", "How many mugs did we sell?", 65, [65, 55, 40], "25 + 30 + 10 = 65", "mug"),
    ("A penguin slid 18 feet. The next time it slid 7 feet more. Its friend fell over.", "How many feet was the second slide?", 25, [25, 11, 18], "18 + 7 = 25", "penguin"),
    ("There are 3 trees, and each tree has 6 lights. One light does not work.", "How many lights work?", 17, [17, 18, 9], f"6 + 6 + 6 {M} 1 = 17", "light"),
    ("The fort needs 40 blocks of snow. We made 25. Then Ben ran into it and broke 5.", "How many more blocks do we need?", 20, [20, 15, 10], f"40 {M} 25 + 5 = 20", "igloo"),
    ("One box holds 10 gifts. We filled 4 boxes, and 6 gifts did not fit.", "How many gifts are there?", 46, [46, 40, 20], "40 + 6 = 46", "gift"),
    ("It was 32 degrees at noon. It got 9 degrees colder, and then 3 degrees warmer.", "How many degrees is it now?", 26, [26, 23, 44], f"32 {M} 9 + 3 = 26", "cold"))]

G0 = [box(t, w, s) for t, w, s in (
    ("Get 3 eggs.", dict(egg=3), ["egg", "nest"]), ("Get 1 nest and 4 eggs.", dict(nest=1, egg=4), ["egg", "nest", "bird"]), ("Get 5 tulips.", dict(tulip=5), ["tulip", "daisy", "egg"]), ("Get 2 birds and 2 nests.", dict(bird=2, nest=2), ["nest", "bird", "egg"]),
    ("Get 6 eggs. Do not get a nest.", dict(egg=6), ["nest", "egg", "bird"]), ("Get 1 hen, 1 nest, and 5 eggs.", dict(hen=1, nest=1, egg=5), ["egg", "hen", "nest"]), ("Get 7 daisies. Get 1 bee.", dict(daisy=7, bee=1), ["bee", "tulip", "daisy"]),
    ("Get 8 eggs for the egg hunt.", dict(egg=8), ["egg", "ball", "nut"]), ("Get 3 roses, 3 tulips, and 3 daisies.", dict(rose=3, tulip=3, daisy=3), ["tulip", "rose", "daisy"]), ("Get 1 rug. Get 9 eggs. Do not drop them!", dict(rug=1, egg=9), ["egg", "rug", "nest"]))]
G1 = [tot("Mom wants 3 tulips and 2 roses.", 3, "tulip", 2, "rose", "daisy"), tot("I want 4 daisies and 4 tulips, please.", 4, "daisy", 4, "tulip", "rose"), tot("Can I get 5 roses and 1 plant?", 5, "rose", 1, "plant", "tulip"), tot("We need 6 tulips and 3 daisies for the table.", 6, "tulip", 3, "daisy", "rose"),
    tot("This is for my teacher. 7 roses and 2 tulips!", 7, "rose", 2, "tulip", "daisy"), tot("I want 5 plants and 5 daisies.", 5, "plant", 5, "daisy", "rose"), tot("The bees want 8 tulips and 4 roses.", 8, "tulip", 4, "rose", "plant"), tot("Dad forgot Mom's birthday! 9 roses and 6 daisies, fast!", 9, "rose", 6, "daisy", "tulip"),
    tot("The park needs 7 plants and 7 tulips.", 7, "plant", 7, "tulip", "rose"), tot("I am the queen. I want 9 roses and 9 tulips.", 9, "rose", 9, "tulip", "daisy")]
G2 = [rows(*a) for a in (("Plant 1 row of 5 tulips.", 1, 5, "tulip"), ("Plant 2 rows of 3 tulips.", 2, 3, "tulip"), ("Plant 2 rows. Put 5 daisies in each row.", 2, 5, "daisy"), ("Plant 3 rows. Put 2 carrots in each row.", 3, 2, "carrot"), ("Plant 4 rows of 2 roses.", 4, 2, "rose"),
    ("Plant 3 rows of 3 daisies.", 3, 3, "daisy"), ("Put 4 carrots in each row. Plant 2 rows.", 2, 4, "carrot"), ("Put 5 tulips in each row. Plant 3 rows.", 3, 5, "tulip"), ("Plant 4 rows of 4 roses.", 4, 4, "rose"), ("The rabbit wants a lot! Plant 5 rows of 4 carrots.", 5, 4, "carrot"))]
G3 = [tale(*a) for a in (
    ("There were 6 eggs in the nest. 2 of them hatched.", "How many eggs have not hatched?", 4, [4, 8, 2], f"6 {M} 2 = 4", "hatching"),
    ("9 ducks swam in the pond. 4 more came to swim.", "How many ducks are in the pond now?", 13, [13, 5, 12], "9 + 4 = 13", "duck"),
    ("It rained on 8 days in March and on 7 days in April.", "On how many days did it rain?", 15, [15, 1, 14], "8 + 7 = 15", "rain"),
    ("A snail ate 5 leaves. A rabbit ate 11 leaves.", "How many more leaves did the rabbit eat?", 6, [6, 16, 5], f"11 {M} 5 = 6", "snail"),
    ("We had 14 seeds. The birds took 9 of them!", "How many seeds are left?", 5, [5, 23, 9], f"14 {M} 9 = 5", "bird"),
    ("There are 12 kites in the sky. Then 3 get stuck in a tree.", "How many kites are still in the sky?", 9, [9, 15, 8], f"12 {M} 3 = 9", "kite"),
    ("Mia found 7 eggs. Now her basket has 16 eggs.", "How many eggs did she have before?", 9, [9, 23, 7], f"16 {M} 7 = 9", "basket"),
    ("5 bees sat on a rose, 5 sat on a daisy, and 3 sat on Dad.", "How many bees are there?", 13, [13, 10, 8], "5 + 5 + 3 = 13", "bee"),
    ("We need 17 plants for the school garden. We have 8.", "How many more plants do we need?", 9, [9, 25, 8], f"17 {M} 8 = 9", "plant"),
    ("A frog hopped 6 times, took a nap, and hopped 6 times more.", "How many times did it hop?", 12, [12, 6, 13], "6 + 6 = 12", "frog"))]
G4 = [rows(*a, total=a[1] * a[2]) for a in (("Plant 6 tulips. Make 2 rows that are the same.", 2, 3, "tulip"), ("Plant 8 daisies. Make 2 rows that are the same.", 2, 4, "daisy"), ("Plant 9 carrots. Make 3 rows that are the same.", 3, 3, "carrot"), ("Plant 10 roses. Put 5 in each row.", 2, 5, "rose"), ("Plant 12 tulips. Put 4 in each row.", 3, 4, "tulip"),
    ("Plant 12 carrots. Make 2 rows that are the same.", 2, 6, "carrot"), ("Plant 15 daisies. Put 5 in each row.", 3, 5, "daisy"), ("Plant 16 roses. Make 4 rows that are the same.", 4, 4, "rose"), ("Plant 20 carrots. Put 5 in each row.", 4, 5, "carrot"), ("Plant 18 tulips. Make 3 rows that are the same.", 3, 6, "tulip"))]
G5 = [tale(*a) for a in (
    ("The sunflower was 24 inches tall. Then it grew 13 inches.", "How many inches tall is it now?", 37, [37, 11, 27], "24 + 13 = 37", "sunflower"),
    ("One worm is 9 inches long. The other one is 4 inches long.", "How many inches longer is the first worm?", 5, [5, 13, 9], f"9 {M} 4 = 5", "worm"),
    ("The fence is 50 feet long. We painted 20 feet of it.", "How many feet do we still have to paint?", 30, [30, 70, 20], f"50 {M} 20 = 30", "brush"),
    ("The kite has 60 feet of string. We let out 35 feet.", "How many feet of string are left?", 25, [25, 95, 35], f"60 {M} 35 = 25", "kite"),
    ("A frog jumped 15 inches, then 12 inches, and then 10 inches.", "How many inches did it jump in all?", 37, [37, 27, 22], "15 + 12 + 10 = 37", "frog"),
    ("The vine was 18 inches long. A goat ate some, and now it is 11 inches long.", "How many inches did the goat eat?", 7, [7, 29, 11], f"18 {M} 11 = 7", "goat"),
    ("The bird flew 40 feet to find a twig, and 40 feet back to its nest.", "How many feet did it fly?", 80, [80, 40, 0], "40 + 40 = 80", "nest"),
    ("The garden is 30 feet long. The path next to it is 45 feet long.", "How many feet longer is the path?", 15, [15, 75, 30], f"45 {M} 30 = 15", "road"),
    ("A snail went 7 inches in the morning and 8 inches at night. It wants to go 20 inches.", "How many inches does it still have to go?", 5, [5, 15, 13], f"20 {M} 7 {M} 8 = 5", "snail"),
    ("The green rope is 26 feet long. The red rope is 8 feet shorter.", "How many feet long is the red rope?", 18, [18, 34, 8], f"26 {M} 8 = 18", "snake"))]

U0 = [mix("Put in 3 lemons.", 3, 0, 0), mix("Put in 2 lemons and 2 cups of water.", 2, 2, 0), mix("Put in 4 lemons and 1 cup of water.", 4, 1, 0), mix("Put in 3 cups of water and 1 lemon.", 1, 3, 0), mix("Put in 5 lemons and 2 spoons of sugar.", 5, 0, 2),
    mix("Put in 1 lemon, 1 cup of water, and 1 spoon of sugar.", 1, 1, 1), mix("Put in 4 lemons, 3 cups of water, and 2 spoons of sugar.", 4, 3, 2), mix("Put in 6 cups of water and 5 lemons.", 5, 6, 0), mix("Put in 3 lemons and 4 cups of water. No sugar, please!", 3, 4, 0), mix("Put in 6 lemons, 7 cups of water, and 3 spoons of sugar.", 6, 7, 3)]
U1 = [tot("I want 3 peaches and 2 pears.", 3, "peach", 2, "pear", "lemon"), tot("Can I get 1 pineapple and 5 cherries?", 1, "pineapple", 5, "cherry", "peach"), tot("My dog ate my lunch! I want 4 peaches and 3 cherries.", 4, "peach", 3, "cherry", "pear"), tot("I want 6 strawberries and 2 bananas.", 6, "strawberry", 2, "banana", "pear"),
    tot("It is a pool party! We need 4 balls and 5 donuts.", 4, "ball", 5, "donut", "peach"), tot("We need 7 cups and 3 pizzas.", 7, "cup", 3, "pizza", "pear"), tot("Get me 8 cherries and 4 peaches for a pie.", 8, "cherry", 4, "peach", "banana"), tot("The monkeys want 9 bananas and 5 peaches.", 9, "banana", 5, "peach", "cherry"),
    tot("I want 6 ice creams and 7 cookies. I will share!", 6, "icecream", 7, "cookie", "cup"), tot("Our team won! We want 8 pizzas and 8 cups.", 8, "pizza", 8, "cup", "donut")]
U2 = [coins("One cup of lemonade is 5 cents.", 5, 5, 1, pic="e_lemonade"), coins("A peach is 7 cents.", 7, 5, 1, pic="e_peach"), coins("Ice cream is 10 cents.", 10, 10, 5, 1, pic="e_icecream"), coins("A big cup of lemonade is 12 cents.", 12, 10, 5, 1, pic="e_lemonade"), coins("A beach ball is 16 cents.", 16, 10, 5, 1, pic="e_ball"),
    coins("Popcorn is 18 cents a bag.", 18, 10, 5, 1, pic="e_popcorn"), coins("A bucket for the sand is 20 cents.", 20, 10, 5, pic="e_bucket"), coins("A slice of pizza is 25 cents.", 25, 10, 5, pic="e_pizza"), coins("A sun hat is 31 cents.", 31, 10, 5, 1, pic="hat_straw"), coins("A trip on the boat is 45 cents.", 45, 10, 5, pic="e_sailboat")]
def twice(text, a, b, c): return mix(text, 2 * a, 2 * b, 2 * c, sum=f"{a} + {a} = {2 * a}" + (f",  {b} + {b} = {2 * b}" if b else ""))
U3 = [twice("One pitcher takes 2 lemons. Make 2 pitchers.", 2, 0, 0), twice("One pitcher takes 3 cups of water and 1 lemon. Make 2 pitchers.", 1, 3, 0), twice("One pitcher takes 4 lemons. Make 2 pitchers.", 4, 0, 0),
    mix("Put in 2 lemons. Then put in 5 more lemons.", 7, 0, 0, sum="2 + 5 = 7"), mix("Put in 6 cups of water. Then put in 3 more cups.", 0, 9, 0, sum="6 + 3 = 9"), twice("One pitcher takes 3 lemons and 2 cups of water. Make 2 pitchers.", 3, 2, 0),
    mix("Put in 5 lemons. Put in 1 less cup of water than lemons.", 5, 4, 0, sum=f"5 {M} 1 = 4"), mix("Put in 4 cups of water, and 2 more lemons than cups.", 6, 4, 0, sum="4 + 2 = 6"), twice("One pitcher takes 5 lemons and 3 cups of water. Make 2 pitchers.", 5, 3, 0),
    mix("It is so hot! Put in 8 cups of water, half as many lemons, and 1 spoon of sugar.", 4, 8, 1, sum="4 + 4 = 8")]
U4 = [coins("Lemonade and a cookie. That is 26 cents.", 26, 25, 10, 5, 1, pic="e_lemonade"), coins("Two peaches at 15 cents each.", 30, 25, 10, 5, pic="e_peach", ), coins("A ball is 20 cents, and a bucket is 15 cents.", 35, 25, 10, 5, pic="e_ball"), coins("One cup is 10 cents. We want 4 cups.", 40, 25, 10, 5, pic="e_lemonade"),
    coins("Popcorn is 25 cents. We want 2 bags.", 50, 25, 10, pic="e_popcorn"), coins("A kite is 57 cents.", 57, 25, 10, 5, 1, pic="e_kite"), coins("A hat is 40 cents, and a sandwich is 25 cents.", 65, 25, 10, 5, pic="hat_straw"), coins("Three boat rides at 25 cents each.", 75, 25, 10, 5, pic="e_sailboat"),
    coins("The big umbrella is 81 cents.", 81, 25, 10, 5, 1, pic="e_beach"), coins("Lunch for everybody is 90 cents.", 90, 25, 10, 5, pic="e_pizza")]
U5 = [tale(*a) for a in (
    ("We made 30 cups of lemonade. We sold 12, and we drank 3.", "How many cups are left?", 15, [15, 18, 45], f"30 {M} 12 {M} 3 = 15", "lemonade"),
    ("Kim found 8 shells. Lee found 5 more shells than Kim.", "How many shells did Lee find?", 13, [13, 3, 21], "8 + 5 = 13", "shell"),
    ("There were 24 kids in the pool. Then 10 got out to eat, and 6 jumped in.", "How many kids are in the pool now?", 20, [20, 14, 8], f"24 {M} 10 + 6 = 20", "swim"),
    ("A crab has 10 legs, counting its claws. We saw 3 crabs.", "How many legs did we see?", 30, [30, 13, 20], "10 + 10 + 10 = 30", "crab"),
    ("The sandcastle has 4 towers with 2 flags on each one. The wind took 1 flag.", "How many flags are left?", 7, [7, 8, 5], f"8 {M} 1 = 7", "sandcastle"),
    ("The ice cream truck had 50 cones. It sold 20 at the park and 25 at the beach.", "How many cones are left?", 5, [5, 45, 30], f"50 {M} 20 {M} 25 = 5", "icecream"),
    ("We have 2 bags with 9 peaches in each. We put 10 of them in a pie.", "How many peaches are left?", 8, [8, 18, 1], f"9 + 9 {M} 10 = 8", "peach"),
    ("35 people sat on the grass to see the fireworks. Then 15 more came with chairs.", "How many people came to see them?", 50, [50, 20, 40], "35 + 15 = 50", "star"),
    ("Sam jumped 11 waves. Pam jumped 4 fewer than Sam.", "How many waves did they jump together?", 18, [18, 7, 15], "11 + 7 = 18", "sea"),
    ("A lemon has 8 seeds. We used 2 lemons, and we took out 13 seeds.", "How many seeds are still in the lemonade?", 3, [3, 16, 21], f"8 + 8 {M} 13 = 3", "lemon"))]

A0 = [box(t, w, s) for t, w, s in (
    ("Pick 4 apples.", dict(apple=4), ["apple", "leaf"]), ("Pick 2 pumpkins and 1 apple.", dict(pumpkin=2, apple=1), ["apple", "pumpkin", "corn"]), ("Get 5 nuts. Get 1 leaf.", dict(nut=5, leaf=1), ["leaf", "nut", "apple"]), ("Pick 6 apples. Do not pick corn.", dict(apple=6), ["corn", "apple", "pumpkin"]),
    ("Get 3 corn and 3 pumpkins.", dict(corn=3, pumpkin=3), ["pumpkin", "corn", "apple"]), ("Get 7 red leaves for the class.", dict(maple=7), ["leaf", "maple", "nut"]), ("The squirrel wants 8 acorns.", dict(acorn=8), ["acorn", "nut", "corn"]), ("Get 1 hay and 5 pumpkins.", dict(hay=1, pumpkin=5), ["hay", "pumpkin", "corn"]),
    ("Pick 4 apples, 3 pears, and 1 pumpkin.", dict(apple=4, pear=3, pumpkin=1), ["pear", "apple", "pumpkin"]), ("Get 9 apples for apple pie. Yum!", dict(apple=9), ["pie", "apple", "leaf"]))]
A1 = [weigh("The pumpkin weighs 6 pounds.", 6), weigh("The pumpkin weighs 8 pounds.", 8), weigh("The pumpkin weighs 5 pounds.", 5), weigh("The bag of apples weighs 7 pounds.", 7, pic="apple"), weigh("This big pumpkin weighs 11 pounds.", 11), weigh("The basket weighs 9 pounds.", 9, pic="basket"),
    weigh("A bag of corn weighs 12 pounds.", 12, have=(10, 5, 1), pic="corn"), weigh("The cat sat on the scale! He weighs 13 pounds.", 13, have=(10, 5, 1), pic="cat"), weigh("The giant pumpkin weighs 20 pounds.", 20, have=(10, 5)), weigh("This is the winner! It weighs 26 pounds.", 26, have=(10, 5, 1))]
A2 = [fill("The basket holds 10 apples. It has 8 in it. Fill it up!", "apple", 8, 2), fill("We need 10 pumpkins. We have 4 so far.", "pumpkin", 4, 6), fill("There are 9 ears of corn. Make it 12.", "corn", 9, 3), fill("The squirrel has 7 acorns. It wants 13 before winter.", "acorn", 7, 6), fill("The pie needs 11 apples. There are 5 on the table.", "apple", 5, 6),
    fill("The wagon has room for 14 pumpkins. It has 6 on it. Load the rest!", "pumpkin", 6, 8), fill("There are 8 pies for the fair. Make it 15.", "pie", 8, 7), fill("I have 9 red leaves. I need 17 for my book. Can you help?", "maple", 9, 8), fill("The scarecrow can see 11 crows. I mean corn! Make it 16.", "corn", 11, 5), fill("There are 13 mugs of cider. Make it 20.", "mug", 13, 7)]
A3 = [tens("We need {} pumpkins for the fair.", "pumpkin", 12), tens("The horses want {} apples.", "apple", 25), tens("Please pick {} ears of corn.", "corn", 34), tens("Every kid gets a pumpkin. There are {} kids.", "pumpkin", 19), tens("The squirrels ate {} acorns. Bring them the same again!", "acorn", 41),
    tens("Grandpa wants {} apples to make cider.", "apple", 53), tens("The maze needs {} ears of corn.", "corn", 60), tens("We sold {} pumpkins on Saturday. Show me how many that is.", "pumpkin", 47), tens("The school wants {} red leaves for the wall.", "maple", 72), tens("There are {} people in line, and all of them want pie.", "pie", 38)]
A4 = [weigh("One pumpkin weighs 4 pounds. The other weighs 3 pounds.", 4, 3), weigh("Two pumpkins weigh 5 pounds each.", 5, 5), weigh("One pumpkin weighs 8 pounds. The little one weighs 2 pounds.", 8, 2), weigh("Two pumpkins weigh 7 pounds each.", 7, 7, have=(10, 5, 1)), weigh("One weighs 9 pounds. The other weighs 6 pounds.", 9, 6, have=(10, 5, 1)),
    weigh("One bag of apples weighs 5 pounds. We have 3 bags.", 5, 5, 5, have=(10, 5, 1), pic="apple"), weigh("They weigh 10 pounds, 4 pounds, and 3 pounds.", 10, 4, 3, have=(10, 5, 1)), weigh("One weighs 12 pounds. The other weighs 9 pounds.", 12, 9, have=(10, 5, 1)), weigh("They weigh 6 pounds, 6 pounds, and 6 pounds.", 6, 6, 6, have=(10, 5, 1)), weigh("One is huge! It weighs 25 pounds. The other weighs 8 pounds.", 25, 8, have=(10, 5, 1))]
A5 = [tale(*a) for a in (
    ("We picked 34 apples in the morning and 25 after lunch.", "How many apples did we pick?", 59, [59, 9, 69], "34 + 25 = 59", "apple"),
    ("There were 60 pumpkins in the field. People took home 42.", "How many pumpkins are left?", 18, [18, 28, 102], f"60 {M} 42 = 18", "pumpkin"),
    ("The squirrel hid 45 nuts. It found only 38 of them.", "How many nuts are still lost?", 7, [7, 83, 17], f"45 {M} 38 = 7", "squirrel"),
    ("The hay ride took 27 people. The next ride took 27 people too.", "How many people had a ride?", 54, [54, 44, 0], "27 + 27 = 54", "hay"),
    ("The corn maze has 80 steps. We walked 35 steps, and then we sat down.", "How many steps are left?", 45, [45, 55, 35], f"80 {M} 35 = 45", "corn"),
    ("Jack dug up 16 bones in the pumpkin patch. The day before, he dug up 19.", "How many bones did Jack dig up?", 35, [35, 3, 25], "16 + 19 = 35", "bone"),
    ("The tree had 90 leaves. The wind blew 40 of them down, and I took 1.", "How many leaves are still on the tree?", 49, [49, 50, 51], f"90 {M} 41 = 49", "maple"),
    ("We baked 24 pies. The fair wants 50 pies.", "How many more pies do we have to bake?", 26, [26, 74, 36], f"50 {M} 24 = 26", "pie"),
    ("The scarecrow scared 13 birds on Monday, 13 on Tuesday, and 10 on Friday.", "How many times did a bird get scared?", 36, [36, 26, 23], "13 + 13 + 10 = 36", "scarecrow"),
    ("One pumpkin has 100 seeds. We planted 60 and ate 15.", "How many seeds are left?", 25, [25, 40, 45], f"100 {M} 60 {M} 15 = 25", "pumpkin"))]
SEASONS = dict(
    winter=[("Dress a snowman", ["K.CC.5", "RF.K.3c"], W0), ("Warm things", ["K.OA.2", "RF.K.4"], W1), ("Fill it up", ["1.OA.8", "RF.1.4a"], W2), ("Buttons", ["1.OA.6", "RF.1.4a"], W3), ("Sled rides", ["2.MD.8", "RF.1.4a"], W4), ("Snow stories", ["2.OA.1", "RL.2.1"], W5)],
    spring=[("Egg hunt", ["K.CC.5", "RF.K.3c"], G0), ("Flowers, please", ["K.OA.2", "RF.K.4"], G1), ("Plant a row", ["2.OA.4", "RF.1.4a"], G2), ("Rainy stories", ["1.OA.1", "RF.1.4a"], G3), ("Equal rows", ["2.OA.4", "RF.1.4a"], G4), ("How tall?", ["2.MD.5", "RL.2.1"], G5)],
    summer=[("Lemonade", ["K.CC.5", "RF.K.4"], U0), ("Picnic", ["K.OA.2", "RF.K.4"], U1), ("Pay with coins", ["2.MD.8", "RF.1.4a"], U2), ("Two pitchers", ["1.OA.6", "RF.1.4a"], U3), ("Busy stand", ["2.MD.8", "RF.1.4a"], U4), ("Beach stories", ["2.OA.1", "RL.2.1"], U5)],
    fall=[("Pick and pack", ["K.CC.5", "RF.K.3c"], A0), ("On the scale", ["1.OA.7", "RF.K.4"], A1), ("Fill the wagon", ["1.OA.8", "RF.1.4a"], A2), ("Tens of pumpkins", ["1.NBT.2", "RF.1.4a"], A3), ("Both sides", ["1.OA.7", "RF.1.4a"], A4), ("Harvest stories", ["2.NBT.5", "RL.2.1"], A5)])
