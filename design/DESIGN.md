# FighterEdge design system: Fight poster

The law for every screen. Names and values are those in `fighter_edge/lib/theme/` and `lib/widgets/`. Where a screen does not follow it yet, see "Known gaps" at the end. **[J1]-[J9]** mark the nine points the jury asked for (JURY.md). See every part in every state in `lib/debug/component_gallery_screen.dart`.

## 1. Idea
A cheap fight-card poster in a gym window: bright stock, black ink, heavy words, thick rules. **When there is something to do now, the poster is up (yellow). Otherwise the wall is bare (ink).** The type is the picture. No cards, shadows, gloss or decoration. One family, one accent, one shape: the square.

## 2. Colour
Widgets read `PosterInk.of(context)` (ground, text, display, soft, outline, action, onAction, actionPressed, ok, alert, and the derived track, pressed, focus). Ink-only code may use `AppColors`. `PosterColors` is raw: only the theme touches it.

| PosterColors | Hex | Contrast (measured) | Allowed for |
|---|---|---|---|
| `poster` | #F7C325 | 11.4 with ink, 10.2 on raised, 7.7 on paused | ground of act-now screens; fill of the one main action on ink; big type in a live rest; focus ring on ink |
| `posterPressed` | #DDAA12 | ink on it 8.8 | the yellow button while pressed |
| `ink` | #131210 | - | ground of everything else; text and rules on yellow |
| `bar` | #191815 | 1.05 to ink | pinned header or dock |
| `raised` | #1F1D1A | white on it 15.1 | sheet, dialog, field, one separate object |
| `block` | #292723 | white 13.4 | block on raised, placeholder |
| `paused` | #35332E | white 11.4 | ground while paused, snackbar, ink button while pressed |
| `hairline` | #4A4740 | 2.0 on ink | lines between rows, empty part of a ring. Never a control's edge |
| `outline` | #837E72 | 4.6 on ink, 3.1 on paused | edge of an unselected control |
| `white` | #F5F3EC | 16.9 on ink | text, selection, progress, charts |
| `paper` | #C6C1B3 | 10.4 on ink | second chart tone, "Pro" mark |
| `softOnInk` / `softOnPoster` | #B5B0A2 / #4A3C08 | 8.6 on ink / 6.6 on yellow | secondary text |
| `mutedOnInk` | #A09B8E | 6.8 on ink, 4.6 on paused | hints, metadata. Ink only |
| `okOnInk` / `okOnPoster` | #7BC98F / #1C4A28 | 9.4 / 6.2 | done, safe. Always with a word |
| `alertOnInk` / `alertOnPoster` | #FF7A66 / #8E1212 | 7.3 / 5.7 | warning and error. Always icon + words |

- White on yellow is 1.5:1 and is never used, not even for an icon.
- Yellow is never a warning, a selection, a chart, a link, a badge or decoration. On an ink screen at most one thing is yellow: the main action (and the focus ring). The live rest is the one exception.
- `PosterInk.track` (display at 24%) is the empty part of a bar, `pressed` (text at 14%) is the wash under a finger. No other transparency, except `AppColors.scrim` behind a sheet or dialog.
- `test/unit/color_contrast_test.dart` holds all pairs to 4.5:1 (edges and focus 3:1). A new colour needs a row there and here.

## 3. Which ground [J8]
| Ground | `PosterInk` | Screens |
|---|---|---|
| Yellow | `up` | Home on a training day not done yet, and Home in fight week. Not when read-only |
| Yellow | `work` | Live work: session player, round timer, reaction drill, while the clock runs |
| Ink, yellow type | `rest` | The live rest between rounds |
| Grey | `paused` | Any live screen while paused |
| Ink | `wall` (the theme default) | **Everything else**: Home on days off, done or without a plan, Train, Fuel, food logging, weight, charts, Profile, settings, sign-in, setup, paywall, summaries |

- Sheets, dialogs, forms, charts and photos are always ink, also when opened from a yellow screen. This works by itself: a route does not inherit `PosterSheet`.
- The tab bar is always ink. Setting up a timer is ink; only the running timer is yellow.
- Change ground with `PosterWipe(ink:)`, set a fixed one with `PosterSheet(ink:)`. Never paint a yellow box on an ink screen, except the main button. Set the status bar with `ink.overlay`.

