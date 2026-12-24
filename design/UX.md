# UX audit (Phase 1, item 3)

Method: contact sheets 01-10, 12-14, a few full-size PNGs, and the code each tap runs. No device, no real users, app not run.
Screenshot names = `design/before/<name>.png` (390x844 logical). Paths are under `fighter_edge/lib/`.
"UI" = can be done in screens/widgets/copy. "Pinned" = a test asserts it. New words need EN and DE strings.
"2 m" judgements are from type size, not measured in a gym.

## Tap counts (from code)

| Task | Taps now | Best possible with UI-only change |
|---|---|---|
| Start today's workout from app open | 2: Train tab, Start session | 1, from Home |
| Log a finished workout from Home | 3: Log session, effort, Save (+ Done) | 3, keep |
| Finish a played session and log it | 4: Finish, effort, Save, Done | 4, keep |
| Open the round timer and run it | 3 plus a scroll to the bottom: Train, Round Timer, Start | 3, no scroll, if Tools moves up |
| Reaction drill | 3: Train, Reaction, Start drill | keep |
| Repeat a recent food | 2: Fuel tab, chip (Undo in snackbar) | keep, the best flow in the app |
| Log a new food | about 5 + typing: Fuel, Log food, search, result, Add to today | keep |
| Log weight | 4 + typing: Profile, Weight tracker, Add weigh-in, Save | 4 (a Home shortcut is pinned out, see 13) |
| First run, start to plan | about 14 + 3 typed fields: Get started, 3 welcome pages (or Skip), I agree, 8 setup steps, health tick | about 12 using Skip |
| Plan to first round | Save my plan, sign-up, trial/store, Day 1 "Let's go", analytics sheet, Train, Start session | drop the Train step |

## Findings, most severe first

### Critical: stops or breaks a workout

**1. Home's main button logs the workout instead of starting it.** `home_training_day`, `home_first_week`, pinned red button.
- What: "Log session" opens the effort sheet (`screens/home/today_hero.dart`, `TodayView.of`). Train shows a red "Start session" for the same workout (`train_week`), which opens the guided player.
- Hurts: a beginner taps the only red button on day one and is asked "How hard was it?" about a workout they have not done. The guided session is not mentioned on Home. One session has two different main actions.
- Fix (UI): on a training day the pinned primary is "Start session" and pushes `SessionPlayerScreen` behind `requireWrite()`, as Train does. Under it, a quiet text button "Log session" keeps today's behaviour.
- Pinned (`dashboard_test`): one `PrimaryButton`, text "Log session" found once and opening the sheet, key `home-today-action` always on screen. The fix fits all of them. Do not label it "Already done? Log it": the exact text must stay.

**2. The session player lets the phone lock mid-round.** `session_player_running`.
- What: `round_timer_screen.dart` and `reaction_drill_screen.dart` call `WakelockPlus`; `session_player_screen.dart` never does. From code, not reproduced on a phone.
- Hurts: the clock keeps wall time, but the screen goes dark on a normal timeout and the fighter has to unlock it wearing gloves.
- Fix (screen code only): copy the timer's `_keepAwake`: on while running, off on pause, done and dispose. It is a platform call, so log it in DECISIONS.md. No new package.

**3. One tap on X throws the session away.** `session_player_*`, top left. The system back gesture does the same.
- What: X calls `Navigator.pop` with no question, and there is no `PopScope`. Position and time are lost; there is no resume. Reaction already pauses and asks (`reaction_leave`).
- Hurts: a glove or sweaty swipe at minute 40 loses everything, and nothing is logged.
- Fix (UI): pause, then ask: "Keep training" (primary), "Finish and log", "Leave without logging". Same for system back. Skip the question in the first few seconds.
- Resuming after leaving or an app kill: needs logic, not now.

