# Reference screens

20 real App Store screens from 13 apps, collected 24 December 2026. Images live in `design/references/` (gitignored, on disk only); originals in `references/raw/`. Study the principles. Never copy a screen, illustration, photo or layout.

## How the numbers were made

- Sizes are estimates in logical px, scaled so every screen is 390 wide. Type size is derived from cap height, so allow about +/-2 px (+/-4 px for the largest numbers).
- "Accent" is the share of strongly coloured pixels in the crop, measured by script. Photos and artwork count too, and this is noted where it distorts the figure. Pale tints and thin lines are undercounted.
- Contrast, motion, haptics, scrolling and tap accuracy cannot be judged from store images. NOT TESTED.
- Store images are chosen by marketing teams with ideal data. They show no empty, error or long-text states.

**Retouching, stated openly.** Phone frame, headline, status bar and home indicator are cropped away. Where the phone's rounded corner still cut into a crop, those few edge pixels were filled with the neighbouring background. No UI content was drawn, moved or changed.

## Table

"Ratio" is height / width. Blind = usable as a blind-test image.

| File (.png) | App | Screen type | Comparable to in FighterEdge | Ratio | Crop | Blind |
|---|---|---|---|---|---|---|
| fightcamp_active_workout | FightCamp | Active workout, live | Round Timer, Session Player | 1.98 | good | yes |
| fightcamp_program_detail | FightCamp | Program detail | Training Camp, Fight Path | 2.04 | good | yes |
| fightcamp_session_stats | FightCamp | Post-session stats | Session summary, Weekly Review | 2.02 | good | yes |
| ladder_home | Ladder | Home / today | Dashboard | 1.99 | good | yes |
| ladder_workout_detail | Ladder | Workout detail | Session detail, Training Camp | 2.02 | good | yes |
| ladder_active_timer | Ladder | Active timer over video | Round Timer, Session Player | 2.00 | good | yes |
| strava_progress | Strava | Progress chart | Weight Tracker, Weekly Review | 2.01 | good | yes |
| whoop_recovery | WHOOP | Daily score detail | Dashboard readiness, Weekly Review | 2.05 | good | yes (wordmark visible) |
| gentler_steps | Gentler Streak (Apple Design Award winner 2024) | Single-metric detail | Weight Tracker, stats detail | 2.00 | good | yes |
| outsiders_progress | The Outsiders (Apple Design Award finalist 2026) | Training progress | Weekly Review, Fight Path | 1.80 | good, page continues below | yes |
| motra_exercise_detail | Motra, formerly Train Fitness (finalist 2025) | Exercise detail | Drill detail | 1.99 | good | yes |
| tideguide_charts | Tide Guide (winner 2026) | Data dashboard | Weight Tracker, Weekly Review | 2.00 | good | yes, but another subject |
| harvee_today | Harvee (finalist 2026) | Home / today | Dashboard | 2.00 | good | yes |
| foodnoms_goals_settings | Foodnoms | Settings list | Settings, Edge Fuel setup | 1.80 | good | yes |
| foodnoms_food_log | Foodnoms | Nutrition log | Nutrition | 1.54 | ok, short | yes, if all are cut to 1.54 |
| fitbod_onboarding_question | Fitbod | Onboarding question | Onboarding, Fight Setup | 1.67 | ok, short | yes, if all are cut to 1.67 |
| fitbod_log_set | Fitbod | Set logging | Session Player | 1.71 | ok, short | yes, if all are cut to 1.71 |
| ntc_schedule | Nike Training Club | Schedule picker | Camp calendar, reminders | 1.73 | ok, short | yes, if all are cut to 1.73 |
| runna_achievement | Runna | Personal record | Session complete | 1.50 | ok, short, logo in badge | no |
| hevy_exercise_library | Hevy | Exercise library | Drill Library | 1.64 | poor: a marketing pop-out row covers the list | no |

