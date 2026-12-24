# Three directions (Phase 2, item 5)

Concepts for Home and the session player. One builder per direction, on `design-direction-a`, `-b`, `-c`. Read section 0 and your own direction; ignore the other two.

| | A "Bout sheet" | B "The mat" | C "Fight poster" |
|---|---|---|---|
| Ground | light paper | deep mat green | poster yellow on training days, black on days off |
| Layout | ruled table, rows top to bottom | drawn floor first, words second | every line stretched to the full width |
| Type | Schibsted Grotesk, news-print grotesque | Anybody (square, tile-like) + Barlow | Archivo, one family from narrow to wide |
| Imagery | rules, minute column, tick boxes | the session as a floor of mats | the type itself |
| Time as shape | one thick bar at the foot of the panel | lit mats that go dark | thick rule between clock and drill |
| Work / rest | red panel / whole screen blue | green ground / pale ground | yellow / black |

`design/concepts/sketch_*.png` are quick browser sketches made only to check that these numbers fit. They are not Flutter renders and not the target quality. **Never show them to the jury.** If a sketch and this text differ, the text wins.

Checked: fonts downloaded and measured with fontTools, contrast calculated (WCAG 2), sketches at 390x844 and 360x640, some German. NOT TESTED: real phones, real glare, real 2 m distance, 200% text, Flutter rendering.

---

## 0. Rules for all three

### 0.1 Drawing big type
- Positions are logical px from the top left of the screen, status bar included (390x844: top inset 47, bottom 34. 360x640: top 24, bottom 0).
- For clock digits the **baseline** is given, because line-box centring differs per font. Position by baseline (`Baseline` widget or `TextPainter.computeDistanceToActualBaseline`), not by trial.
- Variable fonts: set `fontVariations: [FontVariation('wght', x), FontVariation('wdth', y)]` **and** the matching `fontWeight`. Declare each family without `weight:` in `pubspec.yaml`. Copy the .ttf and `OFL.txt` from `design/fonts_candidates/<a|b|c>/` into `assets/fonts/<name>/` and register the licence the way Barlow's is.
- Digits: `FontFeature.tabularFigures()` on numbers **only**. In Schibsted it also widens colons, commas and full stops, so give the colon its own span without it.
- **Clock format is m:ss** (`2:59`), and `10:00` only when a stage is 10 minutes or longer. Choose the size from the stage's full length and keep it for the whole stage, so it never jumps at 9:59. The spoken label stays `sessionPlayerTimeLeft`.
- Under 10 s of a **work round** (a stage with `round != null` and not a rest): seconds only (`8`), no colon. Not for warm-up, cool-down or rest.
- Text scaling: clock and anything 40 px or larger uses `AppAccessibility.heroNumeralScaler` capped by the available width. Everything smaller follows the user's setting fully and may push content into the scroll area. Never an ellipsis.

### 0.2 Content that exists (do not add any)
Home, from `TodayView`, `PlanController`, `FightCampController`: date, display name, session title, minutes, `session.blocks`, week done/planned, next session, streak weeks, `kcal left today` + info, corner line, fight countdown, trial or read-only status, verify email, sync notice, first-week checklist, weekly review.
- Block rows come from `session.blocks` in order. Minutes = `PlannedBlock` total (rounds x (work + rest)), so the rows add up to the session's minutes. Name = stage label (`sessionPlayerWarmUp` and so on). For a timed `conditioning` block use the title of its first cue ("Core finisher"), so "Conditioning" is not listed twice.
- A rounds block adds a second line: the unique drill titles or cue titles in order, comma separated. Beginner skill = 6 rounds, intermediate 8, advanced 10; intervals 9/12/15; strength circuits 24/30/36 short rounds.
- No blocks (gym class): no table, floor or list. Title and minutes only.
- New strings needed (EN / DE): `{n} rounds` / `{n} Runden`. Everything else exists: `trainStartSession`, `dashboardLogSession`, `timerWork`, `sessionPlayerRest`, `sessionPlayerStatusPaused`, `timerYourCorner`.
- **German clash:** the rest word is "Pause" and so is the Pause button. Change German `sessionPlayerPause` to **"Anhalten"**. Check that no German test pins it.

### 0.3 Home behaviour, all directions
- Training day, pinned above the nav bar: **Start session** = the only `PrimaryButton`, key `home-today-action`, runs `requireWrite()` then pushes `SessionPlayerScreen`. Beside or below it **Log session**: quiet underlined text, at least 48 high, opens the finish sheet as today (it already refuses in read-only).
- The word "Today" does not appear as a title: the date says it. Name on the right of the date line, wraps to a second line if long.
- Scroll order: sync notice (if any) · read-only banner (if any) · today · first-week checklist · this week · fuel line and corner line · fight · verify email (urgent: directly under the date) · trial line. Trial is one text row `Trial · 6 days left` with a caret, no gold.
- Rest day and no plan: the pinned action stays `Open camp`, but as an outlined button, not the filled main style. Done: outlined `Fuel` (or `Open camp` if nutrition is hidden).
- Fight week: headline is `fightWeekTitle`. The safety sentence `fightWeekWater` stands **complete** directly below at body size, never shortened, never collapsed. Then the countdown (number, `days to go`, phase line, any path warning in full with the warning colour plus icon). Filled button: `Fight week`. If numbers are hidden there is no countdown; the sentence stays.
- Weekly review ready: it is a filled-selected row inside "This week"; `Open camp` stays outlined.
- Keep `THIS WEEK`, `1 of 4 done`, `Next: Thu Skill session`, `60 min`, name and date as exact single texts: tests look for them. Keep one `ListView` on Home.

