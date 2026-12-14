# UX laws pass: fix spec (2026-12-14)

The owner asked for an audit of every screen against 9 UX laws (Jakob, Hick,
Fitts, Von Restorff, Doherty, Miller, goal-gradient, aesthetic-usability,
peak-end) and then for **all 42 fixes** below. This file is the contract for the
implementation. Branch `ux/laws-pass`, worktree `C:\Users\Mahdi\Downloads\FE-ux`.
One commit per group (A to G). Do not merge.

## Rules for every group

- Load and follow `.claude/skills/fighter-edge-ui/SKILL.md` (tokens only, no raw
  numbers or colors, `AppType` roles, `Insets`, `Radii`, `IconSizes`,
  `MotionTokens`, 48 pt targets, reduced motion, glass rules).
- Use the app's own components: `PrimaryButton`, `GhostButton`, `AppTextField`,
  `showGlassSheet`, `Skeleton` (`lib/widgets/skeleton.dart`), `GlassSurface`.
  Never stock `FilledButton` / `OutlinedButton` / bare `AlertDialog` with
  hand-made fields in the screens you touch.
- **Crimson means "do this".** On each screen only the primary action is crimson
  (`primaryFill`). Icons, titles, links, selected states and decorative marks
  go neutral (`textPrimary`, `textSecondary`, white borders). Progress fills
  keep `AppColors.progressRamp`. Gold only for Pro/trial status, green only for
  done/safe, danger only with icon + words.
- **One primary action per screen, pinned in the bottom third.** For full
  screens use a bottom bar (pattern: Fuel setup `_StepNav`, paywall
  `_PurchaseDock`). Secondary actions become quiet text links or icon buttons.
- **Loading = skeleton shaped like the content**, never a centered bare spinner.
- Every new or changed user-visible string goes into `lib/l10n/app_en.arb` and
  `lib/l10n/app_de.arb` (plain German), then `flutter gen-l10n`. Hard-coded
  English you replace on a touched widget also moves to ARB.
- `lib/features/edge_fuel/domain/` stays pure Dart. No change to nutrition
  math, entitlement logic, Firestore rules or billing behaviour beyond what a
  fix says. The client never grants Pro.
- Update or add tests for every behaviour change (widget tests in `test/`,
  flow tests in `test/flow/`, and `integration_test/app_flow_test.dart` when
  the first-run journey changes). Keep the test count rising, never delete a
  test without replacing what it guarded.
- Before each commit, from `fighter_edge/` with `export PATH="/c/src/flutter/bin:$PATH"`:
  `dart format --output=none --set-exit-if-changed .`, `flutter gen-l10n` then
  `git diff --exit-code lib/l10n/gen`, `flutter analyze`,
  `flutter test --exclude-tags golden --reporter compact`,
  `flutter test --tags golden --reporter compact` (regenerate with
  `--update-goldens` only when a shared component changed on purpose; say so in
  the commit). Run `git checkout -- windows` before committing.
- Commit message: plain English title, short body listing the audit numbers.
  Trailer: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.
- Never log or commit secrets, emails, UIDs, measurements, meal text.

## Product calls already made (do not re-ask)

- **Start screen (1):** unauthenticated users land on a new `StartScreen`:
  brand mark, one-line promise, primary "Get started" (to sign-up), quiet
  "I have an account" link (to login). `AuthGate` shows it instead of
  `LoginScreen`. Login and sign-up keep their routes.
- **One setup bar (3, 6, 9):** a shared `SetupProgressHeader` shows one bar
  for the whole first-run setup: account, welcome, consent, then the
  onboarding questions (8 after the split in 8). Account creation counts as
  done, so the bar is already partly filled on the first welcome page. On the
  sign-up screen the bar shows step 1 with a small starting fill. Welcome pages
  advance the bar instead of having their own dots. Text: "Step n of N".
- **Split body and health (8, 38):** onboarding gets a separate "Health check"
  step right after "Your body"; Fuel setup does the same (6 to 7 steps). Saved
  drafts may resume one step earlier after the change; that is acceptable, no
  migration. Update any hard-coded step index (e.g. `currentStep: 5` in
  onboarding's `_buildConfirmedNutritionDraft` must point at the new review
  step).
- **Trial start (15):** when the paywall was opened from the plan reveal and
  the purchase succeeds, it closes at once (no "trial is running" status
  page). Onboarding finishes and Home shows a one-time "Day 1" glass sheet:
  today's (or the next) session, three things now unlocked, primary
  "Let's go". Keep the renewal disclosure beside the buy button before
  purchase; it is required by store policy.
- **Home (19, 20, 21):** Home keeps only: date and name, notices that apply
  (sync, email verification, dev message, trial status), first-week
  checklist while active, the Today card, this-week card, and one fight line
  (countdown, or "Add a fight" row). Remove the shortcut row (weigh-in, Fuel,
  timer), the stats card and recent activity from Home (Train History, Profile
  weight tracker and Train tools already reach them). Today's primary action
  is pinned in a bar above the tab bar (same pattern as Fuel's Log food); the
  Today card keeps its title and details.
- **Train sections (24):** Week / History / Drills / Reaction becomes a
  segmented control. Extract Fuel's `_NutritionSegments` into a shared widget
  and use it in both places.
- **One finish sheet (27, 28, 34):** `showSessionFinishSheet` (glass sheet)
  replaces the session player's RPE sheet, `SessionLogDialog` and the round
  timer's silent auto-log. Step 1: effort buttons 6, 7, 8, 9, 10 (hint
  "6 steady, 10 all out") and an optional note. Step 2: recap: what was done
  (time and rounds when known), "n of m this week", weekly streak, primary
  "Done". Editing an existing log preselects its effort (values below 6 show
  none selected until a choice is made).