## 4. Type
Archivo (OFL, bundled), sentence case, tracking 0. **Two fixed widths: `PosterType.condensed` (75) for titles, figures and buttons, `PosterType.normal` (100) for everything that is read.** Compact = `PosterMetrics.of(context).compact` (screen height under 700).

| Style | Size/line, weight, width | Use |
|---|---|---|
| `PosterType.title` | 52/52 (compact 44/44) 900 cond | Home title, live drill title. Max 2 lines [J3] |
| `PosterType.fact` | 32/36 (26/30) 800 cond | one line: "60 min · 12 rounds", "Drill round 1 of 3" |
| `PosterType.corner` | 31/35 (24/27) 800 cond | the corner's note in a rest |
| `PosterType.next` | 24/28 800 cond | "Next up", next session on a day off [J5, J9] |
| `PosterType.cue` | 22/26 700 cond | the how-to line |
| `AppType.display` | 56/56 900 cond, tabular | a screen's one figure (weight) |
| `AppType.largeTitle` / `title1` / `title2` | 34/36 900, 24/28 800, 20/24 800 cond | screen title, section, small title, on ink |
| `PosterType.count` | 24/30 900 | "1 of 4 done" |
| `PosterType.statement` | 20/27 600 | a sentence that must be read in full (safety) |
| `PosterType.strong` / `body` (`AppType.headline` / `body`) | 17/23 700, 17/23-24 500 | row title, copy |
| `PosterType.rowFigure` | 17/24 700 tabular | minutes, values in a column |
| `PosterType.secondary` (`AppType.callout`) | 16/22 400 (500) | second line |
| `PosterType.dateline` / `link` | 16/22 700, 17/23 700 underlined | date and name, quiet action |
| `AppType.subhead` / `micro`, `PosterType.label` / `nav` | 14/19 500, 13/17 700, 13/16 700 | metadata, short labels. 13 is the floor |
| `PosterType.segment` | 18/22 700 cond | chips, segments |
| `buttonRegular` / `button` / `buttonLarge` / `buttonFoot` | 18/20 800, 20/22 800, 28/32 900, 38/42 (32/36) 900 cond | the four button sizes |

**Fit-to-width is allowed in three places only [J3]:**
1. the live clock: `PosterClock`, digits as wide as the sheet;
2. the phase word: `FitLine`, or `FitTitle(maxHeight: 72)` when the label has two words ("Easy cardio");
3. one hero **word** per screen, without a space, such as "Done": `FitLine`, max `PosterMetrics.title` (76, compact 64). A phrase is never fitted: "Conditioning session" and "Rest day" use `PosterType.title`. Most screens have no hero word.

- `PosterType.title` breaks between words. If one word is wider than the measure (German "Regenerationseinheit"), the whole title takes a smaller **size**, never another width, a hyphen or "...".
- Capitals: only the phase word WORK, and 13 px labels of one or two words ("THIS WEEK", "NEXT SESSION").
- Tabular figures for anything that changes or stands in a column. Clock format m:ss, no leading zero.
- A screen uses at most five styles. One title per screen; the next level is at least 1.3 times smaller.

## 5. Space, shape, icons
- `Insets`: xxs 2, xs 4, sm 8, md 12, lg 16, xl 20, xxl 28, xxxl 40. Nothing between.
- Side margin 16 (`lg`) on every screen; text, rules and buttons share it. Inside one thing 4-8, between things 12-16, between sections 16 + rule + 16, before a new subject 28. Big type is placed by its letters (`LetterBox`), so gaps are measured from the ink.
- `Radii.*` are all 0. Only real circles are round (radio, avatar). `elevation` is 0 everywhere: depth is a rule or one step of surface, never a shadow, blur, glow or gradient.
- Lines: `PosterTokens.ruleHeavy` 4 (around the fact line, top edge of a sheet, selected tab), `outline` 3 (buttons, bars, dialogs), `rule` 2 (sections, chips, fields), `Insets.hairline` 1 (between rows). No other widths.
- Icons: Phosphor through `AppIcons` (regular) and `AppIconsFill` (selected tab only). 20 in a row, 24 in the tab bar, 28 in the player header. An icon alone needs a label. No emoji, no icon in a tinted circle.
- Separate things with a rule first, space second, a box last. One box per screen at most, never a box in a box, never a row of equal tiles.