### 0.4 Player behaviour, all directions
- Fixed: header, phase, clock, time shape, controls. Only the **cue region** scrolls.
- Cue region = `SingleChildScrollView` + `Column` (not a lazy list: the tests must find the text). Its first child has the height of the region and holds the drill title only, wrapped with key `session-drill-card` and opening the drill sheet. Key points, call-strikes switch and `Coming up` follow below the fold. So the live view shows one cue, and a swipe shows the rest. When paused, nothing else changes.
- Rest order: corner note, recovery line, `Next up: ...` (key `session-next-up`, exact one string), then below the fold the next drill, its points, `Coming up`. Free accounts see `CornerCueTeaser` as one text row in the same slot, 48 high, body size.
- Warm-up, cool-down and other single stages: phase word = the stage label, no round line. Cue = title of the first cue.
- Drop the session title and "In progress". `Finish` stays top right, 48 high. X top left, 48x48.
- Session progress: a 6 px strip under the header, key `session-progress`, `FractionallySizedBox` inside (test: 8 px or less).
- Pause/Resume = `PrimaryButton(color:)`, Skip = `GhostButton`. Restyle those widgets; no stock Material buttons.
- Done: phase word `Done`; the clock is replaced by time trained and rounds done; one `Finish` button in Pause's place; no Skip. If that needs more than the screen file, keep `0:00` out and show only the word and the button.
- Reduced motion: every change below becomes an instant swap.
- Copy the timer's wakelock (UX finding 2). The leave question (UX finding 3) belongs to the later build, not to these branches.

### 0.5 Things that carry a meaning in every direction
Work and rest differ in ground, in word and in layout, so they work without colour vision. Warning and error always have an icon and words. Icons: Phosphor only.

---

## A. Bout sheet

**Idea.** The printed running order taped to the wall backstage: who, what, how many rounds, in ruled rows. The app is that sheet of paper; the row that is live now becomes a full block of corner colour.

**Real object.** A bout sheet: one heavy rule on top, a narrow number column, hairlines, no boxes. Red corner and blue corner are the two sides of every bout: here **red = you are working, blue = you are in the corner resting**.

**Why light.** Gyms are bright. Dark screens act as mirrors under ceiling lamps; a pale ground hides reflections and dark-on-light text stays readable. Ink on paper is 15.4:1. Cost: brighter at night and on OLED battery.

### Colour
| Role | Hex | Contrast |
|---|---|---|
| paper (ground, nav, sheets) | `#ECEDE9` | cool print stock, not cream |
| ink (text, rules, ticks, Pause) | `#151614` | 15.4 on paper |
| ink soft (secondary text) | `#54574F` | 6.3 on paper |
| hairline (rows only, never the only edge of a control) | `#B4B7AF` | 1.7 |
| corner red (main action, live work) | `#BE1A20` | 5.3 on paper; white on it 6.3 |
| corner blue (rest only) | `#1C4A86` | 7.5 on paper; white on it 8.9 |
| white (text on red, blue, ink) | `#FFFFFF` | 18.2 on ink |
| success word | `#1F6B3A` | 5.5 on paper |
| warning word | `#8A5300` | 5.4 on paper |

Links are ink and underlined. Red is never a link, chevron or selection. Blue is never a button on Home.
System bars: dark icons on paper and on Home, light on the rest screen. The current logo mark has white parts, so on paper show it in one colour, ink (`BrandMark` with `BlendMode.srcIn`); do not redraw it.

### Type: Schibsted Grotesk (OFL), one family
File `ofl/schibstedgrotesk/SchibstedGrotesk[wght].ttf` in google/fonts (wght 400-900), saved in `fonts_candidates/a/`. Has `tnum`; umlauts and ß present. Measured at wght 800: tabular digit 0.635 em wide, digit height 0.716 em, colon 0.314 em.