**4. The session clock is too small and shares the screen with a page of text.** `session_player_running`, centre.
- What: digits are 64 px and take about 35% of the width. Below: 3 bullets at 16 px, a settings card, a "Coming up" list. All of it scrolls, so the clock can scroll away.
- Hurts: at 2 m only the clock might be read; the drill name (22 px) and the round (30 px) will not. Nobody reads bullets while punching.
- Fix (UI): clock fixed, never scrolling, 88 px minimum and about 130-140 px where it fits (`FittedBox`, tabular digits). Then round, then drill name at 40 px or more. Bullets, voice switch and "Coming up" go below the fold.
- Pinned (`session_player_screen_test`): the drill title, first 3 key points and "Coming up" must stay in the tree on a drill round, so move them down, do not delete them.

**5. Rest looks like work.** `session_player_rest` vs `session_player_running`.
- What: same background, same white digits, same orange "In progress". Only the 30 px title changes. The round timer does use amber for rest.
- Hurts: from 2 m the fighter cannot tell whether to hit or breathe. Voice and vibration help only if heard or felt.
- Fix (UI): change the whole field, not a label: work and rest get different backgrounds plus the word WORK or REST large. Use the same mapping in player, timer and reaction. Never colour alone.

**6. The last 10 seconds are invisible in the player.** `session_player_last10`.
- What: 00:08 looks identical to 02:59. The timer thickens its ring and calls "ten seconds", but the change is small there too (`round_timer_last10`).
- Fix (UI): under 10 s of work, switch to a large seconds-only number and invert the clock panel. With reduced motion: colour and size change, no pulse. A spoken 10-second call in the player: not now.

### High: wrong taps, confusion mid-workout

**7. A paused round timer looks like a running one.** `round_timer_paused`.
- What: the ring still says "WORK"; only the button changes, to "Start" instead of "Resume". `round_timer_idle` also says "WORK" before anything has started.
- Fix (UI): replace the phase word with "PAUSED" and dim the digits; show "READY" when idle. The button text "Start" while paused is pinned (`round_timer_test`, `visible_contrast_roles_test`): keep it unless those tests are updated on purpose.

**8. One wrong tap resets the round timer.** `round_timer_running`, icon right of Pause and the Boxing/MMA/BJJ chips on top.
- What: Reset is 48x48, 12 px from Pause, with no question and no undo. Tapping a sport chip mid-round also resets.
- Fix (UI): while running, show Pause alone at full width; show Reset only when paused or idle. Shrink the chips to a quiet row far from Pause while running.
- Pinned (`round_timer_test`): Reset is 48x48 in the start layout, Start is under 64 px high, and tapping "BJJ" mid-round resets at once. So a confirm on the chips breaks a test: not now.

**9. Controls are phone-sized, not glove-sized.** `session_player_*` and `round_timer_*`, bottom bar.
- What: Pause has a 48 px minimum height, and Skip sits right beside it at the same height. Skip has no undo: a miss jumps a whole round. Reaction uses 64 px.
- Fix (UI): Pause at least 88 px high and full width while running, or tap anywhere on the clock area. Skip goes elsewhere, smaller but still at least 56 px, with a gap of 24 px or more. The under-64 rule applies only to the timer's Start.
- Pinned: Pause/Resume is a `PrimaryButton`, Skip a `GhostButton`; no stock Material buttons in the player.

**10. Pause is the loudest thing on every live screen.** `session_player_running`, `reaction_live`.
- Hurts: the largest red block is the control you want least. It outshouts the clock and makes "red = go" meaningless.
- Fix (UI): neutral Pause while running; accent only on Resume, Start and Finish. Check `PrimaryButton(color:)`.

**11. Nobody is told what is in the workout before starting.** `home_first_week`, `train_week`, `day_one`, `plan_ready_guest`.
- What: "Skill session, 60 min" is all there is. The session already holds its blocks (warm-up, 3 drill rounds, The Jab...).
- Hurts: a beginner cannot tell what they will do, whether they need a bag, or whether they can do it.
- Fix (UI): list the blocks from `session.blocks` on Home and Train: "Warm-up 10 min / 3 rounds: The Jab, The 1-2, Lead Hook / Cool-down". Show real data only. Equipment and level notes: need data, not now.

