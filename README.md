# Number Run

A one-tap running game for learning to add, subtract and tell time. You are the number. Run into a piece to grab it, tap to jump over it, and reach the gate as exactly the right number.

![Menu](docs/menu.png)

## Modes

**Numbers** has 18 levels: up to 10, up to 20, then plus and minus together. Ten frames at the top fill in as the number changes.

![Numbers](docs/numbers.png)

**Clocks** has 18 levels: inside one hour, over the hour, then back and forth. The runner is a clock whose hands move with each piece.

![Clocks](docs/clocks.png)

**Paint** colors every digit and the clock face with brushes, stamps, a rainbow and a fill bucket. The runner wears the paint in every level.

![Paint](docs/paint.png)

## How it plays

- The runner slows down before each piece, so there is time to think. The turtle and rabbit button on the level screen changes how much.
- The strip at the bottom shows every piece on the track.
- Missing the number is not a game over. The track keeps going with new pieces, and the ones that work glow.
- Everything is spoken and works offline. There are no ads, accounts or tracking.
- Every level is open from the start. The replay button makes a new puzzle.

## Build

Open `project.godot` with Godot 4.8. To change the puzzles, edit the recipes at the top of `scripts/Levels.gd`. To run the tests:

```sh
godot --headless --import
godot --headless --script tests/test.gd
```

The tests solve every kind of puzzle, check that every spoken line exists and play all 36 levels.

For Android, install the matching export templates, set the Android SDK and Java paths, then export the Android preset. Keep signing files outside the repository.

`tools/` has the scripts that make the art, sounds and voice lines. See [credits](CREDITS.md).