| Role | Weight | Size / line | Tracking |
|---|---|---|---|
| clock m:ss | 800 | 162, digits **116 px** tall (360 wide: 147, 105 px) | -2 |
| clock mm:ss | 800 | 126, digits 90 px (360: 115, 82 px) | -2 |
| last 10 s | 800 | 354, digit 253 px (360x640: 268, 192 px) | 0 |
| phase word | 800 | 64 / 68 (360x640: 44 / 46) | -1 |
| drill title, live | 800 | 56 / 62, steps to 44 then 36 until it takes 2 lines at most | -1 |
| corner note | 700 | 28 / 34 (360x640: 22 / 27) | -0.2 |
| page title | 800 | 32 / 38 | -0.6 |
| round line | 700 | 26 / 32 (360x640: 20 / 24) | 0 |
| table minutes | 800 tabular | 26 / 32 | 0 |
| row title | 700 rounds block, 500 others | 18 / 24 | 0 |
| body | 500 | 17 / 23 | 0 |
| secondary | 400 | 15 / 20 | 0 |
| small caps label, `THIS WEEK` only | 700 | 13 / 16 | 0 |

### Space, lines, corners
Side margin 16. Vertical steps 4, 8, 12, 16, 24. Lines: 3 px ink (top of the sheet, top of the action bar), 1 px ink (start and end of a table), 1 px hairline (between rows). Radius 2 on buttons, 0 elsewhere. No shadow, no card.

### Drawn imagery
- **The sheet:** the rules plus a right-aligned minute column, x 16-60; names start at x 76. It is the picture on Home.
- **Tick boxes** for the week: 28x28, 2 px ink outline, 6 apart, right aligned. Done = solid ink. No ticks drawn as handwriting, no paper texture, no torn edges, no stamps.
- **The live block** and its bar.

### Controls
- Main button: red, white 20/800 text, height 64, radius 2, no icon. Pressed: `#9A1418`. Disabled: paper with ink-soft text and 1 px ink-soft outline.
- Outlined button: 2 px ink, ink text 18/700, height 56.
- Selected (chips, segments): solid ink, white text. Unselected: 1 px ink-soft outline. Switch: 2 px ink outline; on = ink track, white thumb; off = paper track, ink thumb.
- Progress: solid ink on hairline track, square ends. Success: solid ink tick box plus the word "done".
- Nav bar: paper, y 754-810 + 34, 1 px hairline on top. Selected = 4 px ink line on its top edge, 66 wide, filled icon, label 13/700. Others ink soft, 13/500.
- Player controls: **Pause 222x88** at x 16, y 722. **Skip 112x72** at x 262, y 730. 24 px between them. German Skip is 148 wide, so Pause becomes 186.

### Home, training day (390x844)
```
y  58  Tue, Dec 15 .......................... Ayoub   15/600
y  91  =========== 3 px ink, x16-374 ===============
y 106  Conditioning session                           title
y 150  60 min                                         17/600 soft
y 184  ----------- 1 px ink ------------------------
y 193  |  10 | Warm-up                                row 50
y 234  ........... hairline
y 243  |  36 | Conditioning, 12 rounds                row 70
       |     | Sprawls, Bag burst, Shadow burst       15 soft
y 304  |   6 | Core finisher                          row 50
y 354  |   8 | Cool-down                              row 50
y 404  ----------- 1 px ink ------------------------
y 424  THIS WEEK                        [#][ ][ ][ ]  boxes y 442
y 442  1 of 4 done   22/800
y 472  Next: Thu Skill session
y 508  ........... hairline
y 522  880 kcal left today                       (i)  17/600, 48 target
y 546  Protein is today's gap: 45 g to go.
y 580  ........... hairline
y 594  Add your next fight                         >
y 670  =========== 3 px ink, full width, bar starts =
y 682  [####  Start session  ####]   Log session      240x64 | 110 wide
y 754  nav: Home  Train  Fuel  Profile
```
- Rest day: title `Rest day`, then `Next: Thu · Skill session`, then the same table for that next session with every row in ink soft and no minute total repeated. Button outlined `Open camp`, full width.
- Done: title `Conditioning session done`, same table, but a 20x20 solid ink tick box replaces each minute number. Button outlined `Fuel`.
- Fight week: title `Fight week` y 106; safety sentence 18/25 at y 150, as many lines as it needs; 1 px rule; `3` at 96/800 with `days to go` 22/700 beside it and `Fight week · day 5 of 7` below; rule; `Fight night · Fri, Dec 18`; this week. Red `Fight week` button full width.
- Read-only: directly under the 3 px rule, a row: sentence 17/600 left, `See plans` underlined right, hairline below. Everything else stays readable.
- No plan: title `No sessions planned`, hint, no table.