**12. "Finish" and "Done" repeat themselves at the end.** `session_player_done`.
- What: 00:00 is the hero, "Coming up: Finish and record your effort" is not something coming up, two Finish buttons show, and a dead Skip.
- Fix (UI): replace the clock with time trained and rounds done (both already computed for the finish sheet), one Finish button, no Skip. "Finish" must stay tappable during play (pinned).

### Medium: costs seconds or trust

**13. Weight is hidden under Profile > Training.** `profile`, `weight`. A returning user looks in Fuel or Home first.
- Fix (UI): add a "Weight" row on Fuel Today. Home shortcuts are pinned out ("Add weigh-in", "Weight" in `dashboard_test`). Hide it when nutrition is paused (`nutrition_mode_test`).

**14. "Open camp" means nothing on a rest day.** `home_rest_day`, `home_empty`, `home_review_ready`.
- What: "camp" is not a tab name; the button opens Train. On a rest day it is a loud red button for nothing. On `home_empty` it promises setup, but Train then shows "No sessions planned yet" with no button: a dead end.
- Fix (UI): make it quiet on rest days. On `train_week_empty` add a button to an existing setup route, if one is reachable after onboarding; otherwise needs logic. "Open camp" is pinned on rest days, so the label needs a deliberate test change.
- On `home_review_ready` the useful action, Weekly review, is the grey button while "Open camp" is red.

**15. The same session appears twice on Train.** `train_week`: the Today card and the first list row, with a check-circle that logs. The circle looks like a status mark, not a button.
- Fix (UI): give the row a text "Log" action or a clearer empty tick, and visually fold today's row into the card. Key `primary-session-log` is pinned (`fuel_train_polish_test`).

**16. Home spends its top third on nothing.** `home_*`: empty glow, "TODAY", date, name, trial pill, then "Today" again. The workout starts about 260 px down.
- Fix (UI): one line for the date; the workout goes directly under it; the trial note moves lower. The name stays somewhere (pinned).

**17. Fight week turns a safety sentence into a 6-line headline.** `home_fight_week`: "Drink normally all week..." at 52 px pushes everything off screen.
- Fix (UI): hero = "Fight week" and the day; the safety sentence stays complete, at body size, directly below. Do not shorten or hide it.

**18. Setup repeats two lines on 8 screens.** `setup_1_goal` to `setup_8_review`: "4 days a week, Intermediate, Maintain weight" (shown before the user has answered) and "Skip detailed target for now".
- Fix (UI): show the summary only once those answers exist; show the skip link only on steps about the nutrition target. "Skip detailed target" is unclear: "Skip calorie target". Check `guest_onboarding_test` and `onboarding_draft_test` first.

**19. The first-week tour comes before training.** `tour`, `home_first_week`: the checklist sits above the workout, puts a tour first, a meal second and the session last.
- Fix (UI): put the checklist under the Today card. Reordering its items: check `first_week_test` first.

**20. Effort numbers need words.** `session_finish_effort`: 6 to 10 with "6 steady, 10 all out". History then says "RPE 8", a term never explained.
- Fix (UI): bigger buttons with a word at each end or per number; history says "Effort 8". The 6-10 range is pinned: a really easy session cannot be logged honestly, needs logic, not now.

### Low

**21.** `reaction_live`: the call is big and good, but the round clock is 22 px. Raise it to about 56 px; keep the call as hero.
**22.** `reaction_rest`: "REST" is static at 52 px while the countdown is tiny. In rest, make the countdown the hero.
**23.** `train_history_empty`: one grey line. Add a button to the Week tab.
**24.** `train_week*`: "WEEK 0" probably comes from fixture dates (account created after the test clock). Fix the fixture; do not count it as an app bug.
**25.** `session_player_*`: "In progress" gives no information. Drop it; keep "Paused", large.

