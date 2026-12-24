# SLOP audit

Verdict: **generic dark fitness-app template with a red button.** The copy, icons and data are better than the skin.
Cover the logo and Home could be a crypto wallet. The worst offenders are global (theme), so few files fix most of it.

Method: all 15 contact sheets, 12 more full screens, theme and widget code. Numbers come from Pillow on the 171 PNGs, scaled to 390x844.
Paths are under `fighter_edge/lib/`. "px" means logical px.
**Warning about the PNGs:** 86 of 171 are saved with a 256-colour palette. Some hues are wrong (carbs look green in `fuel_plan` and `recipe_detail`; the code uses the same blue everywhere). Re-save the harness output as full RGB before any jury or critic judges colour or banding.

## Measured

| What | Result | Reference range |
|---|---|---|
| Screens with the red/orange glow at the top | 152 of 171 (89%) | 0 |
| Screens with the blue/violet pool at the bottom left | 117 of 171 (68%) | 0 |
| Empty band above the first bright text on tab screens | 103-104 px (12% of height) | status bar + about 16 |
| Saturated red area, median | 3.6% (max 7.6%) | 1-7%: fine. The problem is the tinted haze, not the button |
| Tinted dark haze (not neutral), Home training day | 36% of the screen (max 43%) | about 0 |
| Digit height, session player and round timer | 53 and 54 px | about 63 px or more for 2 m |
| Off switch: thumb against track | 1.05:1 | 3:1 |
| Card fill against background | 1.08:1, so every card needs an outline | a visible step, or no card |
| `AppCard(` in code / theme radii | 57 uses / 6 values: 8, 10, 12, 24, 24, pill | 2-3 values |
| Different "selected" styles | 5 | 1 |
| Different progress colours | 5 (red-orange ramp, lilac, red, amber, green) | 1 plus rest |

## Ranked findings

### A. Global, fix first

1. **Blue/violet and orange glow blobs behind everything.** `home_*`, `setup_*`, `paywall`, `round_timer_*`, `drills`: top centre, bottom left, bottom right.
   Why: this is the number 1 AI-app tell. It says nothing, muddies the black and leaves a purple strip under the player's button bar (`session_player_*`, bottom 30 px).
   Fix: delete all four gradients and paint one flat ground. If texture is wanted, use one real material (canvas, mat, tape), at rest only, never behind text.
   Code: `widgets/premium_effects.dart` (`_GlowPainter`), `theme/app_colors.dart` (`glowTop`, `glowEmber`, `glowLow`, `glowViolet`).
2. **Glass hero card.** `home_training_day` y 256-518 on the sheet; also `train_week`, `weekly_review` recommendation, `paywall_active`.
   Why: white corner sheen + light rim + maroon gradient + orange floor glow. That is four effects to say "today". Red tint also reads as an error.
   Fix: no card. Put today's session on the ground as the page itself, separated by space and one hard line. Remove `GlassCard`, `heroEmber`, `heroCool`, `heroGold`.
   Code: `screens/home/today_hero.dart:165`, `screens/training_camp_screen.dart:177`, `features/weekly_review/presentation/weekly_review_screen.dart:351`, `screens/paywall_screen.dart:517`, `widgets/glass_surface.dart`.
3. **Everything is the same outlined rounded box.** `settings`, `notifications`, `profile`, `fight_setup`, `train_history`, `weight`, `weekly_review`, `fight_week`: 3-6 boxes each.
   Why: a session, a chart, a setting and a warning all look equal, so nothing leads.
   Fix: lists become full-width rows with 1 px dividers; related numbers sit on the ground; keep a filled block only for one separate object per screen.
   Code: `widgets/stat_card.dart` (`AppCard`), `widgets/grouped_list.dart`.
4. **Five ways to show "selected".** White fill (`round_timer_idle`, `fight_setup`, `recipes`), grey fill (`train_week` tabs), white outline + tick (`setup_1_goal`), red outline (`add_food_portion`), radio (`setup_6_activity`).
   Why: looks assembled from different kits and makes people re-learn each screen.
   Fix: one filled selected state for every chip and segment; radio only for long single-choice lists. Red is never a selection colour.
   Code: `widgets/filter_chips.dart:32`, `widgets/segmented_tabs.dart`, `screens/onboarding/onboarding_widgets.dart` (`ChoiceWrap`), `features/edge_fuel/presentation/widgets/add_food_sheet.dart:1157`.