**Blind-test count: 14 near-full-height images, plus 4 short ones. The target of 8 is met.**

### Notes for whoever runs the blind test

- Cut our 390x844 render the same way: remove the 47 px status bar and 34 px home indicator. That leaves a ratio of 1.96, close to the references at about 2.0. Then scale everything to the same width and cut to the shortest image in the set.
- Our crop must also show real-looking test content. References are shown with ideal data, so an empty state of ours is not a fair comparison.
- Suggested sets:
  - Dashboard: ladder_home, harvee_today, whoop_recovery
  - Round Timer / Session Player: fightcamp_active_workout, ladder_active_timer, fitbod_log_set
  - Workout, camp or drill detail: ladder_workout_detail, fightcamp_program_detail, motra_exercise_detail
  - Stats, weight, weekly review: strava_progress, outsiders_progress, fightcamp_session_stats, gentler_steps
  - Nutrition: only foodnoms_food_log matches directly. Pad with harvee_today and strava_progress and note the weaker match.
  - Onboarding: only fitbod_onboarding_question matches directly. Pad with ntc_schedule.
  - Settings: only foodnoms_goals_settings matches directly.
- Brand marks are visible in WHOOP, Ladder (gym kit) and FightCamp (bag). Judges may recognise them. Ask them to say so.
- **Gaps:** no clean paywall, no clean exercise library, no login screen, no empty state.
- NTC and Hevy use older phone frames and their interface may have changed since.

## Findings per image

**fightcamp_active_workout** - Punch count about 58 bold mint, secondary counts 38 regular grey, round and time 27, labels 14-16. Ratio 3.6:1. Margin 14-16, gaps 12-14, cards with 1 px outline. 88% near-black, mint 7%, red under 1% (active tab and stop only). First: the mint 454, by size plus being the only colour in the top half. Weakness: "Time left 0:12" is smaller than the punch count and reads poorly from 2 m. Controls are 44 px circles, small for gloves, and float over the list.

**fightcamp_program_detail** - Condensed caps title about 37, body 15-16 at 22 line height, ratio 2.4:1. Photo takes the top 37%. Accent 4.5% red: mostly one full-width button, about 42 high, fixed at the bottom. Subject of the photo explains the program before any text. Weakness: title line spacing is loose, and the button covers content.

**fightcamp_session_stats** - Condensed numerals about 39 in tiles, 26 in the three-up row, labels 14-16. Rows 43 high. Accent only 2%, but red, mint and blue each belong to one metric in both the list and its tile. Three layouts stacked (list, three-up, two-up) keep it from being one repeated card. Weakness: 1882 and 684 appear twice, and no single result leads.

**ladder_home** - Wide heavy caps title about 34 on the photo, greeting 24, meta 14-15. Margin 18. One card about 355x473, 60% of the screen: today's workout. Accent is 1.2% yellow, used on done days, today's ring and one text link. First: the card, through area. Week strip shows progress in one 30 px row. Weakness: no visible Start button on the card.

**ladder_workout_detail** - Row title 16 semibold, meta 15 grey, table numbers 16-20, header 17 wide caps. Rows about 72 with 72 px thumbnails. No cards: hairlines and space group the list. Accent 6%: the 54 px Start button plus small counts and durations. First: Start button. Weakness: emoji in titles, secondary buttons clipped under Start.

**ladder_active_timer** - Condensed countdown about 36, reps and weight about 24, total time 17. Tick arc about 185 wide gives the remaining time as a shape. Video fills the screen. Bottom strip holds only exercise name and "Set 1 of 3". Accent about 1.2% yellow (the rest of the measured colour is the photo). Strong for following a movement; the 36 px time is too small for 2 m.

**strava_progress** - Totals 24 semibold, title 17, body 15, captions 13. Ratio 1.6:1, low, because the chart is the hero at about 210 high. Margin 24. Accent 1-2% orange, with teal only for the comparison period. Filter chips 33 high, outlined; selected changes colour, not fill. Every total states its period. Weakness: chips are below a 44-48 px target.