## 6. Components
All have the same pressed feedback (section 8) and a target of at least 48x48 (`AppAccessibility.minTouchTarget`). "Any" = may stand on yellow; "ink" = never put it on yellow.

| Component | Default | Pressed | Focused (keyboard) | Disabled | Loading | Selected / error |
|---|---|---|---|---|---|---|
| Primary button, `PrimaryButton` (any) | block in `action`, label `onAction` | fill `actionPressed` | 3 px ring | fill `track`, label `soft` | `busy: true`: same words, rule growing along the foot, no taps | error: a `PosterNotice` above it, never a red button |
| Outlined, `GhostButton` (any) | 3 px `display`, no fill | fill `track` | 3 px ring | edge and label `soft` | put the wait on the primary | - |
| Text action, `PosterLink` (any), `TextButton` (ink: dialogs) | underlined 17/700 | wash | 3 px ring | `TextButton` muted; a link that cannot act is not shown | - | - |
| Live control, `PrimaryButton(scale: foot)` (any) | full width, 94 high (72), runs behind the home indicator | `actionPressed` | ring | never: Pause always works | never | the word and the ground change (Pause / Resume) |
| Skip, `GhostButton(scale: large)` (any) | 112x72, see 7.2 | `track` | ring | not shown when done | never | - |
| Icon button, `HeaderIcon` (ink), `IconButton` in `ink.text` (any) | 48x48, no box | wash | 3 px ring | muted | - | selected: the filled icon plus a word |
| Chips, `FilterChips` (any) | 2 px `outline`, `text` | wash | ring | leave the option out | - | solid `text`, label `ground` |
| Segments, `SegmentedTabs` (any) | one 2 px strip | wash | ring | as chips | - | as chips |
| Switch, `PosterSwitch` (any), `Switch` (ink) | empty track, `text` thumb left | wash | the theme's | grey | - | on: solid track, `ground` thumb right |
| List row, `PosterRow` in `PosterSection` (any), `GroupedRow` in `GroupedList` (ink) | title 17/700, second line `soft`, caret only if it leads somewhere | wash | ring | second line says why | `Skeleton` row | selected: solid row. Error: alert icon + words |
| Minutes table, `MinutesTable` (any) | see below | not tappable | - | - | skeleton | - |
| Week blocks, `WeekBlocks` (any) | 30x40, 3 px, 6 apart | its section is the button | - | - | - | done = solid. More than 4: narrower, same total width |
| Progress, `PosterBar` (any), `.thin` | outlined, filled with `display`; 24 (16), thin 10 | - | - | - | unknown length: `Skeleton`, no spinner | full = done, plus a word |
| Text field, `AppTextField` (ink) | `raised`, 2 px `borderStrong`, label inside, floats up | - | 3 px white edge | hairline edge | keep the text, wait on the button | 2 px (3 focused) coral edge **and** words under it |
| Sheet, `showGlassSheet` (always ink) | `raised`, square, 4 px white top rule, scrim | - | - | - | skeleton inside | one at a time, never a sheet on a sheet |
| Dialog, `AlertDialog` (theme) | `raised`, 3 px white outline | - | - | - | - | only to confirm a loss or explain one thing |
| Snackbar, `SnackBar` (theme) | `paused`, 16/22, one action | - | - | - | - | only for what is done and can be undone. Never the only place an error is shown |
| Banner, `PosterNotice` (any) | 2 px outline, icon, sentence, one link | link washes | ring | action hidden | "Retrying" in place of the link | `alert: true`: alert edge and icon |
| Tab bar, `AppBottomNav` | ink, `soft` icon and 13/500 label | wash | ring | - | - | filled icon, white 13/700 label, 4 px rule above. **Never yellow** |
| Empty, `EmptyState` (ink) | icon, title, one sentence, one outlined button with the next step | | | | | left-aligned. On Home use a title and text instead |
| Loading, `Skeleton` + `SkeletonBox` (ink) | blocks shaped like the content | | | | pulses .45-1; still with reduced motion | after a wait the page must not jump |
| Error, part of a screen: `PosterNotice(alert: true)`; whole screen: `EmptyState` | what failed, what is safe, `Retry` | | | | | never a code or "Something went wrong" alone |