### Player (390x844)
```
WORK                                REST (blue covers the whole screen, bars too)
y  47 X                     Finish  y  47 X                     Finish
y  95 ==== session strip 6 px ====  y  95 ==== strip, white on #6F8DB8 ==
y 101 RED block x0-390 to y 706     y 114 Rest                  64/68
y 114 WORK                  64/68   y 312 0:49   baseline, digits 196-312
y 184 Drill round 1 of 3    26/32   y 333 Your corner           17/600
y 352 2:59  baseline, 236-352       y 357 Go to the body. It brings
y 397 The Jab  cue region 390-610         their hands down and opens
                                          the head later.       28/34
y 626 [######### bar 64 high ####]  y 469 Breathe in through ... 17/23
y 706 paper again                   y 527 Next up: Drill round 2 of 3 · The 1-2
y 722 [Pause 222x88] [Skip 112x72]  y 642 [###### bar 48 ###    ]
                                    y 722 [Pause white, ink text] [Skip white outline]

LAST 10 S                           PAUSED
same red block, word and round      block turns paper, 3 px ink line at y 101 and 703
y 228 white field 358x290           y 114 Paused   ink
      red 8, 354 px, centred        y 352 1:59     ink
y 626 bar now shows these 10 s,     y 397 The Jab  ink
      8 of 10 full                  y 626 bar in ink, frozen
drill title hidden                  y 722 [Resume RED] [Skip]
```
Bar: 3 px outline in the text colour, solid fill = time left, shrinks to the left.

**360x640.** Header y 24, strip y 72. Block to y 540: word y 86, round y 134, clock baseline y 282, drill 40/46 at y 302, bar 40 high at y 484. Rest: clock baseline y 250, corner y 270, note y 294, recovery y 379, next y 429, bar 24 high at y 512. Controls 72 high at y 552. Home: action bar y 500, nav y 584; title and the first three rows show, the rest scrolls.
**200% text.** Phase, clock and drill stay (0.1). Note, recovery and next scroll in the cue region; the bar drops to 24 high. Home: `Log session` moves under `Start session`; rows grow, names wrap beside the minutes.
**German.** `Regenerationseinheit` at 32 px is about 334 wide: fits 358. On 328 use 30 px. `Technikrunde 1 von 3` fits at 26.

### Motion
A stage change is a row changing hands: the new block wipes down from the strip in 220 ms, ease-out, one heavy haptic. The bar moves once per second, linear, no glow. Tick box fills left to right in 160 ms when a session is saved. Last 10 s: hard cut, no pulse.

### Recognisable without the logo
Pale sheet, heavy top rule, minutes in the left column, and a solid red or blue block taking over the page.

### Risks
- White on red is the nearest of the three to MMA cliche. The paper and the table must dominate; never use a black ground.
- Can look like a plain table if weights are timid. Keep 3 px, 26/800 and the big jump to 116 px.
- Red and blue have almost the same brightness (1.4:1). Paper against full-bleed is what separates work from rest; do not simplify that away.
- The rest of the app is dark today. A light theme means touching every screen in Phase 4; food photos and login need checking.

---

## B. The mat

**Idea.** Look straight down at the training floor. A session is laid out in mats, one length per minute, and while you train the mats go dark one by one until the floor is gone.

**Real object.** A tatami floor: slabs butted together with thin seams, a pale competition area, and the red danger zone at the edge that tells you that you are nearly out. That is exactly the last ten seconds. Do **not** draw an octagon: it is another company's trademark shape and the reflex answer.

### Colour
| Role | Hex | Contrast |
|---|---|---|
| mat green (ground) | `#123A2E` | |
| deep green (nav, Pause, text on pale) | `#0C2A21` | 13.3 on pale |
| pale mat (text, lit mats = work, main action, rest ground) | `#F0EFE4` | 10.9 on green |
| soft text | `#B4CDBF` | 7.4 on green, 9.1 on deep |
| light green mat (warm-up, cool-down, timed blocks) | `#8FBBA4` | 5.9 against green |
| rest mat | `#3F7F68` | 2.7 against green, 4.1 against pale |
| dark mat (time gone) | `#1D4D3E` | 8.3 against pale |
| rest screen: mats left / gone | `#2C6450` / `#D3DACB` | 6.0 / decorative, on pale |
| danger red (last 10 s frame only) | `#D92F27` | 4.1 against the pale inner line |
| paused ground / mats left / gone | `#2B3431` / `#8E9994` / `#38423F` | pale text 11.1; mats 4.4 |
| warning word and icon | `#F2B84B` | 7.0 on green |
| error word and icon | `#FF9C8F` | 6.2 on green |

The accent is the pale mat itself. There is no second bright colour outside the last ten seconds. Success = pale mat plus the word. No red buttons anywhere.

### Type: Anybody (OFL) for display, Barlow (bundled) for reading
File `ofl/anybody/Anybody[wdth,wght].ttf` (wdth 50-150, wght 100-900), saved in `fonts_candidates/b/`. Its square, blunt shapes echo the mats. `tnum` yes, umlauts yes. Measured at wght 800, wdth 75: tabular digit 0.525 em wide, 0.681 em tall, colon 0.222 em. Never use Anybody for sentences.