**whoop_recovery** - Score about 66 bold, percent sign about half that size, row values 20-22, labels 12-13 bold caps with wide tracking. Ratio about 4.5:1 to body. Ring 259 wide, 15 thick. Rows 53. Accent 3.2%, nearly all in the ring; the rest is grey. Then a plain sentence explains the score and links onward. Order: number, evidence, meaning, action. Weakness: green, orange and grey triangles need the legend.

**gentler_steps** - Number about 66 rounded bold, four stats 27 with units about 14, labels 13. Coloured field is 31% of the screen, so colour itself is the hero and the rest is black on white. The number sits in a verdict: "Above Typical Sunday". Stats sit on the page with no cards. Margin 16. Weakness: orange text on orange has low contrast; fades would fail in bright gyms.

**outsiders_progress** - Title 34 bold, section 21, monospaced numerals 17, labels 14-15. Six weeks of seven days in about 250 px, dot size meaning load. Accent 4.6% cyan, violet only for the fitness metric. Columns align because digits are equal width. Pills 41 high. Best example of high density that stays calm: one mark, one colour, one variable.

**motra_exercise_detail** - Title 26, section 20, body 16, tabs 14. Media 360x258. Nearly no accent (rounds to 0% saturated); black button 55 high does the work. Order: name, see it, do it. Weakness: generic look, nothing says which app it is.

**tideguide_charts** - Values 25, labels 12-13 caps, times 11-12. Three equal cards, radius about 24, 1 px edge. Whole screen is one blue family, with yellow for temperature and one red dot for "now". Past is dimmed, future is bright. Weakness: equal cards mean no clear first, small labels.

**harvee_today** - Status word 26 bold, body 15 at 19 line height, card values 18-20. Character image in the top 30%. Accent about 1%. A word ("Normal") comes before any number, then one sentence, then a scale, then details. Three tabs only. Weakness: floating tab bar over blurred content is hard to read.

**foodnoms_food_log** - Title 24, section 20, food 16, amount 14, macros 13-14. Week strip with today as the only filled shape. Goals say "42 under", the useful difference, not intake alone. Meal rows about 88 with name, amount, macros in a fixed order. Four macro colours always paired with a letter or label. Accent 2%.

**foodnoms_goals_settings** - Rows 52, text 16, values grey on the right, radius about 20. Groups separated by 18-20 px gaps. The current value is visible without opening the row. One orange text action. Accent under 1%.

**fitbod_onboarding_question** - Question about 33 bold italic, options 17, group labels 17 grey. Ratio 1.9:1. Rows 64 full width, whole row highlights when selected plus a checkbox, so the state is not colour alone. One question per screen. Almost no accent (back arrow only). Weakness: no visible progress or Continue in this crop.

**fitbod_log_set** - Exercise 26 bold italic, values 22, labels 13. Fields 148x47. Current set has a white outline, later sets are dimmed, so "where am I" needs no text. Values are pre-filled. Accent under 1%, on Add Set. Not readable from 2 m; it assumes phone in hand.

**ntc_schedule** - Title 25, body 17, day cells 68x68. Selected day is solid black: strongest contrast on the page, no brand colour. Photo in the top 23% keeps context. Text says what happens next: "We'll send reminders before your workout".

**runna_achievement** - Badge 180 wide, time 33, name 26, date 14. Centred, which fits because there is one object. Accent 2% blue. The badge carries identity through shape.

**hevy_exercise_library** - Rows about 86, thumbnail 64, name 17, muscle 16 grey. Search, two filters, then results. One blue for selected and actions. Every row repeats the same two facts, so scanning is quick.

## Findings in total

