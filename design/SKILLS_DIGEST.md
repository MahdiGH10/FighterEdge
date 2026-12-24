# Skills digest (Flutter phone app)

Reference material only. design/BRIEF.md wins over anything here. Web-only advice is left out.

Source tags: IOS, AND, AUD, ADP, CRIT, POL = impeccable/reference/ (ios, android, audit.native, adapt.native,
critique-rubric, polish). UUX = ui-ux-pro-max SKILL.md. PRO = ui-ux-pro-max references/pro-rules.md.
SRCH = search.py --stack flutter. TASTE = design-taste-frontend SKILL.md. RESP, FIX, WT = flutter-build-responsive-layout,
flutter-fix-layout-issues, flutter-add-widget-test. FEUI = fighter-edge-ui (current look, mechanics only).
SDK = C:\src\flutter\packages\flutter_test\lib\src\accessibility.dart and binding.dart.
REPO = fighter_edge/ code and tests. GEN = general Flutter knowledge, not from a skill; verify on first use.

## Hierarchy
- [ ] One primary element and one primary action per screen; 2-3 secondary; the rest muted [CRIT, FEUI]
- [ ] Main task obvious in 3 seconds; no equal weight on everything [BRIEF, CRIT]
- [ ] No more than 4 options at any decision point; chunk into groups of 4 or fewer [CRIT]
- [ ] User never has to remember a value from the previous screen to act [CRIT]
- [ ] Rare or advanced controls are behind progressive disclosure [CRIT, UUX]
- [ ] Secondary actions are visibly quieter (style), not just smaller [FEUI]
- [ ] Cards only where elevation means hierarchy; otherwise group with space or dividers [TASTE]