| Role | Font, wdth / wght | Size / line |
|---|---|---|
| clock m:ss | Anybody 75 / 800 | 188, digits **128 px** (360 wide: 172, 117 px) |
| clock mm:ss | Anybody 75 / 800 | 146, digits 99 px (360: 133, 91 px) |
| last 10 s | Anybody 125 / 800 | 300, digit 204 px (360x640: 240, 163 px) |
| phase word | Anybody 100 / 800 | 40 / 44 (360x640: 32 / 40) |
| drill title, live | Anybody 85 / 800 | 48 / 56, steps to 40 then 32, 2 lines at most |
| page title | Anybody 85 / 800 | 30 / 36 |
| button | Anybody 85 / 800 | 21 on Home, 26 in the player |
| week count | Anybody 85 / 800 | 20 / 26 |
| corner note | Barlow 600 | 26 / 31 (360x640: 21 / 25) |
| round line | Barlow 600 | 24 / 28 (German or 360: 20) |
| row | Barlow 600 minutes, 500 name | 18 / 28 |
| body / secondary | Barlow 500 / 400 | 17 / 22, 16 / 20 |
| label, `THIS WEEK` only | Barlow 700 | 13 / 16 |

Tracking 0 everywhere.

### Space, lines, corners
Side margin **24** for text and buttons; the floor runs edge to edge with margin 0. That contrast is the layout. Seams 3 px in the ground colour. Radius 4 on buttons, 0 on mats. Outlines 2 px, Pause 3 px. No shadow.

### Drawn imagery: the floor (one `CustomPainter`, two modes)
**Home, session floor.** 10 minutes per row, left to right, top to bottom, like reading. Walk `session.blocks`: every work round is one slab as long as its minutes, every rest one slab, every timed block one slab. A slab that reaches the row's end continues in the next row. Seams only at slab edges: **no minute grid and no numbers on it**, otherwise it reads as a crossword. Colours: work pale, rest `#3F7F68`, timed blocks `#8FBBA4`. A 40 s work / 20 s rest round is simply 0.67 + 0.33 of a minute. Row height = min(39, 240 / rows); on 640 high screens the floor is at most 132.
Below it, each list row starts with a 20x16 swatch of the same colour, so the picture explains itself. Semantics: the floor is excluded, the list speaks.

**Player, stage floor.** The current stage as 10-20 equal mats, always the same total height: up to 60 s: 6 columns of 5 s (30 s = one row); up to 4 min: 6 columns of 10 s; up to 5 min: 5 columns of 15 s; up to 10 min: 5 columns of 30 s; longer: 5 columns of 60 s. Rows = as many as needed. Mats go dark from top left; the current mat is partly dark, moving in 1 s steps. Last 10 s: 5x2 mats of 1 s.

### Controls
- Main button: pale, deep-green text, height 72, radius 4, no icon. Pressed: `#D3DACB`. Disabled: `#1D4D3E` with soft text.
- Outlined button: 2 px pale outline, pale text, height 56.
- Selected: solid pale with deep text. Unselected: 2 px `#8FBBA4` outline, pale text. Switch: on = pale track, deep thumb; off = 2 px pale outline, pale thumb.
- Progress anywhere else: a row of mats, pale = done, `#3F7F68` outline = open. Success: pale mat plus "done".
- Nav bar: deep green, y 754-810 + 34, no line. Selected tab = its quarter is a slab of ground green joined to the page, pale filled icon, 13/700. Others soft, 13/500.
- Player: **Pause 342x96** at x 24, y 706, alone at the bottom. **Skip 96x72** top right of the phase word (y 349), more than 280 px away from Pause. German Skip is 136 wide.

### Home, training day (390x844)
```
y  58  Tue, Dec 15 ......................... Ayoub    16/600, x 24
y  95  [============ warm-up, light green ==========] rows of 39
y 134  [ work  ][r][ work  ][r][ work  ][r][ wo      edge to edge
y 173    rk ][r][ work  ][r][ work  ][r][ work ]
y 212  [r][ work  ][r][ work  ][r][ work ][r]
y 251  [ work  ][r][ work  ][r][==== finisher =====
y 290  ==][============= cool-down =================] ends y 329
y 343  Conditioning session                            30/36
y 380  60 min                                          18/600 soft
y 415  [g] 10 min   Warm-up
y 444  [p] 36 min   Conditioning, 12 rounds
y 470               Sprawls, Bag burst, Shadow burst   16 soft
y 493  [g] 6 min    Core finisher
y 522  [g] 8 min    Cool-down
y 563  THIS WEEK                       [#][ ][ ][ ]    4 mats 39x39, gap 3
y 580  1 of 4 done
       below, scrolls: Next, kcal left, corner line, fight, trial
y 670  [#### Start session ####]   Log session         234x72 | text x 276
y 754  nav
```
The action bar has the ground colour and starts at y 662 with no line; content is clipped there.
- Rest day: the floor shows the **next** session as 2 px `#8FBBA4` outlines, nothing lit. Title `Rest day`, `Next: Thu · Skill session`, then the rest. Outlined `Open camp`.
- Done: every slab is pale, one lit floor. Title `Conditioning session done`. Outlined `Fuel`.
- Fight week: the floor becomes 7 slabs, one per day of fight week, 390/7 wide and 117 high: past days `#8FBBA4`, today pale, days ahead outlined (from `Fight week · day 5 of 7`). Then title `Fight week`, the safety sentence 18/25 in full, `3 days to go` with the 3 at 72, the date. Pale `Fight week` button, full width. Outside days 1-7, no floor.
- Read-only: a pale-outlined row above the floor, sentence plus `See plans` underlined, at least 56 high.
- No plan or gym class: no floor; title at y 107.

