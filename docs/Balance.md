# Blocky Blaster 6.4 • Scoring and balance

In Kids Adventure only the lines count, and the points decide how many stars there are. In the other modes each board has two goals. Meet the score and complete the displayed number of rows or columns. Both lines of a cross count. The full move value goes toward the run total, even when a clear exceeds the board goal. An existing 6.3 checkpoint keeps its old goal through the current board. New boards use the 6.4 rules.

## What earned the points?

Tap the last move or the score to review up to 40 turns from this board. Add the listed base awards, multiply by the combined multiplier, round to the nearest point with a minimum of one, then apply the level factor. Displayed factors may be rounded. Sticker notes describe effects already included. They are not extra points to add again.

Two lines at once give ×1.5. Each extra simultaneous line adds 0.5 to that factor. Consecutive scoring clears give ×1, ×1.25, ×1.5 and so on. Ezra adds ×1.2 for a multi-line move. A two-line clear with 600 base points on the second turn of a streak with Ezra earns 600 × 1.5 × 1.25 × 1.2 = 1,350 before the level factor. Ruby Shield now carries a streak through one miss.

## Kids Adventure since 2.15

`godot --headless -s blocky/tests/kid.gd -- 0 40 35` plays like a small child: it takes any piece, sees the best place about a third of the time, and else puts it somewhere snug. It is a computer player, not a real child. Before 2.15 it lost 20 to 22% of the time on boards 7, 8 and 10. Now no board can be lost, and most boards take about 10 to 30 moves. The last one takes about 40.

## Benchmarks before 2.15

Each row shows individual stages. The first two sets use the same 24 seed families and pilot rotation. The generator may select a different board attempt. Later stages are sampled even after losses. Time trials assume three seconds per move. Moves and lines are medians among wins. The last column counts wins with at most one line.

| Build and play style | Mode | Won / tested | Moves | Lines | ≤1 line |
|---|---|---:|---:|---:|---:|
| 6.3 | Kids Adventure | 234 / 240 | 8 | 2 | 64 |
| 6.3 | Score Attack | 217 / 240 | 11 | 2 | 36 |
| 6.3 | Cosmic Rush | 230 / 240 | 10 | 2 | 50 |
| 6.3 | Boss Rush | 96 / 120 | 13 | 3 | 10 |
| 6.4 | Kids Adventure | 240 / 240 | 11 | 3 | 0 |
| 6.4 | Score Attack | 240 / 240 | 16 | 4 | 0 |
| 6.4 | Cosmic Rush | 240 / 240 | 13 | 3 | 0 |
| 6.4 | Boss Rush | 120 / 120 | 16.5 | 4 | 0 |
| 6.4 varied | Kids Adventure | 118 / 120 | 12 | 3 | 0 |
| 6.4 varied | Score Attack | 107 / 120 | 16 | 4 | 0 |
| 6.4 varied | Cosmic Rush | 114 / 120 | 13 | 3 | 0 |
| 6.4 varied | Boss Rush | 43 / 60 | 17 | 4 | 0 |

The generator tries up to eight deals against the hint player, preferring achievable goals and keeping a fallback for unusually tight boards. The hint replay is a solvability check, not an independent measure of difficulty. The varied run limits the player to a specific tray slot every fourth move when possible. Neither represents a human playtest. The score arithmetic was cross-checked over 27,147 simulated moves including turns after the first goal crossing.

To reproduce one set, run `godot --headless -s tests/balance.gd -- 1 24 /tmp/score.jsonl`. The first number is the mode from 0 to 3. Append `alt` to vary the tray choice. The 6.3 comparison used the same harness without the new receipt and line-goal fields.