## Missing states
- Player: leave question (3), distinct rest and last 10 s (5, 6), a paused state readable at 2 m.
- Timer: ready and paused (7). A get-ready countdown before round 1 (gloves go on after tapping): needs logic, not now.
- Train: empty week with a way forward (14).
- Custom rounds and lengths: only 3 fixed presets. Needs logic, not now.

## The 5 screens to redesign, in order

Order = how often it is used x how much it decides whether someone trains.

**1. Session player.** Used every workout; findings 2-6, 9, 10, 12 are here.
- Job: tell me what to do now and for how long. Main action: Pause / Resume.
- In 3 seconds, from 2 m: work or rest, time left, round n of m, drill name.
- Can go: "In progress", session title in the header, the red Pause; bullets, voice switch and "Coming up" move below the fold.
- States: warm-up, drill round, conditioning, strength, rest with corner note, rest with free teaser, last 10 s, paused, leave question, done, no blocks (plain timer), read-only, 200% text on 320x640.
- Tests: `widget/session_player_screen_test.dart`, `widget/session_called_strikes_test.dart`, `widget/session_finish_sheet_test.dart`, `design/flow_test.dart`.

**2. Home (Today).** Every open lands here; finding 1 decides whether the guided session is ever found.
- Job: what do I do today. Main action: Start session. Quiet second: Log session.
- In 3 seconds: today's workout, what is in it, how long, the start button.
- Can go: second "Today", empty top, glow; the trial pill and checklist move down. Fuel becomes one line.
- States: training, done, rest, no plan, fight week, fight camp, first week, review ready, read-only, unverified email, not saved, long name, nutrition paused or numbers hidden.
- Tests: `widget/dashboard_test.dart`, `widget/nutrition_mode_test.dart`, `widget/hide_numbers_test.dart`, `widget/first_week_test.dart`, `widget/weekly_review_screen_test.dart`, `unit/today_state_test.dart`.

**3. Round timer.** The tool for sparring and bag work, and the hardest to read at distance after the player. Shares the player's live layout.
- Job: run rounds without being touched. Main action: Start, then Pause.
- In 3 seconds: work or rest, time left, round n of m.
- Can go while running: chips, Reset, the small "Next" block. The clock outgrows the 260 px ring; use a full-width bar or field instead.
- States: ready, work, rest with corner note or teaser, last 10 s, paused, done standalone, done with a planned session.
- Tests: `widget/round_timer_test.dart`, `accessibility/visible_contrast_roles_test.dart`, `widget/fuel_train_polish_test.dart`.

**4. Train, Week tab.** Where the week is planned and the timer is found.
- Job: see my week and start or fix a session. Main action: Start session.
- In 3 seconds: today's session and its contents, which days are done, what is next.
- Can go: doubled today row, "Rest days never count against you" at 12 px, week number as a headline. Tools moves up.
- States: training day, all done, rest day, empty, skipped, moved, missed, large text; plus the History, Drills and Reaction tabs.
- Tests: `widget/fuel_train_polish_test.dart`, `widget/plan_week_preview_test.dart`, `widget/tab_state_test.dart`, `widget/segmented_tabs_test.dart`.

**5. Finish sheet and recap.** Seen after every workout; it closes the loop and brings people back.
- Job: record effort in 2 taps. Main action: Save, then Done.
- In 3 seconds: "How hard was it?" and five big buttons; then what I did and n of m this week.
- Can go: the note field collapses to "Add note". "Not now" stays, and must say nothing is saved.
- States: nothing chosen, chosen, editing an old log, keyboard open, recap with and without streak, read-only, 200% text on 320 px.
- Tests: `widget/session_finish_sheet_test.dart` (6-10 with nothing preselected, Save disabled until chosen, dismiss logs nothing).

Next after these: Fuel Today (fast already, mostly visual work), then setup and plan reveal (once per user, but everyone must pass it; no drop-off data checked; findings 11, 18, 19).