### Player (390x844)
```
WORK, ground green                  REST, ground PALE, text deep green
y  47 X                     Finish  y  47 X                     Finish
y  95 ==== session strip 6 px ====  y  95 ==== strip ====
y 101 [  ][  ][  ][  ][  ][  ]      y 101 [  ][  ][##][##][##][##]
      [##][##][##][##][##][##]            [##][##][##][##][##][##]
      [##][##][##][##][##][##]      y 227 floor ends (126 high)
y 335 floor ends (234 high)         y 241 Rest 40/44        [Skip 96x72]
y 349 WORK   40/44     [Skip 96x72] y 456 0:49  baseline, digits 328-456
y 393 Drill round 1 of 3            y 470 Your corner           17/22, 600
y 564 2:59   baseline, 436-564      y 494 Go to the body. It brings their
y 595 The Jab  cue region 586-694         hands down and opens the head
y 706 [      Pause 342x96       ]         later.                26/31
      deep fill, 3 px pale line     y 595 Breathe in through ... 17/22
                                    y 647 Next up: Drill round 2 of 3 · The 1-2
                                    y 706 [ Pause, deep fill, pale text ]

LAST 10 S                           PAUSED, ground #2B3431 (no green left)
red frame 14 px round the screen,   floor frozen, mats grey
3 px pale line inside it            y 349 Paused            [Skip]
5x2 mats, one per second            y 564 1:59
y 349 WORK + round + Skip           y 595 The Jab
y 634 8  baseline, 430-634, x 24    y 706 [ Resume, PALE fill ]
drill title hidden
```
The sketch shows an older, taller rest floor without `Your corner`; use the numbers above.

**360x640.** Header y 24. Work floor y 78-188, phase y 196, Skip 72 high y 196, clock baseline y 387, drill 38/44 y 411, Pause 72 high y 552. Rest floor y 78-134, phase y 142, clock baseline y 333, `Your corner` y 343, note y 365, recovery y 446, next y 496. Home: floor at most 132, title y 214, then two or three rows; action bar y 500.
**200% text.** The floor shrinks to 78 high (work) or 40 (rest); round line wraps under the word; Skip stays 72 high and grows wider. The rest scrolls. Home: `Log session` under `Start session`, list names wrap under the minutes.
**German.** `Technikrunde 1 von 3` collides with the wider Skip at 24 px: use 20 px. `Regenerationseinheit` at 30 px is about 315 wide: fits 342; on 312 use 28.

### Motion
A mat goes dark with a 200 ms fade, once per mat, not per second. Stage change: the ground flips and the new floor is laid row by row, 40 ms apart, 240 ms in all. Start session: the Home floor stays while the rest cuts to the player (no zoom). The red frame appears in one cut. Saving a session lights one week mat.

### Recognisable without the logo
Nobody else shows a workout as a floor from above, in mat green, with the time left as an area you can see from across the room.

### Risks
- The Home floor can look like a crossword, a brick wall or a contribution chart. Seams only at slab edges, no numbers, slabs with real lengths, swatches in the list.
- Lit means "still to do" in the player but "done" in the week row. Words sit beside both; if the jury stumbles, change the week row to ticks.
- Green on green steps are close in glare. The list repeats everything in words.
- Red on green is weak for red-green colour blindness. The pale line inside the frame, the single huge digit and the ten mats carry the message.
- The clock starts lower than in A and C because the floor comes first.

---

## C. Fight poster

**Idea.** The cheap card poster in the gym window: bright stock, black ink, every line set in whatever width of type fills the sheet edge to edge. Training day = the poster is up; day off = the wall is black.

**Real object.** Letterpress bout posters. The printer had wood type in many widths and chose one per line, so names of any length filled the same measure. We do the same with one variable font and its width axis. No aged paper, stars, splatter, halftone or "VS".

**Ground.** The yellow is a light ground for training: ink on it is 11.4:1, higher than white on today's red button, and it reads in a bright room. Black is for rest, days off and the calmer screens, so the app is not yellow all day.

### Colour
| Role | Hex | Contrast |
|---|---|---|
| poster yellow (training day, live work, main action on black) | `#F7C325` | 11.4 against ink |
| ink (text on yellow, ground on days off, rest, nav) | `#131210` | |
| white (text on ink) | `#F5F3EC` | 16.9 on ink |
| soft on yellow | `#4A3C08` | 6.6 |
| soft on ink | `#B5B0A2` | 8.6 |
| paused ground | `#35332E` | white on it 11.4 |
| success word: on ink / on yellow | `#7BC98F` / `#1C4A28` | 9.4 / 6.2 |
| warning and error word: on ink / on yellow | `#FF7A66` / `#8E1212` | 7.3 / 5.7 |