- **Reaction picker (31):** show the current setup as one line (sport, level,
  pace, voice) with a "Change" link that opens a glass sheet with the choices
  and the voice test. Start is pinned at the bottom. Choices are remembered as
  today.
- **Manual food entry (37):** glass sheet with `AppTextField`: name and
  calories visible, "Add protein, carbs and fat" reveals the three macro
  fields (5 fields at most). The notes field is removed from the form; an
  existing note on an edited entry is kept unchanged.
- **Consent sheet:** "Allow" and "Not now" stay equal weight on purpose
  (privacy law: no nudging). Recipes stay hidden and are out of scope.

## The 42 fixes, by group

### Group A: auth (1, 2, 4, 5, 16, 17, 18; 3 is done in group B)

1. Start screen (see product calls). Jakob.
2. Login: Google button uses Google's dark style (add named tokens in
   `app_colors.dart`: dark fill, outline, text); Apple and email-code go behind
   a "More ways to sign in" text button that reveals them; "Forgot password"
   and the sign-up link become white/secondary text, not crimson.
4. Sign-up: Terms and Privacy links white underlined (not crimson); checkbox
   active colour neutral (white check on neutral fill).
5. Sign-up: "Create account" pinned in a bottom bar (stays visible above the
   keyboard).
16. Verify email: primary becomes "I've confirmed" (check now); Resend becomes
    a text link with the cooldown; "Sign out and use a different email" and
    "Not now" stay quiet links. The waiting row may keep its small inline
    progress indicator next to text (it is not a blank screen).
17. Email confirmed view: drop "You can upgrade to Pro now"; say the account is
    secured and return the user to where they were.
18. Verify email: replace raw sizes (56, 28, 30) with tokens.

### Group B: first-run setup (3, 6, 7, 8, 9, 10, 11, 12)

3, 6, 9. One setup bar (see product calls) on sign-up, welcome pages, health
   consent and the onboarding questions.
7. Health consent: "I agree" pinned in a bottom bar; "Sign out" becomes a quiet
   text link; delete-account link (existing accounts) stays a quiet danger link.
8. Split body and health check (see product calls).
10. Onboarding: Back and Continue pinned in a bottom bar (like Fuel setup);
    "Skip detailed target" stays a quiet link.
11. Onboarding draft loading: skeleton of a question step instead of the bare
    spinner (reuse Fuel setup's `_SetupSkeleton` idea; share it if simple).
12. Plan ready: "Start free week" (and the read-only fallback) pinned in a
    bottom dock; content scrolls under it.

### Group C: paywall (13, 14, 15)

13. Product loading: skeleton plan tiles instead of the spinner card.
14. Selected plan tile: white border and check, not gold; benefit icons
    neutral. Gold stays only on the small Pro/trial status marks.
15. Trial start ending and Home "Day 1" sheet (see product calls).

### Group D: Home (19, 20, 21)

See product calls. Also: crimson only on the pinned Today action; the weekly
ring keeps `progressRamp`; "Add weigh-in" accent text is gone with the row.

### Group E: Train week, session player, finish, timer (22, 23, 24, 25, 26, 27, 28, 33, 34)

22. Today card "Start session" becomes `PrimaryButton`.
23. Next-session log button neutral (not crimson fill); today dot neutral/white.
24. Segmented control (see product calls).
25. Session player controls: `PrimaryButton` (play/pause/finish, expanded) and
    `GhostButton` (skip).
26. Session player: thin progress bar across all stages (progressRamp), plus
    the existing stage label.
27, 28, 34. Shared finish sheet (see product calls).
33. Round timer: Start/Pause full-width primary; Reset becomes an icon button
    with a label for screen readers.

### Group F: Drills and Reaction (29, 30, 31, 32)

29. Drills: the learning-path card's one "Learn next" action leads; the
    technique path rail and filter chips sit behind a "Browse by path" /
    "Filters" disclosure under the search field. Free accounts still see
    starter drills first.
30. Drills: neutral icons, titles and numbered points (no crimson); drill sheet
    uses `showGlassSheet`.
31. Reaction picker (see product calls).
32. Reaction live: Pause is the large primary-weight control; Stop is a
    smaller ghost/text control. Paused state: Resume primary, Stop quiet.

### Group G: Fuel, weekly review, weight, fight setup (35, 36, 37, 38, 39, 40, 41, 42)

35. Fuel tab loading: skeleton of the totals and rows instead of the spinner.
    Also `fuel_week_card.dart`'s spinner.
36. Fuel icons neutral (quick meals, food rows, add icons); crimson only on
    Log food; macro colours (violet/blue/amber) stay.
37. Manual food sheet (see product calls).
38. Fuel setup body/health split (see product calls).
39. Weekly review loading: skeleton of the review card (both spinners).
40. Weight tracker: pinned bottom "Add weigh-in" `PrimaryButton`; the header
    "+" goes.
41. Weight direction colours neutral; green only when the change moves toward
    the user's goal (use the goal the screen already knows; if none, neutral).
42. Add/edit weigh-in and fight-setup inputs: `AppTextField` in a glass sheet
    (weight), consistent dialogs for confirmations only.

## Screenshot harness

`tool/screenshots/screens_capture_test.dart` renders each screen at 390x844
logical, device pixel ratio 2, with the real fonts, and writes PNGs. It is not
part of the normal test run (`flutter test` only runs `test/`). Run it before
the fixes (output to `C:\Users\Mahdi\Downloads\FighterEdge-ux-report\before\`)
and after (to `...\after\`). File names start with the audit number, e.g.
`19_home.png`, so pairs line up in the report.
