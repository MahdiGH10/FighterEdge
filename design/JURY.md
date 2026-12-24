# Direction jury

Three separate agents, each saw only 12 neutral images (4 per direction, named K, M, T in random order, no author, no brief). They judged stills, not a phone.

| | Senior product designer | MMA coach | First-day beginner | Total rank (lower is better) |
|---|---|---|---|---|
| **C Fight poster** (shown as M) | 1 | 1 (mid-workout: 1) | 2 | **4, winner** |
| A Bout sheet (T) | 2 | 2 (mid-workout: 2) | 1 | 5 |
| B The mat (K) | 3 | 3 (mid-workout: 3) | 3 | 9 |

The result is close: the designer gave C over A about 65% confidence, and said A scales better to lists and forms. The beginner found C's Home a little intimidating. B was last for all three.

## What must change in the winner (each named by the jury)
1. Last 10 seconds: keep the phase, round and drill on screen, make the 8 about 20-25% smaller. All three asked for this.
2. Skip sits about 20 px above Pause: a glove can hit it. Move it to another zone or a clear distance away.
3. Fit-to-width on every line has no hierarchy logic. Use fixed widths for titles and lists; stretch only the timer and one hero word. Home title about 30% smaller.
4. The how-to line under the drill must also show on a small phone; shrink the clock first.
5. `Next up` in rest is tiny and wraps beside Skip: full width and bigger.
6. Home list: name the block ("Conditioning, 12 rounds") with the drills under it, minutes in one column, as in A. "min" on every number.
7. At 130% text and up, `Log session` scrolls with the content instead of filling the pinned bar.
8. Full yellow tires the eyes on food logging, charts and settings: calm ground there, yellow only for "act now".
9. A small label for the next session on a rest day, so it does not read as work for today.

Taken from A: the ruled list with its minutes column and its spacing. Taken from B: Pause alone at the bottom, Skip far from it.

Ideas that need more than UI, not now: how-to texts in German (the drill catalogue is English), drill figures, simpler drill names, a solo-training corner tip.

Side by side: `design/directions/side_by_side.png` (A, B, C from top to bottom). Switch: `git switch design-direction-a` (or `-b`, `-c`) and run the app.