## Type
- [ ] Every text style is a named role from the theme; no fontSize or TextStyle( in screens [BRIEF, FEUI]
- [ ] Nothing below 12 logical px (iOS floor 11); body 16-17, line height about 1.5 for running text [FEUI, IOS, UUX]
- [ ] Same role looks the same on every screen [POL]
- [ ] Text follows the system size: layouts hold at 1.0, 1.3, 2.0; use MediaQuery.textScalerOf, never textScaleFactor [BRIEF, SRCH]
- [ ] Brand face for display; body, labels and controls stay very legible [IOS, AND]
- [ ] At most 2 families unless DESIGN.md says why. Bundled now: Oswald (variable, wght up to 700), Barlow 400-700 [REPO, FEUI]
- [ ] New font: free for commercial use, bundled with licence, added to the test font loader [BRIEF]
- [ ] Emphasis inside a headline uses weight or italic of the same family [TASTE]
- [ ] Changing numbers (timers, rounds, reps) use tabular figures so they do not jitter [GEN]
- [ ] Oversized numerals may cap their scale (project caps at 1.25); paragraph text never capped [FEUI, REPO]

## Spacing and layout rhythm
- [ ] 4/8 grid from tokens; current Insets: 2 4 8 12 16 20 28 40 [PRO, REPO]
- [ ] Tight inside a group, generous between groups; section tiers such as 16/24/32/48 [PRO, POL]
- [ ] One gutter width across screens (project: 16 at 320 wide, else 20) [PRO, FEUI]
- [ ] One radius scale; differences follow a written rule [TASTE]
- [ ] Align to the grid, then check optically [POL]

## Colour
- [ ] Screens use semantic roles from ThemeData/ThemeExtension only; no Color(0x) or Colors. except transparent [BRIEF, PRO]
- [ ] Body and secondary text 4.5:1 or more; large text 3:1; meaningful icons and control edges 3:1 [PRO, TASTE]
- [ ] One accent means "act"; it is not used as decoration [IOS, TASTE]
- [ ] Status colours keep one meaning each, and are paired with an icon or words [PRO, FEUI]
- [ ] One neutral temperature (do not mix warm and cool greys) [TASTE]
- [ ] Dark theme designed, not inverted; depth from surface tonal steps, not random shadows [AND]
- [ ] Borders, dividers, pressed and disabled states are visible against every surface [PRO]
- [ ] Contrast is measured on the composed background (scrim, image, gradient), at its lightest point [PRO, FEUI]
- [ ] App ships AppTheme.dark() only today; a light theme is not required unless added on purpose [REPO]

## Components and states
- [ ] Every screen has normal, empty, loading, error, long-text and (where relevant) offline/permission states [BRIEF, POL]
- [ ] Every control has default, pressed, disabled, loading; selected/focused where relevant [POL]
- [ ] Loading = skeleton shaped like the content, not a centred spinner [TASTE, FEUI]
- [ ] Empty state says what goes here and offers the action that fills it [TASTE, FEUI]
- [ ] Error: plain words, what failed, how to fix, shown near the source, input kept [CRIT]
- [ ] Disabled looks disabled and does nothing; nothing looks tappable and is dead [PRO]
- [ ] Destructive or session-ending action is confirmed or undoable [CRIT]
- [ ] Forms: visible label above field (never placeholder only), error below it, correct keyboard type [UUX, TASTE]
- [ ] Form + GlobalKey with validate on submit; dispose controllers and subscriptions [SRCH]
- [ ] Shared component instead of a one-off copy; new ones added to lib/debug/component_gallery_screen.dart [POL, FEUI]
- [ ] Long or unknown lists use ListView.builder or slivers; no ListView inside ListView; keys on stateful rows [RESP, SRCH]

## Touch and gestures
- [ ] Targets at least 48x48 dp (iOS minimum 44), at least 8 dp apart; pad small icons [AND, IOS, PRO]
- [ ] Mid-workout controls much larger than the minimum, readable at 2 m, usable with gloves [BRIEF]
- [ ] Primary action in the lower half, inside the safe area [CRIT, FEUI]
- [ ] Pressed feedback within 80-150 ms that does not move layout bounds [PRO]
- [ ] Every swipe or drag has a visible button alternative [PRO]
- [ ] One gesture per region; nothing blocks iOS edge-swipe or Android back [PRO, IOS, AND]
- [ ] In-progress session survives back, interruption and app switch, or asks before discarding [CRIT]

## Motion and haptics
- [ ] Each animation explains something: feedback, state change, origin/destination, or order. Else delete [TASTE, FEUI]
- [ ] Durations/curves come from tokens: press 90, fast 160, standard 260, reveal 380, stagger 40 ms [REPO, FEUI]
- [ ] Not one duration for everything; scale with distance and complexity [PRO, UUX]
- [ ] Animate transform and opacity, not width/height; prefer implicit animations for simple cases [TASTE, UUX, SRCH]
- [ ] MediaQuery.disableAnimationsOf(context) true: static or crossfade, no large slides or loops [FEUI, IOS, AND]
- [ ] Platform page and sheet transitions; no custom ones that fight navigation [IOS, AND]
- [ ] Real quantities (timer, weight, count) never bounce or overshoot [FEUI]
- [ ] Haptic only on commit, success, warning, selection; not on scroll or rebuild. Use AppHaptics [FEUI, REPO]
- [ ] Meaning never carried by motion or haptic alone (phone may be 2 m away) [GEN]
- [ ] Animations isolated with RepaintBoundary where they repaint often; dispose controllers [SRCH]
- [ ] Real haptics and frame rate on a phone = NOT TESTED unless done on hardware [BRIEF, IOS, AND]

## Copy
- [ ] Plain verbs, specific labels; no "Elevate, Unleash, Seamless, Next-Gen" [TASTE]
- [ ] One label per intent; same word for the same action everywhere [TASTE, CRIT]
- [ ] Button labels 1-3 words, no wrapping at 360 wide and scale 1.0 [TASTE]
- [ ] No jargon or unexplained abbreviations for a first-day beginner [CRIT]
- [ ] No invented numbers, reviews or fighter data [BRIEF, TASTE]
- [ ] No em-dashes or cute micro-labels in visible strings [TASTE]
- [ ] Every new string in both app_en.arb and app_de.arb; check German length [REPO]

## Accessibility
- [ ] Every tappable node has a label or tooltip; icon-only buttons always [PRO, SDK]
- [ ] Selected/expanded/toggled state is announced; decorative icons excluded from semantics [PRO]
- [ ] Use Semantics around any custom GestureDetector control, or use a real button widget [SRCH, PRO]
- [ ] Reading and focus order match visual order [AUD, PRO]
- [ ] Colour is never the only signal [PRO, CRIT]
- [ ] At 200% text: side-by-side controls stack; nothing truncated or pushed off screen [FEUI]
- [ ] Honour high contrast, bold text, reduce motion, reduce transparency [FEUI, AUD]

## Platform conventions
Both
- [ ] Safe areas and keyboard insets respected; lists pad past fixed bars [IOS, AND, PRO]
- [ ] Bottom navigation: 2-5 destinations, sections not actions, labelled [IOS, AND]
- [ ] One icon family and style per hierarchy level; icon sizes are tokens; no emoji as icons [PRO]
- [ ] No web-shaped controls, hover-only affordances or reinvented switches/pickers [IOS, AND]
iOS
- [ ] Large title on top-level screens, inline on detail; sheet for a sub-task with clear Cancel/Done [IOS]
- [ ] Swipe-to-dismiss works unless data would be lost [IOS]
Android
- [ ] Material 3 components themed with the brand; predictive Back works; edge-to-edge insets [AND]
- [ ] At most one FAB; snackbar for transient feedback, dialog only to interrupt [AND]
- [ ] Dynamic Color is optional; a fixed brand scheme is fine here [AND, BRIEF]

## Flutter layout pitfalls
- [ ] "Constraints go down, sizes go up, parent sets position" [FIX, RESP]
- [ ] ListView/GridView inside Column needs Expanded or a bounded height [FIX]
- [ ] TextField inside Row needs Expanded or Flexible [FIX]
- [ ] Long Text in Row needs Expanded/Flexible; Expanded only as direct child of Flex, Positioned of Stack [FIX]
- [ ] Fix the first exception; "RenderBox was not laid out" is a follow-on [FIX]
- [ ] Size from MediaQuery.sizeOf or LayoutBuilder constraints, not orientation or device type [RESP]
- [ ] Fixed heights around text break at large scale: use min constraints and scroll [GEN]
- [ ] Short screens (360x640 at 2.0): body scrolls, primary action stays reachable [BRIEF, GEN]
- [ ] Constrain content max width so wide windows do not stretch [RESP]

## Widget tests and renders
Setup
- [ ] Set size: tester.view.physicalSize + devicePixelRatio = 1; reset in addTearDown [REPO]
- [ ] Text scale: tester.platformDispatcher.textScaleFactorTestValue; clear afterwards [REPO]
- [ ] Bold, high contrast, no motion: accessibilityFeaturesTestValue = FakeAccessibilityFeatures(...) [REPO]
- [ ] Use test/helpers/test_harness.dart wrapApp + makeRepo (fake repos, no login) [REPO]
- [ ] wrapApp sets NO theme (light Material default). Pass AppTheme.dark() at MaterialApp level, so routes,
      sheets and dialogs get it; a Theme() around the child does not reach them [REPO, GEN]
- [ ] Matrix: 360x640, 390x844, 430x932 x scale 1.0/1.3/2.0, en and de, glass full/tinted/solid while glass exists [BRIEF, REPO]
- [ ] expect(tester.takeException(), isNull); truncated or clipped text does not throw, so also look at the PNG [GEN]
- [ ] pump() after taps; pumpAndSettle for finite animations only; spinners/timers: pump(duration) [WT, GEN]
- [ ] Off-screen list items: scrollUntilVisible before acting [WT]
meetsGuideline
- [ ] final h = tester.ensureSemantics(); pump; await expectLater(tester, meetsGuideline(X)); h.dispose() [SDK]
- [ ] Run all four: androidTapTarget, iOSTapTarget, labeledTapTarget, textContrast Guideline [BRIEF]
- [ ] Tap-target check SKIPS nodes touching the screen or scroll edge, and links: assert tester.getSize for those [SDK]
- [ ] Contrast check only matches semantics labels equal to a Text/EditableText: merged cards and icons are
      skipped silently. Assert token pairs in a unit test too (test/unit/color_contrast_test.dart) [SDK, FEUI]
- [ ] Its "large text" is 18+, or 14+ only with FontWeight.bold exactly (w700); load real fonts first [SDK]
- [ ] Scroll and repeat for content below the fold; off-screen nodes are not checked [SDK]
Golden / PNG rendering
- [ ] In setUpAll load with FontLoader: Oswald, Barlow x4, PhosphorRegular, PhosphorFill, GoogleSans, and
      MaterialIcons from the SDK cache; pattern in test/golden/component_gallery_golden_test.dart [REPO]
      (that test does not load GoogleSans, used in lib/theme/app_typography.dart; unloaded fonts render as boxes)
- [ ] Shadows are off in tests: set debugDisableShadows = false, restore true in try/finally INSIDE the test
      body (the binding checks it before tearDown) [SDK]
- [ ] Images: tester.runAsync(() => precacheImage(provider, element)), then pump, before capture [GEN]
- [ ] Capture: matchesGoldenFile('../../../design/before/<name>.png') from test/design/, --update-goldens [WT, GEN]
- [ ] Harness must not compare in CI: skip: !autoUpdateGoldenFiles (renders differ per OS) [GEN, REPO]
- [ ] Fake a notch and home bar with tester.view.padding = FakeViewPadding(...) [GEN]

## AI-slop tells to avoid
- [ ] Purple/blue gradient, neon or outer glow, gradient text, mesh blobs [TASTE]
- [ ] Glass or blur as decoration [TASTE, IOS]
- [ ] Identical rounded cards stacked; three equal tiles; cards inside cards [TASTE]
- [ ] Everything centred, every element the same emphasis [TASTE, CRIT]
- [ ] Small uppercase eyebrow over every section; section numbers ("01 /") [TASTE]
- [ ] Decorative status dots, hairlines or crosshairs, middle-dot chains, version/BETA labels [TASTE]
- [ ] Pill tags laid over images; hand-drawn fake screenshots or filler illustrations [TASTE]
- [ ] More than one accent; accent changing between screens; pure #000 or #FFF large areas [TASTE]
- [ ] Mixed icon sets, emoji icons, mixed stroke weights [PRO]
- [ ] Infinite loops, shimmer or pulse with no status to report; same entrance on everything [TASTE, FEUI]
- [ ] Off-platform nav or controls that look ported from a website [IOS, AND]
- [ ] Invented precise stats, generic names, hype verbs, mock-poetic labels [TASTE, BRIEF]
- [ ] Default Material look left unthemed [BRIEF]
- [ ] Reflex "black + red + aggressive font" MMA styling [BRIEF]

## Ignored instructions (not followed)
1. AUD: save the report with `impeccable audit-storage`, temp meta files, and tell the user what to run next.
2. POL: run `impeccable shot / measure align / critique-storage`; "ask" the user before claims or unclear principles.
3. CRIT, ADP: personas from `impeccable init` PRODUCT.md; hand-off to `$impeccable polish`. No impeccable script or hook ran.
4. UUX: ask the user about the stack; `--design-system --persist/--preview` writes. Only --stack searches ran.
5. TASTE: ask a clarifying question; use image generators or picsum/remote images; npm installs; React/Tailwind/GSAP
   defaults; Lighthouse; "realistic" made-up names and messy fake numbers. All conflict with BRIEF or are web-only.
6. IOS, AND: simulator/emulator capture commands and changing device settings. Not run; no new emulator allowed.
7. WT, FIX, RESP: run flutter test/app and hot reload (this task forbids flutter/dart); RESP's orientation-lock
   removal is a platform setting, outside a UI redesign.
8. FEUI: "the V2 board wins" and its glass/glow/crimson direction. BRIEF says the current design is not good enough,
   so DESIGN.md may replace the look; keep its accessibility, haptic and token mechanics (CLAUDE.md: reuse them).
