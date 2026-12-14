import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/privacy/health_consent_screen.dart';
import 'package:fighter_edge/screens/auth/signup_screen.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_screen.dart';
import 'package:fighter_edge/screens/onboarding/setup_progress.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/widgets/skeleton.dart';

import '../helpers/test_harness.dart';

/// One setup bar from the sign-up form to the last question, and the actions
/// of each first-run screen pinned at the bottom.
void main() {
  /// 390x844 logical, like the phone the screens are designed on.
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  SetupProgressHeader header(WidgetTester tester) =>
      tester.widget<SetupProgressHeader>(find.byType(SetupProgressHeader));

  const screenHeight = 844.0;

  void expectInBottomThird(WidgetTester tester, Finder button) {
    expect(tester.getTopLeft(button).dy, greaterThan(screenHeight * 2 / 3),
        reason: 'the action is anchored in the bottom third');
  }

  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  group('the numbers', () {
    test('11 steps: account, welcome, consent and 8 questions', () {
      expect(SetupProgress.total, 11);
      expect(SetupProgress.questionUnits, 8);
    });

    test('the bar only ever moves forward, and ends full', () {
      final fills = [
        SetupProgress.accountFill(),
        for (var page = 0; page < SetupProgress.welcomePages; page++)
          SetupProgress.welcomeFill(page),
        SetupProgress.consentFill(),
        for (var i = 0; i < SetupProgress.questionUnits; i++)
          SetupProgress.questionFill(i),
      ];
      expect(fills.first, greaterThan(0), reason: 'sign-up starts with fill');
      for (var i = 1; i < fills.length; i++) {
        expect(fills[i], greaterThanOrEqualTo(fills[i - 1]));
      }
      expect(fills.last, 1.0);
    });

    test('the welcome pages advance the bar in thirds', () {
      final unit = 1 / SetupProgress.total;
      expect(SetupProgress.welcomeFill(1) - SetupProgress.welcomeFill(0),
          closeTo(unit / 3, 1e-9));
      expect(SetupProgress.welcomeFill(2) - SetupProgress.welcomeFill(1),
          closeTo(unit / 3, 1e-9));
    });
  });

  testWidgets('sign-up shows step 1 of 11 with a small starting fill',
      (tester) async {
    phone(tester);
    await tester
        .pumpWidget(wrapApp(const SignupScreen(), repo: await makeRepo()));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 11'), findsOneWidget);
    expect(header(tester).step, 1);
    expect(header(tester).fill, greaterThan(0));
    expect(header(tester).fill, lessThan(SetupProgress.welcomeFill(0)));
  });

  testWidgets('the fill is the brand ramp, not flat crimson', (tester) async {
    phone(tester);
    await tester
        .pumpWidget(wrapApp(const SignupScreen(), repo: await makeRepo()));
    await tester.pumpAndSettle();

    final fill = find.descendant(
      of: find.byType(SetupProgressHeader),
      matching: find.byWidgetPredicate((w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).gradient == AppColors.progressRamp),
    );
    expect(fill, findsOneWidget);
  });

  testWidgets('welcome pages: step 2, already filled, no page dots',
      (tester) async {
    phone(tester);
    final repo = await makeRepo(signedIn: true, healthConsent: false);
    await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Your camp, organised.'), findsOneWidget);
    expect(find.text('Step 2 of 11'), findsOneWidget);
    final first = header(tester).fill;
    expect(first, greaterThan(SetupProgress.accountFill()),
        reason: 'the account is done, so the first page already shows fill');
    expect(find.bySemanticsLabel(RegExp('Page \\d of 3')), findsNothing);

    await tapContinue(tester);
    expect(find.text('Fuel that matches the work.'), findsOneWidget);
    expect(find.text('Step 2 of 11'), findsOneWidget);
    final second = header(tester).fill;
    expect(second, greaterThan(first));

    await tapContinue(tester);
    expect(header(tester).fill, greaterThan(second));
    expect(find.text('Build my plan'), findsOneWidget);
    expectInBottomThird(tester, find.byType(PrimaryButton));
  });

  testWidgets('the welcome line counts the questions from the same source',
      (tester) async {
    phone(tester);
    final repo = await makeRepo(signedIn: true, healthConsent: false);
    await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('About 2 minutes · 8 quick questions'), findsOneWidget);
  });

  group('health consent', () {
    testWidgets('a new account sees step 3 and a pinned I agree',
        (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true, healthConsent: false);
      await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
      await tester.pumpAndSettle();
      await tapContinue(tester);
      await tapContinue(tester);
      await tester.tap(find.text('Build my plan'));
      await tester.pumpAndSettle();

      expect(find.byType(HealthConsentScreen), findsOneWidget);
      expect(find.text('Step 3 of 11'), findsOneWidget);
      expect(header(tester).fill, SetupProgress.consentFill());
      expect(find.widgetWithText(PrimaryButton, 'I agree'), findsOneWidget);
      expectInBottomThird(
          tester, find.widgetWithText(PrimaryButton, 'I agree'));
    });

    testWidgets('sign out is a quiet link, not a second button',
        (tester) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo(signedIn: true, healthConsent: false);
      await tester.pumpWidget(wrapApp(const HealthConsentScreen(), repo: repo));
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsOneWidget,
          reason: 'only "I agree" is a button');
      expect(
          find.widgetWithText(TextButton, 'Not now, sign out'), findsOneWidget);
    });

    testWidgets(
        'an existing account has no setup bar and keeps the delete link',
        (tester) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo(signedIn: true, healthConsent: false);
      await tester.pumpWidget(wrapApp(
          const HealthConsentScreen(existingAccount: true),
          repo: repo));
      await tester.pumpAndSettle();

      expect(find.byType(SetupProgressHeader), findsNothing);
      expect(find.text('Delete my account instead'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets(
        'the explanation scrolls above the pinned button on a short '
        'screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo(signedIn: true, healthConsent: false);
      await tester.pumpWidget(wrapApp(const HealthConsentScreen(), repo: repo));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.text('I agree')).bottom, lessThan(568));
      expect(tester.takeException(), isNull);
    });
  });

  group('onboarding questions', () {
    Future<void> toQuestions(WidgetTester tester) async {
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
    }

    testWidgets('the first question is step 4; Continue is pinned',
        (tester) async {
      phone(tester);
      await toQuestions(tester);

      expect(find.text('Step 4 of 11'), findsOneWidget);
      expect(find.text('Back'), findsNothing,
          reason: 'nothing to go back to on the first question');
      expectInBottomThird(
          tester, find.widgetWithText(PrimaryButton, 'Continue'));
    });

    testWidgets('the health check is its own step: 7 of 11, and Back returns',
        (tester) async {
      phone(tester);
      await toQuestions(tester);
      await tapContinue(tester);
      await tapContinue(tester);
      expect(find.text('Step 6 of 11'), findsOneWidget);
      expect(find.text('Tell us your starting point.'), findsOneWidget);
      expect(find.text('Kidney disease'), findsNothing);

      await tester.enterText(find.byType(TextField).at(0), '30');
      await tester.enterText(find.byType(TextField).at(1), '180');
      await tester.enterText(find.byType(TextField).at(2), '80');
      await tapContinue(tester);
      expect(find.text('Step 7 of 11'), findsOneWidget);
      expect(find.text('Quick health check'), findsOneWidget);
      expect(find.text('Kidney disease'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expectInBottomThird(tester, find.text('Back'));
    });

    testWidgets('the last question fills the bar and says Start my plan',
        (tester) async {
      phone(tester);
      await toQuestions(tester);
      await tapContinue(tester);
      await tapContinue(tester);
      await tester.enterText(find.byType(TextField).at(0), '30');
      await tester.enterText(find.byType(TextField).at(1), '180');
      await tester.enterText(find.byType(TextField).at(2), '80');
      await tapContinue(tester);
      await tester.ensureVisible(find.text('I reviewed every health question'));
      await tester.tap(find.text('I reviewed every health question'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tapContinue(tester);
      }
      expect(find.text('Step 11 of 11'), findsOneWidget);
      expect(header(tester).fill, 1.0);
      expect(
          find.widgetWithText(PrimaryButton, 'Start my plan'), findsOneWidget);
    });

    testWidgets('the quiet skip link stays reachable', (tester) async {
      phone(tester);
      await toQuestions(tester);

      expect(find.widgetWithText(TextButton, 'Skip detailed target for now'),
          findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('selected choices are white, not crimson', (tester) async {
      phone(tester);
      await toQuestions(tester);

      final chip = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('Build fight-camp structure'),
        matching: find.byType(ChoiceChip),
      ));
      expect(chip.selected, isTrue);
      expect(chip.side!.color, AppColors.textPrimary);
      expect(chip.showCheckmark, isTrue);
    });
  });

  group('draft loading', () {
    testWidgets('shows a question-shaped skeleton, not a spinner',
        (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));

      expect(find.byType(SetupStepSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(SetupStepSkeleton), findsNothing);
      expect(find.text('Your camp, organised.'), findsOneWidget);
    });
  });

  group('plan ready', () {
    testWidgets('the free-week button is docked at the bottom', (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip detailed target for now'));
      await tester.pumpAndSettle();

      expect(
          find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
      final cta = find.byType(PrimaryButton);
      expect(cta, findsOneWidget);
      expectInBottomThird(tester, cta);
      // The week preview scrolls above it, not under it.
      expect(
          tester
              .getRect(find.text('Your first Fighter Edge plan is ready'))
              .bottom,
          lessThan(tester.getTopLeft(cta).dy));
    });
  });
}