One accent. No red as a brand colour. Other tabs use the ink ground, white text, and yellow only for the main action. On yellow the logo mark is one colour, ink.

### Type: Archivo (OFL), one family, width axis 62-125
File `ofl/archivo/Archivo[wdth,wght].ttf` (wght 100-900), saved in `fonts_candidates/c/`. `tnum` yes, umlauts yes. Measured at wght 800, wdth 62: tabular digit 0.429 em wide, 0.700 em tall, colon 0.221 em. Sentence case, not capitals; `WORK` is the only word in capitals.

**The fit rule** (`FitLine` widget, used for lines marked FIT): given a line, a width and a start size,
1. measure at wdth 62. If it is too wide, keep 62 and reduce the size until it fits;
2. otherwise binary-search wdth between 62 and 125 until the line is as wide as the measure;
3. if it is still short at 125, enlarge up to 1.3x; if still short, leave it left-aligned.
Cache by text, width and scale. A title with a space uses **one** line if the size at wdth 62 is 64 or more, otherwise two lines broken at the best space. Build a two-line title as one `Text.rich` whose spans have their own width, so `find.text('Conditioning session')` still finds one text.

| Role | wdth / wght | Size / line |
|---|---|---|
| clock m:ss | 62 / 800 | 237, digits **166 px** (360 wide: 218, 152 px) |
| clock mm:ss | 62 / 800 | 185, digits 129 px (360: 169, 118 px) |
| last 10 s | 100 / 900 | 511, digit 358 px (360x640: as tall as fits, about 300) |
| phase word FIT | - / 900 | 100 / 86 (360x640: 72 / 62; rest 56 / 50) |
| drill title, live FIT | - / 900 | 96 / 84, long names two lines of about 56 / 54 (360x640: 60 / 52) |
| round line FIT | - / 800 | 38 / 44 (360x640: 30 / 34) |
| page title FIT | - / 900 | 76 / 70 |
| fact line FIT | - / 800 | 34 / 40 |
| corner note | 75 / 800 | 31 / 35 (360x640: 24 / 27) |
| button | 75 / 900 Home, 85 / 900 player | 28, 38 (360x640: 32) |
| row name / minutes | 87 / 600, 87 / 800 | 18 / 28 |
| week count | 100 / 900 | 24 / 30 |
| body / secondary | 100 / 500, 400 | 17 / 23, 16 / 22 |
| label, `THIS WEEK` only | 100 / 700 | 13 / 16 |

Tracking -0.01 em on FIT lines, 0 elsewhere.

### Space, lines, corners
Side margin 16. FIT lines sit tight, 4 px apart; blocks are 12-16 apart. Rules: 4 px around the fact line, 2 px between sections, 3 px outlines. Radius 0 everywhere. No shadow, no card.

### Drawn imagery
The type is the picture. Nothing else is drawn except thick rules and the time bar, which is a rule that gets shorter.

### Controls
- Main button on yellow: ink fill, yellow text, height 72. On ink: yellow fill, ink text. Pressed: `#35332E` or `#DDAA12`. No icon.
- Outlined button: 3 px, 18/700, height 56.
- Selected: solid block of the text colour with the ground colour as text. Unselected: 2 px outline. Switch: on = solid track; off = 2 px outline; thumb always the text colour or its inverse, at least 3:1.
- Progress: solid rule on a 3 px outline, square. Week: 4 blocks 30x40, 6 apart, solid = done. Success: solid block plus the word.
- Nav bar: ink, y 754-810 + 34, also on yellow days. Selected = yellow filled icon and label 13/700. Others `#B5B0A2`, 13/500.
- Player: **Pause is the whole foot of the screen: 390x128** (y 716-844, label centred above the home indicator). **Skip 112x72** outlined at right, y 620-692, 24 px above it. German Skip is 150 wide.

### Home, training day (390x844), ground yellow
```
y  56  Tue, Dec 15 ......................... Ayoub    16/700
y  86  Conditioning                          FIT      76/70
y 154  session                               FIT      76/70
y 238  ############ 4 px ######################
y 250  60 min · 12 rounds                    FIT      34/40
y 298  ############ 4 px ######################
y 314  Warm-up                              10 min    rows of 30
y 344  Sprawls, Bag burst, Shadow burst     36 min
y 374  Core finisher                         6 min
y 404  Cool-down                             8 min
y 448  ------------ 2 px ----------------------
y 460  THIS WEEK                      [#][ ][ ][ ]
y 478  1 of 4 done
y 510  Next: Thu Skill session
y 546  ------------ 2 px ----------------------
y 558  880 kcal left today                     (i)
y 582  Protein is today's gap: 45 g to go.
       scrolls: fight, trial
y 630  [############ Start session ############]     358x72
y 704  Log session                                    48 high, underlined
y 754  nav, ink
```
A rounds row lists the drills instead of repeating "Conditioning"; two lines if needed. For the exact text `60 min` keep the fact line as two texts in one row (`60 min` and `· 12 rounds`) that share one width value.
- Rest day: ground ink. `Rest day` FIT in white, 4 px rules around `Next: Thu · Skill session` FIT, then this week and fuel. Outlined `Open camp`, y 682. Yellow only in the nav.
- Done: ground ink. Title `Conditioning session done` FIT in white, two lines. Fact line `60 min`. Outlined `Fuel`. The poster has come down: that is the reward signal, plus one more solid block in the week.
- Fight week: ground yellow. `Fight week` FIT; 4 px rule; safety sentence complete at 21/27, weight 600; 4 px rule; `3` at 200/900 (digit 140 px) with `days to go` FIT beside it and `Fight week · day 5 of 7` below; date; this week. Main button `Fight week`.
- Read-only: ground ink, white type (nothing is up). Banner row under the date with `See plans` underlined in yellow. `Start session` yellow; tapping opens the paywall.
- No plan: ground ink, `No sessions planned` FIT.

