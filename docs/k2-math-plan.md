# K-2 math: design plan for 28 new activities

A build plan for Number Journey that covers every kindergarten, grade 1 and grade 2 standard in the Common Core. Nothing that is in the game now is taken out.

**Contents**

1. [Goals](#goals)
2. [How it fits into the game](#how-it-fits-into-the-game)
3. [Rules every activity follows](#rules-every-activity-follows)
4. [The 28 activities](#the-28-activities)
5. [Parts to build once](#parts-to-build-once)
6. [Voice, art and size](#voice-art-and-size)
7. [Saving, daily journey and grown-ups page](#saving-daily-journey-and-grown-ups-page)
8. [Tests](#tests)
9. [Build order](#build-order)
10. [Every standard, checked off](#every-standard-checked-off)
11. [Choices to confirm](#choices-to-confirm)

## Goals

- Every K-2 standard has at least one activity that practices it directly. There are 69: 22 in kindergarten, 21 in grade 1 and 26 in grade 2.
- Each activity teaches with a picture or a tool first, and with bare numbers last.
- A child who can not read can play all of it.
- A grown-up can see which standards are solid and which need work.

## How it fits into the game

Number Journey is built from **worlds**. A world has **places**, a place has six levels, and the sixth level has a beast at the gate. Each of the 28 activities becomes one new place, so this adds 28 places and 168 levels to the 174 that are there now.

| World | Mode id | New or longer | Places |
| --- | --- | --- | --- |
| Count and Compare | `count` | New | 1 Count With Me, 2 Count On Road, 3 Trace the Number, 4 Who Has More?, 6 Ten and Some More, 16 Hungry Crocodile |
| Number Lab | `lab` | New | 5 Hide the Eggs, 10 Flash Facts, 12 True or False Machine, 13 Mystery Box, 14 Flip and Group, 19 Dance Partners |
| Story Time | `story` | New | 11 Story Problems, 22 Dollar Store |
| To 1,000 | `thou` | New | 15 Hundred Chart Hop, 20 Hundreds Harbor, 21 Trading Post, 23 Number Line Leap |
| Shape Lab | `lab3` | New | 8 Where's Bunny?, 9 Stick and Clay Shapes, 18 Block City, 27 Shape Detective, 28 Tile the Floor |
| Measure | `meas` | 4 more places | 7 Clean Up Time, 17 Worm Line-Up, 25 Guess, Then Measure, 26 Graph Garden |
| Clocks | `clock` | 1 more place | 24 Day and Night Clock |

**The menu.** It has 14 buttons now, and five more would make them too small for a five-year-old. The bottom rows become three tabs: **Numbers**, **Shapes and Measure**, and **Play** (Battle, Big Number, Add It Up, 2 Players, Build, Paint, Shop). The game opens on the tab that was used last.

**Finding the right level.** Every place is open from the start, the same as now. Each map page also shows a small K, 1 or 2 leaf, so a grown-up can go straight to a grade.

## Rules every activity follows

These come from how the game works today. A new activity is not done until it follows all of them.

1. **Everything is spoken.** The question, each number that is tapped, the answer, and why a miss was a miss. The "read to me" button and holding a finger both work.
2. **No timer.** Nothing is ever lost for being slow.
3. **A miss is not the end.** It shows what happened, says one short reason, and lets the child try again. The first miss brings a Remember card with one picture and one idea.
4. **Picture, then number.** Levels 1 and 2 use objects, 3 and 4 use a drawing or tool, 5 and 6 use numbers with the picture one tap away.
5. **The right answer is never in the same spot**, and wrong choices are real mistakes that children make, not random numbers.
6. **Big targets.** Nothing smaller than 88 by 88 on a 1280 by 720 screen. Dragging always has a tap-to-place way too.
7. **Color is never the only clue.**
8. **All imperial.** English only.
9. **Three stars, coins, facts and stickers** work the same as in the other worlds.
10. **Same paper look.** Art comes from `tools/art.py`, with no flat shapes or font icons standing in for pictures.

## The 28 activities

All 28 are in the game as of 1.10.0.

Each one lists what the child does, how the six levels grow, what a miss does, and what it needs. Numbers match the list we agreed on.

### Kindergarten

#### 1. Count With Me

**Standards:** K.CC.4, K.CC.5. **World:** Count and Compare. **Beast:** Corvin, who keeps mixing up the piles.

- **Play:** tap each thing to count it. It hops, gets a number tag, and the voice counts along. Then Corvin blows them around and asks, "Still how many?" Nothing was added, so the count has not changed.
- **Turned around:** "Give me 7." The child drags or taps things into a basket and presses Done.

| Level | Things | Layout |
| --- | --- | --- |
| 1 | 1 to 5 | A line |
| 2 | 4 to 10 | A line, then shuffled |
| 3 | 3 to 10 | Scattered |
| 4 | 8 to 15 | Rows |
| 5 | 10 to 20 | A circle, with a marked start |
| 6 | 5 to 20 | "Give me", then one more is added: "Now how many?" |

- **A miss:** the tags fly back on, one by one, with the count out loud. Tapping something twice does not count it twice. It wiggles and keeps its tag.
- **Remember card:** "One number for each thing."
- **Needs:** a counting field that can place things in a line, rows, a circle or scattered with no overlaps.

#### 2. Count On Road

**Standards:** K.CC.1, K.CC.2, 1.NBT.1. **World:** Count and Compare. **Beast:** Tick-Tock.

- **Play:** the runner reaches a gap in a road of number stones. Three stones are offered, and the child picks the one that comes next. The stone drops in and the runner goes on.

| Level | Counting |
| --- | --- |
| 1 | From 1, to 20 |
| 2 | From any number, to 30 |
| 3 | By tens, to 100 |
| 4 | From any number, to 100, always crossing a ten |
| 5 | From any number, to 120, crossing 100 |
| 6 | Two gaps in a row, to 120, and one gap to count back |

- **Wrong choices:** the number before, the ten after (39 then 50), and flipped digits.
- **A miss:** the stone splashes, and the voice counts the last three stones again and stops before the gap.
- **Needs:** the running track from `Run.gd` with a new gate type.

#### 3. Trace the Number

**Standards:** K.CC.3. **World:** Count and Compare. **Beast:** Shag, who hides numbers under snow.

- **Play:** a big number has dots and an arrow. The finger pushes the snow off along the stroke. When it is clear, that many snowballs roll in and are counted.

| Level | Numbers | Help |
| --- | --- | --- |
| 1 | 0 to 3 | Arrows and dots for each stroke |
| 2 | 4 to 6 | The same |
| 3 | 7 to 9 | The same |
| 4 | 0 to 9 | Dots only |
| 5 | 10 to 20 | Dots only |
| 6 | "Here are 14 snowballs. Write it." | A faint number after a miss |

- **How strict:** each stroke is a path with a wide sleeve. The finger has to pass the checkpoints in order. Wobbly is fine. Starting at the wrong end is caught kindly, by showing the arrow again.
- **A miss:** the stroke that went off fades, and only that stroke starts over.
- **Needs:** stroke paths for 0 to 9 that follow the painted numbers, and the brush from Paint. The traced number can be saved as paint for the runner.

#### 4. Who Has More?

**Standards:** K.CC.6, K.CC.7. **World:** Count and Compare. **Beast:** Cake Grump, who always wants the bigger plate.

- **Play:** two plates of treats. "Which has more?", "fewer?" or "Are they the same?" The child taps a plate or the equal button between them. Treats then line up in pairs, so the extras are easy to see.

| Level | Compare |
| --- | --- |
| 1 | Groups to 5, very different |
| 2 | Groups to 10, big things against small things |
| 3 | Groups to 10, one apart, or the same |
| 4 | A group and a number |
| 5 | Two numbers, 1 to 10 |
| 6 | Two numbers, "Which is less?" and "How many more?" |

- **Trap to teach:** level 2 puts four big cakes against six small berries, so size does not win.
- **A miss:** the treats pair up with strings, and the ones left over glow.

#### 5. Hide the Eggs

**Standards:** K.OA.3, K.OA.4. **World:** Number Lab. **Beast:** Bramble.

- **Play:** a hen has 6 eggs and two nests. The child splits them, sees 6 = 2 + 4 written, and finds the other ways. Each new way lights a window on the hen house. In the later levels some eggs are under the hen: "There are 10. You see 7. How many are hiding?"

| Level | Numbers |
| --- | --- |
| 1 | All the ways to make 4, then 5 |
| 2 | All the ways to make 6, then 7 |
| 3 | Three different ways to make 8, 9 or 10 |
| 4 | Hidden part of 5 to 9 |
| 5 | What makes ten, with a ten frame |
| 6 | What makes ten, numbers only |

- **What counts as new:** 2 + 4 and 4 + 2 share one window with two lamps, so turning it around is noticed but not missed.
- **A miss:** the hen lifts up and the hidden eggs are counted on from the ones that show.

#### 6. Ten and Some More

**Standards:** K.NBT.1, 1.NBT.2. **World:** Count and Compare. **Beast:** Old Crab.

- **Play:** shells go into a carton of ten. When it is full, the lid closes and it becomes one ten. The number card shows 14 as a 10 card with a 4 card laid on top, and the two slide apart.

| Level | Numbers |
| --- | --- |
| 1 | 11 to 15, fill the carton, count the extras |
| 2 | 11 to 19 |
| 3 | 10 + ? = 17 |
| 4 | Tens only: 3 cartons is 30 |
| 5 | Tens and ones, 21 to 99, build the number |
| 6 | "4 tens and 12 ones" is 52, by filling one more carton |

- **A miss:** the wrong card slides off, and the cartons are counted by tens, then the shells by ones.

#### 7. Clean Up Time

**Standards:** K.MD.3, 1.MD.4. **World:** Measure. **Beast:** Cake Grump, who threw the toys around.

- **Play:** drag or tap each toy into its bin: by kind, by color, or by size. Then the bins turn into columns to count, and the child puts them in order from fewest to most.

| Level | Sort |
| --- | --- |
| 1 | 2 kinds, up to 8 toys |
| 2 | 3 kinds, up to 10 toys |
| 3 | 3 colors, mixed kinds |
| 4 | Sort, then "How many in this bin?" |
| 5 | Put 3 bins in order |
| 6 | "How many in all?" and "How many more here than there?" |

- **Limits:** no bin ever holds more than 10. Bins with colors also carry a pattern and a name.

#### 8. Where's Bunny?

**Standards:** K.G.1. **World:** Shape Lab. **Beast:** Shag.

- **Play:** Bunny plays hide and seek. "Where is Bunny?" with three spoken choices, then the other way round: "Put Bunny behind the barrel."

| Level | Words |
| --- | --- |
| 1 | Above, below |
| 2 | In front of, behind |
| 3 | Beside, next to |
| 4 | All six, moving Bunny |
| 5 | With shapes: "above the cube" |
| 6 | Two steps: "below the shelf, beside the ball" |

- **A miss:** Bunny pops up and the voice says where she is, compared with where she should be.
- **Look out for:** "in front of" and "behind" need real depth, so the scene uses overlap, size and shadow. Beside and next to are never both offered as choices.

#### 9. Stick and Clay Shapes

**Standards:** K.G.5, 1.G.1, 2.G.1. **World:** Shape Lab. **Beast:** Corvin.

- **Play:** clay balls are corners and sticks are sides. The child joins them to build what is asked, and it snaps together with a wobble. Later the child draws a shape on dot paper.

| Level | Build |
| --- | --- |
| 1 | Triangle, square |
| 2 | Rectangle, hexagon |
| 3 | "A shape with 4 sides", any one works |
| 4 | A cube, with 8 clay balls and 12 sticks |
| 5 | Draw on dot paper: a triangle, then a different one |
| 6 | "5 corners", "4 sides, all the same length" |

- **Any right shape wins.** The check counts corners and sides, and measures sides only when the question asks. A long thin triangle is still a triangle, and the voice says so.
- **A miss:** sides are counted out loud, and the open corner glows.

#### 10. Flash Facts

**Standards:** K.OA.5, 1.OA.6, 2.OA.2. **World:** Number Lab. **Beast:** Longshanks.

- **Play:** a quick round of ten facts as paper flash cards. Right cards go to the "I know it" pile. The others come back later in the round with a picture on them.

| Level | Facts |
| --- | --- |
| 1 | Add within 5 |
| 2 | Take away within 5 |
| 3 | Add and take away within 10 |
| 4 | Doubles, and doubles plus one |
| 5 | Within 20, over the ten |
| 6 | All sums of two one-digit numbers, mixed with taking away within 20 |

- **No timer, on purpose.** The reward for fluency is a "from memory" star when a card was answered before its picture was needed.
- **Uses what is there:** shaky facts from the grown-ups page come up first.

### Grade 1

#### 11. Story Problems

**Standards:** K.OA.1, K.OA.2, 1.OA.1, 1.OA.2, 2.OA.1. **World:** Story Time. **Beast:** all of them, one for each level.

- **Play:** a small paper theater. The voice tells the story while the actors play it out. One amount stays behind a curtain. The child can use the toy counters under the stage, then picks the answer, and the scene plays again to show that it fits. At the end the story is shown as an equation.

All the kinds of stories in the standards are covered, with the missing number in every place:

| Kind | Example | Missing number |
| --- | --- | --- |
| Add to | Bunny had 5 carrots. She found some more. Now she has 9. | End, middle or start |
| Take from | 8 ducks were in the pond. Some flew away. 3 are left. | End, middle or start |
| Put together, take apart | 4 red trucks and 3 blue trucks. | Total, one part, or both parts |
| Compare | Owl has 7 books. Bear has 4. How many more does Owl have? | Difference, bigger or smaller |

| Level | Stories |
| --- | --- |
| 1 | Within 10, acted out, missing number at the end |
| 2 | Within 10, all four kinds |
| 3 | Within 20, missing number in the middle, and three numbers to add |
| 4 | Within 20, comparing, and missing at the start |
| 5 | Within 100, one step |
| 6 | Within 100, two steps |

- **Written by hand, not made up by code.** 24 stories for each level, 144 in all, each with checked numbers and one full recording, so nothing sounds pasted together.
- **No word tricks.** Some stories say "more" where the answer is found by taking away, so children listen to the story and not to one word.
- **Names:** Liam and Ezra star in some of the stories.
- **A miss:** the scene plays again slowly and stops at the part that was missed.

#### 12. True or False Machine

**Standards:** 1.OA.7. **World:** Number Lab. **Beast:** Tick-Tock.

- **Play:** a machine prints an equation on a paper strip. Pull the green lever for true, the orange one for false. A balance scale then shows both sides.

| Level | Equations |
| --- | --- |
| 1 | 3 + 2 = 5, 4 + 1 = 6 |
| 2 | 5 = 2 + 3 and 6 = 6 |
| 3 | 7 - 2 = 4, 8 = 9 - 1 |
| 4 | 4 + 3 = 5 + 2 |
| 5 | 9 + 4 = 10 + 3, within 20 |
| 6 | "Fix it": change one number to make it true |

- **Why level 2 matters:** many children think = means "here comes the answer." These show that it means "the same as."

#### 13. Mystery Box

**Standards:** 1.OA.4, 1.OA.8. **World:** Number Lab. **Beast:** Longshanks.

- **Play:** a number is inside a box: 5 + [box] = 12. The child picks or builds it, the box opens, and both sides are counted.

| Level | Box |
| --- | --- |
| 1 | 3 + ? = 7, within 10 |
| 2 | ? + 4 = 9 |
| 3 | 10 - 8 read as "8 and what makes 10?" |
| 4 | 5 + ? = 12 and 13 - ? = 6, within 20 |
| 5 | ? - 3 = 8 |
| 6 | 11 = ? + 4 and 6 = ? - 5, boxes on either side |

- **A miss:** the number line hops from the known number to the total, one jump for each.

#### 14. Flip and Group

**Standards:** 1.OA.2, 1.OA.3. **World:** Number Lab. **Beast:** Shag.

- **Play:** number blocks on a turntable. Spin 2 + 9 into 9 + 2 and see that nothing changed. With three blocks, the child picks which two to join first. Making a ten sets off a small cheer.

| Level | Numbers |
| --- | --- |
| 1 | Flip within 10 |
| 2 | Flip to start with the bigger number, within 20 |
| 3 | Know 8 + 3? Then what is 3 + 8? |
| 4 | Three numbers, two of them make ten |
| 5 | Three numbers, with a double |
| 6 | Three numbers within 20, any good order, and a short story |

- **Every order gets the right total.** The extra star is for finding the easy pair, and the voice says why it is easy.

#### 15. Hundred Chart Hop

**Standards:** 1.NBT.4, 1.NBT.5, 1.NBT.6, 2.NBT.8. **World:** To 1,000. **Beast:** Longshanks.

- **Play:** a frog on a hundred chart. Down is 10 more, up is 10 less, sideways is 1. Later the chart is folded away and only a small window shows.

| Level | Hops |
| --- | --- |
| 1 | 10 more, 10 less, chart showing |
| 2 | 10 more, 10 less, chart hidden |
| 3 | A two-digit number plus ones, crossing a ten |
| 4 | A two-digit number plus tens |
| 5 | Tens take away tens, 90 - 40 |
| 6 | 10 or 100 more or less, from 100 to 900 |

- **A miss:** the chart opens and shows the hop that was made and the hop that was needed.

#### 16. Hungry Crocodile

**Standards:** 1.NBT.3, 2.NBT.4. **World:** Count and Compare. **Beast:** Old Crab, who is jealous of the crocodile.

- **Play:** two numbers built from hundreds, tens and ones. The child turns the crocodile to eat the bigger one, or shuts its mouth to make an equal sign. Then the crocodile folds into the real sign, <, > or =.
- **The trick wears off.** From level 3 the sign itself is used, and the voice reads the whole sentence: "Forty-two is less than fifty-one."

| Level | Compare |
| --- | --- |
| 1 | 11 to 50, with blocks |
| 2 | 10 to 99, same tens or same ones |
| 3 | 10 to 99, pick the sign |
| 4 | 100 to 999, with blocks |
| 5 | 100 to 999, same hundreds, such as 372 and 327 |
| 6 | Mixed forms: 300 + 40 and 304 |

- **A miss:** the biggest places line up and are compared first.

#### 17. Worm Line-Up

**Standards:** 1.MD.1. **World:** Measure. **Beast:** Corvin.

- **Play:** put three worms in order by length. They wiggle until they are laid straight along a starting line. Later two things can not be moved side by side, so the child cuts a string as long as one and carries it to the other.

| Level | Compare |
| --- | --- |
| 1 | 3 worms, far apart in length |
| 2 | 3 worms, close in length, started at different places |
| 3 | Longest to shortest |
| 4 | String: is the door wider than the couch? |
| 5 | String, 3 things |
| 6 | Clues: the pencil is longer than the crayon, the crayon is longer than the clip |

- **Trap to teach:** ends that do not line up at the start, and a curly worm that is longer than it looks.

#### 18. Block City

**Standards:** K.G.6, 1.G.2. **World:** Shape Lab. **Beast:** Cake Grump.

- **Play:** fill a gray shape with smaller ones, then use the finished piece as one block in something bigger. Two triangles make a square, four squares make a wall, walls and a cone make a tower.

| Level | Build |
| --- | --- |
| 1 | 2 triangles make a square or a rectangle |
| 2 | Triangles, squares and trapezoids fill a hexagon |
| 3 | Half and quarter circles |
| 4 | The same outline in two different ways |
| 5 | Solids: cubes, boxes, cylinders and cones make a tower that matches a picture |
| 6 | Use what you made, three times, to build a street |

- **Uses what is there:** the snapping pieces from the Fractions world and the solid shapes from Shape Names.
- **No floating blocks.** The same check as the Balance puzzles: every solid has to rest on something.

### Grade 2

#### 19. Dance Partners

**Standards:** 2.OA.3. **World:** Number Lab. **Beast:** Bramble, who wants to dance.

- **Play:** animals walk onto a dance floor and pair up. If everybody has a partner, it is even. If one is left, it is odd, and Bramble steps in to dance with the one left over.

| Level | Numbers |
| --- | --- |
| 1 | Pair up to 10, then odd or even |
| 2 | Pair up to 20 |
| 3 | Decide first, then watch them pair |
| 4 | Numbers only, to 20 |
| 5 | Even numbers as doubles: 14 = 7 + 7 |
| 6 | "Sort these into odd and even", and what one more does |

- **A miss:** the pairs form slowly, counted by twos.

#### 20. Hundreds Harbor

**Standards:** 2.NBT.1, 2.NBT.2, 2.NBT.3. **World:** To 1,000. **Beast:** Old Crab.

- **Play:** load a ship with crates of 100, boxes of 10 and single fish. Ten boxes slide together into one crate. The number shows three ways: 347, 300 + 40 + 7, and "three hundred forty-seven."

| Level | Numbers |
| --- | --- |
| 1 | Ten tens make a hundred. Count by hundreds to 900 |
| 2 | Build a number, 101 to 999 |
| 3 | Numbers with a zero: 304 and 340 |
| 4 | Skip count by 5s, 10s and 100s, from any such number, to 1,000 |
| 5 | Match the number, the words and the parts |
| 6 | "What is the 4 worth in 346?" and "5 hundreds, 13 tens" |

- **A miss:** the wrong pile glows and is counted by its own size.

#### 21. Trading Post

**Standards:** 2.NBT.5, 2.NBT.6, 2.NBT.7, 2.NBT.9. **World:** To 1,000. **Beast:** Corvin, who runs the shop.

- **Play:** two numbers as rods and ones on a counter. To add, slide them together. When there are ten ones, tap Trade and they become a ten. To take away when there are not enough ones, trade a ten for ten ones. The written sum fills in beside the blocks, one step at a time, so each mark matches something the child just did.

| Level | Sums |
| --- | --- |
| 1 | Two-digit adding, no trade |
| 2 | Two-digit adding with a trade: 38 + 25 |
| 3 | Two-digit taking away with a trade: 52 - 27 |
| 4 | Three, then four two-digit numbers |
| 5 | Three-digit adding, one trade, then two: 267 + 158 |
| 6 | Three-digit taking away, also over a zero: 304 - 128 |

- **Why it works (2.NBT.9):** after a sum, "Why did we trade?" with three spoken answers and a picture for each. Only one matches what happened.
- **Traps to teach:** 38 + 25 = 513, from never trading, and 52 - 27 = 35, from taking the small digit from the big one. Both are offered as choices, and each has its own reply.

#### 22. Dollar Store

**Standards:** 2.MD.8. **World:** Story Time. **Beast:** Tick-Tock, at the cash register.

- **Play:** pay for a toy with bills and coins. The coins are drawn at their real sizes next to each other. Later, short money stories.

| Level | Money |
| --- | --- |
| 1 | Name the coins and what they are worth, with the bigger-but-worth-less nickel and dime |
| 2 | Pay exactly with coins, to 50¢ |
| 3 | Pay exactly with coins, to 99¢, in two ways |
| 4 | Bills: $1, $5, $10 and $20, whole dollars to $100 |
| 5 | Stories about cents or about dollars |
| 6 | "Do you have enough?" and "How much is left?" |

- **Signs:** 45¢ and $12. The standard does not mix the two as $3.45, so the game does not either.

#### 23. Number Line Leap

**Standards:** 2.MD.5, 2.MD.6. **World:** To 1,000. **Beast:** Longshanks.

- **Play:** a frog on a number line that is also a ruler. Drag it to make a jump, and the jump writes itself above the line. Bigger jumps are split into tens and ones.

| Level | Line |
| --- | --- |
| 1 | Find a number, 0 to 20 |
| 2 | Find a number, 0 to 100, marks every 10 |
| 3 | Add within 100, tens first, then ones |
| 4 | Take away within 100, hopping back |
| 5 | "How far from 38 to 65?" |
| 6 | Length stories: a 60 foot rope, 24 feet cut off |

- **A miss:** the frog shows where it landed, and how far that is from the flag.

#### 24. Day and Night Clock

**Standards:** 2.MD.7. **World:** Clocks. **Beast:** Tick-Tock.

- **Play:** the sky goes round behind the clock. Is breakfast at 7:30 a.m. or p.m.? Then the child sets the clock for a whole day: wake up, school, dinner, bed.

| Level | Time |
| --- | --- |
| 1 | Day or night? Morning is a.m., evening is p.m. |
| 2 | Pick a.m. or p.m. for things we do |
| 3 | Set the clock to five minutes and pick a.m. or p.m. |
| 4 | Noon and midnight |
| 5 | Put four parts of the day in order |
| 6 | "It is 11:30 a.m. An hour later it is...?" |

- **Look out for:** families keep different hours, so only clear cases are used. Nothing that could be either.

#### 25. Guess, Then Measure

**Standards:** 2.MD.2, 2.MD.3, 2.MD.4. **World:** Measure. **Beast:** Corvin.

- **Play:** first a guess, by sliding a ribbon next to the thing with no numbers on it. Then the ruler comes out. Close is good: a guess within one unit gets the star.

| Level | Measure |
| --- | --- |
| 1 | Guess in inches, to 12 |
| 2 | Guess in feet, to 10 |
| 3 | Which guess makes sense? A door is 7 feet, not 7 inches |
| 4 | The same thing in inches, then in feet. Which number is bigger, and why? |
| 5 | How much longer is this one? |
| 6 | How much longer, with neither starting at zero |

- **The big idea in level 4:** smaller units need more of them. The voice says it after the child has seen it.
- **Metric:** the standard also names centimeters and meters. This plan stays with inches and feet. See [choices to confirm](#choices-to-confirm).

#### 26. Graph Garden

**Standards:** 1.MD.4, 2.MD.9, 2.MD.10. **World:** Measure. **Beast:** Shag, who asks nosy questions.

- **Play:** the child makes the graph, then answers questions about it. Flowers are measured to the nearest inch and each one becomes an X on a line plot.

| Level | Graph |
| --- | --- |
| 1 | Picture graph, 3 kinds, tap to add one for each |
| 2 | Bar graph, 3 kinds, pull each bar up |
| 3 | Bar graph, 4 kinds, "how many in all?" |
| 4 | "How many more?" and "How many fewer?" |
| 5 | Line plot from lengths already measured |
| 6 | Measure 6 flowers, make the line plot, then "Which length came up most?" |

- **A miss:** a paper strip lies across the top of the bar to the number line at the side.

#### 27. Shape Detective

**Standards:** K.G.4, 1.G.1, 2.G.1. **World:** Shape Lab. **Beast:** Shag, the thief.

- **Play:** Shag hid in a crowd of shapes. Each clue crosses some off. "I have 4 sides." "All my corners are square." "I am not a square."

| Level | Clues |
| --- | --- |
| 1 | One clue about sides or corners |
| 2 | Flat or solid, and one more clue |
| 3 | Two clues, shapes turned and stretched |
| 4 | "Which clue does not help?" Color and size do not make a triangle |
| 5 | Solids: faces, edges and corners |
| 6 | Three clues: quadrilaterals, pentagons, hexagons and cubes |

- **Careful math:** a square is also a rectangle and a rhombus. The shape list already knows this, and no clue set may leave two right answers.

#### 28. Tile the Floor

**Standards:** 2.G.2. **World:** Shape Lab. **Beast:** Cake Grump, whose kitchen floor is bare.

- **Play:** cover a rectangle with equal squares in rows and columns, then count them. Later only the edge tiles are shown, and the child works out the rest.

| Level | Floor |
| --- | --- |
| 1 | Lay every tile, up to 2 by 4 |
| 2 | Up to 4 by 5, counted by rows |
| 3 | Draw the lines instead of laying tiles |
| 4 | One row and one column showing |
| 5 | A rug covers part of it |
| 6 | Which floor needs more tiles? |

- **A miss:** gaps and overlaps show in red stripes, and the rows are counted out loud: 4, 8, 12.
- **Leads to:** the Times world, where the same picture is 3 times 4.

## Parts to build once

Most of the work is in shared parts. Building these first makes the activities small.

| Part | File | Used by |
| --- | --- | --- |
| Activity base: rounds, ask, answer, miss, win | `scripts/Frac.gd` is this today. Move the shared half to `scripts/Act.gd`, and let Fractions and Measure keep working on top of it | All except 2 and 24 |
| Things to count and drag, with tap to place | `scripts/Pile.gd` | 1, 4, 5, 6, 7, 11, 19, 26 |
| Base-ten blocks: ones, tens, hundreds, trading | `scripts/Tens.gd` | 6, 15, 16, 20, 21 |
| Number line with jumps | `scripts/Line.gd` | 13, 21, 23, 25 |
| Equation strip with a box in any place | `scripts/Sum.gd` | 5, 11, 12, 13, 14, 21 |
| Finger strokes on a path | `scripts/Trace.gd` | 3, 9 |
| Paper theater: actors, props, curtain | `scripts/Stage.gd` | 8, 11, 22 |
| Bars, pictures and line plots | `scripts/Chart.gd` | 7, 26 |
| Snapping shapes and dot paper | Comes out of `scripts/Frac.gd` and `scripts/Geo.gd` | 9, 18, 27, 28 |

**Questions are made by "Kit" files** with no drawing in them, the same as `FracKit.gd` and `MeasKit.gd`: `CountKit.gd`, `LabKit.gd`, `StoryKit.gd`, `ThouKit.gd`, `SpotKit.gd`. A Kit takes a level and a seed and gives back a question, its right answer, its wrong answers, and the reason each wrong answer is wrong. That lets tests check thousands of questions in seconds.

Every wrong answer carries a reason:

```gdscript
{ask = "38+25", right = 63, wrong = [
	{n = 53, why = "no_trade"},     # forgot the new ten
	{n = 513, why = "side_by_side"}, # wrote 5 and 13 next to each other
]}
```

The reason picks the spoken reply and the Remember card, and it is what the grown-ups page reports.

## Voice, art and size

**Voice.** The same voice as the rest of the game, made by `tools/voices.py`.

| Lines | About how many |
| --- | --- |
| Story problems and money stories, one recording each | 180 |
| Questions and directions for 28 places | 220 |
| Replies to misses, by reason | 110 |
| Remember cards | 28 |
| Place stories and button names | 90 |
| **Total** | **about 630** |

Numbers above 100 are already put together from parts in Big Number, so they need no new recordings.

**Art.** About 70 new pictures: the crocodile, hen, nests, cartons, bins, frog, ship, crates, bills, dance floor, theater, clay and sticks, worms, string and floor tiles. Each goes through `tools/art.py` and is looked at next to the old art before it goes in.

**Size.** The new lines and pictures should add about 9 MB. The app is close to GitHub's 100 MiB limit for one file, so this needs the large-file route. See [build order](#build-order).

## Saving, daily journey and grown-ups page

- **Progress:** each new world saves stars by level, the same as now. Old saves load with no change, because new worlds only add keys.
- **Standards:** every question carries the code it practices, such as `2.NBT.4`. The last six answers for each code are kept, graded the way facts are now: new, practicing or solid.
- **Grown-ups page:** a fifth page, **Standards**, lists K, 1 and 2 with a colored mark and a word for each. Tapping one opens an activity that practices it.
- **Today's Journey:** keeps five stops. Two now come from the new worlds, picked from standards that are still being practiced.
- **Math Rescues in Siren City** can use the new Kits later, with no new questions to write.
- **Moving to a new phone:** the code that moves a player has to carry the new keys, and still accept old codes.
- **Stickers:** one new sticker for each new world, and one for finishing a grade.

## Tests

Each activity adds to `tests/test.gd`, or to a new `tests/k2.gd`:

1. **Questions:** 2,000 made at every level. The right answer is right, there is only one, the wrong answers are wrong and all different, and every number is inside the limits of its level.
2. **Words:** every line it can say has a recording, and each new recording is checked by speech recognition.
3. **Play:** each level is finished with simulated touches, once cleanly and once with a miss first.
4. **Screens:** nothing hangs off the edge or overlaps at 1280 by 720, 2400 by 1080, 2048 by 1536 and 1920 by 1200.
5. **Nothing lost:** all older tests still pass, and every old level still opens.
6. **Stories:** each of the 144 stories has its numbers solved by code from the kind of story and compared with the written answer, and is read by a person once.

## Build order

Four releases. Each one is complete by itself, with its own test images and APK.

| Release | Theme | Activities | Why this order |
| --- | --- | --- | --- |
| 1, **done in 1.4.0** | The biggest gaps | 11, 16, 19, 20, 21, 26 | Stories, hundreds and trading are missing today. Builds the base, the blocks, the equation strip and the charts |
| 2, **done in 1.6.0** | Kindergarten | 1, 2, 3, 4, 5, 6, 7, 8 | Fits Ezra, and uses the counting pile and the theater |
| 3, **done in 1.7.0 and 1.10.0** | Facts and shapes | 9, 10, 12, 13, 14, 15, 18, 27, 28 | Mostly new questions on parts that exist by then |
| 4, **done in 1.9.0** | Money, length and time | 17, 22, 23, 24, 25 | Finishes the last standards, then the Standards page is complete |

**In every release:** build the shared part, then the Kit and its tests, then the screen, then voice and art, then the full test suite.

**Before release 1:**

- [ ] Move the APK to GitHub's large-file storage and check that the same direct link still downloads it.
- [ ] Pull `Act.gd` out of `Frac.gd` and see all Fractions and Measure tests still pass.
- [ ] Change the menu to three tabs.
- [ ] Add the standard code to every question that exists today, so the Standards page starts with real history.

**An activity is done when:**

- [ ] All six levels follow the [ten rules](#rules-every-activity-follows).
- [ ] Its tests pass on all four screen sizes.
- [ ] Its wrong answers each have a spoken reason.
- [ ] Its row in the table below is true.

## Every standard, checked off

**Now** means the game already practices it well. A number is an activity in this plan.

### Kindergarten

| Standard | In short | Where |
| --- | --- | --- |
| K.CC.1 | Count to 100 by ones and tens | 2 |
| K.CC.2 | Count on from any number | 2 |
| K.CC.3 | Write 0 to 20 | 3 |
| K.CC.4 | Counting tells how many | 1 |
| K.CC.5 | How many, to 20 | 1 |
| K.CC.6 | More, fewer, the same | 4 |
| K.CC.7 | Compare two numbers to 10 | 4 |
| K.OA.1 | Show adding and taking away | 11 |
| K.OA.2 | Stories within 10 | 11 |
| K.OA.3 | Split numbers to 10 | 5 |
| K.OA.4 | What makes ten | 5 |
| K.OA.5 | Facts within 5 | 10 |
| K.NBT.1 | 11 to 19 as ten and ones | 6 |
| K.MD.1 | Describe length and weight | Now, Measure |
| K.MD.2 | Compare two things | Now, Measure |
| K.MD.3 | Sort and count | 7 |
| K.G.1 | Shapes around us, and where they are | 8 |
| K.G.2 | Name shapes, any way up | Now, Shape Names |
| K.G.3 | Flat or solid | Now, Shape Names |
| K.G.4 | Compare shapes | 27 |
| K.G.5 | Build and draw shapes | 9 |
| K.G.6 | Make bigger shapes | 18 |

### Grade 1

| Standard | In short | Where |
| --- | --- | --- |
| 1.OA.1 | Stories within 20 | 11 |
| 1.OA.2 | Three numbers | 11, 14 |
| 1.OA.3 | Flip and group | 14 |
| 1.OA.4 | Taking away as a missing part | 13 |
| 1.OA.5 | Counting on to add | Now, Numbers |
| 1.OA.6 | Within 20, fluent within 10 | 10, and Numbers now |
| 1.OA.7 | What = means | 12 |
| 1.OA.8 | Find the missing number | 13 |
| 1.NBT.1 | Count, read and write to 120 | 2, with writing in 3 to 20 only |
| 1.NBT.2 | Tens and ones | 6 |
| 1.NBT.3 | Compare two-digit numbers | 16 |
| 1.NBT.4 | Add within 100 | 15 |
| 1.NBT.5 | 10 more, 10 less | 15 |
| 1.NBT.6 | Tens take away tens | 15 |
| 1.MD.1 | Order three lengths | 17 |
| 1.MD.2 | Measure with tiles | Now, Measure |
| 1.MD.3 | Hours and half hours | Now, Clocks |
| 1.MD.4 | Up to three kinds of data | 7, 26 |
| 1.G.1 | What makes a shape | 9, 27 |
| 1.G.2 | Put shapes together | 18 |
| 1.G.3 | Halves and fourths | Now, Fractions |

### Grade 2

| Standard | In short | Where |
| --- | --- | --- |
| 2.OA.1 | One and two step stories within 100 | 11 |
| 2.OA.2 | Facts within 20 from memory | 10 |
| 2.OA.3 | Odd and even | 19 |
| 2.OA.4 | Equal rows, to 5 by 5 | Now, Times |
| 2.NBT.1 | Hundreds, tens and ones | 20 |
| 2.NBT.2 | Count to 1,000 by 5s, 10s and 100s | 20 |
| 2.NBT.3 | Read and write to 1,000 | 20 |
| 2.NBT.4 | Compare three-digit numbers | 16 |
| 2.NBT.5 | Add and subtract within 100 | 21 |
| 2.NBT.6 | Up to four two-digit numbers | 21 |
| 2.NBT.7 | Add and subtract within 1,000 | 21 |
| 2.NBT.8 | 10 or 100 more or less | 15 |
| 2.NBT.9 | Say why it works | 21 |
| 2.MD.1 | Use a ruler | Now, Measure |
| 2.MD.2 | Two units, same thing | 25 |
| 2.MD.3 | Estimate length | 25, inches and feet only |
| 2.MD.4 | How much longer | 25 |
| 2.MD.5 | Length stories | 23 |
| 2.MD.6 | Number line | 23 |
| 2.MD.7 | Five minutes, a.m. and p.m. | 24 |
| 2.MD.8 | Money stories | 22 |
| 2.MD.9 | Line plots | 26 |
| 2.MD.10 | Picture and bar graphs | 26 |
| 2.G.1 | Shapes from clues | 9, 27 |
| 2.G.2 | Rows and columns of squares | 28 |
| 2.G.3 | Halves, thirds and fourths | Now, Fractions |

**Two places where the plan stops short of the standard:** 2.MD.3 leaves out centimeters and meters, and writing numbers by hand stops at 20 while 1.NBT.1 goes to 120.

## Choices to confirm

The plan goes with the first option unless you say otherwise.

| Question | Plan | Other way |
| --- | --- | --- |
| Centimeters and meters | Leave them out, all imperial | Add a switch in the grown-ups page |
| Writing numbers past 20 | Leave it out | Add a seventh level to Trace the Number, to 120 |
| Grade labels | A small K, 1 or 2 leaf on each map page | Only in the grown-ups page |
| Fifth grown-ups page for standards | Yes | Keep standards out of the app |
| Order of releases | Biggest gaps first | Kindergarten first |