5. **Red-to-orange gradient on every bar, ring and tab marker.** `home_*` week bar, `fuel_today` ring, `setup_*`, `session_player_*`, nav marker.
   Why: decorative gradient. The colour change looks like meaning (getting hotter) but has none. `reaction_live` then uses lilac for the same job.
   Fix: solid colour. Count sessions as 4 separate marks, not a percentage bar.
   Code: `theme/app_colors.dart` (`progressRamp`); users: `widgets/weekly_target_card.dart:90`, `widgets/bottom_nav.dart:137`, `screens/nutrition_screen.dart:469`, `screens/onboarding/setup_progress.dart:120`, `screens/session_player_screen.dart:696`, `screens/session_finish_sheet.dart:399`.
6. **Red means too many things.** Main button, WORK, tour outline, food-row chevrons, Privacy Policy link, camera icon, text cursor, session icons, 7-day trend line.
   Why: when links and chevrons are red too, the button stops being special, and red loses its use as a warning.
   Fix: red only for the one main action and the live work state. Links are underlined white; chevrons and icons are neutral.
   Code: `add_food_sheet.dart:391, 487, 784, 789, 1253`, `widgets/coach_marks.dart:185-193`, `features/fight_camp/presentation/widgets/weight_path_chart.dart`.
7. **Black + red + condensed caps + "aggressive" logo.** `start`, `login`, all page titles in Oswald.
   Why: the exact MMA reflex the brief bans. Oswald is a default free condensed face and gives no identity by itself.
   Fix: take identity from a real object (round card, tape, corner sheet, bout poster) through layout and numerals. Choose a new title/numeral face with a licence and tabular digits.
   Code: `theme/app_typography.dart` (`_oswald`).

### B. Screens where it hurts most

8. **The live clock is smaller than the noise around it.** `session_player_running`: 64 px type, then a 3-bullet card, a switch card and "Coming up". `round_timer_running`: 64 px type inside a 260 px ring.
   Why: unreadable from 2 m; the ring uses the best space and forces the digits to stay small. It is also the stock timer-app picture.
   Fix: digits as wide as the screen allows (type 120 or more), time left as a full-width bar, current cue as one line. Move the rest behind pause. Code: `screens/session_player_screen.dart:553`, `screens/round_timer_screen.dart:355-375`.
9. **Work, rest and paused look alike in the player.** `session_player_running` vs `_rest` vs `_last10` vs `_paused`: same layout, same white clock, same tiny orange word.
   Why: "In progress" carries no information, and orange is used for both running and paused.
   Fix: change the whole ground or a large block per phase plus one big word: WORK, REST, PAUSED. Delete "In progress". Code: `screens/session_player_screen.dart:565`.
10. **Home's biggest text is a category name.** `home_training_day`: "Conditioning session" at 52 px over two lines. `home_fight_week`: a 6-line safety paragraph at 52 px that pushes everything off screen.
    Why: loud, but says nothing specific. A headline style is being used for body text.
    Fix: lead with a fact (60 min, round count or day of camp), title at 28-32 and max 2 lines. Long advice uses body size. Code: `screens/home/today_hero.dart:180-183`.
11. **"Today" is said two or three times.** `home_*`: TODAY title, date, "Today" tag. `fuel_today`: "Today" in the date bar and again in the tab below it. `train_week`: today's session in the hero and again as the first card in the list.
    Why: typical generated layout, each block labels itself without looking at its neighbours.
    Fix: one date line per screen; rename the Fuel tab to "Summary"; drop today's row from the list when it is shown above. Code: `screens/home/today_hero.dart:169`, `screens/nutrition_screen.dart`, `screens/training_camp_screen.dart`.
12. **The top 12% of each tab is empty glow, then the trial pill comes before training.** `home_*`: title at y 103, name, gold pill; the session starts at about y 256 of 760 on the sheet.
    Why: a third of the first screen is spent before anything useful. Gold pill + orange tag + red card + red button are four accents in one view.
    Fix: compact header (date + small avatar), move trial status to Profile until the last 2 days, no gold on Home. Code: `widgets/app_scaffold.dart:165` (`expandedHeight = 96`), `widgets/trial_chip.dart`, `screens/dashboard_screen.dart`.
