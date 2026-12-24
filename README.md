# Number Run

A one-tap running game for learning to add, subtract and tell time. You are the number. Run into a piece to grab it, tap to jump over it, and reach the gate as exactly the right number.

**[Download the Android APK](https://github.com/jordanbenjaminmitchell/NumberRun/raw/apk/NumberRun.apk)** for 64-bit phones and tablets with Android 7 or newer.

![Menu](docs/menu.png)

## The adventure

There are 72 levels in six painted worlds: Sunny Meadow, Coral Bay, Candy Land, Star Moon, Clock Town and Snowy Peaks. Each world has its own music, weather and gravity. A monster guards the last gate, and beating it saves a buddy who runs along with you.

![Coral Bay map](docs/map.png)

**Numbers:** up to 10, up to 20, plus and minus together, then making a ten.

![Numbers](docs/numbers.png)

**Clocks:** inside one hour, over the hour, back and forth, then reading the clock.

![Clocks](docs/clocks.png)

**To 100:** tens, tens and ones, skip counting, then coins.

![Coins](docs/coins.png)

**2 Players:** share one screen. Race to the gates, or add both numbers together to make one team number. Each player picks their own number range.

![Two players](docs/two-players.png)

**Paint:** color every digit and the clock face with brushes, stamps, a rainbow and a fill bucket. The runner wears the paint in every level.

![Paint](docs/paint.png)

## How it plays

- **Wait for me** is the normal speed. The runner stops at each piece until you pick Grab or Jump, with no time limit. Turtle and rabbit speeds are there for a challenge.
- **Guess first** asks for the answer before each piece is added. A right answer earns a star, and a wrong one just shows the answer.
- Every sixth level has a silly monster at the gate. Land on the number and it dances.
- Stars buy hats, shoes and trails in the star shop. There is nothing to buy with money.
- Blocks are solid. Grab one and it bursts into the balls, tens rods or coins it is worth, which bounce around and then fly up to be counted. Take away and they tumble off the runner.
- The strip at the bottom shows every piece on the track.
- Missing the number is not a game over. The track keeps going with new pieces, and the ones that work glow.
- Missed facts come back more often. Hold the Grown-ups button in Settings to see which facts are solid and which need practice.
- Everything is spoken and works offline. There are no ads, accounts or tracking.
- Every level is open from the start. The replay button makes a new puzzle.

![Star shop](docs/shop.png)

## Made for more kids

![Easy to see mode](docs/easy-to-see.png)

- One finger plays the whole game. With a keyboard, Space jumps, Enter grabs and 1 to 3 pick an answer.
- Adding is a blue square and taking away is an orange circle, so color is never the only clue.
- Easy to see mode clears the background, and Big words makes the math larger.
- Calm mode takes away the confetti and most of the extra movement.
- Slow talking slows the voice. Tap the goal, the ten frames or the clock to hear it again.
- Families can record up to three cheers. The microphone is only used while recording, and the recordings stay on the device.

## Build

Open `project.godot` with Godot 4.8. To change the puzzles, edit the recipes at the top of `scripts/Levels.gd`. To run the tests:

```sh
godot --headless --import
godot --headless --script tests/test.gd
```

The tests solve every kind of puzzle, check that every spoken line exists and play all 72 levels at every speed, finish two-player games and check that nothing solid overlaps.

For Android, install the matching export templates, set the Android SDK and Java paths, then export the Android preset. Keep signing files outside the repository.

`tools/` has the scripts that make the art, sounds and voice lines. See [credits](CREDITS.md).

## What's new

**0.3.0:** Six painted worlds with a map, story, music and buddies. Real physics. Numbers to 100, skip counting and coins. Two-player race and team games.

**0.2.0:** Wait for me, Guess first, Read the clock, Make a ten, boss gates, the star shop, practice notes, family cheers and the accessibility settings.

**0.1.0:** Numbers, clocks and paint mode.
