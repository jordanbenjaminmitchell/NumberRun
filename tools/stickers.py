"""The pictures and short sentences on the 96 Blocky Blaster stickers. Writes blocky/data/pictures.json, spoken.json, the texts in cards.json and docs/Catalog.md.

id | how hard (0 easy, 1 middle, 2 tricky) | when | then | what the voice reads | the exact rule
Pictures:  =rrgy a full row   |rrr a full column   #a/b a bit of the board   ~a/b a piece on its cardboard   %a/b a piece in the hand
  r y g b colors   w any block   m two triangles of two colors   1 2 3 4 a triangle in red, yellow, green, blue   5 8 the red or blue one that fits it   * a blast   . empty   (5) a block with that sticker on it   capital letter: just placed
  s5 a big sticker   p1 p2 p3 how many extra points, in stars   n3 every third piece   cap a bottle cap   save the streak is safe   clock"""
import json, re
from pathlib import Path
T = """
0|0|=bbbbb|s1|Fill a line with only blue, and you get a moon.|A line of only blue blocks puts a Moon on your next pieces.
1|1|=rygbr|s2 s4|A line with all four colors brings a star and a rainbow.|A line with all 4 colors puts a Star and a Rainbow on your next pieces.
2|0|=yyyyy|p3:x3|A line with just one color gives lots of extra points.|A line with just one color: the whole move counts x3.
3|2|=rrrrr =ggggg|p2|A colorful line makes the next line worth more.|The color bonus of your last line is added to this one.
4|1|=gggyg|p3:x10|One wrong color in a line? It still counts as all one color.|A line with just 1 wrong color still gets the x10 color bonus.
5|1|=rrrrr|#***/***/***|A line with a lot of red goes boom in the middle.|A line with 5 or more red blocks blasts 3 by 3 squares in the middle.
6|0|=wbwbw|p1:+35|Every blue block in a line gives extra points.|Every blue block in a full line: +35 points.
7|0|=yywyy|s17 p3|Four yellow blocks in a line open a treasure of points.|A line with 4 or more yellow blocks: +100 to +999 points, by luck.
8|0|=gwggw|p2|Every green block in a line makes your points grow.|Every green block in a full line: points x1.15.
9|0|=ggggg|cap|A line with a lot of green gives you a bottle cap.|A line with 5 or more green blocks: 1 bottle cap, for new stickers.
10|1|=rrrrr|save|A line with a lot of red keeps your streak safe.|A line with 5 or more red blocks keeps your streak through one miss.
11|2|=ywwwy|#***/*.*/***|Yellow at both ends of a line? The whole edge goes boom.|A line with yellow at both ends blasts the outer edge of the board.
12|0|=rrbbr|p2:x2|A line with just two colors counts double.|A line with exactly 2 colors: line points x2.
13|1|=bwwwb|s3|The same color at both ends of a line? You get a lightning bolt.|A line with the same color at both ends puts a Lightning on your next pieces.
14|1|=rygbr|p3:x4|A line with all four colors gives lots of extra points.|A line with all 4 colors: the whole move counts x4.
15|1|=wyyw|s24|Two yellow blocks in the middle of a line bring a big bright star.|Two yellow blocks side by side in the middle of a line put a Supernova on your next pieces.
16|1|=rrrrw =rrrwr|p2:x2|Two lines in a row with the same main color count double.|Two lines, one after the other, with the same main color: the move counts x2.
17|1|=bbbbb|s11 s11|A line with a lot of blue brings two copy blocks.|A line with 5 or more blue blocks puts 2 Clones on your next pieces.
18|1|=rrgrr|s6|Just one green block in a line? You get a diamond.|A line with exactly 1 green block puts a Diamond on your next pieces.
19|2|=rbrbr|p3:x4|A line where neighbors are never the same color gives lots of points.|A line where no 2 neighbors have the same color: the move counts x4.
20|1|s33 =wwwww|p2:x2|A line full of the spotlight color counts double.|A line with mostly the spotlight color of this board: line points x2.
21|0|=wrwrw|p1:+35|Every red block in a line gives extra points.|Every red block in a full line: +35 points.
22|0|=wywyw|p1:+35|Every yellow block in a line gives extra points.|Every yellow block in a full line: +35 points.
23|0|=wgwgw|p1:+35|Every green block in a line gives extra points.|Every green block in a full line: +35 points.
24|2|=rrygbyggb|p3:x6|Two of every color in one line? Wow, that is a lot of points.|A line with at least 2 of every color: the move counts x6.
25|1|#gR|#gG|Sometimes your piece copies the color next to it.|1 time in 3, a piece takes the color of the block next to it.
26|0|n3|%rr/r.|Every third piece turns red.|Every 3rd piece you place turns red.
27|0|%1|%4|Your triangles turn blue.|Triangles turn blue when you place them.
28|0|%www/.ww|%yyy/.yy|Big pieces turn yellow.|Pieces with 5 or more blocks turn yellow.
29|1|=wwwww|%gg/gg|After a line, your next piece turns green.|While you are on a streak, every piece you place turns green.
30|0|n4|%ry/gb|Every fourth piece gets all the colors.|Every 4th piece is painted in all 4 colors.
31|1|n3|s33 %ww|Every third piece gets the spotlight color.|Every 3rd piece turns into the spotlight color of this board.
32|0|#W../W../...|#B../B../...|Pieces at the left side turn blue.|Pieces at the left edge turn blue.
33|0|#.../.../.WW|#.../.../.RR|Pieces at the bottom turn red.|Pieces that touch the bottom edge turn red.
34|0|%rr|p1:+10|Red blocks give more points when you put them down.|Every red block you place: +10 points.
35|0|%yy|#y(5)|Yellow blocks can turn into gold.|1 time in 3, a yellow block you place turns into Gold.
36|0|#bRg/.y.|p1:+15|Different colors next to each other give points.|+15 points for every neighbor in another color.
37|0|#.r./gYb/.r.|#.y./yYy/.y.|Yellow blocks paint their neighbors yellow.|Yellow blocks paint the 4 blocks around them yellow.
38|0|#r.y/.../g.b|p1:+25|The more colors on the board, the more points.|+25 points on every move for each color on the board.
39|0|%rr/rr|s15|Place a big red piece, and you get a rocket.|A piece with 4 or more red blocks puts a Rocket on your next pieces.
40|1|%4 %8|#.*./*b*/.*.|A blue triangle that finds its partner goes boom.|Two triangles that fit together, one of them blue, blast the 4 squares around them.
41|0|%rb/y.|p2:x1.6|Pieces with many colors give more points.|A piece with 2 or more colors: the move counts x1.6.
42|0|#.r./.G./.b.|#.g./.G./.g.|Green pieces paint up and down.|Green pieces paint everything above and below them green.
43|1|#ggg/g.g/ggg|s25|Eight green blocks on the board bring good luck.|8 or more green blocks on the board put a Lucky on your next pieces.
44|1|#Yr|s29|Put yellow next to red, and a comet comes.|A yellow block placed next to a red one puts a Comet on your next pieces.
45|1|#bbb/bBb|s27|Many neighbors of the same color bring a paint splash.|5 or more neighbors of the same color put a Paint on your next pieces.
46|0|#.../rBg/...|#.../bBb/...|Blue pieces paint from side to side.|Blue pieces paint their whole row blue.
47|1|#rr/Rr|s8|Red next to a lot of red brings fire.|A red piece next to 3 or more red blocks puts a Fire on your next pieces.
48|0|~ww(0)|#***/*(0)*/***|More bombs. They blow up the blocks around them.|About 1 in 6 plain blocks on your new pieces becomes a Bomb.
49|0|~ww(1)|s2 p3|More moons. A moon makes the next star worth more.|About 1 in 6 plain blocks on your new pieces becomes a Moon.
50|0|~ww(2)|p2:+150|More stars. Every star gives extra points.|About 1 in 6 plain blocks on your new pieces becomes a Star.
51|0|~ww(3)|#.*./.(3)./.*.|More lightning. It zaps everything up and down.|About 1 in 6 plain blocks on your new pieces becomes a Lightning.
52|0|~ww(4)|p1:+70|More rainbows. They fit every color.|About 1 in 6 plain blocks on your new pieces becomes a Rainbow.
53|0|~ww(5)|p2:+125|More gold. Gold gives extra points.|About 1 in 6 plain blocks on your new pieces becomes Gold.
54|0|~ww(6)|p2:x1.5|More diamonds. They make your points grow.|About 1 in 6 plain blocks on your new pieces becomes a Diamond.
55|0|~ww(8)|#www/w(8)w/www p1|More fire. Hot blocks give more points.|About 1 in 6 plain blocks on your new pieces becomes a Fire.
56|0|~ww(7)|#.b*/.**/r*.|More ice. It clears blocks of the same color that touch.|About 1 in 6 plain blocks on your new pieces becomes an Ice.
57|0|~ww(9)|#*****/*****/**(9)**/*****/*****|More black holes. That is the biggest boom of all.|About 1 in 6 plain blocks on your new pieces becomes a Black Hole.
58|0|~ww(10)|p3:x2|More double points.|About 1 in 6 plain blocks on your new pieces becomes a Multiplier.
59|0|~ww(11)|p2|More copy blocks. They do the last special again.|About 1 in 6 plain blocks on your new pieces becomes a Clone.
63|0|~ww(15)|#.../**(15)/...|More rockets. A rocket clears the whole line.|About 1 in 6 plain blocks on your new pieces becomes a Rocket.
65|0|~ww(16)|#w../.../..w p1:+3|More space rocks. Empty places give points.|About 1 in 6 plain blocks on your new pieces becomes a Meteor.
67|0|~ww(17)|#...../.***./.***./.***.|More treasure. It goes boom in a surprise place.|About 1 in 6 plain blocks on your new pieces becomes a Treasure.
69|0|~ww(29)|#*w*/.*w/w.*|More comets. They clear every block of one color.|About 1 in 6 plain blocks on your new pieces becomes a Comet.
73|0|~ww(25)|p3:+1,500|More lucky clovers. Sometimes you win big.|About 1 in 6 plain blocks on your new pieces becomes a Lucky.
75|0|~ww(24)|p2|More big bright stars. They pay your last line again.|About 1 in 6 plain blocks on your new pieces becomes a Supernova.
77|0|~ww(28)|s0 s3 s15|More planets. A planet starts all the other stickers.|About 1 in 6 plain blocks on your new pieces becomes a Galaxy.
79|0|n3|~w(15)|There is always a rocket on the last piece.|The 3rd of your three pieces always carries a Rocket.
82|0|~1 ~2|s1 s2|Your triangles carry a moon and a star.|Triangles on your new pieces carry a Moon and a Star.
83|1|s33 ~ww|~(2)w|Pieces in the spotlight color carry a star.|Every piece in the spotlight color of this board carries a Star.
85|1|n3|~(4)ww|Again and again, a rainbow comes on your first piece.|Every 3rd time you get new pieces, the 1st one carries a Rainbow.
87|0|=wwwww|p2:+100|Lines from side to side give more points.|Every full row: +100 points.
89|0|#WWW/.../...|s17|Fill the top line, and you get a treasure.|Filling the top row puts a Treasure on your next pieces.
95|1|#WWW/.../...|#.../.../***|Fill a line, and the line across from it goes boom too.|Every full line also blasts the line across the board from it.
99|2|=wwwww =wwwww|p3:x5|Fill the same line two times for lots of points.|The same row or column, two times in a row: the move counts x5.
105|1|=ww(1)ww|p3:x3|A line with a moon in it gives lots of points.|A line with a Moon in it: color bonus x3.
109|2|=rrbbw|p2|As many of one color as of another? More points.|A line where 2 colors tie for the most: color bonus +2.
115|1|#www/w.w/www|p3:x3|When the box is very full, lines give lots of points.|A line while the board is more than half full: the move counts x3.
119|0||wwww|p2:+100|Lines up and down give more points.|Every full column: +100 points.
120|0|=wwmww|p3:+300|Two triangles in one square? That line gives lots of points.|A line with a square made of 2 colors of triangles: +300 points.
125|0|%w|p2:+120|Tiny pieces give big points.|A piece with just 1 block: +120 points.
129|2|=wwwww =wwwww =wwwww|s10|Three lines at once bring double points.|3 or more lines in one move put a Multiplier on your next pieces.
135|0|%ww/ww|p2:+90|Square pieces give more points.|Square pieces: +90 points for every block along one side.
139|1|=wwwww|p3:+350|One line, with no stickers in it, gives lots of points.|Exactly 1 line and no special blocks: +350 points.
145|1|=wwwww %m|p3:+4|After a line, put two triangles together for lots of points.|Two triangles that fit together while you are on a streak: multiplier +4.
149|1|#rrr/.../.Y.|p2:x1.8|No neighbor of the same color? More points.|A piece with no neighbor of the same color: the move counts x1.8.
155|2|s33 =wwwww|p2:+100|Lines in the spotlight color make all your lines worth more.|+100 points on every line for each spotlight line you made on this board.
159|0|n1|~rr/rr|You get a lot more red pieces.|Most of your new pieces are red.
165|0|n1|~1 ~5|You always get two triangles that fit together.|Every time you get new pieces, two of them are triangles that fit together.
190|0|~ww/w.|~ww/.w|A new button turns your piece around, like in a mirror.|The Flip button mirrors one of your pieces, once for every three pieces.
240|0|=wwwww|#yyy/y.y/yyy|Fill a line, and the edge turns yellow.|After every line, all blocks at the outer edge turn yellow.
279|0|s36|~(0)(2)(15)|Tap the spark, and blocks on the board turn into surprises.|You get 2 Wild Sparks on every board. Each one turns some plain blocks into special ones.
300|1|=(5)w(5)w(5)|save|Three gold blocks at once save you when the box is full.|3 or more Gold blocks in one move give you 1 rescue: new pieces when nothing fits.
317|0|n6|s32:35|A spaceship comes and picks up a lot of blocks.|After every 6th piece, a UFO beams up the fullest column.
318|0|%1 %5|s15|Put two triangles together, and a rocket flies.|Two triangles that fit together fire a Rocket along that row.
348|1|clock|p2:+5|A little more time when the clock runs out.|When the clock reaches zero, you get 5 more seconds, once on every board.
"""
# The special blocks: what happens | what the voice reads. In the order of SPECIAL_NAMES in CardCatalog.gd.
BLOCKS = """
#***/*(0)*/***|A bomb. It blows up the blocks around it.
s2 p3|A moon. It makes the next star worth more.
p2:+150|A star. It gives extra points.
#.*./.(3)./.*.|Lightning. It zaps everything up and down.
=rygb p1:+70|A rainbow. It fits every color.
p2:+125|Gold. It gives extra points.
p2:x1.5|A diamond. It makes your points grow.
#.b*/.**/r*.|Ice. It clears blocks of the same color that touch.
#www/w(8)w/www p1|Fire. Hot blocks give more points.
#*****/*****/**(9)**/*****/*****|A black hole. That is the biggest boom of all.
p3:x2|Double points!
p2|A copy block. It does the last special again.
#r*./.*b/*.g|A laser. It cuts one block out of every row.
p1 p3|Jelly! How many points? It is a surprise.
#(14)../.**/.**|An echo. It goes boom on the other side.
#.../**(15)/...|A rocket. It clears the whole line.
#w../.../..w p1:+3|A space rock. Empty places give points.
#...../.***./.***./.***.|A treasure. It goes boom in a surprise place.
=rygb p1:+90|A whirl. It fits every color.
s0 s3 p2:+85|An alien. The more surprises at once, the more points.
#*.*.*/.***./**(20)**/.***./*.*.*|A magic ring. It goes boom in eight directions.
#*../.(21)./..*|A crystal. It cuts from corner to corner.
#..*/.(22)./*..|A magnet. It cuts from corner to corner.
#(23)../.../..*|A crown. It clears a corner far away.
=wwwww p2|A big bright star. It pays your last line again.
p3:+1,500|A lucky clover. Sometimes you win big.
#(26).*/.*./*..|A clock. All the clocks go away together.
#rgy/b(27)r/gyb #bbb/b(27)b/bbb|Paint. It paints the blocks around it.
s0 s3 s15|A planet. It starts all the other surprises.
#*w*/.*w/w.*|A comet. It clears every block of one color.
p2:+120|Two arrows. They give extra points.
p2:+180|A shield. It gives extra points.
#.*./.*./.*.|A spaceship. It picks up a whole line of blocks.
""".strip().split("\n")
root = Path(__file__).resolve().parents[1]
cards = json.loads((root / "blocky/data/cards.json").read_text()); pics = {}; spoken = {}
for line in T.strip().split("\n"):
    k, rest = line.split("|", 1); tier, rest = rest.split("|", 1)
    column = rest.startswith("|"); parts = (rest[1:] if column else rest).split("|")
    if column: parts[0] = "|" + parts[0]
    when, then, say, rule = parts; c = cards[int(k)]
    pics[k] = {"tier": int(tier), "when": when.split(" "), "then": then.split(" "), "say": say}
    c["desc"] = ("ACTIVE TOOL: " if k == "279" else "") + rule; spoken[k] = c["name"] + ". " + say
    # The round sticker is what you get, or else what it is about
    s = [re.match(r"s(\d+)", t) for t in then.split(" ") + when.split(" ")]; s = [int(m[1]) for m in s if m]
    c["icon"] = s[0] if s else {"cap": 5, "save": 31}.get(then.split(" ")[0], 0 if "*" in then else 27 if then[0] in "%#" else 2)
    if k == "317": pics[k]["then"] = ["s35"]; c["icon"] = 35
    if k == "35": c["icon"] = 5
    if k == "79": c["icon"] = 15
    if k == "83": c["icon"] = 2
    if k == "85": c["icon"] = 4
    if k in ("190",): c["icon"] = 30
    if k == "348": c["icon"] = 26
    if k in ("159",): c["icon"] = 27
    if k == "279": c["icon"] = 36
    if when[0] == "~" and "(" in when: c["icon"] = int(re.search(r"\((\d+)\)", when)[1])