**Button sizes** (`ButtonScale`): `regular` 48 beside other controls; `medium` 56 outlined across the screen; `large` 72 (compact 64, outlined stays 72) the screen's one action; `foot` the live control. One `PrimaryButton` per screen. Its label is verb + object ("Start session"), no icon. If nothing needs doing, the action is outlined.

**Minutes table [J6].** One row per block of the session. The name says what the block is ("Conditioning, 12 rounds", 17/700), the drills stand under it ("Sprawls, Bag burst, Shadow burst", 16 soft). The minutes stand right-aligned in one column, and **every number carries its unit: "36 min"**. Hairlines between rows. The rows add up to the session's minutes. At 140% text the minutes go under the name.

**Old parts, not for new work:** `AppCard`, `GlassCard`, `StatCard`, `ProgressRing`, `PremiumReveal`, `FadeThrough`. They are square and flat now so old screens hold together. Remove them when a screen is rebuilt.

## 7. Layout
### 7.1 Every screen
- One column, one main action, everything left-aligned. Order: what it is, what to do, details.
- The main action is pinned at the bottom (16 margin, above the tab bar) when the content can scroll. A 2 px rule appears above it while there is more below.
- Sizes to check: 360x640, 390x844, 430x932, with text at 100, 130 and 200%, in English and German. Extra width goes to margins of text, never to a second column.
- **360x640:** compact sizes come from `PosterMetrics.of`. Space gives way first, then the biggest type, never words or targets.
- **200% text:** everything under 40 px follows the setting fully. From 40 px up, and for the live round line, use `AppAccessibility.heroNumeralScaler` (max 125%) or `PosterClock`/`FitLine`, which are bound to the width. From 140% (`AppAccessibility.isLargeText`) rows, buttons and tables stack. Never "...", never a fixed height around text, never a sideways scroll except `FilterChips`.
- **German** is about 30% longer: design with "Überspringen", "Training starten", "Als Nächstes: Technikrunde 2 von 3 · Closed Guard: Break Posture". Buttons keep one line and shrink; titles take two lines, then a smaller size.

### 7.2 Live player and round timer
From top to bottom, in **work, rest, paused and the last ten seconds alike**, so nothing jumps:
1. Header 48: X left, Finish right. Then the 6 px session strip.
2. **Phase row [J2]:** phase word left, **Skip at the right, in the same place in every state**. 112 wide (`skipWidth`; compact 96, `skipWidthCompact`), max 144 (`skipMaxWidth`), 72 high, never under 96x64 (`skipHeight`). 16 between the two; the word is fitted to the width left of Skip. At least 14 between Skip and Finish.
3. Round line, `PosterType.fact`: "Drill round 1 of 3". One line; if too wide it takes a smaller size.
4. Clock: the digits take the width, at most 25% of the usable height (`clockShare`), 20% in a rest (`restClockShare`; compact 112 px, `restClockCompact`).
5. Time bar, 24 (compact 16).
6. Work and paused: drill title (`PosterType.title`), then the how-to line (`PosterType.cue`). Rest: "Your corner", the note, the recovery line. Only this part scrolls; key points, call switch and "Coming up" are below the fold.
7. In a rest: **"Next up" [J5]**, full width, `PosterType.next`, fixed directly above the foot, two lines if needed. From 140% text it is the first thing after the note in the scrolling part.
8. **Foot: Pause or Resume alone**, the whole width, running behind the home indicator. Nothing tappable within 48 px above it, except the drill title.

**The how-to line always shows [J4].** When height is short, give way in this order: clock digits down to 96 (`clockFloor`); drill title to 44; then the how-to line's later lines scroll. Its first line is visible in every state at 100 and 130%, and two lines at 200%.

**Last ten seconds [J1]** (work rounds only, seconds under 10): phase, Skip, round, bar and drill stay where they are. The clock becomes one digit, `PosterType.digit`, height 36% of the usable height (`lastDigitShare`): 275 px at 390x844, 23% less than the jury saw. If a two-line drill title needs the room, the digit gives way, but it is never smaller than the clock it replaces. The bar shows these ten seconds.

**Done:** "Done" as hero word, time trained, rounds done, one Finish at the foot. No Skip, no 0:00.
Work and rest must differ in ground, word and layout, so they work without colour vision. Digits are never under 63 px. The screen stays awake while the clock runs.