### Player (390x844)
```
WORK, ground yellow                 REST, ground ink, big type yellow
y  47 X                     Finish  y  47 X                     Finish
y  95 ==== session strip 6 px ====  y  95 ==== strip ====
y 109 WORK                 FIT      y 109 Rest                 FIT
y 199 Drill round 1 of 3   FIT      y 364 0:49  baseline, digits 198-364
y 412 2:59  baseline, 246-412       y 380 [######## bar 24 ###    ]
y 428 [######### bar 24 #########]  y 414 Your corner          yellow 17/22
y 466 The Jab              FIT      y 438 Go to the body. It brings their
      cue region 460-608                  hands down and opens the head
                                          later.           white 31/35
y 620                   [Skip]      y 553 Breathe in through ...  white 17/23
y 716 ########## Pause ##########   y 632 Next up: Drill round    [Skip]
      ink fill, white text                2 of 3 · The 1-2, 226 wide
                                    y 716 ####### Pause, WHITE fill #######

LAST 10 S                           PAUSED, ground #35332E, all type white
word, round and drill hidden        y 109 Paused               FIT
y 463 8  baseline, 105-463,         y 199 Drill round 1 of 3   FIT
      centred, 358 px tall          y 412 1:59
y 485 bar: these 10 s               y 428 bar frozen
y 620                   [Skip]      y 466 The Jab              FIT
y 716 Pause                         y 716 ###### Resume, YELLOW fill ######
```
The sketch leaves out `Your corner`; the numbers here include it.
In the last 10 s keep the hidden words for screen readers (semantics), because sight and speech differ here.

**360x640.** Header y 24, strip y 72. Word y 82, round y 148, clock baseline y 337, bar 16 high y 353, drill y 375, Skip y 480, Pause 72 high y 568. Rest: word 56/50 y 82, clock 174 px (digits 122) baseline y 263, bar y 279, `Your corner` y 299, note y 321, recovery y 408, next beside Skip. Home: title starts y 62 at 64/60, `Start session` 64 high, bar from y 456, rows scroll.
**200% text.** FIT lines are bound to the width, so they do not grow and never overflow. Note, recovery, next and rows grow and scroll; `Next up` moves above Skip at full width. Home rows put minutes under the name.
**German.** This is the direction that likes long words: `Konditionseinheit` fills one line at about 59 px, `Regenerationseinheit` at about 48, `Technikrunde 1 von 3` simply gets narrower. If a title takes one line, everything below moves up; no hole.

### Motion
Like a sheet being replaced: the new ground cuts in from the bottom in 180 ms, full width, no fade, one haptic. Type does not stretch while the clock runs: widths are fixed per stage. The bar steps once per second. The last 10 s is a hard cut to one digit per second.

### Recognisable without the logo
A yellow sheet with black words set edge to edge, each line in a different width, and a clock taller than a thumb.

### Risks
- Loud. On Home it must stay the only loud screen; Fuel, Settings and lists are ink with plain type, otherwise it tires.
- Yellow and black can suggest a taxi, a hazard sign or Ladder's accent. The full yellow ground, sentence case and changing widths are the difference. No diagonal stripes, ever.
- Everything big means nothing first. On Home only the title and fact line are FIT; in the player the clock stays the tallest line.
- Skip is 24 px above Pause, closer than in B. A miss upwards skips a round. If it fails in review, move Skip into the header beside Finish.
- Very narrow digits (wdth 62) are tall but less open. If 3 and 8 blur at distance, use wdth 75: 204 px type, 143 px digits.
- The file is 659 KB. Subset to Latin later if app size matters.

---

## For whoever runs the jury
- Render the same fixtures for all three: Home training day, rest day, fight week; player work, rest (Pro), last 10 s, paused. Same size, neutral file names.
- Add a greyscale copy and one shrunk to 25% (roughly the view from 2 m): the phase and the time must still be readable.
- Clock digit height at 390 wide, 3-minute round: A 116, B 128, C 166 px. Today: 53. The 2 m rule of thumb asks for 63.
