<img src="docs/fam-logo.png" alt="Mitchellaneous Games logo" width="160">

# Mitchellaneous Games

Games for young kids in one app: ABC 123 Journey, Blocky Blaster, Siren City, Moon Bounce and an arcade. One home screen, one set of players, one star wallet, and one town that the whole family builds and helps.

**[Download the Android APK](https://github.com/jordanbenjaminmitchell/NumberRun/raw/apk/MitchellaneousGames.apk)** for 64-bit phones and tablets with Android 7 or newer.

**[Download for Windows](https://github.com/jordanbenjaminmitchell/NumberRun/raw/apk/MitchellaneousGames.exe)** (353 MB): the whole game in one file for 64-bit Windows, with nothing to install. It is not signed, so Windows may ask first: choose More info, then Run anyway. Esc goes back and F11 changes between full screen and a window. The arrow keys or WASD drive in Siren City, steer in Moon Bounce and walk in Our Town, and the space bar is the big button. In the settings of Siren City the mouse can drive too. Stars are kept on each device separately.

![Home screen](docs/fam-home.png)

| | |
|---|---|
| **[ABC 123 Journey](docs/abc-123-journey.md):** you are the number. Add, take away, tell time, multiply, trade blocks, act out stories, sound out words and read books, with 420 levels on sixteen maps. | ![ABC 123 Journey](docs/menu.png) |
| **[Blocky Blaster](docs/blocky-blaster.md):** fit wooden pieces together to clear rows and columns, and collect stickers that change how you play. The phone turns upright for this one. | ![Blocky Blaster](docs/fam-blocky.png) |
| **[Siren City](docs/siren-city.md):** drive 25 vehicles around a toy town, answer rescue calls, visit the Moon, dinosaurs and Siren Bay, and build your own Super-Truck. | ![Siren City](docs/fam-siren.png) |
| **Moon Bounce:** bounce from the ground to the Moon, past real things at their real heights: a skyscraper, clouds, airplanes, a weather balloon, the northern lights and the space station. Eight helpers float by, a fall never ends the trip for good, and the record is the fewest jumps. Hard mode has three hearts. | ![Moon Bounce](docs/moon-bounce.png) |
| **Arcade:** seven cabinets on two floors, each with the best score of the family and whose it is. Munch Maze, Blocky Blaster, Moon Bounce, the snowball fight, Big Number (reach 999,999,999 in the fewest blocks), Pocket Science and Alchemist Apprentice. Every cabinet is built like the game inside it. | ![Arcade](docs/arcade.png) |
| **Our Town:** the Help button leads here. Three neighbors always need a hand, and every one of them asks for something in a game that fits the child. Stars put up houses, a fire station, a big wheel and more. Walk around, go inside, play in it together, and go to work at the bakery, the post office or the fire station. | ![Our Town](docs/our-town.png) |

## What they share

- **Players:** Liam and Ezra are on the list at every start, and there is room for two more. Up to four, each with a number or one of the crew as their face, and each with their own stars, stickers, paint jobs and saved games in all three.
- **Stars:** every game pays into one wallet, and the ABC 123 Journey shop spends them.
- **Music and voice:** switched once, for everything.
- **Our Town:** built by everybody, with the stars from all three games.
- **Books:** six stories that are read out loud and star the player, thirteen little books that a child sounds out alone, and a mixed-up alphabet to put in order.
- **Moving to a new phone:** one code in the grown-ups page brings a player and all three games.

There are no ads, accounts or tracking, and nothing to buy with money. Everything works offline.

## Names

To teach the voice another name, add it to `NAMES` in `tools/names.py` and run the script. It makes three recordings: one to go in front of a sentence, one for cheers, and one to say hi.

## Build

Open `project.godot` with Godot 4.8. ABC 123 Journey lives in `scripts`, `art` and `voice`, Siren City in `siren`, Blocky Blaster in `blocky`, Pocket Science in `pocket`, and Alchemist Apprentice in `alchemy`. `scripts/App.gd` opens and closes the games, and only one is in memory at a time.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/app.gd
godot --headless --fixed-fps 60 --script tests/garden.gd
godot --headless --fixed-fps 60 --script tests/rescue.gd
godot --headless --fixed-fps 60 --script tests/smooth.gd
godot --headless --fixed-fps 60 --script tests/season.gd
godot --headless --fixed-fps 60 --script tests/music.gd
godot --headless --fixed-fps 60 --script tests/fingers.gd
godot --headless --fixed-fps 60 --script tests/names.gd
godot --headless --fixed-fps 60 --script tests/world.gd
godot --headless --fixed-fps 60 --script tests/read.gd
godot --headless --fixed-fps 60 --script tests/books.gd
godot --headless --fixed-fps 60 --script tests/k2.gd
godot --headless --fixed-fps 60 --script tests/phonics.gd
godot --headless --fixed-fps 60 --script tests/why.gd
godot --headless --fixed-fps 60 --script tests/alpha.gd
godot --headless --fixed-fps 60 --script tests/hints.gd
godot --headless --fixed-fps 60 --script tests/check.gd
godot --headless --fixed-fps 60 --script tests/soap.gd
godot --headless --fixed-fps 60 --script tests/help.gd
godot --headless --fixed-fps 60 --script tests/home.gd
godot --headless --fixed-fps 60 --script tests/bounce.gd
godot --headless --fixed-fps 60 --script tests/snow.gd
godot --headless --fixed-fps 60 --script tests/maze.gd
godot --headless --fixed-fps 60 --script tests/pocket.gd
godot --headless --fixed-fps 60 --script tests/alchemy.gd
godot --headless --fixed-fps 60 --script tests/regulars.gd
godot --headless --fixed-fps 60 --script tests/about.gd
godot --headless --fixed-fps 60 --script tests/abc.gd
godot --headless --fixed-fps 60 --script tests/jobs.gd
godot --headless --fixed-fps 60 --script tests/work.gd
godot --headless --fixed-fps 60 --script tests/town.gd
godot --headless --fixed-fps 60 --script tests/path.gd
godot --headless --fixed-fps 60 --script tests/monkey.gd -- 1 2500
godot --headless --fixed-fps 60 --script tests/test.gd
```

`siren/tests`, `blocky/tests`, `pocket/tests` and `alchemy/tests` hold each game's own checks. For Android, install the matching export templates, set the Android SDK and Java paths, then export the Android preset. The Windows preset works the same way, and `FAM_PC=1 godot --headless -s tests/pc.gd` checks its keys and layout on any computer. Keep signing files outside the repository. See [credits](CREDITS.md).

## What's new

**2.21.0:** 45 new things to do at a rescue, a bigger snowball fight, and a roguelite Alchemist Apprentice.
- **45 new things to do at a rescue in Siren City, 66 in all.** There were 21. 35 of them are brand new calls, and 10 old calls got a better job. The ambulance weaves through traffic, brushes a hippo's teeth and pulls prickles out of a lion's paw. The police car chases a fox with a box of donuts, clears a traffic jam and pulls down a runaway balloon. The fire truck catches jumping animals in a bouncy net, plays the firehouse bells and gets a bath. The bulldozer rolls a snowman, the crane swings a wrecking ball, the excavator digs up a dinosaur, the mail truck sorts, stamps and throws newspapers, the dump truck hauls pumpkins, and the tow truck changes a tire. None of them has a clock, and none can be lost.
- **Snowball fight:** build ten snowballs at once and watch the pyramid grow, up to three of them. Giant, Triple, Bouncy, Frosty and Golden snowballs come out of presents and out of every full pyramid, and a full pyramid can be thrown all at once. It lives in the arcade now, and one of the calls in Siren City is a snowball fight too.
- **Alchemist Apprentice is a full roguelite.** There is no tutorial, every door in the workshop is open from night 1, and full nights are the ones it starts with. A lost tower ends a full run, and the book keeps every recipe. Easy and No rush are still on the title page, and there a lost night starts again.

| ![Rush hour to the hospital](docs/rescue-ambulance.png) | ![Jump into the net](docs/rescue-net.png) |
|---|---|

**2.20.1:** Alchemist Apprentice takes its time.
- **Half as many foes, and twice the time.** A night is 23 to 42 foes in about a minute, a little less on Full. It used to be 41 to 90 in thirty seconds. They get tougher little by little from night 1 to night 9.
- **Three waves, with a breather between them.** The next wave waits while you clear the road, and foes slow down while you aim a bottle.
- **No rush** is a new kind of night. Foes only walk when you do something. The title page switches between No rush, Easy and Full.
- **A lost night starts again**, not the whole game. The tower gets mended a bit, and there are two more bottles.
- **Every new foe has a card** that stops the night, says what it does and shows which of your bottles work.
- Every door in the workshop says what it is for, one of them is marked as a good idea, stars go only to the three best bottles for tonight, and everything at the bottom of the screen has its name on it.

**2.20.0:** a new name, a new symbol, and two big games in the arcade.
- **Mitchellaneous Games** is the new name. The saved games stay where they are, and the update installs over the old app.
- **Liam and Ezra are always there.** They are on the list from the very first start. If one of them is ever missing, he is back at the next one.

**Alchemist Apprentice.** Brew potions by night, and guard the tower till dawn.
- Two candles every night: brew, gather, mix, read a page or improve the turret. Then the tower has to hold for about a minute, in three waves, against everything that comes out of the woods.
- 64 potions, 32 spells, rivals on nights 3, 6 and 9, and 32 names to give to the Stone. Easy nights are for children, full nights for everybody else.
- One finger plays all of it, the cards are read out loud, and a light bulb helps whoever is stuck.
- Every player has their own book, and a night brings stars for the shop.

| ![A siege](docs/alchemist.png) | ![The workshop](docs/alchemist-night.png) |
|---|---|

**Pocket Science.** Pool with real physics, where the chalk has to last nine tables.
- Everything from Pocket Science 1.54 is here: 42 boards, 100 Elements, Isotopes, Catalysts, the Pro Shop, side bets, the daily challenge, handicaps, endless mode and the music.
- It got the cut paper look of the other games. The table and the balls are the same.
- Every player has their own run, records and settings, and a run is saved after every shot. The arcade shows who cleared the most tables.
- **The arcade has two floors,** and the cabinets look like their games: a hedge, a stack of wooden blocks, a rocket under the Moon, a snowy roof, hopping nines, a pool table and a wizard's tower.
- **Big Number** is in the arcade: reach 999,999,999 in as few blocks as possible. Add It Up is still in ABC 123 Journey.
- On a computer, drag back with the mouse to shoot. On a phone, drag to aim and hold the green button.

| ![Pocket Science](docs/pocket-science.png) | ![Pro Shop](docs/pocket-shop.png) |
|---|---|

**2.19.2:** two of the crew look new. Lizzy is a great white shark in a lab coat, with long strawberry blond hair, long lashes, and small teeth when she laughs. She carries a clipboard with a brain on it. Mako took off his goggles and got round glasses, a light brown beard and a mustache, and sits cross-legged on his flying saucer with bare flippers.

| ![Mako and Lizzy](docs/mako-and-lizzy.png) |
|---|

**2.19.1:** Blocky Blaster and Moon Bounce moved into the arcade, so the home screen has four big cards: ABC 123 Journey, Arcade, Our Town and Siren City. Every way to play is still there. Also fixed: one tap could go through two screens at once.

**2.19.0:** the arcade, and a new game in it.
- **Munch Maze.** Run through a maze, eat every cookie, and stay away from the monsters. Every maze is new, there are six lands, and no dead ends. The easy way can not be lost, and hard mode has three hearts.
- **Six powers:** a star to bonk monsters, a snowball that freezes all of them, super shoes, Jack who fetches cookies, a bubble that keeps you safe one time, and monster poison.
- **Arcade.** Munch Maze, Blocky Blaster, Moon Bounce, the snowball fight and Add It Up stand next to each other, and each one shows who in the family has the best score.

| ![Arcade](docs/arcade.png) | ![Munch Maze](docs/munch-maze.png) |
|---|---|

**2.18.0:** a snowball fight, hard mode for Moon Bounce, and everything works with the keyboard on a computer.
- **Snowball fight.** The crew is playing in a snowy park in Siren City. Drive up and join in: tap somebody to throw, tap the snow to run out of the way. Whoever is hit is a snowman for a moment, and at the end there is hot cocoa for everybody.
- **Moon Bounce keeps a record:** the fewest jumps from the Earth to the Moon. Everything gets a little faster on the way up.
- **Hard mode:** three hearts. A fall or a monster from below takes one, and landing on top still bounces.
- **Two new powers.** A snowball freezes a monster, and the ice bounces extra high. Monster poison makes it go poof.
- **A shorter welcome.** Pick a face, type a name, and see real pictures of all five games. Then pick a favorite. The star in the settings shows it again.
- **On a computer:** the upright games are no longer stretched, keys are shown on the buttons, Esc always goes back, and nobody has to drive with the mouse.

| ![Snowball fight](docs/snowball-fight.png) | ![Moon Bounce powers](docs/moon-bounce-powers.png) |
|---|---|
| ![A look at every game](docs/tour.png) | |

**2.17.0:** new buildings all over Siren City, cut out of paper like the ones in Our Town.
- **Every place looks like what it is.** The café has a cup of cocoa on its roof, the bakery a big loaf, the garage a wheel, and the jail is a little castle with a ball court on top. The School, the Garage and City Hall are new in town.
- **Signs are part of the buildings** and lean back, so they can be read from above and from the street.
- **Row houses, cottages, a cabin, a barn, the airport, the circus, the lighthouse, the mountain tunnel** and the stations are new too. Their windows light up at night.
- **From above, the clouds only show their shadows,** so they no longer hide the roofs.

![New buildings](docs/siren-buildings.png)

**2.16.0:** Siren City after dark, and the Windows version. Tap the weather button in Siren City until the moon shows.
- **Real lamp light.** Street lamps light the sidewalk, the trees and whoever walks under them. Thirty new lamps stand along the highways. Windows glow, and every house has its own lights on.
- **Headlights and sirens** light up what they reach: the road, the walls and the water in the bay. The siren beams go round slowly, so nothing flickers fast.
- **Wet streets** mirror the city at night and in the rain. If a phone can not keep up, the mirror turns itself off and the rest stays.
- **Fixed:** a box on the roof covered part of the café sign.

| ![Siren City at night](docs/siren-night.png) | ![Street lamps](docs/siren-night-lamps.png) |
|---|---|

**2.15.1:** the special blocks in Blocky Blaster explain themselves. Tap one on the board, or hold a piece that has one, and a picture and the voice tell what it does. The block that picks up a column looks like a spaceship now, and the special squares have clearer words.

| ![Special blocks](docs/blocky-blocks.png) |
|---|

**2.15.0:** Blocky Blaster for small hands. Stickers that explain themselves, boards that grow, and friends who come to help.
- **All 96 stickers have a picture:** when this happens, you get that. One short sentence goes with it, read out loud. In Kids Adventure the first tap reads a sticker and the second one takes it. A sticker that works is held up over your friend. The [exact rules](docs/Catalog.md) are still there for whoever wants them.
- **Kids Adventure starts small.** The first boards have fewer and bigger squares, and new rules come a little at a time. Filling the lines wins the board, and the points decide between one, two and three stars.
- **No dead ends.** When the box is full, or after every three lines, the friend on the podium comes down and makes room. Jack digs, Ezra flies along a row, Mako beams up a column, Omi uses all her arms, Opi slides on his belly, and Lizzy takes one color.
- **Easier starts** in Score Attack, Cosmic Rush and Boss Rush.
- **The front screen** has the games in alphabetical order.
- **Fixed:** some stickers had the wrong picture, and the paint and planet blocks had traded places.

| ![Blocky Blaster](docs/blocky-refresh.png) |
|---|

**2.14.0:** a town that is alive, an easier start, and better levels.
- **Our Town is alive.** Neighbors run errands, go inside, carry things home, chat in picture bubbles, and go to bed at night. They stop to watch when something is being built. They remember who helped them, and after three helps a neighbor walks along as a best friend.
- **An easy start for a new family.** Pick a face, a name and a level, and play. The first time a game opens, one card shows how it works, with a moving finger and the voice. Players from before go right to the home screen.
- **Better levels in ABC 123 Journey.** All 420 were measured. No level asks the same thing twice, coming back to a level brings other questions, and where the next level is a big step, a child who is not that far yet gets something in between first.
- **A smaller download:** 181 MB, down from 211 MB.
- **Nova has left the crew.** Stars spent on her come back.

| ![Our Town by day](docs/town-day.png) | ![Our Town at night](docs/town-night.png) |
|---|---|
| ![Pick a face](docs/first-face.png) | ![How it works](docs/first-card.png) |

**2.13.0:** Moon Bounce, rescues where the machines do the work, and a simpler home screen.
- **Moon Bounce.** The player bounces by itself and a finger steers, from Earth through every layer of the sky to the Moon. The heights are real, a ruler counts feet and then miles, and the voice names what is there. Six helpers: rocket, propeller hat, bubble, Jack, blocks and super shoes. A bubble catches every fall, and seven rest stops are places to start from next time.
- **Real rescue work.** In 66 Siren City jobs the child now sprays, digs, tows, pours, lifts, leads and heals, with ropes that swing and dirt that slides. One short line says what to do.
- **One clear way on the home screen.** Play is the next stop on the child's own path. Help goes to a neighbor in town. Make has music, coloring, painting and building, and My Things has the shop, stickers, garden and trucks. Today's five stops are in ABC 123 Journey, under Play.
- **Bigger vehicle cards** in Free Drive and the paint shop, on two pages.
- **Better feel.** Water pours, sloshes and settles, the scale at the fair swings, and running and puzzle games can say the question again. Blocky Blaster pieces are real wooden blocks in the hand, glide into place, and go back to the tray when they do not fit.

| ![Moon Bounce](docs/moon-bounce.png) |
|---|
| ![Rescue work](docs/siren-rescue-work.png) |

**2.12.0:** bubbles that behave like bubbles. No new games this time, only better ones.
- **One set of bubble physics everywhere.** Bubbles rise, slow down in the air, wobble like jelly, bump into each other and cling together with a flat film in between. A finger blows them along, and they burst from the spot that was touched. Sound Bubbles, the bubble rescues, the bathtub and the car wash all use it.
- **Car wash foam.** Suds puff up, slide with the sponge, sag down the side and wash off downhill. In the tunnel the foam falls slowly and spreads where it lands, and on the windshield water sticks, lets go and runs.
- **The driver's view is a setting now.** It is off at first: Siren City settings, Driver. The car wash always has its Inside button.

| ![Foam on the fire truck](docs/soap-wash.png) | ![The tunnel](docs/soap-tunnel.png) |
|---|---|
| ![The windshield](docs/soap-glass.png) | ![Sound Bubbles](docs/soap-letters.png) |

**2.11.0:** the Skill Check. Play has hints and second tries, so it can not say what a child can do alone. This can.
- **For the kids:** three skills at a time, up to five questions each, read out loud. No hints, no clock, and nothing says right or wrong. "I don't know yet" is always an answer. The blue button at the end of My Path starts it.
- **Four levels for each standard.** Beginning, Developing, Proficient (four right, with one miss at most) and Mastered (Proficient again a week or more later, with other questions). The last result counts, so a level can go down too.
- **128 standards.** 109 of them have ten questions each, 1,090 in all. The other 19 have to be heard or seen, like writing, counting out loud or telling a story again. For those a grown-up gets a prompt and says how it went.
- **For grown-ups:** the new Mastery tab has the level of every skill, and behind each one the questions, the answers, and the likely mix-up behind a wrong one. Copy it as a message, or as a table for a spreadsheet. [How it works](docs/skill-check.md).

| ![A question](docs/check-question.png) | ![The levels](docs/check-levels.png) |
|---|---|
| ![One skill](docs/check-skill.png) | ![Words](docs/check-words.png) |

**2.10.0:** the driver's seat, everywhere.
- **Boats.** All six have a cabin of their own: a brass bell and a big wooden wheel in the tugboat, a radar in the police boat, a joystick in the hovercraft, mail on the dash of the ferry.
- **The train.** Sit in the engine, behind the fire and the brass gauges. Slide a finger up to go faster and down to stop or back up, and pull the red cord for the whistle. The track has ties now, and a tunnel at each end of town.
- **Missions.** Rescue, Build, Math and Reading missions can be driven from the seat, and the next one starts there too.

| ![The engine of the train](docs/seat-train.png) | ![The tugboat](docs/seat-tugboat.png) |
|---|---|
| ![The police boat](docs/seat-police-boat.png) | ![A mission](docs/seat-mission.png) |

**2.9.0:** the driver's seat, small pieces and a crayon.
- **Drive from the inside.** Every vehicle in Free Drive, the moon rover, the shuttle and the safari jeep have an Inside button. Hold a finger on the street to go and slide it to turn, or turn the steering wheel. The car slows down before a wall, backs up by itself when it is stuck, and follows the street when the wheel is straight. An arrow shows the way to a job, and the wipers go when it rains.
- **Small pieces.** All 21 coloring pictures also come in 57 to 106 pieces with up to 14 paints, like a stained glass window.
- **A crayon.** Color with a finger instead of tapping. The crayon stays in the piece where it started, so it never goes over a line.

| ![Inside the police car](docs/drive-police.png) | ![Inside the helicopter](docs/drive-helicopter.png) |
|---|---|
| ![Small pieces](docs/color-small.png) | ![The crayon](docs/color-crayon.png) |

**2.8.0:** Color by Number.
- **21 pictures and 6 mysteries.** A lion, a puppy, an eagle, a fire truck, a rocket and many more. The mystery pictures are only squares until they are painted.
- **Seven ways to find the right paint:** numbers, dots to count, adding, taking away, tens and ones, big and little letters, and the names of the colors. There is also a way without rules, with any color anywhere.
- **Made for small fingers.** Tap a piece or slide over many. The wrong paint never sticks: the voice reads the piece out loud, and the right pot shakes. The light bulb shows where the paint goes.
- **Nothing is lost.** A picture that is half done waits until next time, and a finished one comes to life.
- **Straight to the car wash:** a button in Free Drive goes there from anywhere in town.

| ![Color by number](docs/color-number.png) | ![Adding](docs/color-add.png) |
|---|---|
| ![A mystery picture](docs/color-mystery.png) | ![The pictures](docs/color-list.png) |

**2.7.0:** a real car wash in Siren City.
- **Mud you can see.** Drive through a puddle and mud sticks to the vehicle, whatever it is, and stays on until it is washed off. A blue sign points the way to the car wash.
- **Wash by hand.** A finger sprays the mud off, rubs soap on with a sponge and rinses the bubbles away. Two fingers work too, and there is no clock.
- **Ride through.** The same vehicle rolls through the tunnel: water jets, rainbow soap, big rollers that climb over the roof, blinking lights and a dryer. Hold a finger down to go faster, and honk the horn.
- **From the driver's seat.** One button moves inside, and every vehicle has a cab of its own: a laptop and a radio in the police car, a pump panel and an air horn cord in the fire truck, joysticks in the digger, a stick and flight dials in a helicopter, and in the mail truck the wheel is on the right. The needles move, the screens work, and tapping the wheel honks. Soap lands on the windshield, and the wipers or a finger wipe it off.

| ![A muddy truck](docs/wash-mud.png) | ![Soap](docs/wash-soap.png) |
|---|---|
| ![The rollers](docs/wash-ride.png) | ![Inside the police car](docs/wash-inside.png) |
| ![Inside the fire truck](docs/wash-fire-truck.png) | ![Inside the mail truck](docs/wash-mail-truck.png) |

**2.6.0:** the Music Room.

| ![The keyboard](docs/music-keyboard.png) | ![Jingle Bells](docs/music-song.png) |
| --- | --- |
| ![The drums](docs/music-drums.png) | ![The beat maker](docs/music-beat.png) |

- **A real keyboard:** black and white keys, as many fingers at once as a child has, and twelve sounds: piano, organ, music box, harp, violin, flute, clarinet, saxophone, trumpet, robot, cats and dogs.
- **More to play:** a xylophone, a guitar with six chords and strings to strum, eight drums, and a beat maker that keeps going behind everything else.
- **Nineteen songs that teach themselves:** Jingle Bells, Twinkle Twinkle Little Star, Happy Birthday, the Alphabet Song and more, and Liam's Jump and Run, written for this game. A star shows the next key, and the music stands on a strip of paper above. Nothing is timed. After that the whole band plays along, or a child tries it without the star, reading the notes.
- **Copy Me:** listen to a few notes and play them back, one more each time, up to eight.
- **Record:** six songs of one's own, kept for each player.
- It opens from the home screen and from the Music Stage in Our Town, where a neighbor may ask for a song. Instrument recordings are credited in [CREDITS.md](CREDITS.md).

**2.5.0:** four seasons in Our Town.

| ![Winter Lights](docs/season-lights.png) | ![Spring](docs/season-spring.png) |
| --- | --- |
| ![Pumpkin Night](docs/season-pumpkin.png) | ![The Winter Fair](docs/season-fair.png) |

- **The town follows the calendar:** snow on the roofs in winter, blossoms in spring, sunflowers in summer, and red and orange leaves in fall. Each season also has four decorations of its own.
- **A fair for every season,** at the edge of town. Dress a snowman, plant rows in the garden, mix lemonade, pay with coins, and make a scale even. That is 24 new days of work and 240 rounds, each day tied to one math and one reading standard. A child can visit any season at any time.
- **Four new stories:** The Snow Day, The Egg That Hopped, Lemonade for a Whale, and The Sleepy Scarecrow.
- **Eight party days:** Winter Lights, New Year, Heart Day, Flower Day, Beach Day, Fireworks Night, Pumpkin Night and Thank-You Dinner. The first visit on the day brings five stars for the town.
- **Birthdays:** a grown-up can set the month and day for each child, on the Players page. The town has a party with cake, balloons and fireworks, and says happy birthday to Liam or Ezra by name. The date is kept on the phone, and moves along when a player is copied to a new one.

**2.4.1:** Blocky Blaster clears lines smoothly again. The careful way of drawing that a phone uses after a crash no longer slows down bursting blocks, and a turn is saved right after they settle instead of during the burst. The version before this one is kept on the `stable-2.4.0` branch.

**2.4.0:** Siren City joins the plan.

![A thank you in Our Town](docs/town-thanks.png)

- **One order for sounds everywhere:** the word rescues in Siren City use the same 19 steps as I Can Read. Building words, beginning and ending sounds, and picture rides wait until a child has the letters for them, and every round there counts toward the next step.
- **Rescues say what went wrong:** a wrong balloon says its own sound, a mixed-up word says where to look (the first letter, the middle or the end), and 74 for 47 hears that the tens and ones are turned around. Firefly Words does this too.
- **Rescues change the town:** after a rescue the fire truck drives through Our Town with confetti and a thank you. The first rescue brings a cat that stays for good, and every third one after that brings another animal, twelve in all. The fire station counts every call.

**2.3.1:** a sturdier Blocky Blaster, and settings that explain themselves.

- **Blocky Blaster still stopped by itself on some phones.** The game screen asked Android for the size of the notch on every frame, from the wrong thread. Now it asks once, when the window changes. The music that only plays during a game is a normal song file, like all the others. If the game ever stops again, it starts in a simpler way by itself: first half the frames and one song, then pilots that stand still.
- **The problem report** now has what Android wrote down about the crash. An error of ours had left that part out.
- **Hold a setting to see what it does,** in one or two sentences, in ABC 123 Journey and Siren City. The voice reads it, and holding does not switch it.
- **The lion is Liam and the eagle is Ezra for every player,** in all three games, the stories and the face picker. They used to be called Lion and Eagle when somebody else was playing. Ezra's player also gets the eagle as its face, once.

![Settings that explain themselves](docs/settings-help.png)

**2.3.0:** a town that needs you, a real order for learning to read, and help that knows what went wrong.

| ![Neighbors in Our Town](docs/town-neighbors.png) | ![I Can Read](docs/i-can-read.png) |
|---|---|
| ![A page to sound out](docs/little-book.png) | ![What happened](docs/what-happened.png) |

- **One big Play button:** it opens the town, where three neighbors need help. One asks for math, one for reading, and one for anything else, always at the right level. Every fifth good deed is a party with a present for the town.
- **Buildings keep giving:** a neighbor belongs to a building, and buildings that were helped often get flags and flowers. Twelve new decorations only come as presents.
- **Sounds in order:** nineteen steps, from c a t h n to ar, or and er. A child only gets words made of sounds that were taught, plus the newest ones. Five good answers open the next step. The word slide, cookie words, sound bubbles, My Path and the neighbors all follow it, and each child has their own place.
- **I Can Read:** thirteen little books that only use those sounds. Nobody reads them for the child. A tapped word is sounded out, letter by letter, and after "I read it!" the voice reads the page too. Jack the pup sits on the best book for each child.
- **The Mixed-Up Alphabet:** Liam's idea. Jack ran through a big open book, and some letters of the alphabet are in the wrong place. Tap two letters, or drag one, and they trade places. Eight pages, from two neighbors that traded to the whole alphabet, with big and little letters, help when it is wanted, and no clock.

  ![The Mixed-Up Alphabet](docs/alphabet-book.png)
- **Help that knows what went wrong:** instead of "Count again", it says "You added 3 and 4. Make 3 groups of 4", with a picture. This works for adding, taking away, times tables, missing numbers, story problems, battles, town jobs and the ride-along rescues. It never tells the answer.
- **About page:** the grown-ups page has one, with the version. A tip button is ready behind a PIN, and stays off for now.
- **Pick your face:** any of the crew, Liam with Jack, Ezra, Mako, Omi, Opi, Lizzy or the old lemur. Tap Change next to a player. Hats and glasses fit them too.

**2.2.1:** Blocky Blaster could stop by itself after about ten seconds on phones with a PowerVR graphics chip, such as the newest Pixels. The board was a small live 3D scene. Now it is drawn flat, with the same wooden blocks. The problem report says more, in case it ever happens again.

**2.2.0:** My Garden, and learning you can trust.

![My Garden](docs/garden.png)

- **My Garden:** every skill is a plant. It grows from a seed to a flower when the child gets it right on different days, and to a golden pot when it is still known weeks later. Plants get thirsty when it is time to check again. The garden is on My Path, and thirsty plants also turn up as stops.
- **Known means known:** a skill now takes eight tries on at least two days with no more than one miss, and then it is asked again after 3 days, a week, three weeks and two months. Three right in a row used to be enough. Older green marks need one more day of proof.
- **Every skill can be practiced by itself:** all 128 math and reading skills have three quick questions of their own, in 335 different ways.
- **No credit for help:** a hint, a second try, or a story that was read aloud no longer counts as knowing a word or a fact. Stars are the same as before.
- **Firefly Words** always has a few words that start with the same letter, so the first letter is not enough.
- **Ladder rescues** are not always about a cat: a monkey, a parrot, a teddy bear, a balloon, a duck, a ball or a robot may need help too. Liam asked for it.
- **Safer saves:** a player who drops off the list comes back, the copy of a save is never replaced by a damaged file, Blocky Blaster keeps a copy too, and moving a player to the same phone twice does not make extra stars.
- **Blocky Blaster** loads new boards faster, is lighter on the phone, and no longer uses the phone's own voice. If the game ever stops by itself, the board is drawn a simpler way next time, and the grown-ups page has a short problem report to copy.
- **The microphone is gone.** The app no longer asks for it. Cheers and names from older versions still play.

**2.1.1:** Liam asked for it: Liam Lemur is now **Liam Lion**, with a carved mane and a tail with a tuft, and the corgi is now a small black puppy in a pumpkin mask. He changed in all the games, in every mood and dance, and the stories say Lion too.

![Liam Lion and his puppy](docs/liam-lion.png)

**2.1.0:** a picture overhaul, jobs in Our Town, and real ladders.

- **465 new pictures.** Every animal, person, food, toy, building, truck, sign and button picture is now cut out of paper shapes for this app. No emoji are left anywhere.
- **Town Jobs.** Build the **Bakery** and the **Post Office**, or go to work at the **Fire Station**. Each has six days of work that need reading and math together: fill an order, find the right house, drive the way it says, put on stamps, raise the ladder, hook up the hose. 180 rounds, each with a math and a reading standard.
- **Ladders in Siren City.** They have two rails and even rungs, they lean up to a roof, and every number is a rung of its own. The cat rescue raises a ladder that grows as it is pulled.
- A new family sticker for nine days of work, and room for 18 buildings in town.

| | |
|---|---|
| ![Bakery](docs/job-bakery.png) | ![Post Office](docs/job-post.png) |
| ![Fire Station](docs/job-fire.png) | ![Climb to the Cat](docs/ladder.png) |

**2.0.0:** Number Journey is now **ABC 123 Journey**. Reading joins the math in the same game, with its own tab, a new title, and a letter and a number walking together on the home screen.

- **13 new places and 78 levels,** from the first letters to short stories. Letters: Alphabet Train and Sand Letters. Sounds: Sound Bubbles, Rhyme Rockets and Beat Band. Words: Word Slide, Cookie Words, Firefly Words and Two Baskets. Read: Silly Sentences, Read and Do, Word Monster and Story Time.
- **24 new short stories** with words that light up as they are read. Some are true, some have a lesson.
- **Letter sounds,** not just letter names. Each one is cut out of a real word.
- **On My Path.** Every trip now has math and reading, and reading has a level of its own. Kids who already have a path start reading a little below their math.
- **For grown-ups:** 59 reading and language standards from kindergarten to grade 2, next to the 69 for math.
- Reading questions in the beast battles, a reading stop in Today's Journey, and seven new Remember cards.

| | |
|---|---|
| ![Alphabet Train](docs/alphabet-train.png) | ![Word Slide](docs/word-slide.png) |
| ![Word Monster](docs/word-monster.png) | ![Story Time](docs/story-time.png) |

**1.12.0:** Our Town, the fourth window on the home screen. The whole family builds it together.

- **Stars build it.** Every star that anybody earns in any of the three games also counts for the town. Building never takes a star out of a wallet.
- **16 buildings,** from houses with your names on them to a fire station, a block tower and a rocket. Pick one, then tap with the hammer to put it up.
- **Everything can be played with:** ride the fire truck, the big wheel and the rocket, stack ten blocks, feed the ducks, eat five scoops of ice cream, or play the music bars.
- **Two can walk at once,** each with their own buttons in a corner, and ride together.
- **Go inside the houses.** Jump on the bed, take a bath, empty the fridge, paint the walls. Anybody can be picked up, and more than one finger works.
- **Doors to the games:** the school opens My Path, the library has the books, and the fire station leads to Siren City. Going home brings you back to town.
- **Decorate** with trees, lamps, benches and more. It gets dark in the evening, and the windows light up.
- **A new family sticker** for six buildings.

![Inside a house](docs/our-town-house.png)

**1.11.0:** My Path, a trail of their own for every child.

- **It finds the right level.** The game looks at what each player has mastered or missed and picks what comes next. Three stars jump ahead, a hard time steps back a little, and what was missed comes back for practice.
- **Five stops, then a present:** something new, some practice, a story book or a reading rescue, something new again, and a big one. The present has a sticker and five stars.
- **One tap to switch players,** and everybody's path stays where it was. The arrow button swaps a stop for something else.
- **For grown-ups:** hold the Grown-ups button in Settings to see each child's week: what they learned, what they are practicing and where they are from kindergarten to grade 2. Plus and minus make the path harder or easier, and one button copies the page as a text message.
- **Every place now says its name out loud.**

![My Path](docs/my-path.png)

**1.10.0:** The last five math activities, with 30 new levels. All 28 from the [K to 2 math plan](docs/k2-math-plan.md) are now in the game.

- **True or False:** a machine prints a number sentence. Pull true or false, and a scale shows both sides. The last level fixes the sentences that are wrong.
- **Flip and Group:** spin the blocks around and nothing changes. Start with the bigger number, or join the easy pair first.
- **Hundred Chart Hop:** a frog hops ten more, ten less and one more. Later the chart is folded away, and then it goes up to 999.
- **Shape Detective:** cross shapes off, clue by clue, until one is left. One level asks which clue does not matter.
- **Tile the Floor:** lay tiles, draw the lines, look under a rug, and count by rows.
- **Three new Remember cards** for these ideas.

![Shape Detective](docs/shape-detective.png)

**1.9.0:** Money, length and time, with 30 new levels.

- **Dollar Store:** paper coins at their real sizes, and bills up to $20. Pay for toys, find another way to pay, and see if there is enough in the purse.
- **Worm Line-Up:** lay curly worms straight, then put them in order. A piece of string compares things that can not stand side by side.
- **Guess and Measure:** guess how long it is, then the ruler comes out. One off still counts as a good guess. Also inches against feet, and how much longer.
- **Number Line Leap:** a frog jumps by tens and ones, ahead and back, and along ropes measured in feet.
- **Day and Night:** the sky turns behind the clock, for a.m., p.m., noon and midnight.
- **Five new Remember cards** for these ideas.

![Dollar Store](docs/dollar-store.png)

**1.8.0:** Story books, and any name.

- **Six story books** on the home screen, two each for kindergarten, grade 1 and grade 2. The words light up as they are read, every word can be tapped to hear it, and pictures bounce. Each page asks one question about the story.
- **The child in the story** is Liam or Ezra, or whoever is playing, drawn as their own number.
- **Any name:** type one, and it shows in all three games. The voice can say more than 600 names in cheers and stories.
- **A name that the voice does not know** can be recorded by a grown-up with one button. The recording stays on the device. Without one, the voice leaves the name out, and never says a wrong one.
- **Standards page:** four more reading standards.

![A story book](docs/story-book.png)

**1.7.0:** Four new activities for facts and shapes, with 24 new levels.

- **Fact Birds:** ten cards and no clock. Each known fact turns into a paper bird on a wire, and the ones known by heart glow gold. "Show me" flips a card to its picture, and that is never a miss. Facts that were hard lately come up first.
- **Mystery Box:** a number hides in the box, and both sides of the beam have to be the same. A wrong guess tips it, and a number line hops to the answer.
- **Stick and Clay:** balls of clay are corners and sticks are sides. Any right shape wins, long and thin ones too. Then build a whole cube.
- **Block City:** small shapes fill a big one, in any way that works. Then fill it another way, stack solids into a tower, and use the house you made as one block in a street.
- **Shape Lab** is the new name of the Hide button, with three places in it.

![Block City](docs/block-city.png)

**1.6.0:** Eight new kindergarten activities, with 48 new levels. Everything is spoken, and most of it is done with a finger, not with answer buttons.

- **Counting Meadow:** touch each animal once and it hops with its own number. Then the wind mixes them up: still the same many.
- **Snow Writing:** push the snow off each stroke of a number, from 0 to 20. Then that many snowballs roll in.
- **Party Plates:** which has more? The treats line up in pairs, and the extra ones glow.
- **Stepping Stones:** drop the missing number into the river and hop on. By ones, by tens, past 100, and backward.
- **Shell Cartons:** ten shells fill a carton, and the lid snaps shut. Fourteen is ten and four.
- **Hen House:** share eggs between two nests to find every way to make a number, then guess how many the hen is hiding.
- **Toy Room:** sort by kind, color or size, then count what is in the bins.
- **Hide and Seek:** above, below, in front, behind and beside, by finding Bunny and by hiding her.
- **Six new Remember cards** for these ideas. Beast battles and Today's Journey use them too.

![Shell Cartons](docs/shell-cartons.png)

**1.5.0:** The math and reading rescues in Siren City are new from top to bottom.

- **Every level teaches one standard.** Six math jobs and six reading jobs have six levels each, from kindergarten to grade 2. See [the whole list](docs/rescue-standards.md).
- **Three rounds each, and something to do with your hands:** put out burning windows, drop rocks into a truck, move people on and off a bus, pull the hands of a clock, pop letter balloons, sort words into trucks, and build words with a crane.
- **Real reading skills:** rhymes, beats, first, last and middle sounds, letter teams, the quiet *e*, opposites, riddles, compound words, word beginnings, and 36 little stories with questions.
- **Find the House and Word Mail** are three houses in a row now.
- **Each job has its own level and stars,** so being good at counting no longer makes the clocks too hard.
- **Standards page:** reading has a page too.

![Put Out the Fire](docs/fam-math-tank.png)

**1.4.0:** Six new math activities for grades K to 2, with 36 new levels.

- **Story Theater:** 144 number stories on a paper stage, some about Liam and Ezra. The actors can be counted by touch, and big numbers are drawn as bars.
- **Crocodile River:** he eats the bigger number, and his open mouth turns into the sign.
- **Dance Floor:** find everybody a partner. One left over is odd, and the beast dances with that one.
- **Hundreds Harbor:** load crates of a hundred, boxes of ten and single fish. Ten boxes jump together into a crate.
- **Trading Post:** add and take away up to 1,000 by sliding blocks together, trading ten ones for a ten, and breaking a ten open.
- **Graph Garden:** picture graphs, bars to pull up, and line plots with a ruler.
- **The menu has three tabs** with bigger buttons: Numbers, Shapes and Measure, and Play. Everything that was there is still there.
- **Standards page** for grown-ups: all 69 math standards for K, 1 and 2, and which ones are solid.
- Beast battles and Today's Journey use the new activities too.

![Story Theater](docs/story-theater.png)

**1.3.0:** Reading Rescues, and the whole app can read itself out loud.

- **Reading Rescues in Siren City:** six word jobs with 250 words. Find the first or last letter, drive to the house with the word on it, load the words you hear, build a word, match words and pictures, and read a sentence. Every word on the screen can be tapped to hear it, and the words light up as a sentence is read.
- **My Words:** all 250 words in one book. A word turns green with a star after it was read right the first time, twice.
- **Read to me:** the blue book button reads a menu out loud, one button at a time. Holding a finger on any button says what it is. Buttons that were silent now say their name, and so does everything in the shop.
- **Two new family stickers:** five reading rescues, and 50 words.
- The Big Journey takes turns between math and reading.

![A sentence and three pictures](docs/fam-reading.png)

**1.2.0:** One big world, and math rescues.

- **Math Rescues in Siren City:** six number jobs with the same trucks and town: find the house, fill the tank, load the truck, give a ride, climb to the cat, and mail on time. Every question is spoken, shown big, and drawn as something to count. A miss shows what happened and lets the child try again. Six levels move up and down by themselves, and Easier and Harder change them by hand.
- **One shop:** 96 things for all three games. New are 14 friends who ride on the truck, 9 kinds of puffs behind it, 8 block designs and 7 places for Blocky Blaster.
- **One sticker book:** 187 stickers from every game, all of which can go on the picture pages, with 8 family stickers that need all three games.
- **Big Journey:** one stop in every game each day, with a sticker and five stars at the end.
- **Visits:** beasts and the Blocky crew live in Siren City, the player's own painted number drives, a rescue truck drives by when a board or a run is won, and the crew cheers on the star card.

**1.1.2:** The voice talks to Liam, Ezra, or both. The app asks who is playing the first time, and the "Talk to" button on the home screen and in every game's settings changes it. 60 lines know each name in ABC 123 Journey and Blocky Blaster, on top of the ones Siren City already had, and Blocky Blaster now cheers out loud. Fixed: the back swipe could leave an empty screen, the paint eraser did not erase, a name typed in small letters made Siren City go quiet, Doctor Liam was called Doctor Ezra, saves survive a dead battery, and two slow memory leaks are gone. `tests/names.gd` and `tests/monkey.gd` are new.

**1.1.1:** Driving works again in Siren City. The new home screen was catching every touch that was not on a button, so trucks, truck painting, two sticks and the swipe jobs never felt a finger. Also fixed: trucks hop past a stopped car when they get stuck behind it, the whole Siren City screen fits on squarer tablets, and skipping the opening no longer opens a game by accident. Steering now follows the touch itself instead of asking the phone where the pointer is. `tests/fingers.gd` now plays all three games with real touches.

**1.1.0:** One look and one voice. Siren City is now a paper toy town, with cut-paper buildings, water, vehicles, menus and 203 recut pictures, and it fills the whole screen. Blocky Blaster has matching lettering and buttons. Every line in Siren City and the Blocky Blaster stickers are read by the same voice as ABC 123 Journey.

**1.0.0:** All three games in one app, with shared players, stars and settings. Siren City's racing mode is gone, and Super-Truck parts now change how the truck drives around town.