### 7.3 Home
1. Date left, name right. Then account notices, only if there are any.
2. Title, `PosterType.title`, fixed width: about 30% smaller than the jury saw [J3]. Heavy rule, fact line (`PosterType.fact`), heavy rule.
3. `MinutesTable`. Then this week, fuel, fight, trial, each a `PosterSection`.
4. **Pinned bar [J7]:** `Start session` alone in a `large` button, `Log session` as a `PosterLink` under it. **From 130% text (`PosterTokens.pinnedLinkMaxScale`) only the button stays pinned; `Log session` becomes the last line under the minutes table and scrolls.** The bar never takes more than a quarter of the screen.
- **Day off [J9]:** title "Rest day". Then a small label `NEXT SESSION` (`PosterType.label`, soft) with the day and title under it (`PosterType.next`). No heavy rules around it, no minutes table: that is how today's work looks. The action is outlined.
- Fight week: the safety sentence is complete, in `PosterType.statement`, directly under the title. Never cut, folded or fitted.

## 8. Motion and haptics
Like a sheet being swapped: it cuts, it does not float. Take durations from `PosterMetrics.of(context)`: with reduced motion they are zero.

| What may move | Duration, curve |
|---|---|
| Colour under a finger (`press`) | 60 ms |
| A choice, bar or number reaching its new value (`step`, `MotionTokens.fast`) | 160 ms, `MotionTokens.emphasized` (0.2, 0.8, 0.2, 1) |
| A new ground (`PosterWipe`, `cut`) | 180 ms, linear, from the bottom up |
| A new screen on Android (iOS keeps its own) | 180 ms, `emphasized`, same cut |
| Waiting: skeleton pulse, busy rule | 1100 ms, repeats |

- Nothing scales, bounces, overshoots, floats in, staggers or parallaxes. No confetti. Tabs swap with no animation. The clock and time bar step once a second; digits never roll or stretch.
- Reduced motion: every change is instant, the skeleton stands still, no information is lost.
- **One event, one haptic** (`AppHaptics`). The component already fires it: do not add another in `onPressed`.

| Haptic | When | Fired by |
|---|---|---|
| `selection` | tab, chip, segment, stepper, switch | the component |
| `tap` | open a row, a link, an outlined button | `PressScale`, `GhostButton` |
| `commit` | start, save, pause, resume; the bell at every change of stage | `PrimaryButton`, player, timer |
| `success` | session finished, session saved, plan ready | the screen, once |
| `warning` | refused, or about to delete | the screen |

In live work the bell also has sound or voice if switched on. The user's timer haptics setting is respected.

## 9. Words
- Plain and short, like a good corner: what to do, then why. "Turn the lead fist over at the end so the knuckles land flat."
- Say each fact once per screen. If a word can go without losing information, it goes.
- Every number has its unit or noun: "36 min", "880 kcal left today", "1 of 4 done".
- Buttons say what happens ("Start session"), not "Continue" or "OK". The same action has the same words everywhere.
- Errors: what failed, what is safe, what to do. No blame, no code.
- No slogans, hype, exclamation marks, emoji, invented numbers or praise that was not earned. Safety sentences are never shortened.
- All text comes from both `.arb` files. German: "Pause" is the rest, so the pause button is "Anhalten".

## 10. Accessibility
- Text 4.5:1, control edges and focus 3:1, in normal and high contrast. `PosterInk.of` and the `AppAccessibility` colour helpers do the switch.
- Bold text works because weight goes through `FontWeight`. Do not set `fontVariations` yourself. `AppType` text on ink goes through `AppAccessibility.adjustStyle`.
- Targets 48x48 at least, 72 high in live work. Focus is always visible, 3:1 against what is behind the ring: on a filled block that means the label's colour.
- Colour never carries meaning alone: done = solid + word, alert = icon + words, work and rest = word + layout.
- One heading per screen part. A row, a table line or a figure with its unit is read as one. Bars and blocks are silent when words beside them say the same.
- The clock is not read every second: its label is the time left. Stage changes are announced. In the last ten seconds the label still says phase, round, drill and time.