13. **Three equal macro tiles with coloured dots.** `fuel_plan`, `fuel_setup_7_review`: same size, centred, dot on top, violet/blue/amber.
    Why: the stock dashboard tile row. The dots explain nothing because the label is right there.
    Fix: one aligned table: name, grams, share bar. One neutral bar colour; protein stands out by size, as `fuel_today` already does. Code: `features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart:253`, `setup_steps/review_step.dart:230`.
14. **The kcal ring repeats the number next to it.** `fuel_today`, right of "880": "64%" says the same thing.
    Why: a chart as decoration. Five hues on this screen, the most in the app.
    Fix: remove the ring; one full-width bar with eaten / target ("1570 of 2450") below the 880. Code: `screens/nutrition_screen.dart:452-486`.
15. **Paywall is six icon + bold title + grey sentence rows.** `paywall`, `paywall_unavailable`, `paywall_active`.
    Why: the default SaaS feature list, all equal. A small bold legal block sits under the button.
    Fix: show the user's own planned week as the proof, then max 3 short lines, then price and terms in regular weight. Code: `screens/paywall_screen.dart`.
16. **Slide numbers 01 / 02 / 03 and floating words.** `welcome_1`-`welcome_3`: grey 64 px number, 250 px of empty space above, three loose labels below.
    Why: portfolio-template styling. "Step 1 of 10" is already on screen, so there are two counters.
    Fix: delete the numbers and show one real app fragment per page (week, round clock, fuel line), or cut to one page. Code: `screens/onboarding/welcome_pages.dart:199`.
17. **The same summary line under every setup step.** `setup_1_goal` to `setup_8_review`, `plan_ready_*`: "4 days a week · Intermediate · Maintain weight", shown before those questions are asked.
    Why: looks like leftover placeholder text and states answers the user never gave.
    Fix: show it only on the review step. Code: `screens/onboarding/onboarding_widgets.dart:242` (`PlanPreviewCard`).
18. **Off switches are almost invisible.** `notifications`, `settings`, `session_player_running` "Call strikes": 1.05:1, looks disabled.
    Why: unthemed Material switch; users cannot see that it can be turned on.
    Fix: add a `switchTheme`: light thumb, track outline of at least 3:1, on state clearly different. Code: `theme/app_theme.dart` (no `switchTheme` today), `screens/settings_screen.dart:370`, `screens/notifications/notification_settings_screen.dart:316`, `screens/session_player_screen.dart:785`.
19. **Weight tiles do not line up.** `weight`, `weight_empty`: "7-day avg" and "Goal gap" have different heights and tops; the empty state is dashes plus a big blank chart box.
    Why: the clearest sign nobody checked the screen.
    Fix: one row on the ground: now, average, to go, sharing a baseline. Empty state: one sentence + the button, no chart frame. Code: `screens/weight_tracker_screen.dart:382, 670-698`.
20. **Drills tab opens with a wall of text.** `drills`, `drills_browse`: "Start here" + "Choose a discipline", a text card, search, accordion, filters, path cards, then drills.
    Why: five navigation systems stacked. The four disciplines do not look tappable: no arrow, no divider.
    Fix: four large discipline rows with a mark and an arrow, search in the header, then the drill list. Remove accordion and path carousel. Code: `screens/drill_library_screen.dart`.

### C. Smaller tells

