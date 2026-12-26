"""Make every spoken line. Usage: python3 tools/voices.py folder/with/kokoro-v1.0.onnx/and/voices-v1.0.bin [--missing] [name ...]
Needs Python 3.12 with kokoro-onnx, misaki[en] and lameenc. See CREDITS.md."""
import sys
from pathlib import Path
out = Path(__file__).resolve().parents[1] / "voice"
W = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
def num(n):
    if n == 100: return "one hundred"
    return W[n] if n <= 20 else {2:"twenty",3:"thirty",4:"forty",5:"fifty",6:"sixty",7:"seventy",8:"eighty",9:"ninety"}[n//10] + ("" if n % 10 == 0 else " " + W[n % 10])
def clock(v):
    h, m = (v // 60) % 12 or 12, v % 60
    return W[h] + (" o'clock" if m == 0 else " oh " + W[m] if m < 10 else " " + num(m))
L = {}
for n in range(21):
    L[f"get_{n}"] = f"Get to {num(n)}!"; L[f"have_{n}"] = f"You have {num(n)}."
    for d in range(1, 11):
        if n + d <= 20: L[f"ask_{n}_p{d}"] = f"What is {num(n)} plus {num(d)}?"; L[f"eq_{n}_p{d}"] = f"{num(n)} plus {num(d)} makes {num(n+d)}!".capitalize()
        if n - d >= 0: L[f"ask_{n}_m{d}"] = f"What is {num(n)} take away {num(d)}?"; L[f"eq_{n}_m{d}"] = f"{num(n)} take away {num(d)} makes {num(n-d)}!".capitalize()
for v in range(0, 720, 5):
    L[f"tget_{v}"] = f"Get to {clock(v)}!"; L[f"tis_{v}"] = f"It's {clock(v)}."
for d in (5, 10, 15, 20, 30, 60):
    w = "one hour" if d == 60 else num(d) + " minutes"
    L[f"t_p{d}"] = f"Plus {w}."; L[f"t_m{d}"] = f"Go back {w}."
L |= dict(how="Run into a number to grab it. Tap to jump over it!", numbers="Number journey!", clocks="Clock journey!", paint="Paint your number!",
  again="Keep running!", toobig="That's too many!", toosmall="You don't have enough to take away!", tfar="That's too far!",
  win0="You did it!", win1="Hooray! You got it!", win2="Amazing running!", win3="Great math!")
L |= dict(asktime="What time will it be?", gate="Get to the time on the gate!", choose="Grab it, or jump over it?", yes0="Yes!", yes1="That's right!", yes2="You got it!",
  almost="Good try!", boss="Uh oh! A silly monster is holding the gate!", bosswin="Bonk! You got past the monster!", shop="Star shop! Pick something to wear.",
  poor="Run some more to get more stars!", settings="Settings.", pace_wait="Wait for me.", pace_slow="Turtle speed.", pace_fast="Rabbit speed.",
  s_guess="Guess first.", s_big="Big words.", s_contrast="Easy to see.", s_calm="Calm mode.", s_slowvoice="Slow talking.")
for n in range(101):
    L[f"get_{n}"] = f"Get to {num(n)}!"; L[f"have_{n}"] = f"You have {num(n)}."; L[f"wi_{n}"] = f"What is {num(n)},"
    L[f"now_{n}"] = f"That makes {num(n)}!"; c = "cent" if n == 1 else "cents"
    L[f"cget_{n}"] = f"Get to {num(n)} {c}!"; L[f"cnow_{n}"] = f"That makes {num(n)} {c}!"
for d in (1, 2, 3, 4, 5, 10, 20, 25, 30, 40, 50):
    L[f"pl_{d}"] = f"plus {num(d)}?"; L[f"mi_{d}"] = f"take away {num(d)}?"
for d, w in ((1, "a penny"), (5, "a nickel"), (10, "a dime"), (25, "a quarter")):
    L[f"cpl_{d}"] = f"plus {w}?"; L[f"cmi_{d}"] = f"take away {w}?"
STORY = dict(num_1="Welcome to Sunny Meadow! Bramble is hiding Bunny. Let's run!", num_2="Dive into Coral Bay! Old Crab won't let Octopus go.", num_3="Yum, Candy Land! Cake Grump has Bear.", num_4="Blast off to Star Moon! Make a ten to get past Longshanks.",
  clock_1="Welcome to Clock Town! Tick Tock locked Owl in the tower. Mind the time!", clock_2="Brr, Snowy Peaks! Shag the yeti has Penguin.", clock_3="Back to Sunny Meadow! Bunny got lost in time.", clock_4="Up to Star Moon! Read the clocks to get past Longshanks.",
  puz_1="Welcome to Balance Peak! Shag jammed the scale. Make both sides equal.", puz_2="Tower Town! Stack blocks to reach Owl.", puz_3="Cannon Moon! Launch the right numbers past Longshanks.", puz_4="Mix it up in Candy Land! Every machine is here.",
  big_1="Candy Land bakes by the ten! Jump by tens to find Bear.", big_2="Coral Bay is full of big numbers. Octopus needs you!", big_3="Snowy Peaks! Skip count up the hill to Penguin.", big_4="It's market day in Clock Town! Use your coins to help Owl.",
  times_1="It's an egg hunt in Sunny Meadow! Put the same number in every basket.", times_2="Welcome to Carrot Farm! Corvin the crow is after Chick. Plant in rows.", times_3="Leap Moon! Help Frog hop the same size every time.", times_4="It's the Times Market! Show Tick Tock what you know.")
for k, s in STORY.items(): L["story_" + k] = s
L |= dict(big="Big numbers!", saved="You saved a friend!", duo="Two players!", race="Ready, set, go!", team="Work together! Add your numbers to make the team number.", both="You did it together!", p1="Blue player wins!", p2="Orange player wins!", hold="Almost! One more try together.")
L |= dict(puzzles="Physics puzzles!", do_balance="Put blocks on the empty side. Make both sides equal!", do_stack="Stack the blocks up to the flag!", do_launch="Load a ball, aim, and launch it into the tank!",
  equal="Both sides are equal!", tower="Your tower is just right!", tank="You filled the tank just right!", balloon="Balloons take weight away!", hint="Try the glowing one.", takeoff="Try taking one off.")
for n in range(1, 100): L[f"w_{n}"] = num(n) + ","
L |= dict(w_hundred="hundred,", w_thousand="thousand,", w_million="million,", w_morethan="More than", mega="Big Number! How high can you go?", which="Which one makes more?",
  m_100="Wow! One hundred!", m_1000="Amazing! One thousand!", m_10000="Ten thousand! Wow!", m_100000="One hundred thousand!", m_million="One million! That is huge!",
  m_10million="Ten million! Unbelievable!", m_100million="One hundred million! Almost there!", m_win="You did it! Nine hundred ninety nine million, nine hundred ninety nine thousand, nine hundred ninety nine! The biggest number!")
AB = [(a, b) for a in range(2, 7) for b in (2, 3, 4, 5, 6, 10)]
for a, b in AB:
    n = a * b; L[f"gr_{a}_{b}"] = f"Make {num(a)} groups of {num(b)}."; L[f"ar_{a}_{b}"] = f"Plant {num(a)} rows of {num(b)}."; L[f"rows_{a}_{b}"] = f"Plant {num(n)} carrots in {num(a)} rows."
    L[f"tm_{a}_{b}"] = f"{num(a)} times {num(b)} makes {num(n)}!".capitalize(); L[f"tq_{a}_{b}"] = f"What is {num(a)} times {num(b)}?"; L[f"any_{n}"] = f"Plant {num(n)} carrots. Use more than one row!"; L[f"hop_{n}"] = f"Hop to {num(n)}! Pick one jump size."
L |= dict(times="Times tables!", howmany="How many altogether?", countagain="Let's count again.", toofar="Oops, too far! Try another jump size.", notyet="Not quite yet. Look at the rows.", onemore="Use more than one row.",
  build="Build your own!", canwin="Ready to play!", needmore="Add more blocks.", daily="Today's journey! Five stops.", dailynext="Next stop!", dailydone="You finished today's journey! Pick a sticker.", dailyall="All done for today. See you tomorrow!", stickers="Your sticker book!")
L |= dict(addup="Add it up! Grab the blocks, and make the biggest number you can!", add_go="Keep going! Make it even bigger!", add_made="Look! You made,", add_best="That is your biggest number ever!")
# Whole phrases, so a long number sounds like one number: "nine hundred" "eighty seven million" "six hundred" "fifty four thousand" "twenty one"
for n in range(1, 100): L[f"wm_{n}"] = num(n) + " million,"; L[f"wk_{n}"] = num(n) + " thousand,"; L[f"we_{n}"] = num(n) + "."
for n in range(1, 10): L[f"wh_{n}"] = W[n] + " hundred,"; L[f"whe_{n}"] = W[n] + " hundred."
L |= dict(wke="thousand.", wme="million.", s_full="Read the whole number.")
for d in (6, 7, 8, 9, 11, 12): L[f"pl_{d}"] = f"plus {num(d)}?"
L |= dict(bonk0="Bonk! Right on the head!", bonk1="Boing! Look at those dizzy eyes!", bonk2="Oopsie! Seeing stars!", bonk3="Bonk! Now he is all wobbly!", tickle0="Hee hee! That tickles!", tickle1="Ha ha ha! Stop that!")
# Shapes and fractions
FR = {2: ("half", "halves"), 3: ("third", "thirds"), 4: ("fourth", "fourths"), 5: ("fifth", "fifths"), 6: ("sixth", "sixths"), 8: ("eighth", "eighths")}
def frac(a, b): return f"{W[a]} {FR[b][a > 1]}"
for b in FR:
    for a in range(1, b): L[f"fn_{a}_{b}"] = frac(a, b).capitalize() + "!"; L[f"color_{a}_{b}"] = f"Color {frac(a, b)}!"
for b in (3, 4, 5, 6, 8):
    for a in range(1, b): L[f"fw_{a}_{b}"] = f"What is {frac(a, b)},"; L[f"fp_{a}_{b}"] = f"plus {frac(a, b)}?"; L[f"fm_{a}_{b}"] = f"take away {frac(a, b)}?"
L |= dict(fwhole="One whole!", samebottom="The parts did not change size, so the bottom number stays the same.", countparts="Good bottom number! Now count the colored parts again.", cmptie="Which one is more? Or are they the same size?", samesize="They are the same size!", cmplook="Look at where the color ends. Which one goes farther?",
  story_frac_5="Welcome to Fraction Station! Longshanks is out of rocket fuel. Add up the tanks, and compare them!")
for n in range(2, 8): L[f"parts_{n}"] = f"{num(n)} parts are how much of the whole?".capitalize()
for n in range(2, 7): L[f"share_{n}"] = f"Share it with {num(n)} friends. Cut equal parts, so it is fair!"
SHAPES = dict(circle="It is round, with no straight sides.", triangle="It has three sides.", square="It has four equal sides and square corners.", rectangle="It has four sides and square corners.", rhombus="It has four equal sides.",
  trapezoid="It has four sides.", pentagon="It has five sides.", hexagon="It has six sides.", oval="It is stretched out and round.")
for k, s in SHAPES.items(): a = "an" if k == "oval" else "a"; L[f"find_{k}"] = f"Find all the {k}{'es' if k[-1] == 's' else 's'}!"; L[f"it_{k}"] = f"That is {a} {k}. {s}"
for n in (3, 4, 5, 6): L[f"side_{n}"] = f"Find every shape with {num(n)} sides!"
L |= dict(it_half="That is a half circle. It has one straight side.", shapes="Shapes and fractions!", whatpart="One part is how much of the whole?", shared="Fair shares! Everyone gets the same.", notfair="That is not fair yet. Try a different number of parts.", fairq="Which one is cut into equal parts?", unequal="Look closely. Those parts are not the same size.",
  found="You found them all!", fillgo="Fill the picture! Which shape fits the glowing spot?", fillno="That one does not fit. Look at its sides.", filldone="Look, it came to life!", foldgo="Fold the paper!", foldask="How many equal parts will you see when it opens?", foldno="Let's count the parts together.",
  lineq="Which fold line makes two matching halves?", lineno="Those halves do not match. Try another one.", lineyes="They match perfectly!", openask="The paper is folded. What will it look like when it opens?", openno="Not that one. Both sides have to match.",
  nameq="What part is colored?", nameno="Count all the equal parts first. Then count the colored ones.", colorno="Not quite. Count all the equal parts first.", cmpq="Which one is more?", cmpparts="The more parts you cut, the smaller each part is.", cmpsame="The parts are the same size, so more parts is more.", cmpfew="Look at the pictures. That one covers less.")
L |= dict(story_frac_1="Welcome to the Pizza Place! Tick Tock ate Owl's lunch. Make fair shares for everyone!", story_frac_2="Shape Bay! Old Crab broke all the pictures. Find the right shapes to help Octopus.", story_frac_3="Paper Peaks! Fold and match the paper to get past Shag.", story_frac_4="The Fraction Bakery! Cake Grump wants the whole cake. Show him his part!")
# Shape Names: the name, what makes it that shape, and the question
SHAPE_BOOK = dict(circle="A circle is perfectly round, like a coin.", oval="An oval is a stretched out circle, like a race track.", triangle="A triangle has three sides and three corners.", right_triangle="A right triangle has one square corner.",
  square="A square has four equal sides and four square corners.", rectangle="A rectangle has four sides and four square corners, like a door.", rhombus="A rhombus has four equal sides. It can lean over.", parallelogram="A parallelogram has two pairs of parallel sides.",
  trapezoid="A trapezoid has a pair of parallel sides.", kite="A kite has two short sides that match, and two long sides that match.", pentagon="A pentagon has five sides.", hexagon="A hexagon has six sides, like a honeycomb.", octagon="An octagon has eight sides, like a stop sign.",
  half_circle="A half circle is a circle cut in two equal parts.", quarter_circle="A quarter circle is one of four equal parts of a circle.", star="A star has points that stick out.", heart="A heart has two bumps and one point.",
  cube="A cube has six square faces, like a number block.", rectangular_prism="A rectangular prism has six faces, like a cereal box.", sphere="A sphere is round all over, like a ball.", cylinder="A cylinder has two circle ends and a curved side, like a can.", cone="A cone has one circle and one point, like a party hat.",
  square_pyramid="A square pyramid has a square bottom, and four triangles that meet at a point.", triangular_pyramid="A triangular pyramid has four triangle faces.", triangular_prism="A triangular prism has two triangle ends, like a tent.", hexagonal_prism="A hexagonal prism has two hexagon ends, like a pencil.", hemisphere="A hemisphere is half of a sphere, like a bowl.")
for k, s in SHAPE_BOOK.items(): n = k.replace("_", " "); L[f"sn_{k}"] = f"It's {'an' if n[0] in 'aeiou' else 'a'} {n}!"; L[f"sf_{k}"] = s; L[f"sq_{k}"] = f"Which one is the {n}?"; L[f"so_{k}"] = f"{'an' if n[0] in 'aeiou' else 'a'} {n}?"
L |= dict(shapebook="Shape names! Tap a shape to hear all about it.", whatshape="What shape is this? Is it", shapeor="or", shapestar="You know that one! Here is a gold star.", shapeall="Wow! You know every shape!", findshape="Listen, then find the shape!", nameshape="Look at the shape, then pick its name!", shaperound="Great work! Look at all the shapes you know.")
# Light reminders after a miss
L |= dict(tip_parts="A fraction is part over whole! The top number is the parts you have. The bottom number is all the equal parts.", tip_equal="Fair parts are all the same size.", tip_fold="Each fold makes twice as many parts! One, two, four, and so on.", tip_bottoms="A bigger bottom number means more parts, so each part is smaller.",
  tip_whole="Line up the pictures. The one that is colored farther is more.", tip_together="The parts stay the same size, so the bottom number stays the same. Just add or take away the tops.", tip_sides="Touch each side, and count!", tip_halves="Fold it in your mind. Both halves have to match.", tip_ruler="Start at zero. The number at the other end tells how long.",
  tip_tiles="Put them end to end, with no gaps, until you reach the end.", tip_heavy="The heavy side goes down. The light side goes up.", tip_cups="Look at the top of the water, then read the line.", tip_warm="When the red line goes higher, it is hotter.", tip_graph="Find the top of the bar, then read across to the number.",
  tip_groups="Times means equal groups! Count how many groups, and how many are in each one.", tip_clock="The short hand tells the hour. The long hand tells the minutes.", tip_tens="Look at the tens first. Then look at the ones.", tip_more="Start at the bigger number, and count on!", tip_less="Start at the first number, and count back!", tip_same="Both sides have to be the same amount.")
# Beast battles
L |= dict(getup="Uh oh! The beast is getting back up. Battle time!", battle="Right answers load the cannon!", arena="Beast battles! Who do you want to battle?", fizzle="Fizzle! Let's look at it together.", super="One last big shot!", bwin="Kaboom! You won the battle!", friends="Good game! Let's be friends.", whattime="What time is it?", locked="Beat this beast on the map first.", near="Watch out, here it comes!")
for k, s in dict(meadow="Bramble", ocean="Old Crab", candy="Cake Grump", space="Longshanks", town="Tick Tock", snow="Shag the yeti", farm="Corvin the crow").items(): L[f"vs_{k}"] = f"{s} wants a battle!"
for n in range(1, 20): L[f"mw_{n}"] = f"{num(n)} plus what,".capitalize()
for n in range(2, 21): L[f"mk_{n}"] = f"equals {num(n)}?"
# Measuring, all in inches, feet, pounds, ounces, cups and degrees Fahrenheit
def some(n, one, many): return f"{num(n)} {one if n == 1 else many}"
for n in range(1, 13): L[f"in_{n}"] = some(n, "inch", "inches").capitalize() + "!"; L[f"cutr_{n}"] = f"Cut a ribbon {some(n, 'inch', 'inches')} long!"
for n in range(1, 12): L[f"inh_{n}"] = f"{num(n)} and a half inches!".capitalize()
for n in range(1, 11): L[f"ft_{n}"] = some(n, "foot", "feet").capitalize() + "!"
for n in range(1, 21): L[f"lb_{n}"] = some(n, "pound", "pounds").capitalize() + "!"
for n in range(1, 17): L[f"oz_{n}"] = some(n, "ounce", "ounces").capitalize() + "!"
for n in range(1, 9): L[f"cup_{n}"] = some(n, "cup", "cups").capitalize() + "!"; L[f"pour_{n}"] = f"Pour in {some(n, 'cup', 'cups')}!"
HALF = {1: "a half cup", 3: "one and a half cups", 5: "two and a half cups", 7: "three and a half cups"}
for k, s in HALF.items(): L[f"cuph_{k}"] = s.capitalize() + "!"; L[f"pourh_{k}"] = f"Pour in {s}!"
for n in range(0, 101, 5): L[f"deg_{n}"] = f"{num(n)} degrees!".capitalize()
for n in range(10, 101, 10): L[f"set_{n}"] = f"Make it {num(n)} degrees!"
GRAPH = dict(apple="apples", fish="fish", star="stars", flower="flowers", frog="frogs", kite="kites")
for k, s in GRAPH.items(): L[f"gc_{k}"] = f"How many {s}?"; L[f"gm_{k}"] = f"How many more {s},"; L[f"gt_{k}"] = f"than {s}?"
BEST = dict(pencil="How long is a pencil? Seven inches, or seven feet?", croc="How long is a crocodile? Twelve inches, or twelve feet?", crayon="How long is a crayon? Three inches, or three feet?", door="How tall is a door? Seven inches, or seven feet?", car="How long is a truck? Fifteen inches, or fifteen feet?",
  berry="How heavy is a strawberry? One ounce, or one pound?", bread="How heavy is a loaf of bread? One ounce, or one pound?", cat="How heavy is a cat? Ten ounces, or ten pounds?", elephant="How heavy is an elephant? Five pounds, or five tons?", bowl="How heavy is a bowling ball? Twelve ounces, or twelve pounds?", mallow="How heavy is a marshmallow? Less than one ounce, or one pound?",
  tub="How much water fills a bathtub? Forty cups, or forty gallons?", milk="How much is in a big milk jug? One cup, or one gallon?", mug="How much hot cocoa is in a mug? One cup, or one gallon?", snowday="How warm is it on a snowy day? Twenty five degrees, or eighty five degrees?", beach="How warm is it on a beach day? Twenty five degrees, or eighty five degrees?")
for k, s in BEST.items(): L[f"best_{k}"] = s
L |= dict(measure="Let's measure!", longest="Tap the longest one!", shortest="Tap the shortest one!", howlong="How many inches long is it?", tileq="Lay down inch tiles, end to end. How many inches long?", tilefew="Not all the way yet. Add more.", tilemany="That is too many. It goes past the end.", lineup="Slide the ruler, so zero lines up with the end!", offset="Careful! It does not start at zero. Count the inches in between.",
  cutno="Check the ruler, and try again.", feetq="Lay down one foot rulers, end to end. How many feet long?", yard="Three feet make one yard!", foot="Twelve inches make one foot!", measno="Look again at the numbers.", heavierq="Which one is heavier?", lighterq="Which one is lighter?", heavyno="Look which side goes down. The heavy side goes down!", weighq="Add weights until both sides balance.", weighover="Too heavy! Take some off.",
  dialq="How many pounds?", dialoz="How many ounces?", pound="Sixteen ounces make one pound!", bestno="Think about how big that really is.", bestyes="Yes! That makes sense!", holdmore="Which one holds the most?", holdless="Which one holds the least?", holdno="Think about which one takes more cups to fill.", pourno="Check the line on the side, and try again.", levelq="How many cups are in here?",
  trade_cp="How many cups fill one pint? Pour and count!", trade_pq="How many pints fill one quart? Pour and count!", trade_qg="How many quarts fill one gallon? Pour and count!", trade_cq="How many cups fill one quart? Pour and count!", did_cp="Two cups make one pint!", did_pq="Two pints make one quart!", did_qg="Four quarts make one gallon!", did_cq="Four cups make one quart!",
  tempq="What temperature is it?", wearq="Look at the temperature. What should you wear?", wearno="Is that hot, or cold? Look again.", brr="Brr! Bundle up!", hot="It's hot out! Get your shades!", gmost="Which one has the most?", gleast="Which one has the fewest?", graphno="Look at the graph again, and count.",
  tool_long="Which tool tells how long it is?", tool_heavy="Which tool tells how heavy it is?", tool_hold="Which tool tells how much it holds?", tool_hot="Which tool tells how hot it is?", toolno="That tool measures something else.", rulertool="A ruler!", scaletool="A scale!", cuptool="A measuring cup!", thermotool="A thermometer!")
L |= dict(story_meas_1="Welcome to Ruler Ranch! Corvin mixed up all the rulers. Help Chick measure!", story_meas_2="Sweet Scales! Cake Grump keeps saying everything is heavy. Let's weigh it!", story_meas_3="Pour Bay! Old Crab spilled all the cups. Fill them up for Octopus.", story_meas_4="Weather Mountain! Shag wants to know everything about today. Let's find out!")
L |= dict(fam_intro="A Mitchell Fam Game!", fam_pick="Pick a game!", fam_numbers="Number Journey!", fam_blocky="Blocky Blaster!", fam_siren="Siren City!")
L |= dict(whoplays="Who is playing?", newplayer="A new player! Pick your number.", hello="Let's go!")
# One big world: the shared shop, sticker book, big journey and friends in town
L |= dict(sh_wear="Pick something to wear!", sh_rider="Who gets to ride on the truck?", sh_puff="What comes out behind the truck?", sh_block="Pick new blocks for Blocky Blaster!", sh_sky="Pick a place for Blocky Blaster!",
  book="Here are all of your stickers!", bk_none="You do not have this one yet.", fs_new="Wow! You earned a family sticker!", bk_decorate="Make a sticker picture!",
  fs_fam_trio="Play all three games in one day.", fs_fam_trips="Finish the big journey five times.", fs_fam_math="Finish five math rescues.", fs_fam_mathpro="Finish twenty math rescues.", fs_fam_shop="Buy something for all three games.", fs_fam_stars="Earn one hundred stars.", fs_fam_book="Get five stickers from every game.", fs_fam_crew="Say hello to seven friends in Siren City.",
  fam_day="Today's big journey! One stop in every game.", fam_stop1="You finished a stop! Two more to go.", fam_stop2="Two stops done! One more to go.", fam_stop3="You finished the big journey! Open your prize!", fam_prize="Pick a sticker to keep!", fam_done="The big journey is done for today. See you tomorrow!")
for k, s in dict(m_meadow="Bramble", m_ocean="Old Crab", m_candy="Cake Grump", m_space="Longshanks", m_town="Tick Tock", m_snow="Shag the yeti", m_farm="Corvin the crow", c_mako="Mako", c_omi="Omi", c_opi="Opi", c_lizzy="Lizzy", c_nova="Nova the space cat").items(): L["fr_" + k] = f"{s} says hi!"
# Math rescues
L |= dict(mr_pick="Math rescues! Pick a job to do.", mr_call_tank="The fire truck is out of water! Drive to the yellow circle.", mr_call_load="Somebody needs rocks! Drive to the yellow circle.", mr_call_crew="People need a ride! Drive to the yellow circle.", mr_call_ladder="A cat is stuck up high! Drive to the yellow circle.", mr_call_clock="The mail has to go out on time! Drive to the yellow circle.",
  mr_tank="Fill up the water tank!", mr_spill="Too much! Some water spilled out. Try again.", mr_trucks="Put the same number of rocks in every truck.", mr_count="Let's count them together.", mr_left="How many are left?", mr_climb="How many more steps up?", mr_over="Too far! Let's climb again.", mr_short="Not high enough. Let's climb again!",
  mr_clock="Set the clock, so the mail goes out on time!", mr_early="Not that time yet. Look at both hands.", mr_not="Not that one! Look at the number.", mr_done="You used math to save the day!")
for n in range(3, 21): L[f"mr_load_{n}"] = f"Load {num(n)} rocks into the truck!"
for n in range(2, 21): L[f"mr_people_{n}"] = f"{num(n)} people are waiting.".capitalize()
for n in range(1, 11): L[f"mr_ride_{n}"] = f"{num(n)} {'gets a ride' if n == 1 else 'get a ride'}.".capitalize()
for n in range(2, 31): L[f"mr_step_{n}"] = f"The cat is on step {num(n)}!"
for n in range(1, 101): L[f"mr_house_{n}"] = f"Drive to house number {num(n)}!"
# Lines that say who is playing. Each one also has a plain version with no name, above or in BLAST.
BLAST = dict(bb_go="Ready to blast? Drag a piece onto the board!", bb_two="Two at once! Nice!", bb_three="So many at once! Wow!", bb_combo="What a streak! Keep it going!", bb_clear="You cleared the board! Pick a new sticker.", bb_win="You finished every board! Amazing!", bb_over="Good try! Want to go again?")
L |= BLAST
L |= dict(hey_none="Okay! No names.")
KIDS = dict(liam="Liam", ezra="Ezra", both="Liam and Ezra")
NAMED = dict(hey="Hi, {k}!", fam_pick="Hi, {k}! Pick a game!", hello="Let's go, {k}!",
  win0="You did it, {k}!", win1="Hooray, {k}! You got it!", win2="Amazing running, {k}!", win3="Great math, {k}!", again="Keep running, {k}!",
  yes0="Yes, {k}!", yes1="That's right, {k}!", yes2="You got it, {k}!", almost="Good try, {k}!",
  boss="Uh oh, {k}! A silly monster is holding the gate!", bosswin="Bonk! You got past the monster, {k}!", saved="You saved a friend, {k}!",
  getup="Uh oh, {k}! The beast is getting back up. Battle time!", bwin="Kaboom! You won the battle, {k}!", super="One last big shot, {k}!", near="Watch out, {k}! Here it comes!", fizzle="Fizzle! Let's look at it together, {k}.",
  arena="Beast battles! Who do you want to battle, {k}?", shop="Star shop! Pick something to wear, {k}.", paint="Paint your number, {k}!", poor="Run some more to get more stars, {k}!", stickers="Here is your sticker book, {k}!",
  daily="Today's journey! Five stops, {k}.", dailynext="Next stop, {k}!", dailydone="You finished today's journey, {k}! Pick a sticker.", dailyall="All done for today. See you tomorrow, {k}!",
  mega="Big Number! How high can you go, {k}?", m_100="Wow, {k}! One hundred!", m_1000="Amazing, {k}! One thousand!", m_10000="Ten thousand! Wow, {k}!", m_100000="One hundred thousand, {k}!", m_million="One million, {k}! That is huge!",
  add_go="Keep going, {k}! Make it even bigger!", add_best="That is your biggest number ever, {k}!", tower="Your tower is just right, {k}!", tank="You filled the tank just right, {k}!", equal="Great work, {k}! Both sides are equal!", hint="Try the glowing one, {k}.",
  found="You found them all, {k}!", filldone="Look, {k}! It came to life!", lineyes="They match perfectly, {k}!", shapestar="You know that one, {k}! Here is a gold star.", shapeall="Wow, {k}! You know every shape!", shaperound="Great work, {k}! Look at all the shapes you know.",
  bestyes="Yes, {k}! That makes sense!", countagain="Let's count again, {k}.", notyet="Not quite yet, {k}. Look at the rows.", toofar="Oops, too far, {k}! Try another jump size.", build="Build your own, {k}!", canwin="Ready to play, {k}!",
  bb_go="Ready to blast, {k}? Drag a piece onto the board!", bb_two="Two at once! Nice, {k}!", bb_three="So many at once! Wow, {k}!", bb_combo="What a streak, {k}! Keep it going!", bb_clear="You cleared the board, {k}! Pick a new sticker.", bb_win="You finished every board, {k}! Amazing!", bb_over="Good try, {k}! Want to go again?")
NAMED |= dict(fam_day="Today's big journey, {k}! One stop in every game.", fam_stop1="You finished a stop, {k}! Two more to go.", fam_stop2="Two stops done, {k}! One more to go.", fam_stop3="You finished the big journey, {k}! Open your prize!", fam_done="The big journey is done for today. See you tomorrow, {k}!",
  fs_new="Wow, {k}! You earned a family sticker!", book="Here are all of your stickers, {k}!", mr_pick="Math rescues! Pick a job to do, {k}.", mr_done="You used math to save the day, {k}!")
# ---- reading rescues: every word, letter and sentence (see words.py), and every word on a button (labels.json)
import json, words
UI = json.loads(Path(__file__).with_name("labels.json").read_text())
L |= {f"ui_{k}": v for k, v in UI.items()}; L |= {f"n_{n}": num(n).capitalize() for n in range(101)}
SENT = words.sentences(); BOX = [w for s in words.STEPS for w in s.split()] + list(words.NOUNS) + list(words.MORE)
for s in SENT: BOX += [w.strip(".,?!") for w in s["text"].split()]
L |= {"wd_" + words.key(w): w for w in BOX}; L |= {f"rs_{i}": s["text"] for i, s in enumerate(SENT)}; L |= {f"lt_{c.lower()}": c for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"}
for w in list(words.NOUNS) + list(words.MORE): L[f"ls_{w}"] = f"{w.capitalize()} starts with the letter {w[0].upper()}!"; L[f"le_{w}"] = f"{w.capitalize()} ends with the letter {w[-1].upper()}!"
L |= dict(rr_pick="Reading rescues! Pick a job to do.", rr_done="You read the words and saved the day!", rr_words="Here are all of your words. Tap one to hear it.",
  rr_call_sound="Somebody needs help with letters! Drive to the yellow circle.", rr_call_load="The truck needs its words! Drive to the yellow circle.", rr_call_spell="We have to build a word! Drive to the yellow circle.", rr_call_ride="The word bus needs its riders! Drive to the yellow circle.", rr_call_read="There is a message to read! Drive to the yellow circle.",
  rr_house="Drive to the house with this word:", rr_find="Find the word:", rr_word="Which word is it?", rr_which="Which picture is it?", rr_goes="Which picture goes with it?", rr_first="What letter does it start with?", rr_last="What letter does it end with?", rr_build="Build this word:",
  rr_that="That word is", rr_this="This is", rr_thats="That is the letter", rr_need="Now we need the letter", rr_almost="Not that one. Listen again.", rr_spells="That spells", rr_loaded="All the words are on the truck!",
  fs_fam_read="Finish five reading rescues.", fs_fam_words="Learn fifty words.")
NAMED |= dict(rr_pick="Reading rescues! Pick a job to do, {k}.", rr_done="You read the words and saved the day, {k}!")
# Words on their own are said in full, not the short way they get inside a sentence
SAID = dict(a="ˈʌ", the="ðˈʌ", an="ˈæn", to="tˈu", live="lˈɪv", lives="lˈɪvz", use="jˈuz", your="jˈʊɹ", our="ˈWəɹ", myself="mˌIsˈɛlf", times="tˈImz", close="klˈOs", **{"with": "wˈɪθ"})
for k, s in NAMED.items():
    assert k == "hey" or k in L, k
    for i, n in KIDS.items(): L[f"{k}_{i}"] = s.replace("{k}", n)
def alone(w, ph):
    import re
    if w in SAID: return SAID[w]
    if "ˈ" in ph: return ph
    return ph.replace("ˌ", "ˈ") if "ˌ" in ph else re.sub("([aeiouæɑɔəɛɜɪʊʌAIOWY])", r"ˈ\1", ph, count=1)
# K-2 activities: Crocodile River, Dance Floor, Hundreds Harbor, Trading Post, Graph Garden and Story Theater
import json, pathlib
for i, s in enumerate(json.loads((pathlib.Path(__file__).parent.parent / "data/story_lines.json").read_text())): L[f"sm_{i}"] = s
L |= dict(cr_ask="The crocodile only eats the bigger number. Which one is bigger?", cr_sign="Which sign goes in the middle? His mouth opens to the bigger number.", cr_which="Which number is the biggest?",
  is_more="is more than,", is_less="is less than,", is_same="is the same as,", cr_look="Look again.", cr_issame="They are the same number, so he does not know which one to eat!", cr_notsame="They are not the same. Look at the first digit.",
  cr_bleh="Bleh! That one is smaller.", cr_place_1="The tens match. So look at the ones.", cr_place_10="Look at the tens first.", cr_place_100="Look at the hundreds first.",
  da_pair="Dance time! Tap two friends to make them partners.", da_look="Look at the dancers.", da_oddeven="Is that odd, or even?", da_double="Which two numbers are the same, and make that many?", da_isodd="is odd.", da_iseven="is even.", da_onemore="One more dancer comes in. Is it odd or even now?",
  da_everybody="Did everybody get a partner? Even, or odd?", da_nodouble="Those two make,", da_oneno="One more always changes it. Odd turns to even, and even turns to odd.", da_isleft="Look! Somebody has no partner. That means it is odd.", da_noleft="Look! Everybody has a partner. That means it is even.",
  da_count2="Count by twos. Is there one left over?", da_odd="is odd! One was left over, so the beast can dance!", da_even="is even! Everybody has a partner!", da_whichodd="Which number is odd?", da_whicheven="Which number is even?",
  hb_merge="Load ten boxes of ten, and watch what happens!", hb_load="Load this many fish:", hb_skip_5="Count by fives. Which number is missing?", hb_skip_10="Count by tens. Which number is missing?", hb_skip_100="Count by hundreds. Which number is missing?",
  hb_same="Which one is the same number?", hb_worth="Look at the red digit. How much is it worth?", hb_crates="Crates of a hundred:", hb_boxes="Boxes of ten:", hb_howmany="How many fish is that?", hb_look_0="Look at the hundreds.", hb_look_1="Look at the tens.", hb_look_2="Look at the ones.",
  hb_have="Right now you have,", hb_sail="All aboard! Off they go!", hb_skipno_5="Each jump is five. Say the number before it, and add five.", hb_skipno_10="Each jump is ten. Only the tens change, until you pass a hundred.", hb_skipno_100="Each jump is one hundred. Look at the hundreds.",
  hb_worthno="Which place is it in? Hundreds, tens, or ones?", hb_formno="Not that one. That is,", hb_packno="Ten boxes of ten make one more crate.", hb_ten_0="Ten tens make one hundred!", hb_ten_1="Ten ones make one ten!", hb_put="Put it all together.",
  tr_add="Add them up!", tr_sub="Take away!", tr_ones="ones.", tr_tens="tens.", tr_hundreds="hundreds.", tr_full="Ten or more! Trade ten of them for one big one.", tr_notten="That is not ten yet. Keep them.", tr_swap_0="Ten ones for one ten!", tr_swap_1="Ten tens for one hundred!",
  tr_short="There are not enough here. Break a big one open!", tr_left="left.", tr_enough="There are enough here already. Just take them away.", tr_zero="There are no tens to break. So break a hundred into ten tens first.", tr_open_1="One ten opens into ten ones!", tr_open_2="One hundred opens into ten tens!",
  tr_howmany="So how much is it now?", tr_countit="Count the blocks. Start with the big ones.", tr_why="Now tell me why. Why did we trade?", tr_whybreak="Now tell me why. Why did we break a ten?", tr_silly="Ha ha! Blocks do not get bored. Try again!", tr_nochange="Trading never changes how many there are. Try again.",
  wy_same="Ten ones make one ten.", wy_bigger="To make it bigger.", wy_bored="The blocks were bored.", wy_need="We needed more ones.", wy_smaller="To make it smaller.",
  gg_pict="They all want to be in the graph! Tap where the next one goes.", gg_bar="Count each kind. Then pull its bar up to match.", gg_plot="Put an X on the line for every length.", gg_measure="How long is it? Tap that number on the line.", gg_common="Which length came up the most?", gg_howlong="How many are this long?",
  gg_two="Look at the two bars. How many is that together?", gg_all="How many are there in all?", gg_more="How many more?", gg_fewer="How many fewer?", gg_top="Tap the one with the most!", gg_notthere="Not there. Look for the same picture.", gg_countagain="Count these again:", gg_noall="Add every bar together.",
  gg_noboth="Add just the two glowing bars.", gg_nomore="Look at the part that sticks out past the other bar.", gg_nomost="Look for the tallest one.", gg_nocount="Count the X's above that number.", gg_noruler="Start at zero, and read the number at the other end.", gg_nospot="Find this number on the line:",
  st_come="Come in! The show is about to start.", st_no="Not quite. Let's watch it one more time.", st_yes="That works! And there are other ways, too.",
  story_garden="Welcome to Graph Garden! Bramble wants a garden he can count.", story_croc="Crocodile River! He is so hungry, and he only eats the bigger number.", story_dance="Welcome to the Dance Floor! Everybody needs a partner.", story_story="Welcome to Story Theater! Every story hides a number.",
  story_harbor="Ahoy! Hundreds Harbor! Load the ship, and let it sail.", story_trade="Trading Post! Corvin trades ten of these for one of those.", count="Let's count!", lab="Find partners!", stories="Story time!", thou="Numbers to one thousand!",
  tip_compare="Start with the biggest place. If those match, look at the next one.", tip_partners="Two by two! If nobody is left over, it is even. If one is left over, it is odd.", tip_places="Every place has its own job. Hundreds, then tens, then ones.", tip_trade="Ten ones are the same as one ten. You can trade them, or break one open.", tip_bars="Count each kind, one by one. Then make its bar just as tall.")
# Kindergarten activities (see scripts/k2/Tally, Trace, Plates, Road, Tens, Eggs, Clean, Where)
L |= dict(ta_tap="Tap each one, and count with me.", ta_give="Put this many in the basket:", ta_still="Whoosh! The wind mixed them up. How many are there now?", ta_onemore="Oh, look! One more comes. Now how many?", ta_again="Let's count them again. Watch the numbers.", ta_youhave="You have", ta_need="We need",
  tc_write="Write the number", tc_count="How many snowballs? Count them, and write the number.", tc_start="Start at the yellow dot.", tc_off="Oops, off the path! Start at the yellow dot.", tc_zero="Zero! That means none at all.",
  pl_more="Which plate has more?", pl_fewer="Which plate has fewer?", pl_bigger="Which number is bigger?", pl_less="Which number is less?", pl_gap="How many more are on the fuller plate?", pl_extra="Look at the glowing ones. They have no partner. Count those.", pl_notsame="They are not the same. Look, some have no partner.",
  pl_issame="Look! Everybody has a partner. So they are the same.", pl_other="The glowing ones are extra. That side has more.", pl_aresame="They are the same!", pl_ismore="is more than",
  ro_next="What comes next?", ro_tens="Count by tens. What comes next?", ro_back="Now count back! What comes next?", ro_listen="Splash! Listen, and count with me.",
  te_fill="Fill the carton! Tap ten shells.", te_ten="That is ten! Snap goes the lid.", te_howmany="So how many shells is that in all?", te_part="Ten, and how many more, make", te_count="Every carton has ten. Count by tens. How many shells?", te_make="Pack this many shells:", te_pack="So many loose shells! Pack ten of them into the carton.",
  te_nine="Ten loose ones would fill a carton. Use a carton!", te_tens="Look at the first digit. It tells how many cartons of ten.", te_ones="Look at the last digit. It tells how many loose shells.", te_countten="Count the tens first.", te_thenones="Then count on the rest.", te_makes="make",
  eg_ways="Share the eggs between two nests. Find the ways to make", eg_again="You found that one already. Move another egg!", eg_more="Find another way!", eg_all="You found them all!", eg_three="Three different ways!", eg_hide="There are", eg_see="eggs in all. I can see", eg_many="How many is she hiding?", eg_ten="and how many more make ten?", eg_counton="Count on from",
  cu_kind="Clean up time! Put every toy in its bin.", cu_color="Sort them by color! Look at the color on each bin.", cu_size="Big or little? Put each one in its bin.", cu_many="How many are in the glowing bin?", cu_order="Which bin has the fewest? Tap that one first, and go on up to the most.", cu_all="How many toys are there in all?", cu_gap="Look at the two glowing bins. How many more are in the fuller one?",
  cu_no_kind="Not that bin. Look for the same toy.", cu_no_color="Not that bin. Look at its color.", cu_no_size="Not that bin. How big is it?", cu_order_no="Look again. There is one with fewer.", cu_count="Count them, one by one.", cu_clean="All clean! Great sorting!",
  wb_ask="Where is Bunny?", wb_put="Put Bunny", wb_and="and", wb_look="Look again. Bunny is", wb_now="Right now, Bunny is", wb_notbeside="But she has to be at the other end.",
  wb_above_table="above the table.", wb_above_shelf="above the shelf.", wb_above_barrel="above the barrel.", wb_above_bush="above the bush.", wb_above_cube="above the cube.", wb_above_ball="above the ball.", wb_above_cylinder="above the cylinder.", wb_below_table="below the table.", wb_below_shelf="below the shelf.", wb_below_barrel="below the barrel.", wb_below_bush="below the bush.", wb_below_cube="below the cube.", wb_below_ball="below the ball.", wb_below_cylinder="below the cylinder.", wb_front_table="in front of the table.", wb_front_shelf="in front of the shelf.", wb_front_barrel="in front of the barrel.", wb_front_bush="in front of the bush.", wb_front_cube="in front of the cube.", wb_front_ball="in front of the ball.", wb_front_cylinder="in front of the cylinder.", wb_behind_table="behind the table.", wb_behind_shelf="behind the shelf.", wb_behind_barrel="behind the barrel.", wb_behind_bush="behind the bush.", wb_behind_cube="behind the cube.", wb_behind_ball="behind the ball.", wb_behind_cylinder="behind the cylinder.", wb_beside_table="beside the table.", wb_beside_shelf="beside the shelf.", wb_beside_barrel="beside the barrel.", wb_beside_bush="beside the bush.", wb_beside_cube="beside the cube.", wb_beside_ball="beside the ball.", wb_beside_cylinder="beside the cylinder.",
  story_tally="Welcome to Counting Meadow! Everybody wants to be counted.", story_trace="Snow Writing! There are numbers hiding under the snow.", story_plates="It is party time! Which plate has more?", story_road="Stepping Stones! One stone fell in the water. Which number is it?", story_tens="Shell Cartons! Ten shells fill a carton.", story_eggs="Welcome to the Hen House! Let's share the eggs.",
  story_clean="The Toy Room is a mess! Let's clean it up.", story_where="Hide and seek! Bunny is hiding somewhere.", spot="Shapes, and where things go!", ui_and="and",
  tip_each="Touch each one just once. The last number you say tells how many.", tip_match="Line them up, two by two. The side with extras has more.", tip_hop="Start at the number you know. Then hop on, one number at a time.", tip_teen="Ten, and some more! Fourteen is ten and four.", tip_splits="One number can break apart in many ways. Together, they still make the same.", tip_alike="Look for what is the same. The kind, the color, or the size.")
# Facts and shapes (see scripts/k2/Flash, Box, Sticks, City)
L |= dict(fl_look="Here is a picture. Count it!", fl_picture="Not quite. Look at the picture, and count.", fl_knew="You knew", fl_heart="by heart!",
  bx_plus="plus some number, makes", bx_someplus="Some number, plus", bx_minus="take away some number, leaves", bx_someminus="Some number, take away", bx_leaves="leaves", bx_sameplus="is the same as some number, plus", bx_sameminus="is the same as some number, take away", bx_think="Think.", bx_howmore="and how many more, make", bx_whatin="What is in the box?",
  bx_itis="The box had", bx_left="The left side is too heavy. They have to be the same.", bx_right="The right side is too heavy. They have to be the same.", te_makes1="makes", ui_take_away="take away",
  sc_triangle="Make a triangle. Put down clay, and join the sticks.", sc_square="Make a square.", sc_rectangle="Make a rectangle.", sc_hexagon="Make a hexagon. It has six sides.", sc_four="Make any shape with four sides.", sc_three="Make any shape with three sides.", sc_five="Make a shape with five corners.", sc_six="Make a shape with six corners.", sc_same="Make a shape with four sides, all the same length.",
  sc_differ_tri="Now make a different triangle.", sc_differ_four="Now make a different one.", sc_cross="Sticks can not go through each other. Try another dot.", sc_need="Count the sides. We need", sc_sides="sides.", sc_equal="Look at the sides. They have to be the same length.", sc_corner="Look at the corners. They have to be square, like the corner of a book.", sc_samesame="You made that one already. Change a side!",
  sc_made="Look what you made!", sc_yesfour="It has four sides. That works!", sc_special="And a square is a rectangle, too!", sc_cube="Finish the cube! Clay goes on the corners, and sticks join them.", sc_cubeall="Now build a whole cube! Start with the clay.", sc_clayfirst="Put clay on both ends first.", sc_cubedone="You built a cube!", sc_howcorners="How many corners does it have?", sc_howsticks="How many sticks does it have?",
  sc_countballs="Count the balls of clay.", sc_countsticks="Count the sticks. Four in front, four in back, and four that join them.", sc_cubefacts="A cube has eight corners, and twelve edges.",
  ci_fill="Use the small shapes to fill the", ci_square="square.", ci_rectangle="rectangle.", ci_triangle="big triangle.", ci_wall="big square.", ci_hexagon="hexagon.", ci_trapezoid="trapezoid.", ci_star="star.", ci_half_circle="half circle.", ci_circle="circle.", ci_window="window.", ci_house="house.", ci_street="Your house is one block now! Build a street of houses.", ci_honey="Your hexagon is one block now! Build a honeycomb.", ci_honeycomb="honeycomb.",
  ci_streetmade="whole street!", ci_another="Now fill it another way!", ci_made="You filled the", ci_nofit="That one does not fit here. Look at its sides.", ci_near="Not there. Look for a gap that is just like it.", ci_sameway="You used the same pieces as before. Try other ones!",
  ci_tower="Build a tower like the one in the picture. Start at the bottom.", ci_look="Look at the picture. Next comes a", ci_point="Nothing can stand on a point! Next comes a", ci_towerdone="What a tower!", ci_s_cube="cube.", ci_s_box="box.", ci_s_cylinder="cylinder.", ci_s_cone="cone.",
  story_flash="Fact Birds! Every fact you know sets a paper bird free.", story_box="Mystery Box! There is a number hiding inside.", story_sticks="Stick and Clay! Build any shape you like.", story_city="Block City! Small shapes make big ones.", tip_fits="Turn it in your mind. The sides have to match the gap.")
PLURAL = dict(apple="apples", banana="bananas", orange="oranges", strawberry="strawberries", pig="pigs", cow="cows", duck="ducks", sheep="sheep", car="cars", bus="buses", train="trains", plane="planes", soccer="soccer balls", basketball="basketballs", baseball="baseballs", yoyo="yo-yos", butterfly="butterflies", bee="bees", ladybug="ladybugs", snail="snails")
for k, s in PLURAL.items(): L[f"tw_{k}"] = f"The {s}!"
# Siren City rescues, one skill at a time (see siren/scripts/MathKit.gd, ReadKit.gd and phonics.py)
import phonics
for i, s in enumerate(phonics.LINES): L[f"rd_{i}"] = s
for w in phonics.words(): L.setdefault(f"wd_{w}", ("I" if w == "i" else w) + ".")
L |= dict(mk_level="Pick a level!", mk_find="Find the house that says,", mk_tensand="tens, and", mk_tenmore="ten more than,", mk_tenless="ten less than,", mk_this="This is house number,", mk_fill="Put out the fire! Fill the tank to,", mk_two="Which buckets make this many? Fill the tank to,", mk_have="The tank has,", mk_tofill="One bucket will fill it all the way. Fill it to,",
  mk_toomuch="Splash! That is too much. Now it has,", mk_notenough="That is not enough yet. It has,", mk_stuck="Those buckets can not make it. Let's pour them out and try again.", mk_load="Load this many rocks:", mk_yougot="You have,", mk_moreplease="That is not enough.", mk_takesome="That is too many.", mk_ineed="We need,", mk_share="Share them, so both trucks get the same! How many rocks?",
  mk_isodd="is odd. One rock is left over!", mk_iseven="is even! Everybody got the same!", mk_notfair="That is not fair yet. Both trucks need the same.", mk_stillleft="It is fair, but there are more rocks to share!", mk_everytruck="Every truck needs,", mk_bus="All aboard! This many are on the bus:", mk_geton="get on!", mk_getoff="get off!", mk_howmany="How many are on the bus now?", mk_countthem="Let's count them, one by one.",
  mk_red="The red bus has,", mk_blue="The blue bus has,", mk_howmore="How many more are on the red bus?", mk_more="more!", mk_floor="Count the floors with me:", mk_countup="Count up with me:", mk_ladders="One ladder is this many feet long:", mk_and="The other one is,", mk_feet="How many feet longer is the first one?", mk_you="You are on step,", mk_cat="The cat is on step,", mk_up="How far up do you climb?", mk_down="How far down do you climb?", mk_steps="steps! Hello, kitty!", mk_landed="You landed on,",
  mk_tower="What time does the big clock say?", mk_shortfirst="Look at the short hand first. That is the hour. Then the long hand.", mk_set="Set the clock to,", mk_qpast="quarter past,", mk_hpast="half past,", mk_qto="quarter to,", mk_itsays="Your clock says something else.", mk_minutehand="The short hand is right! Look at the long hand.", mk_hourhand="Look at the short hand. It shows the hour.", mk_am="That's right! A M is the morning.", mk_pm="That's right! P M is after lunch, and at night.", mk_whichday="A M is before lunch. P M is after lunch, and at night.",
  mk_day_breakfast="You eat breakfast at seven. Is that A M, or P M?", mk_day_school="School starts at nine. Is that A M, or P M?", mk_day_lunch="You eat lunch at twelve. Is that A M, or P M?", mk_day_bedtime="You go to bed at eight. Is that A M, or P M?", mk_day_stars="You see the stars at nine. Is that A M, or P M?", mk_day_bus="The school bus comes at eight. Is that A M, or P M?", mk_day_bike="After school, you ride your bike at four. Is that A M, or P M?", mk_day_rooster="The hen wakes up and lays an egg at six. Is that A M, or P M?", mk_day_party="The party starts after lunch, at three. Is that A M, or P M?", mk_day_teeth="You wake up and brush your teeth at seven. Is that A M, or P M?",
  rs2_little="Pop the little letter that matches!", rs2_middle="What sound is in the middle?", rs2_team="Some letters work as a team. Which team is missing?", rs2_rhyme="Load up everything that rhymes with,", rs2_norhyme="That does not rhyme with,", rs2_family="Look at how each word ends. Which truck does it go in?", rs2_nofamily="Look at the last two letters.", rs2_beats="Clap the word! How many beats does it have?", rs2_nobeats="Say it slowly, and clap each beat.", rs2_vowel="Listen to the middle. Does it sound like,", rs2_or="or like,", rs2_novowel="Say it slowly. Listen to the middle again.",
  rs2_when="Did it already happen, or is it happening right now?", rs2_nowhen="Look at the end. E D means it already happened. I N G means it is happening now.", rs2_many="Is it just one, or more than one?", rs2_nomany="Think about it. Can you have just one of those?", rs2_change="Change,", rs2_into="into,", rs2_quiet_e="The E at the end is quiet, and it makes the other vowel say its own name!", rs2_listen="Listen to the word again:", rs2_nogroup="That one does not belong. Look again!", rs2_readit="Read the word, then find its picture!", rs2_sound_it="Say each sound, then put them together!",
  rs2_opposite="What is the opposite of,", rs2_whatami="What am I?", rs2_makes="Put them together. What word does it make?", rs2_again="Try another one!", rs2_lookback="Look back at the story.")
# Money, length and time (see scripts/k2/Store, Worms, Guess, Leap, Day)
L |= dict(mo_t_kite="The kite costs", mo_t_ball="The ball costs", mo_t_car="The toy car costs", mo_t_teddy="The teddy bear costs", mo_t_drum="The drum costs", mo_t_robot="The robot costs", mo_t_rocket="The rocket costs", mo_t_yoyo="The yo-yo costs", mo_t_train="The train costs", mo_t_book="The book costs", mo_find_quarter="Find the quarter.", mo_worth_quarter="How much is a quarter worth?", mo_is_quarter="A quarter is twenty five cents!", mo_thatis_quarter="That is a quarter. It is twenty five cents.", mo_find_dime="Find the dime.", mo_worth_dime="How much is a dime worth?", mo_is_dime="A dime is ten cents!", mo_thatis_dime="That is a dime. It is ten cents.", mo_find_nickel="Find the nickel.", mo_worth_nickel="How much is a nickel worth?", mo_is_nickel="A nickel is five cents!", mo_thatis_nickel="That is a nickel. It is five cents.", mo_find_penny="Find the penny.", mo_worth_penny="How much is a penny worth?", mo_is_penny="A penny is one cent!", mo_thatis_penny="That is a penny. It is one cent.", wo_a_pencil="The pencil", wo_b_pencil="the pencil.", wo_a_crayon="The crayon", wo_b_crayon="the crayon.", wo_a_spoon="The spoon", wo_b_spoon="the spoon.", wo_a_brush="The brush", wo_b_brush="the brush.", wo_a_feather="The feather", wo_b_feather="the feather.", wo_a_worm="The worm", wo_b_worm="the worm.", gu_sense_door="About how tall is a real door?", gu_sense_key="About how long is a real key?", gu_sense_bed="About how long is a real bed?", gu_sense_banana="About how long is a real banana?", gu_sense_bus="About how long is a real bus?", gu_sense_shoe="About how long is a real shoe?", gu_sense_giraffe="About how tall is a real giraffe?", gu_sense_spoon="About how long is a real spoon?", gu_sense_couch="About how long is a real couch?", gu_sense_crayon="About how long is a real crayon?", gu_sense_bike="About how long is a real bike?", gu_sense_book="About how long is a real book?", gu_sense_firetruck="About how long is a real fire truck?", gu_sense_toothbrush="About how long is a real toothbrush?", dy_rooster="The rooster crows.", dy_sunup="The sun comes up.", dy_wake="Time to wake up.", dy_breakfast="It is time for breakfast.", dy_schoolbus="The bus takes us to school.", dy_school="School starts.", dy_busback="The bus brings us home from school.", dy_play="We play after school.", dy_dinner="It is time for dinner.", dy_teeth="We brush our teeth for bed.", dy_story="Time for a bedtime story.", dy_bed="We go to sleep.", dy_stars="We look at the stars.", dy_owl="The owl hoots.", mo_more="Which one is worth more?", mo_two="How much for both?", mo_have="You have", mo_left="How much do you have left?", mo_need="How much more do you need?", mo_purse="In your purse you have some money. Count it.", mo_enough="Do you have enough?", mo_pay="Put the right money on the counter. It costs", mo_another="Now pay with different coins. It costs", mo_bigger="That is a lot! Try a bigger one.", mo_size="It is bigger, but it is not worth more.", mo_youpaid="You put down", mo_costs="It costs", mo_putcoins="Put some money on the counter first.", mo_sameway="Those are the same coins as before. Try other ones!", mo_yours="It is yours!", mo_add="Put them together. Tens first, then ones.", mo_countup="Count up from the smaller one to the bigger one.", mo_no_worth="Not that much. Coins can fool you!", wo_lay="Tap each worm, and it will lie down straight.", wo_up="Now tap them in order, from the shortest to the longest.", wo_down="Now tap them in order, from the longest to the shortest.", wo_string="They stand in different places! Tap one, and cut a string that is just as long.", wo_longer="Which one is longer?", wo_longest="Which one is the longest?", wo_is_longer="is longer than", wo_is_shorter="is shorter than", wo_yes="The string showed us!", wo_lookstring="Look at the red dots. Does it go past the string?", wo_nolonger="Look again. There is a longer one.", wo_noshorter="Look again. There is a shorter one.", wo_clueagain="Listen to the clues again.", wo_done="All in order!", wo_cut="Snip! Now hold the string on the other one.", wo_longerthan="This one is longer than the string.", wo_shorterthan="This one is shorter than the string.", gu_guess_in="Take a guess! About how many inches long is it?", gu_guess_ft="Take a guess! About how many feet long is it?", gu_toolong="That is too long. Look at the ruler, and try again.", gu_tooshort="That is too short. Look at the ruler, and try again.", gu_units_ft="We measured it in feet. If we use inches, will the number be bigger, or smaller?", gu_units_in="We measured it in inches. If we use feet, will the number be bigger, or smaller?", gu_longer="How much longer is", gu_why_ft="An inch is smaller than a foot, so it takes more of them!", gu_why_in="A foot is bigger than an inch, so it takes fewer of them!", gu_right="That makes sense!", gu_nosense_in="Inches are short. Think of a bottle cap.", gu_nosense_ft="Feet are long. Think of a big ruler.", gu_nounits="Look how small one inch is. Would it take more of them, or fewer?", gu_nolonger="Count from where the short one ends to where the long one ends.", gu_inchlonger="inches longer!", gu_exact="Wow, exactly right!", gu_close="So close! That is a good guess. It is", le_find="Take the frog to", le_start="Start at", le_fwd="and jump ahead", le_back="and jump back", le_where="Where did the frog land?", le_far="Jump from", le_to="to", le_howfar="How far did the frog jump?", le_rope="A rope is this many feet long:", le_road="A path is this many feet long:", le_cut="Cut off this many feet:", le_more="Add this many feet:", le_feet="feet.", le_howlong="How long is it now?", le_landed="You are at", le_youjumped="You jumped", le_need="You need to jump", le_flag="The flag is at", le_countjumps="Count the big jumps by ten, and then the small ones.", dy_half="Is that a.m., or p.m.?", dy_am="a.m.", dy_pm="p.m.", dy_set="Set the clock for", dy_twelve="It is twelve o'clock", dy_which="Is that noon, or midnight?", dy_when_noon="Which one is noon, the middle of the day?", dy_when_mid="Which one is midnight, the middle of the night?", dy_order="Tap the pictures in order, from the morning to the night.", dy_later_1="What time is it one hour later?", dy_later_2="What time is it two hours later?", dy_isam="That is in the morning, before noon. So it is a.m.", dy_ispm="That is after noon. So it is p.m.", dy_youset="Your clock says,", dy_need="We need this:", dy_noon="That is noon! Time for lunch.", dy_midnight="That is midnight! Everybody is asleep.", dy_nonoon="Noon is lunch time. Midnight is when we sleep.", dy_crosses="When we go past twelve, a.m. turns into p.m.", dy_onehour="Only the hour changes.", dy_noorder="Something else comes first. What do we do before that?", story_worms="Worm Line-Up! Who is the longest?", story_guess="Guess first, and measure after!", story_store="The Dollar Store is open! Bring your coins.", story_leap="Number Line Leap! Help the frog jump by tens and ones.", story_day="Day and Night! The sky goes round and round behind the clock.", tip_coins="Every coin has its own worth. A quarter is twenty five, a dime is ten, a nickel is five, and a penny is one.", tip_ends="Line up the ends at the start. Then see which one goes the farthest.", tip_units="An inch is small, like a bottle cap. A foot is long, like a big ruler. Twelve inches make one foot.", tip_line="Jump the tens first. Then hop the ones.", tip_ampm="a.m. is from midnight to noon. p.m. is from noon to midnight.")
for _n, _u in [(7, 'ft'), (2, 'in'), (6, 'ft'), (8, 'in'), (40, 'ft'), (9, 'in'), (16, 'ft'), (6, 'in'), (7, 'ft'), (4, 'in'), (5, 'ft'), (10, 'in'), (30, 'ft'), (7, 'in')]:
    for _m, _w in ((_n, 'inches'), (_n, 'feet'), (_n * 10 if _n < 11 else _n // 10, 'inches'), (_n * 10 if _n < 11 else _n // 10, 'feet')): L[f'ba_{_m}_{_w}'] = f'{num(_m)} {_w}.'
for n in range(1, 101): L[f"ct_{n}"] = f"{num(n)} {'cent' if n == 1 else 'cents'}."; L[f"dl_{n}"] = f"{num(n)} {'dollar' if n == 1 else 'dollars'}."
# Storybooks (tools/books.py). A page about the child has four recordings: Liam, Ezra, "My friend", and the rest of the sentence, to go after any other name.
BOOKS = json.loads((pathlib.Path(__file__).parents[1] / "data/books.json").read_text())
import re as _re
for n, b in enumerate(BOOKS):
    L[f"bt_{n}"] = L["ba_" + _re.sub("[^a-z]+", "_", b["name"].lower())] = b["name"] + "."
    for i, p in enumerate(b["pages"]):
        t = p["text"]; L[f"bq_{n}_{i}"] = p["ask"]
        if "{k}" in t:
            for c, k in (("liam", "Liam"), ("ezra", "Ezra"), ("friend", "My friend")): L[f"bk_{n}_{i}_{c}"] = t.replace("{k}", k)
            L[f"bk_{n}_{i}_rest"] = t.replace("{k} ", "")
        else: L[f"bk_{n}_{i}"] = t
        for w in _re.sub(r"[^a-z' ]", "", t.lower().replace("{k}", "")).replace("'", "").split(): L.setdefault("wd_" + w, w + ".")
        if not p["pics"]:
            for a in p["answers"]: L["ba_" + _re.sub("[^a-z]+", "_", a.lower()).strip("_")] = a.rstrip(".") + "."
        else:
            for a in p["answers"]: L.setdefault("wd_" + a, a + ".")
L |= dict(bk_shelf="Story books! Pick one, and we will read it together.", bk_star="Who is in the story?", bk_end="The end! You read the whole book!", bk_look="Look at the page again.", ui_books="Books", ui_story_books="Story books", ui_the_end="The end", ui_read_it_again="Read it again")
# Everybody except Liam and Ezra hears the same stories about Lemur and Eagle
for k in [k for k in L if k.startswith(("sm_", "rd_"))] + ["ui_liam", "ui_ezra", "wd_liam", "wd_ezra"]:
    if k in L and _re.search("Liam|Ezra|liam|ezra", L[k]): L[k + "_pal"] = _re.sub("Liam|liam", "Lemur", _re.sub("Ezra|ezra", "Eagle", L[k]))
# Where a name goes when it is a recording of its own (scripts/Sound.gd)
(pathlib.Path(__file__).parents[1] / "data/name_lines.json").write_text(json.dumps({k: "hi" if k in ("hey", "fam_pick") else "after" if _re.search(r"\{k\}[.!?]$", s) else "before" for k, s in NAMED.items()}, separators=(",", ":")))
def load(folder):
    import types; sys.modules.setdefault("spacy_curated_transformers", types.ModuleType("spacy_curated_transformers"))
    import onnxruntime as ort
    from kokoro_onnx import Kokoro
    from misaki import en, espeak
    o = ort.SessionOptions(); o.intra_op_num_threads = 1
    return en.G2P(trf=False, british=False, fallback=espeak.EspeakFallback(british=False)), Kokoro.from_session(ort.InferenceSession(str(Path(folder) / "kokoro-v1.0.onnx"), o, providers=["CPUExecutionProvider"]), str(Path(folder) / "voices-v1.0.bin"))
def make(g, v, k, speed=None):
    import re, numpy as np, lameenc
    s = L[k]; ph = alone(k[3:], g(s)[0]) if k.startswith("wd_") else g(s)[0].replace("ænd ɹˈɛd", "ænd ɹˈid"); ph = ph.replace("ɹijˈus.", "ɹijˈuz.").replace("wˌʌt ɪz", "wˌʌt ˈɪz").replace("sˈɪksθs", "sˈɪksəθs")
    if k.endswith("_rest") and not re.search(r"[.!?] \w", s): return save(k, *lone(v, ph, .92, len(s) * .036))
    if k.startswith(("wd_", "lt_", "n_", "ui_", "rs_", "ls_", "le_", "rr_")) and not re.search(r"[.!?] \w", s): return save(k, *lone(v, ph, {"wd_own": .86, "wd_he": .74}.get(k, .8) if k.startswith("wd_") or k == "lt_k" else .86 if len(s.split()) < 4 else .92))
    # Very short lines need a little more time to be clear
    a, sr = v.create(ph, voice="af_heart", speed=speed or ({"fw_2_6": 1.0, "fp_2_6": 1.18, "fp_3_6": 1.12, "fm_3_6": 1.0, "fm_4_6": 1.0, "ft_2": 1.0, "ft_3": 1.0, "ft_6": 1.0, "cup_6": 1.0, "we_2": .96, "we_6": 1.06, "we_60": .96, "we_80": .96} | {f"fn_{a}_6": 1.0 for a in range(2, 6)} | {"color_2_6": .9, "color_3_6": .94, "color_4_6": 1.0, "color_5_6": .94, "fam_pick_liam": .84, "m_million_liam": .84}).get(k) or (.8 if k.startswith(("wd_", "lt_")) else .88 if len(s.split()) < 3 or k.startswith("rs_") else .94), is_phonemes=True)
    loud = np.flatnonzero(np.abs(a) > .012); a = a[max(0, loud[0] - int(sr * .03)):loud[-1] + int(sr * (.05 if s[-1] == "," else .12))]
    save(k, a, sr)
def lone(v, ph, speed, least=0):
    """One word by itself starts with a stray sound, so it is said after "Ready?" and cut out in the pause."""
    import numpy as np
    for lead, hush in [(q, h) for h in (.015, .03, .05) for q in ("ɹˈɛdi? ", "ɹˈɛdi! ", "ɹˈɛdi. ", "ðˈɪs wˈʌn. ")]:
        a, sr = v.create(lead + (ph if ph[-1] in ".!?:" else ph + "."), voice="af_heart", speed=speed, is_phonemes=True); w = sr // 100
        still = [np.abs(a[i * w:i * w + w]).max() < hush for i in range(len(a) // w)]; run = 0
        for i, q in enumerate(still):
            if q: run += 1; continue
            if run >= 8 and i > 38:
                loud = np.flatnonzero(np.abs(a) > .012); end = loud[-1] + int(sr * .12)
                # A faint hiss follows the last sound. After a vowel, n, m, l or r it would be heard as an extra s.
                if not ph.strip(" .!?:")[-1] in "szʃʒʧʤfvθðtkp":
                    n = loud[-1] // w
                    while n > i + 8:
                        q = a[n * w:n * w + w]; hiss = np.sqrt((np.diff(q) ** 2).mean()) / (np.sqrt((q ** 2).mean()) + 1e-4)
                        if np.abs(q).max() > .02 and hiss < .6: break
                        n -= 1
                    end = (n + (7 if ph.strip(" .!?:")[-1] in "dbɡ" else 2)) * w    # a final d needs its little tap
                if (end - i * w) / sr < least: break    # cut in a later pause: try another start
                return a[i * w - int(sr * .05):end], sr
            run = 0
    raise ValueError("no pause before " + ph)
def save(k, a, sr):
    import numpy as np, lameenc
    # Same loudness for every line, with soft ends
    e = np.sort(np.abs(a))[int(len(a) * .6):]; a = a * min(.11 / np.sqrt((e ** 2).mean()) * 1.35, .93 / np.abs(a).max()); f = int(sr * .012); a[:f] *= np.linspace(0, 1, f); a[-f * 2:] *= np.linspace(1, 0, f * 2)
    m = lameenc.Encoder(); m.set_bit_rate(32); m.set_in_sample_rate(sr); m.set_channels(1); m.set_quality(2); m.silence()
    (out / f"{k}.mp3").write_bytes(bytes(m.encode((a * 32000).astype("<i2").tobytes()) + m.flush()))
if __name__ == "__main__":
    only = [x for x in sys.argv[2:] if not x.startswith("--")]; g, v = load(sys.argv[1])
    for k in L:
        if not (only and k not in only or "--missing" in sys.argv and (out / f"{k}.mp3").exists()): make(g, v, k)
    print(len(L), "lines")