## 11. Do and don't
| Do | Don't |
|---|---|
| One yellow thing on an ink screen | Yellow links, badges, tabs, icons or warnings |
| Fixed-width titles, one clear biggest thing | Stretch every line to the edge |
| Rules and space | Cards, tiles, boxes in boxes, pills |
| Solid block = selected or done | Tints, ticks and glows for the same thing |
| Minutes in one column with "min" | Bare numbers, numbers inside sentences |
| Pause alone at the foot, Skip at the top | Two controls a glove can hit together |
| Ink for reading, typing, charts and photos | A yellow form, sheet, chart or settings page |
| A photo square, on ink, with words beside it | Text on a photo, dark gradients, stock pictures |
| Real data or an honest empty state | Sample numbers, fake progress |
| Tokens from `lib/theme/` | `Color(0x`, `Colors.`, `TextStyle(`, `fontSize:` in a screen |

Never: diagonal hazard stripes, aged paper, splatter, stars, "VS". And the 10 bans at the end of SLOP.md. One exception to ban 1: the faded edge of `FilterChips`, which shows there is more.

Charts: ink ground, `AppColors.chartSeries` (white, paper, muted), at most three series, each named beside its line. Values at `ChartTokens.line` 3, guides 1.5 dashed. The conclusion stands above the chart in words.

## 12. What the rubric means here
| Line | A 3 or 4 means |
|---|---|
| Hierarchy | At arm's length: Home says what to train and where to start; the player says phase and time. One biggest thing |
| Typography | Two widths, five styles at most, fit only in the three places, no orphan word, no wrong size on a small phone |
| Spacing and alignment | One left edge for type, rules and buttons; steps from `Insets`; figures line up on the right |
| Colour discipline | The ground says act now or not; one yellow thing on ink; no colour without a reason |
| Consistency | Only components from section 6, in their states; nothing hand-made |
| Identity | Logo hidden: yellow sheet, black heavy words, thick rules, square blocks. On ink screens: rules, condensed titles, solid selection |
| Usability mid-workout | At 2 m: phase, time and drill readable. With gloves: Pause without looking, Skip never by mistake |
| States and edge cases | Normal, empty, loading, error, read-only, long German, 200%, 360x640 all designed, none improvised |
| Motion and feedback | Cut, step or press only; one haptic per event; whole with reduced motion |
| Copy | Specific, units everywhere, each fact once, no hype |

## Known gaps between this document and the code
New tokens, added for this document and **not used by any screen yet**: `PosterType.fact`, `PosterType.next`, `PosterTokens.skipWidthCompact`, `skipMaxWidth`, `skipHeight`, `clockFloor`, `lastDigitShare`, `pinnedLinkMaxScale`. The player's vertical budget was calculated, not rendered: check it on 360x640 first.

**Session player**
1. Skip is above Pause, not in the phase row. The last ten seconds show only the digit and the bar.
2. Round line and drill title are fitted (`PosterTokens.round`, `drill`). "Next up" is 17 px beside Skip. The clock does not give way to the how-to line.
3. Pause buzzes twice: `PrimaryButton` fires `commit`, `_togglePause` adds `selection`. Starting from Home does too (button, then `initState`), and so does Skip (button, then the stage change).

**Home**
4. The title uses `FitTitle` and the facts `FitLine`. The private `_Bill` lists drills instead of the block name; use `MinutesTable`.
5. `Log session` stays pinned at every text size. A day off shows the next session as a fact line between heavy rules, without a label.

**Components**
6. The focus ring has the colour of the block it is drawn on: invisible on `PrimaryButton` (all grounds but rest, weak there) and on selected chips and segments on yellow, weak (1.5:1) on selected ones on ink. Fix in `PressScale`, for example with a ring colour parameter.
7. No shared widget sets `PosterType.title` with the German step-down in size. Build it once, for Home and the player.
8. Equal-width `FilterChips` cut a long label with "...". Tab labels sit in a fixed 16 px box and do not grow with the text size.
9. `PosterNotice` hides nothing while busy: the caller changes the word. `PosterLink` has no disabled look.

**Other screens**
10. The round timer and the reaction drill are ink in every state; the timer still shows a `ProgressRing`.
11. Old parts (section 6) are still used in more than 20 files. `MotionTokens.reveal` (380 ms) is still used by counts, the timer and the reaction drill. `verify_email_screen` still has a spinner.
12. No longer needed once no screen uses them (the owner decides on removing files): `PosterTokens.round`, `roundCompact`, `drill`, `drillCompact`, `fact`, `factFloor`; `glass_policy.dart` and its setting, which change nothing you can see.
