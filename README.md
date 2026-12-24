# Number Run

A one-tap running game for learning to add, subtract and tell time. You are the number. Run into a piece to grab it, tap to jump over it, and reach the gate as exactly the right number.

![Menu](docs/menu.png)

## Modes

**Numbers** has 24 levels: up to 10, up to 20, plus and minus together, then making a ten. Ten frames at the top fill in as the number changes.

![Numbers](docs/numbers.png)

**Clocks** has 24 levels: inside one hour, over the hour, back and forth, then reading the clock, where the gate and the runner show time in different ways. The runner is a clock whose hands move with each piece.

![Clocks](docs/clocks.png)

**Paint** colors every digit and the clock face with brushes, stamps, a rainbow and a fill bucket. The runner wears the paint in every level.

![Paint](docs/paint.png)

## How it plays

- **Wait for me** is the normal speed. The runner stops at each piece until you pick Grab or Jump, with no time limit. Turtle and rabbit speeds are there for a challenge.
- **Guess first** asks for the answer before each piece is added. A right answer earns a star, and a wrong one just shows the answer.
- Every sixth level has a silly monster at the gate. Land on the number and it dances.
- Stars buy hats, shoes and trails in the star shop. There is nothing to buy with money.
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

The tests solve every kind of puzzle, check that every spoken line exists and play all 48 levels at every speed.

For Android, install the matching export templates, set the Android SDK and Java paths, then export the Android preset. Keep signing files outside the repository.

`tools/` has the scripts that make the art, sounds and voice lines. See [credits](CREDITS.md).

## What's new

**0.2.0:** Wait for me, Guess first, Read the clock, Make a ten, boss gates, the star shop, practice notes, family cheers and the accessibility settings.

**0.1.0:** Numbers, clocks and paint mode.