21. **Tiny labels above everything**: "THIS WEEK", "NOW UNLOCKED", "BOXING · FUNDAMENTALS · SOLO", "IN THE MIX · 27" (`home_*`, `day_one`, `drill_sheet`, `reaction_picker`). Some are caps, some sentence case, some letter-spaced. Keep a label only if the content is unclear without it. Code: `AppType.micro`.
22. **Icons before the label on nearly every button**: "→ Continue", "→ Skip", lock on "Start free trial", bolt on "See Pro". A forward arrow left of its text points at the word. Remove; keep only play and pause. Code: `onboarding_screen.dart:488`, `welcome_pages.dart:147`, `widgets/primary_button.dart`.
23. **Arrows used as bullets** in `session_player_running`: they look tappable. Use numbers, as `drill_sheet` does. Code: `session_player_screen.dart:757`.
24. **Two celebration styles**: green circle, centred (`session_finish_recap`); outlined green tile, left (`first_win`). Use one: the session's own result, large. Code: `session_finish_sheet.dart:221`, `first_run/first_win_sheet.dart:90`.
25. **Stock empty state**: grey rounded square, thin icon, centred title and caption (`drills_no_match`, `fuel_error`, `recipe_locked`); `train_history_empty` has no action at all. Say what will appear here and give one button, left-aligned. Code: `widgets/empty_state.dart`.
26. **Mixed alignment**: player title left, clock centred, body left; login centred but signup left. Pick left everywhere, centre only the live clock and call. Code: `session_player_screen.dart`, `auth/login_screen.dart`.
27. **Hype or vague copy**: "YOUR EDGE. EVERY DAY.", "Here is where your camp begins.", "You're on the board.", "Four small wins", "Your camp, planned and fueled", "Consistency beats an impossible plan." Replace with facts. Also lower-case "completed" in `home_done`. Code: `l10n/app_en.arb:204, 1258`, `home_shell.dart:192` (German too).
28. **"WEEK 0"** in `train_week`: probably a test-fixture date, not a live bug, but the code has no lower limit. Fix the fixture before the blind tests. Code: `training_camp_screen.dart:100-116`.
29. **Three wordings of one product**: Fighter Edge, FighterEdge Pro (`profile`), EdgeFuel vs Fuel. Pick one spelling and call the tab's content "Fuel". Code: `l10n/*.arb`.
30. **Six chart colours nobody uses** (`series1`-`series6`: violet, teal, blue, amber, pink, periwinkle). An invitation to rainbow charts. Delete. Code: `theme/app_colors.dart`.

## Patterns that repeat across the app

- **Decoration does the job of hierarchy.** Glow, rim, gradient and tint are used where size and position should decide.
- **One recipe for every screen:** centred caps title, tiny label, outlined box, grey sentence, red bar at the bottom.
- **Same fact twice:** today, kcal left and percent, weeks done as text, bar and day dots.
- **Each feature invented its own chip, progress bar and success state.**
- **A red full-width button on every screen even when nothing is urgent** ("Open camp" on a rest day, "Fuel" after finishing). It becomes wallpaper.
- **Nothing shows fighting.** Icons and the login background are the only fight visuals; Home, Fuel, Weight and Settings could belong to any app.
- **Training screens use the same density as settings screens.**

## What is genuinely good and should survive

- **`reaction_live`**: one huge call on an empty screen. The best and most ownable screen; the player and timer should follow it.
- **`reaction_countdown`**: 160 px numeral. Proof that distance-readable type already works here.
- **`fuel_today` numbers**: "880 kcal left", with protein larger than the other macros. Remaining, not total.
- **`fight_path`**: verdict in plain words ("On pace: lose 0.5 kg a week"), numbers, chart, source.
- **Corner cue in rest** (`round_timer_rest`): short, specific, real coaching. The strongest identity idea; give it the whole rest screen.
- **Specific, safe copy**: drill key points, "Drink normally all week", health and privacy text.
- **One icon family** (Phosphor, regular + fill), no emoji. **No hardcoded colours** outside the theme, so a reskin is cheap.
- **Recipe photos**: real, credited, useful. **Rest days that do not punish** the user.
- Fixed bottom action, labelled 4-tab nav, no tab bar during a workout, large-text and reduce-transparency support.

No invented user stats, reviews or fighter data found in the screens checked.

## 10 bans the new design must respect

1. No glow, blob, vignette or gradient on any background, bar, ring, text or button.
2. No glass, blur, sheen or light rim. Sheets and the nav bar are solid.
3. No purple, violet or blue-black tint. Greys are neutral or lean to one real material.
4. No card unless it is one separate object; never two identical boxes in a row, never a card in a card.
5. No row of equal stat tiles and no ring that repeats a number beside it.
6. One accent for action and live work. A second colour only for rest; success and warning only with a word.
7. One selected style, one progress style, one success style, max 3 radii.
8. No label, dot, arrow, badge or number that can be deleted without losing information; no "01 / 02".
9. No live screen with digits under 63 px tall, or with anything besides phase, time, round and one cue.
10. No slogan, no fact shown twice, and no headline-size text longer than 2 lines.