for i, line in enumerate(BLOCKS):
    then, say = line.split("|"); pics["b%d" % i] = {"tier": 0, "when": ["~(%d)" % i], "then": then.split(" "), "say": say}; spoken["b%d" % i] = say
assert len(BLOCKS) == 33
(root / "blocky/data/pictures.json").write_text(json.dumps(pics, indent="\t") + "\n")
(root / "blocky/data/spoken.json").write_text(json.dumps(spoken, indent="\t") + "\n")
(root / "blocky/data/cards.json").write_text(json.dumps(cards, ensure_ascii=False, indent=2))
doc = ["# The 96 active stickers\n", "Every sticker shows a picture of when it works and what it brings, and the voice reads one short sentence. This is the exact rule behind each one.\n\nThe full data file retains older entries for save compatibility."]
for r, n in enumerate(["Common", "Uncommon", "Rare", "Epic", "Legendary"]):
    doc.append("\n## " + n + "\n")
    doc += ["- **%s** - %s" % (cards[int(k)]["name"], cards[int(k)]["desc"].replace("ACTIVE TOOL: ", "")) for k in pics if k[0] != "b" and cards[int(k)]["rank"] == r]
(root / "docs/Catalog.md").write_text("\n".join(doc) + "\n")
print(len(pics) - 33, "stickers")