| Topic | What the set shows |
|---|---|
| Largest type | 24-34 on lists, home and detail; 58-66 when a single number is the point |
| Body and labels | Body 15-17. Labels 12-14. Below 12 only on chart axes |
| Largest : body | About 1.6-2.4 on lists and detail, 3.6-4.5 on score and live screens |
| Weights | Two or three per screen. Units and labels step down in size or colour, not only weight |
| Typeface | A distinct face (condensed, wide, italic) for titles or numerals, plain sans for the rest |
| Side margin | 14-18, with Strava at 24 |
| Gaps | 8-14 inside a group, 24-40 between groups |
| Rows and buttons | Rows 43-88. Main buttons 42-55 |
| Accent area | Usually 1-7%. Gentler Streak is the deliberate exception at 31% |
| Number of accents | One for action or selection. More only when each colour belongs to one metric |
| Background | 12 of 20 are near-black, 7 light, 1 mid-blue. Dark ones use small steps of grey or 1 px lines rather than shadows |
| Hierarchy | First item wins by size or area, then by being the only colour. Rarely by a box |
| Navigation | 3-5 labelled tabs on main screens; none during a workout |
| Imagery | Real people doing the exact movement, large or as consistent thumbnails. Otherwise data is the image |

### In-workout screens at a distance

- Only three references show a workout in progress, and none is truly built for 2 m. **This is an opening for FighterEdge.**
- The live time is about 27 (FightCamp) and 36 (Ladder). As a rule of thumb, text needs a height of about 1/200 of the viewing distance to read easily: 10 mm at 2 m. On a phone at roughly 160 logical px per inch that is a digit about 63 px tall, so a type size near 88 or more. This is a calculation, not a test on a real phone.
- What does work: one dominant value, a shape showing time left (bar or arc), tab bar removed, round position always visible, current item bright and the rest dimmed.
- What does not: 44 px controls with gloves, and controls placed over scrolling content.

## 15 principles we can apply

1. **One hero per screen.** Decide the one thing, then give it clearly more size or area than anything else.
2. **Two type modes.** About 2:1 largest to body for lists and detail; 4:1 or more for live and score screens.
3. **The clock wins mid-round.** Round time should be the largest object by far, about 88 px or bigger, with fixed-width digits so it does not jump.
4. **Show time as a shape too.** A bar or arc is understood before the digits are read.
5. **Remove the app during work.** No tab bar and no secondary stats; keep phase, time, round and the next instruction.
6. **Glove-sized controls.** Use far more than 44 px for pause, and keep it in a fixed area where nothing scrolls. Keep stop apart from pause.
7. **Keep accent near 1-7%.** Spend it on the main action and the current state. If everything is coloured, nothing is.
8. **A second colour needs a job.** Tie it to one meaning everywhere (work or rest, one metric) and pair it with a word or shape.
9. **Verdict, evidence, action.** Say what it means in plain words, show the number, then offer the next step.
10. **Always give numbers context.** Name the period and compare with a target or previous period. Prefer "42 under" to a bare total.
11. **Group with space and lines first.** Use a card only when something is a separate object. Avoid stacks of identical cards.
12. **Bright now, dim later.** Current set, day or round has full contrast; finished and future items step back.
13. **Dense is fine when it is regular.** One mark, one colour, aligned digits and a fixed order of facts in each row.
14. **Identity comes from one strong voice.** Use a distinct title or numeral face and one shape from the fight world; keep the rest plain.
15. **Images must teach or orient.** Show the exact technique or leave a designed slot. If there is no real photo, let time, rounds and data be the picture.

## Sources

App Store data from Apple's public iTunes Search and Lookup service, US store. Award status from Apple's [2026 list](https://developer.apple.com/design/awards/), [2025 list](https://developer.apple.com/design/awards/2025/), and the award badges in the apps' own store images. Apple's 2026 page marks winners but does not label finalists, so finalist status for The Outsiders and Harvee was read from their place on that page; The Outsiders also states it in its store image. Gentler Streak's 2024 win comes from a web search summary, and its store image confirms a win without the year. Fitbod and Foodnoms were added to cover onboarding and nutrition.
